#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*' | head -100

# openrua op 1
cat README.md docs/10-machine.md docs/20-perception.md docs/30-action.md docs/40-patterns.md tools/README.md && cat machine.yaml

# openrua op 2
cat docs/30-action.md docs/40-patterns.md && sed -n '1,240p' tools/perception/cam_snap.py && sed -n '1,220p' tools/action/ik_move.py && sed -n '1,180p' tools/action/gripper_cmd.py && ros2 topic list

# openrua op 3
python3 tools/perception/cam_snap.py birdview && python3 tools/perception/cam_snap.py frontview && ros2 topic echo /joint_states --once

# openrua op 4
sed -n '1,240p' tools/perception/px2world.py; sed -n '1,200p' tools/perception/cam_snap.py; rg -n 'camera|px2world|MoveIt|ik_move|at tcp' docs/20-perception.md docs/30-action.md docs/40-patterns.md

# openrua op 5
sed -n '1,65p' docs/40-patterns.md; sed -n '90,150p' docs/30-action.md;

# openrua op 6
python3 - <<'PY'
import cv2
im=cv2.imread('birdview.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for name,lo,hi in [('red1',(0,100,70),(12,255,255)),('red2',(170,100,70),(180,255,255)),('green',(35,60,40),(90,255,255))]:
 m=cv2.inRange(hsv,lo,hi); n,l,stats,c=cv2.connectedComponentsWithStats(m)
 print(name,[(tuple(map(int,stats[i,:5])),tuple(map(int,c[i]))) for i in range(1,n) if stats[i,cv2.CC_STAT_AREA]>80])
PY
ros2 action list &&

# openrua op 7
python3 - <<'PY'
import cv2
im=cv2.imread('birdview.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
print(im.shape, im.mean(axis=(0,1)))
for y in range(0,480,40):
 print(y,[(x,im[y,x].tolist()) for x in range(0,640,80)])
for name,lo,hi in [('red',(0,50,20),(10,255,255)),('redhigh',(160,50,20),(180,255,255)),('green',(25,30,20),(100,255,255))]:
 m=cv2.inRange(hsv,lo,hi); n,l,stats,c=cv2.connectedComponentsWithStats(m)
 print(name, sorted([(int(stats[i,4]),tuple(map(int,c[i])),tuple(map(int,stats[i,:4]))) for i in range(1,n)],reverse=True)[:12])
PY
ros2 action list

# openrua op 8
python3 tools/perception/cam_snap.py agentview && python3 tools/perception/cam_snap.py sideview && python3 - <<'PY'
import cv2
for fn in ['agentview.png','sideview.png','frontview.png','birdview.png']:
 im=cv2.imread(fn); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 print('\n',fn)
 for name,lo,hi in [('red',(0,70,30),(12,255,255)),('red2',(165,70,30),(180,255,255)),('green',(30,40,30),(95,255,255))]:
  m=cv2.inRange(hsv,lo,hi); n,l,s,c=cv2.connectedComponentsWithStats(m)
  print(name, sorted([(int(s[i,4]),tuple(map(int,c[i])),tuple(map(int,s[i,:4]))) for i in range(1,n) if s[i,4]>20],reverse=True)[:5])
PY

# openrua op 9
python3 tools/perception/px2world.py agentview 304 283; python3 tools/perception/px2world.py agentview 304 250; sed -n '1,150p' tools/action/ik_move.py;

# openrua op 10
ros2 topic echo /joint_states --once; python3 tools/perception/cam_snap.py agentview; python3 - <<'PY'
import cv2
im=cv2.imread('agentview.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for name,lo,hi in [('red',(165,70,30),(180,255,255)),('green',(30,40,30),(95,255,255))]:
 m=cv2.inRange(hsv,lo,hi); n,l,s,c=cv2.connectedComponentsWithStats(m)
 print(name,[(int(s[i,4]),tuple(map(int,c[i])),tuple(map(int,s[i,:4]))) for i in range(1,n) if s[i,4]>100])
PY

# openrua op 11
python3 tools/action/ik_move.py 0.0553 -0.0187 0.96 1 0 0 0 4 --at tcp

# openrua op 12
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.0553 -0.0187 0.85 1 0 0 0 3 --at tcp && ros2 topic echo /joint_states --once

# openrua op 13
python3 tools/action/gripper_cmd.py closed

# openrua op 14
python3 tools/action/ik_move.py 0.0553 -0.0187 0.96 1 0 0 0 3 --at tcp && python3 tools/perception/cam_snap.py agentview && ros2 topic echo /joint_states --once

# openrua op 15
python3 - <<'PY'
import cv2
im=cv2.imread('agentview.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for name,lo,hi in [('red',(165,70,30),(180,255,255)),('green',(30,40,30),(95,255,255))]:
 m=cv2.inRange(hsv,lo,hi); n,l,s,c=cv2.connectedComponentsWithStats(m)
 print(name,[(int(s[i,4]),tuple(map(int,c[i])),tuple(map(int,s[i,:4]))) for i in range(1,n) if s[i,4]>100])
PY
python3 tools/perception/px2world.py agentview 304 283; python3 tools/perception/px2world.py agentview 304 250

# openrua op 16
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.0553 -0.0187 0.81 1 0 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py closed && ros2 topic echo /joint_states --once

# openrua op 17
python3 tools/action/ik_move.py 0.0553 -0.0187 0.94 1 0 0 0 3 --at tcp && python3 tools/perception/cam_snap.py agentview && python3 - <<'PY'
import cv2
im=cv2.imread('agentview.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for name,lo,hi in [('red',(165,70,30),(180,255,255)),('green',(30,40,30),(95,255,255))]:
 m=cv2.inRange(hsv,lo,hi); n,l,s,c=cv2.connectedComponentsWithStats(m)
 print(name,[(int(s[i,4]),tuple(map(int,c[i])),tuple(map(int,s[i,:4]))) for i in range(1,n) if s[i,4]>100])
PY

# openrua op 18
python3 tools/perception/px2world.py agentview 293 281; python3 tools/perception/px2world.py agentview 302 239; ros2 topic echo /joint_states --once

# openrua op 19
python3 tools/perception/cam_snap.py birdview && python3 - <<'PY'
import cv2
im=cv2.imread('birdview.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for name,lo,hi in [('red',(165,70,30),(180,255,255)),('green',(30,40,30),(95,255,255))]:
 m=cv2.inRange(hsv,lo,hi); n,l,s,c=cv2.connectedComponentsWithStats(m)
 print(name,sorted([(int(s[i,4]),tuple(map(int,c[i])),tuple(map(int,s[i,:4]))) for i in range(1,n) if s[i,4]>20],reverse=True)[:8])
PY

# openrua op 20
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.0553 -0.0187 0.96 1 0 0 0 3 --at tcp && python3 tools/action/ik_move.py 0.0553 -0.0187 0.825 1 0 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py closed

# openrua op 21
python3 tools/action/ik_move.py 0.0553 -0.0187 0.96 1 0 0 0 3 --at tcp && python3 tools/perception/cam_snap.py agentview && ros2 topic echo /joint_states --once

# openrua op 22
python3 - <<'PY'
import cv2
im=cv2.imread('agentview.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for name,lo,hi in [('red',(165,70,30),(180,255,255)),('green',(30,40,30),(95,255,255))]:
 m=cv2.inRange(hsv,lo,hi); n,l,s,c=cv2.connectedComponentsWithStats(m)
 print(name,[(int(s[i,4]),tuple(map(int,c[i])),tuple(map(int,s[i,:4]))) for i in range(1,n) if s[i,4]>100])
PY

# openrua op 23
python3 tools/perception/px2world.py agentview 302 241; python3 tools/perception/px2world.py agentview 300 203; python3 tools/perception/cam_snap.py sideview

# openrua op 24
python3 tools/perception/px2world.py birdview 311 281; python3 tools/perception/cam_snap.py frontview; python3 - <<'PY'
import cv2
im=cv2.imread('frontview.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for name,lo,hi in [('red',(165,70,30),(180,255,255)),('green',(30,40,30),(95,255,255))]:
 m=cv2.inRange(hsv,lo,hi); n,l,s,c=cv2.connectedComponentsWithStats(m)
 print(name,[(int(s[i,4]),tuple(map(int,c[i])),tuple(map(int,s[i,:4]))) for i in range(1,n) if s[i,4]>100])
PY

# openrua op 25
python3 tools/perception/px2world.py frontview 312 301; python3 tools/perception/px2world.py frontview 312 266;

# openrua op 26
python3 tools/action/ik_move.py -0.0113 -0.0237 0.96 1 0 0 0 4 --at tcp && python3 tools/action/ik_move.py -0.0113 -0.0237 0.855 1 0 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py open

# openrua op 27
python3 tools/action/ik_move.py -0.0113 -0.0237 0.96 1 0 0 0 3 --at tcp && python3 tools/perception/cam_snap.py frontview && python3 tools/perception/cam_snap.py agentview && python3 tools/action/gripper_cmd.py open && ros2 topic echo /joint_states --once

# openrua op 28
python3 - <<'PY'
import cv2
for fn in ['frontview.png','agentview.png']:
 im=cv2.imread(fn); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); print(fn)
 for name,lo,hi in [('red',(165,70,30),(180,255,255)),('green',(30,40,30),(95,255,255))]:
  m=cv2.inRange(hsv,lo,hi); n,l,s,c=cv2.connectedComponentsWithStats(m)
  print(name,sorted([(int(s[i,4]),tuple(map(int,c[i])),tuple(map(int,s[i,:4]))) for i in range(1,n) if s[i,4]>100],reverse=True))
PY

# openrua op 29
python3 tools/perception/px2world.py frontview 311 290; python3 tools/perception/px2world.py frontview 312 304;
