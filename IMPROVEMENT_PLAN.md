改进会收敛为三层：先修 “动作回执可信 + 运动闭环 + 双臂同步”，再做通用批量执行器降低 Handover 的探索开销，最后补 RGB-D 目标测量与放置复核。验证上不能直接复用现有 seed 0 做配对，因为配置里 placement 未固定；需要先由评估端保存并重放相同初始场景，且场景真值不进入 agent 工作区。

# 一页精简结论

**核心判断：首要问题不是模型不够强，而是 “动作回执不可信、执行过程开环、失败后又按错误状态继续规划”。** Nut、Restack、Two-arm Lift 都符合这条主链；Handover 则是感知探索、ROS 客户端重建和推理延迟耗尽预算，尚未进入真正的交接控制。

一个关键代码问题是：CaP 仿真桥接的 GripperCommand 结果固定填写 `position=0.0、reached_goal=True`，不代表真实指宽；Nut 和 Two-arm Lift 却把它作为抓取证据。与此同时，starter `ik_move` 只有单次 IK、单次轨迹，没有多 seed、FK 到位复核或运动后物理验证。

建议按以下顺序改进：

表格

| 优先级 | 通用方案 | 主要覆盖 | 成本 | 预期收益与风险 |
| --- | --- | --- | --- | --- |
| **P1** | **可信回执 + 守卫生运动客户端 + 双臂同步** | Nut、Two-arm Lift；部分改善 Restack、Handover | 4–6 天 | 最直接消除空夹运输、IK 后误到位、双臂不同步；风险是传感器噪声、分步运动增加耗时 |
| **P2** | **可复用 ROS 客户端与批量 Skill Runner** | Handover，及所有任务的轮数 /tokens | 2–4 天 | 减少重复初始化、环境探索和 agent 级重试；风险是长批量程序降低中途纠错能力 |
| **P3** | **通用 RGB-D 测量与前后检查点比较** | Restack、Nut、双臂把手定位 | 4–7 天 | 减少错误目标坐标和 “颜色区域存在就算成功”；风险是遮挡、标定误差和错误关联 |

