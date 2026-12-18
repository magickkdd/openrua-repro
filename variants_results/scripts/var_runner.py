#!/usr/bin/env python3
"""Single-episode runner for the parallel variant experiments (full isolation)."""
from __future__ import annotations
import argparse, json, os, random, re, shutil, sys, time
from pathlib import Path

ROOT = Path("/media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro")
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(ROOT/"native_openrua"))
import native_runner as nr

PROVIDER = dict(nr.PROVIDER)
INFRA_PAT = re.compile(r"Concurrency limit exceeded|servers are currently overloaded|Upstream authentication failed|503 Service Unavailable|Service temporarily unavailable|502 Bad Gateway|504 Gateway Timeout", re.I)


def walk(o):
    if isinstance(o, dict):
        yield o
        for v in o.values():
            yield from walk(v)
    elif isinstance(o, list):
        for v in o:
            yield from walk(v)


def count_view_image(trial: Path):
    p = trial/"rollout.jsonl"
    if not p.exists(): return None
    n = 0
    for line in p.open(errors="ignore"):
        line = line.strip()
        if not line.startswith("{"): continue
        try: d = json.loads(line)
        except Exception: continue
        for sub in walk(d):
            if sub.get("type") == "function_call" and sub.get("name") == "view_image":
                n += 1
    return n


def count_ops(trial: Path):
    p = trial/"ops.jsonl"
    c = {"guarded_move": 0, "skill_runner": 0, "rgbd_measure": 0, "checkpoint_compare": 0, "cam_snap": 0}
    if not p.exists(): return c
    for line in p.open(errors="ignore"):
        line = line.strip()
        if not line: continue
        try: r = json.loads(line)
        except Exception: continue
        cmd = r.get("command") or ""
        for k in c:
            c[k] += len(re.findall(r'python3\s+(?:tools/(?:action|perception)/)?' + k + r'\.py|python3\s+tools/' + k + r'\.py', cmd))
    return c


def collect_receipts(ws: Path):
    rows = []
    seen = set()
    if not ws.exists(): return rows
    for f in sorted(ws.rglob("receipt.jsonl")):
        try: txt = f.read_text(errors="ignore")
        except Exception: continue
        for line in txt.splitlines():
            line = line.strip()
            if not line: continue
            try: r = json.loads(line)
            except Exception: continue
            key = (r.get("plan_sha256"), r.get("started_utc"), r.get("step"), r.get("type"), r.get("status"))
            if key in seen: continue
            seen.add(key)
            r["_file"] = str(f.relative_to(ws))
            rows.append(r)
    return rows


def summarize_receipts(rows):
    st = {}; src = {}; n_pair = 0; n_gap_measured = 0; n_meas_unavail = 0; n_done = 0
    n_sync_steps = 0; n_ik = 0; n_ik_fail = 0
    for r in rows:
        s = r.get("status"); st[s] = st.get(s, 0) + 1
        if s == "DONE": n_done += 1
        if s == "MEASUREMENT_UNAVAILABLE": n_meas_unavail += 1
        if r.get("type") == "sync_delta":
            src[r.get("drift_source")] = src.get(r.get("drift_source"), 0) + 1
            for stp in r.get("steps") or []:
                n_sync_steps += 1
                if stp.get("pair_drift") is not None: n_pair += 1
                for v in (stp.get("grippers") or {}).values():
                    if v is not None: n_gap_measured += 1
        if r.get("type") == "gripper" and r.get("measured_gap_m") is not None:
            n_gap_measured += 1
        if r.get("type") == "ik_fjt":
            n_ik += 1
            if s == "IK_FAIL": n_ik_fail += 1
    return {"n_rows": len(rows), "statuses": st, "drift_sources": src,
            "n_pair_drift": n_pair, "n_gap_measured": n_gap_measured,
            "n_measurement_unavailable": n_meas_unavail, "n_sync_steps": n_sync_steps,
            "n_ik": n_ik, "n_ik_fail": n_ik_fail}


