#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.json' -g '*.yaml' -g '*.yml' -g '*.sh' | head -200

# openrua op 1
cat README.md; cat docs/10-machine.md; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; cat tools/README.md; cat machine.yaml;

# openrua op 2
cat machine.yaml; sed -n '1,240p' tools/README.md; sed -n '1,240p' tools/perception/cam_snap.py; sed -n '1,220p' tools/perception/rgbd_measure.py; sed -n '1,240p' tools/action/ik_move.py;

# openrua op 3
cat tools/skill_runner.py; cat tools/lib/robot_client.py; ros2 topic list; ros2 action list; rg -n 'planning:|group:|camera|skill_runner|handover' machine.yaml docs/30-action.md docs/20-perception.md

# openrua op 4
sed -n '140,260p' docs/30-action.md; sed -n '60,135p' docs/20-perception.md; sed -n '1,180p' tools/perception/rgbd_measure.py; sed -n '100,340p' tools/skill_runner.py; touch /tmp/none 2>/dev/null; ls -la

# openrua op 5
ls -la require_skill_runner; sed -n '1,180p' tools/action/guarded_move.py; sed -n '1,130p' tools/perception/cam_snap.py; sed -n '1,100p' tools/perception/rgbd_measure.py; rg -n 'def measure_spec|targets|color|HSV' tools/perception/rgbd_measure.py; env | rg 'OPENRUA|ROS'

# openrua op 6
ros2 node list; ros2 topic echo /joint_states --once; ros2 run tf2_ros tf2_echo world left_panda_hand
