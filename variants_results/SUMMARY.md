# OpenRUA parallel improvement variants — final report (2026-12-18)

## 0. Setup

- 共同观测口径（所有组统一）：`/clock` → sim_time/sim_steps；`hand_frame(arm)`；`robot_client.wrench()` 修复（wrench 在 sensors，之前遍历 actuators 导致力守卫永不触发）；`guarded_move` 每次执行独立 receipt 目录 `<stamp>_<planhash8>_<pid>/receipt.jsonl`（保留 legacy latest 副本），receipt 带 `plan_sha256`、`call_source`、`sim_time_start/end_s`、`sim_steps_start/end`；`skill_runner` 传 `call_source=skill_runner`；`view_image` 调用数改为从 `rollout.jsonl` 的 function_call(name=view_image) 统计。
- 并行隔离：每集独立 ROS_DOMAIN_ID（150–220 池）、`unshare -rm` 私有 tmpfs /tmp、独立 workspace/CODEX_HOME/output/ROS_LOG_DIR/TMPDIR；scene spec 只读共享；全局 API 并发 3；整个 114 集 0 infra 失败、无 503/concurrency。
- 预算：15 分钟（smoke 与 5-scene 筛查统一）；trusted；gpt-6-luna / medium。

## 1. Smoke gate（30 集：3 失败任务 × scene_0 × 10 组，15 min）

| Variant | nut steps | twoarm steps | handover steps | Signal | Full? |
|---|---:|---:|---:|---|---|
| G1-1_tf_drift | 20 | 0 | 130 | yes | yes |
| G1-2_gap_closed | 792 | 0 | 0 | skipped: smoke: two-arm 没有调用 guarded_move（0 次），smoke 中无 gap 测量证据（工具级测试已验证 gap=0.0021m） | no |
| G1-3_ik_seed | 190 | 327 | 76 | yes | yes |
| G1-4_termination | 560 | 0 | 0 | skipped: smoke: 未见终止契约改善的可见信号（nut 560 步、twoarm/handover 0 步） | no |
| G1_base | 970 | 33 | 12 | baseline | baseline |
| P2-1_sync_closed | 730 | 1854 | 726 | yes | yes |
| P2-2_ik_seed | 320 | 275 | 0 | yes | yes |
| P2-3_gap_closed | 470 | 295 | 4 | yes | yes |
| P2-4_batch_loop | 0 | 33 | 0 | skipped: smoke: steps 33 vs P2_base 558；无批量阶段证据 | no |
| P2_base | 0 | 558 | 0 | baseline | baseline |

## 2. Full 5-scene results（每个通过变体 15 集 = 3 任务 × 5 scene；基线 G1_base/P2_base 各 15 集）

| Variant | n | success | median steps | median turns | median wall (s) | view_image total | guarded_move ops | skill_runner ops |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| G1_base | 15 | 0 | 33 | 68 | 618 | 65 | 98 | 1 |
| G1-1_tf_drift | 15 | 0 | 25 | 46 | 294 | 53 | 77 | 1 |
| G1-3_ik_seed | 15 | 0 | 36 | 52 | 372 | 61 | 76 | 0 |
| P2_base | 15 | 0 | 224 | 93 | 908 | 97 | 0 | 94 |
| P2-1_sync_closed | 15 | 0 | 730 | 89 | 719 | 79 | 1 | 124 |
| P2-2_ik_seed | 15 | 0 | 54 | 75 | 539 | 57 | 0 | 93 |
| P2-3_gap_closed | 15 | 0 | 122 | 92 | 908 | 118 | 0 | 81 |

## 3. Paired comparison vs same-path baseline（同 suite 同 scene，5 场景）

