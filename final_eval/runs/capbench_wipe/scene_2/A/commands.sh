#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g '*' | head -200

# openrua op 1
cat README.md && printf '\n--- MACHINE ---\n' && cat machine.yaml && printf '\n--- DOCS ---\n' && cat docs/10-machine.md docs/20-perception.md docs/30-action.md docs/40-patterns.md && printf '\n--- TOOLS ---\n' && cat tools/README.md

# openrua op 2
ros2 topic list; printf '\n--- joints ---\n'; ros2 topic echo /joint_states --once; printf '\n--- image topics ---\n'; ros2 topic list | rg 'color/image_raw|depth/image_raw'

# openrua op 3
sed -n '1,240p' docs/20-perception.md; sed -n '1,260p' docs/30-action.md; sed -n '1,220p' tools/perception/cam_snap.py; sed -n '1,240p' tools/action/ik_move.py; sed -n '1,200p' tools/action/fjt_send.py

# openrua op 4
python3 tools/perception/cam_snap.py birdview /tmp/bird.png --depth && python3 tools/perception/cam_snap.py frontview /tmp/front.png --depth && file /tmp/bird.png /tmp/front.png

# openrua op 5
python3 tools/perception/cam_snap.py birdview /tmp/bird-color.png; python3 tools/perception/cam_snap.py frontview /tmp/front-color.png; ros2 topic echo /birdview/color/camera_info --once

# openrua op 6
python3 - <<'PY'
from PIL import Image
for f in ['/tmp/bird-color.png','/tmp/front-color.png']:
 im=Image.open(f).convert('RGB').resize((80,40))
 print('\n',f)
 for y in range(40):
  s=''
  for r,g,b in [im.getpixel((x,y)) for x in range(80)]:
   if r>150 and g<110 and b<100: c='B'
   elif r>180 and g>180 and b>180: c=' '
   elif g>r*1.1 and g>b*1.1: c='G'
   elif r>g*1.25 and r>b*1.2: c='R'
   elif max(r,g,b)<60:c='#'
   else:c='.'
   s+=c
  print(s)
PY

# openrua op 7
python3 - <<'PY'
from PIL import Image
from collections import Counter
for f in ['/tmp/bird-color.png','/tmp/front-color.png']:
 im=Image.open(f).convert('RGB')
 print(f,Counter(im.getdata()).most_common(15))
 # pixels brown criteria hue-ish r>g>b, saturated
 pts=[]
 for y in range(im.height):
  for x in range(im.width):
   r,g,b=im.getpixel((x,y))
   if r>g*1.15 and g>b*1.15 and r>45 and g>20 and r<200: pts.append((x,y,r,g,b))
 print('brown',len(pts), (min(p[0] for p in pts),max(p[0] for p in pts),min(p[1] for p in pts),max(p[1] for p in pts)) if pts else None, Counter((p[2],p[3],p[4]) for p in pts).most_common(5))
PY

# openrua op 8
python3 - <<'PY'
import cv2
import numpy as np
for f in ['/tmp/bird-color.png','/tmp/front-color.png']:
 a=cv2.cvtColor(cv2.imread(f),cv2.COLOR_BGR2RGB)
 print('\n',f)
 for lim in [70,90,110,130,160]:
  m=((a[:,:,0].astype(int)-a[:,:,1]>10)&(a[:,:,1].astype(int)-a[:,:,2]>6)&(a[:,:,0]<lim)).astype('uint8')
  n,l,st,cen=cv2.connectedComponentsWithStats(m)
  comps=sorted([tuple(x) for x in st[1:] if x[4]>10],key=lambda x:-x[4])[:8]
  print(lim,comps)
PY

# openrua op 9
python3 tools/perception/px2world.py birdview 353 308; ros2 run tf2_ros tf2_echo world panda_hand --once; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 10
python3 tools/perception/px2world.py birdview 339 291; python3 tools/perception/px2world.py birdview 367 326; sed -n '1,180p' tools/action/ik_move.py;

# openrua op 11
python3 tools/action/ik_move.py 0.046 0.119 1.08 0.013 0.999 -0.002 0.046 4

# openrua op 12
python3 tools/action/ik_move.py 0.046 0.119 1.02 0.013 0.999 -0.002 0.046 3 && ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once && python3 tools/perception/cam_snap.py birdview /tmp/bird-contact.png

