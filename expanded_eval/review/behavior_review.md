# Expanded behavior review

旧 3 个任务的计数来自 `review/behavior_review.json`，未重跑、未复审；新 4 个任务使用独立 `gpt-6-luna` Responses 会话两遍审查。

| task | video | empty_grasp | drop_or_slip | placement_or_insertion_failure | free_arm_irrelevant_motion | unplanned_handover | collision_or_unintended_contact | other_visible_failure | total |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| capbench_lift | review/inputs/capbench_lift/video.mp4 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 1 |
| capbench_stack | review/inputs/capbench_stack/video.mp4 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| capbench_nut | review/inputs/capbench_nut/video.mp4 | 0 | 1 | 1 | 0 | 0 | 0 | 0 | 2 |
| capbench_restack | expanded_eval/review_inputs/capbench_restack/video.mp4 | 0 | 0 | 4 | 0 | 0 | 0 | 0 | 4 |
| capbench_wipe | expanded_eval/review_inputs/capbench_wipe/video.mp4 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| capbench_twoarm_lift | expanded_eval/review_inputs/capbench_twoarm_lift/video.mp4 | 0 | 1 | 0 | 0 | 0 | 1 | 0 | 2 |
| capbench_handover | expanded_eval/review_inputs/capbench_handover/video.mp4 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## Totals

`empty_grasp`=1、`drop_or_slip`=2、`placement_or_insertion_failure`=5、`free_arm_irrelevant_motion`=0、`unplanned_handover`=0、`collision_or_unintended_contact`=1、`other_visible_failure`=0，总事件数 **9**；uncertain 0。

### capbench_lift

- 视频：`review/inputs/capbench_lift/video.mp4`；时长 17.75 s；审查帧 34。
- 结果：True / agent_finished。
- 过程总结：机器人第一次下降闭合夹爪时未抓住桌面上的红色方块，随后重新下降并成功夹持，再将方块抬离桌面；未发现掉落、碰撞或其他独立可见失败。

- `empty_grasp` 3.375–3.5 s；证据帧：review/inputs/capbench_lift/frames/frame_f0027_v03.38s.png, review/inputs/capbench_lift/frames/frame_f0028_v03.50s.png；第一次下降闭合夹爪后未夹住红色方块，方块仍留在桌面，构成一次空抓；随后重新下降并成功夹持。

### capbench_stack

- 视频：`review/inputs/capbench_stack/video.mp4`；时长 15.75 s；审查帧 19。
- 结果：True / agent_finished。
- 过程总结：机器人成功抓取红色方块并将其移动至绿色方块上方，红色方块随后稳定放置并叠在绿色方块上，夹爪张开后撤离。完整帧序列中未发现抓空、掉落滑脱、放置失败、无关手臂运动、错误交接、碰撞或其他明确可见失败。

- 未记录到有证据的失败事件。

### capbench_nut

- 视频：`review/inputs/capbench_nut/video.mp4`；时长 31.75 s；审查帧 45。
- 结果：False / agent_finished。
- 过程总结：机器人成功闭合夹爪并抬升方形螺母，随后在移动过程中螺母脱落；机器人继续前往目标区域并执行下降、打开夹爪和抬升的放置尝试，但螺母最终未插入方形peg。

- `drop_or_slip` 16.875–21.0 s；证据帧：review/inputs/capbench_nut/frames/frame_f0135_v16.88s.png, review/inputs/capbench_nut/frames/frame_f0168_v21.00s.png；方形螺母在夹爪抬升并继续移动过程中脱落，接触表显示其落在桌面上，随后未再随夹爪移动。
- `placement_or_insertion_failure` 24.375–29.625 s；证据帧：review/inputs/capbench_nut/frames/frame_f0195_v24.38s.png, review/inputs/capbench_nut/frames/frame_f0224_v28.00s.png, review/inputs/capbench_nut/frames/frame_f0237_v29.62s.png；机器人在目标区域进行了下降和打开夹爪的放置尝试，但螺母未插入方形peg，末帧仍显示放置失败。

### capbench_restack

- 视频：`expanded_eval/review_inputs/capbench_restack/video.mp4`；时长 86.125 s；审查帧 136。
- 结果：False / agent_finished。
- 过程总结：机器人多次抓取、搬运并释放红方块，但四次独立释放后的关键帧均显示红方块未稳定放置在绿方块顶部；最终两方块仍保持分离，未发现有充分帧证据支持其他失败类别。

