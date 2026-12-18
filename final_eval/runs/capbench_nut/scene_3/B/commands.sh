#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200

# openrua op 1
cat README.md && printf '\n--- machine ---\n' && cat machine.yaml && printf '\n--- machine doc ---\n' && cat docs/10-machine.md && printf '\n--- perception ---\n' && cat docs/20-perception.md && printf '\n--- action ---\n' && cat docs/30-action.md && printf '\n--- patterns ---\n' && cat docs/40-patterns.md && printf '\n--- tools ---\n' && cat tools/README.md

# openrua op 2
ls -la; rg -n "simulation:|require_skill_runner|safety|plan.json|Skill|skill" machine.yaml docs/30-action.md docs/40-patterns.md tools/README.md tools/skill_runner.py; sed -n '1,240p' tools/skill_runner.py; sed -n '1,240p' tools/action/guarded_move.py

# openrua op 3
sed -n '90,180p' machine.yaml; sed -n '1,150p' docs/40-patterns.md; sed -n '1,240p' docs/20-perception.md; sed -n '1,240p' tools/perception/cam_snap.py; ros2 topic list

# openrua op 4
sed -n '1,140p' machine.yaml; python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py agentview /tmp/agent.png && ros2 topic echo /joint_states --once && ros2 action list

# openrua op 5
sed -n '1,180p' tools/perception/rgbd_measure.py; sed -n '1,170p' tools/skill_runner.py; sed -n '1,170p' tools/lib/robot_client.py; sed -n '1,100p' docs/30-action.md

# openrua op 6
cat > /tmp/measure.json <<'EOF'
{"camera":"birdview","min_points":10,"targets":[{"name":"nut","roi":[370,145,455,225]},{"name":"peg","roi":[350,330,400,390]}]}
EOF
python3 tools/perception/rgbd_measure.py --spec /tmp/measure.json --out /tmp/measure.png --json /tmp/measure-result.json; cat /tmp/measure-result.json

# openrua op 7
cat > /tmp/measure.json <<'EOF'
{"camera":"birdview","min_points":10,"targets":[{"name":"nut","roi":[370,145,455,225],"color":"orange"},{"name":"peg","roi":[350,330,400,390],"color":"orange"}]}
EOF
python3 tools/perception/rgbd_measure.py --spec /tmp/measure.json --out /tmp/measure2.png --json /tmp/measure-result2.json; cat /tmp/measure-result2.json

# openrua op 8
sed -n '1,120p' tools/action/guarded_move.py; sed -n '70,110p' docs/30-action.md; python3 tools/perception/cam_snap.py frontview /tmp/front.png

# openrua op 9
rg -n "hand_frame|tcp_offset|quaternion|target.*position|orientation" docs/30-action.md docs/20-perception.md tools/action/guarded_move.py tools/action/ik_move.py tools/lib/robot_client.py | head -70; sed -n '1,120p' tools/action/ik_move.py; rg -n "def transform|def joint|def fk_error" tools/lib/robot_client.py

# openrua op 10
sed -n '140,220p' tools/lib/robot_client.py; sed -n '1,100p' tools/action/gripper_cmd.py

# openrua op 11
python3 - <<'PY'
import sys,time
sys.path.insert(0,'tools/lib')
from robot_client import RobotClient
c=RobotClient(); c.spin(1)
print('hand',c.transform('world','panda_hand'))
print('joints',c.joints(c.manifest_entry('joint_trajectory')['joints']))
print('wrench',c.wrench())
c.close()
PY

# openrua op 12
cat > plan.json <<'EOF'
{
  "steps": [
    {
      "type": "ik_fjt",
      "target": {
        "frame_id": "world",
        "position": [-0.109, 0.181, 1.103],
        "quaternion": [1.0, 0.0, 0.0, 0.0],
        "group": "panda_arm",
        "hand_frame": "panda_hand",
        "tolerance_m": 0.03
      },
      "seeds": [[0.0, -1.585, 0.0, -2.645, 0.0, 1.0, 0.785]],
      "seconds": 4.0
    }
  ]
}
EOF
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl

# openrua op 13
python3 tools/perception/cam_snap.py birdview /tmp/bird_after_approach.png && python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/wrist.png

# openrua op 14
cat > plan.json <<'EOF'
{
  "steps": [
    {
      "type": "ik_fjt",
      "target": {
        "frame_id": "world",
        "position": [-0.109, 0.181, 0.960],
        "quaternion": [1.0, 0.0, 0.0, 0.0],
        "group": "panda_arm",
        "hand_frame": "panda_hand",
        "tolerance_m": 0.025
      },
      "seeds": [[0.134058, 0.284313, 0.226705, -2.441638, -0.152847, 2.714644, 1.276663]],
      "seconds": 3.0
    }
  ]
}
EOF
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl && python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/wrist_lower.png && python3 tools/perception/cam_snap.py birdview /tmp/bird_lower.png

