# tools/: minimal utilities

## START HERE for task motion

Before moving the robot, create a `plan.json` from the current camera, depth,
TF and joint-state observations and run:

```bash
python3 tools/action/guarded_move.py plan.json
```

This is the required task-motion entry point. It performs multi-seed IK,
FJT, post-motion hand-TF checking, step-wise execution, agent-specified
guards, JSONL receipts and checkpoint images. Read `docs/30-action.md` and
`docs/40-patterns.md` first. `ik_move.py`, `fjt_send.py` and direct ROS
commands are diagnostic or recovery tools only; do not use them as the main
motion path. `gripper_cmd.py` is for width diagnostics and release checks,
not proof that an object is held.

Small Python tools for camera capture, geometric measurement, and
motion requests. Plain source files: read them, run them, adapt them,
or write your own programs using the native ROS interfaces (see docs).

| Tool | Usage | Operation |
|---|---|---|
| `perception/cam_snap.py` | `python3 tools/perception/cam_snap.py <camera_or_topic> [out.png] [--depth]` | save a camera frame (color → PNG; depth → visualization PNG + numerical `.npy` array); topics come from the camera's `machine.yaml` entry |
| `perception/px2world.py` | `python3 tools/perception/px2world.py <camera> <u> <v>` | convert a pixel to `frames.world` coordinates using the camera's depth, intrinsics and TF |
| `action/fjt_send.py` | **(diagnostic only)**  `python3 tools/action/fjt_send.py <p1,...,pN> <seconds> [--arm LABEL]` | send a joint trajectory, wait for its result, then print the largest gap between target and `/joint_states`; rejection or failure returns a nonzero exit status; interrupted, it cancels the goal before exiting (as `ros2 action send_goal` does); joint names and port come from `machine.yaml` |
| `action/gripper_cmd.py` | **(diagnostic / width check only)**  `python3 tools/action/gripper_cmd.py <open\|closed\|position> [--arm LABEL]` | command a gripper position and print the result; interrupted, it cancels the goal; positions are in the gripper entry's `unit` |
| `action/ik_move.py` | **(diagnostic only)**  `python3 tools/action/ik_move.py <x> <y> <z> <qx> <qy> <qz> <qw> [seconds] [--at {tcp,hand}]` | request inverse kinematics in the planning frame, then execute the joint trajectory; see `docs/30-action.md` for planning-frame conventions |
| `action/base_goto.py` | `python3 tools/action/base_goto.py <x> <y> [yaw_rad]` | drive a mobile base toward a world pose using odometry feedback; requires base and odometry ports in `machine.yaml` |
| `lib/robot_client.py` | import from Python | one-process public ROS client: joint state, TF/FK, wrench, IK, FJT, twist, gripper, camera checkpoints; no simulator object state |
| `action/guarded_move.py` | `python3 tools/action/guarded_move.py plan.json` | execute an agent-written plan with multi-seed IK, FK/TF check, step-wise motion, force/position guards, two-arm in-process sync, fail-stop and JSONL receipt |

REQUIRED: for any physical motion that affects the task, write a plan.json and use `guarded_move.py`. Do not use `ik_move.py` or `fjt_send.py` as the primary execution path; they are diagnostic fallbacks. Use `gripper_cmd.py` only to measure/check finger width or as a release step inside a guarded plan. `lib/robot_client.py` + `guarded_move.py` are the default path. The raw `GripperCommand.position` is a command echo on some bridges; use the `/joint_states` finger joint (`gripper_cmd.py` prints `measured_per_finger_m` / `gap_m`) as one grasp signal, and always recheck with camera/TF/wrench.

Gripper width convention: `machine.yaml` gripper `open`/`closed` and `unit` refer to each finger joint (e.g. `panda_right_finger_joint1`). With symmetric parallel jaws, `gap_m = 2 * measured_per_finger_m` is the nominal tip separation. A width reading between open and closed is necessary evidence that the fingers stopped on something; it is NOT sufficient proof of a secure grasp. Combine with a fresh camera frame and, if the machine publishes a wrench topic, contact/torque change. If no wrench actuator is in `machine.yaml`, force guards are unavailable — record that, do not invent contact data.

## Batch skill runner and RGB-D measurement (P2/P3)

For a task that needs several perceive-move-readback rounds without paying
connection cost every step, write one skill JSON and run:

```bash
python3 tools/skill_runner.py skill.json
```

It reuses a single ROS client and sensor cache, enforces `max_wall_s` and
`max_motion_stages`, honors a cancel file, saves checkpoints, and reports
tool-stage statuses only. To measure geometry from RGB-D, first write a
measurement spec:

```bash
python3 tools/perception/rgbd_measure.py --spec spec.json --out overlay.png --json measure.json
```

`rgbd_measure.py` returns each target's 3D centroid, world extent, point
count, valid-depth ratio, pixel bbox and a reprojection overlay. To see
what changed between two frames, run:

```bash
python3 tools/perception/checkpoint_compare.py --before before.json --after after.json
```

It tracks the named targets, measures relative displacement and reports
`uncertain` when a target is occluded, missing, or otherwise ambiguous.
These tools never decide task success; they only produce geometry and
tool-stage statuses. `guarded_move.py` remains the required task-motion
entry point.

## Skill-runner-only mode (require_skill_runner)

When a file named `require_skill_runner` exists at the workspace root,
this workspace is in skill-runner-only mode. In that mode the only
authorized task entry point is:

```bash
python3 tools/skill_runner.py skill.json
```

`guarded_move.py`, `ik_move.py`, `gripper_cmd.py`, `fjt_send.py`,
`base_goto.py`, `rgbd_measure.py` and `checkpoint_compare.py` refuse to
run directly and print `{"status":"BLOCKED",...}`. Put every
perceive/move/readback/correct step into one skill JSON and run it once;
the skill runner reuses one ROS client and enforces the wall-clock and
motion-stage budgets.

## Looking at camera images

`cam_snap.py` saves a PNG; the terminal cannot display pixels. Call the
**`view_image`** tool on the saved path to bring the frame into your
visual input, then choose a pixel or region and use `px2world.py` /
`rgbd_measure.py` for geometry. Closed loop: `cam_snap → view_image →
pixel/region → px2world / rgbd_measure`. Only public camera images are
passed.

`guarded_move.py` accepts `ik_fjt`, `sync_delta`, `gripper` and
`release` steps. Use one short stage per plan; the `gripper` step records
its target position, the measured finger gap and checkpoints.
