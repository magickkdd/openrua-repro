#!/usr/bin/env python3
"""Build final-eval scene set: 7 tasks x 5 distinct scenes."""
import json, shutil, sys, time
from pathlib import Path
ROOT = Path("/media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro")
sys.path.insert(0, str(ROOT))
import native_runner as nr

OUT = ROOT/"artifacts/final_eval/scenes"
if OUT.exists(): shutil.rmtree(OUT)
OUT.mkdir(parents=True)
SRC = ROOT/"artifacts/p1_ab_scenes"

# copy existing 5 for 4 tasks, scene_0 for 3 tasks
for suite in ["capbench_nut","capbench_restack","capbench_twoarm_lift","capbench_handover"]:
    (OUT/suite).mkdir()
    for i in range(5):
        shutil.copy2(SRC/suite/f"scene_{i}.json", OUT/suite/f"scene_{i}.json")
for suite in ["capbench_lift","capbench_stack","capbench_wipe"]:
    (OUT/suite).mkdir()
    shutil.copy2(SRC/suite/"scene_0.json", OUT/suite/"scene_0.json")

# generate scene_1..4 for lift/stack/wipe
for suite in ["capbench_lift","capbench_stack","capbench_wipe"]:
    existing = [json.loads((OUT/suite/f"scene_{i}.json").read_text()) for i in range(1)]
    seen = {d["sha256"] for d in existing}
    cfg = nr.compose_config(suite)
    tmp = ROOT/"artifacts/final_eval/_gen"/suite
    tmp.mkdir(parents=True, exist_ok=True)
    nr.write_config_files(tmp, cfg)
    env, _ = nr.make_envs(205)
    proc, logf, _ = nr.start_bridge(suite, tmp/"config.yaml", tmp, 205, env, record=False, timeout=240)
    try:
        time.sleep(6)
        idx = 1
        seed = 14
        while idx < 5 and seed < 300:
            r = nr.rpc(proc, {"id": 300+seed, "cmd": "reset", "init_state_id": seed}, timeout=180)
            shot = nr.rpc(proc, {"id": 400+seed, "cmd": "scene_snapshot"}, timeout=180)
            if not shot.get("state_b64"):
                seed += 14; continue
            if shot["sha256"] not in seen:
                seen.add(shot["sha256"])
                scene = dict(shot)
                scene["source_seed"] = seed
                scene["task_suite"] = suite
                scene["native_root"] = str(ROOT/"native_openrua")
                scene["resample_attempts"] = 1
                (OUT/suite/f"scene_{idx}.json").write_text(json.dumps(scene, indent=2, ensure_ascii=False))
                print(suite, "scene", idx, "seed", seed, "sha", shot["sha256"][:14])
                idx += 1
            seed += 14
    finally:
        nr.stop_bridge(proc, logf)

# validate
for suite in ["capbench_nut","capbench_restack","capbench_twoarm_lift","capbench_handover","capbench_lift","capbench_stack","capbench_wipe"]:
    shas = [json.loads((OUT/suite/f"scene_{i}.json").read_text())["sha256"] for i in range(5)]
    print(suite, "n=", len(set(shas)), "unique" if len(set(shas))==5 else "DUP!")