# openrua op 13
python3 - <<'PY'
import cv2
import numpy as np
for f in ['/tmp/bird-color.png','/tmp/bird-contact.png']:
 a=cv2.cvtColor(cv2.imread(f),cv2.COLOR_BGR2RGB)
 m=((a[:,:,0].astype(int)-a[:,:,1]>10)&(a[:,:,1].astype(int)-a[:,:,2]>6)&(a[:,:,0]<110)).astype('uint8')
 n,l,st,c=cv2.connectedComponentsWithStats(m)
 print(f, sorted([tuple(x) for x in st[1:] if x[4]>15],key=lambda x:-x[4])[:10])
PY
python3 tools/perception/cam_snap.py birdview /tmp/bird-contact-depth.png --depth

# openrua op 14
python3 tools/action/ik_move.py 0.075 0.119 1.02 0.013 0.999 -0.002 0.046 3 && python3 tools/action/ik_move.py 0.015 0.119 1.02 0.013 0.999 -0.002 0.046 3 && python3 tools/action/ik_move.py 0.015 0.145 1.02 0.013 0.999 -0.002 0.046 2 && python3 tools/action/ik_move.py 0.075 0.145 1.02 0.013 0.999 -0.002 0.046 3

# openrua op 15
python3 tools/action/ik_move.py 0.075 0.145 1.10 0.013 0.999 -0.002 0.046 3 && python3 tools/perception/cam_snap.py birdview /tmp/bird-after.png && python3 tools/perception/cam_snap.py birdview /tmp/bird-after-depth.png --depth && python3 - <<'PY'
import cv2
for f in ['/tmp/bird-color.png','/tmp/bird-after.png']:
 a=cv2.cvtColor(cv2.imread(f),cv2.COLOR_BGR2RGB)
 m=((a[:,:,0].astype(int)-a[:,:,1]>10)&(a[:,:,1].astype(int)-a[:,:,2]>6)&(a[:,:,0]<110)).astype('uint8')
 n,l,st,c=cv2.connectedComponentsWithStats(m)
 comps=sorted([tuple(x) for x in st[1:] if x[4]>15],key=lambda x:-x[4])
 print(f,comps[:10])
PY

# openrua op 16
python3 tools/action/ik_move.py 0.035 0.119 1.02 0.013 0.999 -0.002 0.046 3 && python3 tools/action/ik_move.py 0.065 0.119 1.02 0.013 0.999 -0.002 0.046 2 && python3 tools/action/ik_move.py 0.065 0.145 1.02 0.013 0.999 -0.002 0.046 2 && python3 tools/action/ik_move.py 0.035 0.145 1.02 0.013 0.999 -0.002 0.046 2 && python3 tools/action/ik_move.py 0.075 0.145 1.10 0.013 0.999 -0.002 0.046 3 && python3 tools/perception/cam_snap.py birdview /tmp/bird-final.png && python3 - <<'PY'
import cv2
for f in ['/tmp/bird-color.png','/tmp/bird-final.png']:
 a=cv2.cvtColor(cv2.imread(f),cv2.COLOR_BGR2RGB)
 m=((a[:,:,0].astype(int)-a[:,:,1]>10)&(a[:,:,1].astype(int)-a[:,:,2]>6)&(a[:,:,0]<110)).astype('uint8')
 n,l,st,c=cv2.connectedComponentsWithStats(m)
 print(f,sorted([tuple(x) for x in st[1:] if x[4]>15],key=lambda x:-x[4])[:6])
PY

# openrua op 17
python3 tools/perception/px2world.py birdview 363 303; python3 tools/perception/px2world.py birdview 366 309;

# openrua op 18
python3 tools/action/ik_move.py 0.03 0.16 1.02 0.013 0.999 -0.002 0.046 3 && python3 tools/action/ik_move.py 0.065 0.16 1.02 0.013 0.999 -0.002 0.046 2 && python3 tools/action/ik_move.py 0.075 0.16 1.10 0.013 0.999 -0.002 0.046 3 && python3 tools/perception/cam_snap.py birdview /tmp/bird-verified.png && python3 - <<'PY'
import cv2
f='/tmp/bird-verified.png'; a=cv2.cvtColor(cv2.imread(f),cv2.COLOR_BGR2RGB)
m=((a[:,:,0].astype(int)-a[:,:,1]>10)&(a[:,:,1].astype(int)-a[:,:,2]>6)&(a[:,:,0]<110)).astype('uint8')
n,l,st,c=cv2.connectedComponentsWithStats(m)
print('dark-brown components >15 px:',sorted([tuple(x) for x in st[1:] if x[4]>15],key=lambda x:-x[4])[:10])
PY

