#!/usr/bin/env python3
"""Guarded motion executor. Run: python3 tools/action/guarded_move.py plan.json

The plan is written by the agent from public sensors. This tool only
executes it over public ROS interfaces and reports structured receipts.
It never looks at simulator object state, contact truth, benchmark
success predicates or task-specific coordinates. DONE/GUARD_ABORT are
tool-stage statuses only, NOT task success.

Plan steps (type):
  ik_fjt:   {target:{frame_id,position,quaternion,group,tolerance_m,
                      hand_frame}, seeds:[[j,...], ...], seconds, arm}
             Multiple IK seeds, require solution & post-motion FK check.
  sync_delta:{arms:[labels], delta_world:[dx,dy,dz], max_step_m,
              guards:{relative_drift_m,min_gap_m,max_wrench_delta_N},
              seconds_per_step, frame}
             One process sends both arms before waiting, then checks
             public state; violation stops both and returns GUARD_ABORT.
  gripper:  {arm, position, effort, min_gap_m, max_gap_m}
             Generic gripper command (close, open, or a part-way position).
             Records the commanded target, the action result and the measured
             finger gap from /joint_states. Agent-chosen min_gap_m/max_gap_m
             abort the step (GUARD_ABORT) when the measured gap is outside.
  release:  {arm, position, effort}
             Requires the previous step status DONE; open the gripper.
"""
from __future__ import annotations

import json
import math
import sys
import time
from datetime import datetime, timezone
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from robot_client import RobotClient, resolve_workspace_root, skill_runner_required


def write_receipt(path, rows):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("\n".join(json.dumps(r, ensure_ascii=False) for r in rows) + "\n")


def fk_error(client, target, hand_frame):
    return client.fk_error(target, hand_frame)


