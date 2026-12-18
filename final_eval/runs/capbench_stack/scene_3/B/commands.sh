#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.yaml' -g '*.json' | head -200

# openrua op 1
cat README.md; cat machine.yaml; cat docs/10-machine.md; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; cat tools/README.md

# openrua op 2
cat machine.yaml; cat docs/40-patterns.md; sed -n '1,240p' tools/skill_runner.py; sed -n '1,240p' tools/README.md; ls -la; ros2 topic list

# openrua op 3
sed -n '1,240p' docs/40-patterns.md; sed -n '1,260p' tools/skill_runner.py; sed -n '1,220p' tools/action/guarded_move.py; sed -n '1,160p' tools/perception/cam_snap.py; test -e require_skill_runner && echo REQUIRE_SKILL_RUNNER || true; ros2 topic echo /joint_states --once

# openrua op 4
python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py frontview /tmp/front.png && python3 tools/perception/cam_snap.py sideview /tmp/side.png

# openrua op 5
rg -n "rgbd_measure|plan.json|ik_fjt|gripper|guards|skill" docs/20-perception.md docs/30-action.md tools/action/guarded_move.py tools/skill_runner.py | head -100; sed -n '1,180p' tools/perception/rgbd_measure.py; sed -n '1,220p' tools/action/guarded_move.py

# openrua op 6
sed -n '1,150p' tools/perception/rgbd_measure.py; sed -n '1,75p' tools/action/guarded_move.py; sed -n '1,90p' docs/30-action.md; sed -n '1,100p' tools/skill_runner.py

# openrua op 7
python3 tools/perception/rgbd_measure.py birdview --color red --name red_cube --json /tmp/red.json --out /tmp/red_overlay.png && python3 tools/perception/rgbd_measure.py birdview --color green --name green_cube --json /tmp/green.json --out /tmp/green_overlay.png && cat /tmp/red.json /tmp/green.json

# openrua op 8
python3 tools/perception/rgbd_measure.py frontview --color red --name red_cube --roi 300 285 345 325 --json /tmp/redfront.json --out /tmp/rf.png; python3 tools/perception/rgbd_measure.py frontview --color green --name green_cube --roi 260 300 310 350 --json /tmp/greenfront.json --out /tmp/gf.png; cat /tmp/redfront.json /tmp/greenfront.json

# openrua op 9
sed -n '1,48p' tools/action/guarded_move.py; rg -n "hand_frame|tcp|quaternion|target" docs/30-action.md tools/action/guarded_move.py tools/lib/robot_client.py | head -60

# openrua op 10
sed -n '140,225p' tools/lib/robot_client.py

# openrua op 11
PYTHONPATH=tools/lib python3 - <<'PY'
from robot_client import RobotClient
c=RobotClient(); print(c.transform('world','panda_hand')); print(c.wrench()); c.close()
PY

# openrua op 13
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: red_approach.json
+{
+  "steps": [
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "world",
+        "position": [-0.03, 0.0, 0.98],
+        "quaternion": [1.0, 0.0, 0.0, 0.0],
+        "group": "panda_arm",
+        "hand_frame": "panda_hand",
+        "tolerance_m": 0.03
+      },
+      "seeds": [[0.0097, 0.2031, 0.0174, -2.6138, -0.0179, 2.9333, -2.3313]],
+      "seconds": 4,
+      "checkpoint_cameras": ["frontview", "sideview"]
+    }
+  ]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py red_approach.json

# openrua op 14
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py frontview /tmp/approach.png

# openrua op 15
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: red_grasp.json
+{
+  "steps": [
+    {"type": "gripper", "position": 0.04, "effort": 30.0},
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "world",
+        "position": [-0.03, 0.0, 0.96],
+        "quaternion": [1.0, 0.0, 0.0, 0.0],
+        "group": "panda_arm",
+        "hand_frame": "panda_hand",
+        "tolerance_m": 0.02
+      },
+      "seeds": [[-1.2452, 1.5094, 1.1892, -2.0745, -1.7056, 1.9338, 1.6276]],
+      "seconds": 3,
+      "checkpoint_cameras": ["frontview", "sideview"]
+    }
+  ]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py red_grasp.json

