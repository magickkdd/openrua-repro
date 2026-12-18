#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200

# openrua op 1
cat README.md docs/10-machine.md docs/20-perception.md docs/30-action.md docs/40-patterns.md tools/README.md && printf '\n--- machine ---\n' && cat machine.yaml

# openrua op 2
cat tools/README.md; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; sed -n '1,260p' tools/skill_runner.py

# openrua op 3
ls -la; rg -n '"type"|ik_fjt|sync_delta|measure|guard|plan|spec|force|wipe' docs/30-action.md docs/40-patterns.md tools/skill_runner.py tools/action/guarded_move.py tools/perception/rgbd_measure.py;

# openrua op 4
ros2 topic list;

# openrua op 5
python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py frontview /tmp/front.png && ros2 topic echo /joint_states --once

# openrua op 6
sed -n '1,125p' docs/30-action.md; sed -n '1,130p' tools/action/guarded_move.py; sed -n '210,340p' tools/perception/rgbd_measure.py; sed -n '1,130p' tools/perception/px2world.py

# openrua op 7
sed -n '70,220p' tools/perception/rgbd_measure.py; sed -n '1,85p' tools/action/guarded_move.py;

# openrua op 8
sed -n '1,70p' tools/perception/rgbd_measure.py;

# openrua op 9
cat > /tmp/spill-spec.json <<'EOF'
{"camera":"birdview","min_points":20,"targets":[{"name":"brown_spill","roi":[230,235,350,315],"hsv":[[5,35,20],[30,255,190]]}]}
EOF
python3 tools/perception/rgbd_measure.py --spec /tmp/spill-spec.json --out /tmp/spill-overlay.png --json /tmp/spill-measure.json

# openrua op 10
cat > /tmp/spill-spec.json <<'EOF'
{"camera":"birdview","min_points":20,"targets":[{"name":"brown_spill","roi":[230,235,350,315],"hsv":[[5,35,20],[30,255,190]]}]}
EOF


# openrua op 11
sed -i 's/"hsv":\[\[5,35,20\],\[30,255,190\]\]/"hsv":[[[5,35,20],[30,255,190]]]/' /tmp/spill-spec.json; python3 tools/perception/rgbd_measure.py --spec /tmp/spill-spec.json --out /tmp/spill-overlay.png --json /tmp/spill-measure.json

# openrua op 12
for p in '255 277' '270 290' '290 285' '310 310' '220 340'; do set -- $p; echo -n "$p: "; python3 tools/perception/px2world.py birdview $1 $2; done; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 13
cat > /tmp/approach.json <<'EOF'
{"checkpoint_cameras":["birdview","frontview"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":{"x":-0.068,"y":-0.182,"z":1.075},"quaternion":{"x":-0.004,"y":1.0,"z":-0.001,"w":0.017},"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[-0.0007,0.254,0.0072,-2.638,-0.0189,2.925,-2.34]],"seconds":4.0}]}
EOF
python3 tools/action/guarded_move.py /tmp/approach.json

# openrua op 14
sed -n '65,100p' tools/action/guarded_move.py; cat /tmp/guarded_move_receipts/receipt.jsonl

# openrua op 15
rg -n 'def solve_ik|position.*orientation|target\[' tools/lib/robot_client.py tools/action/ik_move.py

# openrua op 16
cat > /tmp/approach.json <<'EOF'
{"checkpoint_cameras":["birdview","frontview"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[-0.068,-0.182,1.075],"quaternion":[-0.004,1.0,-0.001,0.017],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[-0.0007,0.254,0.0072,-2.638,-0.0189,2.925,-2.34]],"seconds":4.0}]}
EOF
python3 tools/action/guarded_move.py /tmp/approach.json

# openrua op 17
cat /tmp/guarded_move_receipts/receipt.jsonl; ls /tmp/guarded_move_receipts

# openrua op 18
ros2 run tf2_ros tf2_echo world panda_hand

# openrua op 19
cat > /tmp/wipe1.json <<'EOF'
{"checkpoint_cameras":["birdview","frontview"],"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[-0.025,-0.15,1.075],"quaternion":[-0.004,1.0,-0.001,0.017],"group":"panda_arm","tolerance_m":0.03,"hand_frame":"panda_hand"},"seeds":[[-0.5684,0.1898,0.075,-2.7564,0.0023,2.9765,-2.8615]],"seconds":3.0}]}
EOF
python3 tools/action/guarded_move.py /tmp/wipe1.json

# openrua op 20
ls -t /tmp/guarded_move_receipts/checkpoint*bird* | head -1
