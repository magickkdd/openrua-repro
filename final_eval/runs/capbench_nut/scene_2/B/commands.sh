#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g '*' | head -150

# openrua op 1
cat README.md; cat machine.yaml; cat docs/10-machine.md; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; cat tools/README.md;

# openrua op 2
ls -la; rg -n "camera|workspace|guard|skill|limits|safety|frames" machine.yaml docs/30-action.md docs/20-perception.md tools/skill_runner.py | head -140; ros2 topic list

# openrua op 3
sed -n '75,130p' machine.yaml; sed -n '1,240p' tools/action/guarded_move.py; sed -n '1,100p' tools/perception/cam_snap.py;

# openrua op 4
python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py agentview /tmp/agent.png

# openrua op 5
sed -n '1,220p' tools/perception/rgbd_measure.py; sed -n '1,120p' tools/action/ik_move.py;

# openrua op 6
cat > /tmp/measure.json <<'EOF'
{"camera":"birdview","min_points":20,"targets":[{"name":"nut","roi":[330,135,435,240],"plane_remove_m":0.005},{"name":"square_peg","roi":[350,320,420,390],"plane_remove_m":0.005}]}
EOF
python3 tools/perception/rgbd_measure.py --spec /tmp/measure.json --out /tmp/measure.png --json /tmp/measure-result.json; cat /tmp/measure-result.json

# openrua op 7
python3 tools/perception/px2world.py birdview 386 181; python3 tools/perception/px2world.py birdview 372 359; ros2 topic echo /joint_states --once

# openrua op 8
sed -n '42,120p' tools/action/guarded_move.py; sed -n '120,200p' tools/action/guarded_move.py; rg -n "def solve_ik|def fk_error|def transform" tools/lib/robot_client.py

# openrua op 9
python3 tools/perception/px2world.py birdview 366 166; python3 tools/perception/px2world.py birdview 385 181; python3 tools/perception/px2world.py birdview 372 359; sed -n '152,215p' tools/lib/robot_client.py

# openrua op 10
cat > approach.json <<'EOF'
{"steps":[{"type":"ik_fjt","seconds":4.0,"target":{"frame_id":"world","position":[-0.156,0.090,1.05],"quaternion":[0.92388,0.38268,0,0],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.03},"seeds":[[0,-1.585,0,-2.645,0,1.0,0.785]],"checkpoint_cameras":["agentview"]}]}
EOF
python3 tools/action/guarded_move.py approach.json

# openrua op 11
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py agentview /tmp/after_approach.png

# openrua op 12
python3 tools/perception/cam_snap.py birdview /tmp/after_bird.png; cat > lower.json <<'EOF'
{"steps":[{"type":"ik_fjt","seconds":3.0,"target":{"frame_id":"world","position":[-0.156,0.090,0.934],"quaternion":[0.92388,0.38268,0,0],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.02},"seeds":[[0.185829,0.314198,0.024211,-2.647639,-0.041823,2.961599,0.250010]],"checkpoint_cameras":["agentview","birdview"]}]}
EOF
python3 tools/action/guarded_move.py lower.json

# openrua op 13
sed -n '1,220p' tools/lib/robot_client.py; sed -n '160,202p' docs/30-action.md; ros2 run tf2_ros tf2_echo world panda_hand

# openrua op 14
python3 tools/perception/cam_snap.py birdview /tmp/lowered_bird.png; python3 tools/perception/cam_snap.py agentview /tmp/lowered_agent.png; cat guarded_move_receipts/receipt.jsonl

# openrua op 15
cat > grasp.json <<'EOF'
{"steps":[{"type":"gripper","position":0.0,"effort":20,"min_gap_m":0.005,"max_gap_m":0.070,"checkpoint_cameras":["agentview","birdview"]}]}
EOF
python3 tools/action/guarded_move.py grasp.json

# openrua op 16
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/cam_snap.py birdview /tmp/grasped.png

# openrua op 17
cat > lift.json <<'EOF'
{"steps":[{"type":"ik_fjt","seconds":3.0,"target":{"frame_id":"world","position":[-0.156,0.090,1.08],"quaternion":[0.92388,0.38268,0,0],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.02},"seeds":[[0.211214,0.714577,-0.007960,-2.493686,-0.078155,3.208451,0.283189]],"checkpoint_cameras":["birdview","agentview"]}]}
EOF
python3 tools/action/guarded_move.py lift.json

