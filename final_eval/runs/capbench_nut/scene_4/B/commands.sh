#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200; ls -la

# openrua op 1
cat README.md; cat tools/README.md; cat docs/10-machine.md; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; cat machine.yaml

# openrua op 2
cat docs/30-action.md; cat docs/40-patterns.md; cat tools/README.md; ros2 topic list

# openrua op 3
ls -la; sed -n '1,240p' tools/action/guarded_move.py; sed -n '1,260p' tools/skill_runner.py; cat tools/perception/cam_snap.py;

# openrua op 4
python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py frontview /tmp/front.png && python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/hand.png && ros2 topic echo /joint_states --once

# openrua op 5
sed -n '1,240p' tools/perception/rgbd_measure.py; rg -n "plan.json|ik_fjt|rgbd_measure|targets|spec" docs/40-patterns.md docs/20-perception.md tools/README.md; rg -n "camera:|name:|open|group|hand_frame|tolerance_m" machine.yaml

# openrua op 6
cat > /tmp/measure.json <<'EOF'
{"camera":"birdview","min_points":8,"targets":[{"name":"nut","roi":[390,150,450,230]},{"name":"peg","roi":[350,330,395,390]},{"name":"cylinder","roi":[245,335,285,385]}]}
EOF
python3 tools/perception/rgbd_measure.py --spec /tmp/measure.json --out /tmp/measure.png --json /tmp/measure-out.json; cat /tmp/measure-out.json

# openrua op 7
python3 tools/perception/px2world.py birdview 419 190; python3 tools/perception/px2world.py birdview 373 357; python3 tools/perception/px2world.py birdview 419 183; sed -n '75,135p' docs/40-patterns.md; sed -n '1,220p' tools/action/guarded_move.py

# openrua op 8
sed -n '1,220p' tools/lib/robot_client.py;

# openrua op 9
python3 - <<'PY'
import sys,json
sys.path.insert(0,'tools/lib')
from robot_client import RobotClient
c=RobotClient(); c.spin(1)
print('hand',c.transform('world','panda_hand'))
print('wrench',c.wrench())
print('grip',c.gripper())
PY
for p in '408 175' '430 175' '422 205' '373 345' '373 360' '373 370'; do set -- $p; printf "$p "; python3 tools/perception/px2world.py birdview $1 $2; done

# openrua op 10
cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["birdview", "robot0_eye_in_hand"],
  "steps": [
    {
      "type": "ik_fjt",
      "target": {
        "frame_id": "world",
        "position": [-0.10, 0.20, 1.05],
        "quaternion": [1.0, 0.0, 0.0, 0.0],
        "group": "panda_arm",
        "hand_frame": "panda_hand",
        "tolerance_m": 0.03
      },
      "seeds": [[0.0, -1.585, 0.0, -2.645, 0.0, 1.0, 0.785]],
      "seconds": 4.0
    }
  ]
}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 11
cat guarded_move_receipts/receipt.jsonl

# openrua op 12
cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["birdview", "robot0_eye_in_hand"],
  "steps": [{
    "type": "ik_fjt",
    "target": {"frame_id": "world", "position": [-0.10, 0.20, 0.99], "quaternion": [1.0, 0.0, 0.0, 0.0], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.015},
    "seeds": [[-0.073138, 0.501642, 0.410557, -2.337669, -0.532855, 2.754168, 1.576663]],
    "seconds": 3.0
  }]
}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 13
cat guarded_move_receipts/receipt.jsonl; ros2 topic echo /joint_states --once

# openrua op 14
cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["birdview", "robot0_eye_in_hand"],
  "steps": [{
    "type": "ik_fjt",
    "target": {"frame_id": "world", "position": [-0.10, 0.20, 1.02], "quaternion": [1.0, 0.0, 0.0, 0.0], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.015},
    "seeds": [[-0.073136, 0.501635, 0.410554, -2.337673, -0.532846, 2.754158, 1.576650], [0.0, -1.585, 0.0, -2.645, 0.0, 1.0, 0.785]],
    "seconds": 3.0
  }]
}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 15
cat guarded_move_receipts/receipt.jsonl

# openrua op 16
cat > plan.json <<'EOF'
{"checkpoint_cameras":["birdview","robot0_eye_in_hand"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[-0.10,0.20,0.98],"quaternion":[1.0,0.0,0.0,0.0],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.015},"seeds":[[-0.021104,0.580292,0.345084,-2.305879,-0.594457,2.804083,1.624139],[-0.073138,0.501642,0.410557,-2.337669,-0.532855,2.754168,1.576663]],"seconds":3.0}]}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 17
cat > plan.json <<'EOF'
{"checkpoint_cameras":["birdview","robot0_eye_in_hand"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[-0.10,0.20,0.95],"quaternion":[1.0,0.0,0.0,0.0],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.015},"seeds":[[-0.020,0.620,0.315,-2.280,-0.620,2.830,1.650],[-0.021104,0.580292,0.345084,-2.305879,-0.594457,2.804083,1.624139]],"seconds":3.0}]}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 18
cat guarded_move_receipts/receipt.jsonl

# openrua op 19
cat > plan.json <<'EOF'
{"checkpoint_cameras":["birdview","robot0_eye_in_hand"],"steps":[{"type":"gripper","position":0.0,"effort":30.0,"min_gap_m":0.006,"max_gap_m":0.075}]}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 20
cat guarded_move_receipts/receipt.jsonl

# openrua op 21
cat > plan.json <<'EOF'
{"checkpoint_cameras":["birdview","robot0_eye_in_hand"],"steps":[{"type":"release","position":0.04,"effort":30.0}]}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 22
cat > plan.json <<'EOF'
{"checkpoint_cameras":["birdview","robot0_eye_in_hand"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[-0.068,0.202,1.02],"quaternion":[1.0,0.0,0.0,0.0],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.02},"seeds":[[0.083765,0.768944,0.216900,-2.205367,-0.704196,2.908340,1.716906],[-0.021104,0.580292,0.345084,-2.305879,-0.594457,2.804083,1.624139]],"seconds":3.0}]}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 23
cat guarded_move_receipts/receipt.jsonl

# openrua op 24
cat > plan.json <<'EOF'
{"checkpoint_cameras":["birdview","robot0_eye_in_hand"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[-0.068,0.202,0.95],"quaternion":[1.0,0.0,0.0,0.0],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.015},"seeds":[[-0.059325,0.636454,0.379740,-2.201566,-0.597301,2.739084,1.595845]],"seconds":3.0}]}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 25
cat > plan.json <<'EOF'
{"checkpoint_cameras":["birdview","robot0_eye_in_hand"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[-0.068,0.202,0.93],"quaternion":[1.0,0.0,0.0,0.0],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.015},"seeds":[[-0.059325,0.636454,0.379740,-2.201566,-0.597301,2.739084,1.595845]],"seconds":3.0}]}
EOF
python3 tools/action/guarded_move.py plan.json
