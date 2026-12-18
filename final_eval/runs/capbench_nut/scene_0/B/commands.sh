#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200

# openrua op 1
cat README.md && printf '\n--- machine ---\n' && cat machine.yaml && printf '\n--- machine guide ---\n' && cat docs/10-machine.md && printf '\n--- perception guide ---\n' && cat docs/20-perception.md && printf '\n--- action guide ---\n' && cat docs/30-action.md && printf '\n--- patterns ---\n' && cat docs/40-patterns.md && printf '\n--- tools ---\n' && cat tools/README.md

# openrua op 2
cat machine.yaml; printf '\n--- restrictions ---\n'; ls -la; printf '\n--- topics ---\n'; ros2 topic list

# openrua op 3
sed -n '1,240p' docs/30-action.md; sed -n '1,240p' docs/20-perception.md; sed -n '1,240p' tools/action/guarded_move.py;

# openrua op 4
python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py frontview /tmp/front.png && python3 tools/perception/cam_snap.py agentview /tmp/agent.png && ros2 topic echo /joint_states --once

# openrua op 5
python3 tools/perception/px2world.py birdview 423 178; python3 tools/perception/px2world.py birdview 378 360; sed -n '1,180p' tools/action/guarded_move.py;

# openrua op 6
python3 tools/perception/rgbd_measure.py --help; sed -n '1,240p' tools/perception/rgbd_measure.py; sed -n '1,180p' tools/lib/robot_client.py

# openrua op 7
python3 tools/perception/rgbd_measure.py birdview --name nut --roi 390 140 455 225 --min-points 20 --plane-remove-m 0.002 --out /tmp/nut_measure.png; python3 tools/perception/rgbd_measure.py birdview --name peg --roi 355 340 405 380 --min-points 20 --plane-remove-m 0.002 --out /tmp/peg_measure.png; python3 - <<'PY'
import sys
sys.path.insert(0,'tools/lib')
from robot_client import RobotClient
c=RobotClient(); c.spin(1)
print('hand',c.transform('world','panda_hand'))
print('wrench',c.wrench())
c.close()
PY

# openrua op 8
cat docs/40-patterns.md | sed -n '1,180p';

# openrua op 9
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: plan.json
+{
+  "checkpoint_cameras": ["birdview", "agentview"],
+  "steps": [
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "world",
+        "position": [-0.126, 0.208, 1.02],
+        "quaternion": [1.0, 0.0, 0.0, 0.0],
+        "group": "panda_arm",
+        "hand_frame": "panda_hand",
+        "tolerance_m": 0.03
+      },
+      "seeds": [[0.0, -1.585, 0.0, -2.645, 0.0, 1.0, 0.785]],
+      "seconds": 4.0
+    }
+  ]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 10
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py birdview /tmp/bird_after_approach.png; python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/eye.png

# openrua op 11
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-        "position": [-0.126, 0.208, 1.02],
+        "position": [-0.126, 0.208, 0.94],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 12
cat > /tmp/close_step.json <<'EOF'
{
  "checkpoint_cameras": ["birdview", "agentview", "robot0_eye_in_hand"],
  "steps": [{"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.025, "max_gap_m": 0.13}]
}
EOF
cp /tmp/close_step.json plan.json
python3 tools/action/guarded_move.py plan.json

# openrua op 13
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py birdview /tmp/bird_closed.png; python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/eye_closed.png;

# openrua op 14
python3 tools/perception/px2world.py birdview 423 155; python3 tools/perception/px2world.py birdview 423 165; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 15
python3 tools/perception/px2world.py birdview 415 219; python3 tools/perception/px2world.py birdview 414 199; python3 tools/perception/px2world.py birdview 405 203

# openrua op 16
cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["birdview", "agentview"],
  "steps": [{"type": "gripper", "position": 0.04, "effort": 30.0}]
}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 17
cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["birdview", "agentview"],
  "steps": [{
    "type": "ik_fjt",
    "target": {"frame_id":"world", "position":[-0.126,0.208,1.08], "quaternion":[1,0,0,0], "group":"panda_arm", "hand_frame":"panda_hand", "tolerance_m":0.03},
    "seeds": [[-0.978,1.566,1.29,-2.281,-1.754,1.786,2.108]],
    "seconds": 3.0
  }]
}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 18
python3 tools/perception/cam_snap.py birdview /tmp/bird_ret.png && python3 tools/perception/cam_snap.py agentview /tmp/agent_ret.png && cat guarded_move_receipts/receipt.jsonl

