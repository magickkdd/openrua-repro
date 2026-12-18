#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200

# openrua op 1
cat README.md && printf '\n--- MACHINE ---\n' && cat machine.yaml && printf '\n--- TOOLS ---\n' && cat tools/README.md && printf '\n--- DOCS ---\n' && for f in docs/*.md; do echo "--- $f ---"; cat "$f"; done

# openrua op 2
cat docs/20-perception.md; cat docs/30-action.md; cat tools/README.md; cat tools/perception/cam_snap.py; cat tools/perception/px2world.py

# openrua op 3
grep -n -A100 '^simulation:' machine.yaml; ros2 topic list; ros2 action list; ros2 service list

# openrua op 4
python3 tools/perception/cam_snap.py birdview && python3 tools/perception/cam_snap.py frontview && ros2 topic echo /joint_states --once

# openrua op 5
for p in 'birdview 321 285' 'birdview 296 329' 'frontview 321 302' 'frontview 287 323'; do set -- $p; echo "$*"; python3 tools/perception/px2world.py "$1" "$2" "$3"; done;

# openrua op 6
cat tools/action/ik_move.py; cat tools/action/gripper_cmd.py; sed -n '1,170p' docs/30-action.md

# openrua op 7
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py -0.032 0.004 0.98 -0.009 0.998 0.001 0.058 4 --at tcp

# openrua op 8
python3 tools/action/ik_move.py -0.032 0.004 0.817 -0.009 0.998 0.001 0.058 4 --at tcp && python3 tools/action/gripper_cmd.py closed

# openrua op 9
python3 tools/action/ik_move.py -0.032 0.004 0.99 -0.009 0.998 0.001 0.058 4 --at tcp && python3 tools/perception/cam_snap.py birdview && python3 tools/perception/cam_snap.py frontview

# openrua op 10
python3 - <<'PY'
import cv2,numpy as np
for f in ['birdview.png','frontview.png']:
 im=cv2.imread(f); h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 m=cv2.inRange(h,np.array([0,100,60]),np.array([12,255,255]))|cv2.inRange(h,np.array([168,100,60]),np.array([180,255,255]))
 cs,_=cv2.findContours(m,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE)
 print(f,[(tuple(cv2.boundingRect(c)),round(cv2.contourArea(c),1)) for c in sorted(cs,key=cv2.contourArea,reverse=True)[:5] if cv2.contourArea(c)>10])
PY


# openrua op 11
python3 tools/action/ik_move.py 0.131 -0.089 0.99 -0.009 0.998 0.001 0.058 4 --at tcp && python3 tools/action/ik_move.py 0.131 -0.089 0.873 -0.009 0.998 0.001 0.058 4 --at tcp && python3 tools/action/gripper_cmd.py open

# openrua op 12
python3 tools/action/ik_move.py 0.131 -0.089 1.00 -0.009 0.998 0.001 0.058 4 --at tcp && python3 tools/perception/cam_snap.py birdview && python3 tools/perception/cam_snap.py frontview && python3 tools/perception/cam_snap.py sideview

# openrua op 13
python3 - <<'PY'
import cv2,numpy as np
for f in ['birdview.png','frontview.png','sideview.png']:
 im=cv2.imread(f); h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 masks={'red':cv2.inRange(h,np.array([0,100,60]),np.array([12,255,255]))|cv2.inRange(h,np.array([168,100,60]),np.array([180,255,255])),'green':cv2.inRange(h,np.array([35,60,40]),np.array([90,255,255]))}
 print(f)
 for n,m in masks.items():
  cs,_=cv2.findContours(m,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE)
  print(n,[(tuple(cv2.boundingRect(c)),round(cv2.contourArea(c),1)) for c in sorted(cs,key=cv2.contourArea,reverse=True)[:4] if cv2.contourArea(c)>10])
PY

# openrua op 14
python3 tools/perception/px2world.py frontview 286 307; python3 tools/perception/px2world.py frontview 290 326; python3 tools/perception/px2world.py sideview 230 309; python3 tools/perception/px2world.py sideview 234 327; ros2 topic echo /joint_states --once | tail -18

# openrua op 15
python3 - <<'PY'
import cv2
import numpy as np
for cam in ['birdview','frontview','sideview','agentview']:
 im=cv2.imread(cam+'.png')
 if im is None: continue
 hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 masks={'red':cv2.inRange(hsv,np.array([0,100,60]),np.array([12,255,255]))|cv2.inRange(hsv,np.array([168,100,60]),np.array([180,255,255])), 'green':cv2.inRange(hsv,np.array([35,60,40]),np.array([90,255,255]))}
 print(cam)
 for n,m in masks.items():
  cnt,_=cv2.findContours(m,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE)
  print(n,[(tuple(cv2.boundingRect(c)), round(cv2.contourArea(c),1)) for c in sorted(cnt,key=cv2.contourArea,reverse=True)[:8] if cv2.contourArea(c)>10])
PY
ros2 run tf2_ros tf2_echo world panda_hand
