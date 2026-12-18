#!/usr/bin/env python3
"""Mechanism metrics over all variants episodes (all scenes)."""
import json, math, statistics
from pathlib import Path
ROOT = Path("/media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro")
B = ROOT/"artifacts/var_runs"

def receipts(ep):
    p = ep/"receipts_all.jsonl"
    rows=[]
    if p.exists():
        for l in p.read_text(errors="ignore").splitlines():
            if l.strip():
                try: rows.append(json.loads(l))
                except Exception: pass
    return rows

variants = sorted([d.name for d in B.iterdir() if d.is_dir()])
for v in variants:
    eps = sorted((B/v).glob("*/scene_*/result.json"))
    if not eps: continue
    n=len(eps); succ=0; steps=[]; turns=[]; wall=[]; vi=0; gm=0; sk=0
    tf_rows=0; drift_steps=0; ratios=[]; gap_sync=0; gap_grip=0; unav=0; ik_ok=0; ik_fail=0
    for ep in eps:
        d=json.loads(ep.read_text())
        succ += 1 if d["success"] else 0
        steps.append(d.get("steps_total") or 0); turns.append(d.get("num_turns") or 0); wall.append(d.get("wall_seconds") or 0)
        vi += d.get("view_image_calls") or 0
        ops=d.get("ops_counts") or {}
        gm += ops.get("guarded_move",0); sk += ops.get("skill_runner",0)
        for r in receipts(ep.parent):
            t=r.get("type"); st=r.get("status")
            if t=="sync_delta":
                if r.get("drift_source")=="tf": tf_rows+=1
                for s in r.get("steps") or []:
                    if s.get("drifts"): drift_steps += 1
                    if s.get("pair_drift") is not None: pass
                    req=s.get("requested_chunk")
                    dr=s.get("drifts") or {}
                    if req and dr:
                        rn=math.sqrt(sum(x*x for x in req))
                        for val in dr.values():
                            if rn>0: ratios.append(val/rn)
                    for g in (s.get("grippers") or {}).values():
                        if g is not None: gap_sync+=1
            if t=="gripper" and r.get("measured_gap_m") is not None: gap_grip+=1
            if st=="MEASUREMENT_UNAVAILABLE": unav+=1
            if t=="ik_fjt":
                if st in ("DONE","FJT_FAIL","FK_FAIL"): ik_ok+=1
                if st=="IK_FAIL": ik_fail+=1
    ratios.sort()
    med=round(ratios[len(ratios)//2],2) if ratios else None
    print(f"{v:20} n={n:2} succ={succ} med_steps={statistics.median(steps):5.0f} med_turns={statistics.median(turns):4.0f} med_wall={statistics.median(wall):5.0f} vi={vi:3} gm={gm:3} sk={sk:3} tf_rows={tf_rows:3} drift_steps={drift_steps:4} med_ratio={med} gap_sync={gap_sync:4} gap_grip={gap_grip:3} unav={unav} ik_ok={ik_ok:3} ik_fail={ik_fail:2}")