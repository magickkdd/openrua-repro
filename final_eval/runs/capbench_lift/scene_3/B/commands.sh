#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.yaml' -g '*.json' -g '*.toml' -g '*.urdf' -g '*.xacro' | head -200 && ls -la

# openrua op 1
cat README.md && cat docs/10-machine.md && cat docs/20-perception.md && cat docs/30-action.md && cat docs/40-patterns.md && cat tools/README.md && cat machine.yaml

# openrua op 2
cat docs/30-action.md; cat docs/40-patterns.md; sed -n '1,240p' tools/README.md; sed -n '1,240p' tools/perception/cam_snap.py; sed -n '1,240p' tools/perception/rgbd_measure.py; sed -n '1,240p' tools/action/ik_move.py;

# openrua op 3
sed -n '1,260p' tools/action/guarded_move.py; python3 tools/skill_runner.py --help; ros2 topic list; ros2 action list

# openrua op 4
sed -n '1,260p' tools/skill_runner.py; sed -n '1,200p' tools/perception/cam_snap.py; sed -n '1,240p' tools/perception/rgbd_measure.py; ros2 topic echo /joint_states --once

# openrua op 5
rg -n "camera_set|camera|def _measure|def _guarded|target|orientation|seed" machine.yaml tools/skill_runner.py tools/perception/cam_snap.py tools/perception/rgbd_measure.py tools/lib/robot_client.py | head -100; python3 tools/perception/cam_snap.py --help; python3 tools/perception/rgbd_measure.py --help;

# openrua op 6
sed -n '260,380p' tools/skill_runner.py; sed -n '1,65p' tools/lib/robot_client.py; sed -n '300,375p' tools/perception/rgbd_measure.py;

# openrua op 7
rg -n "def _measure|def _guarded|def _checkpoint" tools/skill_runner.py && sed -n '140,225p' tools/skill_runner.py && touch require_skill_runner && printf '{"max_wall_s":120,"max_motion_stages":1,"stages":[{"id":"initial_red_cube","type":"measure","spec":{"camera":"birdview","targets":[{"name":"red_cube","color":"red"}]},"overlay":"initial_red_cube.png"}]}' > observe_skill.json && python3 tools/skill_runner.py observe_skill.json --out initial_observation

# openrua op 8
cat initial_observation/skill_result.json;

# openrua op 9
cat crosscheck_observation/skill_result.json

# openrua op 10
sed -n '210,320p' tools/action/guarded_move.py; rg -n "def gripper_command|measured_per_finger|gap_m|finger" tools/lib/robot_client.py

# openrua op 11
sed -n '110,145p' tools/lib/robot_client.py; sed -n '258,286p' tools/lib/robot_client.py; sed -n '100,210p' tools/action/guarded_move.py

# openrua op 12
printf '{"max_wall_s":180,"max_motion_stages":2,"stages":[{"id":"open_and_pregrasp","type":"guarded","checkpoint_cameras":["frontview","sideview"],"plan":{"steps":[{"type":"gripper","position":0.04,"effort":30.0,"min_gap_m":0.07},{"type":"ik_fjt","target":{"frame_id":"world","position":[0.0049,0.0154,1.063],"quaternion":[0.018,0.998,0.004,0.054],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.025},"seeds":[[-0.0206,0.2281,0.0108,-2.6238,0.0233,2.9591,-2.3526]],"seconds":4.0}]}}]}' > pregrasp_skill.json && python3 tools/skill_runner.py pregrasp_skill.json --out pregrasp_run

# openrua op 13
cat pregrasp_run/guarded_move_receipts/receipt.jsonl;

# openrua op 14
printf '{"max_wall_s":90,"max_motion_stages":1,"stages":[{"id":"fresh_front","type":"measure","spec":{"camera":"frontview","targets":[{"name":"red_cube","color":"red"}]}},{"id":"fresh_side","type":"measure","spec":{"camera":"sideview","targets":[{"name":"red_cube","color":"red"}]}}]}' > refresh_skill.json && python3 tools/skill_runner.py refresh_skill.json --out refreshed_pose

# openrua op 15
cat refreshed_pose/skill_result.json;

