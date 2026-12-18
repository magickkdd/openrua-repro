#!/usr/bin/env python3
"""Summarise var_runs results and evaluate per-variant expected signals."""
import json, sys
from pathlib import Path
ROOT = Path("/media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro")
base = ROOT/"artifacts/var_runs"

def load():
    rows = []
    for p in sorted(base.rglob("result.json")):
        try: d = json.loads(p.read_text())
        except Exception: continue
        d["_path"] = str(p)
        rows.append(d)
    return rows

def main():
    rows = load()
    if not rows: print("no results yet"); return
    by = {}
    for d in rows: by.setdefault(d["variant"], []).append(d)
    print(f"{'variant':20} {'suite':26} {'succ':5} {'steps':>5} {'turns':>4} {'wall':>6} {'vi':>3} {'gm':>3} {'sk':>3} {'rec':>3} {'src':22} {'pair':>4} {'gap':>4} {'unav':>4} {'ikfail':>5}")
    for v in sorted(by):
        for d in sorted(by[v], key=lambda x: x["suite"]):
            rs = d.get("receipt_summary") or {}
            ops = d.get("ops_counts") or {}
            src = ",".join(f"{k}:{vv}" for k, vv in (rs.get("drift_sources") or {}).items())
            print(f"{v:20} {d['suite']:26} {str(d['success']):5} {str(d['steps_total']):>5} {str(d['num_turns']):>4} {round(d['wall_seconds']):>6} {str(d.get('view_image_calls')):>3} {ops.get('guarded_move',0):>3} {ops.get('skill_runner',0):>3} {rs.get('n_rows',0):>3} {src[:22]:22} {rs.get('n_pair_drift',0):>4} {rs.get('n_gap_measured',0):>4} {rs.get('n_measurement_unavailable',0):>4} {rs.get('n_ik_fail',0):>5}")

if __name__ == "__main__":
    main()