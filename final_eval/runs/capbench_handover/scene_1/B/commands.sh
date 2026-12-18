#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200

# openrua op 1
cat README.md; cat docs/10-machine.md; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; cat tools/README.md; cat machine.yaml

# openrua op 2
sed -n '1,180p' machine.yaml; sed -n '1,260p' docs/20-perception.md; sed -n '1,280p' docs/30-action.md; sed -n '1,260p' docs/40-patterns.md; sed -n '1,240p' tools/README.md;

# openrua op 3
ls -la; rg -n "plan.json|required_skill_runner|guarded_move|orientation|sync_delta|release|gripper" docs/30-action.md docs/40-patterns.md tools/action/guarded_move.py tools/skill_runner.py; ros2 topic list

# openrua op 4
sed -n '1,120p' docs/30-action.md; sed -n '1,130p' docs/40-patterns.md; sed -n '1,240p' tools/action/guarded_move.py; sed -n '1,220p' tools/perception/rgbd_measure.py

# openrua op 5
python3 tools/perception/cam_snap.py birdview /tmp/bird.png; python3 tools/perception/cam_snap.py frontview /tmp/front.png; python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/eye0.png

# openrua op 6
python3 tools/perception/px2world.py birdview 193 270; python3 tools/perception/px2world.py frontview 190 299; rg -n "planning_frame|group:|ik_fjt|quaternion|guarded_move" machine.yaml docs/30-action.md tools/action/guarded_move.py; sed -n '1,110p' tools/action/guarded_move.py; sed -n '1,160p' tools/perception/px2world.py

# openrua op 7
ros2 action list; ros2 service list; ros2 param list | head -100; sed -n '145,205p' docs/30-action.md; sed -n '1,130p' tools/action/ik_move.py;

# openrua op 8
python3 - <<'PY'
import sys
sys.path.insert(0,'tools/lib')
from robot_client import RobotClient
c=RobotClient()
for arm in ['left','right']:
 print(arm, c.hand_pose(arm) if hasattr(c,'hand_pose') else 'no')
print([x for x in dir(c) if 'pose' in x or 'tf' in x or 'joint' in x])
PY


# openrua op 9
rg -n "def tf|def sync|def twist|def gripper|def spin|group|planning" tools/lib/robot_client.py machine.yaml | tail -50; sed -n '1,190p' tools/lib/robot_client.py; sed -n '80,165p' tools/action/guarded_move.py

# openrua op 10
sed -n '185,285p' tools/lib/robot_client.py; sed -n '1,150p' docs/40-patterns.md;

# openrua op 11
python3 - <<'PY'
import sys
sys.path.insert(0,'tools/lib')
from robot_client import RobotClient
c=RobotClient(); c.spin(1)
for f in ['left_panda_hand','right_panda_hand']:
 print(f,c.transform('world',f))
print('joints', c.state['joint'])
print('ik service',c._ik_service(),c._ik.service_is_ready())
PY
