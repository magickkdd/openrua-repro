#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.yaml' -g '*.json' | head -200

# openrua op 1
cat README.md && printf '\n--- machine ---\n' && cat docs/10-machine.md && printf '\n--- perception ---\n' && cat docs/20-perception.md && printf '\n--- action ---\n' && cat docs/30-action.md && printf '\n--- tools ---\n' && cat tools/README.md && printf '\n--- machine config ---\n' && cat machine.yaml

# openrua op 2
cat docs/40-patterns.md && printf '\n--- perception tools ---\n' && sed -n '1,240p' tools/perception/cam_snap.py && sed -n '1,240p' tools/perception/px2world.py && printf '\n--- action tools ---\n' && sed -n '1,240p' tools/action/ik_move.py && sed -n '1,180p' tools/action/gripper_cmd.py && sed -n '1,200p' tools/action/fjt_send.py && printf '\n--- graph ---\n' && ros2 topic list && ros2 action list

# openrua op 3
python3 tools/perception/cam_snap.py birdview bird.png && python3 tools/perception/cam_snap.py frontview front.png && python3 tools/perception/cam_snap.py agentview agent.png && python3 tools/perception/cam_snap.py birdview bird_depth.png --depth

# openrua op 4
sed -n '1,260p' docs/20-perception.md && sed -n '1,280p' docs/30-action.md && sed -n '1,260p' tools/perception/px2world.py && sed -n '1,260p' tools/action/ik_move.py && sed -n '1,200p' tools/action/gripper_cmd.py

# openrua op 5
python3 - <<'PY'
import cv2
for fn in ['bird.png','front.png','agent.png']:
 im=cv2.imread(fn); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 masks={'red':cv2.inRange(hsv,(0,100,60),(12,255,255))|cv2.inRange(hsv,(170,100,60),(180,255,255)), 'green':cv2.inRange(hsv,(35,70,40),(90,255,255))}
 print(fn, im.shape)
 for name,m in masks.items():
  n,lab,stats,cents=cv2.connectedComponentsWithStats(m)
  print(name, sorted([(int(stats[i,cv2.CC_STAT_AREA]),tuple(cents[i].round(1)),tuple(stats[i,:4])) for i in range(1,n) if stats[i,cv2.CC_STAT_AREA]>20],reverse=True)[:10])
PY
printf '\n--- camera infos ---\n' && ros2 topic echo /birdview/color/camera_info --once && printf '\n--- px2world ---\n' && sed -n '1,240p' tools/perception/px2world.py && printf '\n--- current joints ---\n' && ros2 topic echo /joint_states --once

# openrua op 6
sed -n '1,180p' tools/action/ik_move.py && rg -n "servo|Twist|pose|tcp_offset|orientation" docs/30-action.md

# openrua op 7
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py -0.017 0.030 0.960 0.008 0.998 -0.006 0.058 4 --at tcp

# openrua op 8
python3 tools/action/ik_move.py -0.017 0.030 0.812 0.008 0.998 -0.006 0.058 3 --at tcp && python3 tools/action/gripper_cmd.py closed

# openrua op 9
python3 tools/action/ik_move.py -0.017 0.030 0.960 0.008 0.998 -0.006 0.058 3 --at tcp && python3 tools/perception/cam_snap.py birdview bird_lift.png && python3 tools/perception/cam_snap.py agentview agent_lift.png

# openrua op 10
python3 - <<'PY'
import cv2
for fn in ['bird_lift.png','agent_lift.png']:
 im=cv2.imread(fn); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 print(fn)
 for name,m in [('red',cv2.inRange(hsv,(0,100,60),(12,255,255))|cv2.inRange(hsv,(170,100,60),(180,255,255))),('green',cv2.inRange(hsv,(35,70,40),(90,255,255)))]:
  n,lab,st,ce=cv2.connectedComponentsWithStats(m)
  print(name,sorted([(int(st[i,4]),tuple(ce[i].round(1)),tuple(st[i,:4])) for i in range(1,n) if st[i,4]>30],reverse=True)[:8])
PY

# openrua op 11
python3 tools/action/ik_move.py -0.152 0.078 0.990 0.008 0.998 -0.006 0.058 4 --at tcp && python3 tools/action/ik_move.py -0.152 0.078 0.872 0.008 0.998 -0.006 0.058 3 --at tcp && python3 tools/action/gripper_cmd.py open

# openrua op 12
python3 tools/action/ik_move.py -0.152 0.078 0.990 0.008 0.998 -0.006 0.058 3 --at tcp && python3 tools/perception/cam_snap.py birdview bird_final.png && python3 tools/perception/cam_snap.py frontview front_final.png && python3 tools/perception/cam_snap.py agentview agent_final.png && python3 tools/perception/cam_snap.py birdview bird_final_depth.png --depth && ros2 topic echo /joint_states --once

# openrua op 13
python3 - <<'PY'
import cv2
for fn in ['bird_final.png','front_final.png','agent_final.png']:
 im=cv2.imread(fn); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 masks={'red':cv2.inRange(hsv,(0,100,60),(12,255,255))|cv2.inRange(hsv,(170,100,60),(180,255,255)), 'green':cv2.inRange(hsv,(35,70,40),(90,255,255))}
 print(fn)
 for name,m in masks.items():
  n,lab,st,ce=cv2.connectedComponentsWithStats(m)
  print(name, sorted([(int(st[i,4]),tuple(ce[i].round(1)),tuple(st[i,:4])) for i in range(1,n) if st[i,4]>30],reverse=True)[:5])
PY
python3 tools/perception/px2world.py birdview 341 253

# openrua op 14
python3 tools/perception/cam_snap.py sideview side_final.png && python3 tools/perception/cam_snap.py sideview side_final_depth.png --depth && python3 - <<'PY'
import cv2
for fn in ['side_final.png']:
 im=cv2.imread(fn); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 for name,m in [('red',cv2.inRange(hsv,(0,100,60),(12,255,255))|cv2.inRange(hsv,(170,100,60),(180,255,255))),('green',cv2.inRange(hsv,(35,70,40),(90,255,255)))]:
  n,lab,st,ce=cv2.connectedComponentsWithStats(m)
  print(name, sorted([(int(st[i,4]),tuple(ce[i].round(1)),tuple(st[i,:4])) for i in range(1,n) if st[i,4]>30],reverse=True)[:5])
PY

# openrua op 15
python3 tools/perception/px2world.py birdview 328 289 && python3 tools/perception/px2world.py birdview 341 253 && ros2 run tf2_ros tf2_echo world panda_hand
