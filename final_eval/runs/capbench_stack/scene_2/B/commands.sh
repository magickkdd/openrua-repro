#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.yaml' -g '*.json' | head -200

# openrua op 1
cat README.md && printf '\n--- MACHINE ---\n' && cat machine.yaml && printf '\n--- TOOLS ---\n' && cat tools/README.md && printf '\n--- DOCS ---\n' && cat docs/10-machine.md docs/20-perception.md docs/30-action.md docs/40-patterns.md

# openrua op 2
ls -la; rg -n 'require_skill|camera|workspace|safety|limit|guarded|skill' machine.yaml docs tools/README.md; ros2 topic list; ros2 action list; ros2 service list

# openrua op 3
sed -n '88,145p' machine.yaml; sed -n '1,130p' tools/README.md; sed -n '1,240p' tools/skill_runner.py; sed -n '1,220p' tools/perception/cam_snap.py; ls require_skill_runner 2>/dev/null || true

# openrua op 4
sed -n '1,140p' docs/30-action.md; sed -n '1,160p' tools/action/guarded_move.py; sed -n '1,130p' tools/perception/rgbd_measure.py; sed -n '1,120p' tools/skill_runner.py; python3 tools/perception/cam_snap.py birdview bird.png && python3 tools/perception/cam_snap.py frontview front.png && python3 tools/perception/cam_snap.py birdview bird_depth.png --depth

# openrua op 5
python3 tools/perception/rgbd_measure.py --help; rg -n 'Plan|steps|type.*ik_fjt|guards|min_gap|orientation|target' tools/action/guarded_move.py | head -90; sed -n '1,110p' docs/20-perception.md; ros2 topic echo /joint_states --once

# openrua op 6
cat > /tmp/cubes.json <<'EOF'
{"camera":"birdview","min_points":25,"targets":[{"name":"red_cube","color":"red"},{"name":"green_cube","color":"green"}]}
EOF
python3 tools/perception/rgbd_measure.py --spec /tmp/cubes.json --out /tmp/cubes_overlay.png --json /tmp/cubes.json.out; cat /tmp/cubes.json.out; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 7
python3 tools/perception/rgbd_measure.py frontview --color red --min-points 5 --out /tmp/front_red.png; python3 tools/perception/rgbd_measure.py agentview --color red --min-points 5; python3 tools/perception/rgbd_measure.py agentview --color green --min-points 5;

# openrua op 8
sleep 2; ros2 topic echo /joint_states --once | sed -n '1,38p'; sed -n '45,105p' tools/action/guarded_move.py; sed -n '1,120p' tools/perception/checkpoint_compare.py

# openrua op 9
cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["agentview", "birdview"],
  "steps": [
    {"type": "gripper", "position": 0.04, "effort": 30.0, "min_gap_m": 0.07}
  ]
}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 10
cat guarded_move_receipts/receipt.jsonl; cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["agentview", "birdview"],
  "steps": [
    {
      "type": "ik_fjt",
      "target": {
        "frame_id": "world",
        "position": [-0.1563, -0.0063, 1.00],
        "quaternion": [-0.021, 0.999, -0.001, 0.039],
        "group": "panda_arm",
        "hand_frame": "panda_hand",
        "tolerance_m": 0.025
      },
      "seeds": [[0.02432, 0.21128, -0.00194, -2.66398, -0.00910, 2.95243, -2.36661]],
      "seconds": 4.0
    }
  ]
}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 11
cat guarded_move_receipts/receipt.jsonl; sed -n '1,180p' tools/lib/robot_client.py | rg -n 'solve_ik|seed|orientation|IK' -C 4; sed -n '1,150p' tools/action/ik_move.py; ros2 service call /compute_ik moveit_msgs/srv/GetPositionIK "{}"

# openrua op 12
PYTHONPATH=tools/lib python3 - <<'PY'
from robot_client import RobotClient
c=RobotClient()
print(c.transform('world','panda_hand'))
print(c.joint_state())
c.close()
PY

# openrua op 13
which python3; head -1 $(which python3); /usr/bin/python3 -c 'import rclpy; print(rclpy.__file__)'

# openrua op 14
PYTHONPATH="$PWD/tools/lib:$PYTHONPATH" python3 - <<'PY'
from robot_client import RobotClient
c=RobotClient()
print(c.transform('world','panda_hand'))
print(c.joint_state())
c.close()
PY

