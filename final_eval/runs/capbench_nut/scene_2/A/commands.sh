#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.yaml' -g '*.json' | head -200

# openrua op 1
cat README.md; cat machine.yaml; cat docs/10-machine.md; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; cat tools/README.md

# openrua op 2
ros2 topic list; ros2 action list; ros2 topic echo /joint_states --once; rg -n 'camera|notes:|planning:|simulation:|limits|servo' machine.yaml; sed -n '1,240p' docs/20-perception.md; sed -n '1,260p' docs/30-action.md; sed -n '1,220p' tools/perception/cam_snap.py; sed -n '1,220p' tools/perception/px2world.py

# openrua op 3
sed -n '90,140p' machine.yaml; python3 tools/perception/cam_snap.py birdview /tmp/bird.png; python3 tools/perception/cam_snap.py frontview /tmp/front.png; python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/wrist.png;

# openrua op 4
python3 - <<'PY'
import cv2
for f in ['/tmp/bird.png','/tmp/front.png','/tmp/wrist.png']:
 im=cv2.imread(f); print('\n',f,im.shape)
 small=cv2.resize(im,(80,60))
 # ANSI RGB terminal blocks
 for row in small[::2]:
  print(''.join(' ' if max(p)-min(p)<18 and sum(p)>400 else 'N' if p[2]>p[1]*1.3 and p[2]>p[0]*1.3 else 'B' if p[0]>p[1]*1.25 and p[0]>p[2]*1.15 else 'G' if p[1]>p[0]*1.2 and p[1]>p[2]*1.2 else '#' for p in row))
PY

# openrua op 5
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/bird.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for name,mask in [('red',(hsv[:,:,0]<10)&(hsv[:,:,1]>80)&(hsv[:,:,2]>70)),('blue',(hsv[:,:,0]>90)&(hsv[:,:,0]<130)&(hsv[:,:,1]>70)),('green',(hsv[:,:,0]>35)&(hsv[:,:,0]<85)&(hsv[:,:,1]>70)),('yellow',(hsv[:,:,0]>15)&(hsv[:,:,0]<35)&(hsv[:,:,1]>80))]:
 n,l,st,c=cv2.connectedComponentsWithStats(mask.astype('uint8'))
 print(name,[(tuple(map(int,c[i])),int(st[i,cv2.CC_STAT_AREA]),tuple(map(int,st[i,:4]))) for i in range(1,n) if st[i,cv2.CC_STAT_AREA]>10])
PY
sed -n '1,180p' tools/perception/cam_snap.py; sed -n '1,240p' tools/action/ik_move.py; sed -n '1,200p' tools/action/gripper_cmd.py

# openrua op 6
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py -0.1202 0.1303 0.93 1 0 0 0 4 --at tcp

