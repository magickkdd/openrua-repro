#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g 'README*' -g '*' | head -100

# openrua op 1
cat README.md; cat docs/10-machine.md; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; cat tools/README.md; cat machine.yaml

# openrua op 2
cat tools/README.md; sed -n '1,240p' docs/20-perception.md; sed -n '1,260p' docs/30-action.md; ros2 topic list; ros2 action list

# openrua op 3
python3 tools/perception/cam_snap.py birdview; python3 tools/perception/cam_snap.py frontview; ros2 topic echo /joint_states --once

# openrua op 4
sed -n '1,240p' tools/perception/px2world.py; sed -n '1,260p' tools/action/ik_move.py; sleep 2; ros2 topic echo /joint_states --once

# openrua op 5
python3 - <<'PY'
import cv2
for f in ['birdview.png','frontview.png']:
 im=cv2.imread(f); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 m=cv2.inRange(hsv,(0,100,60),(12,255,255))|cv2.inRange(hsv,(168,100,60),(180,255,255))
 n,l,stats,c=cv2.connectedComponentsWithStats(m)
 print(f, sorted([(int(a),tuple(map(int,b))) for a,b in zip(stats[1:,4],stats[1:,:4])],reverse=True)[:10])
PY

# openrua op 6
python3 tools/perception/px2world.py birdview 319 291

# openrua op 7
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py -0.01 -0.004 0.96 -0.016 1.0 0.007 0.017 4 --at tcp && python3 tools/action/ik_move.py -0.01 -0.004 0.84 -0.016 1.0 0.007 0.017 3 --at tcp && python3 tools/action/gripper_cmd.py closed

# openrua op 8
python3 tools/action/ik_move.py -0.01 -0.004 1.00 -0.016 1.0 0.007 0.017 4 --at tcp; python3 tools/perception/cam_snap.py birdview; python3 tools/action/gripper_cmd.py position --help

# openrua op 9
python3 - <<'PY'
import cv2
im=cv2.imread('birdview.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=cv2.inRange(hsv,(0,100,60),(12,255,255))|cv2.inRange(hsv,(168,100,60),(180,255,255)); n,l,s,c=cv2.connectedComponentsWithStats(m); print(sorted([(int(a),tuple(map(int,b)),tuple(map(float,d))) for a,b,d in zip(s[1:,4],s[1:,:4],c[1:])],reverse=True)[:5])
PY
ros2 topic echo /joint_states --once

# openrua op 10
ros2 run tf2_ros tf2_echo world panda_hand
