#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200

# openrua op 1
cat README.md && printf '\n--- MACHINE ---\n' && cat docs/10-machine.md && printf '\n--- PERCEPTION ---\n' && cat docs/20-perception.md && printf '\n--- ACTION ---\n' && cat docs/30-action.md && printf '\n--- PATTERNS ---\n' && cat docs/40-patterns.md && printf '\n--- TOOLS ---\n' && cat tools/README.md && printf '\n--- CONFIG ---\n' && cat machine.yaml

# openrua op 2
cat machine.yaml; printf '\n--- scripts ---\n'; for f in tools/perception/cam_snap.py tools/perception/px2world.py tools/action/ik_move.py tools/action/gripper_cmd.py tools/action/fjt_send.py; do echo ===$f; sed -n '1,240p' "$f"; done;

# openrua op 3
ros2 topic list; echo '--- actions'; ros2 action list; echo '--- topics brief'; ros2 topic echo /joint_states --once

# openrua op 4
cat tools/README.md; sed -n '1,220p' tools/perception/cam_snap.py; sed -n '1,220p' tools/perception/px2world.py; sed -n '1,240p' tools/action/ik_move.py;

# openrua op 5
python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py frontview /tmp/front.png && python3 tools/perception/cam_snap.py agentview /tmp/agent.png

# openrua op 6
command -v chafa || command -v viu || command -v img2txt; sed -n '1,220p' tools/perception/px2world.py; grep -n -A90 -B5 'camera\|TF\|px2world\|joint' docs/20-perception.md; grep -n -A100 -B5 'IK\|gripper\|trajectory' docs/30-action.md;

# openrua op 7
python3 - <<'PY'
from PIL import Image
im=Image.open('/tmp/bird.png').convert('RGB').resize((80,40))
for y in range(im.height):
 print(''.join('\x1b[48;2;%d;%d;%dm '%tuple(im.getpixel((x,y))) for x in range(im.width))+'\x1b[0m')
PY
