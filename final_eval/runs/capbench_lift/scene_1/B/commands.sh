#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' -g '*.txt' -g '*.urdf' -g '*.launch*' | head -200; ls -la

# openrua op 1
cat README.md; cat docs/10-machine.md; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; cat tools/README.md; cat machine.yaml

# openrua op 2
cat tools/README.md; sed -n '1,240p' docs/20-perception.md; sed -n '1,260p' docs/30-action.md; sed -n '1,220p' docs/40-patterns.md

# openrua op 3
test -e require_skill_runner && echo SKILL_ONLY || echo guarded_move_mode; ros2 topic list; ros2 action list; sed -n '1,240p' tools/action/guarded_move.py; sed -n '1,200p' tools/perception/cam_snap.py; sed -n '1,200p' tools/perception/px2world.py;

# openrua op 4
python3 tools/perception/cam_snap.py birdview /tmp/bird.png; python3 tools/perception/cam_snap.py frontview /tmp/front.png; python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/wrist.png;

# openrua op 5
sed -n '1,220p' tools/perception/rgbd_measure.py; sed -n '1,130p' tools/action/guarded_move.py; python3 tools/perception/px2world.py birdview 324 295; ros2 topic echo /joint_states --once

# openrua op 6
python3 tools/perception/rgbd_measure.py birdview --color red --min-points 10 --out /tmp/red_overlay.png --json /tmp/red.json; python3 - <<'PY'
import sys,json
sys.path.insert(0,'tools/lib')
from robot_client import RobotClient
c=RobotClient(); print('hand',c.transform('world','panda_hand')); print('tcp?',c.transform('world','panda_link8')); c.close()
PY
sed -n '1,180p' tools/action/ik_move.py; sed -n '1,180p' tools/lib/robot_client.py

# openrua op 7
python3 - <<'PY'
import sys
sys.path.insert(0,'tools/lib')
from robot_client import RobotClient
c=RobotClient(); c.spin(1); print(c.transform('world','panda_hand')); print(c.transform('world','panda_link8')); print('grip',c.gripper()); c.node.destroy_node()
PY
sed -n '130,280p' tools/action/guarded_move.py;

# openrua op 8
python3 tools/perception/rgbd_measure.py birdview --color red --roi 305 280 340 310 --min-points 10 --out /tmp/cube.png --json /tmp/cube.json; python3 tools/perception/px2world.py birdview 324 294;

# openrua op 9
cat > plan.json <<'JSON'
{
  "checkpoint_cameras": ["birdview", "frontview"],
  "steps": [
    {
      "type": "ik_fjt",
      "target": {"frame_id": "world", "position": [0.0051, 0.0149, 1.115], "quaternion": [0.0156, 0.9991, 0.0023, 0.0399], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.025},
      "seeds": [[0.0319, 0.2157, -0.0098, -2.6419, 0.0185, 2.9374, -2.3206]],
      "seconds": 4.0
    },
    {"type": "gripper", "position": 0.04, "effort": 30.0, "min_gap_m": 0.065},
    {
      "type": "ik_fjt",
      "target": {"frame_id": "world", "position": [0.0051, 0.0149, 0.961], "quaternion": [0.0156, 0.9991, 0.0023, 0.0399], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.02},
      "seeds": [[0.0319, 0.2157, -0.0098, -2.6419, 0.0185, 2.9374, -2.3206]],
      "seconds": 3.0
    },
    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.025, "max_gap_m": 0.055},
    {
      "type": "ik_fjt",
      "target": {"frame_id": "world", "position": [0.0051, 0.0149, 1.111], "quaternion": [0.0156, 0.9991, 0.0023, 0.0399], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.025},
      "seeds": [[0.0319, 0.2157, -0.0098, -2.6419, 0.0185, 2.9374, -2.3206]],
      "seconds": 3.0
    }
  ]
}
JSON
python3 tools/action/guarded_move.py plan.json

# openrua op 10
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py birdview /tmp/after_close.png; python3 tools/perception/cam_snap.py frontview /tmp/after_close_front.png

# openrua op 11
cat > retry_plan.json <<'JSON'
{
  "checkpoint_cameras": ["birdview", "frontview"],
  "steps": [
    {"type": "gripper", "position": 0.04, "effort": 30.0, "min_gap_m": 0.065},
    {"type": "ik_fjt", "target": {"frame_id": "world", "position": [0.0051, 0.0149, 0.946], "quaternion": [0.0156, 0.9991, 0.0023, 0.0399], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.02}, "seeds": [[0.0424, 0.7969, -0.0107, -2.0647, 0.0411, 2.9413, -2.3297]], "seconds": 2.5},
    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.025, "max_gap_m": 0.055}
  ]
}
JSON
python3 tools/action/guarded_move.py retry_plan.json

# openrua op 12
tail -n 1 guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py frontview /tmp/retry.png; python3 tools/perception/cam_snap.py birdview /tmp/retrybird.png

# openrua op 13
cat > retry2_plan.json <<'JSON'
{"checkpoint_cameras":["frontview","birdview"],"steps":[{"type":"gripper","position":0.04,"effort":30.0,"min_gap_m":0.065},{"type":"ik_fjt","target":{"frame_id":"world","position":[0.0051,0.0149,0.916],"quaternion":[0.0156,0.9991,0.0023,0.0399],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.02},"seeds":[[0.0424,0.7969,-0.0107,-2.0647,0.0411,2.9413,-2.3297]],"seconds":2.5},{"type":"gripper","position":0.0,"effort":30.0,"min_gap_m":0.025,"max_gap_m":0.055}]}
JSON
python3 tools/action/guarded_move.py retry2_plan.json

# openrua op 14
cat > retry3_plan.json <<'JSON'
{"checkpoint_cameras":["frontview"],"steps":[{"type":"gripper","position":0.04,"effort":30.0,"min_gap_m":0.065},{"type":"ik_fjt","target":{"frame_id":"world","position":[0.0051,0.0149,0.901],"quaternion":[0.0156,0.9991,0.0023,0.0399],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.02},"seeds":[[0.0424,0.7969,-0.0107,-2.0647,0.0411,2.9413,-2.3297]],"seconds":2.5},{"type":"gripper","position":0.0,"effort":30.0,"min_gap_m":0.025,"max_gap_m":0.055}]}
JSON
python3 tools/action/guarded_move.py retry3_plan.json

# openrua op 15
python3 tools/perception/cam_snap.py frontview /tmp/last.png; tail -n 2 guarded_move_receipts/receipt.jsonl

# openrua op 16
python3 tools/perception/cam_snap.py birdview /tmp/finalbird.png; python3 tools/perception/rgbd_measure.py birdview --color red --roi 180 250 360 400 --min-points 10 --json /tmp/updated.json --out /tmp/updated.png; cat /tmp/updated.json

# openrua op 17
python3 tools/perception/rgbd_measure.py birdview --color red --roi 270 330 295 360 --min-points 10 --json /tmp/cube2.json --out /tmp/cube2.png; python3 tools/perception/px2world.py birdview 280 342;
