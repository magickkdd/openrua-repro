#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' -g '*.toml' -g '*.txt'

# openrua op 1
cat README.md; cat docs/10-machine.md; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; cat tools/README.md; cat machine.yaml

# openrua op 2
cat tools/README.md; rg --files -g '.skill_runner*' -g 'skill*.json'; sed -n '1,240p' docs/20-perception.md; sed -n '1,260p' docs/30-action.md; ros2 topic list; ros2 action list; ros2 service list

# openrua op 3
ls -la; sed -n '1,260p' tools/action/guarded_move.py; sed -n '1,220p' tools/perception/cam_snap.py; sed -n '1,220p' tools/perception/rgbd_measure.py; sed -n '1,200p' docs/40-patterns.md

# openrua op 4
python3 tools/perception/cam_snap.py birdview /tmp/bird.png; python3 tools/perception/cam_snap.py frontview /tmp/front.png; python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/wrist.png; ros2 topic echo /joint_states --once

# openrua op 5
sed -n '1,220p' tools/perception/px2world.py; rg -n "ik_fjt|tolerance|guard|plan.json|hand_frame|orientation|wrench" docs/30-action.md tools/action/guarded_move.py; python3 tools/perception/px2world.py birdview 374 321; python3 tools/perception/px2world.py birdview 356 295; python3 tools/perception/px2world.py birdview 383 347; python3 tools/perception/px2world.py birdview 316 306

# openrua op 6
sed -n '1,55p' docs/30-action.md; sed -n '200,270p' tools/action/guarded_move.py; sed -n '1,180p' tools/lib/robot_client.py

# openrua op 7
cat > plan.json <<'EOF'
{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.09,0.19,1.10],"quaternion":[0.028,0.999,-0.002,0.039],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.025},"seeds":[[-0.0112,0.2205,-0.0233,-2.6499,0.0089,2.9479,-2.3420]],"seconds":4.0,"checkpoint_cameras":["birdview","robot0_eye_in_hand"]}]}
EOF
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 8
python3 - <<'PY'
import sys
sys.path.insert(0,'tools/lib')
from robot_client import RobotClient
c=RobotClient(); c.spin(1.0)
seed=[c.joint(n)['position'] for n in c.manifest_entry('joint_trajectory')['joints']]
q=[0.028,0.999,-0.002,0.039]
for p in ([.05,.10,1.08],[.05,.10,1.00],[.08,.15,1.08],[.08,.15,1.0],[.09,.19,1.00],[.09,.19,.95],[.0,.10,1.08]):
 r=c.solve_ik({'frame_id':'world','position':p,'orientation':q,'group':'panda_arm'},[seed])
 print(p,r.get('error_code'),r.get('joints'))
c.close()
PY

# openrua op 9
cat > plan.json <<'EOF'
{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.08,0.15,1.08],"quaternion":[0.028,0.999,-0.002,0.039],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.02},"seeds":[[-0.0112,0.2205,-0.0233,-2.6499,0.0089,2.9479,-2.3420]],"seconds":4.0,"checkpoint_cameras":["birdview","robot0_eye_in_hand"]}]}
EOF
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 10
ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 11
cat > plan.json <<'EOF'
{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.16,0.20,1.08],"quaternion":[0.028,0.999,-0.002,0.039],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.02},"seeds":[[0.3246,0.3915,-0.0315,-2.3667,-0.0542,2.8303,-1.9532]],"seconds":4.0,"checkpoint_cameras":["birdview","frontview"]}]}
EOF
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 12
cat > plan.json <<'EOF'
{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.16,0.20,1.18],"quaternion":[0.028,0.999,-0.002,0.039],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.02},"seeds":[[0.3351,0.5691,-0.0010,-2.0296,-0.0678,2.6694,-1.9066]],"seconds":3.0,"checkpoint_cameras":["birdview","frontview","sideview"]}]}
EOF
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 13
ros2 run tf2_ros tf2_echo world panda_hand

# openrua op 14
cat > plan.json <<'EOF'
{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.09,0.19,0.98],"quaternion":[0.028,0.999,-0.002,0.039],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.02},"seeds":[[0.3356,0.3666,0.0015,-2.0412,-0.0522,2.4786,-1.9231]],"seconds":3.0,"checkpoint_cameras":["frontview","robot0_eye_in_hand"]}]}
EOF
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 15
cat > plan.json <<'EOF'
{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.0,0.13,0.98],"quaternion":[0.028,0.999,-0.002,0.039],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.02},"seeds":[[0.5086,1.0237,-0.2244,-1.4665,-2.8680,3.7515,1.0179]],"seconds":3.0,"checkpoint_cameras":["birdview","robot0_eye_in_hand"]}]}
EOF
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 16
cat > plan.json <<'EOF'
{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.19,0.23,0.98],"quaternion":[0.028,0.999,-0.002,0.039],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.02},"seeds":[[0.4265,0.7832,-0.1673,-1.9598,-2.8779,3.4856,0.9074]],"seconds":3.0,"checkpoint_cameras":["birdview","frontview","sideview","robot0_eye_in_hand"]}]}
EOF
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 17
cat > plan.json <<'EOF'
{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.10,0.11,0.98],"quaternion":[0.028,0.999,-0.002,0.039],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.02},"seeds":[[1.4172,1.7628,-1.3607,-1.6776,1.8054,1.8313,-2.6048]],"seconds":3.0,"checkpoint_cameras":["birdview"]}]}
EOF
python3 tools/action/guarded_move.py plan.json; cat > plan.json <<'EOF'
{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.10,0.25,0.98],"quaternion":[0.028,0.999,-0.002,0.039],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.02},"seeds":[[0.4265,0.7832,-0.1673,-1.9598,-2.8779,3.4856,0.9074]],"seconds":3.0,"checkpoint_cameras":["birdview","frontview","sideview"]}]}
EOF
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 18
cat > plan.json <<'EOF'
{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.10,0.20,0.92],"quaternion":[0.028,0.999,-0.002,0.039],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.02},"seeds":[[0.5732,0.7531,-0.1013,-2.0766,0.1067,2.8911,-1.9012]],"seconds":3.0,"checkpoint_cameras":["frontview","robot0_eye_in_hand"]}]}
EOF
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 19
cat > plan.json <<'EOF'
{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.0,0.13,0.92],"quaternion":[0.028,0.999,-0.002,0.039],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.025},"seeds":[[-0.7294,1.4866,1.0300,-1.9341,-1.7799,2.1249,-1.0400]],"seconds":3.0,"checkpoint_cameras":["birdview","frontview","sideview"]}]}
EOF
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 20
cat > plan.json <<'EOF'
{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.19,0.23,0.92],"quaternion":[0.028,0.999,-0.002,0.039],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.025},"seeds":[[-0.9796,1.3549,0.9386,-2.2858,-1.9342,2.1961,-0.9241]],"seconds":3.0,"checkpoint_cameras":["birdview","frontview","sideview","robot0_eye_in_hand"]}]}
EOF
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl
