#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g '*' | head -100

# openrua op 1
cat README.md && printf '\n--- MACHINE ---\n' && cat docs/10-machine.md && printf '\n--- PERCEPTION ---\n' && cat docs/20-perception.md && printf '\n--- ACTION ---\n' && cat docs/30-action.md && printf '\n--- TOOLS ---\n' && cat tools/README.md && printf '\n--- CONFIG ---\n' && cat machine.yaml && printf '\n--- AGENTS ---\n' && find .. -name AGENTS.md -print

# openrua op 2
cat docs/40-patterns.md; cat tools/README.md; ros2 topic list; ls tools/perception tools/action

# openrua op 3
python3 tools/perception/cam_snap.py birdview && python3 tools/perception/cam_snap.py frontview; cat tools/action/guarded_move.py | head -100; cat tools/perception/rgbd_measure.py | head -80

# openrua op 4
python3 tools/perception/rgbd_measure.py birdview --color red --min-points 10 --json red.json --out red_overlay.png; python3 tools/perception/rgbd_measure.py birdview --color green --min-points 10 --json green.json --out green_overlay.png; cat red.json green.json; ros2 topic echo /joint_states --once

# openrua op 5
python3 tools/perception/rgbd_measure.py frontview --color red --roi 300 280 360 330 --min-points 10 --json fr.json --out fro.png; python3 tools/perception/rgbd_measure.py frontview --color green --roi 290 285 330 335 --min-points 10 --json fg.json --out fgo.png; cat fr.json fg.json; sed -n '1,180p' tools/action/guarded_move.py

# openrua op 6
sed -n '180,280p' tools/action/guarded_move.py; sed -n '1,45p' docs/30-action.md

# openrua op 7
apply_patch <<'PATCH'
*** Begin Patch
*** Add File: plan.json
+{"checkpoint_cameras":["frontview","birdview"],"steps":[{"type":"gripper","position":0.04,"effort":20,"min_gap_m":0.06}]}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 8
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-{"checkpoint_cameras":["frontview","birdview"],"steps":[{"type":"gripper","position":0.04,"effort":20,"min_gap_m":0.06}]}
+{"checkpoint_cameras":["frontview","birdview"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.0,0.04,1.0],"quaternion":[0.025,0.999,-0.003,0.048],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.03},"seconds":4.0}]}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 9
sed -n '175,235p' tools/lib/robot_client.py; cat docs/20-perception.md | grep -A18 -n 'px2world'

# openrua op 10
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-{"checkpoint_cameras":["frontview","birdview"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.0,0.04,1.0],"quaternion":[0.025,0.999,-0.003,0.048],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.03},"seconds":4.0}]}
+{"checkpoint_cameras":["frontview","birdview"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[-0.04,0.02,1.0],"quaternion":[0.025,0.999,-0.003,0.048],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.03},"seeds":[[0.001,0.202,-0.039,-2.628,0.013,2.926,-2.356]],"seconds":4.0}]}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 11
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-{"checkpoint_cameras":["frontview","birdview"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[-0.04,0.02,1.0],"quaternion":[0.025,0.999,-0.003,0.048],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.03},"seeds":[[0.001,0.202,-0.039,-2.628,0.013,2.926,-2.356]],"seconds":4.0}]}
+{"checkpoint_cameras":["frontview","birdview"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.0,0.04,0.94],"quaternion":[0.025,0.999,-0.003,0.048],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.03},"seeds":[[0.069,0.629,-0.026,-2.277,0.017,3.001,-2.274]],"seconds":4.0}]}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 12
python3 tools/perception/cam_snap.py frontview && python3 tools/perception/cam_snap.py birdview

