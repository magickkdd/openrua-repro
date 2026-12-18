#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200; ls -la

# openrua op 1
cat README.md; cat docs/10-machine.md; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; cat tools/README.md; cat machine.yaml

# openrua op 2
cat tools/README.md; sed -n '1,240p' tools/perception/cam_snap.py; sed -n '1,240p' tools/perception/rgbd_measure.py; sed -n '1,220p' tools/action/ik_move.py; sed -n '1,220p' tools/action/gripper_cmd.py; sed -n '1,160p' tools/action/guarded_move.py; ros2 topic list

# openrua op 3
ls -la; rg -n "require_skill_runner|plan.json|schema|checkpoint|gripper|ik_fjt|guards" docs/30-action.md docs/40-patterns.md tools/README.md tools/action/guarded_move.py tools/skill_runner.py;

# openrua op 4
sed -n '1,135p' docs/40-patterns.md; sed -n '1,85p' tools/action/guarded_move.py; sed -n '71,135p' tools/README.md; python3 tools/perception/cam_snap.py birdview /tmp/bird.png; python3 tools/perception/cam_snap.py agentview /tmp/agent.png; python3 tools/perception/cam_snap.py sideview /tmp/side.png

# openrua op 5
sed -n '1,180p' tools/perception/rgbd_measure.py; sed -n '1,180p' tools/perception/px2world.py; sed -n '1,120p' tools/action/gripper_cmd.py; ros2 topic echo /joint_states --once

# openrua op 6
python3 tools/perception/rgbd_measure.py birdview --color red --min-points 20 --json /tmp/red_bird.json; cat /tmp/red_bird.json; python3 tools/perception/rgbd_measure.py agentview --color red --min-points 20 --json /tmp/red_agent.json; cat /tmp/red_agent.json; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 7
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: plan.json
+{
+  "checkpoint_cameras": ["agentview", "robot0_eye_in_hand"],
+  "steps": [
+    {"type": "gripper", "position": 0.04, "effort": 30.0, "max_gap_m": 0.08}
+  ]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 8
cat guarded_move_receipts/receipt.jsonl; ros2 topic echo /joint_states --once; python3 tools/perception/rgbd_measure.py agentview --color red --min-points 20 --json /tmp/red_fresh.json

# openrua op 9
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-  "steps": [
-    {"type": "gripper", "position": 0.04, "effort": 30.0, "max_gap_m": 0.08}
-  ]
+  "steps": [
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "",
+        "position": [0.0234, 0.0256, 1.064],
+        "quaternion": [0.017, 1.0, 0.005, 0.022],
+        "group": "panda_arm",
+        "tolerance_m": 0.02,
+        "hand_frame": "panda_hand"
+      },
+      "seeds": [[-0.0058, 0.2747, 0.0100, -2.6179, 0.0296, 2.9370, -2.3472]],
+      "seconds": 4.0
+    }
+  ]
 }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 10
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-        "position": [0.0234, 0.0256, 1.064],
+        "position": [0.0234, 0.0256, 0.924],
@@
-      "seeds": [[-0.0058, 0.2747, 0.0100, -2.6179, 0.0296, 2.9370, -2.3472]],
-      "seconds": 4.0
+      "seeds": [[0.0950, 0.5653, -0.0464, -2.0898, 0.0737, 2.6982, -2.3318]],
+      "seconds": 3.0
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 11
cat guarded_move_receipts/receipt.jsonl; ros2 topic echo /joint_states --once

# openrua op 12
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-        "position": [0.0234, 0.0256, 0.924],
+        "position": [0.0234, 0.0256, 0.96],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 13
cat guarded_move_receipts/receipt.jsonl; apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-        "position": [0.0234, 0.0256, 0.96],
+        "position": [0.0234, 0.0256, 0.94],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 14
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-    {
-      "type": "ik_fjt",
-      "target": {
-        "frame_id": "",
-        "position": [0.0234, 0.0256, 0.94],
-        "quaternion": [0.017, 1.0, 0.005, 0.022],
-        "group": "panda_arm",
-        "tolerance_m": 0.02,
-        "hand_frame": "panda_hand"
-      },
-      "seeds": [[0.0950, 0.5653, -0.0464, -2.0898, 0.0737, 2.6982, -2.3318]],
-      "seconds": 3.0
-    }
+    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.035, "max_gap_m": 0.065}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 15
cat guarded_move_receipts/receipt.jsonl; ros2 topic echo /joint_states --once; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once; python3 tools/perception/rgbd_measure.py agentview --color red --min-points 20 --json /tmp/red_grasp.json

# openrua op 16
ros2 topic echo /joint_states --once; python3 tools/perception/rgbd_measure.py sideview --color red --min-points 20 --json /tmp/red_side_now.json

# openrua op 17
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.035, "max_gap_m": 0.065}
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "",
+        "position": [0.0234, 0.0256, 1.10],
+        "quaternion": [0.017, 1.0, 0.005, 0.022],
+        "group": "panda_arm",
+        "tolerance_m": 0.02,
+        "hand_frame": "panda_hand"
+      },
+      "seeds": [[0.0811, 0.8248, -0.0276, -1.9840, 0.0938, 2.8521, -2.3486]],
+      "seconds": 3.0
+    }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 18
python3 tools/perception/rgbd_measure.py agentview --color red --min-points 20 --json /tmp/red_after_lift_agent.json; python3 tools/perception/rgbd_measure.py birdview --color red --min-points 20 --json /tmp/red_after_lift_bird.json;

