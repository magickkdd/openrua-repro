# OPENRUA_P4_GEOMETRY_CONTROL.md

请先将本文档完整保存到远程工作站 OpenRUA 项目根目录的 OPENRUA_P4_GEOMETRY_CONTROL.md，然后立即开始实施，直至完成开发、调试、11 集正式评测与结果上传。

# P4 — Geometry-Guided Closed-Loop Manipulation

## 1. 项目目标

R1、R2 已停止，保留已有实验结果。现在直接进入 P4。

核心目标是通过几何计算、确定性运动规划、局部反馈控制以及自动失败恢复，提高物理操作成功率，同时降低大模型调用开销。

| 任务 | 原始 A | P1d G1 | P4 验收目标 |
|---|---:|---:|---:|
| Nut | 0/5 | 0/5 | ≥4/5 |
| Restack | 2/2 | 0/2 | 2/2 |
| Stack | 2/2 | 1/2 | 2/2 |
| Wipe | 0/2 | 0/2 | ≥1/2 |
| 合计 | 4/11 | 1/11 | ≥9/11 |

以上为工程目标，最终按照实际评测结果报告。

## 2. 首先利用已有失败数据

阅读以下目录中的原始数据。

- artifacts/final_eval/b_fix_r2_runs/
- artifacts/final_eval/b_fix_runs/
- artifacts/final_eval/analysis/
- artifacts/final_eval/template_A/
- artifacts/final_eval/template_B/

优先分析 Nut 五个场景的相机帧、ops、rollout、夹爪实际开度、末端位姿、IK/FJT 返回值以及抓取后的物体运动。

此前已经发现的问题包括：

- R1 的 limits_rad 嵌套数组解析错误，R2 已针对性修复。
- R2 仍曾出现 NoneType、FJT_FAIL 和空抓。
- 多次动作返回 DONE，任务仍然失败。
- Agent 在部分场景没有主动使用视觉工具。
- 运动阶段过度碎片化，大量时间消耗在模型推理、编写 plan.json 和读取回执。
- receipt.jsonl 被覆盖，无法完整保留动作历史。

从原始记录确认实际失败阶段，直接进入实现。避免重复已有的统计工作。

## 3. P4 总体架构

从当前 template_B 派生独立的 template_P4，保留原版低层控制能力。

建议目录结构：

    tools/
      perception/
        multiview_geometry.py
        shape_fitting.py
        object_tracker.py
      action/
        grasp_planner.py
        cartesian_servo.py
        contact_insert.py
      skills/
        pick_verified.py
        place_verified.py
        insert_verified.py
        surface_sweep.py
      manipulation_runner.py

优先复用已有 RobotClient、rgbd_measure、guarded_move、skill_runner 和官方 starter tools，按实际代码结构调整。

职责划分：

- 大模型负责理解指令、选择目标、组织操作、处理未覆盖异常。
- Python 负责几何定位、抓取规划、轨迹生成、局部反馈控制、自动重试和操作验证。
- ROS 客户端和传感器订阅保持持久化，连续多个物理动作可以在一次工具调用中完成。

## 4. Nut 专项实现（最高优先级）

### 4.1 多视角 RGB-D 几何重建

自动获取 birdview、agentview、frontview、wrist 等可用相机的 RGB、Depth、CameraInfo 和 TF。

执行流程：

1. 使用实际相机内参进行深度反投影。
2. 将点云统一转换至 world 坐标系。
3. RANSAC 拟合桌面，剔除桌面及机器人自身干扰点。
4. 根据高度、轮廓、连通域和空间聚类提取候选物体。
5. 多视角融合并检查三维位置一致性。
6. 分别拟合方形螺母主体、内部方孔、突出手柄和方销。

必须区分以下几何位置：

- 螺母整体中心。
- 螺母内部方孔中心。
- 手柄可夹持区域中心。
- 方销顶部中心和轴线。

螺母整体点云的质心会受到突出手柄影响，禁止直接将整体质心用于插入定位。

