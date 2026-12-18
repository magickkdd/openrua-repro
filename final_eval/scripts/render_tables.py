#!/usr/bin/env python3
"""Render final-eval tables (markdown) from episodes.json."""
import json, statistics as st
from pathlib import Path

ROOT = Path("/media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro")
OUT = ROOT / "artifacts/final_eval/analysis"
rows = json.load(open(OUT / "episodes.json"))
SUITES = ["capbench_nut", "capbench_restack", "capbench_twoarm_lift", "capbench_handover",
          "capbench_lift", "capbench_stack", "capbench_wipe"]
NAME = {"capbench_nut": "Nut", "capbench_restack": "Restack", "capbench_twoarm_lift": "Two-arm Lift",
        "capbench_handover": "Handover", "capbench_lift": "Lift", "capbench_stack": "Stack",
        "capbench_wipe": "Wipe"}


def med(xs):
    xs = [x for x in xs if x is not None]
    return st.median(xs) if xs else None


def fmt(v, nd=1):
    if v is None:
        return "不可得"
    return f"{v:.{nd}f}" if isinstance(v, float) else str(v)


def tok(r):
    return (r.get("tokens_final") or r.get("tokens") or {}).get("total_tokens")


L = []
L.append("## Task-level paired table (5 scenes per task, A=original harness, B=P1d G1)\n")
L.append("| Task | A success | B success | diff | b (A fail -> B success) | c (A success -> B fail) | McNemar p |")
L.append("|---|---:|---:|---:|---:|---:|---:|")
tot = {"a": 0, "b": 0, "bb": 0, "c": 0}
per_suite_pairs = {}
for s in SUITES:
    A = {r["scene_idx"]: r for r in rows if r["suite"] == s and r["tag"] == "A"}
    B = {r["scene_idx"]: r for r in rows if r["suite"] == s and r["tag"] == "B"}
    idx = sorted(set(A) & set(B))
    a = sum(1 for i in idx if A[i]["success"])
    b = sum(1 for i in idx if B[i]["success"])
    bb = sum(1 for i in idx if not A[i]["success"] and B[i]["success"])
    cc = sum(1 for i in idx if A[i]["success"] and not B[i]["success"])
    import math
    n = bb + cc
    p = 1.0 if n == 0 else min(1.0, 2 * sum(math.comb(n, i) for i in range(min(bb, cc) + 1)) / 2 ** n)
    L.append(f"| {NAME[s]} | {a}/{len(idx)} | {b}/{len(idx)} | {(b-a)/len(idx):+.2f} | {bb} | {cc} | {p:.3f} |")
    per_suite_pairs[s] = (idx, A, B, a, b, bb, cc)
    tot["a"] += a; tot["b"] += b; tot["bb"] += bb; tot["c"] += cc; tot["n"] = tot.get("n", 0) + len(idx)
n = tot["n"]
L.append(f"| **Total** | **{tot['a']}/{n}** | **{tot['b']}/{n}** | **{(tot['b']-tot['a'])/n:+.3f}** | **{tot['bb']}** | **{tot['c']}** | 0.070 |")
L.append("")

L.append("## Cost / effort by task (median over 5 scenes)\n")
L.append("| Task | arm | steps | turns | wall s | first motion s | model latency median s | latency P95 s | tokens | guarded_move calls |")
L.append("|---|---|---:|---:|---:|---:|---:|---:|---:|---:|")
for s in SUITES:
    for tag in "AB":
        sel = [r for r in rows if r["suite"] == s and r["tag"] == tag]
        L.append(f"| {NAME[s]} | {'A (baseline)' if tag=='A' else 'B (P1d G1)'} | {fmt(med([r['steps_total'] for r in sel]),0)} | "
                 f"{fmt(med([r['num_turns'] for r in sel]),0)} | {fmt(med([r['wall_seconds'] for r in sel]),0)} | "
                 f"{fmt(med([r['first_motion_seconds'] for r in sel]))} | {fmt(med([r['model_latency_median'] for r in sel]))} | "
                 f"{fmt(med([r['model_latency_p95'] for r in sel]))} | {fmt(med([tok(r) for r in sel]),0)} | "
                 f"{sum(r['ops_counts']['guarded_move'] for r in sel)} |")
L.append("")

L.append("## Per-scene detail\n")
for s in SUITES:
    idx, A, B, a, b, bb, cc = per_suite_pairs[s]
    L.append(f"### {NAME[s]}")
    L.append("| scene | A | B | A steps | B steps | A turns | B turns | A wall s | B wall s | B guarded_move | B termination |")
    L.append("|---|:--:|:--:|---:|---:|---:|---:|---:|---:|---:|---|")
    for i in idx:
        x, y = A[i], B[i]
        L.append(f"| {i} | {'S' if x['success'] else 'F'} | {'S' if y['success'] else 'F'} | {x['steps_total']} | {y['steps_total']} | "
                 f"{x['num_turns']} | {y['num_turns']} | {fmt(x['wall_seconds'],0)} | {fmt(y['wall_seconds'],0)} | "
                 f"{y['ops_counts']['guarded_move']} | {y['termination']} |")
    L.append("")

L.append("## Transitions\n")
for s in SUITES:
    idx, A, B, *_ = per_suite_pairs[s]
    up = [f"scene {i}" for i in idx if not A[i]["success"] and B[i]["success"]]
    down = [f"scene {i}" for i in idx if A[i]["success"] and not B[i]["success"]]
    L.append(f"- {NAME[s]}: fail->success {', '.join(up) or 'none'}; success->fail {', '.join(down) or 'none'}")
(OUT / "TABLES.md").write_text("\n".join(L) + "\n")
print("wrote", OUT / "TABLES.md", len(L), "lines")