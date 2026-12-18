#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200

# openrua op 1
cat README.md && printf '\n--- MACHINE ---\n' && cat docs/10-machine.md && printf '\n--- PERCEPTION ---\n' && cat docs/20-perception.md && printf '\n--- ACTION ---\n' && cat docs/30-action.md && printf '\n--- TOOLS ---\n' && cat tools/README.md && printf '\n--- MACHINE YAML ---\n' && cat machine.yaml

# openrua op 2
cat docs/40-patterns.md; printf '\n--- tool index ---\n'; cat tools/README.md; printf '\n--- live graph ---\n'; ros2 topic list; ros2 action list; ros2 service list

# openrua op 3
ls -la; rg -n "skill_runner|plan.json|schema|steps|gripper|ik_fjt" tools/README.md tools/skill_runner.py tools/action/guarded_move.py docs/30-action.md | head -160; python3 tools/perception/cam_snap.py birdview

# openrua op 4
sed -n '1,120p' docs/20-perception.md; sed -n '1,100p' docs/30-action.md; sed -n '1,100p' tools/perception/px2world.py; sed -n '1,95p' tools/action/guarded_move.py; ros2 topic echo /joint_states --once

# openrua op 5
sed -n '1,45p' docs/30-action.md; sed -n '160,205p' docs/30-action.md; sed -n '1,80p' tools/action/gripper_cmd.py; sed -n '1,100p' tools/perception/rgbd_measure.py; rg -n 'tcp_offset|hand_frame|approach' tools docs

# openrua op 6
cat > plan.json <<'EOF'
{"checkpoint_cameras":["birdview","robot0_eye_in_hand"],"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":[-0.012,0.004,0.970],"quaternion":[-0.016,1.0,0.007,0.017],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.025},"seeds":[[0.0097,0.244,0.0432,-2.6588,0.0158,2.9377,-2.352]],"seconds":4.0}]}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 7
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py birdview; python3 tools/perception/cam_snap.py robot0_eye_in_hand; ros2 topic echo /joint_states --once

# openrua op 8
cat > plan.json <<'EOF'
{"checkpoint_cameras":["robot0_eye_in_hand"],"steps":[{"type":"gripper","position":0.04,"effort":30.0,"min_gap_m":0.065}]}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 9
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py robot0_eye_in_hand; python3 tools/perception/cam_snap.py birdview; python3 tools/perception/px2world.py birdview 320 291

# openrua op 10
cat > plan.json <<'EOF'
{"checkpoint_cameras":["birdview","robot0_eye_in_hand"],"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":[-0.012,0.004,0.945],"quaternion":[-0.016,1.0,0.007,0.017],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.025},"seeds":[[1.87335,-1.71894,-1.87547,-2.01614,-1.85515,1.81037,-1.58630]],"seconds":3.0}]}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 11
cat > plan.json <<'EOF'
{"checkpoint_cameras":["robot0_eye_in_hand","birdview"],"steps":[{"type":"gripper","position":0.0,"effort":30.0,"min_gap_m":0.015}]}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 12
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py robot0_eye_in_hand; python3 tools/perception/cam_snap.py birdview; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 13
cat > plan.json <<'EOF'
{"checkpoint_cameras":["robot0_eye_in_hand","birdview"],"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":[-0.012,0.004,1.045],"quaternion":[-0.016,1.0,0.007,0.017],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.025},"seeds":[[1.87335,-1.71894,-1.87547,-2.01614,-1.85515,1.81037,-1.58630]],"seconds":3.0}]}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 14
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py robot0_eye_in_hand; python3 tools/perception/cam_snap.py birdview; ros2 topic echo /joint_states --once

# openrua op 15
python3 tools/perception/px2world.py birdview 320 291 && python3 tools/perception/px2world.py birdview 322 290 && ros2 run tf2_ros tf2_echo world panda_hand
