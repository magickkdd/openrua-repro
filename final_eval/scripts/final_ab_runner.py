#!/usr/bin/env python3
"""Final paired A/B: same bridge process, sequential A (original harness) / B (P1d G1 method)."""
from __future__ import annotations
import argparse, json, os, re, shutil, sys, time
from datetime import datetime
from pathlib import Path

ROOT = Path("/media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro")
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(ROOT/"native_openrua"))
import native_runner as nr

PROVIDER = dict(nr.PROVIDER)
INFRA_PAT = re.compile(r"Concurrency limit exceeded|servers are currently overloaded|Upstream authentication failed|503 Service Unavailable|Service temporarily unavailable|502 Bad Gateway|504 Gateway Timeout", re.I)
MOTION_MARKERS = ("guarded_move.py", "ik_move.py", "gripper_cmd.py", "fjt_send.py", "skill_runner.py", "base_goto.py")


def walk(o):
    if isinstance(o, dict):
        yield o
        for v in o.values(): yield from walk(v)
    elif isinstance(o, list):
        for v in o: yield from walk(v)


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
    c = {"guarded_move": 0, "ik_move": 0, "gripper_cmd": 0, "fjt_send": 0, "skill_runner": 0, "rgbd_measure": 0, "cam_snap": 0}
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
    rows = []; seen = set()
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
            seen.add(key); rows.append(r)
    return rows


def first_motion_from_rollout(trial: Path):
    p = trial/"rollout.jsonl"
    if not p.exists(): return None
    start = None
    for line in p.open(errors="ignore"):
        line = line.strip()
        if not line.startswith("{"): continue
        try: d = json.loads(line)
        except Exception: continue
        ts = d.get("timestamp")
        t = None
        if ts:
            try: t = datetime.fromisoformat(ts.replace("Z", "+00:00"))
            except Exception: t = None
        if start is None and t is not None:
            start = t
        pl = d.get("payload") or {}
        if pl.get("type") == "function_call":
            args = str(pl.get("arguments") or "")
            if any(m in args for m in MOTION_MARKERS) and start is not None and t is not None:
                return round((t - start).total_seconds(), 2)
    return None


def leak_check(ws: Path):
    hits = []
    for p in ws.rglob("*"):
        if not p.is_file() or p.stat().st_size > 4_000_000: continue
        try: t = p.read_text(errors="ignore")
        except Exception: continue
        if "state_b64" in t or "scene_snapshot" in t or "mjSTATE_FULLPHYSICS" in t:
            hits.append(str(p.relative_to(ws)))
    return {"clean": not hits, "hits": hits}


def seed_workspace(template_dir: Path, cfg: dict, dest: Path):
    from openrua.sandbox import workspace as ows
    nr.NATIVE = ROOT/"native_openrua"
    shutil.rmtree(dest, ignore_errors=True)
    shutil.copytree(template_dir / "workspace", dest, ignore=shutil.ignore_patterns("__pycache__", "*.pyc"))
    ows.write_machine_manifest(cfg, dest/"machine.yaml")


