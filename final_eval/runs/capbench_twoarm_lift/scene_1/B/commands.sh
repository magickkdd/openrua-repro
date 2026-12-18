#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.yaml' -g '*.json' | head -200

# openrua op 1
cat README.md; cat machine.yaml; cat docs/10-machine.md; cat docs/20-perception.md; cat docs/30-action.md; cat tools/README.md

# openrua op 2
cat docs/40-patterns.md; cat docs/30-action.md

# openrua op 3
test -e require_skill_runner && echo REQUIRE_SKILL_RUNNER || echo guarded-direct-allowed; rg -n 'cameras:|planning:|notes:|wrench|simulation:|limits|topic:|frame:' machine.yaml; ros2 topic list; ros2 action list

# openrua op 4
sed -n '120,220p' machine.yaml; sed -n '1,240p' tools/action/guarded_move.py; sed -n '1,180p' tools/perception/rgbd_measure.py

# openrua op 5
python3 tools/perception/cam_snap.py birdview /tmp/bird.png; python3 tools/perception/cam_snap.py frontview /tmp/front.png; ros2 topic echo /joint_states --once

# openrua op 6
python3 tools/perception/rgbd_measure.py birdview --color green --min-points 10 --json /tmp/green.json --out /tmp/green.png; python3 tools/perception/rgbd_measure.py birdview --color blue --min-points 10 --json /tmp/blue.json --out /tmp/blue.png; python3 tools/perception/rgbd_measure.py birdview --color red --min-points 10 --json /tmp/red.json --out /tmp/red.png

# openrua op 7
python3 tools/perception/px2world.py birdview 296 312; python3 tools/perception/px2world.py birdview 358 278; python3 tools/perception/px2world.py robot0_robotview 320 240; python3 tools/perception/cam_snap.py robot0_robotview /tmp/rv0.png; python3 tools/perception/cam_snap.py robot1_robotview /tmp/rv1.png

# openrua op 8
rg -n 'ik_fjt|sync_delta|quaternion|target|group|hand_frame|frame_id' tools/action/guarded_move.py tools/lib/robot_client.py docs/30-action.md

# openrua op 9
sed -n '1,150p' tools/lib/robot_client.py; sed -n '1,120p' tools/action/ik_move.py; cat docs/20-perception.md | head -100

# openrua op 10
python3 - <<'PY'
import sys,time
sys.path.insert(0,'tools/lib')
from robot_client import RobotClient
c=RobotClient()
for _ in range(30):
 c.spin(.1)
for f in ['left_panda_hand','right_panda_hand']:
 print(f,c.transform('world',f))
print('ik service',c._ik_service())
PY

# openrua op 11
python3 tools/perception/px2world.py robot1_robotview 435 254; python3 tools/perception/px2world.py robot0_robotview 368 295; python3 tools/perception/px2world.py frontview 300 300; ros2 topic echo /left_state_broadcaster/external_wrench --once; ros2 topic echo /right_state_broadcaster/external_wrench --once
