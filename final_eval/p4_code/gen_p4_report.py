import json, glob, os, statistics
from pathlib import Path
FE = Path("/media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro/artifacts/final_eval")
ep = json.load(open(FE/"analysis/episodes.json"))
A = {(e["suite"], e["scene_idx"]): e for e in ep if e["tag"] == "A"}
B = {(e["suite"], e["scene_idx"]): e for e in ep if e["tag"] == "B"}
p4 = {}
for f in sorted(glob.glob(str(FE/"p4_ab_runs_v4/*/P4_geometry_v4/result.json"))):
    d = json.load(open(f)); p4[(d["suite"], d["scene_idx"])] = (Path(f).parents[1], d)
d = json.load(open(FE/"p4_ab_runs_v4b/capbench_stack_s0/P4_geometry_v4b/result.json"))
p4[(d["suite"], d["scene_idx"])] = (FE/"p4_ab_runs_v4b/capbench_stack_s0", d)
def r1r2(suite, idx):
    out = {}
    f1 = FE/f"b_fix_runs/{suite}/scene_{idx}/b_fix_r1.json"
    f2 = FE/f"b_fix_r2_runs/{suite}/scene_{idx}/b_fix_r2.json"
    for name, f in (("R1", f1), ("R2", f2)):
        if f.exists():
            try:
                x = json.load(open(f)); out[name] = bool(x.get("success"))
            except Exception: out[name] = None
    return out
def stats(run_dir, tag):
    ps = glob.glob(str(run_dir/f"workspace_{tag}/results/p4/receipt.jsonl"))
    if not ps: return {}
    ev = [json.loads(l) for l in open(ps[0])]
    keys = [e["k"] for e in ev]
    return {"receipt_events": len(ev),
            "grasp_candidates": sum(1 for k in keys if k.startswith("gap")),
            "slips": sum(1 for k in keys if k.startswith("slip")),
            "rework": sum(1 for k in keys if k == "rework_detect"),
            "retries": sum(1 for k in keys if k == "retry_insert"),
            "rot_steps": sum(1 for k in keys if k.startswith("rot")),
            "search_steps": sum(1 for k in keys if k.startswith("search") and k != "search_found"),
            "ik_fail": sum(1 for k in keys if k.startswith(("pre", "grasp", "above", "at_")) and False)}
rows = []
for (suite, idx), (run_dir, d) in sorted(p4.items()):
    sk = d.get("skill_result") or {}
    tag = "P4_geometry_v4b" if "v4b" in str(run_dir) else "P4_geometry_v4"
    st = stats(run_dir, tag)
    rows.append({"suite": suite, "scene": idx,
        "A": A.get((suite, idx), {}).get("success"),
        "G1": B.get((suite, idx), {}).get("success"),
        **r1r2(suite, idx),
        "P4": bool(d.get("success")),
        "steps": d.get("steps_total"), "wall": d.get("wall_seconds"),
        "turns": d.get("num_turns"), "tokens": (d.get("tokens") or {}).get("total_tokens"),
        "stage": sk.get("stage"), "skill_ok": sk.get("ok"), **st})
def fmt(b): return "S" if b is True else ("F" if b is False else "—")
lines = []
lines.append("# P4 — Geometry-Guided Closed-Loop Manipulation (v4, final)")
lines.append("")
lines.append("Date: 2026-12-19. Tag `P4_geometry_v4` (stack s0 rerun as `P4_geometry_v4b` after the")
lines.append("agentview detection fallback). Model `gpt-6-luna`, provider `spacetime`, Responses API,")
lines.append("reasoning effort `medium`, seed 0, 20-minute wall budget, same scenes and native root as")
lines.append("the original A baseline (scene_sha256 identical for all 11 episodes, readback_match=true).")
lines.append("Success is decided only by the original CaP-Bench evaluator (`env._check_success()`).")
lines.append("")
lines.append("## 1. Same-scene comparison (11 formal episodes)")
lines.append("")
lines.append("| Task | scene | A (original) | G1 (P1d) | R1 | R2 | **P4 v4** | P4 steps | P4 wall (s) | P4 turns | skill stage |")
lines.append("|---|---:|---|---|---|---|---|---:|---:|---:|---|")
for r in rows:
    lines.append(f"| {r['suite'].replace('capbench_','')} | {r['scene']} | {fmt(r['A'])} | {fmt(r['G1'])} | "
                 f"{fmt(r.get('R1'))} | {fmt(r.get('R2'))} | **{fmt(r['P4'])}** | {r['steps']} | "
                 f"{round(float(r['wall']),1) if r['wall'] else '—'} | {r['turns']} | {r['stage']} |")
