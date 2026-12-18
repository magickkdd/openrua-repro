#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g '*' | head -200

# openrua op 1
cat README.md && printf '\n--- machine ---\n' && cat machine.yaml && printf '\n--- tools ---\n' && cat tools/README.md && printf '\n--- docs ---\n' && cat docs/10-machine.md docs/20-perception.md docs/30-action.md docs/40-patterns.md

# openrua op 2
cat tools/README.md; cat tools/perception/cam_snap.py; cat tools/perception/px2world.py; cat tools/action/ik_move.py; cat tools/action/gripper_cmd.py; cat docs/20-perception.md

# openrua op 3
rg -n 'camera:|camera_set|name:|notes:|simulation:|tcp|planning:' machine.yaml && ros2 topic list && ros2 action list

# openrua op 4
sed -n '94,140p' machine.yaml; python3 tools/perception/cam_snap.py birdview /tmp/bird.png; python3 tools/perception/cam_snap.py frontview /tmp/front.png; ros2 topic echo /joint_states --once

# openrua op 5
python3 - <<'PY'
import cv2
for f in ['/tmp/bird.png','/tmp/front.png']:
 im=cv2.imread(f); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 for name,mask in [('red',cv2.inRange(hsv,(0,100,70),(12,255,255))|cv2.inRange(hsv,(170,100,70),(179,255,255))),('green',cv2.inRange(hsv,(35,60,50),(90,255,255)))]:
  n,lab,stats,cents=cv2.connectedComponentsWithStats(mask)
  print(f,name,[(list(map(int,stats[i])),list(map(float,cents[i]))) for i in range(1,n) if stats[i,cv2.CC_STAT_AREA]>30])
PY
python3 tools/perception/cam_snap.py birdview --depth /tmp/birddepth.png; python3 tools/perception/cam_snap.py frontview --depth /tmp/frontdepth.png

# openrua op 6
python3 tools/perception/cam_snap.py frontview /tmp/fd.png --depth; python3 tools/perception/cam_snap.py birdview /tmp/bd.png --depth; python3 tools/perception/px2world.py frontview 318 287; python3 tools/perception/px2world.py frontview 290 307; python3 tools/perception/px2world.py birdview 295 298

