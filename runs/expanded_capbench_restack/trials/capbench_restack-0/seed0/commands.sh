#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && printf '\n-- files --\n' && rg --files -g '!**/.git/**' | head -200 && printf '\n-- top-level --\n' && ls -la

# openrua op 1
cat README.md && printf '\n-- machine --\n' && cat machine.yaml && printf '\n-- machine docs --\n' && cat docs/10-machine.md && printf '\n-- perception docs --\n' && cat docs/20-perception.md && printf '\n-- action docs --\n' && cat docs/30-action.md && printf '\n-- patterns --\n' && cat docs/40-patterns.md && printf '\n-- tools readme --\n' && cat tools/README.md

# openrua op 2
sed -n '1,260p' machine.yaml; printf '\n-- perception --\n'; sed -n '1,280p' docs/20-perception.md; printf '\n-- action --\n'; sed -n '1,320p' docs/30-action.md

# openrua op 3
printf '%s\n' '-- topics --'; ros2 topic list; printf '%s\n' '-- actions --'; ros2 action list; printf '%s\n' '-- joints --'; ros2 topic echo /joint_states --once

# openrua op 4
mkdir -p /tmp/cube_views && for cam in birdview frontview sideview agentview robot0_robotview robot0_eye_in_hand; do python3 tools/perception/cam_snap.py "$cam" "/tmp/cube_views/${cam}.png" --depth || exit $?; done; ls -lh /tmp/cube_views

# openrua op 5
python3 - <<'PY'
import cv2, glob, numpy as np, os
for p in glob.glob('/tmp/cube_views/*.png'):
 im=cv2.imread(p); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 masks={'red':((hsv[:,:,0]<10)|(hsv[:,:,0]>170))&(hsv[:,:,1]>100)&(hsv[:,:,2]>80),'green':(hsv[:,:,0]>35)&(hsv[:,:,0]<85)&(hsv[:,:,1]>70)&(hsv[:,:,2]>50)}
 print(os.path.basename(p), im.shape)
 for n,m in masks.items():
  num,lab,stats,c=cv2.connectedComponentsWithStats(m.astype('uint8'))
  comps=[]
  for i in range(1,num):
   if stats[i,cv2.CC_STAT_AREA]>20: comps.append((int(stats[i,cv2.CC_STAT_AREA]),tuple(np.round(c[i],1))))
  print(' ',n,sorted(comps,reverse=True)[:5])
PY

# openrua op 6
python3 - <<'PY'
import cv2,glob,os,numpy as np
for p in glob.glob('/tmp/cube_views/*.png'):
 im=cv2.imread(p); print(os.path.basename(p),im.min(),im.max(),im.mean(),np.unique(im.reshape(-1,3),axis=0).shape)
PY
sed -n '1,260p' tools/perception/cam_snap.py

# openrua op 7
rg -n -i 'cube|red|green|table|scene|bird|front|view|pose|target' . --glob '!*.png' --glob '!*.npy'

# openrua op 8
python3 - <<'PY'
import cv2, numpy as np
for f in ['/tmp/cube_views/birdview.png','/tmp/cube_views/frontview.png','/tmp/cube_views/sideview.png']:
 im=cv2.imread(f); b,g,r=cv2.split(im)
 print(f, 'means BGR', [x.mean() for x in (b,g,r)], 'maxdiff',np.abs(r.astype(int)-g.astype(int)).max())
 # strongest red/green based raw BGR
 for n,m in [('red',(r.astype(int)>g.astype(int)+20)&(r.astype(int)>b.astype(int)+20)),('green',(g.astype(int)>r.astype(int)+20)&(g.astype(int)>b.astype(int)+20))]:
  ys,xs=np.where(m); print(n,len(xs), (xs.min(),ys.min(),xs.max(),ys.max()) if len(xs) else None)
PY

