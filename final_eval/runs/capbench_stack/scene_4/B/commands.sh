#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' -g '*.txt' | head -200; ls -la

# openrua op 1
cat README.md; cat docs/10-machine.md docs/20-perception.md docs/30-action.md docs/40-patterns.md; cat tools/README.md; cat machine.yaml;

# openrua op 2
cat tools/README.md; sed -n '1,240p' docs/20-perception.md; sed -n '1,280p' docs/30-action.md; sed -n '1,260p' docs/40-patterns.md; ros2 topic list; ros2 action list;

# openrua op 3
ls -la; sed -n '1,240p' docs/30-action.md; sed -n '1,220p' tools/action/guarded_move.py; sed -n '1,180p' tools/perception/cam_snap.py; ros2 topic echo /joint_states --once

# openrua op 4
sed -n '1,130p' tools/action/guarded_move.py; sed -n '1,240p' tools/perception/rgbd_measure.py; sed -n '1,200p' tools/perception/px2world.py; python3 tools/perception/cam_snap.py birdview bird.png; python3 tools/perception/cam_snap.py frontview front.png

# openrua op 5
sed -n '1,115p' tools/perception/rgbd_measure.py; rg -n 'plan|guard|orientation|hand_frame|release' docs/40-patterns.md tools/action/guarded_move.py

# openrua op 6
cat > measure.json <<'EOF'
{"camera":"birdview","min_points":20,"targets":[{"name":"red","color":"red"},{"name":"green","color":"green"}]}
EOF
python3 tools/perception/rgbd_measure.py --spec measure.json --json measure_out.json --out overlay.png

# openrua op 7
python3 - <<'PY'
import cv2
im=cv2.imread('bird.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for name,lo,hi in [('red',(0,120,60),(10,255,255)),('green',(35,70,50),(85,255,255))]:
 m=cv2.inRange(hsv,lo,hi)
 if name=='red': m=cv2.bitwise_or(m,cv2.inRange(hsv,(170,120,60),(180,255,255)))
 n,l,st,cen=cv2.connectedComponentsWithStats(m)
 print(name,[(tuple(st[i]),tuple(cen[i])) for i in range(1,n) if st[i,cv2.CC_STAT_AREA]>3])
PY
cat measure_out.json

# openrua op 8
python3 tools/perception/px2world.py birdview 328 289; python3 tools/perception/px2world.py birdview 341 254; python3 tools/perception/cam_snap.py robot0_eye_in_hand wrist.png

# openrua op 9
rg -n 'tcp|ik_fjt|hand_frame|quaternion|gripper|wrench' docs/20-perception.md docs/30-action.md docs/40-patterns.md | head -60; sed -n '1,190p' tools/action/ik_move.py;

# openrua op 10
cat > plan.json <<'EOF'
{"checkpoint_cameras":["birdview","robot0_eye_in_hand"],"steps":[{"type":"gripper","position":0.04,"effort":30.0}]}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 11
cat guarded_move_receipts/receipt.jsonl; ros2 topic echo /joint_states --once; python3 tools/perception/rgbd_measure.py birdview --color red --min-points 10; python3 tools/perception/rgbd_measure.py birdview --color green --min-points 10

# openrua op 12
python3 tools/perception/px2world.py birdview 328 289; python3 tools/perception/px2world.py birdview 341 254; cat docs/40-patterns.md | head -40;

# openrua op 13
cat > plan.json <<'EOF'
{"checkpoint_cameras":["birdview","robot0_eye_in_hand"],"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":[-0.0173,0.0298,1.04],"quaternion":[0.008,0.998,-0.006,0.058],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[-0.0111,0.2176,-0.0288,-2.6095,-0.0145,2.9352,-2.3635]],"seconds":4.0}]}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 14
tail -1 guarded_move_receipts/receipt.jsonl; ros2 topic echo /joint_states --once; python3 tools/perception/rgbd_measure.py birdview --color red --min-points 10;

# openrua op 15
python3 tools/perception/rgbd_measure.py frontview --color red --min-points 10; python3 tools/perception/rgbd_measure.py sideview --color red --min-points 10; python3 tools/perception/rgbd_measure.py robot0_eye_in_hand --color red --min-points 10

# openrua op 16
cat > plan.json <<'EOF'
{"checkpoint_cameras":["sideview","robot0_eye_in_hand"],"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":[-0.013,0.044,0.99],"quaternion":[0.008,0.998,-0.006,0.058],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[-0.8960,0.8743,0.8779,-2.1292,-1.2710,2.4967,-1.4591]],"seconds":3.0}]}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 17
cat > plan.json <<'EOF'
{"checkpoint_cameras":["sideview","robot0_eye_in_hand"],"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":[-0.013,0.044,0.945],"quaternion":[0.008,0.998,-0.006,0.058],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[-0.8960,0.8743,0.8779,-2.1292,-1.2710,2.4967,-1.4591]],"seconds":3.0}]}
EOF
python3 tools/action/guarded_move.py plan.json; tail -1 guarded_move_receipts/receipt.jsonl; python3 tools/perception/rgbd_measure.py sideview --color red --min-points 10;