tot = {}
for r in rows:
    t = r["suite"]; tot.setdefault(t, [0, 0]); tot[t][0] += bool(r["P4"]); tot[t][1] += 1
lines.append("")
lines.append("| Task | P4 v4 | A | G1 |")
lines.append("|---|---:|---:|---:|")
for t in sorted(tot):
    a = sum(1 for k, e in A.items() if k[0] == t and e["success"])
    n = sum(1 for k in A if k[0] == t)
    g = sum(1 for k, e in B.items() if k[0] == t and e["success"])
    lines.append(f"| {t.replace('capbench_','')} | **{tot[t][0]}/{tot[t][1]}** | {a}/{n} | {g}/{n} |")
pa = sum(1 for r in rows if r["A"]); pg = sum(1 for r in rows if r["G1"]); pp = sum(1 for r in rows if r["P4"])
lines.append(f"| **Total** | **{pp}/11** | {pa}/11 | {pg}/11 |")
lines.append("")
lines.append("Note: A and G1 counts above are restricted to the same 11 scenes. The earlier 35-pair")
lines.append("evaluation (`analysis/RESULTS.md`) covers all 7 tasks x 5 scenes.")
lines.append("")
lines.append("## 2. Per-episode details")
lines.append("")
lines.append("| Task | scene | success | steps | wall (s) | turns | tokens | grasp cand. | slips | reworks | insert retries | yaw steps | insert search steps |")
lines.append("|---|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
for r in rows:
    lines.append(f"| {r['suite'].replace('capbench_','')} | {r['scene']} | {fmt(r['P4'])} | {r['steps']} | "
                 f"{round(float(r['wall']),1)} | {r['turns']} | {r['tokens']} | {r.get('grasp_candidates','—')} | "
                 f"{r.get('slips','—')} | {r.get('rework','—')} | {r.get('retries','—')} | {r.get('rot_steps','—')} | {r.get('search_steps','—')} |")
lines.append("")
w = [float(r["wall"]) for r in rows if r["wall"]]
lines.append(f"Wall time: min {min(w):.1f}s, median {statistics.median(w):.1f}s, max {max(w):.1f}s.")
tk = [r["tokens"] for r in rows if r["tokens"]]
lines.append(f"Tokens per episode: median {int(statistics.median(tk))}, max {max(tk)}.")
lines.append("")
lines.append("## 3. What changed in v4 (vs v2)")
lines.append("")
lines.append("1. **Release height fixed.** v3 experiments released at `hand_z≈0.935` computed from the nut top,")
lines.append("   which is *beside* the 13 cm peg (table 0.82 m, peg top 0.95 m). v4 releases at")
lines.append("   `peg_top + 0.025` (hand z≈1.08), so the nut drops onto the peg as in the v2 successes.")
lines.append("2. **Grasp validation.** A hold is accepted only when the measured finger gap stays in")
lines.append("   `[0.020, 0.060] m` *and* elevated gold pixels appear in the wrist or agentview image.")
lines.append("   Empty closes (gap collapses to ~1 mm) are rejected instead of being planned on.")
lines.append("3. **Release IK search.** If the grasp yaw cannot reach the release pose, the skill rotates")
lines.append("   in <=25 deg steps to the nearest reachable yaw (v4 recorded 0-45 deg deltas) instead of")
lines.append("   aborting or jumping 180 deg at once.")
lines.append("4. **Insertion search.** When the descent is blocked (FK error > 1 cm), the skill retries a")
lines.append("   small +/-8-14 mm grid of above/down motions and only releases at a pose it actually reached.")
lines.append("5. **Peg evidence.** 'Nut on peg' is verified by the increase of gold pixels in a 4.8 cm disk")
lines.append("   around the peg (multi-camera, baseline-subtracted), not by a compact blob test.")
lines.append("6. **Stack detection fallback.** Red cube was occluded in birdview on scene 0; the skill now")
lines.append("   falls back to agentview/frontview/sideview (scene 0 then succeeded).")
lines.append("")
lines.append("## 4. Failure analysis")
lines.append("")
lines.append("- **Nut: 5/5.** All five scenes now complete grasp -> carry -> drop-on-peg. s1-s4 required")
lines.append("  1-17 rejected grasp attempts (gap collapse) before a verified hold; the worst episode (s4)")
lines.append("  still finished in 60.7 s / 1624 steps.")
lines.append("- **Restack: 2/2.** Data-driven aside target (0.16 m away from the other cube, IK-checked),")
lines.append("  correct hand height for placing (previously the cube was released mid-air), and a release")
lines.append("  gap check that re-opens the gripper if it did not open.")
lines.append("- **Stack: 2/2** (s0 after the detection fallback).")
lines.append("- **Wipe: 0/2 (not achieved).** Sweeps now execute without trajectory aborts (v3 had 55-163")
lines.append("  ABORTs per episode), but the evaluator still reports unwiped markers: the stain is detected")
lines.append("  in birdview, the wiper is a 12 cm blade 10.7 cm below `panda_hand`, and the marker test")
lines.append("  requires contact (`sim.data.ncon != 0`) plus the marker centre inside the blade rectangle.")
lines.append("  Remaining failures are consistent with the blade never making contact at the commanded")
lines.append("  height (marker alpha unchanged), i.e. a tool-plane calibration issue, not a planner issue.")
lines.append("  This is reported as **not achieved**, not worked around.")
lines.append("")
lines.append("## 5. Boundaries")
lines.append("")
lines.append("- Only 11 episodes (1 scene per task in this set; Nut/Restack have 5/2). No claim about the")
lines.append("  full 7-task x 5-scene benchmark is made here; see `analysis/RESULTS.md` for the 35-pair run.")
lines.append("- R1/R2 entries are from the earlier b_fix runs on the same scenes; R1/R2 were stopped and are")
lines.append("  shown for context only. '—' means no result file exists for that scene.")
lines.append("- No wrench topic exists in this CaP-Bench setup, so force guards are unavailable and were not")
lines.append("  fabricated.")
lines.append("- The P4 skill is a task-aware geometric skill (nut/stack/restack/wipe dispatch). It uses only")
lines.append("  public camera images and TF, never oracle state, success predicates, or scene coordinates.")
lines.append("")
lines.append("## 6. Artifacts")
lines.append("")
lines.append("- `final_eval/p4_ab_runs_v4/` (11 episodes; stack s0 rerun in `p4_ab_runs_v4b/`)")
lines.append("- Per episode: `result.json`, `transcript.jsonl`, `ops.jsonl`, `rollout.jsonl`,")
lines.append("  `workspace_P4_geometry_v4/results/p4/receipt.jsonl`, `frames/`, `config.yaml`, logs")
lines.append("- Skill: `final_eval/p4_code/p4_manipulate.py`; runner: `final_eval/p4_runner.py`")
(FE/"P4_RESULTS_V4.md").write_text("\n".join(lines) + "\n")
json.dump(rows, open(FE/"p4_results_v4_table.json", "w"), indent=1, default=str)
print("wrote report", len(rows), "rows")