# openrua op 19
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-    {
-      "type": "ik_fjt",
-      "target": {
-        "frame_id": "",
-        "position": [0.0234, 0.0256, 1.10],
-        "quaternion": [0.017, 1.0, 0.005, 0.022],
-        "group": "panda_arm",
-        "tolerance_m": 0.02,
-        "hand_frame": "panda_hand"
-      },
-      "seeds": [[0.0811, 0.8248, -0.0276, -1.9840, 0.0938, 2.8521, -2.3486]],
-      "seconds": 3.0
-    }
+    {"type": "gripper", "position": 0.04, "effort": 30.0, "max_gap_m": 0.08}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 20
cat guarded_move_receipts/receipt.jsonl; ros2 topic echo /joint_states --once

# openrua op 21
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-    {"type": "gripper", "position": 0.04, "effort": 30.0, "max_gap_m": 0.08}
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "",
+        "position": [0.1245, -0.1925, 1.064],
+        "quaternion": [0.017, 1.0, 0.005, 0.022],
+        "group": "panda_arm",
+        "tolerance_m": 0.02,
+        "hand_frame": "panda_hand"
+      },
+      "seeds": [[0.1077, 0.4833, -0.0607, -2.1067, 0.0719, 2.6328, -2.3297]],
+      "seconds": 4.0
+    }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 22
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-      "seeds": [[0.1077, 0.4833, -0.0607, -2.1067, 0.0719, 2.6328, -2.3297]],
+      "seeds": [
+        [0.1077, 0.4833, -0.0607, -2.1067, 0.0719, 2.6328, -2.3297],
+        [-0.0058, 0.2747, 0.0100, -2.6179, 0.0296, 2.9370, -2.3472],
+        [0.0950, 0.5653, -0.0464, -2.0898, 0.0737, 2.6982, -2.3318]
+      ],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 23
cat guarded_move_receipts/receipt.jsonl

# openrua op 24
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-        "position": [0.1245, -0.1925, 1.064],
+        "position": [0.1245, -0.1925, 0.94],
@@
-        [0.1077, 0.4833, -0.0607, -2.1067, 0.0719, 2.6328, -2.3297],
-        [-0.0058, 0.2747, 0.0100, -2.6179, 0.0296, 2.9370, -2.3472],
-        [0.0950, 0.5653, -0.0464, -2.0898, 0.0737, 2.6982, -2.3318]
+        [0.0664, 0.9241, -0.4200, -1.4946, 0.5027, 2.3528, -2.8735],
+        [0.1077, 0.4833, -0.0607, -2.1067, 0.0719, 2.6328, -2.3297],
+        [-0.0058, 0.2747, 0.0100, -2.6179, 0.0296, 2.9370, -2.3472]
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 25
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-        "position": [0.1245, -0.1925, 0.94],
+        "position": [0.1245, -0.1925, 0.93],
@@
-        [0.0664, 0.9241, -0.4200, -1.4946, 0.5027, 2.3528, -2.8735],
+        [0.0664, 0.9241, -0.4200, -1.4946, 0.5027, 2.3528, -2.8735],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 26
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-    {
-      "type": "ik_fjt",
-      "target": {
-        "frame_id": "",
-        "position": [0.1245, -0.1925, 0.93],
-        "quaternion": [0.017, 1.0, 0.005, 0.022],
-        "group": "panda_arm",
-        "tolerance_m": 0.02,
-        "hand_frame": "panda_hand"
-      },
-      "seeds": [
-        [0.0664, 0.9241, -0.4200, -1.4946, 0.5027, 2.3528, -2.8735],
-        [0.1077, 0.4833, -0.0607, -2.1067, 0.0719, 2.6328, -2.3297],
-        [-0.0058, 0.2747, 0.0100, -2.6179, 0.0296, 2.9370, -2.3472]
-      ],
-      "seconds": 4.0
-    }
+    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.035, "max_gap_m": 0.065}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 27
cat guarded_move_receipts/receipt.jsonl; ros2 topic echo /joint_states --once; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 28
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.035, "max_gap_m": 0.065}
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "",
+        "position": [0.1245, -0.1925, 1.08],
+        "quaternion": [0.017, 1.0, 0.005, 0.022],
+        "group": "panda_arm",
+        "tolerance_m": 0.02,
+        "hand_frame": "panda_hand"
+      },
+      "seeds": [[0.0081, 1.2241, -0.3568, -1.3031, 0.5788, 2.4668, -2.8967]],
+      "seconds": 3.0
+    }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 29
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-        "position": [0.1245, -0.1925, 1.08],
+        "position": [0.1245, -0.1925, 0.99],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 30
cat guarded_move_receipts/receipt.jsonl; ros2 topic echo /joint_states --once; python3 tools/perception/rgbd_measure.py agentview --color red --min-points 20 --json /tmp/red_lifted_try.json

# openrua op 31
ros2 run tf2_ros tf2_echo world panda_hand

# openrua op 32
sed -n '10,35p' docs/30-action.md; sed -n '160,192p' docs/30-action.md; cat tools/action/guarded_move.py | sed -n '1,70p'; ros2 run tf2_ros tf2_echo world panda_hand

# openrua op 33
python3 tools/perception/rgbd_measure.py sideview --color red --min-points 20 --json /tmp/red_lifted_side.json; ros2 run tf2_ros tf2_echo world panda_hand

# openrua op 34
ros2 run tf2_ros tf2_echo world panda_hand

# openrua op 35
cat guarded_move_receipts/receipt.jsonl; ros2 topic echo /joint_states --once; ros2 run tf2_ros tf2_echo world panda_hand

# openrua op 36
cat guarded_move_receipts/receipt.jsonl; ros2 topic echo /joint_states --once; ros2 run tf2_ros tf2_echo world panda_hand