# openrua op 15
cat > plan.json <<'EOF'
{
  "steps": [
    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.025, "max_gap_m": 0.075}
  ]
}
EOF
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl

# openrua op 16
python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/wrist_closed.png && python3 tools/perception/cam_snap.py birdview /tmp/bird_closed.png && python3 tools/action/gripper_cmd.py closed

# openrua op 17
cat > plan.json <<'EOF'
{"steps":[{"type":"gripper","position":0.04,"effort":30.0}]}
EOF
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl

# openrua op 18
cat > plan.json <<'EOF'
{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[-0.109,0.181,0.935],"quaternion":[1.0,0.0,0.0,0.0],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.025},"seeds":[[0.234139,0.695866,0.083808,-2.304723,-0.361238,2.989161,1.441317]],"seconds":2.5}]}
EOF
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl && python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/wrist_grasp2.png

# openrua op 19
cat > plan.json <<'EOF'
{"steps":[{"type":"gripper","position":0.0,"effort":30.0,"min_gap_m":0.015,"max_gap_m":0.07}]}
EOF
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl && python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/wrist_closed2.png && python3 tools/perception/cam_snap.py birdview /tmp/bird_closed2.png

# openrua op 20
python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/wrist_closed2.png && python3 tools/perception/cam_snap.py birdview /tmp/bird_closed2.png

# openrua op 21
python3 tools/perception/px2world.py birdview 435 184; python3 tools/perception/px2world.py birdview 410 184; python3 tools/perception/px2world.py birdview 375 365

# openrua op 22
cat > plan.json <<'EOF'
{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[-0.109,0.181,0.955],"quaternion":[1.0,0.0,0.0,0.0],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.025},"seeds":[[0.256593,0.769638,0.059504,-2.265478,-0.368814,3.026558,1.451339]],"seconds":2.0}]}
EOF
python3 tools/action/guarded_move.py plan.json && python3 tools/perception/cam_snap.py birdview /tmp/bird_liftcheck.png && python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/wrist_liftcheck.png

# openrua op 23
cat > plan.json <<'EOF'
{"steps":[{"type":"gripper","position":0.04,"effort":30.0}]}
EOF
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl

# openrua op 24
cat > plan.json <<'EOF'
{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[-0.109,0.181,1.103],"quaternion":[1.0,0.0,0.0,0.0],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.03},"seeds":[[0.256593,0.769638,0.059504,-2.265478,-0.368814,3.026558,1.451339]],"seconds":3.0}]}
EOF
python3 tools/action/guarded_move.py plan.json && python3 tools/perception/cam_snap.py birdview /tmp/bird_clear.png && cat > /tmp/measure.json <<'EOF'
{"camera":"birdview","min_points":10,"targets":[{"name":"nut_frame","roi":[380,155,430,210],"color":"orange"},{"name":"nut_handle","roi":[425,165,450,205],"color":"orange"},{"name":"peg_top","roi":[365,355,385,378],"color":"orange"}]}
EOF
python3 tools/perception/rgbd_measure.py --spec /tmp/measure.json --out /tmp/measure3.png --json /tmp/measure3.json && cat /tmp/measure3.json

# openrua op 25
cat > plan.json <<'EOF'
{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[-0.082,0.167,1.103],"quaternion":[1.0,0.0,0.0,0.0],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.025},"seeds":[[0.256593,0.769638,0.059504,-2.265478,-0.368814,3.026558,1.451339]],"seconds":3.0}]}
EOF
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl && python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/wrist_center.png

# openrua op 26
cat > plan.json <<'EOF'
{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[-0.082,0.167,0.950],"quaternion":[1.0,0.0,0.0,0.0],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.02},"seeds":[[0.011951,0.333099,0.299213,-2.369833,-0.217976,2.679653,1.276748]],"seconds":2.5}]}
EOF
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl && python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/wrist_center_low.png

# openrua op 27
cat > plan.json <<'EOF'
{"steps":[{"type":"gripper","position":0.0,"effort":30.0,"min_gap_m":0.025,"max_gap_m":0.070}]}
EOF
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl

# openrua op 28
python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/wrist_fail3.png && python3 tools/perception/cam_snap.py birdview /tmp/bird_fail3.png

# openrua op 29
cat > plan.json <<'EOF'
{"steps":[{"type":"gripper","position":0.04,"effort":30.0}]}
EOF
python3 tools/action/guarded_move.py plan.json && cat > plan.json <<'EOF'
{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[-0.082,0.167,0.935],"quaternion":[1.0,0.0,0.0,0.0],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.02},"seeds":[[0.134973,0.754211,0.126735,-2.215470,-0.460715,2.945678,1.466038]],"seconds":2.5}]}
EOF
python3 tools/action/guarded_move.py plan.json && cat guarded_move_receipts/receipt.jsonl && python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/wrist_lower_center.png
