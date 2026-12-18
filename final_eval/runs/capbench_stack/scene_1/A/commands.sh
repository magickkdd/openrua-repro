#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g '!node_modules' -g '!vendor' -g '!build' -g '!dist' | head -100; ls -la

# openrua op 1
cat README.md; printf '\n--- machine config ---\n'; cat machine.yaml; printf '\n--- workspace files ---\n'; rg --files docs tools

# openrua op 2
cat docs/10-machine.md docs/20-perception.md docs/30-action.md docs/40-patterns.md tools/README.md; printf '\n--- live graph ---\n'; ros2 topic list; printf '\n--- actions/services ---\n'; ros2 action list; ros2 service list

# openrua op 3
cat docs/30-action.md; cat tools/perception/cam_snap.py tools/perception/px2world.py; ros2 topic echo /joint_states --once

# openrua op 4
python3 tools/perception/cam_snap.py birdview /tmp/bird.png; python3 tools/perception/cam_snap.py frontview /tmp/front.png; python3 tools/perception/cam_snap.py sideview /tmp/side.png

# openrua op 5
python3 tools/perception/px2world.py birdview 330 290; python3 tools/perception/px2world.py birdview 316 306; python3 - <<'PY'
import numpy as np
x=np.load('/tmp/birddepth.npy'); print(x.shape, np.nanmin(x),np.nanmax(x));
for y,xp in [(290,330),(306,316)]: print(x[y-2:y+3,xp-2:xp+3])
PY


# openrua op 6
cat tools/action/ik_move.py; cat tools/action/gripper_cmd.py;

# openrua op 7
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py -0.0134 0.0373 0.95 0.025 0.999 -0.003 0.048 4 --at tcp

# openrua op 8
python3 tools/action/ik_move.py -0.0134 0.0373 0.817 0.025 0.999 -0.003 0.048 4 --at tcp && python3 tools/action/gripper_cmd.py closed; ros2 topic echo /joint_states --once

# openrua op 9
python3 tools/action/ik_move.py -0.0134 0.0373 0.98 0.025 0.999 -0.003 0.048 4 --at tcp && python3 tools/action/ik_move.py 0.0452 -0.0149 0.98 0.025 0.999 -0.003 0.048 4 --at tcp

# openrua op 10
python3 tools/action/ik_move.py 0.0452 -0.0149 0.887 0.025 0.999 -0.003 0.048 4 --at tcp && python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.0452 -0.0149 0.98 0.025 0.999 -0.003 0.048 4 --at tcp

# openrua op 11
python3 tools/perception/cam_snap.py birdview /tmp/verify.png; python3 tools/perception/cam_snap.py birdview /tmp/verify-depth.png --depth; python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/verify.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
red=cv2.inRange(hsv,(0,90,60),(12,255,255))|cv2.inRange(hsv,(168,90,60),(180,255,255))
green=cv2.inRange(hsv,(35,70,40),(90,255,255))
for name,mask in [('red',red),('green',green)]:
 n,l,s,c=cv2.connectedComponentsWithStats(mask)
 print(name, sorted([(int(s[i,cv2.CC_STAT_AREA]),tuple(np.round(c[i],1))) for i in range(1,n) if s[i,cv2.CC_STAT_AREA]>20],reverse=True)[:10])
PY

# openrua op 12
python3 tools/perception/cam_snap.py frontview /tmp/verify-front.png; python3 - <<'PY'
import cv2,numpy as np
for f in ['/tmp/verify.png','/tmp/verify-front.png']:
 im=cv2.imread(f); print(f, im.mean((0,1)), im.reshape(-1,3).min(0), im.reshape(-1,3).max(0))
 hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 for a,b in [((0,50,30),(15,255,255)),((165,50,30),(180,255,255)),((25,40,30),(100,255,255))]:
  m=cv2.inRange(hsv,a,b); print(cv2.countNonZero(m))
PY

# openrua op 13
python3 tools/perception/cam_snap.py sideview /tmp/verify-side.png; python3 - <<'PY'
import cv2,numpy as np
for f in ['/tmp/verify-front.png','/tmp/verify-side.png']:
 im=cv2.imread(f); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); print(f)
 for name,m in [('red',cv2.inRange(hsv,(0,40,30),(18,255,255))|cv2.inRange(hsv,(160,40,30),(180,255,255))),('green',cv2.inRange(hsv,(25,40,30),(100,255,255)))]:
  n,l,s,c=cv2.connectedComponentsWithStats(m); print(name,sorted([(int(s[i,4]),tuple(np.round(c[i],1))) for i in range(1,n) if s[i,4]>3],reverse=True)[:10])
PY

# openrua op 14
python3 tools/perception/px2world.py frontview 314 296; python3 tools/perception/px2world.py frontview 316 313; python3 tools/perception/cam_snap.py frontview /tmp/final-depth.png --depth

# openrua op 15
python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/bird.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for name,mask in [('red',cv2.inRange(hsv,(0,90,60),(12,255,255))|cv2.inRange(hsv,(168,90,60),(180,255,255))),('green',cv2.inRange(hsv,(35,70,40),(90,255,255)))]:
 n,l,stats,c=cv2.connectedComponentsWithStats(mask)
 print(name, sorted([(int(stats[i,cv2.CC_STAT_AREA]),tuple(map(lambda x:round(float(x),1),c[i]))) for i in range(1,n) if stats[i,cv2.CC_STAT_AREA]>20],reverse=True)[:15])
PY
python3 tools/perception/cam_snap.py birdview /tmp/birddepth.png --depth; ros2 run tf2_ros tf2_echo world panda_hand
