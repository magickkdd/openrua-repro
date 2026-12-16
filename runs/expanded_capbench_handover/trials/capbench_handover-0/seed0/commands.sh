#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; printf '\n-- files --\n'; rg --files -g 'AGENTS.md' -g '!**/.git/**' -g '*' | head -200; printf '\n-- top-level --\n'; ls -la

# openrua op 1
cat README.md; printf '\n-- machine --\n'; cat machine.yaml; printf '\n-- machine doc --\n'; cat docs/10-machine.md; printf '\n-- perception --\n'; cat docs/20-perception.md; printf '\n-- action --\n'; cat docs/30-action.md; printf '\n-- tools --\n'; cat tools/README.md; printf '\n-- scripts --\n'; sed -n '1,240p' tools/perception/cam_snap.py; sed -n '1,240p' tools/perception/px2world.py; sed -n '1,260p' tools/action/ik_move.py; sed -n '1,220p' tools/action/gripper_cmd.py

# openrua op 2
printf '%s\n' '-- machine sensors/notes --'; rg -n "camera|hammer|object|scene|table|right|left|grasp|handover|world|initial|pose" machine.yaml docs/*.md; printf '%s\n' '-- patterns --'; cat docs/40-patterns.md; printf '%s\n' '-- tool readmes and args --'; sed -n '1,220p' tools/README.md; sed -n '1,260p' tools/perception/cam_snap.py; sed -n '1,260p' tools/perception/px2world.py; sed -n '1,300p' tools/action/ik_move.py; sed -n '1,240p' tools/action/fjt_send.py

# openrua op 3
sed -n '100,260p' machine.yaml; sed -n '60,180p' docs/20-perception.md; sed -n '90,180p' docs/30-action.md; sed -n '1,220p' tools/perception/cam_snap.py; sed -n '1,240p' tools/perception/px2world.py

# openrua op 4
set -o pipefail; echo '-- nodes --'; ros2 node list; echo '-- topics --'; ros2 topic list; echo '-- actions --'; ros2 action list; echo '-- cameras --'; ros2 topic list | grep '/color/image_raw' || true; echo '-- joints --'; ros2 topic echo /joint_states --once

# openrua op 5
for c in birdview frontview sideview agentview robot0_robotview robot1_robotview; do echo "-- $c --"; timeout 20 python3 tools/perception/cam_snap.py "$c" --out "/tmp/${c}.png" || true; done; ls -lh /tmp/*view.png /tmp/agentview.png 2>/dev/null

# openrua op 6
for c in birdview frontview sideview agentview robot0_robotview robot1_robotview; do echo "-- $c --"; timeout 20 python3 tools/perception/cam_snap.py "$c" "/tmp/${c}.png" || true; done; ls -lh /tmp/{birdview,frontview,sideview,agentview,robot0_robotview,robot1_robotview}.png

# openrua op 7
python3 - <<'PY'
import cv2, numpy as np
for fn in ['/tmp/birdview.png','/tmp/frontview.png','/tmp/sideview.png','/tmp/agentview.png']:
 im=cv2.imread(fn); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 print('\n',fn,im.shape,'mean',im.reshape(-1,3).mean(0))
 # high saturation components
 mask=(hsv[:,:,1]>100)&(hsv[:,:,2]>60)
 n,l,stats,c=cv2.connectedComponentsWithStats(mask.astype('uint8'))
 comps=[]
 for s,cc in zip(stats[1:],c[1:]):
  x,y,w,h,a=s
  if a>20: comps.append((int(a),tuple(map(int,cc)),(x,y,w,h)))
 print(sorted(comps,reverse=True)[:20])
 # dominant hue bins for sat>80
 hist=np.bincount(hsv[:,:,0][hsv[:,:,1]>80],minlength=180)
 print('hues',sorted([(int(v),i) for i,v in enumerate(hist)],reverse=True)[:15])
PY
printf '\n-- camera infos --\n'; for c in birdview frontview sideview; do echo $c; ros2 topic echo /$c/color/camera_info --once | head -30; done
printf '\n-- tf frames --\n'; ros2 run tf2_ros tf2_echo world left_panda_hand & p1=$!; sleep 2; kill $p1 2>/dev/null || true; ros2 run tf2_ros tf2_echo world right_panda_hand & p2=$!; sleep 2; kill $p2 2>/dev/null || true

# openrua op 8
python3 - <<'PY'
from PIL import Image,ImageOps
import numpy as np
chars='@%#*+=-:. '
for fn in ['/tmp/birdview.png','/tmp/frontview.png','/tmp/sideview.png']:
 a=np.array(ImageOps.grayscale(Image.open(fn)).resize((80,40)))
 print('\n'+fn)
 for row in a: print(''.join(chars[int(v)*len(chars)//256] for v in row))
PY

# openrua op 9
python3 - <<'PY'
import cv2,numpy as np
for fn in ['/tmp/birdview.png','/tmp/frontview.png','/tmp/sideview.png']:
 im=cv2.imread(fn); data=im.reshape(-1,3).astype(np.float32)
 crit=(cv2.TERM_CRITERIA_EPS+cv2.TERM_CRITERIA_MAX_ITER,30,.5)
 _,lab,cen=cv2.kmeans(data,12,None,crit,3,cv2.KMEANS_PP_CENTERS)
 print('\n',fn)
 for i,c in sorted(enumerate(cen),key=lambda x:-np.sum(lab==x[0])):
  n=np.sum(lab==i); ys,xs=np.where(lab.reshape(im.shape[:2])==i)
  print(n, 'BGR',np.round(c).astype(int),'bbox', (xs.min(),ys.min(),xs.max(),ys.max()))
PY
# inspect depth at likely table center grid using px2world
for p in '320 240' '280 240' '360 240' '320 300' '320 180' '250 250' '390 250'; do set -- $p; echo -n "$p => "; timeout 15 python3 tools/perception/px2world.py birdview "$1" "$2" || true; done

# openrua op 10
cat > /tmp/analyze_scene.py <<'PY'
import rclpy, numpy as np, struct, cv2
from sensor_msgs.msg import Image,CameraInfo
from tf2_ros import Buffer,TransformListener
from rclpy.time import Time
cams=['birdview','frontview','sideview']
rclpy.init(); n=rclpy.create_node('scene_analyze'); tf=Buffer(); TransformListener(tf,n)
def grab(topic,typ):
 d={}; s=n.create_subscription(typ,topic,lambda m:d.setdefault('m',m),1)
 for _ in range(100):
  rclpy.spin_once(n,timeout_sec=.1)
  if 'm' in d: break
 n.destroy_subscription(s); return d.get('m')
def mat(t):
 q=t.transform.rotation; x,y,z,w=q.x,q.y,q.z,q.w
 R=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
 T=np.eye(4);T[:3,:3]=R;T[:3,3]=[t.transform.translation.x,t.transform.translation.y,t.transform.translation.z];return T
for cam in cams:
 im=grab('/'+cam+'/depth/image_raw',Image); info=grab('/'+cam+'/color/camera_info',CameraInfo)
 if not im or not info: print(cam,'missing');continue
 a=np.frombuffer(im.data,dtype='<f4').reshape(im.height,im.step//4)[:,:im.width]
 u,v=np.meshgrid(np.arange(im.width),np.arange(im.height)); z=a
 pc=np.stack([(u-info.k[2])*z/info.k[0],(v-info.k[5])*z/info.k[4],z,np.ones_like(z)],-1)
 while not tf.can_transform('world',info.header.frame_id,Time()): rclpy.spin_once(n,timeout_sec=.1)
 P=pc@mat(tf.lookup_transform('world',info.header.frame_id,Time())).T
 elev=P[:,:,2]
 valid=np.isfinite(elev)&(z>0)&(elev>.012)&(elev<.5)
 # morph and components
 mask=(valid.astype('uint8')*255); mask=cv2.morphologyEx(mask,cv2.MORPH_OPEN,np.ones((3,3),np.uint8))
 num,lab,stats,cent=cv2.connectedComponentsWithStats(mask)
 print('\n',cam,'elev range',np.nanpercentile(elev[np.isfinite(elev)],[1,50,90,99]))
 arr=[]
 for i in range(1,num):
  x,y,w,h,area=stats[i]
  if area<8: continue
  yy,xx=np.where(lab==i); pts=P[yy,xx,:3]; arr.append((area,(x,y,w,h),np.round(np.median(pts,axis=0),3),np.round(np.min(pts,axis=0),3),np.round(np.max(pts,axis=0),3)))
 print(*sorted(arr,reverse=True)[:20],sep='\n')
rclpy.shutdown()
PY
python3 /tmp/analyze_scene.py

# openrua op 11
cat > /tmp/central.py <<'PY'
exec(open('/tmp/analyze_scene.py').read().split('for cam in cams:')[0])
cam='birdview'; im=grab('/'+cam+'/depth/image_raw',Image); info=grab('/'+cam+'/color/camera_info',CameraInfo)
a=np.frombuffer(im.data,dtype='<f4').reshape(im.height,im.step//4)[:,:im.width];u,v=np.meshgrid(np.arange(im.width),np.arange(im.height));z=a
pc=np.stack([(u-info.k[2])*z/info.k[0],(v-info.k[5])*z/info.k[4],z,np.ones_like(z)],-1)
while not tf.can_transform('world',info.header.frame_id,Time()):rclpy.spin_once(n,timeout_sec=.1)
P=pc@mat(tf.lookup_transform('world',info.header.frame_id,Time())).T
X,Y,Z=P[:,:,0],P[:,:,1],P[:,:,2]
# central area and table-near elevations
for th in [.005,.01,.02,.03,.05,.08,.12]:
 m=np.isfinite(Z)&(Z>th)&(Z<.18)&(X>-.5)&(X<.5)&(Y>-.5)&(Y<.5)
 print('th',th,'n',m.sum())
 if m.sum():
  print(' range',np.round([X[m].min(),X[m].max(),Y[m].min(),Y[m].max(),Z[m].min(),Z[m].max()],3))
  # grid bins counts
  for xb in np.linspace(-.5,.5,6)[:-1]:
   for yb in np.linspace(-.5,.5,6)[:-1]:
    mm=m&(X>=xb)&(X<xb+.2)&(Y>=yb)&(Y<yb+.2)
    if mm.sum()>10: print(' ',round(xb,2),round(yb,2),mm.sum(),round(float(np.median(Z[mm])),3))
# save projected central height ascii bins world x horizontal y vertical
for yy in np.linspace(.5,-.5,41):
 line=''
 for xx in np.linspace(-.5,.5,81):
  mm=np.isfinite(Z)&(abs(X-xx)<.012)&(abs(Y-yy)<.012)
  q=np.nanmedian(Z[mm]) if mm.any() else 0
  line += ' .:-=+*#%@'[min(9,max(0,int(q/.02)))]
 print(line)
rclpy.shutdown()
PY
python3 /tmp/central.py

# openrua op 12
cat > /tmp/points.py <<'PY'
exec(open('/tmp/analyze_scene.py').read().split('for cam in cams:')[0])
for cam in ['birdview','frontview','sideview']:
 im=grab('/'+cam+'/depth/image_raw',Image); info=grab('/'+cam+'/color/camera_info',CameraInfo); a=np.frombuffer(im.data,dtype='<f4').reshape(im.height,im.step//4)[:,:im.width];u,v=np.meshgrid(np.arange(im.width),np.arange(im.height));z=a
 pc=np.stack([(u-info.k[2])*z/info.k[0],(v-info.k[5])*z/info.k[4],z,np.ones_like(z)],-1)
 while not tf.can_transform('world',info.header.frame_id,Time()):rclpy.spin_once(n,timeout_sec=.1)
 P=pc@mat(tf.lookup_transform('world',info.header.frame_id,Time())).T; X,Y,Z=P[:,:,0],P[:,:,1],P[:,:,2]
 print('\n',cam)
 for lo,hi in [(0.005,.02),(.02,.05),(.05,.1),(.1,.2),(.2,.4),(.4,1)]:
  m=np.isfinite(Z)&(Z>=lo)&(Z<hi)
  if m.sum(): print(lo,hi,m.sum(), 'xyz median',np.round(np.median(P[m,:3],0),3),'q',np.round(np.quantile(P[m,:3],[.05,.95],axis=0),3))
rclpy.shutdown()
PY
python3 /tmp/points.py

# openrua op 13
which viu chafa jp2 txt2html img2txt || true; python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/birdview.png')
# print quantized color ANSI? Instead locate non-gray pixels using channel spread, list components
b,g,r=cv2.split(im); spread=(r.astype(int)-b.astype(int))**2+(g.astype(int)-b.astype(int))**2+(r.astype(int)-g.astype(int))**2
for th in [100,500,2000,5000]:
 m=(spread>th).astype('uint8'); n,l,s,c=cv2.connectedComponentsWithStats(m)
 print('th',th)
 for st,cc in sorted(zip(s[1:],c[1:]),reverse=True,key=lambda x:x[0,4])[:20]:
  x,y,w,h,a=st
  if a>3: print(a,(x,y,w,h),tuple(round(v,1) for v in cc))
PY

# openrua op 14
sed -i "s/for th in \[.005,.01,.02,.03,.05,.08,.12\]:/print('central stats',np.nanpercentile(Z[(X>-.4)\&(X<.4)\&(Y>-.4)\&(Y<.4)], [0,1,25,50,75,95,99,100]));\nfor th in [.005,.01,.02,.03,.05,.08,.12]:/" /tmp/central.py; python3 /tmp/central.py | head -30

# openrua op 15
python3 - <<'PY'
import cv2
for fn in ['/tmp/birdview.png','/tmp/frontview.png','/tmp/sideview.png']:
 im=cv2.imread(fn); b,g,r=cv2.split(im); spread=(r.astype(int)-b.astype(int))**2+(g.astype(int)-b.astype(int))**2+(r.astype(int)-g.astype(int))**2
 print('\n',fn)
 for th in [100,500,2000,5000]:
  m=(spread>th).astype('uint8'); n,l,s,c=cv2.connectedComponentsWithStats(m)
  print('th',th,[(int(st[4]),tuple(map(int,st[:4])),tuple(np.round(cc,1))) for st,cc in sorted(zip(s[1:],c[1:]),key=lambda q:q[0][4],reverse=True)[:12] if st[4]>5])
PY

# openrua op 16
python3 - <<'PY'
import cv2,numpy as np
for fn in ['/tmp/birdview.png','/tmp/frontview.png','/tmp/sideview.png']:
 im=cv2.imread(fn); b,g,r=cv2.split(im); spread=(r.astype(int)-b.astype(int))**2+(g.astype(int)-b.astype(int))**2+(r.astype(int)-g.astype(int))**2
 print('\n',fn)
 for th in [100,500,2000,5000]:
  m=(spread>th).astype('uint8'); n,l,s,c=cv2.connectedComponentsWithStats(m)
  print('th',th,[(int(st[4]),tuple(map(int,st[:4])),tuple(np.round(cc,1))) for st,cc in sorted(zip(s[1:],c[1:]),key=lambda q:q[0][4],reverse=True)[:12] if st[4]>5])
PY

# openrua op 17
for p in '190 329' '190 323' '190 340' '188 329' '194 329' '147 311'; do set -- $p; echo -n "bird $p => "; timeout 15 python3 tools/perception/px2world.py birdview $1 $2 || true; done; for p in '148 311' '150 310' '145 310'; do set -- $p; echo -n "front $p => "; timeout 15 python3 tools/perception/px2world.py frontview $1 $2 || true; done

# openrua op 18
for p in '320 350' '320 370' '320 390' '300 350' '340 350' '320 320'; do set -- $p; echo -n "$p => "; timeout 12 python3 tools/perception/px2world.py birdview $1 $2 || true; done

# openrua op 19
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/birdview.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for name,(x0,y0,x1,y1) in {'center':(280,300,360,400),'left':(120,280,220,360),'right':(400,280,500,360)}.items():
 print('\n',name)
 # 2x block classify hue/sat/value: dark #, bright ., colorful R/G/B letters
 for y in range(y0,y1,4):
  s=''
  for x in range(x0,x1,3):
   b,g,r=im[y:y+4,x:x+3].mean((0,1)); h,ss,v=hsv[y:y+4,x:x+3].mean((0,1))
   if ss>35:
    s += 'R' if r>g*1.15 else ('G' if g>b*1.15 else ('B' if b>r*1.15 else 'C'))
   else: s += ' ' if v>150 else ('#' if v<70 else '+')
  print(s)
PY

# openrua op 20
ros2 node info /robot_bridge; echo '-- services --'; ros2 service list; echo '-- params --'; ros2 param list /robot_bridge; echo '-- tf frames --'; ros2 topic echo /tf --once | head -80

# openrua op 21
python3 tools/action/ik_move.py --help; sed -n '1,180p' tools/action/ik_move.py; sed -n '1,180p' docs/30-action.md

# openrua op 22
python3 - <<'PY'
from PIL import Image,ImageOps
import numpy as np
chars='@%#*+=-:. '
for fn in ['/tmp/robot0_robotview.png','/tmp/robot1_robotview.png','/tmp/agentview.png']:
 a=np.array(ImageOps.grayscale(Image.open(fn)).resize((100,50)))
 print('\n'+fn)
 for row in a: print(''.join(chars[int(v)*len(chars)//256] for v in row))
PY

# openrua op 23
python3 tools/action/gripper_cmd.py open --arm left; python3 tools/action/gripper_cmd.py open --arm right

# openrua op 24
ps -ef | grep -v grep | grep -E 'robot_bridge|ros' ; tr '\0' ' ' </proc/$(pgrep -f '/robot_bridge' | head -1)/cmdline 2>/dev/null || true; echo; find / -maxdepth 4 -iname '*hammer*' 2>/dev/null | head -30

# openrua op 25
ps -eo pid,user,cmd | grep -E 'bridge|native|python' | tail -30; echo ROS_DOMAIN_ID=$ROS_DOMAIN_ID; ros2 topic echo /clock --once

# openrua op 26
cat /media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro/runs/expanded_capbench_handover/trials/capbench_handover-0/seed0/config.yaml; tail -100 /media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro/runs/expanded_capbench_handover/trials/capbench_handover-0/seed0/moveit.log

# openrua op 27
python3 - <<'PY'
import openrua.robot.sim.bridge.environments.capbench as c,inspect
print(c.__file__)
PY
rg -n "handover|hammer|handle|head" /home/czx/venvs/openrua-bridge/lib/python3.*/site-packages/openrua /media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station -g '*.py' -g '*.yaml' 2>/dev/null | head -100

