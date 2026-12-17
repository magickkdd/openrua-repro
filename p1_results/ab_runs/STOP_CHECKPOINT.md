# Stage-2 P1 A/B checkpoint

## Stop reason

Hard-stop condition 4: three or more consecutive infrastructure-level failures.
Transcripts show account-level `Concurrency limit exceeded` and one `Upstream authentication failed`;
the agent never executed (0 commands, 0 steps). These episodes are excluded from pairing.

## Completed valid episodes (5)

| episode | mode | success | steps | turns | wall_s |
|---|---|---|---|---|---|
| capbench_nut_s2_A | legacy | False | 0 | 24 | 661.24 |
| capbench_nut_s3_A | legacy | False | 0 | 27 | 748.772 |
| capbench_nut_s0_B | trusted | False | 350 | 86 | 2400.041 |
| capbench_nut_s1_B | trusted | False | 298 | 83 | 2400.039 |
| capbench_nut_s0_A | legacy | False | 609 | 68 | 1292.092 |

## Infrastructure-failed episodes (6, excluded)

| episode | termination | wall_s |
|---|---|---|
| capbench_restack_s0_A | agent_exit_1 | 441.955 |
| capbench_nut_s3_B | agent_exit_1 | 195.319 |
| capbench_nut_s2_B | agent_exit_1 | 196.477 |
| capbench_nut_s4_A | agent_exit_1 | 200.496 |
| capbench_nut_s4_B | agent_exit_1 | 60.4 |
| capbench_nut_s1_A | agent_exit_1 | 282.119 |

## Remaining planned episodes (41)

capbench_nut_s1_A, capbench_nut_s2_B, capbench_nut_s3_B, capbench_nut_s4_A, capbench_nut_s4_B, capbench_restack_s0_A, capbench_restack_s0_B, capbench_restack_s1_B, capbench_restack_s1_A, capbench_restack_s2_A, capbench_restack_s2_B, capbench_restack_s3_B, capbench_restack_s3_A, capbench_restack_s4_A, capbench_restack_s4_B, capbench_twoarm_lift_s0_A, capbench_twoarm_lift_s0_B, capbench_twoarm_lift_s1_B, capbench_twoarm_lift_s1_A, capbench_twoarm_lift_s2_A, capbench_twoarm_lift_s2_B, capbench_twoarm_lift_s3_B, capbench_twoarm_lift_s3_A, capbench_twoarm_lift_s4_A, capbench_twoarm_lift_s4_B, capbench_handover_s0_A, capbench_handover_s0_B, capbench_handover_s1_B, capbench_handover_s1_A, capbench_handover_s2_A, capbench_handover_s2_B, capbench_handover_s3_B, capbench_handover_s3_A, capbench_handover_s4_A, capbench_handover_s4_B, capbench_lift_s0_A, capbench_lift_s0_B, capbench_stack_s0_A, capbench_stack_s0_B, capbench_wipe_s0_A, capbench_wipe_s0_B

## Resume command

```bash
cd /media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro
export SPACETIME_API_KEY=$(...)   # inject from environment, never write to disk
# resume only missing suites/episodes after the API quota/authentication issue clears
bash /tmp/p2_run_all.sh   # re-runs suites; existing result.json episodes are overwritten per episode id
```

## Notes

- Same bridge process, same native root, A=legacy / B=trusted via `gripper_mode`.
- Scene readback/model match verified for all executed episodes.
- No workspace scene-truth leakage (structural check).
- No wrench actuator in CaP-Bench manifests: force guard = 不可得, not fabricated.
