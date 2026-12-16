#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && printf '\n-- files --\n' && rg --files -g '!*.pyc' -g '!node_modules' | head -200 && printf '\n-- top-level --\n' && ls -la

# openrua op 1
cat README.md; printf '\n-- machine --\n'; cat docs/10-machine.md; printf '\n-- perception --\n'; cat docs/20-perception.md; printf '\n-- action --\n'; cat docs/30-action.md; printf '\n-- patterns --\n'; cat docs/40-patterns.md; printf '\n-- tools README --\n'; cat tools/README.md

# openrua op 2
cat machine.yaml; printf '\n-- live topics --\n'; ros2 topic list; printf '\n-- nodes --\n'; ros2 node list; printf '\n-- actions --\n'; ros2 action list

# openrua op 3
python3 tools/perception/cam_snap.py birdview bird.png --depth && python3 tools/perception/cam_snap.py frontview front.png --depth && python3 tools/perception/cam_snap.py agentview agent.png --depth && ls -lh *.png *.npy

# openrua op 4
for c in birdview frontview agentview; do echo ===$c===; ros2 topic echo /$c/color/camera_info --once | head -35; done; echo ===joints===; ros2 topic echo /joint_states --once; echo ===tf frames sample===; ros2 run tf2_ros tf2_echo world panda_link0 2>/dev/null | head -20

# openrua op 5
python3 - <<'PY'
import cv2, numpy as np
for n in ['bird','front','agent']:
 im=cv2.imread(n+'.png')
 print(n, im.shape, 'colors', im.reshape(-1,3).mean(0), im.reshape(-1,3).min(0), im.reshape(-1,3).max(0))
 hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 # brown/orange likely H 5-25, saturation >50, value <220
 m=cv2.inRange(hsv,(3,45,20),(35,255,240))
 num,lab,stats,cents=cv2.connectedComponentsWithStats(m)
 print(sorted([(int(s[4]),tuple(map(lambda x:round(float(x),1),c)),tuple(s[:4])) for s,c in zip(stats[1:],cents[1:])],reverse=True)[:15])
PY

# openrua op 6
sed -n '1,240p' tools/perception/cam_snap.py; python3 - <<'PY'
from PIL import Image
for n in ['bird','front','agent']:
 im=Image.open(n+'.png'); print(n,im.mode, im.getbbox())
PY

