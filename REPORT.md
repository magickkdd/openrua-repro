# OpenRUA 零抽象 workspace-as-harness 原生复现报告

日期：2026-12-16（Asia/Shanghai）  
范围：CaP-Bench `capbench_lift`、`capbench_stack`、`capbench_nut`，正式各运行 1 次；不运行 LIBERO-PRO / RoboCasa365；不使用 Docker。  
材料：论文 [arXiv:2610.02459](https://arxiv.org/abs/2610.02459)、官方仓库 [terminalworld/OpenRUA](https://github.com/terminalworld/OpenRUA)（v0.33.3）；CaP-X 固定提交 `53e9966d7a8e2fa7494676772bccc35280f5c0ed`，robosuite fork `97292732ed909ac3ae116579fb768607034a4dbd`（版本 1.5.1）。

## 结论摘要

| 任务 | success | 成功锁定 step | 锁定 sim 时间(s) | 总步数 | 墙钟(s) | Agent 墙钟(s) | OpenRUA token_count 轮次 | shell 命令 | file_changes | 总 tokens |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| capbench_lift | True | 410 | 20.60 | 500 | 880.24 | 870.84 | 84 | 23 | 0 | 1,160,880 |
| capbench_stack | True | 373 | 18.75 | 437 | 592.05 | 580.66 | 38 | 13 | 0 | 396,397 |
| capbench_nut | False | - | - | 850 | 852.25 | 842.79 | 52 | 24 | 0 | 633,806 |

- 正式结果 **2/3 成功**（Lift、Stack 成功；Nut 失败）。三次总墙钟 2324.54 s（约 38.7 分钟），平均 774.85 s。
- Nut 的 agent 最终自述“已完成”，但环境原始成功谓词返回 `false`，以评估器为准。
- 三次均未修改 workspace 文件（`file_changes=0`）；命令均为 shell 内联脚本/heredoc，`commands.sh` 分别完整记录 23/13/24 条操作。

- **轮数口径**：`OpenRUA token_count 轮次` 是 rollout 中 `token_count` 事件数（OpenRUA `codex.py:read_final` 用作 num_turns）；Codex 顶层 `turn.completed`=1；实际 rollout function calls 为 Lift 41（exec_command 24 + write_stdin 14 + update_plan 3）、Stack 18（exec_command 14 + update_plan 4）、Nut 25（exec_command 24 + write_stdin 1）；shell 命令为 23/13/24。

## 1. 方法与原文要点

- **zero-abstraction / workspace-as-harness**：只给 coding agent 原生 ROS 2 终端入口和一个 workspace（`README.md`、`machine.yaml`、`docs/10–40`、6 个 starter tools 源码）。不提供 agent 专用 API、感知/控制 primitive 库或预设工作流；感知通过保存图像/数组、写程序读取传感器完成，操作通过写并执行 `ros2cli`/`rclpy` 程序完成。
- **agent 可见**：`README.md`、`machine.yaml`（机器人/相机/控制端口/关节限制/坐标系）、docs、starter tools 源码；可读、改、写新程序，workspace 是 episode 内持久记忆。
- **agent 不可见**：特权 simulator 状态/物体真实位姿、benchmark success predicate、evaluator 与评估记录；不给演示；成功判定不返回给 agent，也不用于提前终止。记录型运行关闭 web search 和 connectors（本实现设置 `web_search` disabled、`features.apps=false`）。
- **CaP-Bench 任务句（`openrua/configs/benchmarks/capbench.yaml`，sha256 `0bdc1a8c...` 原文）**：
  - Lift：`Pick up the red cube and lift it.`
  - Stack：`Pick up the red cube and gently stack it on top of the green cube, then release it.`
  - Nut：`Grasp and insert the square nut with its handle onto the small square peg.`
- **成功判定**：`CapBenchLoader.success` 调用 CaP-X 环境原始 `env._check_success()`；evaluator 每个 sim step 检查并锁定首次成功。Nut 的 `NutAssemblySquare._check_success` 要求螺母 `on_peg`（`|dx|<0.03`、`|dy|<0.03`、螺母 `z < table_offset_z + 0.05`）且 `r_reach = 1 - tanh(10*dist_eef_nut) < 0.6`（末端需离开螺母 > ~4.24 cm）。
- `capbench.yaml` 明确：robosuite 的 placement sampler 未固定种子，`seed` 只是 episode 编号，每次 reset 物体位置重新随机采样。

## 2. 环境与接口自检

- 工作站：Ubuntu 22.04.5 LTS，内核 `6.2.0-37-generic`，RTX 4090 D 24 GB，驱动 `535.309.01`，ROS 2 Humble（378 个 ROS 包）。
- Bridge venv：`/home/czx/venvs/openrua-bridge`（Python 3.10.12，`--system-site-packages`，source `/opt/ros/humble/setup.bash` 后使用系统 `rclpy`）。
  - 版本：`numpy 1.26.4`, `scipy 1.13.1`, `mujoco 3.3.7`, `robosuite 1.5.1`（CaP-X fork）, `capx 0.1.0`, `gymnasium 1.3.0`, `viser 1.0.30`, `robot-descriptions 3.1.0`, `yourdfpy 0.0.60`, `trimesh 4.12.2`, `h5py 3.16.0`, `numba 0.66.0`, `termcolor 3.3.0`, `msgpack 1.2.4`。
- Host runner：`/home/czx/venvs/spar-l0`（Python 3.11.18），Codex CLI `0.116.0`，OpenAI Python SDK `3.68.0`。
- MoveIt panda 资源：免 root 从 deb 解包 `ros-humble-moveit-resources-panda-description`（`2.0.7-1jammy.20261031.124728`）与 `ros-humble-moveit-resources-panda-moveit-config`（`2.0.7-1jammy.20261110.124018`）到 `moveit_extract/opt/ros/humble`，通过 `AMENT_PREFIX_PATH` 覆盖加载。
- 自检结果：
  - **Responses API**：`provider=spacetime`, `base_url=https://spacetimeai.cc/v1`, `wire_api=responses`, `model=gpt-6-luna`, `reasoning effort=medium`；OpenAI SDK 与 `codex exec` 均返回 `OK`。Codex 打印未知模型元数据警告（`Model metadata for gpt-6-luna not found. Defaulting to fallback metadata`），不影响请求。
  - **ROS 2 bridge 自检**：`/move_group`、`/robot_bridge`、`/robot_state_publisher` 在线；预检得到 36 topics、5 actions、43 services；`/joint_states` 与 `/agentview/color/image_raw` 可读到数据；`/compute_ik` 实测返回有效解（`error_code=1`）；相机 640×480、32FC1 对齐深度、paused clock。
  - **三任务环境**：Lift/Stack/Nut 均可构造、reset、step（Lift 创建 2.46 s / reset 0.30 s；Stack 1.44 / 0.28 s；Nut 3.96 / 0.28 s），初始 `success=false`，EGL 渲染正常。

## 3. 原生适配（无 Docker）与最小改动

1. **源码获取**：GitHub git/codeload 传输失败（HTTP/2 framing、empty reply、超时）；改用 jsDelivr CDN 获取 OpenRUA `main` 文件树与文件，补齐缺失 CLI 模块并裁掉非必要的容器命令（仅保留配置/模板/运行链路所需）。随后修复 CDN 301 重定向存根，尤其 workspace 的 `docs/30-action.md` 由 138 字节存根恢复为 6712 字节官方原文；最终 `native_openrua` 中 0 个重定向存根、0 个空 `.py`。
2. **原生 bridge**：不启动 Docker；直接用 Python 3.10 venv + ROS 2 Humble + robosuite 1.5.1 fork + CaP-X 运行官方 `openrua.robot.sim.bridge.main`，设置 `MUJOCO_GL=egl`/`PYOPENGL_PLATFORM=egl`、`ROS_LOCALHOST_ONLY=1` 和独立 `ROS_DOMAIN_ID`。MoveIt `move_group` 由官方 launch 代码直接在本机启动。
3. **最小补丁**：`native_openrua/openrua/robot/sim/bridge/main.py` 中给 MoveIt `ros2 launch` 子进程加 `start_new_session=True`，退出时 `killpg` 回收，避免 `move_group` 孤儿进程。未改任务类别、控制器、成功判定或观测语义。
4. **Agent**：每个 trial 独立 `CODEX_HOME`，配置 `model_providers.spacetime`、`wire_api=responses`、`model=gpt-6-luna`、`model_reasoning_effort=medium`、`env_key=SPACETIME_API_KEY`，`codex exec --profile spacetime --json --skip-git-repo-check --dangerously-bypass-approvals-and-sandbox -C <workspace>`；`web_search` 禁用、`features.apps=false`。API Key 仅作为 `SPACETIME_API_KEY` 环境变量注入，不写入配置或日志；全部产物及 Codex 内部 shell snapshot 做了密钥脱敏。
5. **原生限制**：无容器隔离和网络白名单（agent 以 `czx` 在本机运行）；这是与官方 Docker sandbox 的主要差异，已在 provenance 记录。
## 4. 正式任务结果与自写程序分析

### 4.1 Lift — 成功
- 结果：`success=true`，`success_end_state=true`，成功锁定于 step **410**（sim 20.60 s），总 **500** 步；墙钟 **880.24 s（14m40s）**，agent 墙钟 870.84 s；OpenRUA `token_count` 轮次 **84**，shell 命令 **23**，`file_changes=0`；总 tokens **1,160,880**（input 1,152,078 / cached 1,090,711 / output 8,802 / reasoning 2,599）。
- 过程：读取完整 workspace；用 `cam_snap.py` 抓 6 个视角时发现通道被压平，于是自写 `/tmp/find_red.py`（rclpy 订阅原始 RGB 话题 + `cv_bridge`/OpenCV 红色 HSV 阈值与连通域），并用 `px2world.py` 多视角深度/TF 反投影，定位红方块 ≈`(0.01, 0.02, 0.84)`。打开夹爪，IK 到上方 `z=0.960`，下降至 `0.875` 合拢并抬到 `1.080`；检查指距发现接近完全闭合（夹空），**自行降低抓取高度到 `0.810` 重试**，再抬到 `1.050`；用新相机/深度与 `/tmp/find_red.py` 验证红方块随动后完成。
- 自写程序：感知=**是**（rclpy + OpenCV 在线感知、深度反投影/验证）；自写运动控制客户端=**否**（starter `ik_move.py`、`gripper_cmd.py`）；独立自写反馈控制程序=**否**（无 sensor-in-loop 自写运动程序；有 agent 级“夹空检测→降高重试”反馈行为）。

### 4.2 Stack — 成功
- 结果：`success=true`，`success_end_state=true`，成功锁定于 step **373**（sim 18.75 s），总 **437** 步；墙钟 **592.05 s（9m52s）**，agent 墙钟 580.66 s；`token_count` 轮次 **38**，shell 命令 **13**，`file_changes=0`；总 tokens **396,397**（input 390,924 / cached 342,937 / output 5,473 / reasoning 1,332）。
- 过程：读取完整 workspace；`cam_snap.py` 抓 6 个视角，用内联 cv2 HSV 红/绿掩码与连通域 + `px2world.py` 反投影定位两方块；打开夹爪，IK 到红方块上方/下降/合拢；用指距（部分闭合约 0.019 m，非空夹）与红块随动确认抓取；抬升后测 z≈0.956，移到绿方块上方、下降、释放并退离；用新视角图像与深度确认红块位于绿块上方。
- 自写程序：感知=**是**（cv2 HSV/连通域/px2world/深度验证）；自写运动控制客户端=**否**；独立自写反馈控制程序=**否**（有 agent 级指距/随动/最终位置验证）。

### 4.3 Nut — 失败
- 结果：`success=false`，`success_end_state=false`，`success_at=None`，总 **850** 步；墙钟 **852.25 s（14m12s）**，agent 墙钟 842.79 s；`token_count` 轮次 **52**，shell 命令 **24**，`file_changes=0`；总 tokens **633,806**（input 625,944 / cached 594,182 / output 7,862 / reasoning 3,050）。
- 过程：相机/HSV/深度/px2world/TF 定位方螺母 ≈`(-0.126, 0.204, 0.82)`、方销 ≈`(0.228, 0.098, 0.95)`；打开夹爪，IK 至螺母上方 `0.900`、下降到 `0.825` 合拢，抬升至 `1.000`；用指距与色块随动确认抓取。向方销移动时，`/compute_ik` 对 `(0.228, 0.098, z=1.08/1.15/1.20/1.30)` 均返回 `error_code=-31`（无解）；尝试 `(0.15/0.18/0.20/0.22, 0.10)` 中间路点，其中 `(0.228, 0.098)` 仍无解；最终在 `(0.220, 0.100, 0.995)` 释放并退到 `(0.220, 0.100, 1.120)`。agent 自述“螺母在销上”，但环境成功谓词从未满足。
- **精确失败原因**：抓取与抬升成功（pickup 已由指距/色块随动确认）；插入阶段因目标销位 IK 无解（`-31`）无法把螺母精确送到 `(0.228, 0.098)`，最终在 `(0.220, 0.100, 0.995)` 释放，偏离估计销心约 8 mm (x)、2 mm (y)，且高于估计销顶约 4.5 cm，未满足 `on_peg`（`|dx|<0.03, |dy|<0.03, z < table_offset_z+0.05`）与末端离开条件 `r_reach<0.6`。  
  `待核对`：Nut 终止瞬间螺母精确位姿（验证方法：让 bridge 在评分后保持存活并查询 `objects` RPC，或读取 robosuite `body_xpos`；本次评分后 bridge 已关闭，未保存该特权真值）。
- 自写程序：感知=**是**（cv2 HSV/连通域/深度/TF/图像随动验证）；自写运动控制客户端=**否**（starter `ik_move.py`/`gripper_cmd.py`）；独立自写反馈控制程序=**否**（有 agent 级 IK 无解路点重试与 pickup 反馈）。

### 4.4 自写程序汇总（按论文定义）

| 任务 | 自写感知程序 | 自写运动控制客户端 | 独立自写反馈控制程序 | 说明 |
|---|---:|---:|---:|---|
| Lift | 是 | 否 | 否 | 自写 rclpy+OpenCV 感知；夹空后 agent 反馈重试 |
| Stack | 是 | 否 | 否 | 内联 cv2 感知/验证；指距与随动反馈 |
| Nut | 是 | 否 | 否 | 内联 cv2/深度感知；IK 无解路点重试 |

- 论文统计口径：感知程序=自写图像处理/度量程序；运动控制客户端=自写 `rclpy` trajectory/gripper/velocity/IK client 文件（不含 starter tools）；反馈程序=自写运动程序中传感器值影响运动参数/循环条件/分支。
- 本次 `gpt-6-luna` 三次运行中，agent 均**自写感知程序（3/3）**、**未自写独立运动控制客户端（0/3）**、**未自写独立 feedback control 程序（0/3）**；但三次均表现出 **agent 级传感反馈行为（3/3）**（Lift 夹空降高重试；Stack 指距/随动确认；Nut IK 失败换路点/释放后核验）。

## 4.5 每任务正式运行视频（本次补录，未重跑）

| 任务 | 视频路径 | 时长 | 规格 | 结果标注 |
|---|---|---:|---|---|
| Lift | `runs/official_lift/trials/capbench_lift-0/seed0/run_video.mp4` | 17.75 s | 1500×640, H.264, 8 fps | `RESULT: SUCCESS` |
| Stack | `runs/official_stack/trials/capbench_stack-0/seed0/run_video.mp4` | 15.75 s | 1500×640, H.264, 8 fps | `RESULT: SUCCESS` |
| Nut | `runs/official_nut/trials/capbench_nut-0/seed0/run_video.mp4` | 31.75 s | 1500×640, H.264, 8 fps | `RESULT: FAILURE` |

- 每个任务只录制正式运行（`official_lift` / `official_stack` / `official_nut`）中的 1 个视频；未为 pilot、pre-fix 或 replay 重复计任务。
- 来源：直接读取各正式 trial 已保存的 `frames/`（实际运行相机帧：126/110/238 组）和 `rollout.jsonl` 命令时间戳，按既有双栏风格合成；**未重跑实验或完整任务集**。
- 画面内容：顶部横幅与底部状态栏标注任务名、模型/配置（`gpt-6-luna / spacetime / medium`，Responses API）、`RESULT: SUCCESS/FAILURE`、成功锁定 step、总步数、墙钟、OpenRUA 轮次与命令数；左侧为运行命令时间线，右侧为 `agentview` 相机画面 + 右下 `robot0_eye_in_hand` 画中画；片尾 2 秒为结果卡片。
- 每个视频旁保存 `run_video_metadata.json`（记录任务、模型/配置、结果、帧数、时长、源 trial 与视频路径）。

## 5. 回放与 Demo（明确标注 replay）

- **Lift 回放**：`runs/replay_lift`，源 `official_lift` 的 `commands.sh`（23 ops）。全部 23 ops 执行完，回放墙钟 66.15 s、500 步、126 组相机帧；1 个 op 非零退出（op 4 的 rclpy 异常，其余 rc=0）；`success=false`。
- **Stack 回放**：`runs/replay_stack`，源 `official_stack` 的 `commands.sh`（13 ops）。13/13 ops rc=0，回放墙钟 51.06 s、437 步、110 组相机帧；`success=false`。
- **回放结果为 false 的原因**：`capbench.yaml` 原文注明 robosuite placement sampler 未固定种子、`seed` 仅作 episode 编号，每次 reset 放置重新随机采样；`commands.sh` 中的坐标是 live agent 在其感知回合算出的常量，开环回放不能保证在同一位置命中。官方文档亦说明回放是 open-loop、非保证复现。
- **Demo**：`runs/replay_stack/trials/capbench_stack-0/seed0/demo_replay.mp4`
  - 1500×620、H.264、8 fps、10.5 s、4× 速度；左侧终端命令面板，右侧 `agentview` 主画面 + 右下 `robot0_eye_in_hand` 画中画。
  - 顶部横幅：`REPLAY (not live agent run) | capbench_stack | success=False | 4x`。
  - `demo_metadata.json` 标注 `label="replay"`, `source_trial=official_stack`, `replay_trial=replay_stack`, `success=false`，明确不是实时 agent 运行。

## 6. 产物索引（远程工作站）

根目录：`/media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro`

- 正式三次运行（每次含 `config.yaml`、`config.json`、`result.json`、`provenance.json`、`transcript.jsonl`、`rollout.jsonl`、`commands.sh`、`ops.jsonl`、`workspace/`、`frames/`、`run_video.mp4`、`run_video_metadata.json`、`bridge.log`、`moveit.log`、`preflight.log`、`SUMMARY.md`、`codex-home/`）：
  - `runs/official_lift/trials/capbench_lift-0/seed0/`
  - `runs/official_stack/trials/capbench_stack-0/seed0/`
  - `runs/official_nut/trials/capbench_nut-0/seed0/`
- 回放与 demo：
  - `runs/replay_lift/trials/capbench_lift-0/seed0/`
  - `runs/replay_stack/trials/capbench_stack-0/seed0/`（含 `demo_replay.mp4`、`demo_metadata.json`）
- 归档但不计入正式三次结果：
  - `runs/_pilot_lift_10min/`（10 分钟演示预算截断的 pilot；仅做到感知/规划，未运动；runner 解析 bug 修复前）
  - `runs/_pre_fix_lift/`、`_pre_fix_stack/`、`_pre_fix_nut/`（CDN 301 存根修复前验证运行，workspace `30-action.md` 不完整；每目录 `NOTE.txt` 说明）
- 环境/脚本：
  - `native_runner.py`（正式/回放运行器）、`compose_demo.py`（demo 合成）
  - `native_openrua/`（OpenRUA 0.33.3 原生运行源码）、`sources/cap-x/`（CaP-X 与 robosuite fork）、`moveit_extract/`
  - `artifacts/env_selftest.log`、`artifacts/bridge_selftest_capbench_lift/`、`logs/`
  - `results.json`（机器可读汇总）、`REPORT.md`（本文件）

## 7. 复现步骤

```bash
# 1) 进入远程项目根目录
cd /media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro

# 2) 注入 API Key（从 stdin 读入并去掉可能的 CR，不落盘）
IFS= read -r SPACETIME_API_KEY
SPACETIME_API_KEY="${SPACETIME_API_KEY%$'\r'}"
export SPACETIME_API_KEY

# 3) 正式任务：依次执行 Lift / Stack / Nut（各 1 次，40 分钟上限）
/home/czx/venvs/spar-l0/bin/python native_runner.py --suite capbench_lift  --run-id official_lift  --seed 0 --max-wall-min 40
/home/czx/venvs/spar-l0/bin/python native_runner.py --suite capbench_stack --run-id official_stack --seed 0 --max-wall-min 40
/home/czx/venvs/spar-l0/bin/python native_runner.py --suite capbench_nut   --run-id official_nut   --seed 0 --max-wall-min 40

# 4) 回放（对成功任务的 commands.sh 原样重放并录制）
/home/czx/venvs/spar-l0/bin/python native_runner.py --suite capbench_stack --run-id replay_stack \
  --replay-from runs/official_stack/trials/capbench_stack-0/seed0 --max-wall-min 10 --op-timeout 120

# 5) 从已保存的运行帧与 rollout 日志补录每任务正式运行视频（不重跑）
/usr/bin/python3.10 compose_run_video.py --trial-dir runs/official_lift/trials/capbench_lift-0/seed0 --fps 8
/usr/bin/python3.10 compose_run_video.py --trial-dir runs/official_stack/trials/capbench_stack-0/seed0 --fps 8
/usr/bin/python3.10 compose_run_video.py --trial-dir runs/official_nut/trials/capbench_nut-0/seed0 --fps 8

# 6) 合成带 REPLAY 标注的 demo（终端命令 + 相机）
/usr/bin/python3.10 compose_demo.py \
  --trial-dir runs/replay_stack/trials/capbench_stack-0/seed0 \
  --source-trial runs/official_stack/trials/capbench_stack-0/seed0 --speed 4 --fps 8
```

## 8. 说明、限制与待核对

- 原生适配无 Docker/容器隔离；Codex 以 `czx` 在本机执行，未使用网络白名单。`SPACETIME_API_KEY` 仅经环境变量注入；Codex 0.116 的 shell snapshot 会捕获环境，本流程对全部产物及 snapshot 做了脱敏替换；最终复扫 0 命中。
- OpenRUA 源码通过 jsDelivr CDN 获取（GitHub git/codeload 传输失败）；已恢复全部重定向存根并确认 `native_openrua` 0 存根；核心执行文件与官方 workspace 模板完整，最终正式三次运行均使用完整 `docs/30-action.md`（6712 字节）。
- 正式运行采用 40 分钟墙钟上限（论文协议上限为 240 分钟、500 turns）；10 分钟 pilot 证明预算过紧而非方法失败。三次运行均自然结束（`termination=agent_finished`），未触及 40 分钟上限。
- 单任务单次、模型为 `gpt-6-luna`（medium effort）而非论文中的 Claude Opus 5，结果为本次配置下的实际观测，不代表论文全量/总体成功率。
- `待核对`：Nut 终止瞬间螺母精确位姿（方法见 4.3）。