# openrua op 19
ros2 topic echo /joint_states --once

# openrua op 20
python3 - <<'PY'
import sys
sys.path.insert(0,'tools/lib')
from robot_client import RobotClient
c=RobotClient(); c.spin(1); print(c.transform('world','panda_hand')); c.close()
PY

# openrua op 21
python3 tools/perception/px2world.py birdview 421 192; python3 tools/perception/px2world.py birdview 421 220;

# openrua op 22
python3 tools/perception/rgbd_measure.py birdview --name nut --roi 390 180 455 255 --min-points 20 --plane-remove-m 0.002 --out /tmp/nut_current.png

# openrua op 23
cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["birdview", "agentview"],
  "steps": [{
    "type": "ik_fjt",
    "target": {"frame_id":"world", "position":[-0.126,0.208,1.04], "quaternion":[0,0,0,1], "group":"panda_arm", "hand_frame":"panda_hand", "tolerance_m":0.03},
    "seeds": [[0.717,0.768,-0.151,-2.255,0.701,2.979,0.698]],
    "seconds": 3.0
  }]
}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 24
cat guarded_move_receipts/receipt.jsonl; python3 - <<'PY'
import sys
sys.path.insert(0,'tools/lib')
from robot_client import RobotClient
c=RobotClient(); c.spin(1); print('tf',c.transform('world','panda_hand')); print('joints',[c.joint(n)['position'] for n in c.manifest_entry('joint_trajectory')['joints']]); c.close()
PY

# openrua op 25
python3 tools/perception/cam_snap.py birdview /tmp/bird_now.png; python3 tools/perception/cam_snap.py agentview /tmp/agent_now.png; ros2 topic echo /joint_states --once | head -35

# openrua op 26
python3 tools/perception/rgbd_measure.py birdview --name nut --roi 390 180 455 250 --z-range 0.82 0.86 --plane-remove-m 0.002 --min-points 30 --out /tmp/nut_top_now.png

# openrua op 27
cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["birdview", "agentview"],
  "steps": [{
    "type": "ik_fjt",
    "target": {"frame_id":"world", "position":[-0.096,0.200,1.04], "quaternion":[1,0,0,0], "group":"panda_arm", "hand_frame":"panda_hand", "tolerance_m":0.03},
    "seeds": [
      [1.201,1.089,-0.709,-2.019,-1.622,3.753,1.340],
      [-0.978,1.566,1.290,-2.281,-1.754,1.786,2.108]
    ],
    "seconds": 5.0
  }]
}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 28
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/eye_handle_approach.png; python3 tools/perception/cam_snap.py birdview /tmp/bird_handle_approach.png

# openrua op 29
cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["birdview", "robot0_eye_in_hand"],
  "steps": [{
    "type": "ik_fjt",
    "target": {"frame_id":"world", "position":[-0.096,0.200,0.95], "quaternion":[1,0,0,0], "group":"panda_arm", "hand_frame":"panda_hand", "tolerance_m":0.02},
    "seeds": [[1.826,1.750,-1.403,-2.228,1.815,1.592,0.366]],
    "seconds": 3.0
  }]
}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 30
python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/eye_lower.png

# openrua op 31
cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["birdview", "agentview", "robot0_eye_in_hand"],
  "steps": [{"type":"gripper", "position":0.0, "effort":30.0, "min_gap_m":0.015, "max_gap_m":0.065}]
}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 32
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py birdview /tmp/bird_close2.png; python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/eye_close2.png

# openrua op 33
ros2 topic echo /joint_states --once | sed -n '1,25p';

# openrua op 34
cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["birdview", "agentview", "robot0_eye_in_hand"],
  "steps": [{
    "type": "ik_fjt",
    "target": {"frame_id":"world", "position":[-0.096,0.200,1.07], "quaternion":[1,0,0,0], "group":"panda_arm", "hand_frame":"panda_hand", "tolerance_m":0.03},
    "seeds": [[1.782,1.763,-1.219,-2.128,1.925,1.758,0.371]],
    "seconds": 4.0
  }]
}
EOF
python3 tools/action/guarded_move.py plan.json