# openrua op 16
printf '{"max_wall_s":150,"max_motion_stages":1,"stages":[{"id":"hover_above_cube","type":"guarded","checkpoint_cameras":["frontview","sideview"],"plan":{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.0054,0.0159,0.996],"quaternion":[0.018,0.998,0.004,0.054],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.02},"seeds":[[0.07356,0.53421,-0.03927,-2.17998,0.06877,2.82154,-2.3434]],"seconds":3.0}]}}]}' > hover_skill.json && python3 tools/skill_runner.py hover_skill.json --out hover_run

# openrua op 17
cat hover_run/guarded_move_receipts/receipt.jsonl;

# openrua op 18
printf '{"max_wall_s":150,"max_motion_stages":1,"stages":[{"id":"lower_to_grasp","type":"guarded","checkpoint_cameras":["frontview","sideview"],"plan":{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.0054,0.0159,0.926],"quaternion":[0.018,0.998,0.004,0.054],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.02},"seeds":[[-1.06545,1.29217,1.07438,-1.98926,-1.58788,2.20507,-1.43654]],"seconds":3.0}]}}]}' > grasp_pose_skill.json && python3 tools/skill_runner.py grasp_pose_skill.json --out grasp_pose_run

# openrua op 19
printf '{"max_wall_s":120,"max_motion_stages":1,"stages":[{"id":"close_on_cube","type":"guarded","checkpoint_cameras":["frontview","sideview"],"plan":{"steps":[{"type":"gripper","position":0.0,"effort":30.0,"min_gap_m":0.018,"max_gap_m":0.055}]}}]}' > close_skill.json && python3 tools/skill_runner.py close_skill.json --out close_run

# openrua op 20
cat close_run/skill_result.json; cat close_run/guarded_move_receipts/receipt.jsonl;

# openrua op 21
cat grasp_pose_run/guarded_move_receipts/receipt.jsonl;

# openrua op 22
printf '{"max_wall_s":180,"max_motion_stages":1,"stages":[{"id":"lift_cube","type":"guarded","checkpoint_cameras":["frontview","sideview"],"plan":{"steps":[{"type":"ik_fjt","target":{"frame_id":"world","position":[0.0054,0.0159,1.056],"quaternion":[0.018,0.998,0.004,0.054],"group":"panda_arm","hand_frame":"panda_hand","tolerance_m":0.02},"seeds":[[2.10664,-1.46410,-2.12686,-1.88531,-1.73815,2.20649,-1.42578]],"seconds":3.0}]}}]}' > lift_skill.json && python3 tools/skill_runner.py lift_skill.json --out lift_run

# openrua op 23
printf '{"max_wall_s":120,"max_motion_stages":1,"stages":[{"id":"lifted_front","type":"measure","spec":{"camera":"frontview","targets":[{"name":"red_cube","color":"red"}] }},{"id":"lifted_side","type":"measure","spec":{"camera":"sideview","targets":[{"name":"red_cube","color":"red"}] }},{"id":"lifted_bird","type":"measure","spec":{"camera":"birdview","targets":[{"name":"red_cube","color":"red"}] }},{"id":"lifted_views","type":"checkpoint","cameras":["frontview","sideview","birdview"]}]}' > verify_skill.json && python3 tools/skill_runner.py verify_skill.json --out lifted_verification && ros2 topic echo /joint_states --once

# openrua op 24
cat lift_run/guarded_move_receipts/receipt.jsonl; cat lifted_verification/skill_result.json

# openrua op 25
printf '{"max_wall_s":120,"max_motion_stages":1,"stages":[{"id":"bird","type":"measure","spec":{"camera":"birdview","targets":[{"name":"red_cube","color":"red"}] }},{"id":"front","type":"measure","spec":{"camera":"frontview","targets":[{"name":"red_cube","color":"red"}] }},{"id":"side","type":"measure","spec":{"camera":"sideview","targets":[{"name":"red_cube","color":"red"}] }},{"id":"hand","type":"checkpoint","cameras":["robot0_eye_in_hand"]}]}' > crosscheck_skill.json && python3 tools/skill_runner.py crosscheck_skill.json --out crosscheck_observation && ros2 run tf2_ros tf2_echo world panda_hand
