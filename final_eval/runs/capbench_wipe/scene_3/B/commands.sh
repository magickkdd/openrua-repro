#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200

# openrua op 1
cat README.md && printf '\n--- MACHINE ---\n' && cat docs/10-machine.md && printf '\n--- PERCEPTION ---\n' && cat docs/20-perception.md && printf '\n--- ACTION ---\n' && cat docs/30-action.md && printf '\n--- PATTERNS ---\n' && cat docs/40-patterns.md && printf '\n--- TOOL README ---\n' && cat tools/README.md && printf '\n--- MACHINE YAML ---\n' && cat machine.yaml

# openrua op 2
ls -la && rg --files tools && rg -n "skill.json|skill-runner|wipe|guarded_move|camera" docs tools/README.md

# openrua op 3
sed -n '1,125p' tools/README.md && sed -n '1,240p' tools/skill_runner.py && ros2 topic list

# openrua op 4
python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py frontview /tmp/front.png && python3 tools/perception/cam_snap.py sideview /tmp/side.png

# openrua op 5
sed -n '1,125p' docs/40-patterns.md; sed -n '1,230p' docs/30-action.md; sed -n '1,180p' tools/action/guarded_move.py; sed -n '1,160p' tools/perception/rgbd_measure.py; test -e require_skill_runner && echo SKILL_ONLY || echo DIRECT_ALLOWED

# openrua op 6
python3 tools/perception/rgbd_measure.py birdview --roi 235 300 375 360 --hsv-lo 5 45 15 --hsv-hi 35 255 145 --min-points 20 --out /tmp/spill-overlay.png --json /tmp/spill-measure.json

# openrua op 7
sed -n '155,220p' tools/perception/rgbd_measure.py; sed -n '370,415p' tools/perception/rgbd_measure.py; sed -n '1,140p' docs/30-action.md

# openrua op 8
sed -n '350,375p' tools/perception/rgbd_measure.py;

# openrua op 9
cat > /tmp/spill-spec.json <<'EOF'
{"camera":"birdview","min_points":20,"targets":[{"name":"brown_spill","roi":[235,300,375,360],"hsv":[[[5,45,15],[35,255,145]]]}]}
EOF
python3 tools/perception/rgbd_measure.py --spec /tmp/spill-spec.json --out /tmp/spill-overlay.png --json /tmp/spill-measure.json && cat /tmp/spill-measure.json

# openrua op 10
sed -n '1,115p' tools/action/guarded_move.py; sed -n '115,235p' tools/action/guarded_move.py;

# openrua op 11
ros2 topic echo /joint_states --once; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 12
python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/wrist.png

# openrua op 13
cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["birdview", "robot0_eye_in_hand"],
  "steps": [
    {
      "type": "ik_fjt",
      "target": {
        "frame_id": "world",
        "position": {"x": 0.14, "y": -0.064, "z": 1.12},
        "quaternion": {"x": -0.014, "y": 0.999, "z": 0.0, "w": 0.043},
        "group": "panda_arm",
        "tolerance_m": 0.015,
        "hand_frame": "panda_hand"
      },
      "seconds": 4.0
    }
  ]
}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 14
rg -n '"position"|quaternion|plan.json' docs/30-action.md docs/40-patterns.md | tail -35; cat guarded_move_receipts/receipt.jsonl

# openrua op 15
rg -n 'def solve_ik|position.*target|orientation' tools/lib/robot_client.py tools/action/ik_move.py

# openrua op 16
sed -n '155,180p' tools/lib/robot_client.py

# openrua op 17
cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["birdview", "robot0_eye_in_hand"],
  "steps": [
    {
      "type": "ik_fjt",
      "target": {
        "frame_id": "world",
        "position": [0.14, -0.064, 1.12],
        "quaternion": [-0.014, 0.999, 0.0, 0.043],
        "group": "panda_arm",
        "tolerance_m": 0.015,
        "hand_frame": "panda_hand"
      },
      "seconds": 4.0
    }
  ]
}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 18
cat guarded_move_receipts/receipt.jsonl;