# openrua op 16
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py sideview /tmp/pregrasp.png

# openrua op 17
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: red_lower.json
+{
+  "steps": [
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "world",
+        "position": [-0.03, 0.0, 0.945],
+        "quaternion": [1.0, 0.0, 0.0, 0.0],
+        "group": "panda_arm",
+        "hand_frame": "panda_hand",
+        "tolerance_m": 0.015
+      },
+      "seeds": [[-1.2296, 1.5333, 1.1557, -2.0482, -1.7354, 1.9554, 1.6282]],
+      "seconds": 2,
+      "checkpoint_cameras": ["sideview", "robot0_eye_in_hand"]
+    }
+  ]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py red_lower.json

# openrua op 18
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: red_close.json
+{
+  "steps": [
+    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.025, "max_gap_m": 0.055, "checkpoint_cameras": ["sideview", "robot0_eye_in_hand"]}
+  ]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py red_close.json

# openrua op 19
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py sideview /tmp/closed.png

# openrua op 20
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: recover_red.json
+{
+  "steps": [
+    {"type": "gripper", "position": 0.04, "effort": 30.0},
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "world",
+        "position": [-0.018, 0.0045, 0.975],
+        "quaternion": [1.0, 0.0, 0.0, 0.0],
+        "group": "panda_arm",
+        "hand_frame": "panda_hand",
+        "tolerance_m": 0.02
+      },
+      "seeds": [[-1.2296, 1.5333, 1.1557, -2.0482, -1.7354, 1.9554, 1.6282]],
+      "seconds": 3,
+      "checkpoint_cameras": ["frontview", "sideview"]
+    }
+  ]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py recover_red.json

# openrua op 21
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: red_grasp_retry.json
+{
+  "steps": [
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "world",
+        "position": [-0.018, 0.0045, 0.955],
+        "quaternion": [1.0, 0.0, 0.0, 0.0],
+        "group": "panda_arm",
+        "hand_frame": "panda_hand",
+        "tolerance_m": 0.02
+      },
+      "seeds": [[-1.2296, 1.5333, 1.1557, -2.0482, -1.7354, 1.9554, 1.6282]],
+      "seconds": 2,
+      "checkpoint_cameras": ["sideview", "robot0_eye_in_hand"]
+    },
+    {"type": "gripper", "position": 0.0, "effort": 30.0, "checkpoint_cameras": ["sideview", "robot0_eye_in_hand"]}
+  ]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py red_grasp_retry.json

# openrua op 22
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py sideview /tmp/retry.png

# openrua op 23
python3 tools/perception/cam_snap.py frontview /tmp/frontretry.png

# openrua op 24
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: red_lower_retry.json
+{
+  "steps": [
+    {"type": "gripper", "position": 0.04, "effort": 30.0},
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "world",
+        "position": [-0.018, 0.0045, 0.94],
+        "quaternion": [1.0, 0.0, 0.0, 0.0],
+        "group": "panda_arm",
+        "hand_frame": "panda_hand",
+        "tolerance_m": 0.015
+      },
+      "seeds": [[-1.1930, 1.5509, 1.1563, -2.0008, -1.7330, 1.9544, 1.6206]],
+      "seconds": 2,
+      "checkpoint_cameras": ["frontview", "sideview"]
+    }
+  ]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py red_lower_retry.json

# openrua op 25
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: red_close_retry.json
+{"steps":[{"type":"gripper","position":0.0,"effort":30.0,"min_gap_m":0.025,"max_gap_m":0.055,"checkpoint_cameras":["frontview","sideview","robot0_eye_in_hand"]}]}
*** End Patch
PATCH
python3 tools/action/guarded_move.py red_close_retry.json

# openrua op 26
cat guarded_move_receipts/receipt.jsonl

