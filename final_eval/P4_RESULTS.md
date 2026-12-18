# P4 — Geometry-Guided Closed-Loop Manipulation (results)

Date: 2026-12-19. Tag: `P4_geometry_v1`. Model: `gpt-6-luna` (spacetime, responses, medium), seed 0,
20 min budget. Same native root, agents call `tools/skills/p4_manipulate.py` once
(deterministic Python skill: RGB-D geometry, multi-seed IK, gripper control, closed-loop
verification). Success comes only from the official evaluator predicate; task configs,
success predicates and budgets were not modified.

## 1. Dev validation (extra scenes, not formal)

| Skill | Dev scene | Official success | Notes |
|---|---|---|---|
| nut | nut_202 | True (868 steps) | handle grasp gap 0.029, release above peg z=1.10 |
| nut | nut_303 | True (868 steps) | |
| nut | nut_404 | False | grasp failed (gap 0.064) |
| stack | stack_101 | True (799 steps) | red cube on green |
| restack | restack_101 | True (1500 steps) | move green aside, red on green |
| wipe | wipe_102 | False (partial) | stain detection confounded / markers non-deterministic on restore |

## 2. Formal 11 episodes (P4_geometry_v1)

| Task | scene | A (orig) | B (P1d G1) | P4 success | P4 steps | P4 wall (s) | P4 skill stage |
|---|---:|---|---|---|---:|---:|---|
| nut | 0 | F | F | F | 868 | 62.0 | detect |
| nut | 1 | F | F | F | 1088 | 61.9 | empty_grasp |
| nut | 2 | F | F | F | 1736 | 80.1 | insert |
| nut | 3 | F | F | F | 220 | 46.5 | detect |
| nut | 4 | F | F | F | 868 | 58.9 | detect |
| restack | 0 | S | F | S | 1500 | 52.9 | place |
| restack | 2 | S | F | F | 0 | 37.3 | detect |
| stack | 0 | S | S | S | 799 | 44.8 | place |
| stack | 3 | S | F | S | 799 | 37.5 | place |
| wipe | 3 | F | F | F | 8916 | 141.8 | wipe |
| wipe | 4 | F | F | F | 10132 | 141.5 | wipe |

Totals on these 11 scenes: A = 4/11, B(P1d G1) = 1/11, **P4 = 3/11**
(Restack 1/2, Stack 2/2, Nut 0/5, Wipe 0/2). The P4 target (Nut >=4/5, total >=9/11) was NOT met.

## 3. Failure analysis

- **Nut (0/5).** Dev scenes succeeded, formal scenes failed:
  - `detect` on s0/s3/s4: the nut is placed near the robot base; in birdview it is partly
    occluded by the arm even after a retract move, so the gold-mask/hole-contour detector returns None.
  - `s1`: handle grasp closed to gap 0.020 (initially mis-judged as empty grasp by a `g<0.02` threshold).
  - `s2`: detected and grasped, but the nut did not follow the gripper on lift (lifted re-observation
    showed the nut still at table height), so `t_hole` was wrong and the release missed the peg.
  - A skill fix (retract + candidate grasp retries + lifted hold verification + baked z-offset -0.02)
    was applied after the formal runs and tested on nut scene_0: detection worked
    (hole (-0.117,0.210), axis (-0.995,0.095)), grasp gap 0.021, but the nut still slipped on lift;
    the next iteration still needs a grasp that works when the handle axis is along -x and the arm
    occludes the top view.
- **Wipe (0/2).** Leftover markers remain. The wipe scene's stain markers are non-deterministic
  across `scene_restore` (positions differ from the saved snapshot), and the sponge/gripper body is
  detected as "brown" in birdview, so detection and coverage are unreliable. The skill does not
  report success from the evaluator; official success stayed False.
- **Restack s2 (0/1).** Skill detection failed on the initial frame (top green cube / cubes not
  resolved), so no motion was commanded.
- **Stack (2/2).** Both formal scenes succeeded with the same deterministic skill.

## 4. Honest boundary

- P4 improved mechanism coverage on Stack/Restack (2/2 Stack, 1/2 Restack) and cut agent wall time
  to ~40-80 s per episode by running geometry and control in one local process, but did not beat the
  original harness on this 11-scene set (3/11 vs A 4/11) and missed the Nut target.
- No wrench topic in this environment: force guards are unavailable and not fabricated.
- These are single-run results on one recorded video per task; no cross-config percentage claims.

## 5. Reproduction

```bash
cd /media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro
export SPACETIME_API_KEY=...   # injected via env only
/home/czx/venvs/spar-l0/bin/python artifacts/final_eval/p4_runner.py \
  --suite capbench_stack --task stack --scene-idx 3 \
  --out artifacts/final_eval/p4_rerun --domain 207 --max-wall-min 20 --tag P4_geometry_v1
```

Skill: `artifacts/final_eval/template_P4/workspace/tools/skills/p4_manipulate.py`.
Design: `OPENRUA_P4_GEOMETRY_CONTROL.md`.