# openrua op 19
cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["birdview", "robot0_eye_in_hand"],
  "steps": [
    {
      "type": "ik_fjt",
      "target": {
        "frame_id": "world",
        "position": [0.14, -0.064, 1.12],
        "quaternion": [-0.014, 0.999, 0.0, 0.043],
        "group": "panda_arm",
        "tolerance_m": 0.015,
        "hand_frame": "panda_hand"
      },
      "seeds": [[0.00686, 0.20685, 0.01176, -2.62804, -0.00929, 2.92001, -2.35621]],
      "seconds": 4.0
    }
  ]
}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 20
cat guarded_move_receipts/receipt.jsonl && ls guarded_move_receipts

# openrua op 21
cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["birdview", "robot0_eye_in_hand"],
  "steps": [
    {
      "type": "ik_fjt",
      "target": {
        "frame_id": "world",
        "position": [0.14, -0.064, 0.92],
        "quaternion": [-0.014, 0.999, 0.0, 0.043],
        "group": "panda_arm",
        "tolerance_m": 0.015,
        "hand_frame": "panda_hand"
      },
      "seeds": [[-0.11640, 0.37333, 0.00199, -2.23979, 0.02400, 2.69833, -2.52005]],
      "seconds": 3.0,
      "guards": {"max_wrench_delta_N": 2.0}
    }
  ]
}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 22
cat guarded_move_receipts/receipt.jsonl | tail -1

# openrua op 23
python3 tools/perception/cam_snap.py birdview /tmp/current-bird.png && python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/current-wrist.png

# openrua op 24
cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["birdview", "robot0_eye_in_hand"],
  "steps": [
    {
      "type": "ik_fjt",
      "target": {
        "frame_id": "world",
        "position": [0.14, -0.064, 0.895],
        "quaternion": [-0.014, 0.999, 0.0, 0.043],
        "group": "panda_arm",
        "tolerance_m": 0.015,
        "hand_frame": "panda_hand"
      },
      "seeds": [[-0.12112, 0.89484, 0.00908, -2.04208, 0.03386, 3.02214, -2.53340]],
      "seconds": 3.0
    }
  ]
}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 25
cat guarded_move_receipts/receipt.jsonl | tail -1; ros2 topic echo /joint_states --once | head -28

# openrua op 26
python3 tools/perception/cam_snap.py birdview /tmp/afterfailed.png && python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/wristfailed.png

# openrua op 27
cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["birdview"],
  "steps": [
    {
      "type": "ik_fjt",
      "target": {
        "frame_id": "world",
        "position": [0.14, -0.064, 0.895],
        "quaternion": [-0.014, 0.999, 0.0, 0.043],
        "group": "panda_arm",
        "tolerance_m": 0.015,
        "hand_frame": "panda_hand"
      },
      "seeds": [[-0.33302, 0.99318, 0.11399, -1.98641, -0.62448, 3.48691, -2.03966]],
      "seconds": 5.0
    }
  ]
}
EOF
python3 tools/action/guarded_move.py plan.json

# openrua op 28
ros2 topic echo /joint_states --once | sed -n '1,28p'; cat guarded_move_receipts/receipt.jsonl | tail -1

# openrua op 29
cat > plan.json <<'EOF'
{
  "checkpoint_cameras": ["birdview"],
  "steps": [
    {
      "type": "ik_fjt",
      "target": {
        "frame_id": "world",
        "position": [0.14, -0.064, 0.895],
        "quaternion": [-0.014, 0.999, 0.0, 0.043],
        "group": "panda_arm",
        "tolerance_m": 0.02,
        "hand_frame": "panda_hand"
      },
      "seeds": [[-0.32704, 0.99257, 0.11022, -1.98821, -0.60967, 3.48993, -2.05028]],
      "seconds": 8.0
    }
  ]
}
EOF
python3 tools/action/guarded_move.py plan.json
