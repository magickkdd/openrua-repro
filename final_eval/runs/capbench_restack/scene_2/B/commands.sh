#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200

# openrua op 1
cat README.md && printf '\n--- machine ---\n' && cat machine.yaml && printf '\n--- docs ---\n' && cat docs/10-machine.md docs/20-perception.md docs/30-action.md docs/40-patterns.md && printf '\n--- tools ---\n' && cat tools/README.md

# openrua op 2
ls -la && rg -n "^(simulation:|cameras:|  [a-zA-Z0-9_-]+:|safety:|.*guard|.*speed|.*force)|tcp_offset|camera" machine.yaml docs/30-action.md docs/20-perception.md tools/README.md

# openrua op 3
ros2 topic list && printf '\n--- joints ---\n' && ros2 topic echo /joint_states --once && printf '\n--- cameras ---\n' && ros2 topic list | rg 'color/image_raw|depth/image_raw' && sed -n '1,240p' tools/action/guarded_move.py && sed -n '1,100p' docs/30-action.md

# openrua op 4
sed -n '94,145p' machine.yaml && python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py frontview /tmp/front.png && python3 tools/perception/cam_snap.py agentview /tmp/agent.png

# openrua op 5
sed -n '1,260p' tools/perception/rgbd_measure.py && sed -n '1,180p' tools/perception/px2world.py && sed -n '1,200p' tools/lib/robot_client.py

# openrua op 6
python3 tools/perception/rgbd_measure.py birdview --color red --min-points 20 --json /tmp/red.json --out /tmp/red_overlay.png && python3 tools/perception/rgbd_measure.py birdview --color green --min-points 20 --json /tmp/green.json --out /tmp/green_overlay.png && cat /tmp/red.json /tmp/green.json && python3 tools/perception/cam_snap.py sideview /tmp/side.png

# openrua op 7
python3 tools/perception/rgbd_measure.py frontview --color red --roi 250 250 370 330 --min-points 5 --json /tmp/rf.json --out /tmp/rf.png && python3 tools/perception/rgbd_measure.py frontview --color green --roi 250 250 370 330 --min-points 5 --json /tmp/gf.json --out /tmp/gf.png && cat /tmp/rf.json /tmp/gf.json

# openrua op 8
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: plan.json
+{
+  "steps": [
+    {"type": "gripper", "position": 0.04, "effort": 30.0}
+  ]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl

# openrua op 9
ros2 topic echo /joint_states --once

# openrua op 10
sed -n '42,100p' tools/action/guarded_move.py

# openrua op 11
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-  "steps": [
-    {"type": "gripper", "position": 0.04, "effort": 30.0}
-  ]
+  "steps": [
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "",
+        "position": [-0.11, -0.044, 0.995],
+        "quaternion": [0.004, 1.0, 0.001, 0.014],
+        "group": "panda_arm",
+        "tolerance_m": 0.02,
+        "hand_frame": "panda_hand"
+      },
+      "seeds": [[-0.00996, 0.23944, 0.01732, -2.67214, -0.00896, 2.93166, -2.33230]],
+      "seconds": 4.0
+    }
+  ]
 }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl

# openrua op 12
python3 tools/perception/cam_snap.py frontview /tmp/front2.png && python3 tools/perception/cam_snap.py agentview /tmp/agent2.png

# openrua op 13
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-        "position": [-0.11, -0.044, 0.995],
+        "position": [-0.11, -0.044, 0.963],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl

# openrua op 14
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-  "steps": [
-    {
-      "type": "ik_fjt",
-      "target": {
-        "frame_id": "",
-        "position": [-0.11, -0.044, 0.963],
-        "quaternion": [0.004, 1.0, 0.001, 0.014],
-        "group": "panda_arm",
-        "tolerance_m": 0.02,
-        "hand_frame": "panda_hand"
-      },
-      "seeds": [[-0.00996, 0.23944, 0.01732, -2.67214, -0.00896, 2.93166, -2.33230]],
-      "seconds": 4.0
-    }
-  ]
+  "steps": [
+    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.025, "max_gap_m": 0.052}
+  ]
 }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl

# openrua op 15
python3 tools/perception/cam_snap.py agentview /tmp/agent3.png && python3 tools/perception/cam_snap.py sideview /tmp/side3.png && ros2 topic echo /joint_states --once

# openrua op 16
python3 tools/perception/rgbd_measure.py agentview --color red --roi 230 165 290 230 --min-points 10 --json /tmp/red_now.json --out /tmp/red_now.png && python3 tools/perception/rgbd_measure.py agentview --color green --roi 195 165 250 230 --min-points 10 --json /tmp/green_now.json --out /tmp/green_now.png && cat /tmp/red_now.json /tmp/green_now.json

# openrua op 17
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-  "steps": [
-    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.025, "max_gap_m": 0.052}
-  ]
+  "steps": [
+    {"type": "gripper", "position": 0.04, "effort": 30.0}
+  ]
 }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl

# openrua op 18
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-  "steps": [
-    {"type": "gripper", "position": 0.04, "effort": 30.0}
-  ]
+  "steps": [
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "",
+        "position": [-0.113, -0.084, 0.98],
+        "quaternion": [0.004, 1.0, 0.001, 0.014],
+        "group": "panda_arm",
+        "tolerance_m": 0.02,
+        "hand_frame": "panda_hand"
+      },
+      "seeds": [[-0.1028, 0.6514, 0.0075, -2.4337, 0.0108, 3.1128, -2.4312]],
+      "seconds": 4.0
+    }
+  ]
 }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl

# openrua op 19
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-        "position": [-0.113, -0.084, 0.98],
+        "position": [-0.113, -0.084, 0.924],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl

# openrua op 20
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-  "steps": [
-    {
-      "type": "ik_fjt",
-      "target": {
-        "frame_id": "",
-        "position": [-0.113, -0.084, 0.924],
-        "quaternion": [0.004, 1.0, 0.001, 0.014],
-        "group": "panda_arm",
-        "tolerance_m": 0.02,
-        "hand_frame": "panda_hand"
-      },
-      "seeds": [[-0.1028, 0.6514, 0.0075, -2.4337, 0.0108, 3.1128, -2.4312]],
-      "seconds": 4.0
-    }
-  ]
+  "steps": [
+    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.025, "max_gap_m": 0.052}
+  ]
 }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl && python3 tools/perception/cam_snap.py sideview /tmp/side4.png && python3 tools/perception/cam_snap.py agentview /tmp/agent4.png

# openrua op 21
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-  "steps": [
-    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.025, "max_gap_m": 0.052}
-  ]
+  "steps": [
+    {"type": "release", "position": 0.04, "effort": 30.0}
+  ]
 }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl && python3 tools/perception/cam_snap.py agentview /tmp/agent5.png && python3 tools/perception/rgbd_measure.py agentview --color red --roi 180 160 310 250 --min-points 10 --json /tmp/red5.json --out /tmp/red5.png && cat /tmp/red5.json

# openrua op 22
rg -n "tcp_offset|approach axis|hand ->|finger" docs tools

# openrua op 23
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-  "steps": [
-    {"type": "release", "position": 0.04, "effort": 30.0}
-  ]
+  "steps": [
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "",
+        "position": [-0.113, -0.084, 1.0],
+        "quaternion": [0.004, 1.0, 0.001, 0.014],
+        "group": "panda_arm",
+        "tolerance_m": 0.02,
+        "hand_frame": "panda_hand"
+      },
+      "seeds": [[-2.8902, -0.8318, 2.8973, -2.2315, 1.2275, 2.9512, 2.8034]],
+      "seconds": 4.0
+    }
+  ]
 }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl

# openrua op 24
python3 tools/perception/cam_snap.py birdview /tmp/bird5.png && python3 tools/perception/rgbd_measure.py birdview --color red --roi 240 170 360 300 --min-points 10 --json /tmp/rbird.json --out /tmp/rbird.png && python3 tools/perception/rgbd_measure.py birdview --color green --roi 190 170 290 300 --min-points 10 --json /tmp/gbird.json --out /tmp/gbird.png && cat /tmp/rbird.json /tmp/gbird.json

# openrua op 25
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-        "position": [-0.113, -0.084, 1.0],
+        "position": [-0.068, -0.106, 0.98],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl

# openrua op 26
python3 tools/perception/cam_snap.py agentview /tmp/agent6.png

# openrua op 27
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-        "position": [-0.068, -0.106, 0.98],
+        "position": [-0.068, -0.106, 0.91],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl && python3 tools/perception/cam_snap.py agentview /tmp/agent7.png

# openrua op 28
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-  "steps": [
-    {
-      "type": "ik_fjt",
-      "target": {
-        "frame_id": "",
-        "position": [-0.068, -0.106, 0.91],
-        "quaternion": [0.004, 1.0, 0.001, 0.014],
-        "group": "panda_arm",
-        "tolerance_m": 0.02,
-        "hand_frame": "panda_hand"
-      },
-      "seeds": [[-2.5737, -0.8459, 2.5033, -2.1836, 1.2071, 2.6456, 2.8973]],
-      "seconds": 4.0
-    }
-  ]
+  "steps": [
+    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.025, "max_gap_m": 0.052}
+  ]
 }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl && python3 tools/perception/cam_snap.py agentview /tmp/agent8.png

# openrua op 29
cat plan.json

# openrua op 30
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-  "steps": [
-    {
-      "type": "ik_fjt",
-      "target": {
-        "frame_id": "",
-        "position": [-0.068, -0.106, 0.91],
-        "quaternion": [0.004, 1.0, 0.001, 0.014],
-        "group": "panda_arm",
-        "tolerance_m": 0.02,
-        "hand_frame": "panda_hand"
-      },
-      "seeds": [[-2.8902, -0.8318, 2.8973, -2.2315, 1.2275, 2.9512, 2.8034]],
-      "seconds": 4.0
-    }
-  ]
+  "steps": [
+    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.025, "max_gap_m": 0.052}
+  ]
 }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl && python3 tools/perception/cam_snap.py agentview /tmp/agent9.png

# openrua op 31
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-  "steps": [
-    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.025, "max_gap_m": 0.052}
-  ]
+  "steps": [
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "",
+        "position": [-0.113, -0.084, 0.98],
+        "quaternion": [0.004, 1.0, 0.001, 0.014],
+        "group": "panda_arm",
+        "tolerance_m": 0.02,
+        "hand_frame": "panda_hand"
+      },
+      "seeds": [[-2.8698, -0.9354, 2.8115, -2.0771, 1.1332, 2.8497, 2.8973]],
+      "seconds": 4.0
+    }
+  ]
 }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl && python3 tools/perception/cam_snap.py agentview /tmp/agent10.png

# openrua op 32
python3 tools/perception/cam_snap.py sideview /tmp/final_side.png && python3 tools/perception/cam_snap.py frontview /tmp/final_front.png && git status --short
