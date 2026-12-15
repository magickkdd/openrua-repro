# OpenRUA native trial summary

- Task suite: `capbench_stack` (task_id 0, seed 0)
- Task language: Pick up the red cube and gently stack it on top of the green cube, then release it.
- Operator: `agent`
- Success: **True** (end-state predicate: True)
- Steps total: 437
- Wall seconds: 592.052
- Termination: agent_finished
- Model responses / transcript turns: 38 / 1
- Shell commands: 13
- File-change events: 0
- Agent final message: Task complete.

- Identified the robot as a Franka Emika Panda with parallel-jaw gripper.
- Picked up the red cube and lifted it successfully.
- Gently placed it centered on the green cube.
- Released the cube; gripper confirmed fully open.
- Verified the final stack using fresh views from two cameras.

Artifacts: `config.yaml`, `config.json`, `provenance.json`, `transcript.jsonl`, `commands.sh`, `ops.jsonl`, `workspace/`, `frames/`, `bridge.log`, `moveit.log`, `preflight.log`.