# openrua op 7
python3 - <<'PY'
import cv2, numpy as np
for n in ['bird','front','agent']:
 im=cv2.imread(n+'.png');
 print('\n',n)
 for y,x in [(0,0),(100,100),(240,320),(400,320)]: print((x,y),im[y,x])
 # intensities histogram bins
 g=im[:,:,0]; hist=np.bincount(g.ravel(),minlength=256)
 print('top',sorted(enumerate(hist), key=lambda t:t[1], reverse=True)[:15])
 # ascii downsample
 small=cv2.resize(g,(80,30),interpolation=cv2.INTER_AREA)
 chars=' .:-=+*#%@'
 for row in small: print(''.join(chars[int(v)*len(chars)//256] for v in row))
PY

# openrua op 8
for t in /birdview/color/image_raw /frontview/color/image_raw /agentview/color/image_raw; do echo ===$t===; ros2 topic info $t -v | head -25; done; python3 - <<'PY'
import numpy as np, cv2
for n in ['bird','front','agent']:
 a=np.load(n+'.npy'); print(n,a.shape, np.nanmin(a),np.nanmax(a), 'finite',np.isfinite(a).mean())
 # depth ranges by intensity regions
 im=cv2.imread(n+'.png',0)
 for lo,hi in [(0,30),(30,80),(80,130),(130,180),(180,230),(230,256)]:
  m=(im>=lo)&(im<hi); vals=a[m]; vals=vals[np.isfinite(vals)]
  print((lo,hi),m.sum(), (float(np.median(vals)) if len(vals) else None))
PY

# openrua op 9
for t in /birdview/color/image_raw /frontview/color/image_raw /agentview/color/image_raw; do echo $t; timeout 3 ros2 topic echo $t --once | head -15; done

# openrua op 10
python3 tools/perception/cam_snap.py birdview bird_color.png && python3 tools/perception/cam_snap.py frontview front_color.png && python3 tools/perception/cam_snap.py agentview agent_color.png && python3 tools/perception/cam_snap.py birdview bird_depth.png --depth && python3 tools/perception/cam_snap.py frontview front_depth.png --depth && python3 tools/perception/cam_snap.py agentview agent_depth.png --depth
python3 - <<'PY'
import cv2, numpy as np
for n in ['bird_color','front_color','agent_color']:
 im=cv2.imread(n+'.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 # broad brown orange; inspect connected comps
 for rng in [((0,40,20),(35,255,240)),((5,80,20),(25,255,220)),((0,30,20),(20,255,180))]:
  m=cv2.inRange(hsv,*rng); num,lab,stats,cents=cv2.connectedComponentsWithStats(m)
  comps=sorted([(int(s[4]),tuple(round(float(x),1) for x in c),tuple(int(x) for x in s[:4])) for s,c in zip(stats[1:],cents[1:])],reverse=True)[:10]
  print(n,rng,comps)
 print('mean',im.reshape(-1,3).mean(0))
PY

# openrua op 11
python3 tools/perception/px2world.py birdview 369 300; python3 tools/perception/px2world.py birdview 350 270; python3 tools/perception/px2world.py birdview 390 330; python3 tools/perception/px2world.py frontview 372 282; sed -n '1,260p' tools/perception/px2world.py; sed -n '1,280p' tools/action/ik_move.py

# openrua op 12
ros2 run tf2_ros tf2_echo world panda_hand 2>/dev/null | head -18; ros2 run tf2_ros tf2_echo world panda_link7 2>/dev/null | head -18; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 13
python3 tools/action/ik_move.py 0.018 0.178 1.100 0.047 0.999 0.010 0.021 4.0; ros2 topic echo /joint_states --once | head -25; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 14
python3 tools/action/ik_move.py 0.018 0.178 1.000 0.047 0.999 0.010 0.021 3.0; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once; ros2 run tf2_ros tf2_echo world panda_hand 2>/dev/null | head -10

# openrua op 15
for p in '345 268' '386 268' '345 328' '386 328' '365 300' '405 300' '325 300'; do set -- $p; printf "$p -> "; python3 tools/perception/px2world.py birdview $1 $2; done

# openrua op 16
set -e
Q='0.047 0.999 0.010 0.021'
python3 tools/action/ik_move.py -0.11 0.09 1.00 $Q 2.5
python3 tools/action/ik_move.py 0.13 0.09 1.00 $Q 2.5
python3 tools/action/ik_move.py 0.13 0.13 1.00 $Q 2.5
python3 tools/action/ik_move.py -0.11 0.13 1.00 $Q 2.5
python3 tools/action/ik_move.py -0.11 0.17 1.00 $Q 2.5
python3 tools/action/ik_move.py 0.13 0.17 1.00 $Q 2.5
python3 tools/action/ik_move.py 0.13 0.21 1.00 $Q 2.5
python3 tools/action/ik_move.py -0.11 0.21 1.00 $Q 2.5
python3 tools/action/ik_move.py -0.11 0.25 1.00 $Q 2.5
python3 tools/action/ik_move.py 0.13 0.25 1.00 $Q 2.5
ros2 topic echo /joint_states --once | head -24
ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 17
python3 tools/perception/cam_snap.py birdview verify.png && python3 - <<'PY'
import cv2, numpy as np
im=cv2.imread('verify.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for rng in [((5,80,20),(25,255,220)),((0,40,20),(35,255,240))]:
 m=cv2.inRange(hsv,*rng); n,l,s,c=cv2.connectedComponentsWithStats(m)
 print(rng, sorted([(int(a[4]),tuple(round(float(x),1) for x in b),tuple(map(int,a[:4]))) for a,b in zip(s[1:],c[1:])],reverse=True)[:12])
PY
ros2 run tf2_ros tf2_echo world panda_hand 2>/dev/null | head -10

# openrua op 18
python3 tools/action/ik_move.py 0.02 0.18 0.92 0.047 0.999 0.010 0.021 3.0; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once; python3 tools/perception/cam_snap.py birdview low.png

# openrua op 19
python3 - <<'PY'
import cv2
im=cv2.imread('low.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=cv2.inRange(hsv,(5,80,20),(25,255,220)); n,l,s,c=cv2.connectedComponentsWithStats(m); print(sorted([(int(a[4]),tuple(round(float(x),1) for x in b),tuple(map(int,a[:4]))) for a,b in zip(s[1:],c[1:])],reverse=True)[:5])
PY

# openrua op 20
set -e
Q='0.047 0.999 0.010 0.021'
python3 tools/action/ik_move.py -0.08 0.10 0.92 $Q 2.5
python3 tools/action/ik_move.py 0.12 0.10 0.92 $Q 2.5
python3 tools/action/ik_move.py 0.12 0.14 0.92 $Q 2.5
python3 tools/action/ik_move.py -0.08 0.14 0.92 $Q 2.5
python3 tools/action/ik_move.py -0.08 0.18 0.92 $Q 2.5
python3 tools/action/ik_move.py 0.12 0.18 0.92 $Q 2.5
python3 tools/action/ik_move.py 0.12 0.22 0.92 $Q 2.5
python3 tools/action/ik_move.py -0.08 0.22 0.92 $Q 2.5
python3 tools/action/ik_move.py -0.08 0.26 0.92 $Q 2.5
python3 tools/action/ik_move.py 0.12 0.26 0.92 $Q 2.5
ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once
python3 tools/action/ik_move.py 0.02 0.18 1.10 $Q 3.0
python3 tools/perception/cam_snap.py birdview final.png
python3 - <<'PY'
import cv2
im=cv2.imread('final.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=cv2.inRange(hsv,(5,80,20),(25,255,220)); n,l,s,c=cv2.connectedComponentsWithStats(m); print(sorted([(int(a[4]),tuple(round(float(x),1) for x in b),tuple(map(int,a[:4]))) for a,b in zip(s[1:],c[1:])],reverse=True)[:8])
PY

# openrua op 21
python3 tools/perception/px2world.py birdview 339 307; python3 tools/perception/px2world.py birdview 330 299; python3 tools/perception/px2world.py birdview 348 316

# openrua op 22
set -e
Q='0.047 0.999 0.010 0.021'
python3 tools/action/ik_move.py 0.00 0.03 0.92 $Q 2.5
python3 tools/action/ik_move.py 0.10 0.03 0.92 $Q 2.5
python3 tools/action/ik_move.py 0.10 0.07 0.92 $Q 2.5
python3 tools/action/ik_move.py 0.00 0.07 0.92 $Q 2.5
python3 tools/action/ik_move.py 0.00 0.11 0.92 $Q 2.5
python3 tools/action/ik_move.py 0.10 0.11 0.92 $Q 2.5
python3 tools/action/ik_move.py 0.02 0.18 1.10 $Q 3.0
python3 tools/perception/cam_snap.py birdview done.png
python3 - <<'PY'
import cv2
im=cv2.imread('done.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=cv2.inRange(hsv,(5,80,20),(25,255,220)); n,l,s,c=cv2.connectedComponentsWithStats(m); print(sorted([(int(a[4]),tuple(round(float(x),1) for x in b),tuple(map(int,a[:4]))) for a,b in zip(s[1:],c[1:])],reverse=True)[:10])
PY