# openrua op 9
for cam in birdview frontview sideview agentview robot0_robotview robot0_eye_in_hand; do python3 tools/perception/cam_snap.py "$cam" "/tmp/cube_views/${cam}_color.png" || exit $?; done
python3 - <<'PY'
import cv2,glob,os,numpy as np
for p in glob.glob('/tmp/cube_views/*_color.png'):
 im=cv2.imread(p); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 masks={'red':((hsv[:,:,0]<10)|(hsv[:,:,0]>170))&(hsv[:,:,1]>100)&(hsv[:,:,2]>60),'green':(hsv[:,:,0]>35)&(hsv[:,:,0]<90)&(hsv[:,:,1]>70)&(hsv[:,:,2]>40)}
 print(os.path.basename(p),im.shape)
 for n,m in masks.items():
  num,lab,stats,c=cv2.connectedComponentsWithStats(m.astype('uint8'))
  comps=[(int(stats[i,cv2.CC_STAT_AREA]),tuple(np.round(c[i],1)),tuple(stats[i,:4])) for i in range(1,num) if stats[i,cv2.CC_STAT_AREA]>20]
  print(' ',n,sorted(comps,reverse=True)[:5])
PY

# openrua op 10
for spec in 'agentview 246 212' 'agentview 247 181' 'robot0_robotview 239 222' 'robot0_robotview 240 188' 'frontview 287 296' 'frontview 289 283' 'sideview 322 328' 'sideview 327 313'; do set -- $spec; echo "-- $*"; python3 tools/perception/px2world.py "$1" "$2" "$3"; done

# openrua op 11
sed -n '1,180p' tools/action/ik_move.py; sed -n '1,180p' docs/20-perception.md; sed -n '105,150p' machine.yaml

