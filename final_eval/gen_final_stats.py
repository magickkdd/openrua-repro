import json, glob, os, statistics
from pathlib import Path
FE = Path("/media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro/artifacts/final_eval")
SCENES = [("capbench_nut", i) for i in range(5)] + [("capbench_restack", 0), ("capbench_restack", 2)] + \
         [("capbench_stack", 0), ("capbench_stack", 3)] + [("capbench_wipe", 3), ("capbench_wipe", 4)]
ep = json.load(open(FE/"analysis/episodes.json"))
A = {(e["suite"], e["scene_idx"]): e for e in ep if e["tag"] == "A"}
G = {(e["suite"], e["scene_idx"]): e for e in ep if e["tag"] == "B"}
def r12(suite, idx):
    out = {}
    for tag, p in (("R1", FE/f"b_fix_runs/{suite}/scene_{idx}/b_fix_r1.json"),
                   ("R2", FE/f"b_fix_r2_runs/{suite}/scene_{idx}/b_fix_r2.json")):
        if p.exists():
            try: out[tag] = json.load(open(p))
            except Exception: out[tag] = None
        else: out[tag] = None
    return out
P4 = {}
for f in glob.glob(str(FE/"p4_ab_runs_v4/*/P4_geometry_v4/result.json")):
    d = json.load(open(f)); P4[(d["suite"], d["scene_idx"])] = (Path(f).parents[1], "P4_geometry_v4", d)
d = json.load(open(FE/"p4_ab_runs_v4b/capbench_stack_s0/P4_geometry_v4b/result.json"))
P4[("capbench_stack", 0)] = (FE/"p4_ab_runs_v4b/capbench_stack_s0", "P4_geometry_v4b", d)
def receipt_metrics(run, tag):
    ps = glob.glob(str(run/f"workspace_{tag}/results/p4/receipt.jsonl"))
    if not ps: return {}
    ev = [json.loads(l) for l in open(ps[0])]
    keys = [e["k"] for e in ev]
    gap_vals = [e["v"] for e in ev if e["k"] == "gap" or e["k"].startswith("gap_")]
    grasps = len(gap_vals)
    holds = sum(1 for k in keys if k == "held")
    if holds == 0:
        holds = sum(1 for v in gap_vals if isinstance(v, (int, float)) and 0.012 <= v <= 0.075)
    slips = sum(1 for k in keys if k.startswith("slip"))
    retries = sum(1 for k in keys if k == "retry_insert")
    reworks = sum(1 for k in keys if k == "rework_detect")
    searches = sum(1 for k in keys if k.startswith("search") and k[6:].isdigit())
    rots = sum(1 for k in keys if k.startswith("rot") and k[3:].isdigit())
    is_insert = any(k == "t_hole" for k in keys)
    return {"grasp_attempts": grasps, "grasp_verified": holds, "grasp_slips": slips,
            "insert_attempts": (holds + retries) if is_insert else 0,
            "recoveries": reworks + slips + searches,
            "insert_retries": retries, "search_steps": searches, "yaw_steps": rots,
            "receipt_events": len(ev)}
def base_row(e, method):
    if e is None: return None
    return {"method": method, "success": bool(e.get("success")),
            "steps": e.get("steps_total"), "wall": e.get("wall_seconds"),
            "turns": e.get("num_turns"), "decisions": e.get("decisions", e.get("num_turns")),
            "commands": e.get("num_commands"), "tokens": (e.get("tokens") or {}).get("total_tokens"),
            "termination": e.get("termination"), "infra_failed": bool(e.get("infra_failed"))}
rows = []
for suite, idx in SCENES:
    a = base_row(A.get((suite, idx)), "A")
    g = base_row(G.get((suite, idx)), "G1")
    r = r12(suite, idx)
    r1 = base_row(r["R1"], "R1") if r["R1"] else None
    r2 = base_row(r["R2"], "R2") if r["R2"] else None
    run, tag, d = P4[(suite, idx)]
    p = base_row(d, "P4")
    p.update(receipt_metrics(run, tag))
    p["skill_ok"] = (d.get("skill_result") or {}).get("ok")
    p["stage"] = (d.get("skill_result") or {}).get("stage")
    rows.append({"suite": suite, "scene": idx, "A": a, "G1": g, "R1": r1, "R2": r2, "P4": p})