| Variant | Suite | n pairs | succ (v vs base) | med steps (v vs base) | med turns (v vs base) | med wall (v vs base) |
|---|---|---:|---|---|---|---|
| G1-1_tf_drift | capbench_nut | 5 | 0 vs 0 | 380 vs 970 | 92 vs 138 | 908 vs 909 |
| G1-1_tf_drift | capbench_twoarm_lift | 5 | 0 vs 0 | 0 vs 33 | 42 vs 68 | 268 vs 618 |
| G1-1_tf_drift | capbench_handover | 5 | 0 vs 0 | 2 vs 0 | 40 vs 36 | 237 vs 222 |
| G1-3_ik_seed | capbench_nut | 5 | 0 vs 0 | 370 vs 970 | 82 vs 138 | 908 vs 909 |
| G1-3_ik_seed | capbench_twoarm_lift | 5 | 0 vs 0 | 36 vs 33 | 60 vs 68 | 448 vs 618 |
| G1-3_ik_seed | capbench_handover | 5 | 0 vs 0 | 20 vs 0 | 44 vs 36 | 230 vs 222 |
| P2-1_sync_closed | capbench_nut | 5 | 0 vs 0 | 730 vs 530 | 84 vs 90 | 578 vs 908 |
| P2-1_sync_closed | capbench_twoarm_lift | 5 | 0 vs 0 | 1208 vs 106 | 92 vs 90 | 908 vs 908 |
| P2-1_sync_closed | capbench_handover | 5 | 0 vs 0 | 0 vs 148 | 52 vs 96 | 328 vs 908 |
| P2-2_ik_seed | capbench_nut | 5 | 0 vs 0 | 370 vs 530 | 86 vs 90 | 908 vs 908 |
| P2-2_ik_seed | capbench_twoarm_lift | 5 | 0 vs 0 | 84 vs 106 | 97 vs 90 | 908 vs 908 |
| P2-2_ik_seed | capbench_handover | 5 | 0 vs 0 | 0 vs 148 | 50 vs 96 | 268 vs 908 |
| P2-3_gap_closed | capbench_nut | 5 | 0 vs 0 | 460 vs 530 | 96 vs 90 | 908 vs 908 |
| P2-3_gap_closed | capbench_twoarm_lift | 5 | 0 vs 0 | 122 vs 106 | 86 vs 90 | 908 vs 908 |
| P2-3_gap_closed | capbench_handover | 5 | 0 vs 0 | 4 vs 148 | 68 vs 96 | 569 vs 908 |

## 4. Mechanism evidence (all full episodes, receipts_all.jsonl)

| Variant | sync tf rows | drift steps | med actual/requested | gap samples (sync) | gap samples (gripper) | MEASUREMENT_UNAVAILABLE | IK ok | IK fail |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| G1_base | 0 | 0 | None | 0 | 13 | 0 | 52 | 8 |
| G1-1_tf_drift | 12 | 222 | None | 0 | 20 | 0 | 30 | 9 |
| G1-3_ik_seed | 0 | 0 | None | 0 | 16 | 0 | 28 | 7 |
| P2_base | 0 | 0 | None | 0 | 16 | 0 | 26 | 9 |
| P2-1_sync_closed | 40 | 498 | 0.82 | 0 | 16 | 0 | 34 | 8 |
| P2-2_ik_seed | 0 | 0 | None | 0 | 16 | 0 | 28 | 5 |
| P2-3_gap_closed | 0 | 0 | None | 459 | 16 | 0 | 23 | 5 |

## 5. Findings

- **Task success: 0/114 episodes**（5-scene 15 集的每个变体及基线全部成功 0；smoke 亦 0）。15 分钟预算下没有任何变体或基线取得任务成功，因此无法给出成功率提升证据；五场景仅作工程筛查。
- **G1-1_tf_drift: 机制有效** — sync_delta 的 drift_source 从 joint_state/unavailable 变为 tf（12 条 receipt、222 个 chunk 带非空真实 TF 位移），守卫使用真实相对位移；但未转化为任务成功。
- **P2-1_sync_closed: 机制有效** — 40 条 tf sync receipt、498 个 chunk，实际/请求位移比中位数 0.82（旧模式约 0.05）；力守卫/漂移守卫保留（单测 GUARD_ABORT 生效）；未转化为任务成功。
- **P2-3_gap_closed: 机制有效** — 双臂 gripper gap_m 从 null 转为真实测量（459 个 sync chunk 有 gap，基线为 0）；未转化为任务成功。
- **P2-2_ik_seed: 部分有效** — IK fail 5/(28+5)=15.2% vs P2_base 9/(26+9)=25.7%；未转化为任务成功。
- **G1-3_ik_seed: 未见效** — IK fail 7/(28+7)=20% vs G1_base 8/(52+8)=13.3%，未降低 IK 失败率。
- **G1-2_gap_closed / G1-4_termination / P2-4_batch_loop: 跳过 full** — smoke 未出现预期机制信号（见上表原因）；工具级验证已单独通过（G1-2 gap=0.0021m 实测）。

## 6. Artifacts

- `variants_results/SUMMARY.md`（本文件）、`results_all.json`（114 集精简结果）、`metrics.json`、`smoke_summary.md`
- `variants_results/scripts/`：`var_runner.py`、`var_orchestrator.py`、`var_metrics.py`、`var_summary.py`、`var_join.py`、`signal_eval.py`、`var_jobs_smoke.json`、`var_jobs_full.json`
- `variants_results/templates/`：10 个变体 workspace 模板（G1_base, G1-1..4, P2_base, P2-1..4）
- 本地完整逐集产物（frames/transcript/ops/rollout）在 `artifacts/var_runs/`，未推 GitHub（体积大）。