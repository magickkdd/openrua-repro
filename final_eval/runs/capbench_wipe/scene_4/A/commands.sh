#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' -g '*.txt'

# openrua op 1
cat README.md; cat docs/10-machine.md; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; cat tools/README.md; cat machine.yaml;

# openrua op 2
cat docs/30-action.md; cat docs/20-perception.md; cat docs/40-patterns.md; ros2 topic list;

# openrua op 3
python3 tools/perception/cam_snap.py birdview; python3 tools/perception/cam_snap.py frontview; python3 tools/perception/cam_snap.py robot0_eye_in_hand

# openrua op 4
python3 - <<'PY'
import cv2
for f in ['birdview.png','frontview.png','robot0_eye_in_hand.png','sideview.png','agentview.png']:
 im=cv2.imread(f)
 if im is None: continue
 hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 m=cv2.inRange(hsv,(5,45,20),(30,255,190))
 n,l,stats,c=cv2.connectedComponentsWithStats(m)
 print(f,im.shape,sorted([(int(a[4]),int(a[0]),int(a[1]),int(a[2]),int(a[3])) for a in stats[1:] if a[4]>20],reverse=True)[:12])
PY
ros2 topic echo /joint_states --once

# openrua op 5
python3 - <<'PY'
import cv2
im=cv2.imread('birdview.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for y in range(0,480,12):
 s=''
 for x in range(0,640,8):
  h,sa,v=hsv[y:y+12,x:x+8].reshape(-1,3).mean(0)
  if sa<35:s+=' '
  elif 5<h<30 and v<200:s+='B'
  elif h<10 or h>170:s+='R'
  elif 35<h<90:s+='G'
  elif 90<=h<140:s+='C'
  else:s+='.'
 print(s)
PY


# openrua op 6
python3 - <<'PY'
from PIL import Image
im=Image.open('birdview.png').convert('RGB').resize((80,40))
for y in range(40):
 print(''.join(f'\x1b[48;2;{r};{g};{b}m ' for r,g,b in [im.getpixel((x,y)) for x in range(80)])+'\x1b[0m')
PY

# openrua op 7
python3 tools/perception/px2world.py birdview 440 310; python3 tools/perception/px2world.py birdview 430 300; python3 tools/perception/px2world.py birdview 320 250; ros2 run tf2_ros tf2_echo world panda_hand
