#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.yaml' -g '*.json' | head -200

# openrua op 1
cat README.md; cat machine.yaml; cat tools/README.md; cat docs/10-machine.md docs/20-perception.md docs/30-action.md docs/40-patterns.md;

# openrua op 2
cat tools/README.md; cat tools/perception/cam_snap.py tools/perception/px2world.py tools/action/ik_move.py tools/action/gripper_cmd.py; cat docs/20-perception.md; cat docs/30-action.md; ros2 topic list; ros2 action list

# openrua op 3
cat machine.yaml

# openrua op 4
python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py frontview /tmp/front.png && python3 tools/perception/cam_snap.py sideview /tmp/side.png && python3 tools/perception/cam_snap.py robot0_robotview /tmp/r0.png && python3 tools/perception/cam_snap.py robot1_robotview /tmp/r1.png && command -v chafa || command -v viu || command -v jp2 || true; python3 tools/perception/cam_snap.py birdview --depth /tmp/birddepth.png

# openrua op 5
python3 - <<'PY'
import cv2
for f in ['/tmp/bird.png','/tmp/front.png','/tmp/side.png']:
 im=cv2.imread(f); im=cv2.resize(im,(96,48))
 print('\n',f)
 for row in im:
  print(''.join(' .:-=+*#%@'[min(9,int(sum(map(int,p))/3/26))] for p in row))
PY
sed -n '1,220p' tools/perception/px2world.py;

# openrua op 6
ros2 topic echo /joint_states --once; ros2 topic echo /tf --once | head -80; python3 - <<'PY'
import cv2
from collections import Counter
for f in ['/tmp/bird.png','/tmp/front.png','/tmp/side.png']:
 im=cv2.imread(f)
 print(f, im.shape, Counter(map(tuple,im.reshape(-1,3))).most_common(12))
PY


# openrua op 7
python3 - <<'PY'
from PIL import Image
for f in ['/tmp/bird.png','/tmp/front.png']:
 im=Image.open(f).resize((80,60))
 print('\n'+f)
 for y in range(0,60,2):
  s=''
  for x in range(80):
   a=im.getpixel((x,y)); b=im.getpixel((x,y+1))
   s+=f'\033[38;2;{a[0]};{a[1]};{a[2]}m\033[48;2;{b[0]};{b[1]};{b[2]}m▀'
  print(s+'\033[0m')
PY

# openrua op 8
python3 - <<'PY'
import cv2
for fn in ['/tmp/bird.png','/tmp/front.png','/tmp/side.png']:
 im=cv2.imread(fn); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 print('\n',fn)
 for name,lo,hi in [('red',(0,80,60),(12,255,255)),('yellow',(15,80,80),(40,255,255)),('blue',(90,80,50),(130,255,255)),('green',(40,60,50),(85,255,255))]:
  m=cv2.inRange(hsv,lo,hi); n,l,stats,c=cv2.connectedComponentsWithStats(m)
  boxes=sorted([tuple(s[:5]) for s in stats[1:] if s[4]>15],key=lambda x:-x[4])[:12]
  print(name,boxes)
PY

# openrua op 9
python3 tools/perception/px2world.py birdview 190 325; python3 tools/perception/px2world.py birdview 191 294; python3 tools/perception/px2world.py frontview 152 310; python3 tools/perception/px2world.py sideview 320 320

# openrua op 10
python3 tools/perception/cam_snap.py birdview --depth; ls -l birdview_depth*

# openrua op 11
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/bird.png'); d=np.load('birdview_depth.npy'); print('depth range',np.nanmin(d),np.nanmax(d));
# compact table scene object pixels by depth gradients, downsample print ranges quantized row clusters
for y in range(0,480,20):
 vals=[]
 for x in range(0,640,10):
  z=d[y:y+20,x:x+10]; vals.append(np.nanmedian(z) if np.isfinite(z).any() else np.nan)
 print(y, ' '.join(' --- ' if not np.isfinite(v) else f'{v:.2f}' for v in vals))
PY
