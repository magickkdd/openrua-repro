# OpenRUA native trial summary

- Task suite: `capbench_wipe` (task_id 0, seed 0)
- Task language: Wipe up the brown spill.
- Operator: `agent`
- Success: **True** (end-state predicate: True)
- Steps total: 2240
- Wall seconds: 870.205
- Termination: agent_finished
- Model responses / transcript turns: 62 / 1
- Shell commands: 23
- File-change events: 0
- Agent final message: Brown spill wiped up successfully.

- Identified robot: Franka Emika Panda with a fixed wiping pad.
- Located the spill using birdview/depth perception.
- Performed multiple downward-contact wiping passes.
- Verified with a fresh birdview: no brown spill pixels remain.

Artifacts: `config.yaml`, `config.json`, `provenance.json`, `transcript.jsonl`, `commands.sh`, `ops.jsonl`, `workspace/`, `frames/`, `bridge.log`, `moveit.log`, `preflight.log`.
