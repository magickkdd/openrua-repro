#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.yaml' -g '*.yml' -g '*.json' | head -200

# openrua op 1
cat README.md && printf '\n--- MACHINE ---\n' && cat docs/10-machine.md && printf '\n--- ACTION ---\n' && cat docs/30-action.md && printf '\n--- PATTERNS ---\n' && cat docs/40-patterns.md && printf '\n--- TOOLS ---\n' && cat tools/README.md && printf '\n--- CONFIG ---\n' && cat machine.yaml

# openrua op 2
cat machine.yaml; cat docs/20-perception.md; sed -n '1,220p' docs/30-action.md; sed -n '1,220p' tools/README.md;

# openrua op 3
cat docs/40-patterns.md; sed -n '1,260p' docs/30-action.md; sed -n '1,260p' tools/action/guarded_move.py; sed -n '1,220p' tools/perception/cam_snap.py;

# openrua op 4
ros2 topic list; echo '--- actions'; ros2 action list; echo '--- joints'; ros2 topic echo /joint_states --once; echo '--- camera entries'; rg -n 'camera|planning|simulation|frames' machine.yaml

# openrua op 5
sed -n '1,230p' docs/20-perception.md; rg -n 'plan|sync_delta|release|guards|checkpoint' docs/30-action.md tools/action/guarded_move.py

# openrua op 6
python3 tools/perception/cam_snap.py agentview /tmp/agent.png && file /tmp/agent.png && (chafa --symbols block /tmp/agent.png 2>/dev/null || viu -w 100 /tmp/agent.png 2>/dev/null || jp2 2>/dev/null)

# openrua op 7
python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 - <<'PY'
import cv2
import numpy as np
im=cv2.imread('/tmp/bird.png')
small=cv2.resize(im,(80,40),interpolation=cv2.INTER_AREA)
# coarse dominant palette and label each pixel by nearest color
p=small.reshape(-1,3).astype(np.float32)
_,lab,cen=cv2.kmeans(p,8,None,(cv2.TERM_CRITERIA_EPS+cv2.TERM_CRITERIA_MAX_ITER,30,0.5),3,cv2.KMEANS_PP_CENTERS)
print('palette BGR',cen.astype(int).tolist())
a=lab.reshape(40,80)
for row in a: print(''.join(' .:-=+*#'[int(x)] for x in row))
PY

# openrua op 8
python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/bird.png'); g=cv2.cvtColor(cv2.resize(im,(100,60)),cv2.COLOR_BGR2GRAY)
chars='@%#*+=-:. '
for row in g: print(''.join(chars[int(v)*len(chars)//256] for v in row))
PY

# openrua op 9
ros2 topic echo /left_state_broadcaster/external_wrench --once; ros2 topic echo /right_state_broadcaster/external_wrench --once; ros2 topic echo /birdview/color/camera_info --once

# openrua op 10
ros2 run tf2_ros tf2_echo world left_panda_hand
