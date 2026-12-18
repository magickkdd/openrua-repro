#!/usr/bin/env python3
"""Evaluate per-variant mechanism signals from smoke results."""
import json, math
from pathlib import Path
ROOT = Path("/media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro")
BASE = ROOT/"artifacts/var_runs"

def receipts(epdir):
    p = epdir/"receipts_all.jsonl"
    if not p.exists(): return []
    rows = []
    for l in p.read_text(errors="ignore").splitlines():
        if l.strip():
            try: rows.append(json.loads(l))
            except Exception: pass
    return rows

def main():
    variants = sorted([d.name for d in BASE.iterdir() if d.is_dir()])
    for v in variants:
        eps = sorted((BASE/v).glob("*/scene_0/result.json"))
        if not eps: continue
        agg = {"eps": 0, "steps": 0, "vi": 0, "gm": 0, "sk": 0}
        tf_rows = 0; tf_drift_steps = 0; pair_vals = []; gap_vals = 0; unav = 0
        ik_ok = 0; ik_fail = 0; sync_steps = 0; ratios = []
        for ep in eps:
            d = json.loads(ep.read_text())
            agg["eps"] += 1; agg["steps"] += (d.get("steps_total") or 0)
            agg["vi"] += (d.get("view_image_calls") or 0)
            ops = d.get("ops_counts") or {}
            agg["gm"] += ops.get("guarded_move", 0); agg["sk"] += ops.get("skill_runner", 0)
            for r in receipts(ep.parent):
                t = r.get("type"); st = r.get("status")
                if t == "sync_delta":
                    if r.get("drift_source") == "tf": tf_rows += 1
                    for s in r.get("steps") or []:
                        sync_steps += 1
                        if s.get("drifts"): tf_drift_steps += 1
                        if s.get("pair_drift") is not None: pair_vals.append(s["pair_drift"])
                        req = s.get("requested_chunk")
                        if req and s.get("drifts"):
                            rn = math.sqrt(sum(x*x for x in req))
                            for val in s["drifts"].values():
                                if rn > 0: ratios.append(val / rn)
                if t == "gripper":
                    if r.get("measured_gap_m") is not None: gap_vals += 1
                if t in ("ik_fjt",):
                    if st in ("DONE", "FJT_FAIL", "FK_FAIL"): ik_ok += 1
                    if st == "IK_FAIL": ik_fail += 1
                if st == "MEASUREMENT_UNAVAILABLE": unav += 1
        ratios.sort()
        med = round(ratios[len(ratios)//2], 2) if ratios else None
        print(f"== {v}: eps={agg['eps']} steps={agg['steps']} vi={agg['vi']} skills={agg['sk']}")
        print(f"   tf_rows={tf_rows} tf_drift_steps={tf_drift_steps} pair_vals={len(pair_vals)} med_ratio={med} gap_vals={gap_vals} unav={unav} ik_ok={ik_ok} ik_fail={ik_fail}")
        tail=[]
        for ep in eps:
            d = json.loads(ep.read_text())
            tail.append(f"{d['suite'].replace('capbench_','')}:{d.get('steps_total')}")
        print("   steps:", " ".join(tail))

if __name__ == "__main__":
    main()