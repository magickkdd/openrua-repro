#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.yaml' -g '*.json' | head -200; ls -la

# openrua op 1
cat README.md; cat docs/10-machine.md; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; cat tools/README.md; cat machine.yaml

# openrua op 2
cat machine.yaml | head -180; cat docs/40-patterns.md; sed -n '1,240p' docs/30-action.md; sed -n '1,240p' tools/README.md;

# openrua op 3
rg -n "guarded_move|plan.json|ik_fjt|sync_delta|checkpoint|safety|camera" docs/30-action.md docs/40-patterns.md tools/action/guarded_move.py tools/skill_runner.py; ros2 topic list; ros2 action list; ros2 topic echo /joint_states --once

# openrua op 4
sed -n '1,120p' docs/30-action.md; sed -n '1,130p' tools/action/guarded_move.py; python3 tools/perception/cam_snap.py birdview /tmp/bird.png; python3 tools/perception/cam_snap.py frontview /tmp/front.png

# openrua op 5
python3 tools/perception/px2world.py birdview 304 252; python3 tools/perception/px2world.py birdview 338 297; sed -n '1,160p' tools/perception/px2world.py; sed -n '1,100p' tools/action/guarded_move.py

# openrua op 6
python3 tools/perception/px2world.py frontview 304 258; python3 tools/perception/px2world.py frontview 345 278; ros2 service list; ros2 topic echo /left_state_broadcaster/external_wrench --once; sed -n '1,260p' tools/lib/robot_client.py

# openrua op 7
python3 tools/perception/cam_snap.py robot0_robotview /tmp/r0.png; python3 tools/perception/cam_snap.py robot1_robotview /tmp/r1.png; ros2 topic echo /tf --once