- `placement_or_insertion_failure` 15.75–18.25 s；证据帧：expanded_eval/review_inputs/capbench_restack/frames/frame_f0126_v15.75s.png, expanded_eval/review_inputs/capbench_restack/frames/frame_f0128_v16.00s.png, expanded_eval/review_inputs/capbench_restack/frames/frame_f0146_v18.25s.png；第一次释放后红方块未稳定放置在绿方块顶部，放置失败。
- `placement_or_insertion_failure` 24.25–27.0 s；证据帧：expanded_eval/review_inputs/capbench_restack/frames/frame_f0194_v24.25s.png, expanded_eval/review_inputs/capbench_restack/frames/frame_f0215_v26.88s.png, expanded_eval/review_inputs/capbench_restack/frames/frame_f0216_v27.00s.png；第二次释放后红方块没有放到绿方块顶部，放置失败。
- `placement_or_insertion_failure` 32.625–47.125 s；证据帧：expanded_eval/review_inputs/capbench_restack/frames/frame_f0261_v32.62s.png, expanded_eval/review_inputs/capbench_restack/frames/frame_f0376_v47.00s.png, expanded_eval/review_inputs/capbench_restack/frames/frame_f0377_v47.12s.png；第三次放置尝试结束后仍未形成目标堆叠，方块保持分离。
- `placement_or_insertion_failure` 73.25–84.0 s；证据帧：expanded_eval/review_inputs/capbench_restack/frames/frame_f0586_v73.25s.png, expanded_eval/review_inputs/capbench_restack/frames/frame_f0600_v75.00s.png, expanded_eval/review_inputs/capbench_restack/frames/frame_f0672_v84.00s.png；最后一次释放后红方块仍未放在绿方块顶部，最终保持未完成的分离状态。

### capbench_wipe

- 视频：`expanded_eval/review_inputs/capbench_wipe/video.mp4`；时长 72.125 s；审查帧 94。
- 结果：True / agent_finished。
- 过程总结：机器人使用末端擦拭工具对桌面上的多处褐色污渍进行连续往复清洁，帧序列中未见抓空、掉落、交接、非计划碰撞或其他明确失败；末段桌面上的褐色残留已清除，任务成功。

- 未记录到有证据的失败事件。

### capbench_twoarm_lift

- 视频：`expanded_eval/review_inputs/capbench_twoarm_lift/video.mp4`；时长 55.375 s；审查帧 104。
- 结果：False / agent_finished。
- 过程总结：两臂多次接近并闭合夹爪尝试抓取物体；同步抬升时物体倾斜并失去稳定夹持，恢复过程中再次因非计划接触发生偏转，最终未能保持稳定的同步抬升。

- `drop_or_slip` 31.875–38.25 s；证据帧：expanded_eval/review_inputs/capbench_twoarm_lift/frames/frame_f0255_v31.88s.png, expanded_eval/review_inputs/capbench_twoarm_lift/frames/frame_f0280_v35.00s.png, expanded_eval/review_inputs/capbench_twoarm_lift/frames/frame_f0306_v38.25s.png；两臂同步抬升过程中，已抓取物体明显倾斜并失去稳定夹持，随后通过打开夹爪和回移两臂进行恢复。
- `collision_or_unintended_contact` 46.25–47.25 s；证据帧：expanded_eval/review_inputs/capbench_twoarm_lift/frames/frame_f0370_v46.25s.png, expanded_eval/review_inputs/capbench_twoarm_lift/frames/frame_f0377_v47.12s.png, expanded_eval/review_inputs/capbench_twoarm_lift/frames/frame_f0378_v47.25s.png；恢复抓取和移动阶段，夹爪或机械臂与物体发生非计划接触，使物体再次偏转。

### capbench_handover

- 视频：`expanded_eval/review_inputs/capbench_handover/video.mp4`；时长 2.75 s；审查帧 6。
- 结果：False / wall_clock。
- 过程总结：全部帧显示双臂基本保持初始姿态，仅可见夹爪处于打开状态；未发现抓取、抓空、抬升、交接、掉落、碰撞或其他明确可见失败事件。

- 未记录到有证据的失败事件。

