#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.yaml' -g '*.json' | head -200

# openrua op 1
cat README.md && printf '\n--- tools ---\n' && cat tools/README.md && printf '\n--- machine ---\n' && cat machine.yaml && printf '\n--- docs ---\n' && for f in docs/*.md; do echo "### $f"; cat "$f"; done

# openrua op 2
cat docs/10-machine.md; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md;

# openrua op 3
rg -n '^(sensors:|  - kind:|  simulation:|  notes:|  planning:|  name:|    name:|  topic:|  port:|  open:|  closed:|  holds_partway:|  effort_honoured:|  cameras:)' machine.yaml; ros2 topic list; ros2 action list

# openrua op 4
sed -n '119,240p' machine.yaml; ros2 topic echo /joint_states --once

# openrua op 5
python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py frontview /tmp/front.png && python3 tools/perception/cam_snap.py agentview /tmp/agent.png

# openrua op 6
python3 - <<'PY'
from PIL import Image
for fn in ['/tmp/bird.png','/tmp/front.png','/tmp/agent.png']:
 im=Image.open(fn).convert('RGB').resize((80,40))
 print('\n',fn)
 for y in range(0,40,2):
  s=''
  for x in range(80):
   r,g,b=im.getpixel((x,y)); v=(r+g+b)//3
   s+=' .:-=+*#%@'[min(9,v//26)]
  print(s)
PY
rg -n 'camera|planning|hand_frame|world|tcp|frames|simulation' tools/perception/px2world.py tools/action/ik_move.py docs/30-action.md

# openrua op 7
python3 - <<'PY'
from PIL import Image
im=Image.open('/tmp/bird.png').convert('RGB')
for y in range(190,330,5):
 print(f'{y:3}',end=' ')
 for x in range(100,540,5):
  r,g,b=im.getpixel((x,y))
  if max(r,g,b)-min(r,g,b)<20: c='.' if sum((r,g,b))>350 else '#'
  elif r>g*1.25 and r>b*1.2:c='R'
  elif g>r*1.2 and g>b*1.15:c='G'
  elif b>r*1.2 and b>g*1.1:c='B'
  elif r>g and g>b:c='Y'
  else:c='+'
  print(c,end='')
 print()
PY
python3 tools/perception/px2world.py birdview 300 250

# openrua op 8
python3 - <<'PY'
from PIL import Image
im=Image.open('/tmp/bird.png').convert('RGB')
for y in range(240,340,3):
 out=[]
 for x in range(180,450,3):
  r,g,b=im.getpixel((x,y))
  if r>130 and r>g*1.35 and r>b*1.2: c='R'
  elif g>100 and g>r*1.2 and g>b*1.1:c='G'
  elif b>100 and b>r*1.2 and b>g*1.1:c='B'
  elif max(r,g,b)<70:c='#'
  elif min(r,g,b)>190:c=' '
  else:c='.'
  out.append(c)
 print(f'{y:3} '+''.join(out))
PY

# openrua op 9
for p in '310 278' '365 278' '285 313' '325 267' '330 294'; do set -- $p; printf "$p "; python3 tools/perception/px2world.py birdview "$1" "$2"; done
ros2 run tf2_ros tf2_echo world right_panda_hand

# openrua op 10
ros2 run tf2_ros tf2_echo world left_panda_hand