# openrua op 7
python3 tools/action/ik_move.py -0.1202 0.1303 0.815 1 0 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py closed && ros2 topic echo /joint_states --once && ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 8
python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/bird2.png'); g=cv2.cvtColor(im,cv2.COLOR_BGR2GRAY); im=cv2.resize(g,(128,96))
for y in range(120,250,4):
 print(''.join(' .:-=+*#%@'[int(v)//26] for v in im[y,300:455:2]))
PY

# openrua op 9
python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/bird2.png',0)[120:250,300:455]; im=cv2.resize(im,(78,65))
for row in im[::2]: print(''.join(' .:-=+*#%@'[min(9,int(v)//26)] for v in row))
PY

# openrua op 10
python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/bird2.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=((hsv[:,:,0]>15)&(hsv[:,:,0]<35)&(hsv[:,:,1]>80)).astype('uint8')
for y in range(145,222,3): print(f'{y:3}', ''.join('#' if x else '.' for x in m[y,345:430:2]))
PY

# openrua op 11
python3 tools/action/ik_move.py -0.12 0.13 1.02 1 0 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py closed

# openrua op 12
python3 tools/perception/cam_snap.py birdview /tmp/bird3.png; python3 tools/perception/px2world.py birdview 384 181; python3 tools/perception/px2world.py birdview 372 360; ros2 topic echo /joint_states --once

# openrua op 13
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/bird3.png');h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for n,lo,hi in [('yellow',15,35),('orange',5,20)]:
 m=((h[:,:,0]>lo)&(h[:,:,0]<hi)&(h[:,:,1]>80)).astype('uint8'); k,l,s,c=cv2.connectedComponentsWithStats(m)
 print([(tuple(c[i].round(0).astype(int)),s[i,4],tuple(s[i,:4])) for i in range(1,k) if s[i,4]>100])
PY

# openrua op 14
python3 tools/perception/px2world.py birdview 388 197; python3 tools/perception/px2world.py birdview 410 197; python3 tools/perception/px2world.py birdview 372 360; python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/bird3.png');h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV);m=((h[:,:,0]>15)&(h[:,:,0]<35)&(h[:,:,1]>80)).astype('uint8')
for y in range(180,218,2): print(y,''.join('#' if a else '.' for a in m[y,355:425:2]))
PY

# openrua op 15
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py -0.087 0.175 0.91 1 0 0 0 3 --at tcp && python3 tools/action/ik_move.py -0.087 0.175 0.835 1 0 0 0 2 --at tcp && python3 tools/action/gripper_cmd.py closed && ros2 topic echo /joint_states --once

# openrua op 16
python3 tools/action/ik_move.py -0.087 0.175 0.97 1 0 0 0 3 --at tcp && python3 tools/perception/cam_snap.py birdview /tmp/lift.png && python3 tools/perception/px2world.py birdview 388 197 && ros2 topic echo /joint_states --once

# openrua op 17
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/lift.png');h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV);m=((h[:,:,0]>15)&(h[:,:,0]<35)&(h[:,:,1]>80)).astype('uint8'); k,l,s,c=cv2.connectedComponentsWithStats(m); print([(tuple(c[i].astype(int)),s[i,4],tuple(s[i,:4])) for i in range(1,k) if s[i,4]>100])
PY


# openrua op 18
python3 tools/perception/px2world.py birdview 367 165; python3 tools/perception/px2world.py birdview 394 208; python3 tools/perception/px2world.py birdview 372 360;

# openrua op 19
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py -0.087 0.160 0.91 1 0 0 0 3 --at tcp && python3 tools/action/ik_move.py -0.087 0.160 0.835 1 0 0 0 2 --at tcp && python3 tools/action/gripper_cmd.py closed && ros2 topic echo /joint_states --once

# openrua op 20
python3 tools/action/ik_move.py -0.087 0.160 0.875 1 0 0 0 2 --at tcp && ros2 topic echo /joint_states --once && python3 tools/perception/cam_snap.py birdview /tmp/lift2.png

# openrua op 21
python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/lift2.png');h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV);m=((h[:,:,0]>15)&(h[:,:,0]<35)&(h[:,:,1]>80)).astype('uint8');k,l,s,c=cv2.connectedComponentsWithStats(m);print([(tuple(c[i].astype(int)),s[i,4],tuple(s[i,:4])) for i in range(1,k) if s[i,4]>100])
PY

# openrua op 22
python3 tools/action/ik_move.py 0.2175 0.0942 1.15 1 0 0 0 4 --at tcp && python3/perception/cam_snap.py birdview /tmp/overpeg.png && ros2 topic echo /joint_states --once

# openrua op 23
python3 tools/perception/cam_snap.py birdview /tmp/overpeg.png; ros2 topic echo /joint_states --once; python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/overpeg.png');h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV);m=((h[:,:,0]>15)&(h[:,:,0]<35)&(h[:,:,1]>80)).astype('uint8');k,l,s,c=cv2.connectedComponentsWithStats(m);print([(tuple(c[i].astype(int)),s[i,4],tuple(s[i,:4])) for i in range(1,k) if s[i,4]>100])
PY

# openrua op 24
python3 tools/action/ik_move.py 0.2175 0.118 1.08 1 0 0 0 4 --at tcp && python3 tools/action/ik_move.py 0.2175 0.118 0.99 1 0 0 0 3 --at tcp

# openrua op 25
python3 tools/action/ik_move.py 0.2175 0.118 0.955 1 0 0 0 2 --at tcp && python3/perception/cam_snap.py birdview /tmp/seat.png && ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 26
python3 tools/perception/cam_snap.py birdview /tmp/seat.png; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once; python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/seat.png');h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV);m=((h[:,:,0]>15)&(h[:,:,0]<35)&(h[:,:,1]>80)).astype('uint8');k,l,s,c=cv2.connectedComponentsWithStats(m);print([(tuple(c[i].astype(int)),s[i,4],tuple(s[i,:4])) for i in range(1,k) if s[i,4]>80])
PY

# openrua op 27
python3 tools/perception/px2world.py birdview 393 174; python3 tools/perception/px2world.py birdview 372 360; ros2 topic echo /joint_states --once

# openrua op 28
python3 tools/perception/px2world.py birdview 380 180; python3 tools/perception/px2world.py birdview 400 180; python3 tools/perception/px2world.py birdview 410 190; python3 tools/perception/px2world.py birdview 400 195; python3 tools/perception/px2world.py birdview 372 360

# openrua op 29
python3 tools/action/ik_move.py -0.122 0.163 0.92 1 0 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py -0.122 0.163 0.81 1 0 0 0 2 --at tcp && python3 tools/action/gripper_cmd.py closed && ros2 topic echo /joint_states --once

# openrua op 30
python3 tools/action/ik_move.py -0.122 0.163 0.92 0.707107 0.707107 0 0 4 --at tcp && python3 tools/action/ik_move.py -0.122 0.163 0.835 0.707107 0.707107 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py closed && ros2 topic echo /joint_states --once

# openrua op 31
python3 tools/perception/px2world.py birdview 375 181; python3 tools/perception/px2world.py birdview 375 165; python3 tools/perception/px2world.py birdview 375 195;

# openrua op 32
python3 tools/action/ik_move.py -0.12 0.11 0.92 0.707107 0.707107 0 0 3 --at tcp && python3 tools/action/ik_move.py -0.12 0.11 0.84 0.707107 0.707107 0 0 2 --at tcp && python3 tools/action/gripper_cmd.py closed && ros2 topic echo /joint_states --once

# openrua op 33
python3 tools/perception/cam_snap.py birdview /tmp/now.png; python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/now.png');h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV);m=((h[:,:,0]>15)&(h[:,:,0]<35)&(h[:,:,1]>80)).astype('uint8')
for y in range(150,218,2): print(y,''.join('#' if a else '.' for a in m[y,350:400:2]))
PY

# openrua op 34
python3 tools/action/ik_move.py -0.12 0.11 1.05 0.707107 0.707107 0 0 3 --at tcp && python3 tools/perception/cam_snap.py birdview /tmp/free.png

# openrua op 35
python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/free.png');h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV);m=((h[:,:,0]>15)&(h[:,:,0]<35)&(h[:,:,1]>80)).astype('uint8');k,l,s,c=cv2.connectedComponentsWithStats(m);print([(tuple(c[i].astype(int)),s[i,4],tuple(s[i,:4])) for i in range(1,k) if s[i,4]>100]);
for y in range(145,220,3): print(y,''.join('#' if a else '.' for a in m[y,345:430:2]))
PY

# openrua op 36
python3 tools/perception/px2world.py birdview 364 168; ros2 topic echo /joint_states --once

# openrua op 37
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py -0.144 0.088 0.91 0.707107 0.707107 0 0 3 --at tcp && python3 tools/action/ik_move.py -0.144 0.088 0.855 0.707107 0.707107 0 0 2 --at tcp && python3 tools/action/gripper_cmd.py closed && ros2 topic echo /joint_states --once

# openrua op 38
python3 tools/action/ik_move.py -0.144 0.088 0.895 0.707107 0.707107 0 0 2 --at tcp && ros2 topic echo /joint_states --once && python3 tools/perception/cam_snap.py birdview /tmp/lift3.png

# openrua op 39
python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/lift3.png');h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV);m=((h[:,:,0]>15)&(h[:,:,0]<35)&(h[:,:,1]>80)).astype('uint8');k,l,s,c=cv2.connectedComponentsWithStats(m);print([(tuple(c[i].astype(int)),s[i,4],tuple(s[i,:4])) for i in range(1,k) if s[i,4]>80])
PY

# openrua op 40
python3 tools/perception/px2world.py birdview 404 189; python3 tools/perception/px2world.py birdview 390 190; python3 tools/perception/px2world.py birdview 415 190

# openrua op 41
python3 tools/action/ik_move.py -0.104 0.171 0.92 0.707107 0.707107 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py -0.104 0.171 0.825 0.707107 0.707107 0 0 2 --at tcp && python3 tools/action/gripper_cmd.py closed && ros2 topic echo /joint_states --once

# openrua op 42
python3 tools/action/ik_move.py -0.104 0.171 1.02 0.707107 0.707107 0 0 3 --at tcp; python3 tools/action/gripper_cmd.py open; python3 tools/perception/cam_snap.py birdview /tmp/final_state.png; ros2 topic echo /joint_states --once

# openrua op 43
python3 tools/perception/cam_snap.py birdview /tmp/check.png; python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/check.png');h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV);m=((h[:,:,0]>15)&(h[:,:,0]<35)&(h[:,:,1]>80)).astype('uint8');k,l,s,c=cv2.connectedComponentsWithStats(m);print([(tuple(c[i].astype(int)),s[i,4],tuple(s[i,:4])) for i in range(1,k) if s[i,4]>100])
PY
ros2 run tf2_ros tf2_echo world panda_hand

# openrua op 44
ros2 action info /franka_gripper/gripper_action; ros2 action info /panda_hand_controller/gripper_action; ros2 topic info /joint_states -v; ros2 topic echo /panda_hand_controller/gripper_action/_action/status --once

# openrua op 45
python3 tools/perception/px2world.py birdview 384 181; python3 tools/perception/px2world.py birdview 372 360; ros2 run tf2_ros tf2_echo world panda_hand

# openrua op 46
python3 tools/perception/cam_snap.py birdview /tmp/bird2.png; python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/wrist2.png; ros2 run tf2_ros tf2_echo world panda_hand

# openrua op 47
python3 tools/perception/cam_snap.py birdview /tmp/pick3.png; ros2 run tf2_ros tf2_echo world panda_hand
