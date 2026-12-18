# 40. Working patterns

Cross-cutting habits that save turns and time.

## P0. Start with one short guarded stage

The first physical motion command in a task should be:

```bash
python3 tools/action/guarded_move.py plan.json
```

Write a plan for ONE short stage (an approach, a short move, a gripper
command) — not the whole task. After it, read the JSONL receipt, take a
fresh camera frame, view it with `view_image`, and decide the next short
stage. A plan failure or `GUARD_ABORT` is an execution failure, not
evidence that the task object is held; take a new camera/TF/joint-state
measurement first.

Perception loop: `cam_snap → view_image → pick a pixel/region → px2world
or rgbd_measure`. If a frame is unclear, change camera (birdview /
frontview / sideview / agentview / wrist) or make an RGB-D measurement;
do not stop just because the first view was ambiguous.

## P1. Act → verify, every time

Verification is re-reading sensors after the command completes, never
waiting and assuming (10-machine.md §4):

1. command (30-action) → 2. re-read the relevant sensor (20-perception)
→ 3. compare with what you intended → 4. correct or continue.

Motion: compare the joint state against your target. Manipulation:
the gripper's reported position + a fresh camera frame. World changes: before/after frames
from the same camera.

## P2. Coarse-to-fine motion

Large repositioning with one trajectory move (fast, accurate over big
spans), final approach in small sensed steps: short servo bursts where
the machine has a `cartesian_twist` port, short trajectory moves
otherwise. Avoid long blind moves of either kind.

## P3. Approach, grasp, verify (generic pick pattern)

1. Snapshot cameras; locate the target object in the image (pixels +
   depth + intrinsics → world position, 20-perception B3).
2. Move above it (IK → trajectory), open the gripper.
3. Descend in small steps (P2), watching a wrist camera if present.
4. Close the gripper; verify the grasp: the reported position stops
   short of the gripper's `closed`, wrench change on contact.
5. Lift and confirm visually (fresh frame) before moving on.

Placing is the mirror: position above the destination, descend, open,
retreat, verify with a fresh frame.

## P4. Troubleshooting table

| Symptom | Likely cause | Fix |
|---|---|---|
| trajectory result `error_code != 0` | duration too short / target beyond a joint limit | slow down; check limits (machine.yaml) |
| arm lags the servo stream | per-message motion is tiny | keep streaming in a loop; verify between bursts |
| gripper "closed" but nothing held | closed on air | reopen, re-approach lower/centered, use the wrist camera |
| image looks stale | pulled an old frame | snapshot again after the motion completed |
| a port seems missing | wrong name assumed | `ros2 topic list` / `ros2 action list`, then `ros2 topic info` |
| machine.yaml disagrees with the graph | the config has drifted | the live graph is authoritative; log the discrepancy in `machine-discrepancies.yaml` (10-machine.md §1) |

## Session-runtime facts

- In a benchmark trial, returning from the agent ends the trial and its
  resources. Poll pending motion or background work to completion before
  returning. In shared chat, completing a reply leaves the robot and
  workspace available for subsequent messages until the session is ended.
  A finished reply does not itself confirm that a motion completed.
- Long commands: run them detached writing to a file with `python3 -u`
  (pipes buffer output invisibly), then poll the file with short
  commands. Build service/action clients once and reuse them; every
  rebuild costs seconds.


## P5. Guarded motion default

REQUIRED: do not use ad-hoc IK → FJT → open loops for task motion. Always write a plan.json and run `guarded_move.py`, even for a short approach, lift, release or bimanual step: it does multi-seed IK, post-motion
TF check, small-step motion, force/gap guards, and in-process two-arm
synchronization. On a two-arm machine, do not launch two clients with
shell `&` and treat them as synchronized; use one `sync_delta` step with
both arms so every chunk is sent before waiting and any guard stops both.

## P6. Never plan from a fake gripper receipt

Raw action `position` may be a command echo. Use `gripper_cmd.py`'s
`measured_per_finger_m` / `gap_m` and recheck with a fresh camera frame
before assuming an object is held. If a motion or release step fails,
stop and re-measure: do not continue planning from the pre-action state.

If the agent needs to grasp or release, include the measurement/chunk guards in the same guarded plan: measure width with public `/joint_states` (or `gripper_cmd.py` diagnostics), write `guards.min_gap_m` from that reading, and let `guarded_move.py` stop with `GUARD_ABORT` instead of continuing from a stale state. If a required sensor (e.g. wrench) is absent from `machine.yaml`, say so in the receipt; do not fabricate a value.

## P7. Batch a skill, measure geometry, compare checkpoints

When a task needs several perceive-move-readback corrections, put the
sequence in one skill JSON and run `tools/skill_runner.py`. It reuses one
ROS client/cache, enforces wall-clock and motion-stage budgets, honors a
cancel file and saves checkpoints. It never reports task success.

Measure candidate objects with `tools/perception/rgbd_measure.py`: give
the camera, ROI, HSV and optional z-range/plane-removal, then read the 3D
centroid, extent, point count, valid-depth ratio and overlay. Compare a
before/after frame with `tools/perception/checkpoint_compare.py` on the
same camera; it tracks the named targets, measures relative displacement,
and returns `uncertain` when a target is occluded or ambiguous.

These are aids, not proofs. Do not use a point count or a color mask as
evidence the task is done; use `guarded_move.py` for motion and verify
with fresh geometry plus the evaluator's own predicate.

## P8. Skill-runner-only mode

If `require_skill_runner` is present at the workspace root, do not call
`guarded_move.py`, `ik_move.py`, `gripper_cmd.py`, `rgbd_measure.py` or
`checkpoint_compare.py` directly: they return `BLOCKED`. Write one skill
JSON with every perceive -> move -> readback -> correct stage and run
`python3 tools/skill_runner.py skill.json`. It reuses a single ROS client,
enforces `max_wall_s` and `max_motion_stages`, honors a cancel file and
saves checkpoints. This is the only path that will actually move the
robot in this mode.


## P9. Completion and termination contract

- The final reply must not contradict an unfinished subgoal. If a
  subgoal is still open (for example a handle slipped out of the
  gripper), say so explicitly and keep working while recovery budget
  remains.
- Do not stop early while there is still time and a clear next recovery
  step; a failed first plan is a reason to recover, not a reason to quit.
- Stop fiddling once the goal is confirmed stable from two different
  camera views.
- Limit repeated attempts of the same kind of recovery to at most two.