# openrua op 7
cat tools/action/ik_move.py; sed -n '1,130p' tools/perception/px2world.py; python3 - <<'PY'
import cv2, numpy as np
im=cv2.imread('/tmp/bird.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for lo,hi in [((0,40,30),(20,255,255)),((160,40,30),(179,255,255))]:
 m=cv2.inRange(hsv,lo,hi); n,l,s,c=cv2.connectedComponentsWithStats(m)
 print([(s[i].tolist(),c[i].tolist()) for i in range(1,n) if s[i,4]>15])
PY
ros2 run tf2_ros tf2_echo world panda_hand --once

# openrua op 8
python3 tools/action/ik_move.py -0.1448 -0.0064 0.96 1 0 0 0 4 --at tcp; ros2 topic echo /joint_states --once

# openrua op 9
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py -0.1448 -0.0064 0.81 1 0 0 0 3 --at tcp

# openrua op 10
ros2 topic echo /joint_states --once; python3 tools/perception/cam_snap.py frontview /tmp/front2.png; python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/front2.png');h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for nm,m in [('red',cv2.inRange(h,(0,80,50),(15,255,255))|cv2.inRange(h,(165,80,50),(179,255,255))),('green',cv2.inRange(h,(35,50,40),(95,255,255)))]:
 n,l,s,c=cv2.connectedComponentsWithStats(m); print(nm,[(s[i].tolist(),c[i].tolist()) for i in range(1,n) if s[i,4]>50])
PY

# openrua op 11
ros2 topic echo /joint_states --once

# openrua op 12
python3 tools/action/ik_move.py -0.1448 -0.0064 0.96 1 0 0 0 4 --at tcp

# openrua op 13
rg -n 'servo|TwistStamped|delta_twist' docs/30-action.md

# openrua op 14
sed -n '25,58p' docs/30-action.md

# openrua op 15
python3 tools/action/ik_move.py -0.1448 -0.0064 0.90 1 0 0 0 4 --at tcp

# openrua op 16
python3 tools/action/ik_move.py -0.1448 -0.0064 0.84 1 0 0 0 4 --at tcp

# openrua op 17
python3 tools/action/ik_move.py -0.1448 -0.0064 0.82 1 0 0 0 3 --at tcp; ros2 topic echo /joint_states --once

# openrua op 18
python3 tools/action/gripper_cmd.py closed; python3 tools/perception/cam_snap.py frontview /tmp/grasp.png; python3 tools/perception/px2world.py frontview 318 287

# openrua op 19
python3 tools/action/ik_move.py -0.1448 -0.0064 0.91 1 0 0 0 4 --at tcp; python3 tools/perception/cam_snap.py frontview /tmp/lift.png; ros2 topic echo /joint_states --once

# openrua op 20
python3 - <<'PY'
import cv2
for f in ['/tmp/front2.png','/tmp/grasp.png','/tmp/lift.png']:
 im=cv2.imread(f);h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 print(f)
 for nm,m in [('red',cv2.inRange(h,(0,80,50),(15,255,255))|cv2.inRange(h,(165,80,50),(179,255,255))),('green',cv2.inRange(h,(35,50,40),(95,255,255)))]:
  n,l,s,c=cv2.connectedComponentsWithStats(m); print(nm,[(s[i].tolist(),[round(v,1) for v in c[i]]) for i in range(1,n) if s[i,4]>50])
PY

# openrua op 21
python3 tools/perception/px2world.py frontview 317 260; python3 tools/perception/px2world.py frontview 289 306; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 22
python3 tools/action/ik_move.py 0.0434 -0.0889 0.98 1 0 0 0 4 --at tcp

# openrua op 23
python3 tools/action/ik_move.py 0.0434 -0.0889 0.92 1 0 0 0 4 --at tcp; python3 tools/action/ik_move.py 0.0434 -0.0889 0.878 1 0 0 0 4 --at tcp

# openrua op 24
python3 tools/action/gripper_cmd.py open; python3 tools/action/ik_move.py 0.0434 -0.0889 0.98 1 0 0 0 4 --at tcp; python3 tools/perception/cam_snap.py frontview /tmp/placed.png; python3 tools/perception/cam_snap.py frontview /tmp/place_depth.png --depth

# openrua op 25
python3 - <<'PY'
import cv2, numpy as np
f='/tmp/placed.png';im=cv2.imread(f);h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for nm,m in [('red',cv2.inRange(h,(0,80,50),(15,255,255))|cv2.inRange(h,(165,80,50),(179,255,255))),('green',cv2.inRange(h,(35,50,40),(95,255,255)))]:
 n,l,s,c=cv2.connectedComponentsWithStats(m); print(nm,[(s[i].tolist(),[round(v,1) for v in c[i]]) for i in range(1,n) if s[i,4]>50])
d=np.load('/tmp/place_depth.npy');
for u,v in [(289,306),(289,287),(318,287)]:
 print('depth',u,v,d[v,u])
PY
python3 tools/perception/px2world.py frontview 289 306; python3 tools/perception/px2world.py frontview 289 287; python3 tools/perception/px2world.py frontview 318 287; ros2 topic echo /joint_states --once

# openrua op 26
python3 tools/perception/px2world.py frontview 309 296; python3 tools/perception/px2world.py frontview 289 306

# openrua op 27
python3 tools/action/ik_move.py -0.0656 -0.0336 0.96 1 0 0 0 4 --at tcp; python3 tools/action/ik_move.py -0.0656 -0.0336 0.90 1 0 0 0 4 --at tcp; python3 tools/action/ik_move.py -0.0656 -0.0336 0.84 1 0 0 0 4 --at tcp; python3 tools/action/ik_move.py -0.0656 -0.0336 0.81 1 0 0 0 3 --at tcp

# openrua op 28
python3 tools/action/gripper_cmd.py closed; python3 tools/action/ik_move.py -0.0656 -0.0336 0.91 1 0 0 0 4 --at tcp; python3 tools/perception/cam_snap.py frontview /tmp/lift2.png

# openrua op 29
python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/lift2.png'); h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV);m=cv2.inRange(h,(0,80,50),(15,255,255))|cv2.inRange(h,(165,80,50),(179,255,255));n,l,s,c=cv2.connectedComponentsWithStats(m);print([(s[i].tolist(),c[i].tolist()) for i in range(1,n) if s[i,4]>50])
PY

# openrua op 30
python3 tools/perception/px2world.py frontview 308 266

# openrua op 31
python3 tools/action/ik_move.py 0.0434 -0.0889 1.02 1 0 0 0 4 --at tcp; python3 tools/perception/cam_snap.py frontview /tmp/transit.png; python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/transit.png');h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV);m=cv2.inRange(h,(0,80,50),(15,255,255))|cv2.inRange(h,(165,80,50),(179,255,255));n,l,s,c=cv2.connectedComponentsWithStats(m);print([(s[i].tolist(),c[i].tolist()) for i in range(1,n) if s[i,4]>50])
PY

# openrua op 32
python3 tools/perception/px2world.py frontview 288 240

# openrua op 33
python3 tools/action/ik_move.py 0.0434 -0.0889 0.95 1 0 0 0 4 --at tcp; python3 tools/action/ik_move.py 0.0434 -0.0889 0.89 1 0 0 0 4 --at tcp; python3 tools/action/gripper_cmd.py open

# openrua op 34
python3 tools/action/ik_move.py 0.0434 -0.0889 1.02 1 0 0 0 4 --at tcp; python3 tools/perception/cam_snap.py frontview /tmp/final.png; python3 tools/perception/px2world.py frontview 289 306; python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/final.png');h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for nm,m in [('red',cv2.inRange(h,(0,80,50),(15,255,255))|cv2.inRange(h,(165,80,50),(179,255,255))),('green',cv2.inRange(h,(35,50,40),(95,255,255)))]:
 n,l,s,c=cv2.connectedComponentsWithStats(m); print(nm,[(s[i].tolist(),[round(v,1) for v in c[i]]) for i in range(1,n) if s[i,4]>50])
PY

# openrua op 35
python3 tools/perception/px2world.py frontview 288 294; python3 tools/perception/px2world.py frontview 289 309; python3 tools/action/gripper_cmd.py open
