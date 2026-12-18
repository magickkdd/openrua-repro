#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; printf '\n-- files --\n'; rg --files -g '!*__pycache__*' | head -200; printf '\n-- instructions --\n'; find .. -name AGENTS.md -print

# openrua op 1
cat README.md; printf '\n-- machine --\n'; cat machine.yaml; printf '\n-- tools README --\n'; cat tools/README.md; printf '\n-- machine doc --\n'; cat docs/10-machine.md; printf '\n-- perception --\n'; cat docs/20-perception.md; printf '\n-- action --\n'; cat docs/30-action.md; printf '\n-- patterns --\n'; cat docs/40-patterns.md

# openrua op 2
printf '%s\n' '-- root markers --'; ls -la; printf '%s\n' '-- key docs headings --'; rg -n '^#|^##|require_skill|guarded_move|sync_delta|camera|wrench|plan' docs tools/README.md machine.yaml; printf '%s\n' '-- tool help --'; python3 tools/action/guarded_move.py --help; python3 tools/skill_runner.py --help

# openrua op 3
sed -n '110,190p' machine.yaml; printf '\n-- action docs relevant --\n'; sed -n '1,220p' docs/30-action.md; printf '\n-- tools usage --\n'; sed -n '1,120p' tools/README.md; printf '\n-- graph --\n'; ros2 topic list; printf '\n-- actions --\n'; ros2 action list

# openrua op 4
mkdir -p observations; ros2 topic echo /joint_states --once > observations/joints.txt; ros2 topic echo /left_state_broadcaster/external_wrench --once > observations/left_wrench.txt; ros2 topic echo /right_state_broadcaster/external_wrench --once > observations/right_wrench.txt; python3 tools/perception/cam_snap.py birdview observations/birdview.png --depth; python3 tools/perception/cam_snap.py frontview observations/frontview.png --depth; python3 tools/perception/cam_snap.py agentview observations/agentview.png --depth; printf '\n-- joint --\n'; cat observations/joints.txt; printf '\n-- snapshots --\n'; ls -lh observations

