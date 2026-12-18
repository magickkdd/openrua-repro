#!/usr/bin/env python3
"""Batch skill runner: one ROS client, multi-stage perceive->move->readback loops.

The agent writes a skill JSON. This tool runs it inside a single process
that owns ONE RobotClient (one set of ROS connections, one sensor cache),
so a multi-stage program does not pay connection/setup cost per step and
can correct itself between stages.

Budgets are enforced between stages: max wall clock, max motion steps
(issued motion stages), and a cancel file that aborts at the next stage
boundary. Checkpoint images are saved where the plan asks for them.

It never reads simulator object state, task truth or the success
predicate, and never reports task success. Stage statuses are tool
statuses only.

Usage:
  python3 tools/skill_runner.py skill.json [--out DIR] [--json OUT.json]

Skill JSON:
{
  "max_wall_s": 600,
  "max_motion_stages": 12,
  "cancel_file": "/tmp/skill.cancel",
  "checkpoint_dir": "skill_checkpoints",
  "stages": [
    {"id": "look0", "type": "measure",
     "spec": {"camera": "birdview", "targets": [{"name": "red_cube", "color": "red"}]},
     "overlay": "look0.png"},
    {"id": "pre", "type": "checkpoint", "cameras": ["birdview", "agentview"]},
    {"id": "down", "type": "guarded", "plan": {
        "steps": [{"type": "ik_fjt", "target": {...}, "seeds": [[...]], "seconds": 3}]}},
    {"id": "after", "type": "measure",
     "spec": {"camera": "birdview", "targets": [{"name": "red_cube", "color": "red"}]},
     "overlay": "after.png"},
    {"id": "cmp", "type": "compare", "before": "look0", "after": "after",
     "move_tolerance_m": 0.01},
    {"id": "fix", "type": "loop", "max_iters": 3,
     "stop_when": {"measure": "after", "target": "red_cube", "dz_gt_m": 0.02},
     "stages": [ ... nested stages ... ]}
  ]
}

Statuses: ok, budget_exhausted, cancelled, stage_failed, uncertain.
"""
from __future__ import annotations

import argparse
import json
import os
import sys
import time
from datetime import datetime, timezone
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "lib"))
sys.path.insert(0, str(Path(__file__).resolve().parent / "action"))
sys.path.insert(0, str(Path(__file__).resolve().parent / "perception"))


def disabled(env_name: str) -> bool:
    return os.environ.get(env_name, "1").strip().lower() in ("0", "false", "off", "no")


def utc() -> str:
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


