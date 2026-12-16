# OpenRUA native trial summary

- Task suite: `capbench_handover` (task_id 0, seed 0)
- Task language: Arm 0 should pick up the hammer, lift it, and hand it over to Arm 1. Arm 1 should then grasp the hammer handle (not hammer head). The z-value of hammer must be between 0.15 and 0.20 during the handover to count as a success.
- Operator: `agent`
- Success: **False** (end-state predicate: False)
- Steps total: 20
- Wall seconds: 2409.631
- Termination: wall_clock
- Model responses / transcript turns: 99 / 0
- Shell commands: 33
- File-change events: 0
- Agent final message: I’ve identified the live arm interfaces and will use short Cartesian servo bursts, checking TF and gripper feedback after each phase. First I’m opening both grippers and bringing Arm 0 down to the measured pickup region.

Artifacts: `config.yaml`, `config.json`, `provenance.json`, `transcript.jsonl`, `commands.sh`, `ops.jsonl`, `workspace/`, `frames/`, `bridge.log`, `moveit.log`, `preflight.log`.