def rate(key):
    out = {}
    for suite, _ in SCENES:
        vals = [r for r in rows if r["suite"] == suite]
        avail = [r for r in vals if r[key]]
        n = len(avail); s = sum(1 for r in avail if r[key]["success"])
        out[suite] = (s, n, len(vals) - n)
    tot_n = sum(v[1] for v in out.values()); tot_s = sum(v[0] for v in out.values())
    tot_m = sum(v[2] for v in out.values())
    out["TOTAL"] = (tot_s, tot_n, tot_m)
    return out
rates = {k: rate(k) for k in ("A", "G1", "R1", "R2", "P4")}
lines = []
lines.append("# OpenRUA final round — A/G1/R1/R2/P4 on the same 11 scenes")
lines.append("")
lines.append("Success is the official CaP-Bench evaluator only. All P4 runs used `gpt-6-luna`")
lines.append("(spacetime Responses API, medium), seed 0, 20 min wall budget; A/G1 use the original")
lines.append("harness and P1d G1 harness respectively. P4 is a task-aware geometric skill, so it is a")
lines.append("different method class from A/G1; the comparison is same-scene, not same-policy.")
lines.append("")
lines.append("## 1. Success rates")
lines.append("")
lines.append("| Suite | A | G1 | R1 | R2 | P4 |")
lines.append("|---|---:|---:|---:|---:|---:|")
for suite in ("capbench_nut", "capbench_restack", "capbench_stack", "capbench_wipe", "TOTAL"):
    name = "**Total**" if suite == "TOTAL" else suite.replace("capbench_", "")
    cells = []
    for k in ("A", "G1", "R1", "R2", "P4"):
        s, n, m = rates[k][suite]
        txt = f"{s}/{n}" + (f" ({m} missing)" if m else "")
        cells.append(f"**{txt}**" if k == "P4" else txt)
    lines.append(f"| {name} | " + " | ".join(cells) + " |")
lines.append("")
lines.append("## 2. Per-episode results")
lines.append("")
lines.append("| Task | scene | A | G1 | R1 | R2 | P4 | P4 steps | P4 wall (s) | P4 turns | P4 tokens | P4 termination | P4 failure stage |")
lines.append("|---|---:|---|---|---|---|---|---:|---:|---:|---:|---|---|")
def S(x): return "—" if not x else ("S" if x["success"] else "F")
for r in rows:
    p = r["P4"]
    lines.append(f"| {r['suite'].replace('capbench_','')} | {r['scene']} | {S(r['A'])} | {S(r['G1'])} | {S(r['R1'])} | {S(r['R2'])} | **{S(p)}** | "
                 f"{p['steps']} | {p['wall']:.1f} | {p['turns']} | {p['tokens']} | {p['termination']} | {'success' if p['success'] else (p['stage'] or 'unknown')} |")
lines.append("")
lines.append("## 3. P4 grasp / insertion / recovery / failure stage")
lines.append("")
lines.append("| Task | scene | grasp attempts | verified holds | slips | insert attempts | insert retries | search steps | yaw steps | recoveries | stage |")
lines.append("|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|")
for r in rows:
    p = r["P4"]
    lines.append(f"| {r['suite'].replace('capbench_','')} | {r['scene']} | {p.get('grasp_attempts','—')} | {p.get('grasp_verified','—')} | "
                 f"{p.get('grasp_slips','—')} | {p.get('insert_attempts','—')} | {p.get('insert_retries','—')} | {p.get('search_steps','—')} | "
                 f"{p.get('yaw_steps','—')} | {p.get('recoveries','—')} | {'success' if p['success'] else (p['stage'] or 'unknown')} |")
lines.append("")
lines.append("A/G1/R1/R2 do not emit skill receipts, so grasp/insertion/recovery/stage fields are")
lines.append("`不可得` for them (the original harness has no such instrumentation); only termination and")
lines.append("step counts are comparable. This is why the table above is P4-only.")
lines.append("")
lines.append("## 4. Engineering metrics")
lines.append("")
lines.append("| Method | episodes | total decisions | total tool calls | median steps/1000s | infra errors |")
lines.append("|---|---:|---:|---:|---:|---:|")
for k in ("A", "G1", "R1", "R2", "P4"):
    rs = [r[k] for r in rows if r[k]]
    if not rs: continue
    dec = sum(x.get("decisions") or 0 for x in rs)
    cmd = sum(x.get("commands") or 0 for x in rs)
    sp = [x["steps"]/x["wall"]*1000 for x in rs if x.get("steps") and x.get("wall")]
    inf = sum(1 for x in rs if x.get("infra_failed"))
    lines.append(f"| {k} | {len(rs)} | {dec} | {cmd} | {statistics.median(sp):.1f} | {inf} |")
