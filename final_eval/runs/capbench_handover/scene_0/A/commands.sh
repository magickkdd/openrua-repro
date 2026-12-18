#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200

# openrua op 1
cat README.md && printf '\n--- MACHINE ---\n' && cat machine.yaml && cat docs/10-machine.md && printf '\n--- PERCEPTION ---\n' && cat docs/20-perception.md && printf '\n--- ACTION ---\n' && cat docs/30-action.md && printf '\n--- PATTERNS ---\n' && cat docs/40-patterns.md && printf '\n--- TOOLS ---\n' && cat tools/README.md

# openrua op 2
rg -n 'camera|planning:|objects|hammer|notes:|handover|topic|action' machine.yaml; ros2 topic list; ros2 action list; ros2 topic echo /joint_states --once

# openrua op 3
sed -n '120,180p' machine.yaml; sed -n '1,220p' docs/20-perception.md; sed -n '1,180p' docs/30-action.md; python3 tools/perception/cam_snap.py birdview /tmp/bird.png; python3 tools/perception/cam_snap.py frontview /tmp/front.png; python3 tools/perception/cam_snap.py agentview /tmp/agent.png

# openrua op 4
sed -n '1,240p' tools/perception/px2world.py; sed -n '1,220p' tools/perception/cam_snap.py; sed -n '1,180p' tools/action/ik_move.py; cat docs/20-perception.md | sed -n '70,150p'; sed -n '1,90p' tools/action/gripper_cmd.py

# openrua op 5
python3 - <<'PY'
from PIL import Image
im=Image.open('/tmp/bird.png').convert('RGB').resize((80,40))
for y in range(im.height):
 print(''.join(' .:-=+*#%@'[min(9,(r+g+b)*10//(256*3))] for r,g,b in [im.getpixel((x,y)) for x in range(im.width)]))
PY

# openrua op 6
python3 - <<'PY'
from PIL import Image
im=Image.open('/tmp/front.png').convert('RGB').resize((80,40))
for y in range(im.height):
 s=''
 for x in range(im.width):
  r,g,b=im.getpixel((x,y)); c=' '
  if r>g*1.25 and r>b*1.25 and r>80:c='R'
  elif g>r*1.2 and g>b*1.2 and g>80:c='G'
  elif b>r*1.2 and b>g*1.2 and b>80:c='B'
  elif max(r,g,b)<70:c='#'
  elif min(r,g,b)>160:c='.'
  else:c='+'
  s+=c
 print(s)
PY

# openrua op 7
python3 - <<'PY'
from PIL import Image
import numpy as np
for f in ['/tmp/bird.png','/tmp/front.png','/tmp/agent.png']:
 a=np.array(Image.open(f).convert('RGB')); print(f,a.shape)
 for label,mask in [('red',(a[:,:,0]>120)&(a[:,:,0]>a[:,:,1]*1.35)&(a[:,:,0]>a[:,:,2]*1.35)),('yellow',(a[:,:,0]>120)&(a[:,:,1]>100)&(a[:,:,2]<100))]:
  y,x=np.where(mask)
  if len(x):print(label,len(x),(x.min(),y.min(),x.max(),y.max()),(x.mean(),y.mean()))
PY

# openrua op 8
python3 tools/perception/px2world.py frontview 288 300; python3 tools/perception/px2world.py birdview 344 307; ros2 topic echo /frontview/color/camera_info --once

# openrua op 9
python3 - <<'PY'
from PIL import Image
import numpy as np
for f in ['/tmp/bird.png','/tmp/front.png','/tmp/agent.png']:
 a=np.asarray(Image.open(f).convert('RGB').resize((80,40))).astype(float); print('\n',f)
 for row in a:
  s=''
  for r,g,b in row:
   mx=max(r,g,b); mn=min(r,g,b); d=mx-mn
   if mx<60:c='#'
   elif d<20:c='.'
   else:
    h=(0 if mx==r else 2 if mx==g else 4)+( (g-b if mx==r else b-r if mx==g else r-g)/d); h=(h*60)%360
    c='R' if h<15 or h>345 else 'O' if h<45 else 'Y' if h<70 else 'G' if h<160 else 'C' if h<200 else 'B' if h<260 else 'M'
   s+=c
  print(s)
PY
