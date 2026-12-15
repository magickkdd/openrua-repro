# OpenRUA native trial summary

- Task suite: `capbench_lift` (task_id 0, seed 0)
- Task language: Pick up the red cube and lift it.
- Operator: `agent`
- Success: **True** (end-state predicate: True)
- Steps total: 500
- Wall seconds: 880.24
- Termination: agent_finished
- Model responses / transcript turns: 84 / 1
- Shell commands: 23
- File-change events: 0
- Agent final message: Task completed and verified.

- Identified the robot as a Franka Emika Panda arm with parallel-jaw gripper.
- Located the red cube at approximately `(0.01, 0.02, 0.84)` in world coordinates.
- Corrected an initial closed-on-air grasp by lowering the approach height.
- Successfully grasped and lifted the cube.
- Verification: gripper stopped at `0.0205 m` rather than fully closed, and RGB-D views measured the cube at `z≈1.07–1.08 m`, up from `z≈0.83 m` on the table.

Artifacts: `config.yaml`, `config.json`, `provenance.json`, `transcript.jsonl`, `commands.sh`, `ops.jsonl`, `workspace/`, `frames/`, `bridge.log`, `moveit.log`, `preflight.log`.