# openrua op 27
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: red_lift.json
+{
+  "steps": [
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "world",
+        "position": [-0.018, 0.0045, 1.04],
+        "quaternion": [1.0, 0.0, 0.0, 0.0],
+        "group": "panda_arm",
+        "hand_frame": "panda_hand",
+        "tolerance_m": 0.02
+      },
+      "seeds": [[-1.1930, 1.5509, 1.1563, -2.0008, -1.7330, 1.9544, 1.6206]],
+      "seconds": 3,
+      "checkpoint_cameras": ["frontview", "sideview"]
+    }
+  ]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py red_lift.json

# openrua op 28
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py frontview /tmp/lift.png

# openrua op 29
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: retry_lower.json
+{
+  "steps": [
+    {"type": "gripper", "position": 0.04, "effort": 30.0},
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "world",
+        "position": [-0.018, 0.0045, 0.92],
+        "quaternion": [1.0, 0.0, 0.0, 0.0],
+        "group": "panda_arm",
+        "hand_frame": "panda_hand",
+        "tolerance_m": 0.015
+      },
+      "seeds": [[-1.2528, 1.4511, 1.2997, -2.0952, -1.6019, 1.8650, 1.6160]],
+      "seconds": 2,
+      "checkpoint_cameras": ["frontview", "sideview"]
+    }
+  ]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py retry_lower.json

# openrua op 30
python3 tools/perception/cam_snap.py frontview /tmp/lower.png

# openrua op 31
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: retry_close.json
+{"steps":[{"type":"gripper","position":0.0,"effort":30.0,"min_gap_m":0.025,"max_gap_m":0.055,"checkpoint_cameras":["frontview","sideview"]}]}
*** End Patch
PATCH
python3 tools/action/guarded_move.py retry_close.json

# openrua op 32
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py frontview /tmp/closed2.png

# openrua op 33
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: retry_lift.json
+{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[-0.018,0.0045,1.02],"quaternion":[1.0,0.0,0.0,0.0],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.02},"seeds":[[-1.2528,1.4511,1.2997,-2.0952,-1.6019,1.8650,1.6160]],"seconds":3,"checkpoint_cameras":["frontview","sideview"]}]}
*** End Patch
PATCH
python3 tools/action/guarded_move.py retry_lift.json

# openrua op 34
cat guarded_move_receipts/receipt.jsonl; ls guarded_move_receipts

# openrua op 35
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: carry_to_green.json
+{
+  "steps": [
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "world",
+        "position": [0.138, -0.084, 1.02],
+        "quaternion": [1.0, 0.0, 0.0, 0.0],
+        "group": "panda_arm",
+        "hand_frame": "panda_hand",
+        "tolerance_m": 0.025
+      },
+      "seeds": [[-1.2393, 1.4715, 1.2634, -2.0777, -1.6335, 1.8874, 1.6184]],
+      "seconds": 4,
+      "checkpoint_cameras": ["frontview", "sideview"]
+    }
+  ]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py carry_to_green.json

# openrua op 36
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: carry_waypoint.json
+{
+  "steps": [
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "world",
+        "position": [0.10, -0.045, 1.08],
+        "quaternion": [1.0, 0.0, 0.0, 0.0],
+        "group": "panda_arm",
+        "hand_frame": "panda_hand",
+        "tolerance_m": 0.03
+      },
+      "seeds": [
+        [-1.2393, 1.4715, 1.2634, -2.0777, -1.6335, 1.8874, 1.6184],
+        [-1.1930, 1.5509, 1.1563, -2.0008, -1.7330, 1.9544, 1.6206],
+        [0.0097, 0.2031, 0.0174, -2.6138, -0.0179, 2.9333, -2.3313]
+      ],
+      "seconds": 4,
+      "checkpoint_cameras": ["frontview", "sideview"]
+    }
+  ]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py carry_waypoint.json

# openrua op 37
cat guarded_move_receipts/receipt.jsonl
