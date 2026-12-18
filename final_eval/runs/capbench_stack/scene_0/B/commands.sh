#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.yaml' -g '*.json' | head -200; ls -la

# openrua op 1
cat README.md; cat docs/10-machine.md; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; cat tools/README.md; cat machine.yaml; sed -n '1,240p' tools/lib/robot_client.py;

# openrua op 2
cat machine.yaml; cat tools/README.md; ros2 topic list; ros2 action list;

# openrua op 3
ls -la; sed -n '1,240p' tools/perception/cam_snap.py; sed -n '1,260p' tools/perception/rgbd_measure.py; sed -n '1,260p' tools/action/guarded_move.py; sed -n '1,240p' tools/skill_runner.py;

# openrua op 4
python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py sideview /tmp/side.png && ros2 topic echo /joint_states --once

# openrua op 5
sed -n '1,220p' docs/40-patterns.md; rg -n '"steps"|ik_fjt|release|gripper|force|checkpoint' tools/action/guarded_move.py; sed -n '1,220p' tools/action/guarded_move.py; sed -n '1,180p' tools/perception/rgbd_measure.py; cat tools/README.md

# openrua op 6
python3 tools/perception/rgbd_measure.py birdview --color red --name red --out /tmp/red_overlay.png --json /tmp/red.json; python3 tools/perception/rgbd_measure.py birdview --color green --name green --out /tmp/green_overlay.png --json /tmp/green.json; cat /tmp/red.json; cat /tmp/green.json

# openrua op 7
sed -n '1,240p' tools/perception/px2world.py;

# openrua op 8
python3 tools/perception/px2world.py birdview 347 309; python3 tools/perception/px2world.py birdview 302 300; python3 tools/perception/px2world.py sideview 255 365; python3 tools/perception/px2world.py sideview 275 335;

# openrua op 9
sed -n '1,250p' tools/action/guarded_move.py; sed -n '250,500p' tools/action/guarded_move.py;

# openrua op 10
ros2 topic echo /joint_states --once; python3 tools/perception/px2world.py birdview 347 300; python3 tools/perception/px2world.py birdview 302 290;

# openrua op 11
sleep 2; ros2 topic echo /joint_states --once;

# openrua op 12
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: open_plan.json
+{
+  "steps": [
+    {"type": "gripper", "position": 0.04, "effort": 30.0, "max_gap_m": 0.085}
+  ],
+  "checkpoint_cameras": ["birdview", "sideview"]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py open_plan.json

# openrua op 13
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py birdview /tmp/open_bird.png;

# openrua op 14
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: hover_red_plan.json
+{
+  "steps": [
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "",
+        "position": [0.055, 0.097, 1.035],
+        "quaternion": [0.013, 0.999, 0.001, 0.036],
+        "group": "panda_arm",
+        "hand_frame": "panda_hand",
+        "tolerance_m": 0.025
+      },
+      "seeds": [[-0.0313, 0.2251, 0.0098, -2.6548, 0.0021, 2.9526, -2.3541]],
+      "seconds": 4.0,
+      "checkpoint_cameras": ["birdview", "sideview"]
+    }
+  ]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py hover_red_plan.json

# openrua op 15
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py sideview /tmp/hover_side.png; python3 tools/perception/cam_snap.py birdview /tmp/hover_bird.png

# openrua op 16
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: descend_red_plan.json
+{
+  "steps": [
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "",
+        "position": [0.055, 0.097, 0.973],
+        "quaternion": [0.013, 0.999, 0.001, 0.036],
+        "group": "panda_arm",
+        "hand_frame": "panda_hand",
+        "tolerance_m": 0.02
+      },
+      "seeds": [[0.1275, 0.7099, 0.0261, -1.9241, -0.0626, 2.7046, -2.1278]],
+      "seconds": 3.0,
+      "checkpoint_cameras": ["birdview", "sideview"]
+    }
+  ]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py descend_red_plan.json

# openrua op 17
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py sideview /tmp/desc_side.png;