建议输出字段：

    nut = {
        hole_center, hole_yaw, hole_width,
        handle_center, handle_axis, handle_width,
        bottom_z, confidence, uncertainty
    }

    peg = {
        center, top_z, width, yaw,
        confidence, uncertainty
    }

对内部方孔优先使用俯视图轮廓层次、直线拟合和方形边缘约束，结合深度恢复三维位置。对于遮挡区域，允许主动改变相机视角后重新测量。

开发阶段以多视角位置偏差 ≤4mm、抓取区域定位偏差 ≤3mm 为初始目标，最终根据实际测得的孔销间隙调整。

### 4.2 自动生成抓取候选

优先夹持螺母突出手柄，以保持内部方孔畅通。

依据实测几何生成12–24个候选抓取姿态：

- 夹爪闭合方向沿手柄短轴。
- 夹持中心沿手柄长轴设置多个偏移候选。
- 围绕主方向生成小角度旋转候选。
- 根据桌面高度、手柄高度、夹指长度及实际 TCP 定义计算抓取高度。
- 预测夹指与桌面、螺母主体、方销的碰撞情况。
- 确保夹持后仍具备搬运及插入所需的姿态空间。

候选评分初始配置：

    score = 0.30 × grasp_clearance
          + 0.25 × contact_quality
          + 0.20 × trajectory_feasibility
          + 0.15 × joint_continuity
          + 0.10 × observation_confidence

各项归一化，明确碰撞和不可达候选直接淘汰。根据开发场景实测调整权重。

### 4.3 连续 IK 与完整路径预检查

闭爪前预检查完整操作路径：

    预抓取 → 抓取 → 抬升 → 搬运 → 销上方 → 插入 → 撤离

具体要求：

- 当前实际关节状态作为首选 IK seed。
- 下一段优先复用上一段终点。
- 在多个候选解中选择关节变化小、距离限位远、路径连续的解。
- 检查相邻关节构型和插值路径，避免腕部大幅翻转。
- 依据实际机器人模型检查手部参考系、指尖 TCP 偏移和四元数顺序。
- 使用当前公开的 MoveIt 服务执行可达性和可用的碰撞检查。
- 某段不可达时切换抓取候选、等价姿态或搬运高度。
- FJT_FAIL 后重新获取关节位置与 TF，从实际状态恢复规划。

用本项目真实 machine.yaml 测试 limits_rad 的解析、空 seed、缺失朝向和 TF 查询，确保不会再次出现 R1 的确定性异常。

### 4.4 抓取闭环与自动恢复

以下距离为开发初始值，可根据实际传感器和机器人调整。

| 阶段 | 动作 |
|---|---|
| 预抓取 | 移至抓取点上方约80mm |
| 粗接近 | 下降至上方约20mm |
| 精定位 | 腕部相机重新观测手柄 |
| 最终接近 | 按2–4mm增量接近夹持高度 |
| 闭爪 | 根据实测手柄宽度判断闭合状态 |
| 试抬升 | 抬升20–30mm |
| 验证 | 判断目标螺母是否与夹爪同步运动 |

抓稳验证综合以下证据：

- 实际夹爪间距。
- 夹指停止状态。
- 目标物体高度变化。
- 抬升前后目标与末端相对位姿变化。
- 外部相机和腕部相机的观测一致性。

只有目标物体确实随动时才返回 HELD。单独的 DONE、stalled=true 或固定间距不足以证明抓稳。

失败后自动重新定位，区分横向偏差、抓取高度错误、提前接触、夹空和滑落。每次重试必须改变抓取候选或利用新观测修正位姿，默认最多3次抓取。

### 4.5 抓后孔中心偏移补偿

这部分为 P4 的核心功能。

夹爪夹持手柄后，从公开相机重新观测螺母，估计方孔中心相对 TCP 的刚体变换。

    T_tcp_hole = inverse(T_world_tcp) × T_world_hole

    T_world_tcp_target = T_world_hole_target × inverse(T_tcp_hole)

搬运过程中重新测量孔中心，检查抓取滑移、旋转及姿态误差，并更新目标 TCP。

保存每轮估计的偏移量、孔销相对误差和观测置信度，便于判断插入失败发生在哪个阶段。

