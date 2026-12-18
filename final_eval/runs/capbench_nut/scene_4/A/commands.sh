#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' | head -200 && ls -la

# openrua op 1
cat README.md && printf '\n--- MACHINE ---\n' && cat docs/10-machine.md && printf '\n--- PERCEPTION ---\n' && cat docs/20-perception.md && printf '\n--- ACTION ---\n' && cat docs/30-action.md && printf '\n--- PATTERNS ---\n' && cat docs/40-patterns.md && printf '\n--- TOOLS ---\n' && cat tools/README.md && printf '\n--- CONFIG ---\n' && cat machine.yaml

# openrua op 2
cat tools/README.md; cat docs/40-patterns.md; printf '\n--- live topics ---\n'; ros2 topic list

# openrua op 3
sed -n '1,240p' tools/perception/cam_snap.py; sed -n '1,240p' tools/perception/px2world.py; python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py frontview /tmp/front.png && python3 tools/perception/cam_snap.py sideview /tmp/side.png

# openrua op 4
python3 - <<'PY'
import cv2
for f in ['/tmp/bird.png','/tmp/front.png','/tmp/side.png']:
 im=cv2.imread(f); print(f, im.shape)
 # resize, quantize colors and represent dominant regions by nearest cluster labels
 small=cv2.resize(im,(80,40)); Z=small.reshape((-1,3)).astype('float32')
 _,lab,cent=cv2.kmeans(Z,8,None,(cv2.TERM_CRITERIA_EPS+cv2.TERM_CRITERIA_MAX_ITER,20,.5),3,cv2.KMEANS_PP_CENTERS)
 labels=lab.reshape((40,80)); chars=' .:-=+*#%@'
 # output color index mapped
 print('centers',cent.astype(int).tolist())
 for row in labels[::2]: print(''.join(chars[min(9,int(x)*9//8)] for x in row))
PY

# openrua op 5
python3 tools/perception/cam_snap.py birdview /tmp/bird_depth.png --depth && python3 - <<'PY'
import numpy as np,cv2
im=cv2.imread('/tmp/bird.png'); d=np.load('/tmp/bird_depth.npy');
print('depth',d.shape,np.nanmin(d),np.nanmax(d))
# list frequent saturated pixels by hue, positions and RGB-ish
hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for name,mask in [('red',(hsv[:,:,0]<10)&(hsv[:,:,1]>100)),('blue',(hsv[:,:,0]>90)&(hsv[:,:,0]<130)&(hsv[:,:,1]>70)),('green',(hsv[:,:,0]>35)&(hsv[:,:,0]<85)&(hsv[:,:,1]>80)),('yellow',(hsv[:,:,0]>15)&(hsv[:,:,0]<35)&(hsv[:,:,1]>100))]:
 n,l,s,c=cv2.connectedComponentsWithStats(mask.astype('uint8'))
 print(name,[(tuple(x[:5]),tuple(np.round([d[int(x[1]+x[3]/2),int(x[0]+x[2]/2)]],3))) for x in s[1:] if x[4]>3][:30])
PY

# openrua op 6
python3 tools/perception/px2world.py birdview 421 190; python3 tools/perception/px2world.py birdview 373 360; ros2 topic echo /joint_states --once

# openrua op 7
rg -n "ik_move|quaternion|--at|TCP|approach|orientation" docs/30-action.md tools/action/ik_move.py; sed -n '1,240p' tools/action/ik_move.py; cat tools/action/gripper_cmd.py

# openrua op 8
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/bird.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for y in range(145,230,3):
 print(y,''.join('X' if (hsv[y,x,0]>15 and hsv[y,x,0]<35 and hsv[y,x,1]>100) else '.' for x in range(380,460,2)))
PY

# openrua op 9
python3 tools/perception/px2world.py birdview 420 184; python3 tools/perception/px2world.py birdview 372 357; ros2 action list

# openrua op 10
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py -0.1140 0.2037 0.9400 1 0 0 0 4 --at tcp

# openrua op 11
python3 tools/action/ik_move.py -0.1140 0.2037 0.8200 1 0 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py closed && ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 12
python3 tools/perception/cam_snap.py birdview /tmp/after_grasp.png && python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/after_grasp.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=((hsv[:,:,0]>15)&(hsv[:,:,0]<35)&(hsv[:,:,1]>100)).astype('uint8'); n,l,s,c=cv2.connectedComponentsWithStats(m); print(sorted([tuple(x) for x in s[1:] if x[4]>15],key=lambda x:-x[4])[:15])
PY

# openrua op 13
python3 tools/action/ik_move.py -0.1140 0.2037 0.9700 1 0 0 0 3 --at tcp

# openrua op 14
python3 tools/action/ik_move.py 0.2124 0.0944 1.0800 1 0 0 0 4 --at tcp && python3 tools/action/ik_move.py 0.2124 0.0944 0.9700 1 0 0 0 3 --at tcp

# openrua op 15
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.2124 0.0944 1.0800 1 0 0 0 3 --at tcp && python3 tools/perception/cam_snap.py birdview /tmp/verify.png && python3 tools/perception/cam_snap.py birdview /tmp/verify_depth.png --depth

# openrua op 16
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/verify.png'); d=np.load('/tmp/verify_depth.npy'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=((hsv[:,:,0]>15)&(hsv[:,:,0]<35)&(hsv[:,:,1]>100)).astype('uint8'); n,l,s,c=cv2.connectedComponentsWithStats(m)
for x in sorted([x for x in s[1:] if x[4]>15],key=lambda x:-x[4]):
 X,Y,W,H,A=map(int,x); print((X,Y,W,H,A),'center depth',d[Y+H//2,X+W//2])
PY
ros2 topic echo /joint_states --once | tail -18

# openrua op 17
python3 tools/perception/px2world.py birdview 424 211; python3 tools/perception/px2world.py birdview 421 184; python3 tools/perception/px2world.py birdview 370 360

# openrua op 18
python3 - <<'PY'
import numpy as np
D=np.load('/tmp/bird_depth.npy')
for y in [165,175,185,195,205,215]: print(y,[(x,round(float(D[y,x]),3)) for x in [400,410,420,430,440]])
PY

# openrua op 19
python3 tools/action/fjt_send.py 0,-1.585,0,-2.645,0,1,0.785 4

# openrua op 20
python3 tools/perception/cam_snap.py birdview /tmp/clear.png && python3 tools/perception/cam_snap.py birdview /tmp/clear_depth.png --depth && python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/clear.png'); d=np.load('/tmp/clear_depth.npy'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=((hsv[:,:,0]>15)&(hsv[:,:,0]<35)&(hsv[:,:,1]>100)).astype('uint8'); n,l,s,c=cv2.connectedComponentsWithStats(m)
for x in sorted([x for x in s[1:] if x[4]>15],key=lambda x:-x[4]):
 X,Y,W,H,A=map(int,x); print((X,Y,W,H,A), 'd',float(d[Y+H//2,X+W//2]))
PY

# openrua op 21
python3 tools/perception/px2world.py birdview 421 184; python3 tools/perception/px2world.py birdview 430 185

# openrua op 22
python3 tools/action/ik_move.py -0.1101 0.2202 0.9600 1 0 0 0 4 --at tcp && python3 tools/action/ik_move.py -0.1101 0.2202 0.8400 1 0 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py closed && ros2 topic echo /joint_states --once | tail -22

# openrua op 23
python3 tools/action/ik_move.py -0.1101 0.2202 0.9700 1 0 0 0 3 --at tcp && python3 tools/perception/cam_snap.py birdview /tmp/lift.png && python3 tools/perception/cam_snap.py birdview /tmp/lift_depth.png --depth && ros2 topic echo /joint_states --once | tail -10

# openrua op 24
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/lift.png'); d=np.load('/tmp/lift_depth.npy'); h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=((h[:,:,0]>15)&(h[:,:,0]<35)&(h[:,:,1]>100)).astype('uint8'); n,l,s,c=cv2.connectedComponentsWithStats(m)
for a in sorted([a for a in s[1:] if a[4]>15],key=lambda a:-a[4]):
 x,y,w,hh,area=map(int,a);print((x,y,w,hh,area),float(d[y+hh//2,x+w//2]))
PY

# openrua op 25
python3 tools/action/ik_move.py 0.2084 0.0804 1.0800 1 0 0 0 4 --at tcp && python3 tools/action/ik_move.py 0.2084 0.0804 0.9600 1 0 0 0 3 --at tcp

# openrua op 26
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.2084 0.0804 1.1000 1 0 0 0 3 --at tcp && python3 tools/action/fjt_send.py 0,-1.585,0,-2.645,0,1,0.785 4 && python3 tools/perception/cam_snap.py birdview /tmp/placed.png && python3 tools/perception/cam_snap.py birdview /tmp/placed_depth.png --depth

# openrua op 27
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/placed.png');d=np.load('/tmp/placed_depth.npy');h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV);m=((h[:,:,0]>15)&(h[:,:,0]<35)&(h[:,:,1]>100)).astype('uint8');n,l,s,c=cv2.connectedComponentsWithStats(m)
for a in sorted([a for a in s[1:] if a[4]>15],key=lambda a:-a[4]):
 x,y,w,hh,area=map(int,a);print((x,y,w,hh,area),float(d[y+hh//2,x+w//2]))
PY

# openrua op 28
python3 tools/action/ik_move.py -0.1140 0.2057 0.9500 0.7071068 0.7071068 0 0 4 --at tcp && python3 tools/action/ik_move.py -0.1140 0.2057 0.8250 0.7071068 0.7071068 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py closed && ros2 topic echo /joint_states --once | tail -9

# openrua op 29
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py -0.1140 0.2057 0.8500 0.7071068 0.7071068 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py closed && ros2 topic echo /joint_states --once | tail -12

# openrua op 30
python3 tools/action/ik_move.py -0.1140 0.2057 0.9700 0.7071068 0.7071068 0 0 3 --at tcp && python3 tools/perception/cam_snap.py birdview /tmp/lift2.png && python3 tools/perception/cam_snap.py birdview /tmp/lift2d.png --depth

# openrua op 31
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/lift2.png');d=np.load('/tmp/lift2d.npy');h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV);m=((h[:,:,0]>15)&(h[:,:,0]<35)&(h[:,:,1]>100)).astype('uint8');n,l,s,c=cv2.connectedComponentsWithStats(m)
for a in sorted([a for a in s[1:] if a[4]>15],key=lambda a:-a[4]):
 x,y,w,hh,area=map(int,a);print((x,y,w,hh,area),float(d[y+hh//2,x+w//2]))
PY

# openrua op 32
python3 tools/perception/px2world.py birdview 410 184; python3 tools/perception/px2world.py birdview 421 184; python3 tools/perception/px2world.py birdview 370 360

# openrua op 33
python3 tools/action/ik_move.py 0.2175 0.1130 1.0800 0.7071068 0.7071068 0 0 4 --at tcp && python3 tools/action/ik_move.py 0.2175 0.1130 0.9650 0.7071068 0.7071068 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.2175 0.1130 1.1000 0.7071068 0.7071068 0 0 3 --at tcp && python3 tools/action/fjt_send.py 0,-1.585,0,-2.645,0,1,0.785 4 && python3 tools/perception/cam_snap.py birdview /tmp/final_scene.png && python3 tools/perception/cam_snap.py birdview /tmp/final_scene_depth.png --depth

# openrua op 34
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/final_scene.png');d=np.load('/tmp/final_scene_depth.npy');h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV);m=((h[:,:,0]>15)&(h[:,:,0]<35)&(h[:,:,1]>100)).astype('uint8');n,l,s,c=cv2.connectedComponentsWithStats(m)
for a in sorted([a for a in s[1:] if a[4]>15],key=lambda a:-a[4]):
 x,y,w,hh,area=map(int,a); print((x,y,w,hh,area), 'depth',float(d[y+hh//2,x+w//2]))
PY
