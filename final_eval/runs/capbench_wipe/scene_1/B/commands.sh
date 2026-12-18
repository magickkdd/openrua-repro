#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200 && ls -la

# openrua op 1
cat README.md && cat docs/10-machine.md && cat docs/20-perception.md && cat docs/30-action.md && cat docs/40-patterns.md && cat tools/README.md && cat machine.yaml

# openrua op 2
cat tools/README.md; sed -n '1,260p' docs/40-patterns.md; sed -n '1,240p' tools/skill_runner.py; ls -la .

# openrua op 3
rg -n "plan.json|guard|force|measure|camera|skill|stages|ik_fjt|sync_delta" docs/30-action.md docs/40-patterns.md tools/action/guarded_move.py tools/perception/rgbd_measure.py tools/skill_runner.py | head -160; ros2 topic list

# openrua op 4
python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py sideview /tmp/side.png && ros2 topic echo /joint_states --once

# openrua op 5
sed -n '1,130p' docs/40-patterns.md; sed -n '1,180p' tools/perception/rgbd_measure.py; sed -n '1,130p' docs/30-action.md

# openrua op 6
python3 tools/perception/px2world.py birdview 350 309; sed -n '1,85p' tools/action/guarded_move.py; sed -n '1,80p' tools/perception/px2world.py

# openrua op 7
cat > plan.json <<'EOF'
{"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":{"x":0.0242,"y":0.0975,"z":1.25},"quaternion":{"x":-0.032,"y":0.999,"z":-0.000,"w":0.040},"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[0.0267,0.2343,0.0104,-2.6442,-0.0171,2.9576,-2.3658]],"seconds":4.0}]}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 8
rg -n "def solve_ik|orientation|position" tools/lib/robot_client.py | head -30; sed -n '290,350p' tools/lib/robot_client.py; cat guarded_move_receipts/receipt.jsonl

# openrua op 9
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-{"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":{"x":0.0242,"y":0.0975,"z":1.25},"quaternion":{"x":-0.032,"y":0.999,"z":-0.000,"w":0.040},"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[0.0267,0.2343,0.0104,-2.6442,-0.0171,2.9576,-2.3658]],"seconds":4.0}]}
+{"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":[0.0242,0.0975,1.25],"orientation":[-0.032,0.999,0.0,0.040],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[0.0267,0.2343,0.0104,-2.6442,-0.0171,2.9576,-2.3658]],"seconds":4.0}]}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 10
sed -n '54,78p' tools/action/guarded_move.py

# openrua op 11
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-{"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":[0.0242,0.0975,1.25],"orientation":[-0.032,0.999,0.0,0.040],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[0.0267,0.2343,0.0104,-2.6442,-0.0171,2.9576,-2.3658]],"seconds":4.0}]}
+{"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":[0.0242,0.0975,1.25],"quaternion":[-0.032,0.999,0.0,0.040],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[0.0267,0.2343,0.0104,-2.6442,-0.0171,2.9576,-2.3658]],"seconds":4.0}]}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 12
cat guarded_move_receipts/receipt.jsonl && python3 tools/perception/cam_snap.py birdview /tmp/bird_hover.png && ros2 topic echo /joint_states --once

# openrua op 13
python3 tools/perception/px2world.py birdview 367 309; python3 tools/perception/px2world.py birdview 355 307

# openrua op 14
python3 tools/perception/cam_snap.py sideview /tmp/side_hover.png && python3 tools/perception/px2world.py sideview 286 333

# openrua op 15
python3 tools/perception/px2world.py sideview 285 341; python3 tools/perception/px2world.py sideview 280 344

# openrua op 16
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-{"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":[0.0242,0.0975,1.25],"quaternion":[-0.032,0.999,0.0,0.040],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[0.0267,0.2343,0.0104,-2.6442,-0.0171,2.9576,-2.3658]],"seconds":4.0}]}
+{"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":[-0.005,0.14,1.12],"quaternion":[-0.032,0.999,0.0,0.040],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[0.2071,-0.1814,0.0140,-2.5612,-0.0198,2.4583,-2.1845]],"seconds":4.0}]}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 17
python3 tools/perception/cam_snap.py sideview /tmp/side2.png

# openrua op 18
python3 tools/perception/cam_snap.py birdview /tmp/bird2.png

# openrua op 19
python3 tools/perception/px2world.py birdview 337 308; python3 tools/perception/px2world.py birdview 366 300

# openrua op 20
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-{"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":[-0.005,0.14,1.12],"quaternion":[-0.032,0.999,0.0,0.040],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[0.2071,-0.1814,0.0140,-2.5612,-0.0198,2.4583,-2.1845]],"seconds":4.0}]}
+{"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":[-0.005,0.14,1.06],"quaternion":[-0.032,0.999,0.0,0.040],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[0.2071,-0.1814,0.0140,-2.5612,-0.0198,2.4583,-2.1845]],"seconds":4.0}]}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 21
python3 tools/perception/cam_snap.py sideview /tmp/side3.png; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 22
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-{"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":[-0.005,0.14,1.06],"quaternion":[-0.032,0.999,0.0,0.040],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[0.2071,-0.1814,0.0140,-2.5612,-0.0198,2.4583,-2.1845]],"seconds":4.0}]}
+{"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":[-0.005,0.14,1.00],"quaternion":[-0.032,0.999,0.0,0.040],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[0.2071,-0.1814,0.0140,-2.5612,-0.0198,2.4583,-2.1845]],"seconds":4.0}]}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 23
sed -n '80,165p' tools/action/guarded_move.py; cat machine.yaml | rg -n 'arm|label|wrench'

# openrua op 24
sed -n '45,115p' tools/lib/robot_client.py

# openrua op 25
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-{"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":[-0.005,0.14,1.00],"quaternion":[-0.032,0.999,0.0,0.040],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[0.2071,-0.1814,0.0140,-2.5612,-0.0198,2.4583,-2.1845]],"seconds":4.0}]}
+{"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":[-0.005,0.14,1.03],"quaternion":[-0.032,0.999,0.0,0.040],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[0.2071,-0.1814,0.0140,-2.5612,-0.0198,2.4583,-2.1845]],"seconds":4.0}]}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 26
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-{"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":[-0.005,0.14,1.03],"quaternion":[-0.032,0.999,0.0,0.040],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[0.2071,-0.1814,0.0140,-2.5612,-0.0198,2.4583,-2.1845]],"seconds":4.0}]}
+{"type":"ik_fjt","target":{"frame_id":"","position":[-0.005,0.14,1.12],"quaternion":[-0.032,0.999,0.0,0.040],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[0.2071,-0.1814,0.0140,-2.5612,-0.0198,2.4583,-2.1845]],"seconds":4.0}]}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl && python3 tools/perception/cam_snap.py sideview /tmp/final_side.png

# openrua op 27
cat plan.json

# openrua op 28
apply_patch <<'PATCH'
*** Begin Patch
*** Delete File: plan.json
*** End Patch
PATCH
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: plan.json
+{"steps":[{"type":"ik_fjt","target":{"frame_id":"","position":[-0.005,0.14,1.12],"quaternion":[-0.032,0.999,0.0,0.040],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[0.2071,-0.1814,0.0140,-2.5612,-0.0198,2.4583,-2.1845]],"seconds":4.0}]}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl && python3 tools/perception/cam_snap.py sideview /tmp/final_side.png

# openrua op 29
ros2 run tf2_ros tf2_echo world panda_hand