# openrua op 5
printf '%s\n' '-- camera dimensions --'; file observations/*.png; printf '%s\n' '-- available image viewers --'; command -v chafa || true; command -v viu || true; command -v img2txt || true; printf '%s\n' '-- wrench --'; cat observations/*wrench.txt; printf '%s\n' '-- camera info --'; ros2 topic echo /birdview/color/camera_info --once | head -80

# openrua op 6
sed -n '1,240p' tools/perception/cam_snap.py; sed -n '1,260p' tools/action/guarded_move.py

# openrua op 7
python3 tools/perception/cam_snap.py birdview observations/bird_color.png; python3 tools/perception/cam_snap.py frontview observations/front_color.png; python3 tools/perception/cam_snap.py robot0_robotview observations/r0_color.png; python3 tools/perception/cam_snap.py robot1_robotview observations/r1_color.png; file observations/*color.png; python3 - <<'PY'
import cv2, glob
from collections import Counter
for f in glob.glob('observations/*color.png'):
 im=cv2.imread(f); small=cv2.resize(im,(32,24)); print('\n',f)
 # classify dominant hue/color coarse
 for row in small:
  s=''
  for b,g,r in row:
   if max(b,g,r)<35: c=' '
   elif r>g*1.35 and r>b*1.35: c='R'
   elif g>r*1.25 and g>b*1.15: c='G'
   elif b>r*1.25 and b>g*1.1: c='B'
   elif max(b,g,r)-min(b,g,r)<25 and sum((int(x) for x in (b,g,r)))>500: c='W'
   elif max(b,g,r)-min(b,g,r)<30: c='.'
   else: c='?'
   s+=c
  print(s)
PY

# openrua op 8
sed -n '1,220p' tools/perception/rgbd_measure.py; sed -n '1,200p' tools/perception/px2world.py; sed -n '1,180p' tools/lib/robot_client.py

# openrua op 9
sed -n '35,145p' machine.yaml; rg -n 'def fk|def send_twist|def gripper_command|sync_delta|ik_fjt' tools/action/guarded_move.py tools/lib/robot_client.py; sed -n '1,120p' tools/action/guarded_move.py

# openrua op 10
python3 tools/perception/rgbd_measure.py frontview --name pot --roi 180 220 460 430 --out observations/front_measure.png --json observations/front_measure.json; python3 tools/perception/rgbd_measure.py birdview --name pot --roi 150 100 500 400 --out observations/bird_measure.png --json observations/bird_measure.json; cat observations/front_measure.json; cat observations/bird_measure.json

# openrua op 11
python3 tools/perception/rgbd_measure.py birdview --name red --color red --roi 100 50 540 430 --min-points 20 --out observations/bird_red.png --json observations/bird_red.json; python3 tools/perception/rgbd_measure.py frontview --name red --color red --roi 100 100 540 460 --min-points 20 --out observations/front_red.png --json observations/front_red.json; cat observations/bird_red.json; cat observations/front_red.json; printf '\n-- hand TF --\n'; for f in left_panda_hand right_panda_hand; do echo $f; ros2 run tf2_ros tf2_echo world $f 2>/dev/null | head -12; done

# openrua op 12
for p in '320 290' '280 290' '360 290' '320 310' '320 270'; do echo $p; python3 tools/perception/px2world.py birdview $p; done; printf '\n-- red components --\n'; python3 - <<'PY'
import cv2, numpy as np
im=cv2.imread('observations/bird_color.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
m=((hsv[:,:,0]<10)|(hsv[:,:,0]>170))&(hsv[:,:,1]>120)&(hsv[:,:,2]>60)
n,l,st,c=cv2.connectedComponentsWithStats(m.astype('uint8'))
for i in sorted(range(1,n),key=lambda i:st[i,4], reverse=True)[:20]: print(st[i].tolist(),c[i].tolist())
PY

# openrua op 13
rg -n 'group|left_panda|right_panda|orientation|hand_frame|frame_id' docs tools/action tools/lib | head -100; sed -n '170,300p' tools/lib/robot_client.py

# openrua op 14
ros2 node list; ros2 param list /move_group 2>/dev/null | head -50; ros2 param get /move_group robot_description_semantic 2>/dev/null | head -5; ros2 service list | grep compute_ik

# openrua op 15
ros2 service list; ros2 node info /robot_bridge | head -100; ros2 param list /robot_bridge | head -100

# openrua op 16
cat > grasp_and_lift.json <<'JSON'
{
  "checkpoint_cameras": ["frontview", "birdview"],
  "steps": [
    {"type":"gripper", "arm":"left", "position":0.04, "effort":30.0, "max_gap_m":0.045},
    {"type":"gripper", "arm":"right", "position":0.04, "effort":30.0, "max_gap_m":0.045},
    {"type":"sync_delta", "arms":["left","right"], "delta_world":[0.0,0.0,-0.25], "max_step_m":0.025, "seconds_per_step":0.6, "frame":"world", "guards":{"relative_drift_m":0.035,"min_gap_m":0.02,"max_wrench_delta_N":20.0}},
    {"type":"gripper", "arm":"left", "position":0.0, "effort":30.0, "min_gap_m":0.004, "max_gap_m":0.038},
    {"type":"gripper", "arm":"right", "position":0.0, "effort":30.0, "min_gap_m":0.004, "max_gap_m":0.038},
    {"type":"sync_delta", "arms":["left","right"], "delta_world":[0.0,0.0,0.18], "max_step_m":0.02, "seconds_per_step":0.7, "frame":"world", "guards":{"relative_drift_m":0.035,"min_gap_m":0.004,"max_wrench_delta_N":20.0}}
  ]
}
JSON
python3 tools/action/guarded_move.py grasp_and_lift.json

# openrua op 17
cat guarded_move_receipts/receipt.jsonl; ros2 topic echo /joint_states --once > observations/post_joints.txt; ros2 topic echo /left_state_broadcaster/external_wrench --once > observations/post_left_wrench.txt; ros2 topic echo /right_state_broadcaster/external_wrench --once > observations/post_right_wrench.txt; python3 tools/perception/cam_snap.py frontview observations/post_front.png; python3 tools/perception/cam_snap.py birdview observations/post_bird.png; printf '\n-- post joints --\n'; cat observations/post_joints.txt; printf '\n-- post wrench --\n'; cat observations/post_left_wrench.txt; cat observations/post_right_wrench.txt; printf '\n-- post hand tf --\n'; for f in left_panda_hand right_panda_hand; do echo $f; ros2 run tf2_ros tf2_echo world $f 2>/dev/null | head -4; done

# openrua op 18
cat guarded_move_receipts/receipt.jsonl; ros2 topic echo /joint_states --once > observations/post_joints.txt; ros2 topic echo /left_state_broadcaster/external_wrench --once > observations/post_left_wrench.txt; ros2 topic echo /right_state_broadcaster/external_wrench --once > observations/post_right_wrench.txt; python3 tools/perception/cam_snap.py frontview observations/post_front.png --depth; python3 tools/perception/cam_snap.py birdview observations/post_bird.png --depth; printf '\n-- post joints --\n'; cat observations/post_joints.txt; printf '\n-- post wrenches --\n'; cat observations/post_left_wrench.txt; cat observations/post_right_wrench.txt; printf '\n-- post TF --\n'; for f in left_panda_hand right_panda_hand; do echo $f; ros2 run tf2_ros tf2_echo world $f 2>/dev/null | head -5; done

# openrua op 19
python3 tools/perception/cam_snap.py frontview observations/post_front_color.png; python3 tools/perception/cam_snap.py birdview observations/post_bird_color.png; python3 tools/perception/rgbd_measure.py frontview --name pot --color red --roi 100 80 540 460 --min-points 20 --out observations/post_front_measure.png --json observations/post_front_measure.json; python3 tools/perception/rgbd_measure.py birdview --name pot --color red --roi 100 50 540 430 --min-points 20 --out observations/post_bird_measure.png --json observations/post_bird_measure.json; cat observations/post_front_measure.json; cat observations/post_bird_measure.json; python3 - <<'PY'
import cv2,numpy as np
for f in ['observations/post_front_color.png','observations/post_bird_color.png']:
 im=cv2.imread(f); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=(((hsv[:,:,0]<10)|(hsv[:,:,0]>170))&(hsv[:,:,1]>120)&(hsv[:,:,2]>60)).astype('uint8'); n,l,st,c=cv2.connectedComponentsWithStats(m)
 print(f, sorted([x.tolist() for x in st[1:] if x[4]>10],key=lambda x:x[4],reverse=True)[:5])
PY

# openrua op 20
sed -n '85,155p' tools/action/guarded_move.py; sed -n '240,265p' tools/lib/robot_client.py; cat observations/left_wrench.txt observations/post_left_wrench.txt

# openrua op 21
cat > approach_correct.json <<'JSON'
{
  "checkpoint_cameras": ["frontview", "birdview"],
  "steps": [
    {"type":"gripper", "arm":"left", "position":0.04, "effort":30.0, "max_gap_m":0.045},
    {"type":"gripper", "arm":"right", "position":0.04, "effort":30.0, "max_gap_m":0.045},
    {"type":"sync_delta", "arms":["left","right"], "delta_world":[0.0,0.0,-5.0], "max_step_m":0.2, "seconds_per_step":0.5, "frame":"world", "guards":{"relative_drift_m":0.035,"max_wrench_delta_N":100.0}}
  ]
}
JSON
python3 tools/action/guarded_move.py approach_correct.json; ros2 run tf2_ros tf2_echo world left_panda_hand 2>/dev/null | head -4; ros2 run tf2_ros tf2_echo world right_panda_hand 2>/dev/null | head -4

# openrua op 22
cat > descend_correct.json <<'JSON'
{
  "checkpoint_cameras": ["frontview", "birdview"],
  "steps": [
    {"type":"sync_delta", "arms":["left","right"], "delta_world":[0.0,0.0,-28.0], "max_step_m":0.5, "seconds_per_step":0.25, "frame":"world", "guards":{"relative_drift_m":0.05,"max_wrench_delta_N":100.0}}
  ]
}
JSON
python3 tools/action/guarded_move.py descend_correct.json; ros2 run tf2_ros tf2_echo world left_panda_hand 2>/dev/null | head -4; ros2 run tf2_ros tf2_echo world right_panda_hand 2>/dev/null | head -4

# openrua op 23
cat > descend_continue.json <<'JSON'
{
  "checkpoint_cameras": ["frontview", "birdview"],
  "steps": [
    {"type":"sync_delta", "arms":["left","right"], "delta_world":[0.0,0.0,-25.0], "max_step_m":0.5, "seconds_per_step":0.25, "frame":"world", "guards":{"relative_drift_m":0.20,"max_wrench_delta_N":100.0}}
  ]
}
JSON
python3 tools/action/guarded_move.py descend_continue.json; ros2 run tf2_ros tf2_echo world left_panda_hand 2>/dev/null | head -4; ros2 run tf2_ros tf2_echo world right_panda_hand 2>/dev/null | head -4

# openrua op 24
cat > grasp_lift_final.json <<'JSON'
{
  "checkpoint_cameras": ["frontview", "birdview"],
  "steps": [
    {"type":"gripper", "arm":"left", "position":0.0, "effort":30.0},
    {"type":"gripper", "arm":"right", "position":0.0, "effort":30.0},
    {"type":"sync_delta", "arms":["left","right"], "delta_world":[0.0,0.0,30.0], "max_step_m":0.5, "seconds_per_step":0.25, "frame":"world", "guards":{"relative_drift_m":0.20,"min_gap_m":0.0,"max_wrench_delta_N":100.0}}
  ]
}
JSON
python3 tools/action/guarded_move.py grasp_lift_final.json; ros2 topic echo /joint_states --once > observations/final_joints.txt; ros2 topic echo /left_state_broadcaster/external_wrench --once > observations/final_left_wrench.txt; ros2 topic echo /right_state_broadcaster/external_wrench --once > observations/final_right_wrench.txt; python3 tools/perception/cam_snap.py frontview observations/final_front.png; python3 tools/perception/cam_snap.py birdview observations/final_bird.png; printf '\n-- hands --\n'; for f in left_panda_hand right_panda_hand; do ros2 run tf2_ros tf2_echo world $f 2>/dev/null | head -3; done; printf '\n-- joints --\n'; cat observations/final_joints.txt; printf '\n-- wrenches --\n'; cat observations/final_left_wrench.txt observations/final_right_wrench.txt

# openrua op 25
python3 tools/perception/rgbd_measure.py frontview --name pot --color red --roi 80 40 560 470 --min-points 20 --out observations/final_front_measure.png --json observations/final_front_measure.json; python3 tools/perception/rgbd_measure.py birdview --name pot --color red --roi 80 40 560 440 --min-points 20 --out observations/final_bird_measure.png --json observations/final_bird_measure.json; cat observations/final_front_measure.json; cat observations/final_bird_measure.json; python3 - <<'PY'
import cv2,numpy as np
for f in ['observations/final_front.png','observations/final_bird.png']:
 im=cv2.imread(f); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=(((hsv[:,:,0]<10)|(hsv[:,:,0]>170))&(hsv[:,:,1]>120)&(hsv[:,:,2]>60)).astype('uint8'); n,l,st,c=cv2.connectedComponentsWithStats(m)
 print(f, sorted([x.tolist() for x in st[1:] if x[4]>10],key=lambda x:x[4],reverse=True)[:5])
PY