# openrua op 18
cat > plan.json <<'EOF'
{"checkpoint_cameras":["sideview","robot0_eye_in_hand"],"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":[-0.013,0.044,0.925],"quaternion":[0.008,0.998,-0.006,0.058],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[-0.7471,1.0879,0.7240,-1.9714,-1.4628,2.5437,-1.3358]],"seconds":2.5}]}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 19
cat > plan.json <<'EOF'
{"checkpoint_cameras":["sideview","robot0_eye_in_hand"],"steps":[{"type":"gripper","position":0.0,"effort":30.0,"min_gap_m":0.025,"max_gap_m":0.055}]}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 20
tail -1 guarded_move_receipts/receipt.jsonl; python3 tools/perception/rgbd_measure.py sideview --color red --min-points 10;

# openrua op 21
cat > plan.json <<'EOF'
{"checkpoint_cameras":["sideview","robot0_eye_in_hand"],"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":[-0.013,0.044,1.005],"quaternion":[0.008,0.998,-0.006,0.058],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[-0.7471,1.0879,0.7240,-1.9714,-1.4628,2.5437,-1.3358]],"seconds":3.0}]}
EOF
python3 tools/action/guarded_move.py plan.json; tail -1 guarded_move_receipts/receipt.jsonl; python3 tools/perception/rgbd_measure.py sideview --color red --min-points 10;

# openrua op 22
python3 tools/perception/rgbd_measure.py sideview --color green --min-points 10; python3 tools/perception/rgbd_measure.py frontview --color green --min-points 10;

# openrua op 23
cat > plan.json <<'EOF'
{"checkpoint_cameras":["sideview","robot0_eye_in_hand"],"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":[-0.188,0.074,1.005],"quaternion":[0.008,0.998,-0.006,0.058],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[-2.5033,-0.7563,2.6830,-2.1170,0.9048,2.8072,-2.8923]],"seconds":4.0}]}
EOF
python3 tools/action/guarded_move.py plan.json; tail -1 guarded_move_receipts/receipt.jsonl

# openrua op 24
python3 tools/perception/rgbd_measure.py sideview --color red --min-points 10; python3 tools/perception/rgbd_measure.py sideview --color green --min-points 10;

# openrua op 25
python3 tools/perception/rgbd_measure.py frontview --color red --min-points 10; python3 tools/perception/rgbd_measure.py robot0_eye_in_hand --color red --min-points 10; ros2 topic echo /joint_states --once

# openrua op 26
cat > plan.json <<'EOF'
{"checkpoint_cameras":["sideview","robot0_eye_in_hand"],"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":[-0.188,0.074,0.98],"quaternion":[0.008,0.998,-0.006,0.058],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[1.7676,-1.3092,-2.0041,-2.5778,-1.9271,2.0482,-1.0847]],"seconds":2.5}]}
EOF
python3 tools/action/guarded_move.py plan.json; tail -1 guarded_move_receipts/receipt.jsonl

# openrua op 27
python3 tools/perception/rgbd_measure.py sideview --color red --min-points 10; python3 tools/perception/rgbd_measure.py robot0_eye_in_hand --color red --min-points 10; ros2 topic echo /joint_states --once

# openrua op 28
python3 tools/perception/rgbd_measure.py birdview --color red --min-points 5; python3 tools/perception/rgbd_measure.py frontview --color red --min-points 5; python3 tools/perception/rgbd_measure.py sideview --color red --min-points 5;

# openrua op 29
cat > plan.json <<'EOF'
{"checkpoint_cameras":["birdview","sideview","robot0_eye_in_hand"],"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":[-0.188,0.074,1.05],"quaternion":[0.008,0.998,-0.006,0.058],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[1.8016,-1.3403,-2.0693,-2.5407,-1.9890,2.0647,-1.0691]],"seconds":3.0}]}
EOF
python3 tools/action/guarded_move.py plan.json; tail -1 guarded_move_receipts/receipt.jsonl; python3 tools/perception/rgbd_measure.py birdview --color red --min-points 10; python3 tools/perception/rgbd_measure.py sideview --color red --min-points 10;

# openrua op 30
python3 tools/perception/rgbd_measure.py sideview --color green --min-points 10; python3 tools/perception/rgbd_measure.py frontview --color green --min-points 10; python3 tools/perception/rgbd_measure.py robot0_eye_in_hand --color red --min-points 5

# openrua op 31
python3 - <<'PY'
import cv2
for f in ['guarded_move_receipts/checkpoint_00_birdview_1797570948.png','guarded_move_receipts/checkpoint_00_sideview_1797570948.png','guarded_move_receipts/checkpoint_00_robot0_eye_in_hand_1797570948.png']:
 im=cv2.imread(f); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 m=cv2.inRange(hsv,(0,35,25),(12,255,255)) | cv2.inRange(hsv,(168,35,25),(180,255,255))
 n,l,st,cen=cv2.connectedComponentsWithStats(m)
 cc=sorted([(int(st[i,4]),tuple(st[i,:4]),tuple(cen[i])) for i in range(1,n)],reverse=True)[:10]
 print(f,cc)
PY

# openrua op 32
ros2 run tf2_ros tf2_echo world panda_hand

# openrua op 33
ros2 run tf2_ros tf2_echo world panda_hand