**最先做 P1。** 它不是任务专用 pick/place 策略，而是把论文成功轨迹中出现的 “分阶段运动、真实指宽检查、力 / 位置守卫、双臂同进程发送、失败后停止” 沉淀成通用工具；目标、阈值和任务流程仍由 agent 根据公开传感器现场决定。论文中 OpenRUA 在 CaP-Bench 上 97% 的 episode 出现自写运动客户端、60.14% 出现反馈程序，而当前快速轮为 0/3，这一差异值得优先补齐，但当前样本太小，不能直接据此推断成功率差距。[arXiv](https://arxiv.org/html/2610.02459v1)

验证最低做 **46 次**：四个失败任务各 5 个配对场景、A/B 两组，共 40 次；Lift、Stack、Wipe 各 1 个配对回归场景，共 6 次。现有单次 seed 0 只能作历史案例，不能直接当配对基线。

---

# 一、失败根因拆解

## 1. Nut：首先是抓取运输失败，IK 和插入误差是后续问题

证据链：

- `official_nut/.../commands.sh` op5 读取 GripperCommand 返回的 `position=0.0000`，随后认定夹持成功；但该字段在桥接代码中并未填入真实测量值。
- 视频与行为审查记录显示，螺母在 **16.875–19.5 秒运输阶段掉落**，之后机械臂是在空夹状态下继续运动。
- op9–11 对销附近位姿连续得到 IK `-31`，`ik_move.py` 没有 seed / 姿态搜索；后续改为手工关节轨迹，依然没有解决 “手中无物”。
- op15 的最终检查只是检测 HSV 饱和颜色区域。螺母和销都呈棕色，检测到四个区域并不能证明 “该螺母套在该销上”。
- 因此根因排序为：**抓取确认失真 → 运输掉落未检测 → 错误状态继续规划 → IK / 插入几何失败 → 感知误验收**。

## 2. Restack：目标几何和放置验证错误，不是单纯释放高度问题

- op6 的红方块抓取位置为 `(-0.079,-0.100)`，第一次放置目标为 `(-0.090,-0.095)`，横向只移动约 1 cm；这与视频中红、绿方块仍明显分离一致。
- op10 才重新做红绿块投影测量，后续多次放置又混入人工修改坐标，没有形成 “重新测量目标 → 到位 → 接触 → 释放 → 复核” 的闭环。
- 四次释放分别见 op7、op12、op15、op18；最终检查仍只是分别寻找红、绿颜色区域，没有检查两者三维相对位置、上下关系或释放后的稳定支撑。
- 根因排序为：**目标点测量 / 关联错误 → 开环放置 → 无支撑与相对位姿验证 → agent 级重复同一错误流程**。IK 在这里不是首要矛盾。

## 3. Two-arm Lift：抓取几何、同步控制和回执误判共同失效

- op14–17 通过手工修改 joint 2、joint 7 寻找把手姿态；双臂机器 `planning: null`，因此只能直接写关节目标，没有 FK / 相对位姿闭环。
- op19、op22 使用 shell `&` 启动两个独立客户端。并发进程不等于同步控制：没有统一阶段、相对 transform 漂移约束或任一夹爪失稳时的共同停止。
- 视频显示 **31.875–38.25 秒抬升时锅掉落**；op20 随后读取到接近零的 “position” 并继续，这仍受到上述 GripperCommand 回执问题影响。
- 行为审查记录到碰撞；当前 planning scene 初始为空，单纯 IK/FJT 也不会自动获得场景碰撞规避。
- 根因排序为：**把手抓取不稳定 → 双臂缺乏同步与相对位姿保持 → 掉落未正确检测 → 空夹继续规划**。

## 4. Handover：主要是推理与执行管理失败，不是交接控制器本身失败

- 33 个 shell op 中，只有 op23 真正驱动物理动作，即打开两个夹爪，共 20 个仿真步；其余时间用于文档、相机、坐标转换、进程和源码探索。
- `turn_metrics.csv` 中模型延迟中位数为 **29.534 秒**，最大单轮 **703.397 秒**；99 次决策、约 117 万 tokens，最终触发 2400 秒上限。
- op24–32 还检查了运行配置、MoveIt 日志和任务源码，却没有形成可复用客户端或进入交接运动。
- 根因为：**任务探索没有快速收敛 → 每个程序重建 ROS 连接和感知流程 → 模型推理主导墙钟 → 无运动进度时被超时终止**。

另有一项审计风险：op32 读取了 `human_oracle_code/two_arm_handover_oracle.yaml` 和 CaP-X 集成源码，这与论文的 zero-oracle 口径不一致。本方案没有使用其中的任务解法；正式 A/B 应对两组统一封锁 oracle/benchmark 源码路径，并作为独立的数据泄漏修复，不计入 P1 收益。[arXiv](https://arxiv.org/html/2610.02459v1)

---

# 二、P1 最小可落地版本

## 修改文件

以复现仓库的 `native_openrua` 为修改对象：

1. `openrua/robot/sim/bridge/ros/controllers.py`
   - `_gripper` 返回真实闭合后的平均指宽、实际 effort、reached/stalled。
   - 不再固定返回 `position=0.0`。
2. `openrua/sandbox/workspace/tools/action/gripper_cmd.py`
   - 除 action result 外，再从 `/joint_states` 读取实际指宽。
   - 输出 `commanded_per_finger_m`、`measured_per_finger_m`、`gap_m`。
   - 明确打印：**指宽只是抓取证据之一，不等于物体仍在手中。**
3. 新增 `tools/lib/robot_client.py`
   - 统一封装公开 ROS 接口：joint state、TF/FK、wrench、IK、FJT、Cartesian twist、双夹爪和相机检查点。
   - 支持单臂和双臂，不读取任何仿真物体状态。
4. 新增 `tools/action/guarded_move.py`
   - 多次 IK seed、FK 误差检查、运动后的实际到位检查。
   - 支持小步相对运动、力 / 位置守卫、双臂同步阶段和安全释放依赖。
   - 输出结构化 JSONL、停止原因及检查点图片。
5. 更新 `docs/30-action.md`、`docs/40-patterns.md`、`tools/README.md`
   - 将现有 “act → verify” 建议改为新工具的默认使用路径。
   - 禁止把原始 GripperCommand `position` 当作真实指宽。

不修改 `native_runner.py` 的成功判定、任务配置或原始评估器。

## 工具接口

```
python3 tools/action/guarded_move.py plan.json
```

Agent 根据 RGB-D、TF、joint state 现场生成 `plan.json`：

```
{
  "type": "sync_delta",
  "arms": ["left", "right"],
  "delta_world": [0, 0, 0.02],
  "max_step_m": 0.005,
  "guards": {
    "relative_drift_m": "<agent_threshold>",
    "min_gap_m": "<agent_threshold>",
    "max_wrench_delta_N": "<agent_threshold>"
  },
  "checkpoint_cameras": ["front", "wrist"]
}
```

所有阈值由 agent 根据当前物体和传感器设置，工具不提供 Nut、Restack 等任务专用默认值。用于抓取时不允许无说明地写死零宽闭合，避免持续挤压并弹出物体。

## 执行流程与伪代码

```
公开 RGB-D / TF / joint state
        ↓
agent 计算目标、姿态与容差，生成 plan.json
        ↓
guarded_move 在同一 ROS 进程中执行
        ↓
真实 joint/TF/wrench/camera 回读
        ↓
JSONL 回执 + 停止原因 + 检查点图片
        ↓
agent 决定继续、重新测量或恢复
```

```
for step in agent_spec.steps:
    before = sense_public_topics()

    if step.type == "ik_fjt":
        solution = ik_with_current_and_nearby_seeds(step.target)
        require(solution exists)
        require(fk_error(solution, step.target) < step.tolerance)
        send_trajectory(solution)

    elif step.type == "sync_delta":
        for chunk in split_motion(step.delta, step.max_step):
            send_both_arm_commands_before_waiting(chunk)
            state = sense_public_topics()
            if guard_violated(state, step.guards):
                stop_both()
                return GUARD_ABORT

    elif step.type == "release":
        require(previous_motion.status == DONE)
        open_gripper()

    save_receipt_and_checkpoints()
```

关键是：**IK 失败、轨迹未到位或守卫触发时，后续 release 不执行。**

## 可观测性与成功判据保持不变

- 不增加物体真值、接触真值、目标位姿或 benchmark predicate。
- 输入仍只有原来的 camera、depth、TF、joint state、wrench 和机器清单。
- `DONE/GUARD_ABORT` 只表示工具阶段状态，**不表示任务成功**。
- agent 仍自行判断任务是否完成；原评估器继续按原成功谓词逐步锁存成功。
- 所有请求、测量和守卫阈值均写入工作区，agent 可检查、修改或绕过该工具。

---

# 三、P2、P3 的落地范围

**P2：批量 Skill Runner**

- 新增 `tools/skill_runner.py`，让 agent 的 Python/JSON 程序复用同一个 ROS client 和订阅缓存。
- 一个调用可执行 “感知 → 短运动 → 回读 → 修正” 的多轮循环，模型只在阶段边界介入。
- 每阶段设置最大墙钟、最大仿真步、取消和检查点，避免长程序失控。
- runner 仅向 agent 提供剩余墙钟、已执行步数和动作失败计数，不暴露成功谓词。
- 主要解决 Handover 的探索与推理开销，也减少其他任务重复写客户端的 tokens。

**P3：通用 RGB-D 测量与检查点比较**

- 新增 `rgbd_measure.py`：agent 给定 ROI、颜色 / 高度过滤条件，工具输出三维质心、范围、点数、有效深度比例和重投影叠加图。
- 新增 `checkpoint_compare.py`：在同一相机、相近机械臂姿态下比较前后帧，跟踪 agent 指定的目标 ID，并测量目标间相对位置。
- 不自动输出 “叠放成功” 或 “插入成功”，只输出可审计的几何证据；遮挡或跨视角不一致时返回不确定，而不是猜测。

---

# 四、公平验证方案

1. **固定条件**
   - 相同 `gpt-6-luna`、Responses API、medium effort。
   - 每次 fresh session、40 分钟活动墙钟、原成功谓词和评估器。
   - 除新增工具外，模型可见的传感器信息不变；不换模型、不延长超时。
2. **真正配对初始场景**
   - 当前配置包含 `unseeded_placement: true`，论文也指出 CaP-Bench 的 trial/seed 不保证固定初始布局，因此仅写 “seed 0–4” 不足以配对。
   - 评估端为每个任务生成并保存 5 个初始场景，A/B 重放同一场景；场景真值仅供 reset，不进入 agent 工作区。
   - A/B 顺序交替为 AB、BA，降低 API 漂移和机器负载偏差。[arXiv](https://arxiv.org/html/2610.02459v1)
3. **最少实验次数**
   - Nut、Restack、Two-arm Lift、Handover：每任务 5 个场景 × 2 组 = **40 次**。
   - Lift、Stack、Wipe：各 1 个配对场景 = **6 次回归测试**。
   - 合计 **46 次**。通过筛选后，再扩展到每失败任务 10 个配对场景；5 场景结果只作为工程门槛，不宣称统计显著。
4. **主指标**
   - 每任务及四任务总体成功率、配对净增成功数。
   - 配对 discordant 数：`b=基线失败/P1成功`，`c=基线成功/P1失败`。
   - 活动墙钟、首次物理运动时间、Handover 仿真步数。
   - 决策轮数、输入 / 输出 / 缓存 tokens。
   - 动作失败数：IK 无解、轨迹非零错误、守卫中止、空夹抬升、未到位释放、碰撞分别计数。
5. **采用或放弃标准**
   - **采用**：20 个失败任务配对中 `b-c≥4`、`c≤1`，至少 3 个任务出现 P1 独有成功，且三项原成功任务无回归。
   - **继续小修**：`b-c=2–3`，且视频 / 回执证实目标机制已改善。
   - **放弃或重设计**：`b-c≤1`、出现 2 次及以上原成功任务回归，或 tokens / 轮数中位数增加超过 25% 仍无明显成功收益。
   - 全部配对结果公开，不能只挑单次成功视频。

---

# 五、仍建议补充的原始文件

当前公开材料足以确定上述主因，但以下文件可提高归因精度：

- 四个失败任务完整 `transcript.jsonl`、`ops.jsonl`，尤其是命令 stdout/stderr。
- 完整 `bridge.log`、`moveit.log`、`runner.log`。
- Nut 第一次闭夹、试举和运输开始时的指宽、腕部图像与 wrench。
- Restack op10 的实际坐标输出，以及四次释放前后的 RGB-D 检查点。
- Two-arm Lift 两次抬升期间逐阶段双臂 TF、真实指宽和 wrench。
- 评估端初始场景快照 / RNG 状态，用于严格 A/B 重放。

缺少这些文件不妨碍先实施 P1，但目前无法可靠统计历史 “动作失败数”，也无法进一步区分 Nut 是初始夹持几何错误还是闭合后受到碰撞挤压。