def run_episode(tag, suite, scene, cfg, tl, out, env, proc, max_wall_min):
    t0 = time.time()
    ws = out/f"workspace_{tag}"
    seed_workspace(ROOT/"artifacts/final_eval"/f"template_{tag}", cfg, ws)
    tdir = out/tag; tdir.mkdir(parents=True, exist_ok=True)
    ch = tdir/"codex-home"; ch.mkdir(exist_ok=True)
    nr.write_codex_config(ch, PROVIDER)
    env["CODEX_HOME"] = str(ch)
    nr.rpc(proc, {"id": 900, "cmd": "gripper_mode", "mode": "legacy" if tag == "A" else "trusted"}, timeout=60)
    nr.rpc(proc, {"id": 901, "cmd": "record_prefix", "prefix": f"{suite}_s{scene.get('scene_idx','?')}_{tag}"}, timeout=60)
    restore = nr.rpc(proc, {"id": 902, "cmd": "scene_restore", **scene, "render_warmup_frames": 64}, timeout=240)
    obs = nr.rpc(proc, {"id": 903, "cmd": "scene_observe", "cameras": ["agentview", "robot0_eye_in_hand"], "warmup_frames": 64}, timeout=240)
    info = nr.run_agent(tdir, ws, tl, max_wall_min, env, ch, provider=PROVIDER)
    succ = nr.rpc(proc, {"id": 910, "cmd": "success"}, timeout=120)
    steps = nr.rpc(proc, {"id": 911, "cmd": "steps"}, timeout=60)

    rows = collect_receipts(ws)
    (tdir/"receipts_all.jsonl").write_text("\n".join(json.dumps(r, ensure_ascii=False) for r in rows) + ("\n" if rows else ""))
    opc = count_ops(tdir)
    vi = count_view_image(tdir)
    term = info.get("termination") or ""
    cmds = len((info.get("parsed") or {}).get("commands", []))
    infra = False
    if term.startswith("agent_exit_") and cmds == 0 and int(steps.get("steps") or 0) == 0:
        infra = True
    if (tdir/"transcript.jsonl").exists() and INFRA_PAT.search((tdir/"transcript.jsonl").read_text(errors="ignore")):
        infra = True

    row = {"tag": tag, "method": "original_harness" if tag == "A" else "P1d_G1", "suite": suite,
           "scene_idx": scene.get("scene_idx"), "scene_sha256": scene.get("sha256"),
           "success": bool(succ.get("success", False)),
           "success_end_state": bool(succ.get("success_end_state", False)),
           "success_at": succ.get("success_at"),
           "steps_total": steps.get("steps"),
           "wall_seconds": round(time.time() - t0, 3),
           "agent_wall_seconds": info.get("wall_seconds"),
           "termination": term,
           "num_turns": (info.get("rollout") or {}).get("token_count_events"),
           "num_commands": cmds,
           "tokens": ((info.get("rollout") or {}).get("usage") or {}),
           "view_image_calls": vi, "ops_counts": opc,
           "first_motion_seconds": first_motion_from_rollout(tdir),
           "readback_match": restore.get("readback_sha256") == scene.get("sha256"),
           "workspace_leak": leak_check(ws),
           "infra_failed": infra}
    (tdir/"result.json").write_text(json.dumps(row, indent=1, ensure_ascii=False))
    print(json.dumps({k: row[k] for k in ("tag","method","suite","scene_idx","success","steps_total","wall_seconds","termination","first_motion_seconds","infra_failed")}), flush=True)
    return row


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--suite", required=True)
    ap.add_argument("--scene-idx", type=int, required=True)
    ap.add_argument("--scenes-dir", default=str(ROOT/"artifacts/final_eval/scenes"))
    ap.add_argument("--out", required=True)
    ap.add_argument("--domain", type=int, required=True)
    ap.add_argument("--max-wall-min", type=float, default=20)
    args = ap.parse_args()

    out = Path(args.out).resolve(); out.mkdir(parents=True, exist_ok=True)
    scene = json.loads((Path(args.scenes_dir)/args.suite/f"scene_{args.scene_idx}.json").read_text())
    scene["scene_idx"] = args.scene_idx
    cfg = nr.compose_config(args.suite)
    nr.write_config_files(out, cfg)
    env, _ = nr.make_envs(args.domain)
    key = os.environ["SPACETIME_API_KEY"].rstrip("\r\n")
    env["SPACETIME_API_KEY"] = key
    (out/"tmp").mkdir(exist_ok=True); (out/"roslog").mkdir(exist_ok=True)
    env["TMPDIR"] = str(out/"tmp"); env["TMP"] = str(out/"tmp"); env["TEMP"] = str(out/"tmp")
    env["ROS_LOG_DIR"] = str(out/"roslog")
    tl = cfg["task"]["task_language"][args.suite.replace("capbench_", "")]

    proc, logf, boot = nr.start_bridge(args.suite, out/"config.yaml", out, args.domain, env,
                                       record=True, record_every=4, timeout=300)
    results = {}
    try:
        time.sleep(4)
        order = ["A", "B"] if args.scene_idx % 2 == 0 else ["B", "A"]
        for tag in order:
            results[tag] = run_episode(tag, args.suite, scene, cfg, tl, out, env, proc, args.max_wall_min)
    finally:
        nr.stop_bridge(proc, logf)

    pair = {"suite": args.suite, "scene_idx": args.scene_idx, "scene_sha256": scene.get("sha256"),
            "order": order, "A": results.get("A"), "B": results.get("B"),
            "pair_infra_failed": bool((results.get("A") or {}).get("infra_failed") or (results.get("B") or {}).get("infra_failed"))}
    (out/"pair_result.json").write_text(json.dumps(pair, indent=1, ensure_ascii=False))
    print("PAIR_DONE", json.dumps({"suite": args.suite, "scene_idx": args.scene_idx,
                                   "A_success": (results.get("A") or {}).get("success"),
                                   "B_success": (results.get("B") or {}).get("success"),
                                   "infra": pair["pair_infra_failed"]}), flush=True)


if __name__ == "__main__":
    main()