def leak_check(ws: Path):
    hits = []
    for p in ws.rglob("*"):
        if not p.is_file() or p.stat().st_size > 4_000_000: continue
        try: t = p.read_text(errors="ignore")
        except Exception: continue
        if "state_b64" in t or "scene_snapshot" in t or "mjSTATE_FULLPHYSICS" in t:
            hits.append(str(p.relative_to(ws)))
    return {"clean": not hits, "hits": hits}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--variant", required=True)
    ap.add_argument("--suite", required=True)
    ap.add_argument("--scene", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--domain", type=int, required=True)
    ap.add_argument("--max-wall-min", type=float, default=40)
    ap.add_argument("--force-skill", action="store_true")
    ap.add_argument("--jitter", type=float, default=0.0)
    args = ap.parse_args()

    out = Path(args.out).resolve(); out.mkdir(parents=True, exist_ok=True)
    scene = json.loads(Path(args.scene).read_text())
    cfg = nr.compose_config(args.suite)
    nr.write_config_files(out, cfg)
    env, aenv = nr.make_envs(args.domain)
    key = os.environ["SPACETIME_API_KEY"].rstrip("\r\n")
    env["SPACETIME_API_KEY"] = key
    aenv["SPACETIME_API_KEY"] = key
    (out/"tmp").mkdir(exist_ok=True); (out/"roslog").mkdir(exist_ok=True)
    for e in (env, aenv):
        e["TMPDIR"] = str(out/"tmp")
        e["TMP"] = str(out/"tmp")
        e["TEMP"] = str(out/"tmp")
        e["ROS_LOG_DIR"] = str(out/"roslog")

    variant_ws = ROOT/"artifacts/var_templates"/args.variant/"workspace"
    ws = out/"workspace"
    if ws.exists(): shutil.rmtree(ws)
    shutil.copytree(variant_ws, ws, ignore=shutil.ignore_patterns("__pycache__"))
    nr.NATIVE = ROOT/"native_openrua"
    from openrua.sandbox import workspace as ows
    ows.write_machine_manifest(cfg, ws/"machine.yaml")
    if args.force_skill:
        (ws/"require_skill_runner").write_text("1\n")

    ch = out/"codex-home"; ch.mkdir(exist_ok=True)
    nr.write_codex_config(ch, PROVIDER)
    env["CODEX_HOME"] = str(ch)

    t_start = time.time()
    if args.jitter > 0:
        time.sleep(random.uniform(0, args.jitter))

    proc, logf, boot = nr.start_bridge(args.suite, out/"config.yaml", out, args.domain, env,
                                       record=True, record_every=4, timeout=300)
    info = {}
    try:
        time.sleep(4)
        nr.rpc(proc, {"id": 1000, "cmd": "gripper_mode", "mode": "trusted"}, timeout=60)
        eid = f"{args.variant}_{args.suite}_{scene.get('id', 's0')}"
        nr.rpc(proc, {"id": 1001, "cmd": "record_prefix", "prefix": eid}, timeout=60)
        restore = nr.rpc(proc, {"id": 1002, "cmd": "scene_restore", **scene,
                                "render_warmup_frames": 64}, timeout=240)
        obs = nr.rpc(proc, {"id": 1003, "cmd": "scene_observe",
                            "cameras": ["agentview", "robot0_eye_in_hand"],
                            "warmup_frames": 64}, timeout=240)
        tl = cfg["task"]["task_language"][args.suite.replace("capbench_", "")]
        info = nr.run_agent(out, ws, tl, args.max_wall_min, env, ch, provider=PROVIDER)
        succ = nr.rpc(proc, {"id": 1100, "cmd": "success"}, timeout=120)
        steps = nr.rpc(proc, {"id": 1101, "cmd": "steps"}, timeout=60)
    finally:
        nr.stop_bridge(proc, logf)

    # preserve per-episode /tmp (private tmpfs namespace) before exit
    try:
        ts = out/"tmp_saved"
        if ts.exists(): shutil.rmtree(ts, ignore_errors=True)
        shutil.copytree("/tmp", ts, symlinks=True, dirs_exist_ok=True,
                        ignore=shutil.ignore_patterns("*.sock", ".X11-unix"))
    except Exception as e:
        print("tmp_saved error:", e, file=sys.stderr)

    rows = collect_receipts(ws)
    rows += collect_receipts(out/"tmp_saved")
    (out/"receipts_all.jsonl").write_text("\n".join(json.dumps(r, ensure_ascii=False) for r in rows) + ("\n" if rows else ""))
    rec_sum = summarize_receipts(rows)
    vis = count_view_image(out)
    ops = count_ops(out)
    infra = False
    term = (info.get("termination") or "")
    cmds = len((info.get("parsed") or {}).get("commands", []))
    if term.startswith("agent_exit_") and cmds == 0 and int(steps.get("steps") or 0) == 0:
        infra = True
    if (out/"transcript.jsonl").exists() and INFRA_PAT.search((out/"transcript.jsonl").read_text(errors="ignore")):
        infra = True

    result = {
        "variant": args.variant, "force_skill": bool(args.force_skill),
        "suite": args.suite, "scene_id": scene.get("id"), "scene_sha256": scene.get("sha256"),
        "mode": "trusted", "success": bool(succ.get("success", False)),
        "success_end_state": bool(succ.get("success_end_state", False)),
        "success_at": succ.get("success_at"),
        "steps_total": steps.get("steps"),
        "wall_seconds": round(time.time() - t_start, 3),
        "agent_wall_seconds": info.get("wall_seconds"),
        "termination": term,
        "num_turns": (info.get("rollout") or {}).get("token_count_events"),
        "num_commands": cmds,
        "tokens": ((info.get("rollout") or {}).get("usage") or {}),
        "view_image_calls": vis, "ops_counts": ops, "receipt_summary": rec_sum,
        "workspace_leak": leak_check(ws),
        "readback_match": restore.get("readback_sha256") == scene.get("sha256"),
        "infra_failed": infra,
        "max_wall_min": args.max_wall_min, "ros_domain": args.domain,
    }
    tag = "infra_result" if infra else "result"
    (out/f"{tag}.json").write_text(json.dumps(result, indent=1, ensure_ascii=False))
    print(json.dumps({k: result[k] for k in ("variant","suite","success","steps_total","num_turns","wall_seconds","termination","view_image_calls","infra_failed")}), flush=True)


if __name__ == "__main__":
    main()