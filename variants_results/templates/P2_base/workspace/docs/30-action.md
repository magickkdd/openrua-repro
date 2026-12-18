# 30. Action

Ways to move, coarse to fine, keyed by actuator `kind` in `machine.yaml`
(`actuators` list; a dual-arm machine simply has two `joint_trajectory`
entries; check what THIS machine has). Every section: what → port →
CLI → rclpy → tool → notes.

## Required task-motion entry point

For a task action, start with a public-sensor observation and write an
agent-owned `plan.json`. Execute it with:

```bash
python3 tools/action/guarded_move.py plan.json
```

**One plan = one short stage.** Write a small plan for the next short
action (for example: approach pose, or one short move, or one gripper
command), run it, read `guarded_move_receipts/receipt.jsonl`, observe
again with a fresh camera frame, then write the next plan. Do not try to
encode the whole task in one long plan: a short stage keeps the receipt
attributable and lets you correct between stages.

Plan step types: `ik_fjt` (multi-seed IK → trajectory → FK check),
`sync_delta` (two-arm coordinated delta with guards), `gripper`
(generic open/close/part-way command; records target position, measured
finger gap and checkpoints; optional `min_gap_m`/`max_gap_m` guards) and
`release` (open after a DONE step). See the header of
`tools/action/guarded_move.py` for the exact fields.

Do not begin the task with `ik_move.py`, `fjt_send.py`, shell background
clients, or a raw gripper action. Those commands are diagnostic/recovery
interfaces. The guarded tool is the only path that produces an auditable
IK/FJT/FK receipt, applies the chosen guards, stops after failure, and saves
checkpoint images. Continue or retry only after reading
`guarded_move_receipts/receipt.jsonl`.

## A. Joint trajectory (kind `joint_trajectory` (the workhorse))

- **What**: track a joint-space trajectory; the primary way to move.
- **Port**: `machine.yaml → actuators[kind=joint_trajectory]` gives the
  action name, the joint names (in order) and their limits.
- **Tool**: `python3 tools/action/fjt_send.py <p1,...,pN> <seconds> [--arm LABEL]`
  (prints the result and the largest gap between target and joint state)
- **rclpy**: `ActionClient` (`control_msgs/action/FollowJointTrajectory`)
  sending a trajectory whose points have `positions` (one per joint,
  manifest order) and `time_from_start`; several points = one smooth
  pass (see `fjt_send.py` for the skeleton).
- **CLI**: possible via `ros2 action send_goal`, but the YAML is
  unwieldy; prefer the tool/rclpy.
- **Notes**:
  - give large moves several seconds; a too-short duration can
    overshoot or trip the robot's own limits (machine.yaml notes say
    what this machine needs);
  - action result returning ≠ target reached exactly; re-read the
    joint state and compare;
  - nonzero `error_code` = tracking problem (see 40-patterns.md).

## B. Cartesian servo (kind `cartesian_twist`)

- **What**: stream end-effector velocities for small precise motion.
- **Port**: `machine.yaml → actuators[kind=cartesian_twist]`; topic,
  and the `frame` to stamp commands with (linear is m/s).
- **CLI**: `ros2 topic pub --rate 20 <port> geometry_msgs/msg/TwistStamped \
  "{header: {frame_id: <frame>}, twist: {linear: {z: -0.05}}}"`;
  Ctrl-C to stop the stream.
- **rclpy** (publish in a loop, then re-check sensors):
  ```python
  import rclpy, yaml
  from geometry_msgs.msg import TwistStamped
  tw = next(a for a in yaml.safe_load(open("machine.yaml"))["actuators"]
            if a["kind"] == "cartesian_twist")
  rclpy.init(); node = rclpy.create_node("nudge")
  pub = node.create_publisher(TwistStamped, tw["port"], 10)
  msg = TwistStamped(); msg.header.frame_id = tw["frame"]
  msg.twist.linear.z = -0.05                 # 5 cm/s downward
  for _ in range(20):                        # ~1 s of motion
      pub.publish(msg); rclpy.spin_once(node, timeout_sec=0.05)
  ```
- **Notes**: burst → sense → correct beats one long blind stream.

## C. Gripper (kind `gripper`)

- **What**: open/close the fingers. The manifest entry carries this
  gripper's facts (`unit`, `open`, `closed`, `max_effort`,
  `holds_partway`, `effort_honoured`, and the reporting `joint` when
  declared), each with its definition written on the line.
- **Port**: `machine.yaml → actuators[kind=gripper]`
  (`control_msgs/action/GripperCommand`).
- **Tool**: `python3 tools/action/gripper_cmd.py <open|closed|position> [--arm LABEL]`
- **CLI** (fill `<port>`, a position between `open` and `closed`, and
  `max_effort` from the manifest entry):
  `ros2 action send_goal <port> control_msgs/action/GripperCommand \
  "{command: {position: <p>, max_effort: <n>}}"`
- **Notes**: the gripper may close in either direction: which way is
  closed follows from the entry's `open` and `closed`, never from the
  sign of a number. After closing on something, the reported position
  stops short of `closed`; that gap is your grasp evidence. A controller
  that stops on an object may report the goal as stalled, or even as
  aborted, while it holds the object: read the position and look before
  calling it a failure.

## D. Mobile base (kind `base_twist` (only on mobile machines))

- **What**: drive the base with body-frame velocities. Absent from the
  manifest = this machine's base is fixed; skip this section.
