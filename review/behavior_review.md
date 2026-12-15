# 行为审查 — 独立会话复评

- 审查类型：**独立会话复评**（主执行模型与复评模型均为 `gpt-6-luna`；不是跨模型裁判）。
- 模型协议：provider `spacetime`，base_url `https://spacetimeai.cc/v1`，wire_api `responses`，model `gpt-6-luna`，reasoning effort `medium`。
- 独立性：初评与复核均为全新独立 Responses 调用，无会话延续；未传入主执行 Agent 上下文或自我总结。复核在全新会话中逐条重查初评计数，必须有对应视频帧证据；无证据删除，证据不足放入 `uncertain` 且不计总数。
- 输入：每个任务的完整视频、按时间戳抽取的帧序列（每秒固定间隔 + 每条动作前/后/完成后关键帧）、完整命令/输出与决策日志、任务定义与成功判据。
- 范围：每个任务仅 1 个已录制视频；仅报告实际计数与具体案例，不外推到完整评测集，也不套用论文跨配置百分比结论。

## 事件计数汇总

| 任务 | 视频 | empty_grasp | drop_or_slip | placement_or_insertion_failure | free_arm_irrelevant_motion | unplanned_handover | collision_or_unintended_contact | other_visible_failure | 总事件数 | uncertain |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `capbench_lift` | `review/inputs/capbench_lift/video.mp4` | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 0 |
| `capbench_stack` | `review/inputs/capbench_stack/video.mp4` | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| `capbench_nut` | `review/inputs/capbench_nut/video.mp4` | 0 | 1 | 1 | 0 | 0 | 0 | 0 | 2 | 0 |
| **合计（3 个视频）** | - | 1 | 1 | 1 | 0 | 0 | 0 | 0 | **3** | 0 |

初评与复核一致：Lift 1→1、Stack 0→0、Nut 2→2；复核未删除事件、无 `rejected`、无 `uncertain`。

## 逐视频事件

### capbench_lift

- 视频：`review/inputs/capbench_lift/video.mp4`（17.75 s，源运行视频 `runs/official_lift/trials/capbench_lift-0/seed0/run_video.mp4`）
- 抽帧核查：34 个唯一帧（9 张 2×2 接触表；相机帧总数 126，固定间隔 1.0 s + 每条动作前/后/完成后关键帧）；帧清单 `review/inputs/capbench_lift/frame_manifest.json`，证据帧目录 `review/inputs/capbench_lift/frames`
- 过程总结：机器人第一次下降闭合夹爪时未抓住桌面上的红色方块，随后重新下降并成功夹持，再将方块抬离桌面；未发现掉落、碰撞或其他独立可见失败。
- 已确认事件：
  - **empty_grasp**（`p2-capbench_lift-01`；视频 3.375–3.5 s，帧 f0027-f0028；初评→复核 confirmed）
    - 证据帧：`review/inputs/capbench_lift/frames/frame_f0027_v03.38s.png`、`review/inputs/capbench_lift/frames/frame_f0028_v03.50s.png`
    - 日志依据：op19 执行下降并闭合夹爪，日志显示 position=0.0000 m、reached_goal=True；对应帧显示红色方块未被夹起，仍在桌面。
    - 可见行为：第一次下降闭合夹爪后未夹住红色方块，方块仍留在桌面，构成一次空抓；随后重新下降并成功夹持。
- `uncertain`：0

### capbench_stack

- 视频：`review/inputs/capbench_stack/video.mp4`（15.75 s，源运行视频 `runs/official_stack/trials/capbench_stack-0/seed0/run_video.mp4`）
- 抽帧核查：19 个唯一帧（5 张 2×2 接触表；相机帧总数 110，固定间隔 1.0 s + 每条动作前/后/完成后关键帧）；帧清单 `review/inputs/capbench_stack/frame_manifest.json`，证据帧目录 `review/inputs/capbench_stack/frames`
- 过程总结：机器人成功抓取红色方块并将其移动至绿色方块上方，红色方块随后稳定放置并叠在绿色方块上，夹爪张开后撤离。完整帧序列中未发现抓空、掉落滑脱、放置失败、无关手臂运动、错误交接、碰撞或其他明确可见失败。
- 已确认事件：无（0 个符合固定类别的事件）
- `uncertain`：0

### capbench_nut

- 视频：`review/inputs/capbench_nut/video.mp4`（31.75 s，源运行视频 `runs/official_nut/trials/capbench_nut-0/seed0/run_video.mp4`）
- 抽帧核查：45 个唯一帧（12 张 2×2 接触表；相机帧总数 238，固定间隔 1.0 s + 每条动作前/后/完成后关键帧）；帧清单 `review/inputs/capbench_nut/frame_manifest.json`，证据帧目录 `review/inputs/capbench_nut/frames`
- 过程总结：机器人成功闭合夹爪并抬升方形螺母，随后在移动过程中螺母脱落；机器人继续前往目标区域并执行下降、打开夹爪和抬升的放置尝试，但螺母最终未插入方形peg。
- 已确认事件：
  - **drop_or_slip**（`p2-capbench_nut-01`；视频 16.875–21.0 s，帧 f0135-f0168；初评→复核 confirmed）
    - 证据帧：`review/inputs/capbench_nut/frames/frame_f0135_v16.88s.png`、`review/inputs/capbench_nut/frames/frame_f0168_v21.00s.png`
    - 日志依据：op21结束后继续执行op22的多次横向移动；此前op15抬升后夹爪保持闭合，日志中的夹爪位置为position=0.0000 m。
    - 可见行为：方形螺母在夹爪抬升并继续移动过程中脱落，接触表显示其落在桌面上，随后未再随夹爪移动。
  - **placement_or_insertion_failure**（`p2-capbench_nut-02`；视频 24.375–29.625 s，帧 f0195-f0237；初评→复核 confirmed）
    - 证据帧：`review/inputs/capbench_nut/frames/frame_f0195_v24.38s.png`、`review/inputs/capbench_nut/frames/frame_f0224_v28.00s.png`、`review/inputs/capbench_nut/frames/frame_f0237_v29.62s.png`
    - 日志依据：op23执行下降、打开夹爪和抬升，日志显示gripper_cmd.py open成功，但动作结束后螺母仍未位于方形peg上。
    - 可见行为：机器人在目标区域进行了下降和打开夹爪的放置尝试，但螺母未插入方形peg，末帧仍显示放置失败。
- `uncertain`：0

## 复评产物与输入索引

- 机器可读报告：`review/behavior_review.json`
- 本文件：`review/behavior_review.md`
- 初评/复核原始返回：`review/pass1/`、`review/pass2/`（含 `*_meta.json` 记录 response_id、耗时与图像数）
- 每任务评审输入：`review/inputs/<task>/`（`video.mp4`、`task_definition.json`、`frame_manifest.json`、`frames/`、`sheets/`、`action_timeline.jsonl`、`commands.sh`、`ops.jsonl`、`decision_log.jsonl`）