def run(plan, client, out_dir, call_source="direct"):
    import hashlib
    receipts = []
    last_status = "DONE"  # release requires a previously completed motion
    _plan_sha = hashlib.sha256(json.dumps(plan, sort_keys=True, default=str).encode()).hexdigest()
    try:
        _sim0 = client.sim_time()
    except Exception:
        _sim0 = None
    for idx, step in enumerate(plan.get("steps", [])):
        row = {"step": idx, "type": step.get("type"), "status": "DONE",
               "started_utc": datetime.now(timezone.utc).isoformat()}
        typ = step.get("type")
        try:
            if typ == "ik_fjt":
                target = dict(step["target"])
                seeds = step.get("seeds") or []
                result = client.solve_ik(
                    {"frame_id": target["frame_id"], "position": target["position"],
                     "orientation": target["quaternion"], "group": target["group"]}, seeds)
                row["ik"] = result
                if result.get("joints") is None:
                    row.update(status="IK_FAIL", stop="no IK solution")
                    last_status = row["status"]
                    receipts.append(row)
                    break
                sent = client.send_trajectory(result["joints"], float(step.get("seconds", 4.0)),
                                              step.get("arm"))
                row["fjt"] = sent
                if sent.get("status") != "DONE":
                    row.update(status="FJT_FAIL", stop="trajectory not completed")
                    last_status = row["status"]
                    receipts.append(row)
                    break
                client.spin(0.4)
                err = fk_error(client, target, target.get("hand_frame", ""))
                row["fk"] = err
                tol = float(target.get("tolerance_m", 0.02))
                if err is not None and err["position_error_m"] > tol:
                    row.update(status="FK_FAIL", stop="hand TF not at target")
                    last_status = row["status"]
                    receipts.append(row)
                    break

            elif typ == "sync_delta":
                arms = step.get("arms") or []
                delta = list(step.get("delta_world") or [])
                max_step = float(step.get("max_step_m", 0.005))
                guards = step.get("guards") or {}
                norm = math.sqrt(sum(v*v for v in delta))
                if norm == 0 or max_step <= 0:
                    row.update(status="BAD_PLAN", stop="empty delta or max_step_m")
                    last_status = row["status"]
                    receipts.append(row)
                    break
                n = max(1, math.ceil(norm / max_step))
                chunk = [v/n for v in delta]
                client.spin(0.5)  # let public sensor streams produce a first sample
                hframes = {a: client.hand_frame(a) for a in arms}
                before = {a: client.transform("world", hframes[a]) for a in arms}
                wbefore = {a: client.wrench(a) for a in arms}
                # Public joint state is always available; use it as the
                # relative-drift source when hand TF is not published.
                jbefore = {}
                for a in arms:
                    entry = client.manifest_entry("joint_trajectory", a)
                    names = entry.get("joints", []) if entry else []
                    jbefore[a] = [client.joint(n)["position"] for n in names
                                  if client.joint(n) is not None]
                    if not jbefore[a]:
                        jbefore[a] = None
                row["steps"] = []
                row["drift_source"] = "tf" if all(client.transform("world", hframes[a]) for a in arms) else "unavailable"
                aborted = False
                _dt = 0.05
                _tol = 0.001
                _chunk_timeout = max(2.0, 5.0 * float(step.get("seconds_per_step", 0.2)))
                for k in range(n):
                    _start = {a: (client.transform("world", hframes[a]) or {}).get("translation") for a in arms}
                    if not all(_start[a] is not None for a in arms):
                        row.update(status="MEASUREMENT_UNAVAILABLE", stop="tf_unavailable_for_closed_loop")
                        aborted = True
                        break
                    _goal = {a: [_start[a][i] + chunk[i] for i in range(3)] for a in arms}
                    _tend = time.monotonic() + _chunk_timeout
                    _reached = False
                    _its = 0
                    while time.monotonic() < _tend:
                        _its += 1
                        _cur = {a: (client.transform("world", hframes[a]) or {}).get("translation") for a in arms}
                        if not all(_cur[a] is not None for a in arms):
                            break
                        _err = {a: [_goal[a][i] - _cur[a][i] for i in range(3)] for a in arms}
                        if all(math.sqrt(sum(v*v for v in _err[a])) <= _tol for a in arms):
                            _reached = True
                            break
                        for a in arms:
                            _vel = [v / _dt for v in _err[a]]
                            client.send_twist(step.get("frame", "world"), _vel, [0, 0, 0], a)
                        client.spin(0.05)
                    if not _reached:
                        for a in arms:
                            client.send_twist(step.get("frame", "world"), [0, 0, 0], [0, 0, 0], a)
                        row.update(status="DISPLACEMENT_TIMEOUT",
                                   stop="chunk %d not reached within %.1fs (%d iters)" % (k+1, _chunk_timeout, _its))
                        aborted = True
                        break
                    _after = {a: (client.transform("world", hframes[a]) or {}).get("translation") for a in arms}
                    wafter = {a: client.wrench(a) for a in arms}
                    drifts = {}
                    jdeltas = {}
                    for a in arms:
                        if _start[a] is not None and _after[a] is not None:
                            drifts[a] = math.dist(_start[a], _after[a])
                        entry = client.manifest_entry("joint_trajectory", a)
                        names = entry.get("joints", []) if entry else []
                        ja = [client.joint(n)["position"] for n in names if client.joint(n) is not None]
                        if jbefore[a] is not None and len(ja) == len(jbefore[a]):
                            jdeltas[a] = math.dist(ja, jbefore[a])
                    pair_drift = None
                    if len(arms) == 2 and all(_start[a] is not None and _after[a] is not None for a in arms):
                        rel0 = [_start[arms[0]][i] - _start[arms[1]][i] for i in range(3)]
                        rel1 = [_after[arms[0]][i] - _after[arms[1]][i] for i in range(3)]
                        pair_drift = math.dist(rel0, rel1)
                    wdelta = {}
                    for a in arms:
                        if wbefore[a] and wafter[a]:
                            f0, f1 = wbefore[a]["force"], wafter[a]["force"]
                            wdelta[a] = math.dist(f0, f1)
                    reason = None
                    if pair_drift is not None and "relative_drift_m" in guards \
                            and pair_drift > float(guards["relative_drift_m"]):
                        reason = "relative_drift"
                    if "max_wrench_delta_N" in guards and any(
                            v > float(guards["max_wrench_delta_N"]) for v in wdelta.values()):
                        reason = reason or "wrench_delta"
                    if "min_gap_m" in guards:
                        for a in arms:
                            g = client.gripper(a).get("gap_m")
                            if g is not None and g < float(guards["min_gap_m"]):
                                reason = reason or "gap_below_min"
                    row["steps"].append({"chunk": k+1, "sends": "closed_loop", "iters": _its,
                                         "drifts": drifts, "joint_deltas": jdeltas,
                                         "pair_drift": pair_drift,
                                         "wrench_delta": wdelta,
                                         "grippers": {a: client.gripper(a).get("gap_m") for a in arms},
                                         "requested_chunk": chunk})
                    if reason:
                        for a in arms:
                            client.send_twist(step.get("frame", "world"), [0,0,0], [0,0,0], a)
                        row.update(status="GUARD_ABORT", stop=reason)
                        aborted = True
                        break
                if not aborted:
                    row["pair_drift_final"] = row["steps"][-1].get("pair_drift") if row["steps"] else None

            elif typ == "gripper":
                res = client.gripper_command(step["position"], step.get("effort"), step.get("arm"))
                row["target_position"] = float(step["position"])
                row["gripper"] = res
                meas = res.get("measured") or {}
                row["measured_per_finger"] = meas.get("measured_per_finger")
                row["measured_gap_m"] = meas.get("gap_m")
                if res.get("status") != "DONE":
                    row.update(status="GRIPPER_FAIL", stop="gripper action failed")
                else:
                    gap = row.get("measured_gap_m")
                    lo_gap = step.get("min_gap_m")
                    hi_gap = step.get("max_gap_m")
                    if gap is not None and lo_gap is not None and gap < float(lo_gap):
                        row.update(status="GUARD_ABORT", stop="gap_below_min")
                    elif gap is not None and hi_gap is not None and gap > float(hi_gap):
                        row.update(status="GUARD_ABORT", stop="gap_above_max")

            elif typ == "release":
                if last_status != "DONE":
                    row.update(status="BLOCKED", stop="previous step did not complete")
                    receipts.append(row)
                    break
                res = client.gripper_command(step["position"], step.get("effort"), step.get("arm"))
                row["target_position"] = float(step["position"])
                row["gripper"] = res
                meas = res.get("measured") or {}
                row["measured_per_finger"] = meas.get("measured_per_finger")
                row["measured_gap_m"] = meas.get("gap_m")
                if res.get("status") != "DONE":
                    row.update(status="RELEASE_FAIL", stop="gripper action failed")

            else:
                row.update(status="BAD_PLAN", stop="unknown step type")

        except Exception as exc:  # keep the receipt; stop the sequence
            row.update(status="ERROR", stop=f"{type(exc).__name__}: {exc}")
        last_status = row["status"]
        row["finished_utc"] = datetime.now(timezone.utc).isoformat()
        receipts.append(row)
        cam = step.get("checkpoint_cameras") or plan.get("checkpoint_cameras") or []
        saved = []
        for c in cam:
            dest = out_dir / f"checkpoint_{idx:02d}_{c}_{int(time.time())}.png"
            saved.append(client.camera_checkpoint(c, dest))
        row["checkpoints"] = saved
        if row["status"] != "DONE":
            break
    try:
        _sim1 = client.sim_time()
    except Exception:
        _sim1 = None
    for _r in receipts:
        _r["plan_sha256"] = _plan_sha
        _r["call_source"] = call_source
        _r["sim_time_start_s"] = _sim0
        _r["sim_time_end_s"] = _sim1
        _r["sim_steps_start"] = None if _sim0 is None else int(round(_sim0 / 0.05))
        _r["sim_steps_end"] = None if _sim1 is None else int(round(_sim1 / 0.05))
    return receipts