# openrua op 28
/home/czx/venvs/openrua-bridge/bin/python - <<'PY'
import openrua.robot.sim.bridge.environments.capbench as c,inspect
print(c.__file__)
PY
rg -n "handover|hammer|handle|head" /home/czx/venvs/openrua-bridge/lib/python3.*/site-packages/openrua -g '*.py' | head -100

# openrua op 29
readlink -f /proc/446813/cwd; tr '\0' '\n' </proc/446813/environ | grep -E 'PYTHON|PATH|OPEN|RUA'; find /home/czx/venvs/openrua-bridge -maxdepth 3 -type f | head -20; find /media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station -path '*capbench*' -type f 2>/dev/null | head -50

# openrua op 30
rg -n "Hammer|hammer|Handover|handover|object" /media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro/sources/cap-x/openrua/robot/sim/bridge/environments/capbench.py /media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro/sources/OpenRUA/openrua/robot/sim/bridge/environments/capbench.py; sed -n '1,260p' /media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro/sources/cap-x/openrua/robot/sim/bridge/environments/capbench.py

# openrua op 31
rg -n "class RobosuiteHandoverEnv|hammer|Hammer" /media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro/sources /media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro/native_openrua -g '*.py' -g '*.xml' -g '*.yaml' | head -100

# openrua op 32
cat /media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro/sources/cap-x/env_configs/human_oracle_code/robosuite/two_arm_handover_oracle.yaml; sed -n '1,280p' /media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro/sources/cap-x/capx/integrations/franka/handover.py
