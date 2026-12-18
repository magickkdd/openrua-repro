#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200

# openrua op 1
cat README.md && printf '\n--- machine ---\n' && cat machine.yaml && printf '\n--- tools ---\n' && cat tools/README.md && printf '\n--- docs ---\n' && for f in docs/*.md; do echo ===$f; cat "$f"; done

# openrua op 2
ls -la; rg --files; cat tools/action/guarded_move.py; cat tools/perception/cam_snap.py; cat tools/perception/rgbd_measure.py

# openrua op 3
rg -n 'camera|require_skill|world|joint_states|wrench' machine.yaml docs/30-action.md docs/20-perception.md; ros2 topic list; ros2 action list

# openrua op 4
sed -n '115,175p' machine.yaml; sed -n '1,140p' tools/perception/cam_snap.py; sed -n '150,230p' docs/30-action.md; sed -n '1,100p' tools/action/guarded_move.py

# openrua op 5
rg -n 'NAMED_HSV|def measure_target|def main|group|planning' tools/perception/rgbd_measure.py machine.yaml docs/30-action.md; sed -n '1,90p' tools/perception/rgbd_measure.py; sed -n '1,180p' tools/lib/robot_client.py

# openrua op 6
python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py frontview /tmp/front.png && python3 tools/perception/cam_snap.py robot0_robotview /tmp/arm0.png && python3 tools/perception/cam_snap.py robot1_robotview /tmp/arm1.png

# openrua op 7
cat > /tmp/spec.json <<'EOF'
{"camera":"birdview","min_points":8,"targets":[{"name":"red","color":"red"},{"name":"orange","color":"orange"},{"name":"yellow","color":"yellow"},{"name":"green","color":"green"},{"name":"blue","color":"blue"},{"name":"purple","color":"purple"}]}
EOF
python3 tools/perception/rgbd_measure.py --spec /tmp/spec.json --json /tmp/measure.json

# openrua op 8
python3 tools/perception/rgbd_measure.py birdview --color orange --min-points 8 --out /tmp/orange.png; ros2 topic echo /joint_states --once

# openrua op 9
python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/bird.png'); im=cv2.resize(im,(80,40)); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for y in range(40):
 s=''
 for h,sv,v in hsv[y]:
  if sv<35: c='.' if v>90 else ' '
  elif h<10 or h>170: c='R'
  elif h<22: c='O'
  elif h<35: c='Y'
  elif h<85: c='G'
  elif h<100: c='C'
  elif h<130: c='B'
  else: c='P'
  s+=c
 print(s)
PY
python3 tools/lib/robot_client.py --help 2>/dev/null || true
sed -n '130,155p' docs/30-action.md; rg -n 'group|hand:' machine.yaml

# openrua op 10
python3 tools/perception/rgbd_measure.py robot0_robotview --color orange --min-points 5; python3 tools/perception/rgbd_measure.py frontview --color orange --min-points 5; ros2 topic echo /tf --once | head -40

# openrua op 11
ros2 service list | head -60; ros2 topic echo /left_state_broadcaster/external_wrench --once; ros2 run tf2_ros tf2_echo world right_panda_hand

# openrua op 12
ros2 run tf2_ros tf2_echo world left_panda_hand