class Runner:
    def __init__(self, skill: dict, out_dir: Path, client=None):
        self.skill = skill
        self.out = out_dir
        self.out.mkdir(parents=True, exist_ok=True)
        self.max_wall = float(skill.get("max_wall_s", 900))
        self.max_motion = int(skill.get("max_motion_stages", 20))
        self.cancel_file = Path(skill.get("cancel_file", self.out / "CANCEL"))
        self.ckpt_dir = self.out / (skill.get("checkpoint_dir") or "checkpoints")
        self.t0 = time.monotonic()
        self.motion_stages = 0
        self.failures = 0
        self.rows = []
        self.measures = {}
        self._client = client
        self._own_client = client is None

    # ---------------------------------------------------------------- client
    @property
    def client(self):
        if self._client is None:
            from robot_client import RobotClient
            self._client = RobotClient()
        return self._client

    def close(self):
        if self._own_client and self._client is not None:
            try:
                self._client.close()
            except Exception:
                pass

    # ---------------------------------------------------------------- budget
    def remaining(self) -> float:
        return self.max_wall - (time.monotonic() - self.t0)

    def cancelled(self) -> bool:
        return self.cancel_file.exists()

    def budget_state(self) -> dict:
        return {"wall_elapsed_s": round(time.monotonic() - self.t0, 2),
                "wall_remaining_s": round(self.remaining(), 2),
                "motion_stages": self.motion_stages,
                "motion_stages_left": self.max_motion - self.motion_stages,
                "failures": self.failures,
                "cancelled": self.cancelled()}

    # ---------------------------------------------------------------- stages
    def run(self) -> dict:
        status, reason = "ok", None
        try:
            status, reason = self._run_stages(self.skill.get("stages", []), depth=0)
        finally:
            self.close()
        return {"status": status, "stop_reason": reason, "tool": "skill_runner",
                "started_utc": utc(), "stages": self.rows,
                "budget": self.budget_state(),
                "note": "stage statuses are tool statuses; no task verdict"}

    def _run_stages(self, stages, depth: int):
        for i, st in enumerate(stages):
            if self.cancelled():
                return "cancelled", f"cancel file present at stage {st.get('id') or i}"
            if self.remaining() <= 0:
                return "budget_exhausted", "max_wall_s reached"
            typ = st.get("type")
            sid = st.get("id") or f"{typ}_{depth}_{i}"
            row = {"id": sid, "type": typ, "started_utc": utc()}
            try:
                if typ == "measure":
                    status, payload = self._measure(st)
                elif typ == "compare":
                    status, payload = self._compare(st)
                elif typ == "checkpoint":
                    status, payload = self._checkpoint(st)
                elif typ == "guarded":
                    status, payload = self._guarded(st)
                elif typ == "loop":
                    status, payload = self._loop(st, depth)
                elif typ == "wait":
                    secs = float(st.get("seconds", 0.5))
                    self.client.spin(min(secs, max(0.0, self.remaining())))
                    status, payload = "ok", {"waited_s": secs}
                else:
                    status, payload = "stage_failed", {"error": f"unknown stage type {typ!r}"}
            except Exception as exc:
                status, payload = "stage_failed", {"error": f"{type(exc).__name__}: {exc}"}
            row.update(status=status, **payload, finished_utc=utc(),
                       budget=self.budget_state())
            self.rows.append(row)
            if status in ("stage_failed", "uncertain"):
                self.failures += 1
            if status in ("budget_exhausted", "cancelled"):
                return status, f"stopped at {sid}"
            if status == "stage_failed" and not st.get("continue_on_error"):
                return status, f"stage {sid} failed"
        return "ok", None

    def _measure(self, st: dict):
        import rgbd_measure as rm
        import rclpy
        from tf2_ros import Buffer, TransformListener
        root = rm.workspace_root()
        if not rclpy.ok():
            rclpy.init()
        node = rclpy.create_node("skill_measure")
        buf = Buffer(cache_time=rclpy.duration.Duration(seconds=10.0), node=node)
        TransformListener(buf, node, spin_thread=False)
        try:
            res, overlay = rm.measure_spec(node, buf, root, st["spec"],
                                           float(st.get("timeout", 20.0)))
        finally:
            node.destroy_node()
        name = st.get("id") or f"measure_{len(self.measures)}"
        self.measures[name] = res
        if st.get("overlay"):
            import cv2
            p = self.out / st["overlay"]
            p.parent.mkdir(parents=True, exist_ok=True)
            cv2.imwrite(str(p), overlay)
            res["overlay"] = str(p)
        uncertain = any(t.get("status") != "ok" for t in res.get("targets", []))
        return ("uncertain" if uncertain else "ok"), {"measurement": res}

    def _compare(self, st: dict):
        import checkpoint_compare as cc
        b = self.measures.get(st.get("before"))
        a = self.measures.get(st.get("after"))
        if b is None or a is None:
            return "stage_failed", {"error": "compare needs earlier measure ids in 'before'/'after'"}
        res = cc.compare(b, a, float(st.get("move_tolerance_m", 0.005)),
                         float(st.get("pose_tolerance_m", 0.01)))
        return ("uncertain" if res["status"] != "ok" else "ok"), {"comparison": res}

    def _checkpoint(self, st: dict):
        saved = []
        for cam in st.get("cameras", []):
            dest = self.ckpt_dir / f"{st.get('id', 'ckpt')}_{cam}_{int(time.time()*1000)}.png"
            saved.append(self.client.camera_checkpoint(cam, dest))
        ok = all(s.get("saved") for s in saved) if saved else False
        return ("ok" if ok else "uncertain"), {"checkpoints": saved}

    def _guarded(self, st: dict):
        import guarded_move
        if self.motion_stages >= self.max_motion:
            return "budget_exhausted", {"error": "max_motion_stages reached"}
        plan = st["plan"]
        if st.get("checkpoint_cameras"):
            plan = dict(plan, checkpoint_cameras=st["checkpoint_cameras"])
        self.motion_stages += 1
        import hashlib as _hl
        _stamp = time.strftime("%Y%m%dT%H%M%S", time.gmtime())
        _sha = _hl.sha256(json.dumps(plan, sort_keys=True, default=str).encode()).hexdigest()[:8]
        rdir = self.out / "guarded_move_receipts" / f"{_stamp}_{_sha}_{os.getpid()}"
        rows = guarded_move.run(plan, self.client, rdir, call_source="skill_runner")
        receipt = rdir / "receipt.jsonl"
        guarded_move.write_receipt(receipt, rows)
        try:
            guarded_move.write_receipt(self.out / "guarded_move_receipts" / "receipt.jsonl", rows)
        except Exception:
            pass
        last = rows[-1]["status"] if rows else "EMPTY_PLAN"
        status = "ok" if last == "DONE" else "stage_failed"
        return status, {"guarded_status": last,
                        "guarded_stop": rows[-1].get("stop") if rows else None,
                        "receipt": str(receipt),
                        "steps": len(rows)}

    def _loop(self, st: dict, depth: int):
        iters = 0
        max_iters = int(st.get("max_iters", 3))
        while iters < max_iters:
            if self.cancelled():
                return "cancelled", {"iterations": iters}
            if self.remaining() <= 0:
                return "budget_exhausted", {"iterations": iters}
            iters += 1
            status, reason = self._run_stages(st.get("stages", []), depth + 1)
            if status in ("budget_exhausted", "cancelled"):
                return status, {"iterations": iters, "reason": reason}
            if self._stop_condition(st.get("stop_when")):
                return "ok", {"iterations": iters, "stopped_by": "stop_when"}
        return "ok", {"iterations": iters, "stopped_by": "max_iters"}

    def _stop_condition(self, cond) -> bool:
        if not cond:
            return False
        m = self.measures.get(cond.get("measure"))
        if not m:
            return False
        target = cond.get("target")
        hit = next((t for t in m.get("targets", []) if t.get("name") == target), None)
        if hit is None:
            return False
        for key, val in cond.items():
            if key in ("measure", "target"):
                continue
            if key == "dz_gt_m" and hit.get("centroid_world"):
                if abs(float(hit["centroid_world"][2])) and float(hit.get("extent_world", {}).get("min", [0,0,0])[2]) >= float(val):
                    return True
            if key == "status_is" and hit.get("status") == val:
                return True
            if key == "n_points_gt" and int(hit.get("n_points", 0)) > int(val):
                return True
        return False


def main() -> None:
    if disabled("OPENRUA_P2"):
        print(json.dumps({"status": "DISABLED", "tool": "skill_runner"}))
        return
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("skill", help="skill JSON path")
    ap.add_argument("--out", default=None, help="output dir (default: next to the skill file)")
    ap.add_argument("--json", dest="json_out", default=None)
    args = ap.parse_args()
    skill_path = Path(args.skill).resolve()
    skill = json.loads(skill_path.read_text())
    out = Path(args.out).resolve() if args.out else skill_path.parent / "skill_run"
    runner = Runner(skill, out)
    result = runner.run()
    target = Path(args.json_out).resolve() if args.json_out else out / "skill_result.json"
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(json.dumps(result, indent=1, ensure_ascii=False))
    print(json.dumps({"status": result["status"], "stop_reason": result["stop_reason"],
                      "stages": len(result["stages"]), "result": str(target),
                      "budget": result["budget"]}, ensure_ascii=False))


if __name__ == "__main__":
    main()