# openrua op 13
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-{"checkpoint_cameras":["frontview","birdview"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.0,0.04,0.94],"quaternion":[0.025,0.999,-0.003,0.048],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.03},"seeds":[[0.069,0.629,-0.026,-2.277,0.017,3.001,-2.274]],"seconds":4.0}]}
+{"checkpoint_cameras":["frontview","birdview"],"steps":[{"type":"gripper","position":0.0,"effort":20,"min_gap_m":0.025,"max_gap_m":0.06}]}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 14
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-{"checkpoint_cameras":["frontview","birdview"],"steps":[{"type":"gripper","position":0.0,"effort":20,"min_gap_m":0.025,"max_gap_m":0.06}]}
+{"checkpoint_cameras":["frontview","birdview"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.0,0.04,1.04],"quaternion":[0.025,0.999,-0.003,0.048],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.03},"seeds":[[0.069,0.629,-0.026,-2.277,0.017,3.001,-2.274]],"seconds":4.0}]}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json && python3 tools/perception/cam_snap.py frontview && python3 tools/perception/cam_snap.py birdview

# openrua op 15
grep -n 'plan\|guarded_move\|target' docs/30-action.md | head; rg -n 'transform\(|resolve_workspace|out_dir|receipt' tools/action/guarded_move.py tools/lib/robot_client.py | head -20; ros2 run tf2_ros tf2_echo world panda_hand

# openrua op 16
cat guarded_move_receipts/receipt.jsonl | head -c 500

# openrua op 17
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-{"checkpoint_cameras":["frontview","birdview"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.0,0.04,1.04],"quaternion":[0.025,0.999,-0.003,0.048],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.03},"seeds":[[0.069,0.629,-0.026,-2.277,0.017,3.001,-2.274]],"seconds":4.0}]}
+{"checkpoint_cameras":["frontview","birdview"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.0,0.04,0.98],"quaternion":[0.025,0.999,-0.003,0.048],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.03},"seeds":[[0.069,0.629,-0.026,-2.277,0.017,3.001,-2.274]],"seconds":4.0}]}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 18
cat guarded_move_receipts/receipt.jsonl | head -c 550

# openrua op 19
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-{"checkpoint_cameras":["frontview","birdview"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.0,0.04,0.98],"quaternion":[0.025,0.999,-0.003,0.048],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.03},"seeds":[[0.069,0.629,-0.026,-2.277,0.017,3.001,-2.274]],"seconds":4.0}]}
+{"checkpoint_cameras":["frontview","birdview"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.05,-0.01,0.98],"quaternion":[0.025,0.999,-0.003,0.048],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.03},"seeds":[[2.892,-0.776,-2.897,-2.066,-0.675,2.866,-1.740]],"seconds":4.0}]}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 20
cat guarded_move_receipts/receipt.jsonl | head -c 450

# openrua op 21
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-{"checkpoint_cameras":["frontview","birdview"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.05,-0.01,0.98],"quaternion":[0.025,0.999,-0.003,0.048],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.03},"seeds":[[2.892,-0.776,-2.897,-2.066,-0.675,2.866,-1.740]],"seconds":4.0}]}
+{"checkpoint_cameras":["frontview","birdview"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.05,-0.01,0.96],"quaternion":[0.025,0.999,-0.003,0.048],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.03},"seeds":[[-0.834,1.138,0.830,-1.816,-1.301,2.409,-1.575]],"seconds":4.0}]}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 22
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-{"checkpoint_cameras":["frontview","birdview"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.05,-0.01,0.96],"quaternion":[0.025,0.999,-0.003,0.048],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.03},"seeds":[[-0.834,1.138,0.830,-1.816,-1.301,2.409,-1.575]],"seconds":4.0}]}
+{"checkpoint_cameras":["frontview","birdview"],"steps":[{"type":"release","position":0.04,"effort":20}]}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json && python3 tools/perception/cam_snap.py frontview && python3 tools/perception/cam_snap.py birdview

# openrua op 23
python3 tools/perception/rgbd_measure.py frontview --color red --roi 335 265 375 310 --min-points 10 --json nowred.json; python3 tools/perception/rgbd_measure.py frontview --color green --roi 295 290 335 330 --min-points 10 --json nowgreen.json; cat nowred.json nowgreen.json
