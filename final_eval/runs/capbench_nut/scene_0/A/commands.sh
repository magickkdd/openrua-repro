#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g '!*cache*' | head -200 && printf '\n--- root listing ---\n' && ls -la

# openrua op 1
cat README.md && printf '\n--- machine ---\n' && cat docs/10-machine.md && printf '\n--- perception ---\n' && cat docs/20-perception.md && printf '\n--- action ---\n' && cat docs/30-action.md && printf '\n--- patterns ---\n' && cat docs/40-patterns.md && printf '\n--- tools ---\n' && cat tools/README.md

# openrua op 2
cat machine.yaml && printf '\n--- live graph ---\n' && ros2 topic list && printf '\n--- actions ---\n' && ros2 action list && printf '\n--- nodes ---\n' && ros2 node list && printf '\n--- joints ---\n' && ros2 topic echo /joint_states --once

# openrua op 3
sed -n '1,240p' docs/20-perception.md && sed -n '1,240p' docs/30-action.md && sed -n '1,200p' tools/perception/cam_snap.py && sed -n '1,180p' tools/perception/px2world.py && python3 tools/perception/cam_snap.py birdview /tmp/bird.png --depth && python3 tools/perception/cam_snap.py frontview /tmp/front.png --depth && python3 tools/perception/cam_snap.py agentview /tmp/agent.png --depth

