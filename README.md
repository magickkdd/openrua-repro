# OpenRUA CaP-Bench Native Reproduction (`openrua-repro`)

Native (no-Docker) reproduction of the OpenRUA zero-abstraction **workspace-as-harness** method on seven CaP-Bench tasks: **Lift**, **Stack**, **Nut** (quick round, reused) plus **Restack**, **Wipe**, **Two-arm Lift**, **Handover** (expanded round) - one formal run per task, seed 0.

- Paper: [arXiv:2610.02459](https://arxiv.org/abs/2610.02459)
- Official repository: [terminalworld/OpenRUA](https://github.com/terminalworld/OpenRUA) (v0.33.3; upstream main commit `429a0ea029973a9ee91b92a76b669a70ee3ff42d` queried 2026-12-16; `capbench.yaml` sha256 `0bdc1a8c4da6295abe3ca15568c9f626a57bc711d0953b5f5d74291df9b00d0e`)
- API/model: OpenAI Responses API via `spacetime` (`https://spacetimeai.cc/v1`, `wire_api=responses`), model `gpt-6-luna`, reasoning effort `medium`
- Full artifact dataset (private): [https://huggingface.co/datasets/A2bao/openrua-repro-artifacts](https://huggingface.co/datasets/A2bao/openrua-repro-artifacts) - mirror used from the workstation: [https://hf-mirror.com/datasets/A2bao/openrua-repro-artifacts](https://hf-mirror.com/datasets/A2bao/openrua-repro-artifacts)
- Behavior review (independent-session re-review, same model): [review/behavior_review.md](review/behavior_review.md) / [review/behavior_review.json](review/behavior_review.json)

## P4 — Geometry-Guided Closed-Loop Manipulation (2026-12-19, `P4_geometry_v1`)

P4 replaces the ad-hoc per-step agent motion loop with a deterministic Python skill
(`tools/skills/p4_manipulate.py`) that does camera RGB-D geometry, multi-seed IK, gripper
control, closed-loop verification and retry in one process; the agent (`gpt-6-luna`,
spacetime responses, medium, seed 0, 20 min) calls the skill once per episode.

Formal 11-episode result on the same scenes as the A/B evaluation:

| Task | scene | A (orig) | B (P1d G1) | P4 |
|---|---:|---|---|---|
| nut | 0-4 | 0/5 | 0/5 | 0/5 |
| restack | 0, 2 | 2/2 | 0/2 | 1/2 |
| stack | 0, 3 | 2/2 | 1/2 | 2/2 |
| wipe | 3, 4 | 0/2 | 0/2 | 0/2 |
| **total** | 11 | **4/11** | **1/11** | **3/11** |

The P4 target (Nut >=4/5, total >=9/11) was **not met**. Full per-episode table,
failure analysis and boundary: `final_eval/P4_RESULTS.md`; design: `OPENRUA_P4_GEOMETRY_CONTROL.md`.
Code: `final_eval/p4_code/`; demos: `final_eval/p4_demos/`; raw runs/transcripts:
`final_eval/p4_results/`. Large frames and workspaces are in the HF dataset
`A2bao/openrua-repro-artifacts` under `p4/`.


## 数据与产物

- Hugging Face（正式）: https://huggingface.co/datasets/A2bao/openrua-repro-artifacts
- Hugging Face（hf-mirror 镜像）: https://hf-mirror.com/datasets/A2bao/openrua-repro-artifacts

分工：GitHub 保存代码、配置、复现步骤、结果摘要、行为审查报告和 demo 视频；Hugging Face 保存完整运行轨迹、原始日志、相机/证据帧、agent workspace、完整评测产物和审查原始数据（pass1/pass2 原始响应与 metadata）。GitHub 的 `runs/<run>/` 与 `review/` 是精简视图，HF 的 `runs/<run>/` 与 `review/` 是对应同名目录的完整版本；dataset 为私有，需登录 A2bao 账号访问。

| 任务 | GitHub 结果文件 | HF 完整子目录 |
|---|---|---|
| Lift | [result.json](runs/official_lift/trials/capbench_lift-0/seed0/result.json) | https://huggingface.co/datasets/A2bao/openrua-repro-artifacts/tree/main/runs/official_lift |
| Stack | [result.json](runs/official_stack/trials/capbench_stack-0/seed0/result.json) | https://huggingface.co/datasets/A2bao/openrua-repro-artifacts/tree/main/runs/official_stack |
| Nut | [result.json](runs/official_nut/trials/capbench_nut-0/seed0/result.json) | https://huggingface.co/datasets/A2bao/openrua-repro-artifacts/tree/main/runs/official_nut |
| Restack | [result.json](runs/expanded_capbench_restack/trials/capbench_restack-0/seed0/result.json) | https://huggingface.co/datasets/A2bao/openrua-repro-artifacts/tree/main/runs/expanded_capbench_restack |
| Wipe | [result.json](runs/expanded_capbench_wipe/trials/capbench_wipe-0/seed0/result.json) | https://huggingface.co/datasets/A2bao/openrua-repro-artifacts/tree/main/runs/expanded_capbench_wipe |
| Two-arm Lift | [result.json](runs/expanded_capbench_twoarm_lift/trials/capbench_twoarm_lift-0/seed0/result.json) | https://huggingface.co/datasets/A2bao/openrua-repro-artifacts/tree/main/runs/expanded_capbench_twoarm_lift |
| Handover | [result.json](runs/expanded_capbench_handover/trials/capbench_handover-0/seed0/result.json) | https://huggingface.co/datasets/A2bao/openrua-repro-artifacts/tree/main/runs/expanded_capbench_handover |

## Final Paired Evaluation (2026-12-18, 7 tasks x 5 scenes)

Frozen strongest candidate from prior rounds = **P1d G1** (`view_image` channel + `guarded_move` gripper step + short-stage docs, with P2/P3 optional tools present), arm **B** (`gripper_mode=trusted`). Baseline arm **A** = original harness tools (`gripper_mode=legacy`, no `guarded_move`). Same native root, same bridge process sequentially per scene, order alternated AB/BA by scene, model `gpt-6-luna` Responses API `medium`, 20 min budget per episode, seed 0, 7 tasks x 5 distinct scene specs each (35 pairs, 70 episodes, 0 infra failures).

**Outcome: no improvement; the frozen method is worse than the original harness in this paired evaluation.**

| Task | A (baseline) | B (P1d G1) | diff | b (A fail->B success) | c (A success->B fail) | McNemar p |
|---|---:|---:|---:|---:|---:|---:|
| Nut | 0/5 | 0/5 | +0.00 | 0 | 0 | 1.000 |
| Restack | 3/5 | 1/5 | -0.40 | 0 | 2 | 0.500 |
| Two-arm Lift | 0/5 | 1/5 | +0.20 | 1 | 0 | 1.000 |
| Handover | 0/5 | 0/5 | +0.00 | 0 | 0 | 1.000 |
| Lift | 4/5 | 3/5 | -0.20 | 0 | 1 | 1.000 |
| Stack | 5/5 | 1/5 | -0.80 | 0 | 4 | 0.125 |
| Wipe | 0/5 | 0/5 | +0.00 | 0 | 0 | 1.000 |
| **Total** | **12/35** | **6/35** | **-0.171** | **1** | **7** | **0.070** |

- Paired difference B-A = -6/35 = -17.1 percentage points; paired bootstrap 95% CI [-31.4%, -2.9%] (10,000 resamples); exact McNemar two-sided p = 0.070.
- Only one fail->success transition (Two-arm Lift scene 3); seven success->fail regressions (Restack scenes 0 and 2; Lift scene 1; Stack scenes 1, 2, 3, 4).
- Cost: B used median 2.55x baseline tokens per pair, median per-turn model latency 14-16 s vs 5-6 s baseline, and 11/35 B runs hit the 20-minute wall clock (A: 0/35). `guarded_move` was actually invoked 254 times across the 35 B runs; `view_image` was actually invoked 230 times; A made 0 of each. All 70 episodes passed the workspace leak check and scene readback match.
- Scope: 5 scenes per task, one model seed, 20 min budget. This is a paired comparison on this protocol only; it does not estimate full-benchmark performance. It does show the method cannot be claimed as an improvement on this evaluation.
- Machine-readable: [final_eval/analysis/TABLES.md](final_eval/analysis/TABLES.md), [final_eval/analysis/RESULTS.md](final_eval/analysis/RESULTS.md), [final_eval/analysis/episodes.json](final_eval/analysis/episodes.json), [final_eval/analysis/summary.json](final_eval/analysis/summary.json).

### Demo videos (replay from recorded frames, simulation not re-run)

All under `final_eval/demos/` (each has a sidecar `.json` with metrics):

| File | Task / scene | Arm | Verdict |
|---|---|---|---|
| `method_lift_scene0_success.mp4` | Lift scene 0 | B P1d G1 | SUCCESS |
| `method_lift_scene2_success.mp4` | Lift scene 2 | B P1d G1 | SUCCESS |
| `method_stack_scene0_success.mp4` | Stack scene 0 | B P1d G1 | SUCCESS |
| `method_restack_scene4_success.mp4` | Restack scene 4 | B P1d G1 | SUCCESS |
| `method_twoarm_lift_scene3_success.mp4` | Two-arm Lift scene 3 | B P1d G1 | SUCCESS |
| `baseline_restack_scene0_success.mp4` | Restack scene 0 | A baseline | SUCCESS (B failed same scene) |
| `baseline_stack_scene2_success.mp4` | Stack scene 2 | A baseline | SUCCESS (B failed same scene) |
| `method_nut_scene0_failure.mp4` | Nut scene 0 | B P1d G1 | FAILURE |
| `method_wipe_scene1_failure.mp4` | Wipe scene 1 | B P1d G1 | FAILURE |

Handover has no demo video: both arms made 0 simulation steps on every scene (only 1-2 post-restore frames), so a video would be a single still. Full per-episode data, frames, transcripts, ops, receipt files and the unmodified scene specs are in the HF dataset under `final_eval/`.

### Reproduction

```bash
# Generate scene specs and run one pair directly (API key via stdin into SPACETIME_API_KEY only)
/home/czx/venvs/spar-l0/bin/python artifacts/final_eval/final_ab_runner.py --suite capbench_lift --scene-idx 0 --out artifacts/final_eval/runs/capbench_lift/scene_0 --domain 150 --max-wall-min 20
# Full 35-pair orchestrator (global concurrency 3, isolated ROS_DOMAIN_ID/private /tmp per pair)
/home/czx/venvs/spar-l0/bin/python artifacts/final_eval/final_orchestrator.py --max-parallel 3 --wall-min 20 --log artifacts/final_eval/orch.log
# Analysis and demo composition
/home/czx/venvs/spar-l0/bin/python artifacts/final_eval/analyze_final_eval.py
/home/czx/venvs/spar-l0/bin/python artifacts/final_eval/render_tables.py
/home/czx/venvs/spar-l0/bin/python artifacts/final_eval/compose_final_demo.py --pair-dir artifacts/final_eval/runs/capbench_lift/scene_0 --tag B --out deliverables/final_eval_demos/method_lift_scene0_success.mp4
```

---

## Results (formal runs, one per task)

The three quick-version runs (`runs/official_*`) were reused as-is; the four expanded runs (`runs/expanded_*`) were added afterwards without rerunning the old ones. All seven use seed 0, `gpt-6-luna` via the `spacetime` Responses endpoint (`medium`), the same harness and `--max-wall-min 40` / `--record-every 4`.

| Task | Success | Locked step | Total steps | Wall (s) | OpenRUA turns | Shell commands | Total tokens |
|---|---:|---:|---:|---:|---:|---:|---:|
| `capbench_lift` | **True** | 410 | 500 | 880.24 | 84 | 23 | 1160880 |
| `capbench_stack` | **True** | 373 | 437 | 592.052 | 38 | 13 | 396397 |
| `capbench_nut` | **False** | - | 850 | 852.247 | 52 | 24 | 633806 |
| `capbench_restack` | **False** | - | 2690 | 1981.547 | 131 | 33 | 2337674 |
| `capbench_wipe` | **True** | 1847 | 2240 | 870.205 | 62 | 23 | 887724 |
| `capbench_twoarm_lift` | **False** | - | 1706 | 1973.092 | 104 | 27 | 1968950 |
| `capbench_handover` | **False** | - | 20 | 2409.631 | 99 | 33 | 2137372 |
| **Total (7 runs)** | **3/7** | - | 8443 | 9559.0 | 570 | 176 | 9522803 |

- **3/7 runs succeeded** (`lift`, `stack`, `wipe`); `nut`, `restack`, `twoarm_lift`, `handover` failed under each environment's original `_check_success()`.
- Success rate 3/7 = 42.9%, Wilson 95% CI 15.8%-75.0% (n=1 per task, so the interval is wide and not an estimate for the full benchmark).
- Episode wall time min 592.1 s / median 880.2 s / max 2409.6 s; per-turn model-request latency median 24.9 s; total tokens 9,522,803.
- Expanded-round failures: `restack` made four separate release attempts that never stacked the red cube on the green one; `twoarm_lift` lost the pot during synchronized lifting and hit the 40-minute agent budget with the grippers closed empty; `handover` spent the whole 40-minute budget on perception/servo setup, reached only 20 simulation steps and never completed a handover (`termination=wall_clock`).
- Machine-readable tables: [expanded_eval/summary.md](expanded_eval/summary.md), [expanded_eval/episodes.csv](expanded_eval/episodes.csv), [expanded_eval/task_summary.csv](expanded_eval/task_summary.csv), [expanded_eval/task_summary.json](expanded_eval/task_summary.json), [expanded_eval/turn_metrics.csv](expanded_eval/turn_metrics.csv). Simulator execution time is estimated as `steps_total x 0.05 s`; per-turn simulator time is marked `不可得`.

## Behavior Review (独立会话复评)

Two fresh independent Responses sessions per newly recorded video (pass 1 and pass 2, `gpt-6-luna` / `medium`, no main-agent context or self-summary). The three quick-round counts are reused unchanged from `review/behavior_review.json`; the four expanded videos were reviewed with fixed 1-second frames plus before/after keyframes of every command (136 / 94 / 104 / 6 frames).

| Task | empty_grasp | drop_or_slip | placement_or_insertion_failure | free_arm_irrelevant_motion | unplanned_handover | collision_or_unintended_contact | other_visible_failure | Total | uncertain |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `capbench_lift` | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 0 |
| `capbench_stack` | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| `capbench_nut` | 0 | 1 | 1 | 0 | 0 | 0 | 0 | 2 | 0 |
| `capbench_restack` | 0 | 0 | 4 | 0 | 0 | 0 | 0 | 4 | 0 |
| `capbench_wipe` | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| `capbench_twoarm_lift` | 0 | 1 | 0 | 0 | 0 | 1 | 0 | 2 | 0 |
| `capbench_handover` | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| **Total (7 videos)** | **1** | **2** | **5** | **0** | **0** | **1** | **0** | **9** | **0** |

Full report with per-event timestamps and evidence frames: [expanded_eval/review/behavior_review.md](expanded_eval/review/behavior_review.md) / [expanded_eval/review/behavior_review.json](expanded_eval/review/behavior_review.json). Scope: actual counts for these seven recorded videos only; no extrapolation to the full benchmark and no paper cross-configuration percentages.

## P1 Improvement Results (guarded_move / trusted gripper)

P1 adds `tools/action/guarded_move.py`, `tools/lib/robot_client.py`, real gripper-width readback, and updated action docs (`docs/30-action.md`, `docs/40-patterns.md`, `tools/README.md`). The stage-2 paired A/B plan was cut short by repeated provider 503/overload outages; the final B-only round ran each of the three previously-failing tasks once with the full P1 path (`gripper_mode=trusted`), one scene each.

### B-only runs (P1 full, trusted)

| Task | Result | Steps | Turns | Wall (s) | Tokens | Termination | guarded_move calls |
|---|---|---|---|---|---|---|---|
| `capbench_restack` | Fail | 0 | 26 | 200 | 277,081 | agent_finished | 0 |
| `capbench_twoarm_lift` | Fail | 0 | 26 | 140 | 257,395 | agent_finished | 0 |
| `capbench_handover` | Fail | 0 | 16 | 87 | 121,678 | agent_finished | 0 |

All three runs had `readback_match=true`, a consistent model hash, a clean workspace-leak check, and no infra failure. **`guarded_move.py` was never actually invoked** (0 executions in `ops.jsonl`); the counts that appear in the logs are documentation/text mentions only.

### Why the agent stopped before motion

Each run stopped at perception: the agent could capture images but had no way to turn them into usable geometry (no `chafa`/`jp2`/`tesseract`, no inline image viewer in the agent's terminal). It declined to move because it could not reliably locate the target and feared a collision or a drop.

### Comparison with original harness (expanded_eval)

| Task | Original harness | P1 B-only |
|---|---|---|
| `restack` | Fail, 2690 steps, 131 turns, 1982 s | Fail, 0 steps, 26 turns, 200 s |
| `twoarm_lift` | Fail, 1706 steps, 104 turns, 1973 s | Fail, 0 steps, 26 turns, 140 s |
| `handover` | Fail (wall_clock), 20 steps, 99 turns, 2410 s | Fail, 0 steps, 16 turns, 87 s |

The original harness also failed all three, but it did enter physical motion (20-2690 steps); the P1 runs stopped in perception and produced no motion, so P1's guarded motion path was not exercised on these tasks. This does not show a success improvement; it shows the perception bottleneck is upstream of the P1 motion tools.

### Nut paired A/B (5 scenes)

The 5 Nut scenes were paired within one bridge process (A=legacy, B=trusted). All five failed on both sides: b=0, c=0, b-c=0. Table: [nut_summary.md](p1_results/ab_runs/nut_summary.md).

### Files

- `p1_results/b_only/` - three task directories with `result.json`, `transcript.jsonl`, `ops.jsonl`, `rollout.jsonl`, `commands.sh`, `agent_command.json` and two keyframes each; plus `b_all_results.json`, `run.log`, `driver.log`.
- `p1_results/ab_runs/` - `CHECKPOINT.json`, `STOP_CHECKPOINT.md`, `nut_ab_results.json`, `nut_summary.md`.
- `p1_results/selftest/` - guarded-move receipts and plans from `p1_selftest` (single-arm), `p1_selftest_twoarm` (two-arm sync) and `p1_smoke` (lift).

This is engineering evidence, not a claim of improved task success. The full 46-run formal A/B was not completed (provider outages); the paired-scene infrastructure is documented locally in `artifacts/p1c_final_v2/REPORT.md` and is not committed here.


## P3 Results (RGB-D measurement + checkpoint compare)

Four previously-failing tasks were run once each with the P2+P3 workspace (`gripper_mode=trusted`, `scene_0`, `gpt-6-luna` via spacetime Responses, effort `medium`, 40-minute wall-clock cap). The workspace adds `tools/skill_runner.py` (batch skill runner, P2), `tools/perception/rgbd_measure.py` (RGB-D measurement, P3) and `tools/perception/checkpoint_compare.py` (before/after comparison, P3); `guarded_move.py` stays the motion entry point. Success predicates, evaluator and task configuration were not changed.

### Four-task results

| Task | Result | Steps | Turns | Wall (s) | Tokens | guarded_move executions | guarded receipt rows |
|---|---:|---:|---:|---:|---:|---:|---:|
| `capbench_nut` | Fail | 710 | 109 | 718 | 2,087,200 | 14 | 1 |
| `capbench_restack` | Fail | 300 | 44 | 272 | 598,461 | 3 | 2 |
| `capbench_twoarm_lift` | Fail | 153 | 70 | 521 | 1,395,290 | 5 | 2 |
| `capbench_handover` | Fail | 0 | 12 | 56 | 89,423 | 0 | 0 |

All four runs had `readback_match=true`, a consistent model hash, a clean workspace-leak check and no infra failure. Receipts for nut / restack / twoarm_lift are `DONE` stages with no `GUARD_ABORT`; `capbench_handover` stopped before any motion (0 steps, 0 guarded_move executions).

### P3 actual call counts (`ops.jsonl` executed commands, not text mentions)

| Task | `rgbd_measure.py` | `checkpoint_compare.py` | `guarded_move.py` | `skill_runner.py` |
|---|---:|---:|---:|---:|
| `capbench_nut` | 11 | 0 | 14 | 0 |
| `capbench_restack` | 10 | 0 | 3 | 0 |
| `capbench_twoarm_lift` | 8 | 0 | 5 | 0 |
| `capbench_handover` | 0 | 0 | 0 | 0 |

`skill_runner.py` was present in the workspace and read by the agent, but **never executed** in these four runs; `checkpoint_compare.py` was likewise never executed. P2 (batch skill runner) therefore has no behavioural evidence from this round; the observed motion effect comes from P3's `rgbd_measure.py` combined with `guarded_move.py`.

### Comparison with the P1 B-only group (`p1_results/b_only`)

| Task | P1 B-only: steps / turns / wall | P3: steps / turns / wall |
|---|---|---|
| `capbench_restack` | 0 / 26 / 200 s | 300 / 44 / 272 s |
| `capbench_twoarm_lift` | 0 / 26 / 140 s | 153 / 70 / 521 s |
| `capbench_handover` | 0 / 16 / 87 s | 0 / 12 / 56 s |

With P1 alone the agent stopped at perception (0 `guarded_move` executions, 0 steps). With P3's `rgbd_measure.py`, `capbench_restack` and `capbench_twoarm_lift` went from 0 steps to real physical motion (300 and 153 steps) and produced guarded receipts plus checkpoint images. All four tasks still failed the task objective, so this is evidence that the perception-to-motion path closed, not of improved task success. `capbench_nut` was not part of the three-task B-only round and has no B-only row.

### Files

- `p3_results/` - `p23_all_results.json`, `run.log`, `driver.log`; for each task `result.json`, `transcript.jsonl`, `ops.jsonl`, `rollout.jsonl` and 2-3 checkpoint images. `capbench_handover` never moved, so its two workspace camera snapshots (agentview.png, birdview.png) are included instead of guarded checkpoints.
- `native_openrua/openrua/sandbox/workspace/tools/skill_runner.py`, `tools/perception/rgbd_measure.py`, `tools/perception/checkpoint_compare.py` and updated `docs/30-action.md`, `docs/40-patterns.md`, `tools/README.md` - the P3 workspace state used for these runs.



## P1d / G1 / P2-forced results (2026-12-18)

### P1d changes

- **`view_image` channel**: Codex CLI 0.116.0 has a built-in `view_image` tool; with the `spacetime` Responses provider it returns the PNG to the model as an `input_image` content block (verified offline and in the four G1 runs). No proxy or adapter was needed. Workspace docs now describe the loop `cam_snap -> view_image -> pixel/region -> px2world / rgbd_measure` (`docs/20-perception.md`, `docs/40-patterns.md`, `tools/README.md`).
- **`guarded_move.py` gripper step**: generic `gripper` step `{arm, position, effort, min_gap_m, max_gap_m}` records the commanded target position, the measured finger gap from `/joint_states`, checkpoints and optional gap guards; `release` also records the measured gap. Docs now state "one plan = one short stage" (`docs/30-action.md`, `docs/40-patterns.md`).
- **P2-forced mode** (used for the `p2force` runs only): a `require_skill_runner` marker in the workspace root makes the direct CLIs (`guarded_move.py`, `ik_move.py`, `gripper_cmd.py`, `fjt_send.py`, `base_goto.py`, `rgbd_measure.py`, `checkpoint_compare.py`) print `{"status":"BLOCKED"}`; only `skill_runner.py` executes. Without the marker the template behaves as before.

### G0 offline vision gate (no simulation)

Three first frames of Restack / Two-arm Lift / Handover, fresh session each, `gpt-6-luna` / medium, only public camera images: **3/3 correct** (`view_image` called 1 / 1 / 2 times).

| Task | Answer (pixels in the given view) |
|---|---|
| `restack` | `green_on_top_of_red`, red [307,310], green [307,307], free table bbox [340,330,410,385] |
| `twoarm_lift` | pot [323,291], green handle [305,261], blue handle [341,325] |
| `handover` | hammer head [89,280], handle [111,249] (agentview) |

### G1 runs (P1d, one scene per task, `scene_0`, trusted, 40 min)

| Run | Task | Success | Steps | Turns | Wall (s) | guarded_move exec | Receipt | Termination | Tokens |
|---|---|---:|---:|---:|---:|---:|---|---|---:|
| G1 parallel | `capbench_restack` | **True** | 1760 | 168 | 921 | 36 | yes (DONE) | agent_finished | 4,550,547 |
| G1 parallel | `capbench_nut` | False | 1100 | 165 | 2400 | 20 | yes (DONE) | wall_clock | 3,962,655 |
| G1 parallel | `capbench_twoarm_lift` | False | 850 | 146 | 2004 | 25 | yes (DONE) | agent_finished | 3,552,701 |
| G1 parallel | `capbench_handover` | False | 954 | 179 | 2400 | 23 | yes (DONE) | wall_clock | 5,166,472 |
| G1 serial | `capbench_restack` | **True** | 1160 | 106 | 992 | 19 | yes (DONE) | agent_finished | 1,839,916 |

`first_motion_seconds` is **不可得** for all runs: this runner's `ops.jsonl` rows carry `t0=null`.

### P2-forced runs (`require_skill_runner`, one scene per task, trusted, 40 min)

| Task | Success | Steps | Turns | Wall (s) | skill_runner exec | guarded_move direct exec | Termination | Tokens |
|---|---:|---:|---:|---:|---:|---:|---|---:|
| `capbench_restack` | **True** | 2020 | 112 | 741 | 12 | 0 (via skill_runner) | agent_finished | 3,353,247 |
| `capbench_nut` | False | 0 | 66 | 395 | 4 | 0 (via skill_runner) | agent_finished | 1,159,611 |
| `capbench_twoarm_lift` | False | 1318 | 210 | 2400 | 22 | 0 (via skill_runner) | wall_clock | 6,757,453 |
| `capbench_handover` | False | 33 | 70 | 423 | 6 | 0 (via skill_runner) | agent_finished | 1,517,034 |

### Complete four-task table (all rounds)

`guarded_move exec` is the exact count of executed `python3 tools/action/guarded_move.py` commands in `ops.jsonl` (text mentions excluded). "P3" is `rgbd_measure.py` executions / guarded checkpoint PNGs.

| Round | Task | Success | Steps | Turns | Wall (s) | guarded_move exec | guarded_move really called | P1d (view_image / gripper step) | P3 (rgbd_measure / checkpoints) |
|---|---|---:|---:|---:|---:|---:|---|---|---|
| P1 B-only | `capbench_restack` | False | 0 | 26 | 200 | 0 | no | no | - |
| P1 B-only | `capbench_twoarm_lift` | False | 0 | 26 | 140 | 0 | no | no | - |
| P1 B-only | `capbench_handover` | False | 0 | 16 | 87 | 0 | no | no | - |
| P3 (P2+P3) | `capbench_nut` | False | 710 | 109 | 718 | 14 | yes | no | 11 / 34 |
| P3 (P2+P3) | `capbench_restack` | False | 300 | 44 | 272 | 3 | yes | no | 10 / 14 |
| P3 (P2+P3) | `capbench_twoarm_lift` | False | 153 | 70 | 521 | 5 | yes | no | 8 / 18 |
| P3 (P2+P3) | `capbench_handover` | False | 0 | 12 | 56 | 0 | no | no | 0 / 0 |
| P1d G1 | `capbench_restack` | **True** | 1760 | 168 | 921 | 36 | yes | yes | 22 / 36 |
| P1d G1 | `capbench_nut` | False | 1100 | 165 | 2400 | 20 | yes | yes | 3 / 34 |
| P1d G1 | `capbench_twoarm_lift` | False | 850 | 146 | 2004 | 25 | yes | yes | 0 / 0 |
| P1d G1 | `capbench_handover` | False | 954 | 179 | 2400 | 23 | yes | yes | 0 / 0 |
| P2-forced | `capbench_restack` | **True** | 2020 | 112 | 741 | 0 (12x via skill_runner) | yes (inside skill_runner) | yes | 0 / 62 |
| P2-forced | `capbench_nut` | False | 0 | 66 | 395 | 0 (4x via skill_runner) | yes (inside skill_runner) | yes | 0 / 0 |
| P2-forced | `capbench_twoarm_lift` | False | 1318 | 210 | 2400 | 0 (22x via skill_runner) | yes (inside skill_runner) | yes | 0 / 0 |
| P2-forced | `capbench_handover` | False | 33 | 70 | 423 | 0 (6x via skill_runner) | yes (inside skill_runner) | yes | 0 / 2 |

### Parallel run notes

- Concurrency: two G1 runs in parallel (nut + restack) while p2force twoarm_lift was still active = 3 concurrent API sessions; after restack finished, two more G1 runs were added (twoarm_lift + handover). Peak 3 concurrent API sessions with distinct `ROS_DOMAIN_ID` (225 p2force; 226-229 G1) and isolated output directories.
- API errors: 0 (no 503/concurrency/auth). 3 transient `Reconnecting 1/5 (Transport error: timeout)` events (nut 2, handover 1) recovered.
- Resources: each bridge about 1.1-1.3 GB RSS (3 bridges ~3.5 GB); host RAM used 13-14 / 125 GB. GPU VRAM (18.5 GB) belongs to `hf_openai_server.py`, not the OpenRUA bridges (CPU/EGL rendering).
- Speed: G1 restack parallel 921 s vs serial 992 s (-7%); four-task G1 parallel span 57.6 min vs the sum of serial agent wall times 128.8 min (~2.2x faster).

### Files

- `p1d_results/g0/` - G0 answers and `g0_results.json`.
- `p1d_results/g1_serial/` and `p1d_results/g1_parallel/` - per task `result.json`, `transcript.jsonl`, `ops.jsonl`, `rollout.jsonl`, `receipt.jsonl`, `run.log`, `b_all_results.json`/`b_results.json` and 3 keyframes (agentview initial/mid/final).
- `p2force_results/` - per task the same set plus `p2force_results.json`, `p2force_all_results.json`, `run.log`, `driver.log`, `receipts/` (skill_run receipts) and 2-3 keyframes.
- `native_openrua/openrua/sandbox/workspace/` - P1d and P2-forced updates (`guarded_move.py` gripper step, `robot_client.py` `skill_runner_required`, CLI guards, updated docs, P3 tools).


## Parallel improvement variants (2026-12-18)

Common observation fixes applied to all groups: `/clock` sim-time/sim-steps, `hand_frame(arm)` helper, `robot_client.wrench()` subscription bug fix (wrench entries live under `sensors`, the old loop over `actuators` meant force guards could never fire), per-execution receipt dirs `guarded_move_receipts/<stamp>_<planhash8>_<pid>/receipt.jsonl` (plus legacy latest copy) with `plan_sha256`, `call_source`, `sim_time_start/end_s`, `sim_steps_start/end`, and `view_image` call counts taken from `rollout.jsonl` `function_call(name=view_image)`.

Parallel isolation: per-episode `ROS_DOMAIN_ID` (pool 150–220), `unshare -rm` private tmpfs `/tmp`, per-episode workspace / CODEX_HOME / output / ROS_LOG_DIR / TMPDIR; read-only shared scene specs; global API concurrency 3. 114 episodes ran with **0 infra failures** and no 503/concurrency errors.

### Smoke gate (30 episodes: 3 failing tasks × scene_0 × 10 groups, 15 min)

| Variant | nut steps | twoarm steps | handover steps | Gate |
|---|---:|---:|---:|---|
| G1-1_tf_drift | 20 | 0 | 130 | PASS (tf drift measured) |
| G1-3_ik_seed | 190 | 327 | 76 | PASS (IK ok, 0 fail) |
| P2-1_sync_closed | 730 | 1854 | 726 | PASS (ratio 0.82) |
| P2-2_ik_seed | 320 | 275 | 0 | PASS (IK ok, 0 fail) |
| P2-3_gap_closed | 470 | 295 | 4 | PASS (gap measured 295) |
| G1_base | 970 | 33 | 12 | baseline |
| P2_base | 0 | 558 | 0 | baseline |
| G1-2_gap_closed | 792 | 0 | 0 | SKIP full: no two-arm guarded_move call in smoke |
| G1-4_termination | 560 | 0 | 0 | SKIP full: no visible termination signal |
| P2-4_batch_loop | 0 | 33 | 0 | SKIP full: steps 33 vs P2_base 558, no batch evidence |

### Full 5-scene results (15 episodes per passing variant and baseline, 15 min each)

**Task success: 0/114 episodes** (all variants and baselines). Under the 15-minute screening budget no variant or baseline succeeded on any of the 3 tasks, so no success-rate improvement can be claimed. What follows is mechanism-level evidence.

| Variant | n | success | med steps | med turns | med wall (s) | sync tf rows | drift steps | med actual/requested | gap samples (sync) | IK ok | IK fail |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| G1_base | 15 | 0 | 33 | 68 | 618 | 0 | 0 | - | 0 | 52 | 8 |
| G1-1_tf_drift | 15 | 0 | 25 | 46 | 294 | 12 | 222 | - | 0 | 30 | 9 |
| G1-3_ik_seed | 15 | 0 | 36 | 52 | 372 | 0 | 0 | - | 0 | 28 | 7 |
| P2_base | 15 | 0 | 224 | 93 | 908 | 0 | 0 | - | 0 | 26 | 9 |
| P2-1_sync_closed | 15 | 0 | 730 | 89 | 719 | 40 | 498 | 0.82 | 0 | 34 | 8 |
| P2-2_ik_seed | 15 | 0 | 54 | 75 | 539 | 0 | 0 | - | 0 | 28 | 5 |
| P2-3_gap_closed | 15 | 0 | 122 | 92 | 908 | 0 | 0 | - | 459 | 23 | 5 |

Mechanism findings:

- **G1-1_tf_drift: effective mechanism** — sync_delta drift now comes from real hand TF (`drift_source=tf`, 12 receipts / 222 chunks with non-null drifts) instead of joint-norm proxy; no task success.
- **P2-1_sync_closed: effective mechanism** — closed-loop sync_delta reaches median 0.82 of requested displacement (old open-loop ~0.05); force/drift guards retained (unit test GUARD_ABORT fires); no task success.
- **P2-3_gap_closed: effective mechanism** — two-arm gripper gap measurement goes from null to real values (459 sync chunks), no task success.
- **P2-2_ik_seed: partially effective** — IK fail rate 5/33 = 15.2% vs P2_base 9/35 = 25.7%; no task success.
- **G1-3_ik_seed: not effective** — IK fail 7/35 = 20% vs G1_base 8/60 = 13.3%.
- Skipped from full for lack of smoke signal: G1-2_gap_closed, G1-4_termination, P2-4_batch_loop.

Files: [variants_results/SUMMARY.md](variants_results/SUMMARY.md), `variants_results/results_all.json` (114 episode summaries), `variants_results/metrics.txt`, `variants_results/scripts/` (runner/orchestrator/analysis), `variants_results/templates/` (10 variant workspace templates).

## Environment and Versions

- Workstation: Ubuntu 22.04.5 LTS, kernel 6.2.0-37-generic, NVIDIA GeForce RTX 4090 D 24 GB, driver 535.309.01, ROS 2 Humble (378 packages).
- Bridge runtime: Python 3.10.12 venv `/home/czx/venvs/openrua-bridge` with system ROS 2 `rclpy`; `numpy 1.26.4`, `scipy 1.13.1`, `mujoco 3.3.7`, `robosuite 1.5.1` (CaP-X fork), `capx 0.1.0`, `gymnasium 1.3.0`, `viser 1.0.30`, `robot-descriptions 3.1.0`, `yourdfpy 0.0.60`, `trimesh 4.12.2`, `h5py 3.16.0`, `numba 0.66.0`, `termcolor 3.3.0`, `msgpack 1.2.4`.
- Host runner: Python 3.11.18 (`/home/czx/venvs/spar-l0`), Codex CLI 0.116.0, OpenAI Python SDK 3.68.0.
- MoveIt Panda resources: `ros-humble-moveit-resources-panda-description` `2.0.7-1jammy.20261031.124728` and `ros-humble-moveit-resources-panda-moveit-config` `2.0.7-1jammy.20261110.124018`, unpacked without root into `moveit_extract/opt/ros/humble` and loaded via `AMENT_PREFIX_PATH`.
- Upstream references (large/unmodified repos and simulation assets are **not** included): OpenRUA commit `429a0ea029973a9ee91b92a76b669a70ee3ff42d`; CaP-X commit `53e9966d7a8e2fa7494676772bccc35280f5c0ed`; robosuite fork commit `97292732ed909ac3ae116579fb768607034a4dbd`; sam3 fork commit `6fe87d64a5beb9084923d7a9e002741178635b09`.

## Native Adaptation and Minimal Changes

1. **No Docker**: the bridge runs directly in Python 3.10 + ROS 2 Humble + EGL; MoveIt `move_group` is launched locally via the upstream launch file.
2. **Source restoration**: OpenRUA was fetched via jsDelivr CDN after GitHub git/codeload transport failures; missing CLI modules were restored and CDN 301 redirect stubs were replaced with real upstream documents (`workspace/docs/30-action.md` 138 B -> 6712 B). Final `native_openrua` has 0 redirect stubs and 0 empty Python files.
3. **Bridge patch**: `native_openrua/openrua/robot/sim/bridge/main.py` starts MoveIt's `ros2 launch` in its own process group and kills the group on shutdown; see [patches/moveit_pgid.patch](patches/moveit_pgid.patch). CLI command registration was trimmed for native use; see [patches/openrua_cli_trim.patch](patches/openrua_cli_trim.patch). No controller, observation, task, or success-predicate semantics were changed.
4. **Agent**: Codex CLI 0.116.0 with custom Responses provider `spacetime`, model `gpt-6-luna`, `model_reasoning_effort=medium`, `web_search=disabled`, `features.apps=false`; fresh `CODEX_HOME` per trial.
5. **Secret handling**: keys are injected only via environment variables (`SPACETIME_API_KEY`); no key is written into configs, READMEs, commits or logs; all artifacts were scanned/scrubbed and final secret scan returned 0 hits.
6. **Limitations**: native mode has no container isolation or network whitelist; CaP-Bench placement is unseeded, so open-loop replays did not reproduce success; formal runs used a 40-minute wall-clock cap (< paper's 240-minute protocol ceiling); one run per task; not a full benchmark evaluation.

## Repository Layout

```text
README.md                      # this file
REPORT.md                      # complete reproduction report
results.json                   # machine-readable official/replay/demo results
native_runner.py               # formal trial runner (bridge + preflight + Codex + RPC scoring)
compose_run_video.py           # per-run video from saved frames + rollout timestamps
compose_demo.py                # replay demo composer (terminal + cameras)
run_review_api.py              # independent Responses-API behavior review runner
run_review_session.py          # Codex-CLI review helper and category/template definitions
configs/                       # capbench.yaml
patches/                       # minimal patches + source restoration notes
native_openrua/                # modified OpenRUA 0.33.3 runtime package used natively
runs/                          # selected configs/results/commands/videos for official and replay runs
review/                        # behavior_review.md/json, pass1/pass2 outputs
expanded_eval/                 # 7-run summary tables and expanded behavior review
p3_results/                    # P3 four-task runs (result/transcript/ops/rollout + checkpoints)
p1d_results/                   # P1d G0 vision answers, G1 serial/parallel runs (result/transcript/ops/rollout + keyframes)
p2force_results/               # P2-forced skill_runner-only runs (result/transcript/ops/rollout/receipts + keyframes)
variants_results/              # 2026-12-18 parallel improvement variants: summary, results_all.json, scripts, templates
```

Full trajectories, transcripts, rollout logs, camera frames, workspaces, complete logs, contact sheets and behavior-review evidence frames are in the Hugging Face dataset: **https://huggingface.co/datasets/A2bao/openrua-repro-artifacts** (private; mirror: https://hf-mirror.com/datasets/A2bao/openrua-repro-artifacts).

## Videos and Result Files

| Task | Run video (GitHub) | Result file (GitHub) | Full artifacts (HF) |
|---|---|---|---|
| Lift | [run_video.mp4](runs/official_lift/trials/capbench_lift-0/seed0/run_video.mp4) | [result.json](runs/official_lift/trials/capbench_lift-0/seed0/result.json) | [runs/official_lift](https://huggingface.co/datasets/A2bao/openrua-repro-artifacts/tree/main/runs/official_lift) |
| Stack | [run_video.mp4](runs/official_stack/trials/capbench_stack-0/seed0/run_video.mp4) | [result.json](runs/official_stack/trials/capbench_stack-0/seed0/result.json) | [runs/official_stack](https://huggingface.co/datasets/A2bao/openrua-repro-artifacts/tree/main/runs/official_stack) |
| Nut | [run_video.mp4](runs/official_nut/trials/capbench_nut-0/seed0/run_video.mp4) | [result.json](runs/official_nut/trials/capbench_nut-0/seed0/result.json) | [runs/official_nut](https://huggingface.co/datasets/A2bao/openrua-repro-artifacts/tree/main/runs/official_nut) |
| Restack | [run_video.mp4](runs/expanded_capbench_restack/trials/capbench_restack-0/seed0/run_video.mp4) | [result.json](runs/expanded_capbench_restack/trials/capbench_restack-0/seed0/result.json) | [runs/expanded_capbench_restack](https://huggingface.co/datasets/A2bao/openrua-repro-artifacts/tree/main/runs/expanded_capbench_restack) |
| Wipe | [run_video.mp4](runs/expanded_capbench_wipe/trials/capbench_wipe-0/seed0/run_video.mp4) | [result.json](runs/expanded_capbench_wipe/trials/capbench_wipe-0/seed0/result.json) | [runs/expanded_capbench_wipe](https://huggingface.co/datasets/A2bao/openrua-repro-artifacts/tree/main/runs/expanded_capbench_wipe) |
| Two-arm Lift | [run_video.mp4](runs/expanded_capbench_twoarm_lift/trials/capbench_twoarm_lift-0/seed0/run_video.mp4) | [result.json](runs/expanded_capbench_twoarm_lift/trials/capbench_twoarm_lift-0/seed0/result.json) | [runs/expanded_capbench_twoarm_lift](https://huggingface.co/datasets/A2bao/openrua-repro-artifacts/tree/main/runs/expanded_capbench_twoarm_lift) |
| Handover | [run_video.mp4](runs/expanded_capbench_handover/trials/capbench_handover-0/seed0/run_video.mp4) | [result.json](runs/expanded_capbench_handover/trials/capbench_handover-0/seed0/result.json) | [runs/expanded_capbench_handover](https://huggingface.co/datasets/A2bao/openrua-repro-artifacts/tree/main/runs/expanded_capbench_handover) |

Expanded review inputs (frames, contact sheets, decision logs) and the pass1/pass2 raw responses live in the HF dataset under `expanded_eval/`. All videos are composed from saved live-run frames plus rollout timestamps (no rerun); the handover run recorded only 6 samples before hitting the wall-clock cap.

## Reproduction Steps

1. **Native environment**: Ubuntu 22.04 + ROS 2 Humble; create a Python 3.10 venv with system site packages and install the pinned bridge packages + editable CaP-X/robosuite fork (versions above). Unpack the MoveIt Panda debs into `moveit_extract/opt/ros/humble`.
2. **Upstream checkouts**: place CaP-X at commit `53e9966d7a8e2fa7494676772bccc35280f5c0ed` (with robosuite fork `97292732ed909ac3ae116579fb768607034a4dbd`) under `sources/cap-x/`; `native_openrua/` in this repository contains the modified runtime/workspace template. Apply/verify patches under `patches/`; do not commit API keys.
3. **Run formal trials** (from repository root; API key read from stdin into `SPACETIME_API_KEY` only):
```bash
IFS= read -r SPACETIME_API_KEY
SPACETIME_API_KEY="${SPACETIME_API_KEY%$'\r'}"
export SPACETIME_API_KEY
/home/czx/venvs/spar-l0/bin/python native_runner.py --suite capbench_lift  --run-id official_lift  --seed 0 --max-wall-min 40
/home/czx/venvs/spar-l0/bin/python native_runner.py --suite capbench_stack --run-id official_stack --seed 0 --max-wall-min 40
/home/czx/venvs/spar-l0/bin/python native_runner.py --suite capbench_nut   --run-id official_nut   --seed 0 --max-wall-min 40
```
Expanded round (new tasks only; old runs above are not repeated):
```bash
/home/czx/venvs/spar-l0/bin/python native_runner.py --suite capbench_restack      --run-id expanded_capbench_restack      --seed 0 --max-wall-min 40 --record-every 4
/home/czx/venvs/spar-l0/bin/python native_runner.py --suite capbench_wipe         --run-id expanded_capbench_wipe         --seed 0 --max-wall-min 40 --record-every 4
/home/czx/venvs/spar-l0/bin/python native_runner.py --suite capbench_twoarm_lift  --run-id expanded_capbench_twoarm_lift  --seed 0 --max-wall-min 40 --record-every 4
/home/czx/venvs/spar-l0/bin/python native_runner.py --suite capbench_handover     --run-id expanded_capbench_handover     --seed 0 --max-wall-min 40 --record-every 4
```
4. **Compose run videos** from saved frames + rollout timestamps (no rerun):
```bash
/usr/bin/python3.10 compose_run_video.py --trial-dir runs/official_lift/trials/capbench_lift-0/seed0 --fps 8
/usr/bin/python3.10 compose_run_video.py --trial-dir runs/official_stack/trials/capbench_stack-0/seed0 --fps 8
/usr/bin/python3.10 compose_run_video.py --trial-dir runs/official_nut/trials/capbench_nut-0/seed0 --fps 8
```
5. **Behavior review**: pass1/pass2 outputs and evaluation inputs are under `review/` (full frames/sheets in the HF dataset); `run_review_api.py` runs independent Responses-API sessions with `gpt-6-luna` at `medium` effort. For the expanded round:
```bash
/usr/bin/python3.10 compose_run_video.py --trial-dir runs/expanded_capbench_restack/trials/capbench_restack-0/seed0 --fps 8
/usr/bin/python3.10 prepare_review_inputs_expanded.py --trial-dir runs/expanded_capbench_restack/trials/capbench_restack-0/seed0 --task capbench_restack --fps 8
/home/czx/venvs/spar-l0/bin/python run_review_api.py --task capbench_restack --pass 1 --input-root expanded_eval/review_inputs --out-root expanded_eval/review
/home/czx/venvs/spar-l0/bin/python run_review_api.py --task capbench_restack --pass 2 --input-root expanded_eval/review_inputs --out-root expanded_eval/review
/home/czx/venvs/spar-l0/bin/python build_expanded_review.py && /home/czx/venvs/spar-l0/bin/python build_expanded_eval.py
```

### P4 v2 update (2026-12-19, `P4_geometry_v2`)

After fixing the Nut grasp (proper z-down rotation, data-driven handle point, candidate retries,
lifted-top hold verification), the 11 formal scenes were rerun:
**Nut 2/5, Restack 0/2, Stack 2/2, Wipe 0/2 => 4/11** (v1 was 3/11; A baseline 4/11).
Per-episode table and analysis: `final_eval/P4_RESULTS_V2.md`; runs: `final_eval/p4_results_v2/`;
demos: `final_eval/p4_demos/P4v2_*.mp4`. Nut/wipe targets remain unmet.

### P4 v4 update (2026-12-19, `P4_geometry_v4`)

Geometry-guided closed-loop manipulation skill (Nut/Stack/Restack/Wipe). Fixes over v2:
release above the peg top instead of beside it (the peg is 13 cm tall), verified holds via
finger gap + elevated gold pixels, release-yaw IK search with <=25 deg gradual wrist rotation,
FK-checked insertion search, baseline-subtracted peg evidence, and an agentview detection
fallback for Stack. Same 11 scenes as A/G1 (identical scene_sha256, readback_match=true).

**Result: Nut 5/5, Restack 2/2, Stack 2/2, Wipe 0/2 => 9/11** (A on the same scenes 4/11,
G1 1/11). Wipe is not achieved and is reported as such. See `final_eval/P4_RESULTS_V4.md`
for the A/G1/R1/R2/P4 same-scene table, per-episode metrics and failure analysis; runs in
`final_eval/p4_results_v4/`; demos in `final_eval/p4_demos_v4/`.

### Final round: A/G1/R1/R2/P4 same-scene stats + 22 demos (2026-12-19)

`final_eval/P4_FINAL_STATS.md` / `p4_final_stats.json` summarize all five methods on the same
11 scenes: P4 **9/11** (Nut 5/5, Restack 2/2, Stack 2/2, Wipe 0/2), A 4/11, G1 1/11,
R1 0/9 (2 missing), R2 1/10 (1 missing). The report includes per-episode success/steps/wall/turns/tokens/
termination, P4 grasp/insertion/recovery/failure-stage metrics, engineering metrics
(decisions, tool calls, steps per 1000 s, infra errors) and same-scene deltas.

`final_eval/p4_demos_final/` contains 22 videos: for each of the 11 scenes one A baseline
(original harness) and one P4 run. A videos are composed from the three saved keyframes per
run and are labeled `RECORDED KEYFRAME REPLAY` (full A frame dumps were not saved); P4 videos
use the full recorded frame sequences. Both show task, method, success/failure, steps, turns,
wall time, `agentview` and wrist views, and are recorded replays (no re-simulation).
