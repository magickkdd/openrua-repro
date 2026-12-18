# OpenRUA parallel variants — smoke results (2026-12-18)

Pattern: 3 failing tasks (nut, twoarm_lift, handover) × scene_0, 15-min budget, trusted, gpt-6-luna/medium, global API concurrency 3.

| Variant | Task | Success | Steps | Turns | Wall(s) | view_image | guarded_move ops | skill_runner ops | receipts | drift_source | pair_drift | gap | ik_fail |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---:|---:|---:|
| G1-1_tf_drift | capbench_handover | False | 130 | 96 | 908 | 10 | 5 | 0 | 5 | tf:4 | 0 | 0 | 0 |
| G1-1_tf_drift | capbench_nut | False | 20 | 30 | 136 | 1 | 0 | 0 | 0 |  | 0 | 0 | 0 |
| G1-1_tf_drift | capbench_twoarm_lift | False | 0 | 42 | 268 | 0 | 0 | 0 | 0 |  | 0 | 0 | 0 |
| G1-2_gap_closed | capbench_handover | False | 0 | 26 | 115 | 0 | 0 | 0 | 0 |  | 0 | 0 | 0 |
| G1-2_gap_closed | capbench_nut | False | 792 | 125 | 908 | 0 | 14 | 0 | 14 | joint_state:1 | 0 | 2 | 2 |
| G1-2_gap_closed | capbench_twoarm_lift | False | 0 | 38 | 278 | 4 | 0 | 0 | 0 |  | 0 | 0 | 0 |
| G1-3_ik_seed | capbench_handover | False | 76 | 103 | 908 | 5 | 7 | 0 | 11 | joint_state:9 | 0 | 0 | 0 |
| G1-3_ik_seed | capbench_nut | False | 190 | 44 | 328 | 4 | 3 | 0 | 3 |  | 0 | 1 | 0 |
| G1-3_ik_seed | capbench_twoarm_lift | False | 327 | 100 | 908 | 6 | 6 | 0 | 10 | joint_state:10 | 0 | 0 | 0 |
| G1-4_termination | capbench_handover | False | 0 | 28 | 150 | 0 | 0 | 0 | 0 |  | 0 | 0 | 0 |
| G1-4_termination | capbench_nut | False | 560 | 90 | 908 | 8 | 9 | 0 | 9 |  | 0 | 2 | 1 |
| G1-4_termination | capbench_twoarm_lift | False | 0 | 40 | 268 | 6 | 0 | 0 | 0 |  | 0 | 0 | 0 |
| G1_base | capbench_handover | False | 12 | 42 | 222 | 0 | 1 | 0 | 1 | joint_state:1 | 0 | 0 | 0 |
| G1_base | capbench_nut | False | 970 | 155 | 908 | 0 | 18 | 0 | 18 |  | 0 | 1 | 4 |
| G1_base | capbench_twoarm_lift | False | 33 | 82 | 664 | 5 | 4 | 0 | 4 | joint_state:2 | 0 | 0 | 0 |
| P2-1_sync_closed | capbench_handover | False | 726 | 126 | 719 | 0 | 0 | 19 | 0 |  | 0 | 0 | 0 |
| P2-1_sync_closed | capbench_nut | False | 730 | 84 | 578 | 0 | 0 | 14 | 17 |  | 0 | 6 | 2 |
| P2-1_sync_closed | capbench_twoarm_lift | False | 1854 | 92 | 908 | 7 | 0 | 5 | 9 | tf:7 | 50 | 0 | 0 |
| P2-2_ik_seed | capbench_handover | False | 0 | 40 | 219 | 0 | 0 | 2 | 0 |  | 0 | 0 | 0 |
| P2-2_ik_seed | capbench_nut | False | 320 | 75 | 584 | 6 | 0 | 7 | 4 |  | 0 | 0 | 0 |
| P2-2_ik_seed | capbench_twoarm_lift | False | 275 | 106 | 908 | 6 | 0 | 7 | 10 | joint_state:10 | 0 | 0 | 0 |
| P2-3_gap_closed | capbench_handover | False | 4 | 64 | 569 | 5 | 0 | 2 | 1 | joint_state:1 | 0 | 4 | 0 |
| P2-3_gap_closed | capbench_nut | False | 470 | 92 | 908 | 7 | 0 | 8 | 8 |  | 0 | 1 | 2 |
| P2-3_gap_closed | capbench_twoarm_lift | False | 295 | 86 | 908 | 9 | 0 | 5 | 4 | joint_state:4 | 0 | 295 | 0 |
| P2-4_batch_loop | capbench_handover | False | 0 | 42 | 324 | 4 | 0 | 4 | 0 |  | 0 | 0 | 0 |
| P2-4_batch_loop | capbench_nut | False | 0 | 26 | 158 | 3 | 0 | 0 | 0 |  | 0 | 0 | 0 |
| P2-4_batch_loop | capbench_twoarm_lift | False | 33 | 85 | 908 | 10 | 0 | 6 | 26 | joint_state:26 | 3 | 0 | 0 |
| P2_base | capbench_handover | False | 0 | 29 | 208 | 0 | 0 | 2 | 0 |  | 0 | 0 | 0 |
| P2_base | capbench_nut | False | 0 | 30 | 148 | 0 | 0 | 1 | 0 |  | 0 | 0 | 0 |
| P2_base | capbench_twoarm_lift | False | 558 | 129 | 908 | 0 | 0 | 8 | 8 | joint_state:3 | 0 | 2 | 0 |

## Smoke gate decision

- G1-1_tf_drift: PASS — handover sync_delta drift_source=tf (4 rows, 120 steps with non-null TF drifts).
- G1-3_ik_seed: PASS — ik OK 2 / ik_fail 0 (baseline G1_base ik_fail 4 / ok 12).
- P2-1_sync_closed: PASS — 7 sync rows drift_source=tf, 140 steps, pair_drift 50, requested/actual median ratio 0.82 (old ~0.05).
- P2-2_ik_seed: PASS — ik OK 3 / ik_fail 0 under p2force, steps 595 vs P2_base 558.
- P2-3_gap_closed: PASS — twoarm grip gap measured 295 samples (previously null).
- G1-2_gap_closed: SKIP full — twoarm/handover smoke never invoked guarded_move (0 guarded calls), no gap-deno evidence in smoke; tool-level test passed (gap 0.0021 m).
- G1-4_termination: SKIP full — no measurable change visible in smoke (nut 560 steps, twoarm/handover 0).
- P2-4_batch_loop: SKIP full — steps 33 vs P2_base 558; no batch-stage evidence in smoke.

API/infra: 0 infra failures across 30 smoke episodes. 3-concurrency ran stable; no 503/concurrency observed.