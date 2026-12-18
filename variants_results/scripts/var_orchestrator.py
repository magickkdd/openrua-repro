#!/usr/bin/env python3
"""Global orchestrator: run variant episodes with global API concurrency and isolation."""
from __future__ import annotations
import argparse, json, os, subprocess, sys, time
from collections import deque
from pathlib import Path

ROOT = Path("/media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro")
PY = "/home/czx/venvs/spar-l0/bin/python"
RUNNER = str(ROOT/"artifacts/var_runner.py")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--jobs", required=True)
    ap.add_argument("--max-parallel", type=int, default=3)
    ap.add_argument("--log", required=True)
    ap.add_argument("--max-attempts", type=int, default=4)
    args = ap.parse_args()

    jobs = json.loads(Path(args.jobs).read_text())
    logp = Path(args.log); logp.parent.mkdir(parents=True, exist_ok=True)
    statep = logp.with_suffix(".state.json")

    def log(msg):
        line = time.strftime("%Y-%m-%d %H:%M:%S ") + msg
        print(line, flush=True)
        with open(logp, "a") as f: f.write(line + "\n")

    pending = deque()
    for j in jobs:
        res = Path(j["out"])/"result.json"
        if res.exists():
            log(f"SKIP completed {j['variant']} {j['suite']} {j['scene_id']}")
            continue
        pending.append({"job": j, "attempt": 0})

    free_domains = list(range(150, 221))
    running = {}   # pid -> dict
    max_par = args.max_parallel
    completed = 0
    infra_count = 0
    t0 = time.time()

    def write_state():
        st = {"pending": len(pending), "running": len(running), "completed": completed,
              "infra": infra_count, "max_parallel": max_par,
              "elapsed_min": round((time.time()-t0)/60, 1),
              "running_jobs": [{"variant": v["job"]["variant"], "suite": v["job"]["suite"], "pid": v["proc"].pid} for v in running.values()]}
        statep.write_text(json.dumps(st, indent=1))

    while pending or running:
        while pending and len(running) < max_par and free_domains:
            item = pending.popleft()
            job = item["job"]
            out = Path(job["out"]); out.mkdir(parents=True, exist_ok=True)
            # clear previous result markers (only when re-attempt)
            for f in ("result.json", "infra_result.json"):
                fp = out/f
                if fp.exists(): fp.unlink()
            dom = free_domains.pop(0)
            args_l = [PY, RUNNER, "--variant", job["variant"], "--suite", job["suite"],
                      "--scene", job["scene"], "--out", str(out), "--domain", str(dom),
                      "--max-wall-min", str(job.get("max_wall_min", 40))]
            if job.get("force_skill"):
                args_l.append("--force-skill")
            if job.get("jitter"):
                args_l += ["--jitter", str(job["jitter"])]
            inner = "mount -t tmpfs tmpfs /tmp && exec " + " ".join(args_l)
            cmd = ["unshare", "-rm", "bash", "-c", inner]
            logf = open(out/".stdout.log", "w")
            p = subprocess.Popen(cmd, stdout=logf, stderr=subprocess.STDOUT)
            running[p.pid] = {"proc": p, "job": job, "attempt": item["attempt"], "domain": dom, "t0": time.time(), "logf": logf}
            log(f"START {job['variant']} {job['suite']} {job['scene_id']} domain={dom} attempt={item['attempt']}")
            write_state()

        for pid in list(running):
            ent = running[pid]
            rc = ent["proc"].poll()
            if rc is None: continue
            ent["logf"].close()
            out = Path(ent["job"]["out"])
            free_domains.append(ent["domain"]); free_domains.sort()
            res = None
            rp = out/"result.json"
            if rp.exists():
                try: res = json.loads(rp.read_text())
                except Exception: res = None
            dur = round((time.time()-ent["t0"])/60, 1)
            if res is None:
                # crashed or infra marker
                ir = out/"infra_result.json"
                infra = True
                if ir.exists():
                    try:
                        r2 = json.loads(ir.read_text()); infra = bool(r2.get("infra_failed", True))
                    except Exception: pass
                log(f"END {ent['job']['variant']} {ent['job']['suite']} {ent['job']['scene_id']} rc={rc} NO_RESULT dur={dur}m")
                if ent["attempt"] + 1 < args.max_attempts:
                    pending.append({"job": ent["job"], "attempt": ent["attempt"]+1})
                    log(f"REQUEUE {ent['job']['variant']} {ent['job']['suite']} {ent['job']['scene_id']} attempt={ent['attempt']+1}")
            elif res.get("infra_failed"):
                infra_count += 1
                max_par = max(1, max_par - 1)
                log(f"INFRA {ent['job']['variant']} {ent['job']['suite']} {ent['job']['scene_id']} rc={rc} dur={dur}m -> lower concurrency to {max_par}")
                if ent["attempt"] + 1 < args.max_attempts:
                    pending.append({"job": ent["job"], "attempt": ent["attempt"]+1})
                    log(f"REQUEUE {ent['job']['variant']} {ent['job']['suite']} {ent['job']['scene_id']} attempt={ent['attempt']+1}")
            else:
                completed += 1
                log(f"DONE {ent['job']['variant']} {ent['job']['suite']} {ent['job']['scene_id']} success={res.get('success')} steps={res.get('steps_total')} turns={res.get('num_turns')} wall={res.get('wall_seconds')} dur={dur}m view_img={res.get('view_image_calls')}")
            del running[pid]
            write_state()
        time.sleep(2)

    log(f"ALL_DONE completed={completed} infra={infra_count} elapsed={(time.time()-t0)/60:.1f}m")
    write_state()


if __name__ == "__main__":
    main()