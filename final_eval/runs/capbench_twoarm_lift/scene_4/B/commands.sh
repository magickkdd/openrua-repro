#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g '*.md' -g '*.py' -g '*.sh' -g '*.yaml' -g '*.json' | head -200

# openrua op 1
cat README.md && printf '\n--- machine ---\n' && cat docs/10-machine.md && printf '\n--- perception ---\n' && cat docs/20-perception.md && printf '\n--- action ---\n' && cat docs/30-action.md && printf '\n--- patterns ---\n' && cat docs/40-patterns.md && printf '\n--- machine.yaml ---\n' && cat machine.yaml && printf '\n--- tool README ---\n' && cat tools/README.md && find .. -name AGENTS.md -print

# openrua op 2
cat machine.yaml; test -e require_skill_runner && echo REQUIRE_SKILL_RUNNER; cat docs/30-action.md

# openrua op 3
sed -n '95,240p' machine.yaml; ros2 topic list; ros2 topic echo /joint_states --once

# openrua op 4
python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py frontview /tmp/front.png

# openrua op 5
cat docs/40-patterns.md; sed -n '1,260p' tools/action/guarded_move.py; sed -n '1,220p' tools/lib/robot_client.py

# openrua op 6
rg -n 'sync_delta|ik_fjt|gripper|schema|orientation|guards' tools/action/guarded_move.py | head -100; cat tools/perception/rgbd_measure.py | head -100; sed -n '1,160p' tools/perception/px2world.py; cat tools/lib/robot_client.py | head -80

# openrua op 7
cat > /tmp/measure.json <<'EOF'
{"camera":"birdview","min_points":20,"targets":[{"name":"pot","color":"red"},{"name":"handle0","color":"green"},{"name":"handle1","color":"blue"}]}
EOF
python3 tools/perception/rgbd_measure.py --spec /tmp/measure.json --out /tmp/measure.png --json /tmp/measure.json.out

# openrua op 8
python3 tools/perception/px2world.py birdview 289 301; python3 tools/perception/px2world.py birdview 350 277; python3 tools/perception/px2world.py birdview 318 290; ros2 action list; sed -n '1,225p' tools/action/guarded_move.py

# openrua op 9
ros2 service list; ros2 node list; ros2 topic info /tf; rg -n 'group|planning_frame|joint_state|joint_trajectory|arm' tools/action/ik_move.py docs/30-action.md

# openrua op 10
for p in '285 274' '292 276' '350 273' '345 280' '305 280' '325 280'; do set -- $p; echo "$p"; python3 tools/perception/px2world.py birdview $1 $2; done; ros2 param list /robot_bridge

# openrua op 11
python3 tools/perception/cam_snap.py robot0_robotview /tmp/r0.png && python3 tools/perception/cam_snap.py robot1_robotview /tmp/r1.png

# openrua op 12
python3 - <<'PY'
import sys,time
sys.path.insert(0,'tools/lib')
from robot_client import RobotClient
c=RobotClient(); c.spin(1)
for f in ['left_panda_hand','right_panda_hand']:
 print(f,c.transform('world',f))
for a in ['left','right']:
 print(a,'wrench',c.wrench(a),'grip',c.gripper(a))
PY

# openrua op 13
cat > /tmp/descend.json <<'EOF'
{"steps":[{"type":"sync_delta","arms":["left","right"],"delta_world":[0,0,-0.10],"max_step_m":0.01,"seconds_per_step":0.35,"frame":"world","guards":{"relative_drift_m":0.025},"checkpoint_cameras":["frontview","robot0_robotview","robot1_robotview"]}]}
EOF
python3 tools/action/guarded_move.py /tmp/descend.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 14
cat /tmp/guarded_move_receipts/receipt.jsonl; python3 - <<'PY'
import sys
sys.path.insert(0,'tools/lib')
from robot_client import RobotClient
c=RobotClient();c.spin(.5)
for f in ['left_panda_hand','right_panda_hand']: print(f,c.transform('world',f))
PY


# openrua op 15
rg -n 'def send_twist|create_publisher|Twist' tools/lib/robot_client.py; sed -n '250,330p' tools/lib/robot_client.py; ros2 topic info /left_servo_node/delta_twist_cmds; ros2 topic echo /left_state_broadcaster/external_wrench --once

# openrua op 16
python3 tools/perception/px2world.py frontview 270 274; python3 tools/perception/px2world.py frontview 340 274; python3 tools/perception/px2world.py frontview 300 290; ros2 run tf2_ros tf2_echo world left_panda_hand
