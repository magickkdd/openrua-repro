#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' -g '*.urdf' -g '*.launch' -g '*.txt' | head -200

# openrua op 1
cat README.md; cat docs/10-machine.md; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; cat tools/README.md; cat machine.yaml

# openrua op 2
cat docs/30-action.md; cat docs/20-perception.md; cat tools/README.md; sed -n '1,240p' tools/perception/cam_snap.py; sed -n '1,240p' tools/perception/rgbd_measure.py; sed -n '1,220p' tools/action/ik_move.py;

# openrua op 3
sed -n '1,240p' tools/action/guarded_move.py; sed -n '1,220p' tools/skill_runner.py; ros2 topic list; ros2 action list;

# openrua op 4
cat tools/README.md; rg -n "skill_runner|required|skill.json|measure|guarded" tools/skill_runner.py tools/lib/robot_client.py tools/action/guarded_move.py;

# openrua op 5
ls -la; sed -n '1,90p' tools/skill_runner.py; sed -n '1,160p' tools/perception/rgbd_measure.py; ros2 topic echo /joint_states --once

# openrua op 6
python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py agentview /tmp/agent.png && python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/eye.png

# openrua op 7
python3 tools/perception/rgbd_measure.py birdview --name red --color red --out /tmp/measure.png --json /tmp/measure.json; cat /tmp/measure.json

# openrua op 8
python3 tools/perception/rgbd_measure.py agentview --name red --color red --roi 245 270 315 330 --min-points 5 --json /tmp/a.json; python3 tools/perception/rgbd_measure.py agentview --name green --color green --roi 245 235 315 300 --min-points 5 --json /tmp/g.json; cat /tmp/a.json /tmp/g.json;

# openrua op 9
sed -n '60,145p' tools/lib/robot_client.py; sed -n '240,290p' tools/skill_runner.py; cat docs/40-patterns.md

# openrua op 11
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: plan.json
+{
+  "steps": [
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "world",
+        "position": [0.057, -0.048, 1.00],
+        "quaternion": [-0.030, 0.998, -0.004, 0.059],
+        "group": "panda_arm",
+        "hand_frame": "panda_hand",
+        "tolerance_m": 0.025
+      },
+      "seeds": [[0.03595, 0.20539, -0.00390, -2.61252, -0.03157, 2.93553, -2.35461]],
+      "seconds": 4
+    }
+  ]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 12
cat guarded_move_receipts/receipt.jsonl; ros2 topic echo /joint_states --once

# openrua op 13
python3 tools/perception/cam_snap.py agentview /tmp/agent2.png; python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/eye2.png;

# openrua op 14
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-        "position": [0.057, -0.048, 1.00],
+        "position": [0.057, -0.048, 0.955],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 15
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-  "steps": [
-    {
-      "type": "ik_fjt",
-      "target": {
-        "frame_id": "world",
-        "position": [0.057, -0.048, 0.955],
-        "quaternion": [-0.030, 0.998, -0.004, 0.059],
-        "group": "panda_arm",
-        "hand_frame": "panda_hand",
-        "tolerance_m": 0.025
-      },
-      "seeds": [[0.03595, 0.20539, -0.00390, -2.61252, -0.03157, 2.93553, -2.35461]],
-      "seconds": 4
-    }
-  ]
+  "steps": [
+    {"type": "gripper", "position": 0.0, "effort": 30.0,
+     "min_gap_m": 0.025, "max_gap_m": 0.055}
+  ]
 }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 16
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-  "steps": [
-    {"type": "gripper", "position": 0.0, "effort": 30.0,
-     "min_gap_m": 0.025, "max_gap_m": 0.055}
-  ]
+  "steps": [
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "world",
+        "position": [0.057, -0.048, 1.045],
+        "quaternion": [-0.030, 0.998, -0.004, 0.059],
+        "group": "panda_arm",
+        "hand_frame": "panda_hand",
+        "tolerance_m": 0.025
+      },
+      "seeds": [[-0.06315, 0.90162, -0.01042, -1.85742, 0.04549, 2.87702, -2.52864]],
+      "seconds": 4
+    }
+  ]
 }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py agentview /tmp/lift.png

# openrua op 17
python3 tools/perception/rgbd_measure.py agentview --name red --color red --roi 260 250 340 325 --min-points 10 --json /tmp/rednow.json; python3 tools/perception/rgbd_measure.py agentview --name green --color green --roi 305 205 375 280 --min-points 10 --json /tmp/greennow.json; cat /tmp/rednow.json /tmp/greennow.json;

# openrua op 18
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-        "position": [0.057, -0.048, 1.045],
+        "position": [0.054, -0.004, 0.98],
@@
-      "seeds": [[-0.06315, 0.90162, -0.01042, -1.85742, 0.04549, 2.87702, -2.52864]],
+      "seeds": [[-1.15911, 1.41432, 1.25240, -1.84936, -1.58492, 2.00793, -1.73152]],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 19
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-        "position": [0.054, -0.004, 0.98],
+        "position": [0.054, -0.004, 0.924],
@@
-      "seeds": [[-1.15911, 1.41432, 1.25240, -1.84936, -1.58492, 2.00793, -1.73152]],
+      "seeds": [[-0.08349, 0.83148, 0.06300, -1.91058, -0.16325, 2.85592, -2.30604]],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 20
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-  "steps": [
-    {
-      "type": "ik_fjt",
-      "target": {
-        "frame_id": "world",
-        "position": [0.054, -0.004, 0.924],
-        "quaternion": [-0.030, 0.998, -0.004, 0.059],
-        "group": "panda_arm",
-        "hand_frame": "panda_hand",
-        "tolerance_m": 0.025
-      },
-      "seeds": [[-0.08349, 0.83148, 0.06300, -1.91058, -0.16325, 2.85592, -2.30604]],
-      "seconds": 4
-    }
-  ]
+  "steps": [
+    {"type": "gripper", "position": 0.0, "effort": 30.0,
+     "min_gap_m": 0.025, "max_gap_m": 0.055}
+  ]
 }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py agentview /tmp/redgrasp.png

