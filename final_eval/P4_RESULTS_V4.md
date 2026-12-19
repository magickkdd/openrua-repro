# P4 — Geometry-Guided Closed-Loop Manipulation (v4, final)

Date: 2026-12-19. Tag `P4_geometry_v4` (stack s0 rerun as `P4_geometry_v4b` after the
agentview detection fallback). Model `gpt-6-luna`, provider `spacetime`, Responses API,
reasoning effort `medium`, seed 0, 20-minute wall budget, same scenes and native root as
the original A baseline (scene_sha256 identical for all 11 episodes, readback_match=true).
Success is decided only by the original CaP-Bench evaluator (`env._check_success()`).

## 1. Same-scene comparison (11 formal episodes)

| Task | scene | A (original) | G1 (P1d) | R1 | R2 | **P4 v4** | P4 steps | P4 wall (s) | P4 turns | skill stage |
|---|---:|---|---|---|---|---|---:|---:|---:|---|
| nut | 0 | F | F | F | F | **S** | 1388 | 56.4 | 12 | insert |
| nut | 1 | F | F | F | F | **S** | 1248 | 54.1 | 12 | insert |
| nut | 2 | F | F | F | F | **S** | 1388 | 52.6 | 12 | insert |
| nut | 3 | F | F | F | F | **S** | 1506 | 55.9 | 12 | insert |
| nut | 4 | F | F | F | F | **S** | 1624 | 60.7 | 14 | insert |
| restack | 0 | S | F | F | F | **S** | 1620 | 49.2 | 12 | place |
| restack | 2 | S | F | F | F | **S** | 1620 | 48.2 | 10 | place |
| stack | 0 | S | S | F | S | **S** | 939 | 42.3 | 8 | place |
| stack | 3 | S | F | F | F | **S** | 939 | 44.4 | 10 | place |
| wipe | 3 | F | F | — | F | **F** | 11870 | 188.9 | 42 | wipe |
| wipe | 4 | F | F | — | — | **F** | 11216 | 188.8 | 42 | wipe |

| Task | P4 v4 | A | G1 |
|---|---:|---:|---:|
| nut | **5/5** | 0/5 | 0/5 |
| restack | **2/2** | 3/5 | 1/5 |
| stack | **2/2** | 5/5 | 1/5 |
| wipe | **0/2** | 0/5 | 0/5 |
| **Total** | **9/11** | 4/11 | 1/11 |

Note: A and G1 counts above are restricted to the same 11 scenes. The earlier 35-pair
evaluation (`analysis/RESULTS.md`) covers all 7 tasks x 5 scenes.

## 2. Per-episode details

| Task | scene | success | steps | wall (s) | turns | tokens | grasp cand. | slips | reworks | insert retries | yaw steps | insert search steps |
|---|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| nut | 0 | S | 1388 | 56.4 | 12 | 58917 | 1 | 0 | 0 | 0 | 0 | 1 |
| nut | 1 | S | 1248 | 54.1 | 12 | 58931 | 1 | 0 | 0 | 0 | 0 | 1 |
| nut | 2 | S | 1388 | 52.6 | 12 | 58533 | 1 | 0 | 0 | 0 | 0 | 1 |
| nut | 3 | S | 1506 | 55.9 | 12 | 59096 | 1 | 0 | 0 | 0 | 2 | 1 |
| nut | 4 | S | 1624 | 60.7 | 14 | 69363 | 1 | 0 | 0 | 0 | 4 | 1 |
| restack | 0 | S | 1620 | 49.2 | 12 | 57408 | 2 | 0 | 0 | 0 | 0 | 0 |
| restack | 2 | S | 1620 | 48.2 | 10 | 47570 | 2 | 0 | 0 | 0 | 0 | 0 |
| stack | 0 | S | 939 | 42.3 | 8 | 38195 | 1 | 0 | 0 | 0 | 0 | 0 |
| stack | 3 | S | 939 | 44.4 | 10 | 47284 | 1 | 0 | 0 | 0 | 0 | 0 |
| wipe | 3 | F | 11870 | 188.9 | 42 | 225062 | 0 | 0 | 0 | 0 | 0 | 0 |
| wipe | 4 | F | 11216 | 188.8 | 42 | 227277 | 0 | 0 | 0 | 0 | 0 | 0 |

