#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' | head -150

# openrua op 1
cat README.md; cat docs/10-machine.md; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; cat tools/README.md

# openrua op 2
cat machine.yaml; printf '\n--- topics ---\n'; ros2 topic list; printf '\n--- actions ---\n'; ros2 action list; printf '\n--- nodes ---\n'; ros2 node list

# openrua op 3
python3 tools/perception/cam_snap.py birdview /tmp/bird.png; python3 tools/perception/cam_snap.py frontview /tmp/front.png; python3 tools/perception/cam_snap.py sideview /tmp/side.png; ros2 topic echo /joint_states --once

# openrua op 4
python3 - <<'PY'
import cv2
for f in ['/tmp/bird.png','/tmp/front.png','/tmp/side.png']:
 im=cv2.imread(f); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 # brown ranges: hue 5-25, sat > 55, value 25-190
 m=cv2.inRange(hsv,(5,55,25),(25,255,190))
 n,lab,stats,cents=cv2.connectedComponentsWithStats(m)
 print(f, sorted([(int(s[4]), tuple(map(int,c))) for s,c in zip(stats[1:],cents[1:])],reverse=True)[:12])
PY

# openrua op 5
cat tools/perception/px2world.py; cat tools/action/ik_move.py

# openrua op 6
python3 tools/perception/px2world.py birdview 291 420; python3 tools/perception/px2world.py frontview 364 279; python3 tools/perception/px2world.py sideview 281 337

# openrua op 7
ros2 topic echo /robot_description --once | rg -n -i 'wipe|pad|hand|tool' | head -50; ros2 param get /move_group robot_description

# openrua op 8
python3 tools/action/ik_move.py -0.007 0.129 1.02 -0.032 0.999 0 0.040 4

# openrua op 9
ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once; python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/hand.png; python3 tools/perception/cam_snap.py birdview /tmp/bird2.png

# openrua op 10
python3 tools/action/ik_move.py -0.007 0.129 0.98 -0.032 0.999 0 0.040 3; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once; python3 tools/perception/cam_snap.py birdview /tmp/bird3.png

# openrua op 11
set -e
python3 tools/action/ik_move.py -0.075 0.129 0.98 -0.032 0.999 0 0.040 3
python3 tools/action/ik_move.py 0.065 0.129 0.98 -0.032 0.999 0 0.040 3
python3 tools/action/ik_move.py 0.065 0.169 0.98 -0.032 0.999 0 0.040 3
python3 tools/action/ik_move.py -0.075 0.169 0.98 -0.032 0.999 0 0.040 3
python3 tools/action/ik_move.py -0.007 0.129 1.08 -0.032 0.999 0 0.040 3

# openrua op 12
python3 tools/perception/cam_snap.py frontview /tmp/front_after.png; python3 tools/perception/cam_snap.py sideview /tmp/side_after.png; python3 - <<'PY'
import cv2
for f in ['/tmp/front.png','/tmp/front_after.png','/tmp/side.png','/tmp/side_after.png']:
 im=cv2.imread(f); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=cv2.inRange(hsv,(5,55,25),(25,255,190)); n,l,s,c=cv2.connectedComponentsWithStats(m)
 print(f, sorted([(int(a[4]),tuple(map(int,b))) for a,b in zip(s[1:],c[1:])],reverse=True)[:8])
PY

# openrua op 13
python3 tools/perception/px2world.py frontview 354 276; python3 tools/perception/px2world.py sideview 294 332; python3 tools/perception/px2world.py birdview 486 210

# openrua op 14
set -e
python3 tools/action/ik_move.py -0.09 0.09 0.98 -0.032 0.999 0 0.040 3
python3 tools/action/ik_move.py 0.07 0.09 0.98 -0.032 0.999 0 0.040 3
python3 tools/action/ik_move.py 0.07 0.14 0.98 -0.032 0.999 0 0.040 3
python3 tools/action/ik_move.py -0.09 0.14 0.98 -0.032 0.999 0 0.040 3
python3 tools/action/ik_move.py -0.007 0.129 1.08 -0.032 0.999 0 0.040 3
python3 tools/perception/cam_snap.py frontview /tmp/front_final.png
python3 tools/perception/cam_snap.py sideview /tmp/side_final.png

# openrua op 15
python3 - <<'PY'
import cv2
for f in ['/tmp/front.png','/tmp/front_final.png','/tmp/side.png','/tmp/side_final.png']:
 im=cv2.imread(f); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=cv2.inRange(hsv,(5,55,25),(25,255,190)); n,l,s,c=cv2.connectedComponentsWithStats(m)
 print(f, sorted([(int(a[4]),tuple(map(int,b))) for a,b in zip(s[1:],c[1:])],reverse=True)[:5])
PY
ros2 topic echo /joint_states --once | head -18

# openrua op 16
set -e
python3 tools/action/ik_move.py -0.02 0.10 0.96 -0.032 0.999 0 0.040 3
python3 tools/action/ik_move.py -0.09 0.10 0.96 -0.032 0.999 0 0.040 3
python3 tools/action/ik_move.py 0.07 0.10 0.96 -0.032 0.999 0 0.040 3
python3 tools/action/ik_move.py 0.07 0.15 0.96 -0.032 0.999 0 0.040 3
python3 tools/action/ik_move.py -0.09 0.15 0.96 -0.032 0.999 0 0.040 3
python3 tools/action/ik_move.py -0.02 0.10 1.08 -0.032 0.999 0 0.040 3
python3 tools/perception/cam_snap.py frontview /tmp/front_check.png
python3 tools/perception/cam_snap.py sideview /tmp/side_check.png

# openrua op 17
python3 - <<'PY'
import cv2
for f in ['/tmp/front.png','/tmp/front_check.png','/tmp/side.png','/tmp/side_check.png']:
 im=cv2.imread(f); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=cv2.inRange(hsv,(5,55,25),(25,255,190)); n,l,s,c=cv2.connectedComponentsWithStats(m)
 print(f, sorted([(int(a[4]),tuple(map(int,b))) for a,b in zip(s[1:],c[1:])],reverse=True)[:5])
PY

# openrua op 18
ros2 run tf2_ros tf2_echo world panda_hand
