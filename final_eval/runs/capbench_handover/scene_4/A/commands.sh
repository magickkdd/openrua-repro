#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.py' -g '*.sh' -g '*.md' -g '*.yaml' -g '*.json' | head -200

# openrua op 1
cat README.md && printf '\n--- machine ---\n' && cat machine.yaml && printf '\n--- docs ---\n' && for f in docs/*.md tools/README.md; do echo "--- $f"; cat "$f"; done && printf '\n--- scripts ---\n' && for f in tools/action/*.py tools/perception/*.py; do echo "--- $f"; sed -n '1,240p' "$f"; done

# openrua op 2
cat docs/30-action.md docs/20-perception.md docs/40-patterns.md; sed -n '1,240p' tools/README.md; ros2 topic list; ros2 action list

# openrua op 3
rg -n '^(simulation|planning|sensors):|name:|topic:|joint:|tcp|orientation|hammer|collision' machine.yaml; sed -n '1,240p' tools/perception/cam_snap.py; ros2 topic echo /joint_states --once

# openrua op 4
sed -n '90,180p' machine.yaml; python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py frontview /tmp/front.png && python3 tools/perception/cam_snap.py agentview /tmp/agent.png

# openrua op 5
python3 - <<'PY'
import cv2
for fn in ['/tmp/bird.png','/tmp/front.png','/tmp/agent.png']:
 im=cv2.imread(fn)
 print('\n',fn)
 im=cv2.resize(im,(80,40))
 for row in im:
  print(''.join(' .,:;irsXA253hMHGS#9B&@'[min(19,int((int(p[0])+int(p[1])+int(p[2]))/3*20/256))] for p in row))
PY

# openrua op 6
python3 - <<'PY'
import cv2, numpy as np
im=cv2.imread('/tmp/bird.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
# dominant quantized hue/sat regions
for name,mask in [('red',((hsv[:,:,0]<10)|(hsv[:,:,0]>170))&(hsv[:,:,1]>80)),('yellow',(hsv[:,:,0]>15)&(hsv[:,:,0]<40)&(hsv[:,:,1]>80)),('green',(hsv[:,:,0]>40)&(hsv[:,:,0]<85)&(hsv[:,:,1]>80)),('blue',(hsv[:,:,0]>90)&(hsv[:,:,0]<135)&(hsv[:,:,1]>80)),('orange',(hsv[:,:,0]>5)&(hsv[:,:,0]<20)&(hsv[:,:,1]>80))]:
 n,lab,stats,cents=cv2.connectedComponentsWithStats(mask.astype('uint8'))
 print(name,sorted([tuple(s) for s in stats[1:] if s[4]>30],key=lambda s:-s[4])[:12])
PY


# openrua op 7
sed -n '1,220p' tools/action/ik_move.py; python3 tools/perception/px2world.py birdview 193 282; sed -n '1,180p' tools/action/gripper_cmd.py;

# openrua op 8
ros2 service list; ros2 node list; ros2 topic echo /tf --once

# openrua op 9
ros2 param list /robot_bridge; ros2 param dump /robot_bridge