### 4.6 方孔与方销精确对齐

方孔具有90度旋转对称性。选择旋转代价最小且关节路径连续的等价方向。

根据方孔宽度 a、方销宽度 b 和相对偏航角 θ 计算近似单侧几何间隙：

    clearance = (a - b × (abs(cos θ) + abs(sin θ))) / 2

将 XY 定位误差、姿态误差和测量不确定性计入可用间隙。

在销上方约60mm、20mm、5–10mm三个位置进行相对位置重测与校正。

最终接近阶段优先利用孔销在同一相机视角下的相对位置，减少绝对标定误差。观测受遮挡时，结合最近一次可靠的孔销变换和实际末端运动进行更新。

### 4.7 接触引导插入

仅在 RoboSuite 仿真环境中使用已有公开传感器接口实现局部反馈控制。

1. 在自由空间采集当前姿态下的腕部力基线。
2. 对齐后按1–2mm增量下降。
3. 根据实际 TCP 位移、力变化和横向偏差识别接触与卡阻。
4. 卡阻时回撤约2–4mm，再次测量相对位置。
5. 使用局部十字或螺旋搜索补偿残余误差。
6. 检测到持续下降且侧向阻力减小时继续插入。
7. 确认方销进入孔内、螺母稳定后松爪。
8. 抬升并撤离夹爪，利用公开视觉验证螺母是否仍留在销上。

搜索初始步距1mm，最大半径依据实测几何间隙设置，初始上限6mm。力传感器阈值根据实际静态噪声和接触观测标定。

使用既有控制器的运动和力限制。发生明显卡阻时先回撤，再调整位姿。

### 4.8 确定性失败恢复

| 返回状态 | 恢复方法 |
|---|---|
| OBS_UNCERTAIN | 换视角，重新分割与拟合 |
| EMPTY_GRASP | 重新定位手柄，切换抓取候选 |
| EARLY_CONTACT | 回撤，修正高度和横向位置 |
| SLIPPED | 更新物体位姿，必要时重新抓取 |
| IK_FAIL | 更换连续解或等价姿态 |
| FJT_FAIL | 获取实际关节状态，重新规划 |
| PEG_EDGE_CONTACT | 微回撤并局部搜索 |
| INSERT_JAMMED | 重新对齐 XY 和 yaw |
| UNVERIFIED | 使用第二视角重新验证 |

禁止无新观测、无参数变化的重复尝试。

## 5. 减少模型推理开销

实现持久化 manipulation_runner，单进程复用 RobotClient、ROS 订阅、TF 缓存和局部状态。

向模型提供简洁的操作接口，例如：

    scene = observe_geometry()
    grasps = propose_grasps(scene, target)
    held = pick_verified(grasps)
    result = insert_verified(held, destination)

模型主要参与目标识别、操作组织、语义消歧和异常处理。

几何计算、多候选规划、连续下降、抓取验证和小范围插入纠偏在本地 Python 内执行，减少反复修改 plan.json、读取源码、启动 ROS 进程和请求模型的开销。

目标为单集20次以内高层模型决策，实际次数照实记录。

## 6. Stack 与 Restack

保留原始 A 组低层动作接口和模型自主编写脚本的能力，同时提供经验证的抓放技能。

- 使用 RGB-D 拟合方块中心、顶面、边长及朝向。
- 使用多视角确认遮挡关系。
- 根据夹持后实测偏移补偿放置位姿。
- 在支撑面上方低高度释放，确认物体静止后撤离。
- Restack 自动识别需要先移开的物体，依据桌面点云选择临时空闲区域。
- 对临时放置区域验证支撑面积、干涉情况及后续可达性。
- 允许模型根据任务选择直接使用原版工具或增强技能。

## 7. Wipe

- 利用公开 RGB-D 拟合桌面平面。
- 识别待擦区域以及实际擦拭工具接触面。
- 根据工具覆盖宽度生成具有重叠的往返覆盖路径。
- 利用腕部力反馈维持接触，检测工具脱离或运动卡阻。
- 根据前后视觉变化识别剩余区域并局部补擦。
- 优先在本地连续执行整段覆盖轨迹。