# openrua op 15
cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["agentview", "birdview"],
  "steps": [
    {
      "type": "ik_fjt",
      "target": {
        "frame_id": "world",
        "position": [-0.1563, -0.0063, 1.05],
        "quaternion": [-0.021, 0.999, -0.001, 0.039],
        "group": "panda_arm",
        "hand_frame": "panda_hand",
        "tolerance_m": 0.03
      },
      "seeds": [
        [0.02432, 0.21128, -0.00194, -2.66398, -0.00910, 2.95243, -2.36661],
        [0.02432, 0.21128, -0.00194, -2.66398, -0.00910, 2.95243, 0.5],
        [0.02432, 0.21128, -0.00194, -2.66398, 0.00910, 2.95243, -0.5]
      ],
      "seconds": 4.0
    }
  ]
}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 16
cat guarded_move_receipts/receipt.jsonl; cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["agentview", "birdview"],
  "steps": [
    {
      "type": "ik_fjt",
      "target": {
        "frame_id": "world",
        "position": [-0.1563, -0.0063, 0.932],
        "quaternion": [-0.021, 0.999, -0.001, 0.039],
        "group": "panda_arm",
        "hand_frame": "panda_hand",
        "tolerance_m": 0.025
      },
      "seeds": [[0.02432, 0.21128, -0.00194, -2.66398, -0.00910, 2.95243, -2.36661]],
      "seconds": 4.0
    }
  ]
}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 17
cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["agentview", "frontview"],
  "steps": [
    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.025, "max_gap_m": 0.065}
  ]
}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 18
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/rgbd_measure.py agentview --color red --min-points 30; python3 tools/perception/rgbd_measure.py agentview --color green --min-points 30; ros2 topic echo /joint_states --once | sed -n '1,45p'; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 19
cat > plan.json <<'EOF'
{"checkpoint_cameras":["agentview","birdview"],"steps":[{"type":"gripper","position":0.04,"effort":30.0,"min_gap_m":0.07}]}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 20
cat guarded_move_receipts/receipt.jsonl; ros2 topic echo /joint_states --once | rg -A4 'panda_right_finger_joint1'

# openrua op 21
cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["agentview", "frontview"],
  "steps": [
    {
      "type": "ik_fjt",
      "target": {
        "frame_id": "world",
        "position": [-0.1563, -0.0063, 1.05],
        "quaternion": [-0.021, 0.999, -0.001, 0.039],
        "group": "panda_arm",
        "hand_frame": "panda_hand",
        "tolerance_m": 0.03
      },
      "seeds": [
        [-0.01618, 0.73856, -0.00107, -2.52822, -0.01140, 3.34464, -2.38484],
        [-0.01618, 0.73856, -0.00107, -2.52822, -0.01140, 3.34464, 0.5]
      ],
      "seconds": 4.0
    }
  ]
}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 22
python3 tools/perception/rgbd_measure.py agentview --color red --min-points 30; python3 tools/perception/rgbd_measure.py frontview --color red --min-points 30;

# openrua op 23
sed -n '85,165p' tools/action/guarded_move.py; ros2 topic echo /joint_states --once | sed -n '12,34p';

# openrua op 24
cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["agentview", "birdview"],
  "steps": [
    {
      "type": "ik_fjt",
      "target": {
        "frame_id": "world",
        "position": [-0.0471, -0.1010, 1.05],
        "quaternion": [-0.021, 0.999, -0.001, 0.039],
        "group": "panda_arm",
        "hand_frame": "panda_hand",
        "tolerance_m": 0.03
      },
      "seeds": [
        [1.45093, -1.60811, -1.82727, -2.57038, -1.86968, 1.72484, -1.49306],
        [1.45093, -1.60811, -1.82727, -2.57038, -1.86968, 1.72484, 0.5]
      ],
      "seconds": 4.0
    }
  ]
}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 25
cat guarded_move_receipts/receipt.jsonl; cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["agentview", "frontview"],
  "steps": [
    {
      "type": "ik_fjt",
      "target": {
        "frame_id": "world",
        "position": [-0.0551, -0.1010, 0.930],
        "quaternion": [-0.021, 0.999, -0.001, 0.039],
        "group": "panda_arm",
        "hand_frame": "panda_hand",
        "tolerance_m": 0.025
      },
      "seeds": [[1.45093, -1.60811, -1.82727, -2.57038, -1.86968, 1.72484, -1.49306]],
      "seconds": 4.0
    }
  ]
}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 26
cat guarded_move_receipts/receipt.jsonl; ros2 topic echo /joint_states --once | sed -n '12,37p'; python3 tools/perception/rgbd_measure.py agentview --color red --min-points 30;

# openrua op 27
ros2 topic echo /joint_states --once; python3 tools/perception/rgbd_measure.py agentview --color green --min-points 30; python3 tools/perception/rgbd_measure.py birdview --color red --min-points 10

# openrua op 28
timeout 3 ros2 run tf2_ros tf2_echo world panda_hand

# openrua op 29
cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["agentview", "frontview"],
  "steps": [
    {
      "type": "ik_fjt",
      "target": {
        "frame_id": "world",
        "position": [-0.056, -0.102, 1.05],
        "quaternion": [-0.056, 0.998, -0.002, 0.040],
        "group": "panda_arm",
        "hand_frame": "panda_hand",
        "tolerance_m": 0.03
      },
      "seeds": [[0.51084, 0.98849, -0.55772, -2.05680, 1.38846, 2.69141, 2.66471]],
      "seconds": 4.0
    }
  ]
}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 30
sed -n '1,45p' tools/action/guarded_move.py; sed -n '160,215p' tools/action/guarded_move.py; sed -n '1,180p' tools/action/gripper_cmd.py; ros2 run tf2_ros tf2_echo world panda_hand