Wall time: min 42.3s, median 54.1s, max 188.9s.
Tokens per episode: median 58917, max 227277.

## 3. What changed in v4 (vs v2)

1. **Release height fixed.** v3 experiments released at `hand_z≈0.935` computed from the nut top,
   which is *beside* the 13 cm peg (table 0.82 m, peg top 0.95 m). v4 releases at
   `peg_top + 0.025` (hand z≈1.08), so the nut drops onto the peg as in the v2 successes.
2. **Grasp validation.** A hold is accepted only when the measured finger gap stays in
   `[0.020, 0.060] m` *and* elevated gold pixels appear in the wrist or agentview image.
   Empty closes (gap collapses to ~1 mm) are rejected instead of being planned on.
3. **Release IK search.** If the grasp yaw cannot reach the release pose, the skill rotates
   in <=25 deg steps to the nearest reachable yaw (v4 recorded 0-45 deg deltas) instead of
   aborting or jumping 180 deg at once.
4. **Insertion search.** When the descent is blocked (FK error > 1 cm), the skill retries a
   small +/-8-14 mm grid of above/down motions and only releases at a pose it actually reached.
5. **Peg evidence.** 'Nut on peg' is verified by the increase of gold pixels in a 4.8 cm disk
   around the peg (multi-camera, baseline-subtracted), not by a compact blob test.
6. **Stack detection fallback.** Red cube was occluded in birdview on scene 0; the skill now
   falls back to agentview/frontview/sideview (scene 0 then succeeded).

## 4. Failure analysis

- **Nut: 5/5.** All five formal scenes complete grasp -> carry -> drop-on-peg on the first
  verified hold (0 rejected grasps in the formal runs; slips=0 in the table). Episodes took
  52.6-60.7 s / 1248-1624 steps. The gap-collapse rejection path was exercised on the dev
  scene nut_404 (17 rejected attempts, then success), which is why it is kept in the skill.
- **Restack: 2/2.** Data-driven aside target (0.16 m away from the other cube, IK-checked),
  correct hand height for placing (previously the cube was released mid-air), and a release
  gap check that re-opens the gripper if it did not open.
- **Stack: 2/2** (s0 after the detection fallback).
- **Wipe: 0/2 (not achieved).** Sweeps now execute without trajectory aborts (v3 had 55-163
  ABORTs per episode), but the evaluator still reports unwiped markers: the stain is detected
  in birdview, the wiper is a 12 cm blade 10.7 cm below `panda_hand`, and the marker test
  requires contact (`sim.data.ncon != 0`) plus the marker centre inside the blade rectangle.
  Remaining failures are consistent with the blade never making contact at the commanded
  height (marker alpha unchanged), i.e. a tool-plane calibration issue, not a planner issue.
  This is reported as **not achieved**, not worked around.

## 5. Boundaries

- Only 11 episodes (Nut 5, Restack 2, Stack 2, Wipe 2). No claim about the full 7-task x
  5-scene benchmark is made here. The separate 35-pair run (`analysis/RESULTS.md`) measured
  A (original harness) 12/35 and G1 (P1d) 6/35; those are different methods from P4 and are
  reported only as context.
- R1/R2 entries are from the earlier b_fix runs on the same scenes; R1/R2 were stopped and are
  shown for context only. '—' means no result file exists for that scene.
- No wrench topic exists in this CaP-Bench setup, so force guards are unavailable and were not
  fabricated.
- The P4 skill is a task-aware geometric skill (nut/stack/restack/wipe dispatch). It uses only
  public camera images and TF, never oracle state, success predicates, or scene coordinates.

## 6. Artifacts

- `final_eval/p4_ab_runs_v4/` (11 episodes; stack s0 rerun in `p4_ab_runs_v4b/`)
- Per episode: `result.json`, `transcript.jsonl`, `ops.jsonl`, `rollout.jsonl`,
  `workspace_P4_geometry_v4/results/p4/receipt.jsonl`, `frames/`, `config.yaml`, logs
- Skill: `final_eval/p4_code/p4_manipulate.py`; runner: `final_eval/p4_runner.py`