# openrua op 4
python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/bird.png',0)
# print 80x40 grayscale levels
im=cv2.resize(im,(80,40))
chars=' .:-=+*#%@'
for row in im:
 print(''.join(chars[min(9,int(v)//26)] for v in row))
PY

# openrua op 5
python3 - <<'PY'
import cv2
for f in ['/tmp/front.png','/tmp/agent.png']:
 print('\n',f); im=cv2.resize(cv2.imread(f,0),(80,40)); chars=' .:-=+*#%@'
 for row in im: print(''.join(chars[min(9,int(v)//26)] for v in row))
PY
ros2 topic echo /tf_static --once

# openrua op 6
python3 - <<'PY'
import numpy as np
for f in ['/tmp/bird_depth.npy','/tmp/front_depth.npy','/tmp/agent_depth.npy']:
 a=np.load(f); print(f,a.shape,np.nanmin(a),np.nanmax(a));
 for q in [0,1,5,10,25,50,75,90,95,99,100]:print(q,np.nanpercentile(a,q),end='; ')
 print()
PY

# openrua op 7
ls -l /tmp/*depth* /tmp/*.npy 2>/dev/null; cat tools/perception/cam_snap.py | head -100

# openrua op 8
python3 - <<'PY'
import numpy as np
for f in ['/tmp/bird.npy','/tmp/front.npy','/tmp/agent.npy']:
 a=np.load(f); print('\n',f,a.shape,np.nanmin(a),np.nanmax(a));
 print([(q,round(float(np.nanpercentile(a,q)),3)) for q in [0,1,5,10,25,50,75,90,95,99,100]])
 # grid median every 40 pix
 print(np.round(np.nanmedian(a.reshape(12,40,16,40),axis=(1,3)),2))
PY

# openrua op 9
python3 - <<'PY'
import numpy as np,cv2
x=np.load('/tmp/bird.npy');
for cond,name in [(x<1.17,'near'),(x>1.19,'far')]:
 n,l,stats,cents=cv2.connectedComponentsWithStats(cond.astype('uint8'),8)
 print(name,[(tuple(stats[i]),tuple(np.round(cents[i],1))) for i in range(1,n) if stats[i,4]>10][:100])
PY

# openrua op 10
python3 tools/perception/cam_snap.py birdview /tmp/bird_color.png && python3 tools/perception/cam_snap.py agentview /tmp/agent_color.png && python3 - <<'PY'
import cv2
for f in ['/tmp/bird_color.png','/tmp/agent_color.png']:
 im=cv2.resize(cv2.imread(f),(80,40)); print('\n',f)
 # dominant color per cell, characterize by nearest broad hue/intensity using color blocks as chars
 for row in im:
  out=''
  for b,g,r in row:
   if r>g*1.25 and r>b*1.25: c='R'
   elif g>r*1.2 and g>b*1.2: c='G'
   elif b>r*1.2 and b>g*1.2: c='B'
   elif max(r,g,b)<70:c=' '
   elif max(r,g,b)>220:c='#'
   else:c='.'
   out+=c
  print(out)
PY

# openrua op 11
rg -n 'ik_move|TCP|at tcp|gripper|orientation' docs/30-action.md | head -40; sed -n '1,180p' tools/action/ik_move.py; sed -n '1,140p' tools/action/gripper_cmd.py

# openrua op 12
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py -0.128 0.212 1.12 1 0 0 0 4

# openrua op 13
python3 tools/action/ik_move.py -0.128 0.212 0.855 1 0 0 0 4 --at tcp && ros2 topic echo /joint_states --once

# openrua op 14
python3 tools/action/gripper_cmd.py closed && ros2 topic echo /joint_states --once

# openrua op 15
python3 tools/action/ik_move.py -0.128 0.212 1.02 1 0 0 0 4 --at tcp && python3 tools/perception/cam_snap.py birdview /tmp/after_lift.png && ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 16
python3 tools/perception/cam_snap.py birdview /tmp/after_depth.png --depth && python3 - <<'PY'
import cv2,numpy as np
for f in ['/tmp/bird_color.png','/tmp/after_lift.png']:
 im=cv2.imread(f); print(f)
 for x,y in [(424,177),(372,360),(267,360)]:
  print((x,y),im[y-3:y+4,x-3:x+4].mean((0,1)).round(1))
for f in ['/tmp/after_depth.npy','/tmp/bird.npy']:
 a=np.load(f); print(f,[(x,y,round(float(a[y,x]),3)) for x,y in [(424,177),(372,360),(267,360)]])
PY

# openrua op 17
python3 tools/action/ik_move.py 0.2175 0.0942 1.20 1 0 0 0 4 --at tcp && python3 tools/action/ik_move.py 0.2175 0.0942 1.005 1 0 0 0 4 --at tcp && ros2 topic echo /joint_states --once

# openrua op 18
python3 tools/perception/cam_snap.py birdview /tmp/placement.png && python3 tools/perception/cam_snap.py birdview /tmp/placement_depth.png --depth && python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/placement.png'); d=np.load('/tmp/placement_depth.npy')
for x,y in [(424,177),(372,360),(267,360)]: print((x,y),'BGR',im[y-3:y+4,x-3:x+4].mean((0,1)).round(1),'depth',round(float(d[y,x]),3))
PY

# openrua op 19
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.2175 0.0942 1.25 1 0 0 0 4 --at tcp && python3 tools/perception/cam_snap.py birdview /tmp/released.png && python3 tools/perception/cam_snap.py birdview /tmp/released_depth.png --depth && python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/released.png');d=np.load('/tmp/released_depth.npy')
for x,y in [(424,177),(372,360),(267,360)]:print((x,y),im[y,x].tolist(),round(float(d[y,x]),3))
PY

# openrua op 20
python3 tools/action/ik_move.py 0.2175 0.0942 1.15 1 0 0 0 4 --at tcp && python3 tools/perception/cam_snap.py birdview /tmp/released.png && python3 tools/perception/cam_snap.py birdview /tmp/released_depth.png --depth && python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/released.png');d=np.load('/tmp/released_depth.npy')
for x,y in [(424,177),(372,360),(267,360)]:print((x,y),im[y,x].tolist(),round(float(d[y,x]),3))
PY

# openrua op 21
python3 tools/action/ik_move.py -0.128 0.212 1.12 1 0 0 0 4 --at tcp && python3 tools/perception/cam_snap.py birdview /tmp/clear.png && python3 tools/perception/cam_snap.py birdview /tmp/clear_depth.png --depth && python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/clear.png');d=np.load('/tmp/clear_depth.npy')
for x,y in [(424,177),(372,360),(267,360)]: print((x,y),im[y,x].tolist(),round(float(d[y,x]),3))
PY

# openrua op 22
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/bird_color.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
# red saturation and hue threshold
m=((hsv[:,:,0]<15)|(hsv[:,:,0]>170))&(hsv[:,:,1]>80)&(hsv[:,:,2]>50)
n,l,s,c=cv2.connectedComponentsWithStats(m.astype('uint8'),8)
print([(tuple(s[i]),tuple(np.round(c[i],1))) for i in range(1,n) if s[i,4]>3])
# saturated color histogram blocks
for y in range(0,480,40):
 z=hsv[y:y+40]; print(y, 'sat pixels',int((z[:,:,1]>80).sum()))
PY

# openrua op 23
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/bird_color.png'); h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
m=(h[:,:,1]>70)&(h[:,:,2]>50)
n,l,s,c=cv2.connectedComponentsWithStats(m.astype('uint8'),8)
print([(tuple(s[i]),tuple(np.round(c[i],1)),im[int(c[i,1]),int(c[i,0])].tolist()) for i in range(1,n) if s[i,4]>10])
PY

# openrua op 24
python3 tools/perception/px2world.py birdview 375 366; python3 tools/perception/px2world.py birdview 267 360; python3 tools/action/ik_move.py 0.257 0.112 1.15 1 0 0 0 4 --at tcp

# openrua op 25
python3 tools/action/ik_move.py 0.2283 0.0997 1.10 1 0 0 0 4 --at tcp

# openrua op 26
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.2283 0.0997 0.985 1 0 0 0 4 --at tcp && python3 tools/action/gripper_cmd.py closed && ros2 topic echo /joint_states --once

# openrua op 27
python3 tools/action/ik_move.py 0.2283 0.0997 1.10 1 0 0 0 4 --at tcp && python3 tools/action/ik_move.py 0.2175 -0.096 1.10 1 0 0 0 4 --at tcp && python3 tools/action/ik_move.py 0.2175 -0.096 0.985 1 0 0 0 4 --at tcp && ros2 topic echo /joint_states --once

# openrua op 28
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.2175 -0.096 1.10 1 0 0 0 4 --at tcp && python3 tools/perception/cam_snap.py birdview /tmp/check.png && python3 tools/perception/cam_snap.py birdview /tmp/check_depth.png --depth && python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/check.png');d=np.load('/tmp/check_depth.npy')
for x,y in [(424,177),(374,366),(267,360)]:print((x,y),im[y,x].tolist(),round(float(d[y,x]),3))
PY

# openrua op 29
python3 tools/action/ik_move.py 0.2175 -0.096 1.10 1 0 0 0 4 --at tcp && python3 tools/action/ik_move.py 0.2175 -0.096 0.985 1 0 0 0 4 --at tcp && python3 tools/action/gripper_cmd.py closed && ros2 topic echo /joint_states --once

# openrua op 30
python3 tools/action/ik_move.py 0.2175 -0.096 1.10 1 0 0 0 4 --at tcp && ros2 topic echo /joint_states --once

# openrua op 31
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.2175 -0.096 0.925 1 0 0 0 4 --at tcp && python3 tools/action/gripper_cmd.py closed && ros2 topic echo /joint_states --once

# openrua op 32
python3 tools/action/ik_move.py 0.2175 -0.096 1.10 1 0 0 0 4 --at tcp && ros2 topic echo /joint_states --once

# openrua op 33
ros2 topic echo /joint_states --once && python3 tools/action/gripper_cmd.py open

# openrua op 34
python3 tools/action/ik_move.py 0.2175 -0.096 1.10 1 0 0 0 6 --at tcp && python3 tools/perception/cam_snap.py birdview /tmp/recovery.png && python3 tools/perception/cam_snap.py birdview /tmp/recovery_depth.png --depth

# openrua op 35
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/recovery.png');d=np.load('/tmp/recovery_depth.npy')
for x,y in [(267,360),(374,366),(424,177)]:print((x,y),im[y,x].tolist(),round(float(d[y,x]),3))
PY

# openrua op 36
python3 tools/action/ik_move.py -0.128 0.212 1.10 1 0 0 0 6 --at tcp && python3 tools/perception/cam_snap.py final_view.png >/dev/null && python3 tools/perception/cam_snap.py final_depth.png --depth >/dev/null && python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('final_view.png');d=np.load('final_depth.npy')
for x,y in [(267,360),(374,366),(424,177)]:print((x,y),im[y,x].tolist(),round(float(d[y,x]),3))
PY

# openrua op 37
python3 tools/perception/cam_snap.py birdview /tmp/final_view.png && python3 tools/perception/cam_snap.py birdview /tmp/final_depth.png --depth && python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/final_view.png');d=np.load('/tmp/final_depth.npy')
for x,y in [(267,360),(374,366),(424,177)]:print((x,y),im[y,x].tolist(),round(float(d[y,x]),3))
PY

# openrua op 38
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.2175 -0.096 0.925 1 0 0 0 6 --at tcp && python3 tools/action/gripper_cmd.py closed && python3 tools/action/ik_move.py 0.2175 -0.096 1.08 1 0 0 0 8 --at tcp && ros2 topic echo /joint_states --once

# openrua op 39
ros2 topic echo /joint_states --once

# openrua op 40
python3 tools/action/ik_move.py 0.2175 -0.096 1.00 1 0 0 0 6 --at tcp

# openrua op 41
python3 tools/perception/px2world.py birdview 424 177; python3 tools/perception/px2world.py birdview 372 360; python3 tools/perception/px2world.py birdview 267 360; ros2 run tf2_ros tf2_echo world panda_link0

# openrua op 42
command -v chafa || command -v viu || command -v jp2 || true; python3 - <<'PY'
import cv2
for f in ['/tmp/bird.png','/tmp/front.png','/tmp/agent.png']:
 im=cv2.imread(f); print(f, im.shape)
 print('colors',cv2.mean(im)[:3])
PY
ros2 topic echo /birdview/color/camera_info --once; ros2 run tf2_ros tf2_echo world birdview_optical_frame

# openrua op 43
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/bird.png',0)
for (u,v) in [(267,360),(372,360),(424,177)]:
 print('\n',u,v)
 a=cv2.resize(im[v-30:v+30,u-30:u+30],(30,30)); chars=' .:-=+*#%@'
 for r in a: print(''.join(chars[min(9,int(z)//26)] for z in r))
PY
ros2 run tf2_ros tf2_echo world panda_hand
