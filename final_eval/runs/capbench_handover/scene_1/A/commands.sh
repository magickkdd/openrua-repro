#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g '*' | head -100;

# openrua op 1
cat README.md; cat machine.yaml; cat docs/10-machine.md; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; cat tools/README.md;

# openrua op 2
ros2 topic list; ros2 action list; ros2 topic echo /joint_states --once; rg -n 'camera|planning_frame|hammer|orientation|quaternion' machine.yaml docs/20-perception.md docs/30-action.md

# openrua op 3
sed -n '62,125p' docs/20-perception.md; sed -n '125,180p' machine.yaml; python3 tools/perception/cam_snap.py birdview /tmp/bird.png; python3 tools/perception/cam_snap.py frontview /tmp/front.png; python3 tools/perception/cam_snap.py sideview /tmp/side.png

# openrua op 4
python3 - <<'PY'
import cv2
for f in ['/tmp/bird.png','/tmp/front.png','/tmp/side.png']:
 im=cv2.imread(f); im=cv2.resize(im,(80,40)); print('\n',f)
 chars=' .:-=+*#%@'
 for row in im:
  print(''.join(chars[int((p.mean()/255)*9)] for p in row))
PY
python3 tools/perception/cam_snap.py robot0_robotview /tmp/left.png; python3 tools/perception/cam_snap.py robot1_robotview /tmp/right.png; python3 tools/perception/cam_snap.py agentview /tmp/agent.png;

# openrua op 5
python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/bird.png')
for y in range(200,390,10):
 print(y,[(x, im[y,x].tolist()) for x in range(0,640,20)])
PY
