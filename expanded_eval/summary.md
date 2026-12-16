# Expanded evaluation

Old three tasks are reused from `runs/official_*`; new four are from `runs/expanded_*`. No old run was rerun.

## Overall

- Success: 3/7 (42.9%), Wilson 95% CI 15.8%–75.0%.
- Episode wall time: min 592.1s, median 880.2s, max 2409.6s.
- Model request latency (turn medians): median 24.910s.
- Total tokens: 9522803.

## Per task

| task | success | Wilson 95% CI | duration min/median/max (s) | turn latency median/P95 (s) | tokens |
|---|---:|---|---:|---:|---:|
| capbench_lift | 1/1 | 20.7%–100.0% | 880.2/880.2/880.2 | 16.522 / 40.383 | 1160880 |
| capbench_stack | 1/1 | 20.7%–100.0% | 592.1/592.1/592.1 | 21.492 / 48.682 | 396397 |
| capbench_nut | 0/1 | 0.0%–79.3% | 852.2/852.2/852.2 | 21.658 / 77.731 | 633806 |
| capbench_restack | 0/1 | 0.0%–79.3% | 1981.5/1981.5/1981.5 | 26.407 / 67.428 | 2337674 |
| capbench_wipe | 1/1 | 20.7%–100.0% | 870.2/870.2/870.2 | 22.663 / 41.864 | 887724 |
| capbench_twoarm_lift | 0/1 | 0.0%–79.3% | 1973.1/1973.1/1973.1 | 34.715 / 82.437 | 1968950 |
| capbench_handover | 0/1 | 0.0%–79.3% | 2409.6/2409.6/2409.6 | 29.534 / 78.748 | 2137372 |

## Per episode

| task | success | end reason | wall s | decisions | sim steps | model latency median/P95 s | tool exec s | sim exec est. s | tokens |
|---|---:|---|---:|---:|---:|---:|---:|---:|---:|
| capbench_lift | True | agent_finished | 880.24 | 84 | 500 | 16.522 / 40.383 | 23.409 | 25.0 | 1160880 |
| capbench_stack | True | agent_finished | 592.052 | 38 | 437 | 21.492 / 48.682 | 45.76 | 21.85 | 396397 |
| capbench_nut | False | agent_finished | 852.247 | 52 | 850 | 21.658 / 77.731 | 66.15 | 42.5 | 633806 |
| capbench_restack | False | agent_finished | 1981.547 | 131 | 2690 | 26.407 / 67.428 | 41.191 | 134.5 | 2337674 |
| capbench_wipe | True | agent_finished | 870.205 | 62 | 2240 | 22.663 / 41.864 | 82.499 | 112.0 | 887724 |
| capbench_twoarm_lift | False | agent_finished | 1973.092 | 104 | 1706 | 34.715 / 82.437 | 53.371 | 85.3 | 1968950 |
| capbench_handover | False | wall_clock | 2409.631 | 99 | 20 | 29.534 / 78.748 | 34.857 | 1.0 | 2137372 |

Notes: model latency is the interval from the prior tool result (or session start) to the next model tool-call response; tool execution is measured from rollout `function_call` to matching `function_call_output`; simulator time is estimated as `sim_steps × 0.05 s` because the paused-clock bridge does not emit a separate sim-execution timer. Missing values are marked `不可得`. Per-turn simulator execution time is not separable from the paused-clock bridge logs, so `turn_metrics.csv` leaves `sim_execution_seconds_turn` empty; episode totals use the `steps_total x 0.05 s` estimate.
