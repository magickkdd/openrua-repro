#!/usr/bin/env python3
"""Summarise full 5-scene variant runs vs same-path baseline (paired by suite+scene)."""
import json, statistics
from pathlib import Path
ROOT = Path("/media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro")
BASE = ROOT/"artifacts/var_runs"
SUITES = ["capbench_nut","capbench_twoarm_lift","capbench_handover"]
SCENES = ["scene_0","scene_1","scene_2","scene_3","scene_4"]
PAIR = {"G1-1_tf_drift":"G1_base","G1-3_ik_seed":"G1_base","P2-1_sync_closed":"P2_base","P2-2_ik_seed":"P2_base","P2-3_gap_closed":"P2_base"}
SKIPPED = {"G1-2_gap_closed":"smoke: no two-arm guarded_move call / gap evidence","G1-4_termination":"smoke: no visible termination-contract signal","P2-4_batch_loop":"smoke: steps 33 vs P2_base 558; no batch-stage evidence"}

def load(v, suite, scene):
    p = BASE/v/suite/scene/"result.json"
    if not p.exists(): return None
    return json.loads(p.read_text())

def med(xs):
    xs=[x for x in xs if x is not None]
    return round(statistics.median(xs),1) if xs else None

def main():
    print("=== Full 5-scene results per variant ===\n")
    for v in list(PAIR)+list(SKIPPED):
        rows=[load(v,s,sc) for s in SUITES for sc in SCENES]
        rows=[r for r in rows if r]
        done=len(rows)
        succ=sum(1 for r in rows if r["success"])
        print(f"{v}: episodes={done}/15 success={succ}")
    print("\n=== Paired vs baseline (per suite, 5 scenes) ===\n")
    for v,b in PAIR.items():
        print(f"-- {v} vs {b}")
        for s in SUITES:
            vr=[load(v,s,sc) for sc in SCENES]; br=[load(b,s,sc) for sc in SCENES]
            n=sum(1 for a,c in zip(vr,br) if a and c)
            vs=sum(1 for a in vr if a and a["success"]); bs=sum(1 for c in br if c and c["success"])
            vst=med([a["steps_total"] for a in vr if a]); bst=med([c["steps_total"] for c in br if c])
            vtu=med([a["num_turns"] for a in vr if a]); btu=med([c["num_turns"] for c in br if c])
            vwa=med([a["wall_seconds"] for a in vr if a]); bwa=med([c["wall_seconds"] for c in br if c])
            print(f"  {s:22} n={n:2} succ {vs} vs {bs} | steps med {vst} vs {bst} | turns {vtu} vs {btu} | wall {vwa} vs {bwa}")

if __name__ == "__main__":
    main()