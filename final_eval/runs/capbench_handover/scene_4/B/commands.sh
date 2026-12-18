#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200

# openrua op 1
cat README.md && printf '\n--- MACHINE ---\n' && cat docs/10-machine.md && printf '\n--- PERCEPTION ---\n' && cat docs/20-perception.md && printf '\n--- ACTION ---\n' && cat docs/30-action.md && printf '\n--- PATTERNS ---\n' && cat docs/40-patterns.md && printf '\n--- TOOLS ---\n' && cat tools/README.md && printf '\n--- CONFIG ---\n' && cat machine.yaml

# openrua op 2
cat machine.yaml; printf '\n--- ACTION TOOLS ---\n'; sed -n '1,240p' tools/action/ik_move.py; sed -n '1,200p' tools/action/gripper_cmd.py; printf '\n--- CAMERA TOOL ---\n'; sed -n '1,180p' tools/perception/cam_snap.py; printf '\n--- RUNNER ---\n'; sed -n '1,220p' tools/skill_runner.py

# openrua op 3
ros2 topic list; ros2 action list; python3 tools/perception/cam_snap.py --help; python3 tools/action/ik_move.py --help;

# openrua op 4
python3 tools/perception/cam_snap.py birdview /tmp/bird.png --timeout 20 && python3 tools/perception/cam_snap.py frontview /tmp/front.png --timeout 20 && python3 tools/perception/cam_snap.py sideview /tmp/side.png --timeout 20 && ros2 topic echo /joint_states --once

# openrua op 5
python3 tools/perception/cam_snap.py agentview /tmp/agent.png --timeout 20; sed -n '1,240p' docs/20-perception.md; sed -n '1,220p' tools/perception/rgbd_measure.py; sed -n '1,200p' tools/perception/px2world.py

# openrua op 6
python3 tools/perception/px2world.py agentview 105 240; python3 tools/perception/px2world.py agentview 90 276; python3 tools/perception/px2world.py agentview 117 220; python3 tools/perception/px2world.py agentview 570 210

# openrua op 7
sed -n '1,240p' tools/action/ik_move.py; sed -n '1,220p' tools/action/gripper_cmd.py; ros2 service list; ros2 run tf2_ros tf2_echo world left_panda_hand --once

# openrua op 8
rg -n "skill_runner_required|guarded|servo|skill" docs/30-action.md docs/40-patterns.md tools/lib/robot_client.py tools/README.md tools/action/guarded_move.py tools/skill_runner.py | head -120; sed -n '1,240p' tools/action/guarded_move.py; sed -n '1,200p' tools/lib/robot_client.py; ros2 topic echo /tf --once

# openrua op 9
sed -n '1,120p' tools/README.md; sed -n '1,150p' tools/action/guarded_move.py; sed -n '1,110p' tools/skill_runner.py; rg -n 'planning:|group:|require_skill_runner' machine.yaml; ls -la require_skill_runner; ros2 node list

# openrua op 10
sed -n '90,180p' tools/README.md; sed -n '1,130p' tools/action/guarded_move.py; rg -n 'step.get\("type"|elif typ|ik_fjt|sync_delta|gripper|target' tools/action/guarded_move.py; sed -n '180,300p' tools/action/guarded_move.py; sed -n '1,100p' tools/lib/robot_client.py

# openrua op 11
sed -n '100,210p' tools/action/guarded_move.py; rg -n 'def twist|def gripper_command|def send_twist|def transform' tools/lib/robot_client.py

# openrua op 12
sed -n '245,290p' tools/lib/robot_client.py; sed -n '1,100p' docs/30-action.md

# openrua op 13
cat > probe.json <<'EOF'
{"steps":[{"type":"sync_delta","arms":["left"],"delta_world":[-0.01,0,-0.01],"max_step_m":0.01,"seconds_per_step":0.2,"frame":"left_panda_link0","guards":{"max_wrench_delta_N":40}}]}
EOF
python3 tools/action/guarded_move.py probe.json; cat guarded_move_receipts/receipt.jsonl; timeout 2 ros2 run tf2_ros tf2_echo world left_panda_hand -p 4

# openrua op 14
ros2 node list; ros2 topic info /left_servo_node/delta_twist_cmds -v; ros2 param list /left_servo_node; ros2 topic info /left_state_broadcaster/external_wrench -v; ros2 param list /robot_bridge

# openrua op 15
cat > approach.json <<'EOF'
{"steps":[{"type":"sync_delta","arms":["left"],"delta_world":[-0.02,-0.04,-0.08],"max_step_m":0.02,"seconds_per_step":0.2,"frame":"world","guards":{"max_wrench_delta_N":40}}]}
EOF
python3 tools/action/guarded_move.py approach.json && cat guarded_move_receipts/receipt.jsonl && ros2 run tf2_ros tf2_echo world left_panda_hand -p 4
