#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200

# openrua op 1
cat README.md; cat machine.yaml; cat tools/README.md; cat docs/10-machine.md; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; rg --files

# openrua op 2
cat machine.yaml; sed -n '1,240p' docs/20-perception.md; sed -n '1,220p' tools/perception/cam_snap.py; sed -n '1,200p' tools/perception/px2world.py; sed -n '1,220p' tools/action/ik_move.py; sed -n '1,180p' tools/action/gripper_cmd.py

# openrua op 3
ros2 topic list; printf '\nActions:\n'; ros2 action list; printf '\nManifest remainder:\n'; sed -n '95,260p' machine.yaml; printf '\nTools usage/docs relevant:\n'; sed -n '1,220p' tools/perception/cam_snap.py; sed -n '1,180p' tools/perception/px2world.py; sed -n '1,150p' tools/action/ik_move.py

# openrua op 4
ros2 topic echo /joint_states --once; python3 tools/perception/cam_snap.py birdview /tmp/bird.png --timeout 10; python3 tools/perception/cam_snap.py frontview /tmp/front.png --timeout 10; file /tmp/bird.png /tmp/front.png; ros2 topic info /tf

# openrua op 5
command -v chafa || command -v viu || command -v jp2 || command -v tesseract; sed -n '1,230p' tools/action/fjt_send.py; sed -n '1,160p' tools/perception/cam_snap.py; sed -n '1,200p' docs/30-action.md

# openrua op 6
python3 - <<'PY'
from PIL import Image
for fn in ['/tmp/bird.png','/tmp/front.png']:
 im=Image.open(fn).convert('RGB').resize((80,40))
 print('\n===',fn)
 for y in range(40):
  row=''
  for x in range(80):
   r,g,b=im.getpixel((x,y)); lum=(r*3+g*6+b)//10
   row += ' ' if lum<35 else '.' if lum<70 else ':' if lum<110 else '*' if lum<150 else 'o' if lum<190 else 'O' if lum<225 else '#'
  print(row)
PY

# openrua op 7
python3 - <<'PY'
from PIL import Image
from collections import Counter
for fn in ['/tmp/bird.png','/tmp/front.png']:
 im=Image.open(fn).convert('RGB'); print('\n',fn)
 for box in [(180,180,460,400),(0,0,640,480)]:
  c=Counter(tuple((v//32)*32 for v in im.crop(box).getdata()))
  print(c.most_common(16))
PY
sed -n '1,180p' tools/perception/px2world.py;

# openrua op 8
for p in 'birdview 320 240' 'birdview 320 300' 'birdview 250 260' 'birdview 400 260'; do echo $p; python3 tools/perception/px2world.py $p; done

# openrua op 9
python3 tools/perception/cam_snap.py birdview /tmp/birddepth.png --depth --timeout 10; ls -l /tmp/birddepth*;

# openrua op 10
python3 - <<'PY'
import numpy as np
from PIL import Image
im=np.load('/tmp/birddepth.npy'); print(im.shape, np.nanmin(im),np.nanmax(im));
for y in range(120,381,10):
 print(f'{y:3}', ' '.join(f'{im[y,x]:.2f}' if np.isfinite(im[y,x]) else 'nan' for x in range(100,541,10)))
PY

# openrua op 11
for f in /tmp/bird.png /tmp/front.png; do echo ===$f; convert "$f" -resize 80x40\! -colorspace gray txt:- | awk -F'[(),:]' 'NR>1 {v=$4+0; c=(v<35?" ":v<70?".":v<110?":":v<150?"*":v<190?"o":v<225?"O":"#"); printf "%s",c; if (($2+0)==79) print ""}'; done; ros2 run tf2_ros tf2_echo world left_panda_hand

# openrua op 12
python3 - <<'PY'
from PIL import Image
from collections import Counter
for fn in ['/tmp/bird.png','/tmp/front.png']:
 im=Image.open(fn).convert('RGB'); print('\n',fn)
 for box in [(180,180,460,400),(0,0,640,480)]:
  c=Counter(tuple((v//32)*32 for v in px) for px in im.crop(box).getdata())
  print(c.most_common(12))
PY
ros2 run tf2_ros tf2_echo world birdview_optical_frame
