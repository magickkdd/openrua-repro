#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g '*' | head -200

# openrua op 1
cat README.md && printf '\n--- MACHINE ---\n' && cat machine.yaml && printf '\n--- MACHINE DOC ---\n' && cat docs/10-machine.md && printf '\n--- PERCEPTION ---\n' && cat docs/20-perception.md && printf '\n--- ACTION ---\n' && cat docs/30-action.md && printf '\n--- TOOLS ---\n' && cat tools/README.md

# openrua op 2
cat docs/40-patterns.md; rg -n "simulation:|camera|safe|guard|plan|skill|force|timeout" machine.yaml docs/30-action.md docs/20-perception.md tools/action/guarded_move.py tools/skill_runner.py; ls -la; ros2 topic list

# openrua op 3
sed -n '94,125p' machine.yaml; sed -n '1,240p' tools/action/guarded_move.py; sed -n '1,160p' tools/perception/rgbd_measure.py;

# openrua op 4
python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py frontview /tmp/front.png && ros2 topic echo /joint_states --once

# openrua op 5
python3 tools/perception/rgbd_measure.py birdview --color red --min-points 10 --json /tmp/red.json --out /tmp/red_overlay.png && python3 tools/perception/rgbd_measure.py birdview --color green --min-points 10 --json /tmp/green.json --out /tmp/green_overlay.png && cat /tmp/red.json /tmp/green.json

# openrua op 6
python3 tools/perception/cam_snap.py agentview /tmp/agent.png; python3 tools/perception/cam_snap.py sideview /tmp/side.png; python3 tools/perception/rgbd_measure.py frontview --color red --min-points 5 --json /tmp/fr.json; python3 tools/perception/rgbd_measure.py frontview --color green --min-points 5 --json /tmp/fg.json; cat /tmp/fr.json /tmp/fg.json

# openrua op 7
cat > /tmp/spec.json <<'EOF'
{"camera":"agentview","min_points":5,"targets":[{"name":"green","color":"green","roi":[235,205,290,260]},{"name":"red","color":"red","roi":[240,245,285,285]}]}
EOF
python3 tools/perception/rgbd_measure.py --spec /tmp/spec.json --json /tmp/measure.json --out /tmp/measure.png; cat /tmp/measure.json; sed -n '1,180p' docs/30-action.md

# openrua op 8
rg -n "def (current|.*pose|.*state|camera|solve_ik|fk|gripper)|quaternion|hand" tools/lib/robot_client.py; python3 - <<'PY'
from tools.lib.robot_client import RobotClient
c=RobotClient(); print('state',c.joint_state()); print('hand',c.tf_pose('world','panda_hand')); c.close()
PY

# openrua op 9
sed -n '1,180p' tools/lib/robot_client.py; cat tools/action/guarded_move.py | sed -n '45,130p'

# openrua op 10
sed -n '115,150p' tools/lib/robot_client.py; sed -n '1,45p' tools/action/guarded_move.py; ls require_skill_runner 2>/dev/null || true;

# openrua op 11
python3 - <<'PY'
from tools.lib.robot_client import RobotClient
c=RobotClient(); c.spin(1); print('joints',c.state['joint']); print('tf',c.transform('world','panda_hand')); c.close()
PY

# openrua op 12
cat > plan.json <<'EOF'
{"steps":[{"type":"gripper","position":0.04,"effort":30.0,"min_gap_m":0.07}]}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 13
cat > plan.json <<'EOF'
{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[-0.005,-0.064,0.99],"quaternion":[-0.028162,0.999150,-0.001535,0.030053],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.025},"seeds":[[0.0303,0.2417,-0.0034,-2.6437,-0.0112,2.9456,-2.3747]],"seconds":4.0}]}
EOF
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 14
cat > plan.json <<'EOF'
{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[-0.005,-0.064,0.965],"quaternion":[-0.028162,0.999150,-0.001535,0.030053],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.015},"seeds":[[-0.1019,0.7071,-0.0081,-2.1222,0.0416,2.8891,-2.5604]],"seconds":2.5}]}
EOF
python3 tools/action/guarded_move.py plan.json && python3 tools/perception/cam_snap.py agentview /tmp/after_down.png

# openrua op 15
cat guarded_move_receipts/receipt.jsonl; python3 - <<'PY'
from tools.lib.robot_client import RobotClient
c=RobotClient(); c.spin(1); names=c.manifest_entry('joint_trajectory')['joints']; print('joints',[x['position'] for x in c.joints(names)]); print('hand',c.transform('world','panda_hand')); print('gripper',c.gripper()); c.close()
PY

# openrua op 16
cat > plan.json <<'EOF'
{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[-0.005,-0.064,0.98],"quaternion":[-0.028160,0.999150,-0.001536,0.030054],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.015},"seeds":[[-0.101892,0.707123,-0.008108,-2.122248,0.041547,2.889127,-2.560366],[0.0303,0.2417,-0.0034,-2.6437,-0.0112,2.9456,-2.3747]],"seconds":2.5}]}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 17
cat > plan.json <<'EOF'
{"steps":[{"type":"gripper","position":0.0,"effort":30.0,"min_gap_m":0.025,"max_gap_m":0.065}]}
EOF
python3 tools/action/guarded_move.py plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 18
cat > plan.json <<'EOF'
{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[-0.005,-0.064,1.025],"quaternion":[-0.028160,0.999150,-0.001536,0.030054],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.02},"seeds":[[-0.1019,0.7071,-0.0081,-2.1222,0.0415,2.8891,-2.5604]],"seconds":3.0}]}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 19
python3 tools/perception/cam_snap.py agentview /tmp/lift.png

# openrua op 20
cat > plan.json <<'EOF'
{"steps":[{"type":"release","position":0.04,"effort":30.0}]}
EOF
python3 tools/action/guarded_move.py plan.json && python3 tools/perception/cam_snap.py agentview /tmp/final.png && python3 tools/perception/rgbd_measure.py --spec /tmp/spec.json --json /tmp/final_measure.json
