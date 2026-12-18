## Task-level paired table (5 scenes per task, A=original harness, B=P1d G1)

| Task | A success | B success | diff | b (A fail -> B success) | c (A success -> B fail) | McNemar p |
|---|---:|---:|---:|---:|---:|---:|
| Nut | 0/5 | 0/5 | +0.00 | 0 | 0 | 1.000 |
| Restack | 3/5 | 1/5 | -0.40 | 0 | 2 | 0.500 |
| Two-arm Lift | 0/5 | 1/5 | +0.20 | 1 | 0 | 1.000 |
| Handover | 0/5 | 0/5 | +0.00 | 0 | 0 | 1.000 |
| Lift | 4/5 | 3/5 | -0.20 | 0 | 1 | 1.000 |
| Stack | 5/5 | 1/5 | -0.80 | 0 | 4 | 0.125 |
| Wipe | 0/5 | 0/5 | +0.00 | 0 | 0 | 1.000 |
| **Total** | **12/35** | **6/35** | **-0.171** | **1** | **7** | 0.070 |

## Cost / effort by task (median over 5 scenes)

| Task | arm | steps | turns | wall s | first motion s | model latency median s | latency P95 s | tokens | guarded_move calls |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Nut | A (baseline) | 2131 | 118 | 662 | 65.6 | 6.0 | 13.5 | 2087385 | 0 |
| Nut | B (P1d G1) | 610 | 116 | 1200 | 27.2 | 15.1 | 32.3 | 2275247 | 68 |
| Restack | A (baseline) | 1000 | 64 | 312 | 33.6 | 6.4 | 14.7 | 739106 | 0 |
| Restack | B (P1d G1) | 860 | 112 | 949 | 51.7 | 16.0 | 36.2 | 2302693 | 61 |
| Two-arm Lift | A (baseline) | 679 | 54 | 500 | 32.1 | 6.2 | 12.8 | 785549 | 0 |
| Two-arm Lift | B (P1d G1) | 0 | 38 | 282 | 54.3 | 8.6 | 25.9 | 398917 | 7 |
| Handover | A (baseline) | 0 | 26 | 200 | 38.6 | 6.7 | 14.2 | 269564 | 0 |
| Handover | B (P1d G1) | 0 | 33 | 293 | 31.3 | 8.0 | 23.2 | 356425 | 2 |
| Lift | A (baseline) | 300 | 42 | 278 | 97.6 | 5.4 | 12.9 | 483433 | 0 |
| Lift | B (P1d G1) | 360 | 68 | 691 | 36.1 | 14.0 | 33.9 | 1061255 | 30 |
| Stack | A (baseline) | 630 | 55 | 342 | 34.4 | 5.3 | 15.2 | 617100 | 0 |
| Stack | B (P1d G1) | 560 | 114 | 874 | 24.4 | 15.0 | 23.4 | 2243551 | 55 |
| Wipe | A (baseline) | 1412 | 58 | 327 | 50.4 | 6.0 | 12.2 | 684726 | 0 |
| Wipe | B (P1d G1) | 300 | 77 | 829 | 35.3 | 12.9 | 21.2 | 1203429 | 31 |

## Per-scene detail

### Nut
| scene | A | B | A steps | B steps | A turns | B turns | A wall s | B wall s | B guarded_move | B termination |
|---|:--:|:--:|---:|---:|---:|---:|---:|---:|---:|---|
| 0 | F | F | 2660 | 610 | 140 | 120 | 662 | 1200 | 10 | wall_clock |
| 1 | F | F | 0 | 1570 | 18 | 189 | 81 | 1200 | 24 | wall_clock |
| 2 | F | F | 2131 | 700 | 134 | 116 | 754 | 1200 | 10 | wall_clock |
| 3 | F | F | 2590 | 609 | 118 | 116 | 680 | 1200 | 14 | wall_clock |
| 4 | F | F | 2030 | 520 | 104 | 105 | 560 | 1200 | 10 | wall_clock |

### Restack
| scene | A | B | A steps | B steps | A turns | B turns | A wall s | B wall s | B guarded_move | B termination |
|---|:--:|:--:|---:|---:|---:|---:|---:|---:|---:|---|
| 0 | S | F | 1330 | 1150 | 64 | 115 | 312 | 1200 | 16 | wall_clock |
| 1 | F | F | 0 | 280 | 22 | 59 | 157 | 803 | 7 | agent_finished |
| 2 | S | F | 1160 | 860 | 65 | 112 | 546 | 1200 | 15 | wall_clock |
| 3 | F | F | 0 | 280 | 28 | 82 | 164 | 823 | 5 | agent_finished |
| 4 | S | S | 1000 | 970 | 80 | 134 | 411 | 949 | 18 | agent_finished |