# openrua op 12
python3 - <<'PY'
import cv2,numpy as np
for cam in ['agentview','frontview','sideview','robot0_robotview']:
 im=cv2.imread(f'/tmp/cube_views/{cam}_color.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 for n,m in [('red',((hsv[:,:,0]<10)|(hsv[:,:,0]>170))&(hsv[:,:,1]>100)&(hsv[:,:,2]>60)),('green',(hsv[:,:,0]>35)&(hsv[:,:,0]<90)&(hsv[:,:,1]>70)&(hsv[:,:,2]>40))]:
  ys,xs=np.where(m); print(cam,n,'n',len(xs),'mean',xs.mean(),ys.mean(),'center pixels',[(int(xs[len(xs)//2]),int(ys[len(xs)//2]))])
PY
for spec in 'agentview 246 212' 'agentview 247 181' 'frontview 287 296' 'frontview 289 283' 'sideview 322 328' 'sideview 327 313'; do set -- $spec; python3 tools/perception/px2world.py "$1" "$2" "$3"; done

# openrua op 13
python3 tools/action/gripper_cmd.py open && ros2 topic echo /joint_states --once | tail -18

# openrua op 14
ros2 topic echo /joint_states --once | sed -n '1,25p'

# openrua op 15
pkill -f 'tf2_echo world panda_hand' || true

# openrua op 16
python3 tools/action/ik_move.py -0.079 -0.100 0.95 1 0 0 0 4 --at tcp && ros2 run tf2_ros tf2_echo world panda_hand

# openrua op 17
python3 tools/action/ik_move.py -0.079 -0.100 0.825 1 0 0 0 4 --at tcp && ros2 topic echo /joint_states --once | sed -n '1,24p'

# openrua op 18
python3 tools/action/gripper_cmd.py closed; ros2 topic echo /joint_states --once | sed -n '1,24p'; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 19
python3 tools/action/ik_move.py -0.079 -0.100 0.98 1 0 0 0 4 --at tcp && for cam in agentview frontview sideview; do python3 tools/perception/cam_snap.py "$cam" "/tmp/cube_views/${cam}_lift_color.png"; done
python3 - <<'PY'
import cv2,numpy as np,glob,os
for p in glob.glob('/tmp/cube_views/*_lift_color.png'):
 im=cv2.imread(p); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 print(os.path.basename(p),end=' ')
 for n,m in [('red',((hsv[:,:,0]<10)|(hsv[:,:,0]>170))&(hsv[:,:,1]>100)&(hsv[:,:,2]>60)),('green',(hsv[:,:,0]>35)&(hsv[:,:,0]<90)&(hsv[:,:,1]>70)&(hsv[:,:,2]>40))]:
  ys,xs=np.where(m); print(n, (round(xs.mean(),1),round(ys.mean(),1),len(xs)) if len(xs) else None,end='; ')
 print()
PY

# openrua op 20
python3 tools/action/ik_move.py -0.090 -0.095 0.98 1 0 0 0 4 --at tcp && python3 tools/action/ik_move.py -0.090 -0.095 0.90 1 0 0 0 3 --at tcp && ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 21
python3 tools/action/gripper_cmd.py open && ros2 topic echo /joint_states --once | sed -n '12,24p' && python3 tools/action/ik_move.py -0.090 -0.095 1.02 1 0 0 0 3 --at tcp && for cam in agentview frontview sideview robot0_robotview; do python3 tools/perception/cam_snap.py "$cam" "/tmp/cube_views/${cam}_final_color.png"; done
python3 - <<'PY'
import cv2,numpy as np,glob,os
for p in glob.glob('/tmp/cube_views/*_final_color.png'):
 im=cv2.imread(p); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 print(os.path.basename(p),end=' ')
 for n,m in [('red',((hsv[:,:,0]<10)|(hsv[:,:,0]>170))&(hsv[:,:,1]>100)&(hsv[:,:,2]>60)),('green',(hsv[:,:,0]>35)&(hsv[:,:,0]<90)&(hsv[:,:,1]>70)&(hsv[:,:,2]>40))]:
  num,lab,stats,c=cv2.connectedComponentsWithStats(m.astype('uint8'))
  comps=[(int(stats[i,cv2.CC_STAT_AREA]),tuple(np.round(c[i],1))) for i in range(1,num) if stats[i,cv2.CC_STAT_AREA]>30]
  print(n,sorted(comps,reverse=True)[:3],end='; ')
 print()
PY

# openrua op 22
for spec in 'agentview 249 214' 'agentview 258 168' 'frontview 289 296' 'frontview 292 283' 'sideview 316 326' 'sideview 355 327' 'robot0_robotview 242 224' 'robot0_robotview 252 173'; do set -- $spec; echo -n "$1 $2 $3: "; python3 tools/perception/px2world.py "$1" "$2" "$3"; done; ros2 topic echo /joint_states --once | sed -n '12,24p'

# openrua op 23
python3 - <<'PY'
import cv2,numpy as np
for f in ['agentview_color','agentview_final_color','frontview_color','frontview_final_color','sideview_color','sideview_final_color']:
 im=cv2.imread('/tmp/cube_views/'+f+'.png'); h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 print(f)
 for n,m in [('r',((h[:,:,0]<10)|(h[:,:,0]>170))&(h[:,:,1]>100)&(h[:,:,2]>60)),('g',(h[:,:,0]>35)&(h[:,:,0]<90)&(h[:,:,1]>70)&(h[:,:,2]>40))]:
  num,lab,st,c=cv2.connectedComponentsWithStats(m.astype('uint8')); print(n,[tuple(st[i,:4])+(int(st[i,4]),) for i in range(1,num) if st[i,4]>30])
PY

# openrua op 24
python3 tools/action/ik_move.py -0.061 -0.093 0.96 1 0 0 0 4 --at tcp && python3 tools/action/ik_move.py -0.061 -0.093 0.84 1 0 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py closed && ros2 topic echo /joint_states --once | sed -n '18,24p'

# openrua op 25
python3 tools/action/ik_move.py -0.090 -0.095 0.98 1 0 0 0 4 --at tcp && python3 tools/action/ik_move.py -0.090 -0.095 0.90 1 0 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py open && ros2 topic echo /joint_states --once | sed -n '18,24p' && python3 tools/action/ik_move.py -0.090 -0.095 1.05 1 0 0 0 3 --at tcp && for cam in agentview frontview sideview; do python3 tools/perception/cam_snap.py "$cam" "/tmp/cube_views/${cam}_verify2_color.png"; done
python3 - <<'PY'
import cv2,numpy as np,glob,os
for p in glob.glob('/tmp/cube_views/*_verify2_color.png'):
 im=cv2.imread(p); h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); print(os.path.basename(p),end=' ')
 for n,m in [('r',((h[:,:,0]<10)|(h[:,:,0]>170))&(h[:,:,1]>100)&(h[:,:,2]>60)),('g',(h[:,:,0]>35)&(h[:,:,0]<90)&(h[:,:,1]>70)&(h[:,:,2]>40))]:
  num,lab,st,c=cv2.connectedComponentsWithStats(m.astype('uint8')); print(n,[tuple(st[i,:4])+(int(st[i,4]),) for i in range(1,num) if st[i,4]>80],end='; ')
 print()
PY

# openrua op 26
python3 tools/action/ik_move.py -0.061 -0.093 0.95 1 0 0 0 4 --at tcp && python3 tools/action/ik_move.py -0.061 -0.093 0.84 1 0 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py closed && python3 tools/action/ik_move.py -0.161 -0.089 0.98 1 0 0 0 4 --at tcp && python3 tools/action/ik_move.py -0.161 -0.089 0.90 1 0 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py -0.161 -0.089 1.05 1 0 0 0 3 --at tcp && ros2 topic echo /joint_states --once | sed -n '18,24p'

# openrua op 27
for cam in agentview frontview sideview robot0_robotview; do python3 tools/perception/cam_snap.py "$cam" "/tmp/cube_views/${cam}_done_color.png"; done
python3 - <<'PY'
import cv2,numpy as np,glob,os
for p in glob.glob('/tmp/cube_views/*_done_color.png'):
 im=cv2.imread(p); h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); print(os.path.basename(p),end=' ')
 for n,m in [('r',((h[:,:,0]<10)|(h[:,:,0]>170))&(h[:,:,1]>100)&(h[:,:,2]>60)),('g',(h[:,:,0]>35)&(h[:,:,0]<90)&(h[:,:,1]>70)&(h[:,:,2]>40))]:
  num,lab,st,c=cv2.connectedComponentsWithStats(m.astype('uint8')); print(n,[tuple(st[i,:4])+(int(st[i,4]),) for i in range(1,num) if st[i,4]>80],end='; ')
 print()
PY

# openrua op 28
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py -0.079 -0.100 0.88 1 0 0 0 4 --at tcp && python3 tools/action/ik_move.py -0.079 -0.100 0.78 1 0 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py closed && python3 tools/action/ik_move.py -0.079 -0.100 0.98 1 0 0 0 4 --at tcp && for cam in agentview frontview; do python3 tools/perception/cam_snap.py "$cam" "/tmp/cube_views/${cam}_grasp_color.png"; done
python3 - <<'PY'
import cv2,numpy as np,glob,os
for p in glob.glob('/tmp/cube_views/*_grasp_color.png'):
 im=cv2.imread(p); h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); print(os.path.basename(p),end=' ')
 for n,m in [('r',((h[:,:,0]<10)|(h[:,:,0]>170))&(h[:,:,1]>100)&(h[:,:,2]>60)),('g',(h[:,:,0]>35)&(h[:,:,0]<90)&(h[:,:,1]>70)&(h[:,:,2]>40))]:
  num,lab,st,c=cv2.connectedComponentsWithStats(m.astype('uint8')); print(n,[tuple(st[i,:4])+(int(st[i,4]),) for i in range(1,num) if st[i,4]>80],end='; ')
 print()
PY

# openrua op 29
python3 tools/action/gripper_cmd.py open; python3 tools/action/ik_move.py -0.079 -0.100 1.00 1 0 0 0 5 --at tcp; ros2 topic echo /joint_states --once | sed -n '18,24p'

# openrua op 30
python3 tools/action/ik_move.py -0.079 -0.100 0.84 1 0 0 0 4 --at tcp && python3 tools/action/gripper_cmd.py closed && ros2 topic echo /joint_states --once | sed -n '18,24p' && python3 tools/action/ik_move.py -0.079 -0.100 1.00 1 0 0 0 6 --at tcp && ros2 topic echo /joint_states --once | sed -n '18,24p'

# openrua op 31
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py -0.061 -0.094 0.86 1 0 0 0 4 --at tcp && python3 tools/action/gripper_cmd.py closed && ros2 topic echo /joint_states --once | sed -n '18,24p' && python3 tools/action/ik_move.py -0.061 -0.094 1.00 1 0 0 0 6 --at tcp && ros2 topic echo /joint_states --once | sed -n '18,24p'

# openrua op 32
python3 tools/action/ik_move.py -0.161 -0.089 0.98 1 0 0 0 6 --at tcp && python3 tools/action/ik_move.py -0.161 -0.089 0.90 1 0 0 0 4 --at tcp && python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py -0.161 -0.089 1.05 1 0 0 0 4 --at tcp && ros2 topic echo /joint_states --once | sed -n '18,24p'