def main():
    if skill_runner_required():
        raise SystemExit('{"status":"BLOCKED","reason":"skill_runner required"}')
    if len(sys.argv) < 2:
        raise SystemExit("usage: python3 tools/action/guarded_move.py plan.json")
    plan_path = Path(sys.argv[1]).resolve()
    plan = json.loads(plan_path.read_text())
    import hashlib as _hl, os as _os
    _stamp = time.strftime("%Y%m%dT%H%M%S", time.gmtime())
    _sha = _hl.sha256(json.dumps(plan, sort_keys=True, default=str).encode()).hexdigest()[:8]
    out_dir = plan_path.parent / "guarded_move_receipts" / f"{_stamp}_{_sha}_{_os.getpid()}"
    client = RobotClient()
    try:
        rows = run(plan, client, out_dir)
    finally:
        client.close()
    write_receipt(out_dir / "receipt.jsonl", rows)
    try:
        write_receipt(plan_path.parent / "guarded_move_receipts" / "receipt.jsonl", rows)
    except Exception:
        pass
    summary = {"status": rows[-1]["status"] if rows else "EMPTY_PLAN",
               "steps": len(rows), "stop": rows[-1].get("stop") if rows else None,
               "receipt": str(out_dir / "receipt.jsonl")}
    print(json.dumps(summary, ensure_ascii=False))


if __name__ == "__main__":
    main()
