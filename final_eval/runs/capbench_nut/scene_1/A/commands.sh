#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g '*.md' -g '*.txt' -g '*.py' -g '*.sh' -g '*.json' | head -200

# openrua op 1
cat README.md && printf '\n--- machine ---\n' && cat docs/10-machine.md && printf '\n--- perception ---\n' && cat docs/20-perception.md && printf '\n--- action ---\n' && cat docs/30-action.md && printf '\n--- patterns ---\n' && cat docs/40-patterns.md && printf '\n--- tools readme ---\n' && cat tools/README.md

# openrua op 2
cat machine.yaml; printf '\n--- graph ---\n'; ros2 topic list; printf '\n--- actions ---\n'; ros2 action list; printf '\n--- files ---\n'; rg --files

# openrua op 3
cat docs/20-perception.md; cat docs/30-action.md; ros2 topic echo /joint_states --once

# openrua op 4
python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py birdview --depth

# openrua op 5
python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/bird.png')
im=cv2.resize(im,(80,40))
chars=' .,:;irsXA253hMHGS#9B&@'
for row in im:
 print(''.join(chars[min(23,int(cv2.cvtColor(x.reshape(1,1,3),cv2.COLOR_BGR2GRAY)[0,0]/255*24))] for x in row))
PY


# openrua op 6
python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/bird.png'); im=cv2.resize(im,(100,60)); gray=cv2.cvtColor(im,cv2.COLOR_BGR2GRAY); chars=' .,:;irsXA253hMHGS#9B&@'
for row in gray: print(''.join(chars[min(len(chars)-1,int(v/256*len(chars)))] for v in row))
PY
ros2 topic echo /birdview/color/camera_info --once
