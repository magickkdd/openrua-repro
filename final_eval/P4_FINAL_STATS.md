# OpenRUA final round — A/G1/R1/R2/P4 on the same 11 scenes

Success is the official CaP-Bench evaluator only. All P4 runs used `gpt-6-luna`
(spacetime Responses API, medium), seed 0, 20 min wall budget; A/G1 use the original
harness and P1d G1 harness respectively. P4 is a task-aware geometric skill, so it is a
different method class from A/G1; the comparison is same-scene, not same-policy.

## 1. Success rates

| Suite | A | G1 | R1 | R2 | P4 |
|---|---:|---:|---:|---:|---:|
| nut | 0/5 | 0/5 | 0/5 | 0/5 | **5/5** |
| restack | 2/2 | 0/2 | 0/2 | 0/2 | **2/2** |
| stack | 2/2 | 1/2 | 0/2 | 1/2 | **2/2** |
| wipe | 0/2 | 0/2 | — (2 missing) | 0/1 (1 missing) | **0/2** |
| **Total** | 4/11 | 1/11 | 0/9 (2 missing) | 1/10 (1 missing) | **9/11** |

## 2. Per-episode results

| Task | scene | A | G1 | R1 | R2 | P4 | P4 steps | P4 wall (s) | P4 turns | P4 tokens | P4 termination | P4 failure stage |
|---|---:|---|---|---|---|---|---:|---:|---:|---:|---|---|
| nut | 0 | F | F | F | F | **S** | 1388 | 56.4 | 12 | 58917 | agent_finished | success |
| nut | 1 | F | F | F | F | **S** | 1248 | 54.1 | 12 | 58931 | agent_finished | success |
| nut | 2 | F | F | F | F | **S** | 1388 | 52.6 | 12 | 58533 | agent_finished | success |
| nut | 3 | F | F | F | F | **S** | 1506 | 55.9 | 12 | 59096 | agent_finished | success |
| nut | 4 | F | F | F | F | **S** | 1624 | 60.7 | 14 | 69363 | agent_finished | success |
| restack | 0 | S | F | F | F | **S** | 1620 | 49.2 | 12 | 57408 | agent_finished | success |
| restack | 2 | S | F | F | F | **S** | 1620 | 48.2 | 10 | 47570 | agent_finished | success |
| stack | 0 | S | S | F | S | **S** | 939 | 42.3 | 8 | 38195 | agent_finished | success |
| stack | 3 | S | F | F | F | **S** | 939 | 44.4 | 10 | 47284 | agent_finished | success |
| wipe | 3 | F | F | — | F | **F** | 11870 | 188.9 | 42 | 225062 | agent_finished | wipe |
| wipe | 4 | F | F | — | — | **F** | 11216 | 188.8 | 42 | 227277 | agent_finished | wipe |

## 3. P4 grasp / insertion / recovery / failure stage

| Task | scene | grasp attempts | verified holds | slips | insert attempts | insert retries | search steps | yaw steps | recoveries | stage |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| nut | 0 | 1 | 1 | 0 | 1 | 0 | 1 | 0 | 1 | success |
| nut | 1 | 1 | 1 | 0 | 1 | 0 | 1 | 0 | 1 | success |
| nut | 2 | 1 | 1 | 0 | 1 | 0 | 1 | 0 | 1 | success |
| nut | 3 | 1 | 1 | 0 | 1 | 0 | 1 | 2 | 1 | success |
| nut | 4 | 1 | 1 | 0 | 1 | 0 | 1 | 4 | 1 | success |
| restack | 0 | 2 | 2 | 0 | 0 | 0 | 0 | 0 | 0 | success |
| restack | 2 | 2 | 2 | 0 | 0 | 0 | 0 | 0 | 0 | success |
| stack | 0 | 1 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | success |
| stack | 3 | 1 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | success |
| wipe | 3 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | wipe |
| wipe | 4 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | wipe |

A/G1/R1/R2 do not emit skill receipts, so grasp/insertion/recovery/stage fields are
`不可得` for them (the original harness has no such instrumentation); only termination and
step counts are comparable. This is why the table above is P4-only.

## 4. Engineering metrics

| Method | episodes | total decisions | total tool calls | median steps/1000s | infra errors |
|---|---:|---:|---:|---:|---:|
| A | 11 | 417 | 283 | 3194.6 | 0 |
| G1 | 11 | 649 | 373 | 583.2 | 0 |
| R1 | 9 | 966 | 292 | 662.2 | 0 |
| R2 | 10 | 1111 | 306 | 752.8 | 0 |
| P4 | 11 | 186 | 26 | 26748.8 | 0 |

`decisions` = model decision events (`decisions` for A/G1, `num_turns` for R1/R2/P4).
`tool calls` = commands observed in ops (A/G1/R1/R2) or P4 skill/agent commands.
`steps/1000s` uses simulator steps divided by episode wall seconds.

## 5. Same-scene deltas vs A and G1

| Task | scene | vs A | vs G1 |
|---|---:|---|---|
| nut | 0 | +1 | +1 |
| nut | 1 | +1 | +1 |
| nut | 2 | +1 | +1 |
| nut | 3 | +1 | +1 |
| nut | 4 | +1 | +1 |
| restack | 0 | 0 | +1 |
| restack | 2 | 0 | +1 |
| stack | 0 | 0 | 0 |
| stack | 3 | 0 | +1 |
| wipe | 3 | 0 | 0 |
| wipe | 4 | 0 | 0 |

P4 vs A: b=5 (P4-only wins), c=0 (A-only wins), net +5.
P4 vs G1: b=8, c=0, net +8.

## 6. Failure classification (per episode where P4 failed)

| Task | scene | stage | observed failure | evidence |
|---|---:|---|---|---|
| wipe | 3 | wipe | wipe evaluator still reports unwiped markers; no trajectory aborts | receipt fail=8 events; result.json stage=wipe; steps=11870 |
| wipe | 4 | wipe | wipe evaluator still reports unwiped markers; no trajectory aborts | receipt fail=8 events; result.json stage=wipe; steps=11216 |

A/G1 failures have no stage receipts; their termination is shown in section 2.

## 7. Boundaries

- 11 episodes only (Nut 5, Restack 2, Stack 2, Wipe 2); no claim over the full 7-task set.
- P4 is a task-aware geometric skill harness; A is the original terminal-only harness and G1
  is the P1d guarded-move harness. Success rates are same-scene comparisons, not a controlled
  ablation of one identical policy.
- Wipe is not achieved and is reported as a failure; no success predicate or budget was changed.
- No wrench topic exists, so force guards are unavailable and not fabricated.