# openrua op 21
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-  "steps": [
-    {"type": "gripper", "position": 0.0, "effort": 30.0,
-     "min_gap_m": 0.025, "max_gap_m": 0.055}
-  ]
+  "steps": [
+    {"type": "gripper", "position": 0.04, "effort": 30.0,
+     "min_gap_m": 0.075, "max_gap_m": 0.085}
+  ]
 }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 22
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-    {"type": "gripper", "position": 0.04, "effort": 30.0,
-     "min_gap_m": 0.075, "max_gap_m": 0.085}
+    {"type": "gripper", "position": 0.04, "effort": 30.0}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py agentview /tmp/retractview.png

# openrua op 23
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
+      "target": {"frame_id": "world", "position": [0.054, -0.004, 1.05],
+        "quaternion": [-0.030, 0.998, -0.004, 0.059], "group": "panda_arm",
+        "hand_frame": "panda_hand", "tolerance_m": 0.025},
+      "seeds": [[-1.08975, 1.7628, 1.2264, -1.72046, -1.90924, 1.96091, -1.68389]],
+      "seconds": 4
+    }
+  ]
 }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py agentview /tmp/clear.png

# openrua op 24
python3 tools/perception/rgbd_measure.py agentview --name red --color red --roi 220 250 300 335 --min-points 10 --json /tmp/redfresh.json; python3 tools/perception/rgbd_measure.py agentview --name green --color green --roi 330 200 410 280 --min-points 10 --json /tmp/greenfresh.json; cat /tmp/redfresh.json /tmp/greenfresh.json

# openrua op 25
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-      "target": {"frame_id": "world", "position": [0.054, -0.004, 1.05],
+      "target": {"frame_id": "world", "position": [0.065, -0.064, 0.99],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 26
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-      "target": {"frame_id": "world", "position": [0.065, -0.064, 0.99],
+      "target": {"frame_id": "world", "position": [0.065, -0.064, 0.925],
@@
-      "seeds": [[-1.155393, 1.615685, 1.393220, -1.876756, -1.752802, 1.810431, -1.666707]],
+      "seeds": [[2.76453, -0.86046, -2.89149, -1.84630, -0.47690, 2.77106, -2.20040]],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 27
cat plan.json

# openrua op 28
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-      "target": {"frame_id": "world", "position": [0.065, -0.064, 0.99],
+      "target": {"frame_id": "world", "position": [0.065, -0.064, 0.925],
@@
-      "seeds": [[-1.08975, 1.7628, 1.2264, -1.72046, -1.90924, 1.96091, -1.68389]],
+      "seeds": [[-1.19494, 1.70832, 1.32939, -1.76178, -1.82931, 1.87301, -1.79474]],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 29
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-  "steps": [
-    {
-      "type": "ik_fjt",
-      "target": {"frame_id": "world", "position": [0.065, -0.064, 0.925],
-        "quaternion": [-0.030, 0.998, -0.004, 0.059], "group": "panda_arm",
-        "hand_frame": "panda_hand", "tolerance_m": 0.025},
-      "seeds": [[-1.19494, 1.70832, 1.32939, -1.76178, -1.82931, 1.87301, -1.79474]],
-      "seconds": 4
-    }
-  ]
+  "steps": [
+    {"type": "gripper", "position": 0.0, "effort": 30.0,
+     "min_gap_m": 0.025, "max_gap_m": 0.06}
+  ]
 }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 30
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-  "steps": [
-    {"type": "gripper", "position": 0.0, "effort": 30.0,
-     "min_gap_m": 0.025, "max_gap_m": 0.06}
-  ]
+  "steps": [
+    {
+      "type": "ik_fjt",
+      "target": {"frame_id": "world", "position": [0.065, -0.064, 1.005],
+        "quaternion": [-0.030, 0.998, -0.004, 0.059], "group": "panda_arm",
+        "hand_frame": "panda_hand", "tolerance_m": 0.025},
+      "seeds": [[-0.65228, 1.14012, 0.53090, -1.68161, -1.06605, 2.64303, -1.87226]],
+      "seconds": 4
+    }
+  ]
 }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py agentview /tmp/redlift2.png

# openrua op 31
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-      "target": {"frame_id": "world", "position": [0.065, -0.064, 1.005],
+      "target": {"frame_id": "world", "position": [-0.020, 0.074, 1.005],
@@
-      "seeds": [[-0.65228, 1.14012, 0.53090, -1.68161, -1.06605, 2.64303, -1.87226]],
+      "seeds": [[-0.10770, 0.79371, 0.00651, -1.88550, 0.00922, 2.79725, -2.52820]],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py agentview /tmp/abovegreen.png
