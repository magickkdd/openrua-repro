#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' -g '*.urdf' -g '*.launch*' | head -200

# openrua op 1
for f in README.md machine.yaml tools/README.md docs/10-machine.md docs/20-perception.md docs/30-action.md docs/40-patterns.md; do echo "===== $f"; cat "$f"; done; echo '===== scripts'; for f in tools/perception/*.py tools/action/*.py; do echo "===== $f"; sed -n '1,240p' "$f"; done

# openrua op 2
cat machine.yaml; echo '=== topics'; ros2 topic list; echo '=== joint states'; ros2 topic echo /joint_states --once; echo '=== camera names'; ros2 topic list | rg 'color/image_raw|depth/image_raw'

# openrua op 3
cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; sed -n '1,240p' tools/perception/cam_snap.py; sed -n '1,220p' tools/perception/px2world.py; sed -n '1,200p' tools/action/gripper_cmd.py; sed -n '1,220p' tools/action/fjt_send.py

# openrua op 4
python3 tools/perception/cam_snap.py birdview && python3 tools/perception/cam_snap.py frontview && python3 tools/perception/cam_snap.py sideview

# openrua op 5
python3 - <<'PY'
import cv2
for cam in ['birdview','frontview','sideview']:
 im=cv2.imread(cam+'.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 masks={'red':cv2.inRange(hsv,(0,100,70),(12,255,255))|cv2.inRange(hsv,(168,100,70),(180,255,255)), 'green':cv2.inRange(hsv,(35,70,50),(90,255,255))}
 print(cam, im.shape)
 for c,m in masks.items():
  n,l,stats,cent=cv2.connectedComponentsWithStats(m)
  print(c, sorted([(int(stats[i,cv2.CC_STAT_AREA]), tuple(map(lambda x:round(x,1),cent[i]))) for i in range(1,n) if stats[i,cv2.CC_STAT_AREA]>30],reverse=True)[:10])
PY
ros2 topic echo /birdview/color/camera_info --once

# openrua op 7
python3 tools/action/gripper_cmd.py 0.04 30 && python3 tools/action/ik_move.py 0.075 -0.04 0.96 1 0 0 0 5 --at tcp

# openrua op 8
python3 tools/action/gripper_cmd.py 0.04 --effort 30 && python3 tools/action/ik_move.py 0.075 -0.04 0.96 1 0 0 0 5 --at tcp

# openrua op 9
python3 tools/action/ik_move.py 0.075 -0.04 0.827 1 0 0 0 4 --at tcp

# openrua op 10
python3 tools/action/gripper_cmd.py 0.0 --effort 10 && python3 tools/action/ik_move.py 0.075 -0.04 0.96 1 0 0 0 4 --at tcp

# openrua op 11
python3 tools/action/ik_move.py 0.058 -0.038 0.98 1 0 0 0 5 --at tcp && python3 tools/action/ik_move.py 0.058 -0.038 0.904 1 0 0 0 4 --at tcp

# openrua op 12
python3 tools/action/gripper_cmd.py 0.04 --effort 10 && python3 tools/action/ik_move.py 0.058 -0.038 0.98 1 0 0 0 4 --at tcp && python3 tools/perception/cam_snap.py frontview && python3 tools/perception/cam_snap.py sideview

# openrua op 13
python3 - <<'PY'
import cv2
for cam in ['frontview','sideview']:
 im=cv2.imread(cam+'.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 masks={'red':cv2.inRange(hsv,(0,100,70),(12,255,255))|cv2.inRange(hsv,(168,100,70),(180,255,255)), 'green':cv2.inRange(hsv,(35,70,50),(90,255,255))}
 print(cam)
 for c,m in masks.items():
  n,l,stats,cent=cv2.connectedComponentsWithStats(m)
  print(c, sorted([(int(stats[i,cv2.CC_STAT_AREA]), tuple(round(float(x),1) for x in cent[i])) for i in range(1,n) if stats[i,cv2.CC_STAT_AREA]>50],reverse=True)[:5])
PY
ros2 topic echo /joint_states --once

# openrua op 14
python3 tools/action/ik_move.py 0.076 -0.024 0.96 1 0 0 0 5 --at tcp && python3 tools/action/ik_move.py 0.076 -0.024 0.832 1 0 0 0 4 --at tcp && python3 tools/action/gripper_cmd.py 0.0 --effort 10 && python3 tools/action/ik_move.py 0.076 -0.024 0.96 1 0 0 0 4 --at tcp

# openrua op 15
python3 tools/action/ik_move.py 0.007 -0.025 0.98 1 0 0 0 5 --at tcp && python3 tools/action/ik_move.py 0.007 -0.025 0.877 1 0 0 0 4 --at tcp && python3 tools/action/gripper_cmd.py 0.04 --effort 10 && python3 tools/action/ik_move.py 0.007 -0.025 0.98 1 0 0 0 4 --at tcp && python3 tools/perception/cam_snap.py frontview && python3 tools/perception/cam_snap.py sideview

# openrua op 16
python3 - <<'PY'
import cv2
for cam in ['frontview','sideview']:
 im=cv2.imread(cam+'.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 masks={'red':cv2.inRange(hsv,(0,100,70),(12,255,255))|cv2.inRange(hsv,(168,100,70),(180,255,255)), 'green':cv2.inRange(hsv,(35,70,50),(90,255,255))}
 print(cam)
 for c,m in masks.items():
  n,l,s,cent=cv2.connectedComponentsWithStats(m)
  print(c, sorted([(int(s[i,4]), tuple(round(float(x),1) for x in cent[i])) for i in range(1,n) if s[i,4]>50],reverse=True)[:5])
PY
ros2 topic echo /joint_states --once | tail -22

# openrua op 17
for a in 'frontview 311 293' 'frontview 306 307' 'sideview 285 325' 'sideview 285 341'; do set -- $a; echo "$*"; python3 tools/perception/px2world.py "$@"; done; ros2 topic echo /joint_states --once | head -25

# openrua op 18
for a in 'frontview 304 315' 'frontview 303 301' 'sideview 256 337' 'sideview 265 323'; do set -- $a; echo "$*"; python3 tools/perception/px2world.py "$@"; done; echo '=== current hand'; ros2 run tf2_ros tf2_echo world panda_hand

# openrua op 19
for a in 'sideview 257 337' 'sideview 285 336' 'frontview 308 314' 'frontview 307 301'; do set -- $a; echo "$*"; python3 tools/perception/px2world.py "$@"; done; echo === wrist; ros2 run tf2_ros tf2_echo world panda_hand