# openrua op 18
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: grasp_red_plan.json
+{
+  "steps": [
+    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.012, "max_gap_m": 0.070}
+  ],
+  "checkpoint_cameras": ["birdview", "sideview"]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py grasp_red_plan.json

# openrua op 19
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py sideview /tmp/grasp_side.png; python3 tools/perception/cam_snap.py birdview /tmp/grasp_bird.png

# openrua op 20
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: reopen_red_plan.json
+{
+  "steps": [
+    {"type": "gripper", "position": 0.04, "effort": 30.0, "max_gap_m": 0.085}
+  ]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py reopen_red_plan.json

# openrua op 21
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: lower_red_plan.json
+{
+  "steps": [
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "",
+        "position": [0.055, 0.097, 0.933],
+        "quaternion": [0.013, 0.999, 0.001, 0.036],
+        "group": "panda_arm",
+        "hand_frame": "panda_hand",
+        "tolerance_m": 0.02
+      },
+      "seeds": [[-2.7167, -0.8884, 2.8970, -1.8366, 0.4538, 2.7443, -2.4715]],
+      "seconds": 2.5,
+      "checkpoint_cameras": ["birdview", "sideview"]
+    }
+  ]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py lower_red_plan.json

# openrua op 22
python3 tools/perception/cam_snap.py sideview /tmp/lower_side.png; cat guarded_move_receipts/receipt.jsonl

# openrua op 23
python3 tools/action/guarded_move.py grasp_red_plan.json

# openrua op 24
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py sideview /tmp/grasp2_side.png;

# openrua op 25
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: lift_red_plan.json
+{
+  "steps": [
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "",
+        "position": [0.055, 0.097, 1.033],
+        "quaternion": [0.013, 0.999, 0.001, 0.036],
+        "group": "panda_arm",
+        "hand_frame": "panda_hand",
+        "tolerance_m": 0.02
+      },
+      "seeds": [[-2.7098, -0.9945, 2.8973, -1.7685, 0.5308, 2.7725, -2.5207]],
+      "seconds": 3.0,
+      "checkpoint_cameras": ["birdview", "sideview"]
+    }
+  ]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py lift_red_plan.json

# openrua op 26
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py sideview /tmp/lift_side.png; python3 tools/perception/cam_snap.py birdview /tmp/lift_bird.png

# openrua op 27
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: carry_green_plan.json
+{
+  "steps": [
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "",
+        "position": [0.023, -0.067, 1.05],
+        "quaternion": [0.013, 0.999, 0.001, 0.036],
+        "group": "panda_arm",
+        "hand_frame": "panda_hand",
+        "tolerance_m": 0.02
+      },
+      "seeds": [[-2.6314, -0.7595, 2.8007, -1.9024, 0.4746, 2.6573, -2.4827]],
+      "seconds": 4.0,
+      "checkpoint_cameras": ["birdview", "sideview"]
+    }
+  ]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py carry_green_plan.json

# openrua op 28
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py sideview /tmp/carry_side.png

# openrua op 29
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: lower_stack_plan.json
+{
+  "steps": [
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "",
+        "position": [0.023, -0.067, 0.985],
+        "quaternion": [0.013, 0.999, 0.001, 0.036],
+        "group": "panda_arm",
+        "hand_frame": "panda_hand",
+        "tolerance_m": 0.02
+      },
+      "seeds": [[-2.8789, -0.6473, 2.7962, -2.0558, 0.5014, 2.6990, -2.7917]],
+      "seconds": 3.0,
+      "checkpoint_cameras": ["birdview", "sideview"]
+    }
+  ]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py lower_stack_plan.json

# openrua op 30
python3 tools/perception/cam_snap.py sideview /tmp/lower_stack_side.png

# openrua op 31
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: release_stack_plan.json
+{
+  "steps": [
+    {"type": "release", "position": 0.04, "effort": 30.0}
+  ],
+  "checkpoint_cameras": ["birdview", "sideview"]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py release_stack_plan.json

# openrua op 32
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py sideview /tmp/released_side.png; python3 tools/perception/cam_snap.py birdview /tmp/released_bird.png
