#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' -g '*.toml' | head -200 && ls -la

# openrua op 1
cat README.md && printf '\n--- TOOLS ---\n' && cat tools/README.md && printf '\n--- MACHINE ---\n' && cat docs/10-machine.md && printf '\n--- PERCEPTION ---\n' && cat docs/20-perception.md && printf '\n--- ACTION ---\n' && cat docs/30-action.md && printf '\n--- PATTERNS ---\n' && cat docs/40-patterns.md && printf '\n--- machine yaml ---\n' && cat machine.yaml

# openrua op 2
sed -n '1,240p' machine.yaml; sed -n '1,260p' docs/30-action.md; sed -n '1,260p' docs/40-patterns.md; sed -n '1,220p' docs/20-perception.md; sed -n '1,240p' tools/action/guarded_move.py

# openrua op 3
ros2 topic list; printf '\n--- joints ---\n'; ros2 topic echo /joint_states --once; printf '\n--- cameras ---\n'; python3 - <<'PY'
import yaml
x=yaml.safe_load(open('machine.yaml'))
print(x['frames'])
print(x.get('simulation'))
PY
sed -n '1,220p' tools/README.md; printf '\n--- guarded format ---\n'; rg -n 'plan.json|"type"|sync|skill_runner|guards|checkpoint_cameras' docs tools/action/guarded_move.py tools/skill_runner.py

# openrua op 4
rg -n 'require_skill_runner|camera|planning|hand:' machine.yaml docs/30-action.md docs/40-patterns.md; sed -n '1,140p' docs/30-action.md; sed -n '1,145p' docs/40-patterns.md; sed -n '1,120p' tools/action/guarded_move.py; python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py agentview /tmp/agent.png && python3 tools/perception/cam_snap.py frontview /tmp/front.png

# openrua op 5
ls -la | rg 'require_skill_runner|skill' || true; sed -n '1,130p' docs/40-patterns.md; sed -n '1,100p' tools/skill_runner.py; sed -n '130,230p' docs/30-action.md; cat tools/perception/rgbd_measure.py | head -100; rg -n 'cameras:|name:|group|hand_frame|planning_frame|ik_service' machine.yaml

# openrua op 6
sed -n '100,145p' docs/40-patterns.md; sed -n '1,60p' tools/skill_runner.py; sed -n '250,280p' tools/skill_runner.py; rg -n 'def skill_runner_required|SKILL_RUNNER|require_skill' tools/lib/robot_client.py

# openrua op 7
python3 - <<'PY'
import cv2
for fn in ['/tmp/bird.png','/tmp/agent.png','/tmp/front.png']:
 im=cv2.imread(fn); h,w=im.shape[:2]
 small=cv2.resize(im,(80,40),interpolation=cv2.INTER_AREA)
 hsv=cv2.cvtColor(small,cv2.COLOR_BGR2HSV)
 print('\n',fn)
 for row in range(0,40,2):
  s=''
  for col in range(80):
   b,g,r=small[row,col]; H,S,V=hsv[row,col]
   if V<45: ch=' '
   elif S<35: ch='.' if V<180 else '_'
   elif H<10 or H>=170: ch='R'
   elif H<22: ch='O'
   elif H<35: ch='Y'
   elif H<85: ch='G'
   elif H<100: ch='C'
   elif H<130: ch='B'
   elif H<160: ch='P'
   else: ch='?'
   s+=ch
  print(s)
PY


# openrua op 8
python3 tools/perception/rgbd_measure.py birdview --color red --min-points 10 --out /tmp/red_overlay.png; python3 tools/perception/rgbd_measure.py birdview --color blue --min-points 10 --out /tmp/blue_overlay.png; python3 tools/perception/rgbd_measure.py birdview --color green --min-points 10 --out /tmp/green_overlay.png; python3 tools/perception/rgbd_measure.py frontview --color red --min-points 10 --out /tmp/front_red.png; python3 tools/perception/rgbd_measure.py agentview --color red --min-points 10 --out /tmp/agent_red.png

# openrua op 9
ros2 action list; ros2 service list | rg 'ik|fk|compute' || true; ros2 topic echo /tf --once | head -80; python3 - <<'PY'
from pathlib import Path
print('skill runner marker:',Path('require_skill_runner').exists())
PY