## 8. 开发与调试顺序

1. 用已有 R2 日志和相机帧进行离线几何调试。
2. 优先打通 Nut 的识别、抓取、试抬升、搬运、对齐、插入、释放完整链路。
3. 额外生成开发场景进行真实仿真调试，避免反复消耗正式测试场景。
4. 对每个失败阶段自主定位原因并修正，优先解决能够稳定复现的程序缺陷。
5. 将成熟的感知、抓取、放置和连续执行能力应用于其余三个任务。
6. 完成针对性开发验证后冻结 P4 代码与参数，进入正式11集。

开发阶段尽量使用独立场景和直接 Python 技能调用，减少不必要的完整 LLM 评测开销。允许自主选择实现细节和调整几何参数。

## 9. P4 正式评测

实验 tag：P4_geometry_v1

| Suite | scene | 数量 |
|---|---|---:|
| capbench_nut | 0、1、2、3、4 | 5 |
| capbench_restack | 0、2 | 2 |
| capbench_stack | 0、3 | 2 |
| capbench_wipe | 3、4 | 2 |

执行要求：

- 使用原有场景文件与相同 scene SHA。
- gpt-6-luna、spacetime Responses API、medium、seed 0。
- 每集20分钟墙钟预算，与最终35对评测一致。
- 复用已有 A、G1、R1、R2 结果，缺失结果标记为未完成。
- 在资源允许时进行2–3路并行，各进程独立 ROS_DOMAIN_ID、端口、临时目录和 workspace。
- 每个正式场景首次有效运行计入结果，基础设施故障允许修复重试。
- 正式运行统一初始工具版本，记录任务期间 agent 自主修改的文件。

禁止向策略提供模拟器物体真值、隐藏接触对、场景坐标、评估器状态及成功谓词。禁止针对具体 scene 硬编码行为。保留官方任务配置、物理参数和成功判定。

P4 属于引入几何技能和任务相关操作先验的增强型 harness，报告中明确这一方法差异。

## 10. 日志和结果记录

修复既有统计错误：

- 每次动作生成唯一调用 ID，回执使用追加写入。
- view_image 从 rollout.jsonl 的原生 function_call 统计。
- guarded_move 等 Python 工具依据真实执行和输出统计。
- 排除 cat、sed、rg 等文档和源码阅读产生的名称命中。
- 记录 IK 尝试、FJT 失败、抓取失败、孔销误差、恢复次数和终止阶段。
- 检查 runner 的结果输出，避免 JSON 打印参数错误。

逐集记录：

    success / steps / wall_seconds / turns / tokens
    grasp_attempts / grasp_verified / insertion_attempts
    alignment_error / recovery_count / failure_stage
    IK_FAIL / FJT_FAIL / GUARD_ABORT / infra_error

最终成功率只采用官方环境成功判定。记录动作阶段指标用于分析实际失败原因。

## 11. 最终交付

完成后提供：

1. A、G1、R1、R2、P4 同场景逐集结果表。
2. Nut 五个场景的抓取、搬运、插入和最终成功情况。
3. P4 总成功率及相对原始 A 和 G1 的变化。
4. 平均耗时、模型调用次数、tokens 和失败阶段分布。
5. 代表性成功及失败 demo 视频。
6. 完整代码、方案、实验结果和复现命令。

将代码、方案、分析结果和代表性视频推送现有 GitHub 仓库：
https://github.com/magickkdd/openrua-repro

大体积原始实验数据上传现有 HF 仓库：
https://huggingface.co/datasets/A2bao/openrua-repro-artifacts

完成后报告 commit SHA、HF revision 和最终结果。

## 12. 执行授权

现在直接开始实施。R1、R2 已经停止，无需补齐旧版本。

遇到工程问题自行分析、调试、选择替代实现并继续推进，优先把 Nut 的实际成功率做上去。开发期间充分利用工作站 CPU 和内存进行离线计算及并行验证。

无需逐阶段询问我，也无需每完成一个模块就等待确认。持续推进至 P4 开发、11 集正式评测和结果交付全部完成。
