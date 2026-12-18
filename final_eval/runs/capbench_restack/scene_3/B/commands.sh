#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g '*.md' -g '*.txt' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200

# openrua op 1
cat README.md && printf '\n--- MACHINE ---\n' && cat machine.yaml && printf '\n--- MACHINE DOC ---\n' && cat docs/10-machine.md && printf '\n--- ACTION DOC ---\n' && cat docs/30-action.md && printf '\n--- TOOLS ---\n' && cat tools/README.md

# openrua op 2
cat docs/20-perception.md && cat docs/40-patterns.md && printf '\n--- config tail ---\n' && cat machine.yaml && printf '\n--- required runner ---\n' && ls -la require_skill_runner 2>/dev/null || true && printf '\n--- live ROS ---\n' && ros2 topic list && ros2 action list && ros2 service list | head -100

# openrua op 3
sed -n '1,240p' docs/40-patterns.md && sed -n '1,260p' tools/skill_runner.py && sed -n '1,220p' tools/perception/rgbd_measure.py

# openrua op 4
python3 tools/perception/cam_snap.py birdview /tmp/bird.png

# openrua op 5
python3 tools/perception/cam_snap.py frontview /tmp/front.png && ros2 topic echo /joint_states --once && ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 6
python3 tools/perception/cam_snap.py robot0_robotview /tmp/robotview.png && python3 tools/perception/cam_snap.py agentview /tmp/agent.png && sed -n '1,200p' tools/action/guarded_move.py && sed -n '1,100p' tools/skill_runner.py

# openrua op 7
cat > /tmp/spec.json <<'EOF'
{"camera":"agentview","targets":[{"name":"red","color":"red","roi":[260,160,380,270]},{"name":"green","color":"green","roi":[260,160,380,270]}]}
EOF
python3 tools/perception/rgbd_measure.py --spec /tmp/spec.json --out /tmp/measure.png --json /tmp/measure.json && cat /tmp/measure.json && sed -n '120,220p' tools/action/guarded_move.py && rg -n 'ik_fjt|measure|checkpoint|guarded' tools/skill_runner.py

# openrua op 8
python3 tools/perception/cam_snap.py sideview /tmp/side.png && python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/wrist.png

# openrua op 9
rg -n 'tcp|hand_frame|seeds|position.*quaternion' docs/30-action.md tools/action/guarded_move.py tools/lib/robot_client.py

# openrua op 10
sed -n '125,190p' docs/30-action.md; sed -n '125,215p' tools/lib/robot_client.py

# openrua op 11
cat > /tmp/plan.json <<'EOF'
{"checkpoint_cameras":["agentview"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[-0.063,0.006,1.03],"quaternion":[-0.005,0.999,0.006,0.033],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[-0.01555,0.23498,0.04574,-2.64206,-0.00170,2.94250,-2.33687]],"seconds":4}]}
EOF
python3 tools/action/guarded_move.py /tmp/plan.json

# openrua op 12
cat /tmp/guarded_move_receipts/receipt.jsonl && cat > /tmp/plan.json <<'EOF'
{"checkpoint_cameras":["agentview"],"steps":[{"type":"gripper","position":0.04,"effort":10,"max_gap_m":0.085}]}
EOF
python3 tools/action/guarded_move.py /tmp/plan.json

# openrua op 13
python3 tools/perception/cam_snap.py agentview /tmp/now.png && ros2 topic echo /joint_states --once

# openrua op 14
cat > /tmp/plan.json <<'EOF'
{"checkpoint_cameras":["agentview"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[-0.063,0.006,0.959],"quaternion":[-0.005,0.999,0.006,0.033],"group":"panda_arm","tolerance_m":0.02,"hand_frame":"panda_hand"},"seeds":[[0.02314,0.50535,-0.00237,-2.38001,0.06390,2.95121,-2.40744]],"seconds":3}]}
EOF
python3 tools/action/guarded_move.py /tmp/plan.json

# openrua op 15
python3 tools/perception/cam_snap.py agentview /tmp/down.png

# openrua op 16
cat > /tmp/plan.json <<'EOF'
{"checkpoint_cameras":["agentview"],"steps":[{"type":"gripper","position":0.0,"effort":10,"min_gap_m":0.015,"max_gap_m":0.055}]}
EOF
python3 tools/action/guarded_move.py /tmp/plan.json

# openrua op 17
cat /tmp/guarded_move_receipts/receipt.jsonl && python3 tools/perception/cam_snap.py agentview /tmp/closed.png

# openrua op 18
cat > /tmp/plan.json <<'EOF'
{"checkpoint_cameras":["agentview"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[-0.063,0.006,1.04],"quaternion":[-0.005,0.999,0.006,0.033],"group":"panda_arm","tolerance_m":0.02,"hand_frame":"panda_hand"},"seeds":[[0.02314,0.50535,-0.00237,-2.38001,0.06390,2.95121,-2.40744]],"seconds":3}]}
EOF
python3 tools/action/guarded_move.py /tmp/plan.json && python3 tools/perception/cam_snap.py agentview /tmp/lift.png

# openrua op 19
cat /tmp/guarded_move_receipts/receipt.jsonl && ros2 topic echo /joint_states --once

# openrua op 20
python3 tools/perception/cam_snap.py agentview /tmp/failstate.png

# openrua op 21
python3 tools/perception/cam_snap.py sideview /tmp/failside.png && ros2 run tf2_ros tf2_echo world panda_hand

# openrua op 22
python3 tools/perception/cam_snap.py birdview /tmp/currentbird.png && python3 tools/perception/cam_snap.py frontview /tmp/currentfront.png

# openrua op 23
ros2 run tf2_ros tf2_echo world panda_hand