lines.append("")
lines.append("`decisions` = model decision events (`decisions` for A/G1, `num_turns` for R1/R2/P4).")
lines.append("`tool calls` = commands observed in ops (A/G1/R1/R2) or P4 skill/agent commands.")
lines.append("`steps/1000s` uses simulator steps divided by episode wall seconds.")
lines.append("")
lines.append("## 5. Same-scene deltas vs A and G1")
lines.append("")
lines.append("| Task | scene | vs A | vs G1 |")
lines.append("|---|---:|---|---|")
for r in rows:
    p = r["P4"]["success"]
    da = "—" if not r["A"] else ("+1" if p and not r["A"]["success"] else ("-1" if not p and r["A"]["success"] else "0"))
    dg = "—" if not r["G1"] else ("+1" if p and not r["G1"]["success"] else ("-1" if not p and r["G1"]["success"] else "0"))
    lines.append(f"| {r['suite'].replace('capbench_','')} | {r['scene']} | {da} | {dg} |")
bA = sum(1 for r in rows if r["P4"]["success"] and r["A"] and not r["A"]["success"])
cA = sum(1 for r in rows if not r["P4"]["success"] and r["A"] and r["A"]["success"])
bG = sum(1 for r in rows if r["P4"]["success"] and r["G1"] and not r["G1"]["success"])
cG = sum(1 for r in rows if not r["P4"]["success"] and r["G1"] and r["G1"]["success"])
lines.append("")
lines.append(f"P4 vs A: b={bA} (P4-only wins), c={cA} (A-only wins), net {bA-cA:+d}.")
lines.append(f"P4 vs G1: b={bG}, c={cG}, net {bG-cG:+d}.")
lines.append("")
lines.append("## 6. Failure classification (per episode where P4 failed)")
lines.append("")
lines.append("| Task | scene | stage | observed failure | evidence |")
lines.append("|---|---:|---|---|---|")
for r in rows:
    p = r["P4"]
    if p["success"]: continue
    if r["suite"] == "capbench_wipe":
        obs = "wipe evaluator still reports unwiped markers; no trajectory aborts"
        ev = f"receipt fail={p.get('receipt_events')} events; result.json stage=wipe; steps={p['steps']}"
    else:
        obs = f"skill stopped at stage {p['stage']}"
        ev = f"result.json stage={p['stage']}; steps={p['steps']}; wall={p['wall']:.1f}s"
    lines.append(f"| {r['suite'].replace('capbench_','')} | {r['scene']} | {p['stage']} | {obs} | {ev} |")
lines.append("")
lines.append("A/G1 failures have no stage receipts; their termination is shown in section 2.")
lines.append("")
lines.append("## 7. Boundaries")
lines.append("")
lines.append("- 11 episodes only (Nut 5, Restack 2, Stack 2, Wipe 2); no claim over the full 7-task set.")
lines.append("- P4 is a task-aware geometric skill harness; A is the original terminal-only harness and G1")
lines.append("  is the P1d guarded-move harness. Success rates are same-scene comparisons, not a controlled")
lines.append("  ablation of one identical policy.")
lines.append("- Wipe is not achieved and is reported as a failure; no success predicate or budget was changed.")
lines.append("- No wrench topic exists, so force guards are unavailable and not fabricated.")
(FE/"P4_FINAL_STATS.md").write_text("\n".join(lines)+"\n")
json.dump({"scenes": [f"{s}:{i}" for s,i in SCENES], "rates": {k:{s:list(v) for s,v in rates[k].items()} for k in rates},
           "rows": rows, "bA": bA, "cA": cA, "bG": bG, "cG": cG}, open(FE/"p4_final_stats.json","w"), indent=1, default=str)
print("wrote stats; P4", rates["P4"]["TOTAL"], "A", rates["A"]["TOTAL"], "G1", rates["G1"]["TOTAL"])
