#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200

# openrua op 1
cat README.md; cat docs/10-machine.md; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; cat tools/README.md; cat machine.yaml;

# openrua op 2
cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; sed -n '1,240p' tools/perception/cam_snap.py; sed -n '1,200p' tools/perception/px2world.py; sed -n '1,220p' tools/action/ik_move.py;

# openrua op 3
ros2 topic list; ros2 action list; ros2 topic echo /joint_states --once;

# openrua op 4
python3 tools/perception/cam_snap.py birdview; python3 tools/perception/cam_snap.py frontview; python3 tools/perception/cam_snap.py sideview

# openrua op 5
sed -n '1,120p' tools/perception/cam_snap.py; sed -n '1,160p' tools/perception/px2world.py;

# openrua op 6
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('birdview.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for name,mask in [('red',cv2.inRange(hsv,np.array([0,100,60]),np.array([12,255,255]))|cv2.inRange(hsv,np.array([168,100,60]),np.array([179,255,255]))),('green',cv2.inRange(hsv,np.array([35,70,40]),np.array([90,255,255])))]:
 n,l,st,c=cv2.connectedComponentsWithStats(mask)
 print(name,[(tuple(map(int,c[i])),int(st[i,4]),tuple(map(int,st[i,:4]))) for i in range(1,n) if st[i,4]>20])
PY

# openrua op 7
python3 tools/perception/px2world.py birdview 346 309; python3 tools/perception/px2world.py birdview 301 299; python3 tools/perception/cam_snap.py birdview --depth;

# openrua op 8
rg -n "quaternion|orientation|grasp|top-down|ik_move" docs/30-action.md docs/40-patterns.md; ros2 run tf2_ros tf2_echo world panda_hand --once;

# openrua op 9
python3 tools/action/gripper_cmd.py open; python3 tools/action/ik_move.py 0.0575 0.0970 0.93 0.013 0.999 0.001 0.036 4 --at tcp

# openrua op 10
python3 tools/action/ik_move.py 0.0575 0.0970 0.805 0.013 0.999 0.001 0.036 3 --at tcp

# openrua op 11
python3 tools/action/gripper_cmd.py closed; ros2 topic echo /joint_states --once

# openrua op 12
python3 tools/action/ik_move.py 0.0575 0.0970 0.93 0.013 0.999 0.001 0.036 3 --at tcp; python3 tools/perception/cam_snap.py birdview

# openrua op 13
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('birdview.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for name,mask in [('red',cv2.inRange(hsv,np.array([0,100,60]),np.array([12,255,255]))|cv2.inRange(hsv,np.array([168,100,60]),np.array([179,255,255]))),('green',cv2.inRange(hsv,np.array([35,70,40]),np.array([90,255,255])))]:
 n,l,st,c=cv2.connectedComponentsWithStats(mask)
 print(name,[(tuple(map(int,c[i])),int(st[i,4]),tuple(map(int,st[i,:4]))) for i in range(1,n) if st[i,4]>20])
PY

# openrua op 14
python3 tools/action/ik_move.py 0.0192 -0.0706 0.95 0.013 0.999 0.001 0.036 4 --at tcp; python3 tools/action/ik_move.py 0.0192 -0.0706 0.855 0.013 0.999 0.001 0.036 3 --at tcp

# openrua op 15
python3 tools/action/gripper_cmd.py open; python3 tools/action/ik_move.py 0.0192 -0.0706 0.96 0.013 0.999 0.001 0.036 3 --at tcp; python3 tools/perception/cam_snap.py birdview; python3 tools/perception/cam_snap.py sideview

# openrua op 16
python3 - <<'PY'
import cv2,numpy as np
for f in ['birdview.png','sideview.png']:
 im=cv2.imread(f); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); print(f)
 for name,mask in [('red',cv2.inRange(hsv,np.array([0,100,60]),np.array([12,255,255]))|cv2.inRange(hsv,np.array([168,100,60]),np.array([179,255,255]))),('green',cv2.inRange(hsv,np.array([35,70,40]),np.array([90,255,255])))]:
  n,l,st,c=cv2.connectedComponentsWithStats(mask)
  print(name,[(tuple(map(lambda x:round(float(x),1),c[i])),int(st[i,4]),tuple(map(int,st[i,:4]))) for i in range(1,n) if st[i,4]>20])
PY
ros2 topic echo /joint_states --once | tail -25

# openrua op 17
sed -n '1,140p' docs/40-patterns.md; sed -n '55,125p' docs/30-action.md; ros2 run tf2_ros tf2_echo world panda_hand -t 0