### Two-arm Lift
| scene | A | B | A steps | B steps | A turns | B turns | A wall s | B wall s | B guarded_move | B termination |
|---|:--:|:--:|---:|---:|---:|---:|---:|---:|---:|---|
| 0 | F | F | 0 | 0 | 20 | 28 | 89 | 210 | 0 | agent_finished |
| 1 | F | F | 679 | 0 | 82 | 38 | 500 | 282 | 0 | agent_finished |
| 2 | F | F | 1905 | 0 | 66 | 28 | 508 | 174 | 0 | agent_finished |
| 3 | F | S | 1174 | 408 | 54 | 75 | 507 | 1196 | 6 | agent_finished |
| 4 | F | F | 0 | 20 | 26 | 52 | 136 | 421 | 1 | agent_finished |

### Handover
| scene | A | B | A steps | B steps | A turns | B turns | A wall s | B wall s | B guarded_move | B termination |
|---|:--:|:--:|---:|---:|---:|---:|---:|---:|---:|---|
| 0 | F | F | 0 | 0 | 26 | 30 | 126 | 206 | 0 | agent_finished |
| 1 | F | F | 0 | 0 | 14 | 34 | 86 | 293 | 0 | agent_finished |
| 2 | F | F | 0 | 0 | 26 | 22 | 201 | 108 | 0 | agent_finished |
| 3 | F | F | 0 | 0 | 32 | 33 | 200 | 322 | 0 | agent_finished |
| 4 | F | F | 0 | 7 | 27 | 56 | 323 | 421 | 2 | agent_finished |

### Lift
| scene | A | B | A steps | B steps | A turns | B turns | A wall s | B wall s | B guarded_move | B termination |
|---|:--:|:--:|---:|---:|---:|---:|---:|---:|---:|---|
| 0 | S | S | 280 | 760 | 42 | 146 | 473 | 800 | 15 | agent_finished |
| 1 | S | F | 290 | 470 | 44 | 68 | 469 | 691 | 4 | agent_finished |
| 2 | S | S | 300 | 270 | 36 | 56 | 181 | 680 | 6 | agent_finished |
| 3 | S | S | 540 | 360 | 54 | 82 | 278 | 680 | 0 | agent_finished |
| 4 | F | F | 300 | 280 | 28 | 66 | 111 | 721 | 5 | agent_finished |

### Stack
| scene | A | B | A steps | B steps | A turns | B turns | A wall s | B wall s | B guarded_move | B termination |
|---|:--:|:--:|---:|---:|---:|---:|---:|---:|---:|---|
| 0 | S | S | 550 | 560 | 55 | 117 | 472 | 1200 | 11 | wall_clock |
| 1 | S | F | 630 | 530 | 42 | 82 | 190 | 874 | 10 | agent_finished |
| 2 | S | F | 2000 | 530 | 106 | 98 | 562 | 529 | 10 | agent_finished |
| 3 | S | F | 630 | 836 | 52 | 139 | 342 | 1200 | 14 | wall_clock |
| 4 | S | F | 550 | 680 | 60 | 114 | 248 | 560 | 10 | agent_finished |

### Wipe
| scene | A | B | A steps | B steps | A turns | B turns | A wall s | B wall s | B guarded_move | B termination |
|---|:--:|:--:|---:|---:|---:|---:|---:|---:|---:|---|
| 0 | F | F | 0 | 180 | 16 | 62 | 116 | 380 | 3 | agent_finished |
| 1 | F | F | 1460 | 300 | 58 | 96 | 327 | 829 | 9 | agent_finished |
| 2 | F | F | 2032 | 0 | 107 | 30 | 680 | 215 | 0 | agent_finished |
| 3 | F | F | 1412 | 560 | 82 | 99 | 442 | 1200 | 7 | wall_clock |
| 4 | F | F | 0 | 840 | 26 | 77 | 148 | 1200 | 12 | wall_clock |

## Transitions

- Nut: fail->success none; success->fail none
- Restack: fail->success none; success->fail scene 0, scene 2
- Two-arm Lift: fail->success scene 3; success->fail none
- Handover: fail->success none; success->fail none
- Lift: fail->success none; success->fail scene 1
- Stack: fail->success none; success->fail scene 1, scene 2, scene 3, scene 4
- Wipe: fail->success none; success->fail none
