#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && printf '\n-- files --\n' && rg --files -g '!**/.git/**' | head -200 && printf '\n-- dirs --\n' && find . -maxdepth 2 -type d -print | head -100

# openrua op 1
cat README.md; printf '\n-- machine --\n'; cat machine.yaml; printf '\n-- machine docs --\n'; cat docs/10-machine.md; printf '\n-- perception docs --\n'; cat docs/20-perception.md; printf '\n-- action docs --\n'; cat docs/30-action.md; printf '\n-- tools readme --\n'; cat tools/README.md; printf '\n-- patterns --\n'; cat docs/40-patterns.md

# openrua op 2
printf '%s\n' '-- manifest remainder --'; sed -n '1,240p' machine.yaml; printf '%s\n' '-- perception --'; sed -n '1,260p' docs/20-perception.md; printf '%s\n' '-- action --'; sed -n '1,320p' docs/30-action.md; printf '%s\n' '-- live graph --'; ros2 topic list; printf '%s\n' '-- actions --'; ros2 action list

# openrua op 3
sed -n '1,240p' tools/perception/cam_snap.py; sed -n '1,260p' tools/perception/px2world.py; sed -n '1,220p' tools/action/ik_move.py; ros2 topic echo /joint_states --once

# openrua op 4
mkdir -p /tmp/stack_scene; for c in birdview frontview sideview agentview robot0_robotview robot0_eye_in_hand; do python3 tools/perception/cam_snap.py "$c" "/tmp/stack_scene/${c}.png" >/tmp/stack_scene/${c}.log 2>&1 || true; done; cat /tmp/stack_scene/*.log; python3 - <<'PY'
import cv2, glob, numpy as np
for f in glob.glob('/tmp/stack_scene/*.png'):
 im=cv2.imread(f); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 masks={'red':((hsv[:,:,0]<10)|(hsv[:,:,0]>170))&(hsv[:,:,1]>100)&(hsv[:,:,2]>80),'green':(hsv[:,:,0]>35)&(hsv[:,:,0]<85)&(hsv[:,:,1]>70)&(hsv[:,:,2]>50)}
 print('\n',f,im.shape)
 for k,m in masks.items():
  n,lab,stats,cent=cv2.connectedComponentsWithStats(m.astype('uint8'))
  comps=[]
  for i in range(1,n):
   x,y,w,h,a=stats[i]
   if a>30: comps.append((a,tuple(np.round(cent[i],1)),(x,y,w,h)))
  print(k,sorted(comps,reverse=True)[:5])
PY

# openrua op 5
for q in 'robot0_robotview 398 303' 'robot0_robotview 308 193' 'agentview 390 284' 'agentview 309 186' 'frontview 349 312' 'frontview 315 289' 'sideview 264 361' 'sideview 336 338'; do echo "$q ->"; python3 tools/perception/px2world.py $q || true; done

# openrua op 6
set -e
python3 tools/action/gripper_cmd.py open
python3 tools/action/ik_move.py 0.059 0.082 0.900 1 0 0 0 3.0 --at tcp
python3 tools/action/ik_move.py 0.059 0.082 0.818 1 0 0 0 2.0 --at tcp
python3 tools/action/gripper_cmd.py closed
ros2 topic echo /joint_states --once | sed -n '1,45p'

# openrua op 7
python3 tools/perception/cam_snap.py robot0_robotview /tmp/stack_scene/after_grasp.png; python3 tools/perception/cam_snap.py agentview /tmp/stack_scene/after_grasp_agent.png; python3 - <<'PY'
import cv2
for f in ['/tmp/stack_scene/after_grasp.png','/tmp/stack_scene/after_grasp_agent.png']:
 im=cv2.imread(f); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); print(f)
 for k,m in [('red',((hsv[:,:,0]<10)|(hsv[:,:,0]>170))&(hsv[:,:,1]>100)&(hsv[:,:,2]>80)),('green',(hsv[:,:,0]>35)&(hsv[:,:,0]<85)&(hsv[:,:,1]>70)&(hsv[:,:,2]>50))]:
  n,l,s,c=cv2.connectedComponentsWithStats(m.astype('uint8')); print(k,[(int(s[i,4]),tuple(c[i])) for i in range(1,n) if s[i,4]>100])
PY

# openrua op 8
set -e
python3 tools/action/ik_move.py 0.059 0.082 0.950 1 0 0 0 2.5 --at tcp
python3 tools/perception/cam_snap.py robot0_robotview /tmp/stack_scene/lifted.png
python3 tools/perception/cam_snap.py agentview /tmp/stack_scene/lifted_agent.png
ros2 topic echo /joint_states --once | sed -n '1,32p'

# openrua op 9
python3 - <<'PY'
import cv2
for f in ['/tmp/stack_scene/lifted.png','/tmp/stack_scene/lifted_agent.png']:
 im=cv2.imread(f); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=((hsv[:,:,0]<10)|(hsv[:,:,0]>170))&(hsv[:,:,1]>100)&(hsv[:,:,2]>80)
 n,l,s,c=cv2.connectedComponentsWithStats(m.astype('uint8')); print(f,[(int(s[i,4]),tuple(c[i])) for i in range(1,n) if s[i,4]>100])
PY
python3 tools/perception/px2world.py robot0_robotview 398 300; python3 tools/perception/px2world.py agentview 390 294

# openrua op 10
python3 tools/perception/px2world.py robot0_robotview 411 224; python3 tools/perception/px2world.py agentview 400 211

# openrua op 11
set -e
python3 tools/action/ik_move.py -0.107 -0.015 0.930 1 0 0 0 3.0 --at tcp
python3 tools/action/ik_move.py -0.107 -0.015 0.862 1 0 0 0 2.0 --at tcp
python3 tools/action/gripper_cmd.py open
python3 tools/action/ik_move.py -0.107 -0.015 0.980 1 0 0 0 2.0 --at tcp
python3 tools/perception/cam_snap.py robot0_robotview /tmp/stack_scene/final_robot.png
python3 tools/perception/cam_snap.py agentview /tmp/stack_scene/final_agent.png
ros2 topic echo /joint_states --once | sed -n '1,32p'

# openrua op 12
python3 - <<'PY'
import cv2, numpy as np
for f in ['/tmp/stack_scene/final_robot.png','/tmp/stack_scene/final_agent.png']:
 im=cv2.imread(f); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); print(f)
 for k,m in [('red',((hsv[:,:,0]<10)|(hsv[:,:,0]>170))&(hsv[:,:,1]>100)&(hsv[:,:,2]>80)),('green',(hsv[:,:,0]>35)&(hsv[:,:,0]<85)&(hsv[:,:,1]>70)&(hsv[:,:,2]>50))]:
  n,l,s,c=cv2.connectedComponentsWithStats(m.astype('uint8')); print(k,[(int(s[i,4]),tuple(np.round(c[i],1))) for i in range(1,n) if s[i,4]>100])
PY
for q in 'robot0_robotview 306 192' 'robot0_robotview 306 176' 'agentview 307 183' 'agentview 307 166'; do echo "$q ->"; python3 tools/perception/px2world.py $q || true; done