# openrua op 19
python3 tools/perception/px2world.py birdview 317 295; python3 tools/perception/px2world.py birdview 300 279;

# openrua op 20
python3 tools/action/ik_move.py -0.015 -0.01 1.02 0.013 0.999 -0.002 0.046 3 && python3 tools/action/ik_move.py 0.015 -0.01 1.02 0.013 0.999 -0.002 0.046 2 && python3 tools/action/ik_move.py 0.015 0.01 1.02 0.013 0.999 -0.002 0.046 2 && python3 tools/action/ik_move.py -0.015 0.01 1.02 0.013 0.999 -0.002 0.046 2 && python3 tools/action/ik_move.py 0.015 0.01 1.10 0.013 0.999 -0.002 0.046 3 && python3 tools/perception/cam_snap.py birdview /tmp/bird-final2.png && python3 - <<'PY'
import cv2
f='/tmp/bird-final2.png'; a=cv2.cvtColor(cv2.imread(f),cv2.COLOR_BGR2RGB)
m=((a[:,:,0].astype(int)-a[:,:,1]>10)&(a[:,:,1].astype(int)-a[:,:,2]>6)&(a[:,:,0]<110)).astype('uint8')
n,l,st,c=cv2.connectedComponentsWithStats(m)
print('dark-brown components >15 px:', sorted([tuple(x) for x in st[1:] if x[4]>15],key=lambda x:-x[4])[:10])
PY

# openrua op 21
python3 tools/action/ik_move.py 0.046 0.119 0.98 0.013 0.999 -0.002 0.046 3 && ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once && python3 tools/perception/cam_snap.py birdview /tmp/bird-lowered.png

# openrua op 22
python3 tools/action/ik_move.py 0.046 0.119 0.94 0.013 0.999 -0.002 0.046 3 && ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once && python3 tools/perception/cam_snap.py birdview /tmp/bird-lowcontact.png

# openrua op 23
python3 tools/action/ik_move.py 0.046 0.119 0.91 0.013 0.999 -0.002 0.046 3 && ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once && python3 tools/perception/cam_snap.py birdview /tmp/bird-contact2.png

# openrua op 24
ros2 topic echo /joint_states --once; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once; python3 tools/perception/cam_snap.py birdview /tmp/bird-safecheck.png

# openrua op 25
python3 tools/action/ik_move.py 0.046 0.119 1.05 0.013 0.999 -0.002 0.046 4

# openrua op 26
python3 tools/perception/cam_snap.py birdview /tmp/bird-retreat.png && python3 - <<'PY'
import cv2
for f in ['/tmp/bird-color.png','/tmp/bird-retreat.png']:
 a=cv2.cvtColor(cv2.imread(f),cv2.COLOR_BGR2RGB)
 m=((a[:,:,0].astype(int)-a[:,:,1]>10)&(a[:,:,1].astype(int)-a[:,:,2]>6)&(a[:,:,0]<110)).astype('uint8')
 n,l,st,c=cv2.connectedComponentsWithStats(m)
 print(f, sorted([tuple(x) for x in st[1:] if x[4]>15],key=lambda x:-x[4])[:8])
PY
ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 27
python3 tools/action/ik_move.py 0.046 0.119 0.94 0.013 0.999 -0.002 0.046 3 && ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 28
python3 tools/action/ik_move.py 0.046 0.119 0.92 0.013 0.999 -0.002 0.046 3 && ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 29
python3 tools/action/ik_move.py 0.046 0.119 0.96 0.013 0.999 -0.002 0.046 3 && ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once && python3 tools/perception/cam_snap.py birdview /tmp/bird-contactcheck.png

# openrua op 30
sed -n '90,220p' machine.yaml; ros2 run tf2_ros tf2_echo world panda_hand -r 0.2

# openrua op 31
ros2 run tf2_ros tf2_echo world panda_hand -r 0.2