- **Port**: `machine.yaml → actuators[kind=base_twist]`; plain
  `geometry_msgs/msg/Twist` (`/cmd_vel` convention): `linear.x` forward,
  `linear.y` left (holonomic bases only; check `type`), `angular.z`
  counter-clockwise yaw.
- **Tool**: `python3 tools/action/base_goto.py <x> <y> [yaw]`;
  closed-loop on odometry; exits with the last pose as fact on
  stall.
- **CLI**: `ros2 topic pub --rate 10 <port> geometry_msgs/msg/Twist \
  "{linear: {x: 0.3}}"`; Ctrl-C to stop.
- **Semantics**: how long one message drives the base, and what
  happens to messages that arrive faster than it applies them, is this
  machine's fact (`simulation.base_command` on a simulated machine,
  otherwise its notes). Pace yourself by odometry feedback, not by
  message count or wall time.
- **Notes**:
  - closed-loop is the only reliable pattern: publish a short burst →
    read odometry (20-perception A4) → correct → repeat;
  - drive and arm motion are separate commands; position the base
    first, then work the arm;
  - operational norm for go-to/docking jobs: park the base directly in
    front of the target, within arm's reach (close enough to work on it
    without re-driving), squarely facing it. "Near" is not parked.

## E. Planning (MoveIt): `machine.yaml → planning`

- **What**: collision-aware planning and IK when raw trajectories are
  not enough (present when `planning.moveit` is true).
- **Ports**: `planning.move_action` (plan+execute,
  `moveit_msgs/action/MoveGroup`, group `planning.group`);
  `planning.ik_service` (`moveit_msgs/srv/GetPositionIK`); Cartesian
  pose → joint positions.
- **Tool**: `python3 tools/action/ik_move.py <x> <y> <z> <qx> <qy> <qz>
  <qw> [seconds] [--at tcp]`; IK then trajectory, loud on failure.
- **Pattern**: IK for the target pose, then A (trajectory) to go there;
  or `move_action` end-to-end when obstacles matter.
- **Notes**: check the returned `error_code` (1 = success); see
  "Planning facts" below.

## Actuation facts

- What a gripper does with a commanded position is its own fact, not
  a general rule: read `holds_partway` and `effort_honoured` on the
  manifest's gripper entry.
- A goal that fails tells you the controller gave up, not why: read
  the joint state, and the machine's notes, before sending it again.

## Planning facts (MoveIt)

- IK and FK work in `planning.planning_frame`: give poses in that frame.
- The planning scene starts empty: no world collision objects exist
  until you publish them, so MoveIt does not know about the table or
  anything on it.
- IK can fail silently (no error, no motion) and non-monotonically
  (nearby poses flip feasibility). Seed requests with the current
  configuration to keep branch continuity, and verify motion actually
  happened from `/joint_states`.
- This machine's own planner observations are under `notes.planning`
  in machine.yaml.


## F. Trusted motion path (guarded client)

REQUIRED for task motion: use `tools/lib/robot_client.py` and
`tools/action/guarded_move.py` instead of raw one-shot calls:

```
python3 tools/action/guarded_move.py plan.json
```

The agent writes `plan.json` from live RGB-D, TF, joint state and any published wrench;
it chooses targets, seeds, tolerances, guards and checkpoint cameras.
The tool runs all ROS clients in one process, tries multiple IK seeds,
checks the published hand TF after motion, moves in small steps, and
applies agent-chosen force/position guards. A failed IK, unfinished
trajectory, FK miss or guard violation stops the sequence and marks the
reason in `guarded_move_receipts/receipt.jsonl`; release steps are blocked
unless the previous motion completed. `DONE`/`GUARD_ABORT` describe tool
stages only, never task success.

## G. Gripper feedback is one signal, not proof

Do not treat the raw `GripperCommand` result's `position` as measured
finger width. `tools/action/gripper_cmd.py` prints the commanded per-finger
position, the action result and, from `/joint_states`, the measured
per-finger position and `gap_m`. A closed width only shows the fingers
stopped; the object may still be absent or may slip later. Re-grasp checks
must combine width with wrist/agentview frames and, when available,
wrench and TF motion.

IK/FK convention: pass the target pose in `planning.planning_frame`. `guarded_move.py` sends `ik_link_name = machine.frames.hand` and an empty `frame_id` to `/compute_ik`, matching `ik_move.py`; the FK check compares the published world→hand TF for that same link. Do not mix a `panda_link8`-origin IK target with a `panda_hand`-origin TF target: they differ by a fixed rotation and produce a ~0.785 rad spurious orientation error.

## P2/P3. Batch loops and RGB-D geometry (optional tools)

For tasks where a single guarded plan is not enough, you may use the
batch skill runner:

```bash
python3 tools/skill_runner.py skill.json
```

It keeps one ROS client for a whole sequence (perceive -> short move ->
readback -> correct), enforces `max_wall_s` and `max_motion_stages`,
supports a cancel file, and writes checkpoints. It returns tool-stage
statuses; it never reports task success.

For target geometry, write an `rgbd_measure.py` spec (camera, ROI, HSV
range, z-range, optional plane removal) and read the 3D centroid, extent,
point count, valid-depth ratio and reprojection overlay. To check what
changed between two frames, run `checkpoint_compare.py` on the same
camera; it tracks the named targets, measures relative displacement, and
returns `uncertain` when a target is occluded or ambiguous.

These are measurement and batching tools, not success detectors. When the
task needs motion, still write a `plan.json` and use `guarded_move.py`.
