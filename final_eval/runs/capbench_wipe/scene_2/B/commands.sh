#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200

# openrua op 1
cat README.md && printf '\n--- machine ---\n' && cat docs/10-machine.md && printf '\n--- perception ---\n' && cat docs/20-perception.md && printf '\n--- action ---\n' && cat docs/30-action.md && printf '\n--- patterns ---\n' && cat docs/40-patterns.md && printf '\n--- tools ---\n' && cat tools/README.md && printf '\n--- yaml ---\n' && cat machine.yaml

# openrua op 2
ls -la && cat tools/README.md && rg -n "skill runner|wipe|contact|sync_delta|ik_fjt|checkpoint|budget|skill.json" docs tools/skill_runner.py

# openrua op 3
sed -n '1,115p' docs/40-patterns.md; sed -n '1,90p' docs/30-action.md; ros2 topic list

# openrua op 4
python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py frontview /tmp/front.png && ros2 topic echo /joint_states --once

# openrua op 5
sed -n '1,70p' tools/perception/rgbd_measure.py; sed -n '1,80p' tools/action/guarded_move.py; cat machine.yaml | tail -35

# openrua op 6
python3 tools/perception/rgbd_measure.py frontview --name spill --roi 270 265 375 300 --min-points 20 --out /tmp/measure.png --json /tmp/measure.json && cat /tmp/measure.json

# openrua op 7
python3 tools/perception/px2world.py frontview 322 282

# openrua op 8
rg -n "def .*tf|lookup_transform|hand_frame|wrench|force|guards" tools/lib/robot_client.py tools/action/guarded_move.py | head -80; ros2 topic echo /tf_static --once

# openrua op 9
ros2 run tf2_ros tf2_echo world panda_hand