# openrua op 18
python3 tools/perception/cam_snap.py birdview /tmp/lifted_bird.png; python3 tools/perception/cam_snap.py agentview /tmp/lifted_agent.png;

# openrua op 19
python3 tools/perception/px2world.py birdview 398 182; python3 tools/perception/px2world.py birdview 372 359

# openrua op 20
cat > transfer.json <<'EOF'
{"steps":[{"type":"ik_fjt","seconds":4.0,"target":{"frame_id":"world","position":[0.140,0.072,1.08],"quaternion":[1,0,0,0],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.025},"seeds":[[0.211214,0.714577,-0.007960,-2.493686,-0.078155,3.208451,0.283189]],"checkpoint_cameras":["birdview","agentview"]}]}
EOF
python3 tools/action/guarded_move.py transfer.json

# openrua op 21
python3 tools/perception/cam_snap.py birdview /tmp/transferred.png; python3 tools/perception/cam_snap.py agentview /tmp/transferred_agent.png;

# openrua op 22
cat > seat_stage1.json <<'EOF'
{"steps":[{"type":"ik_fjt","seconds":3.0,"target":{"frame_id":"world","position":[0.140,0.072,0.990],"quaternion":[1,0,0,0],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.02},"seeds":[[0.0,0.5,0.0,-2.45,0.0,3.2,0.28]],"checkpoint_cameras":["birdview","agentview"]}]}
EOF
python3 tools/action/guarded_move.py seat_stage1.json

# openrua op 23
python3 tools/perception/cam_snap.py agentview /tmp/seat1.png; python3 tools/perception/cam_snap.py birdview /tmp/seat1bird.png

# openrua op 24
python3 tools/perception/px2world.py birdview 372 359; python3 tools/perception/px2world.py birdview 364 363

# openrua op 25
cat > seat_final.json <<'EOF'
{"steps":[{"type":"ik_fjt","seconds":3.0,"target":{"frame_id":"world","position":[0.153,0.088,0.924],"quaternion":[1,0,0,0],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.025},"seeds":[[0.0,0.5,0.0,-2.45,0.0,3.2,0.28]],"checkpoint_cameras":["birdview","agentview"]}]}
EOF
python3 tools/action/guarded_move.py seat_final.json

# openrua op 26
cat > release.json <<'EOF'
{"steps":[{"type":"release","position":0.04,"effort":20,"checkpoint_cameras":["birdview","agentview"]}]}
EOF
python3 tools/action/guarded_move.py release.json

# openrua op 27
python3 tools/perception/cam_snap.py birdview /tmp/released.png; python3 tools/perception/cam_snap.py agentview /tmp/released_agent.png

# openrua op 28
cat > retract.json <<'EOF'
{"steps":[{"type":"ik_fjt","seconds":3.0,"target":{"frame_id":"world","position":[0.153,0.088,1.08],"quaternion":[1,0,0,0],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.025},"seeds":[[0.0,0.5,0.0,-2.45,0.0,3.2,0.28]],"checkpoint_cameras":["birdview","agentview"]}]}
EOF
python3 tools/action/guarded_move.py retract.json

# openrua op 29
python3 tools/perception/cam_snap.py birdview /tmp/final_bird.png; python3 tools/perception/cam_snap.py agentview /tmp/final_agent.png

# openrua op 30
cat > clear.json <<'EOF'
{"steps":[{"type":"ik_fjt","seconds":3.0,"target":{"frame_id":"world","position":[0.153,0.088,1.28],"quaternion":[1,0,0,0],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.03},"seeds":[[0.0,0.5,0.0,-2.45,0.0,3.2,0.28]],"checkpoint_cameras":["birdview","agentview"]}]}
EOF
python3 tools/action/guarded_move.py clear.json

# openrua op 31
python3 tools/perception/cam_snap.py birdview /tmp/clear_bird.png; python3 tools/perception/cam_snap.py agentview /tmp/clear_agent.png
