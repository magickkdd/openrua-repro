#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; printf '\n-- files --\n'; rg --files -g '!*~' | head -200; printf '\n-- dirs --\n'; find . -maxdepth 2 -type d -print

# openrua op 1
cat README.md; printf '\n-- machine --\n'; cat machine.yaml; printf '\n-- machine doc --\n'; cat docs/10-machine.md; printf '\n-- perception --\n'; cat docs/20-perception.md; printf '\n-- action --\n'; cat docs/30-action.md; printf '\n-- patterns --\n'; cat docs/40-patterns.md; printf '\n-- tools --\n'; cat tools/README.md

# openrua op 2
printf '%s\n' '-- cameras/topics hints --'; rg -n "camera|simulation|guarded|plan.json|ik_fjt|wrench|checkpoint|object|cube|world" machine.yaml docs/20-perception.md docs/30-action.md docs/40-patterns.md tools/README.md | head -240; printf '%s\n' '-- require flag --'; ls -la; printf '%s\n' '-- live topics --'; ros2 topic list

# openrua op 3
sed -n '90,145p' machine.yaml; sed -n '1,230p' docs/30-action.md; printf '\n-- guarded source schema --\n'; sed -n '1,280p' tools/action/guarded_move.py

# openrua op 4
sed -n '1,180p' tools/action/guarded_move.py; printf '\n-- camera snapshot --\n'; python3 tools/perception/cam_snap.py birdview /tmp/bird.png --depth

# openrua op 5
python3 tools/perception/cam_snap.py birdview /tmp/bird_color.png; python3 tools/perception/cam_snap.py frontview /tmp/front_color.png; python3 tools/perception/cam_snap.py sideview /tmp/side_color.png

# openrua op 6
cat > open_plan.json <<'EOF'
{
  "checkpoint_cameras": ["birdview", "frontview"],
  "steps": [
    {"type": "gripper", "arm": "", "position": 0.04, "effort": 30.0, "max_gap_m": 0.08}
  ]
}
EOF
python3 tools/action/guarded_move.py open_plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 7
cat > approach_plan.json <<'EOF'
{
  "checkpoint_cameras": ["birdview", "frontview"],
  "steps": [
    {
      "type": "ik_fjt",
      "arm": "",
      "target": {
        "frame_id": "world",
        "position": {"x": 0.0014, "y": 0.0224, "z": 0.98},
        "quaternion": {"x": 0.018, "y": 0.999, "z": 0.003, "w": 0.048},
        "group": "panda_arm",
        "hand_frame": "panda_hand",
        "tolerance_m": 0.03
      },
      "seeds": [[0.0112,0.2264,-0.0122,-2.6344,0.0341,2.9578,-2.3535]],
      "seconds": 4.0
    }
  ]
}
EOF
python3 tools/action/guarded_move.py approach_plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 8
cat > approach_plan.json <<'EOF'
{
  "checkpoint_cameras": ["birdview", "frontview"],
  "steps": [
    {
      "type": "ik_fjt",
      "arm": "",
      "target": {
        "frame_id": "world",
        "position": [0.0014, 0.0224, 0.98],
        "quaternion": [0.018, 0.999, 0.003, 0.048],
        "group": "panda_arm",
        "hand_frame": "panda_hand",
        "tolerance_m": 0.03
      },
      "seeds": [[0.0112,0.2264,-0.0122,-2.6344,0.0341,2.9578,-2.3535]],
      "seconds": 4.0
    }
  ]
}
EOF
python3 tools/action/guarded_move.py approach_plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 9
cat > descend_plan.json <<'EOF'
{
  "checkpoint_cameras": ["birdview", "frontview"],
  "steps": [
    {
      "type": "ik_fjt",
      "arm": "",
      "target": {
        "frame_id": "world",
        "position": [0.0014, 0.0224, 0.94],
        "quaternion": [0.018, 0.999, 0.003, 0.048],
        "group": "panda_arm",
        "hand_frame": "panda_hand",
        "tolerance_m": 0.02
      },
      "seeds": [[-1.2026,1.6689,1.2613,-1.9929,-1.8638,1.8766,-1.4686]],
      "seconds": 2.5
    }
  ]
}
EOF
python3 tools/action/guarded_move.py descend_plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 10
cat > grasp_plan.json <<'EOF'
{
  "checkpoint_cameras": ["birdview", "frontview"],
  "steps": [
    {"type": "gripper", "arm": "", "position": 0.0, "effort": 30.0, "min_gap_m": 0.025, "max_gap_m": 0.06}
  ]
}
EOF
python3 tools/action/guarded_move.py grasp_plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 11
cat > lift_plan.json <<'EOF'
{
  "checkpoint_cameras": ["birdview", "frontview", "sideview"],
  "steps": [
    {
      "type": "ik_fjt",
      "arm": "",
      "target": {
        "frame_id": "world",
        "position": [0.0014, 0.0224, 1.08],
        "quaternion": [0.018, 0.999, 0.003, 0.048],
        "group": "panda_arm",
        "hand_frame": "panda_hand",
        "tolerance_m": 0.025
      },
      "seeds": [[-1.1789,1.7135,1.2019,-1.9365,-1.9178,1.9249,-1.4733]],
      "seconds": 3.0
    }
  ]
}
EOF
python3 tools/action/guarded_move.py lift_plan.json; cat guarded_move_receipts/receipt.jsonl

# openrua op 12
sed -n '1,220p' tools/perception/rgbd_measure.py | head -180; sed -n '98,116p' docs/40-patterns.md

# openrua op 13
python3 tools/perception/rgbd_measure.py birdview --name red_cube --color red --min-points 20 --out /tmp/lift_overlay.png --json /tmp/lift_measure.json; cat /tmp/lift_measure.json

# openrua op 14
python3 tools/perception/rgbd_measure.py frontview --name red_cube --color red --min-points 5 --out /tmp/front_lift_overlay.png --json /tmp/front_lift_measure.json; cat /tmp/front_lift_measure.json

# openrua op 15
python3 tools/perception/rgbd_measure.py sideview --name red_cube --color red --roi 250 230 310 340 --min-points 10 --out /tmp/side_lift_overlay.png --json /tmp/side_lift_measure.json; cat /tmp/side_lift_measure.json

# openrua op 16
ros2 topic echo /joint_states --once | sed -n '/name:/,/velocity:/p'; printf '\n-- lift measurement --\n'; cat /tmp/side_lift_measure.json | tr -d '\n'

# openrua op 17
python3 tools/perception/px2world.py birdview 326 294; python3 tools/perception/px2world.py birdview 326 286; python3 tools/perception/px2world.py frontview 326 294; printf '\n-- joint state --\n'; ros2 topic echo /joint_states --once; printf '\n-- tf hand --\n'; ros2 run tf2_ros tf2_echo world panda_hand
