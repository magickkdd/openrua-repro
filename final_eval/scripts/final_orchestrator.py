#!/usr/bin/env python3
"""Global orchestrator for the final paired A/B evaluation (35 pairs)."""
from __future__ import annotations
import argparse, json, os, subprocess, sys, time
from collections import deque
from pathlib import Path

ROOT = Path("/media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro")
PY = "/home/czx/venvs/spar-l0/bin/python"
RUNNER = str(ROOT/"artifacts/final_eval/final_ab_runner.py")
SCENES = ROOT/"artifacts/final_eval/scenes"
SUITES = ["capbench_nut","capbench_restack","capbench_twoarm_lift","capbench_handover","capbench_lift","capbench_stack","capbench_wipe"]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--max-parallel", type=int, default=3)
    ap.add_argument("--wall-min", type=float, default=20)
    ap.add_argument("--log", default=str(ROOT/"artifacts/final_eval/orch.log"))
    ap.add_argument("--max-attempts", type=int, default=4)
    ap.add_argument("--out-root", default=str(ROOT/"artifacts/final_eval/runs"))
    args = ap.parse_args()

    logp = Path(args.log); logp.parent.mkdir(parents=True, exist_ok=True)
    statep = logp.with_suffix(".state.json")

    def log(msg):
        line = time.strftime("%Y-%m-%d %H:%M:%S ") + msg
        print(line, flush=True)
        with open(logp, "a") as f: f.write(line + "\n")

    jobs = []
    for suite in SUITES:
        for idx in range(5):
            jobs.append({"suite": suite, "scene_idx": idx,
                         "out": str(Path(args.out_root)/suite/f"scene_{idx}")})

    pending = deque()
    for j in jobs:
        if (Path(j["out"])/"pair_result.json").exists():
            log(f"SKIP completed {j['suite']} scene_{j['scene_idx']}"); continue
        pending.append({"job": j, "attempt": 0})

    free_domains = list(range(150, 221))
    running = {}
    max_par = args.max_parallel
    completed = 0; infra_count = 0
    t0 = time.time()

    def write_state():
        statep.write_text(json.dumps({"pending": len(pending), "running": len(running),
            "completed": completed, "infra": infra_count, "max_parallel": max_par,
            "elapsed_min": round((time.time()-t0)/60, 1)}, indent=1))

    while pending or running:
        while pending and len(running) < max_par and free_domains:
            item = pending.popleft(); job = item["job"]
            out = Path(job["out"]); out.mkdir(parents=True, exist_ok=True)
            for f in ("pair_result.json",):
                fp = out/f
                if fp.exists(): fp.unlink()
            dom = free_domains.pop(0)
            args_l = [PY, RUNNER, "--suite", job["suite"], "--scene-idx", str(job["scene_idx"]),
                      "--out", str(out), "--domain", str(dom), "--max-wall-min", str(args.wall_min)]
            inner = "mount -t tmpfs tmpfs /tmp && exec " + " ".join(args_l)
            cmd = ["unshare", "-rm", "bash", "-c", inner]
            logf = open(out/".stdout.log", "w")
            p = subprocess.Popen(cmd, stdout=logf, stderr=subprocess.STDOUT)
            running[p.pid] = {"proc": p, "job": job, "attempt": item["attempt"], "domain": dom, "t0": time.time(), "logf": logf}
            log(f"START {job['suite']} scene_{job['scene_idx']} domain={dom} attempt={item['attempt']}")
            write_state()
        for pid in list(running):
            ent = running[pid]; rc = ent["proc"].poll()
            if rc is None: continue
            ent["logf"].close()
            out = Path(ent["job"]["out"])
            free_domains.append(ent["domain"]); free_domains.sort()
            pair = None
            pp = out/"pair_result.json"
            if pp.exists():
                try: pair = json.loads(pp.read_text())
                except Exception: pair = None
            dur = round((time.time()-ent["t0"])/60, 1)
            if pair is None:
                log(f"END-NO-PAIR {ent['job']['suite']} scene_{ent['job']['scene_idx']} rc={rc} dur={dur}m")
                if ent["attempt"]+1 < args.max_attempts:
                    pending.append({"job": ent["job"], "attempt": ent["attempt"]+1})
                    log(f"REQUEUE {ent['job']['suite']} scene_{ent['job']['scene_idx']} attempt={ent['attempt']+1}")
            elif pair.get("pair_infra_failed"):
                infra_count += 1
                max_par = max(1, max_par-1)
                log(f"INFRA-PAIR {ent['job']['suite']} scene_{ent['job']['scene_idx']} -> lower concurrency {max_par}")
                if ent["attempt"]+1 < args.max_attempts:
                    pending.append({"job": ent["job"], "attempt": ent["attempt"]+1})
                    log(f"REQUEUE {ent['job']['suite']} scene_{ent['job']['scene_idx']} attempt={ent['attempt']+1}")
            else:
                completed += 1
                a=pair["A"]; b=pair["B"]
                log(f"DONE {ent['job']['suite']} scene_{ent['job']['scene_idx']} A={a['success']} B={b['success']} As={a['steps_total']} Bs={b['steps_total']} dur={dur}m")
            del running[pid]; write_state()
        time.sleep(2)
    log(f"ALL_DONE completed={completed} infra={infra_count} elapsed={(time.time()-t0)/60:.1f}m")
    write_state()


if __name__ == "__main__":
    main()