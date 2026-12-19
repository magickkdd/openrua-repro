# P4 — Geometry-Guided Closed-Loop Manipulation (v2, after Nut grasp fix)

Date: 2026-12-19. Tag: `P4_geometry_v2`. Model `gpt-6-luna` (spacetime responses, medium), seed 0,
20 min budget, same scenes/native root. Agent calls `tools/skills/p4_manipulate.py` once.
Success is the official evaluator predicate only.

## Formal 11 episodes (v2)

| Task | scene | A | B (P1d) | P4 v1 | P4 v2 | v2 steps | v2 wall(s) | skill stage |
|---|---:|---|---|---|---|---:|---:|---|
| nut | 0 | F | F | F | **S** | 1348 | 36.8 | insert |
| nut | 1 | F | F | F | **S** | 1348 | 54.0 | insert |
| nut | 2 | F | F | F | F | 5844 | 126.5 | insert |
| nut | 3 | F | F | F | F | 6304 | 151.5 | insert |
| nut | 4 | F | F | F | F | 6106 | 130.2 | insert |
| restack | 0 | S | F | S | F | 1320 | 41.2 | place |
| restack | 2 | S | F | F | F | 1640 | 47.4 | place |
| stack | 0 | S | S | S | **S** | 939 | 43.5 | place |
| stack | 3 | S | F | S | **S** | 939 | 49.9 | place |
| wipe | 3 | F | F | F | F | 7136 | 101.8 | wipe |
| wipe | 4 | F | F | F | F | 6197 | 97.4 | wipe |

Totals: A 4/11, B(P1d) 1/11, P4 v1 3/11, **P4 v2 4/11** (Nut 2/5, Restack 0/2, Stack 2/2, Wipe 0/2).
Target (Nut>=4/5, total>=9/11) still not met.

## What changed in v2

- Nut detection: retract to multiple parks until birdview sees nut+peg; fall back to
  agentview/frontview/sideview when birdview is occluded.
- Handle grasp: data-driven handle tip (gold points along the nut axis), proper z-down
  rotation `R(yaw)` (the previous `column_stack([u,v,(0,0,-1)])` was a reflection and produced
  a z-up gripper), candidate grid over handle offset, yaw (axis / axis+90 deg) and grasp height.
- Hold verification: lifted re-observation with nut-top height (`top > table+9cm`) and wrist-camera
  gold-pixel fallback; false "follows the gripper while sliding on the table" positives removed.
- Placement: post-release verification and an error-vector correction retry (kept for evidence,
  effective only when the corrected target is reachable).

## Known limits

- Nut: grasp/placement are still stochastic; 2/5 formal. s2-s4 sometimes carry the nut but drop it
  beside the peg; the correction retry can push the target out of reach (observed hand target
  x=0.386/0.530 vs actual x~0.124).
- Restack regressed to 0/2 in v2 (red/green placement did not satisfy the no-floating z<=0.04 check),
  although the same skill succeeded on the dev restack scene.
- Wipe: stain markers are non-deterministic across `scene_restore` and the sponge is detected as
  brown in birdview; coverage verification is unreliable.
- No wrench topic: force guards unavailable and not fabricated.

## Artifacts

- `final_eval/p4_results_v2/` per-episode result/transcript/ops/rollout/receipt/run.log.
- Demos: `final_eval/p4_demos/P4v2_stack_s3_success.mp4`, `P4v2_nut_s3_failure.mp4`.
- Skill: `final_eval/p4_code/p4_manipulate.py`; runner `p4_runner.py`.
