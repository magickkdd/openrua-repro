#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; printf '\n-- files --\n'; rg --files -g 'AGENTS.md' -g '!**/.git/**' -g '*' | head -200; printf '\n-- dirs --\n'; find . -maxdepth 2 -type d -print | sort

# openrua op 1
cat README.md; printf '\n--- machine ---\n'; cat machine.yaml; printf '\n--- tools ---\n'; cat tools/README.md; printf '\n--- machine doc ---\n'; cat docs/10-machine.md; printf '\n--- perception ---\n'; cat docs/20-perception.md; printf '\n--- action ---\n'; cat docs/30-action.md; printf '\n--- patterns ---\n'; cat docs/40-patterns.md

# openrua op 2
printf '%s\n' '--- manifest ---'; sed -n '1,260p' machine.yaml; printf '%s\n' '--- perception doc ---'; sed -n '1,260p' docs/20-perception.md; printf '%s\n' '--- action doc ---'; sed -n '1,320p' docs/30-action.md; printf '%s\n' '--- tool sources ---'; for f in tools/perception/*.py tools/action/*.py; do echo "### $f"; sed -n '1,260p' "$f"; done

# openrua op 3
sed -n '90,240p' machine.yaml; printf '\n--- camera tool ---\n'; sed -n '1,260p' tools/perception/cam_snap.py; printf '\n--- px tool ---\n'; sed -n '1,320p' tools/perception/px2world.py; printf '\n--- fjt ---\n'; sed -n '1,260p' tools/action/fjt_send.py; printf '\n--- grip ---\n'; sed -n '1,260p' tools/action/gripper_cmd.py

# openrua op 4
printf '%s\n' '-- topics --'; ros2 topic list; printf '%s\n' '-- actions --'; ros2 action list; printf '%s\n' '-- joints --'; ros2 topic echo /joint_states --once; printf '%s\n' '-- cameras --'; ros2 topic list | rg 'color/image_raw|depth/image_raw|camera_info' || true; printf '%s\n' '-- tf-ish --'; ros2 topic list | rg 'tf|wrench|external' || true

# openrua op 5
mkdir -p /tmp/pot_scene; for c in agentview birdview frontview sideview; do python3 tools/perception/cam_snap.py "$c" "/tmp/pot_scene/${c}.png" >/tmp/pot_scene/${c}.log 2>&1 || { cat /tmp/pot_scene/${c}.log; exit 1; }; python3 tools/perception/cam_snap.py "$c" "/tmp/pot_scene/${c}_depth.png" --depth >/tmp/pot_scene/${c}_depth.log 2>&1 || { cat /tmp/pot_scene/${c}_depth.log; exit 1; }; done; ls -lh /tmp/pot_scene; for f in /tmp/pot_scene/*.log; do echo "--$f"; cat "$f"; done

# openrua op 6
sed -n '1,280p' tools/perception/px2world.py; printf '\n-- camera infos --\n'; for c in agentview birdview frontview sideview; do echo "###$c"; ros2 topic echo "/$c/color/camera_info" --once | sed -n '1,90p'; done

# openrua op 7
python3 - <<'PY'
import cv2, numpy as np, glob
for fn in glob.glob('/tmp/pot_scene/*[!depth].png'):
 im=cv2.imread(fn); print('\n',fn,im.shape,'mean',im.mean((0,1)),'minmax',im.reshape(-1,3).min(0),im.reshape(-1,3).max(0))
 # coarse grayscale ascii
 g=cv2.cvtColor(im,cv2.COLOR_BGR2GRAY); g=cv2.resize(g,(80,30))
 chars=' .:-=+*#%@'
 for row in g: print(''.join(chars[min(9,int(v)//26)] for v in row))
PY

# openrua op 8
for pair in 'world left_panda_hand' 'world right_panda_hand' 'world left_panda_link0' 'world right_panda_link0' 'world agentview_optical_frame' 'world birdview_optical_frame' 'world frontview_optical_frame' 'world sideview_optical_frame'; do set -- $pair; echo "-- $1 $2"; timeout 2 ros2 run tf2_ros tf2_echo "$1" "$2" 2>/dev/null | tail -20; done

# openrua op 9
python3 - <<'PY'
import cv2,numpy as np
for name in ['birdview','frontview','sideview','agentview']:
 im=cv2.imread('/tmp/pot_scene/'+name+'.png')
 data=im.reshape(-1,3).astype(np.float32)
 _,lab,cen=cv2.kmeans(data,8,None,(cv2.TERM_CRITERIA_EPS+cv2.TERM_CRITERIA_MAX_ITER,30,.5),10,cv2.KMEANS_PP_CENTERS)
 cnt=np.bincount(lab.ravel(),minlength=8)
 print('\n',name)
 for i in np.argsort(-cnt):
  ys,xs=np.where(lab.reshape(im.shape[:2])==i)
  print(i,'n',cnt[i],'BGR',np.round(cen[i],1),'box',(xs.min(),ys.min(),xs.max(),ys.max()))
PY

# openrua op 10
python3 - <<'PY'
import cv2,numpy as np
for name in ['birdview','frontview','sideview','agentview']:
 im=cv2.imread('/tmp/pot_scene/'+name+'.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 print('\n',name)
 for desc,mask in [('sat',hsv[:,:,1]>70),('red',((hsv[:,:,0]<15)|(hsv[:,:,0]>165))&(hsv[:,:,1]>60)),('blue',(hsv[:,:,0]>90)&(hsv[:,:,0]<140)&(hsv[:,:,1]>50)),('dark',np.mean(im,2)<60)]:
  n,lab,st,cen=cv2.connectedComponentsWithStats(mask.astype('uint8'),8)
  comps=[]
  for x,y,w,h,a in st[1:]:
   if a>30: comps.append((int(a),int(x),int(y),int(w),int(h)))
  print(desc,sorted(comps,reverse=True)[:12])
PY

# openrua op 11
python3 - <<'PY'
import numpy as np,cv2
for name in ['birdview','frontview','sideview']:
 d=np.load('/tmp/pot_scene/'+name+'_depth.npy'); print(name,d.shape,'range',np.nanmin(d),np.nanmax(d),'percentiles',np.nanpercentile(d[np.isfinite(d)],[1,5,25,50,75,95,99]))
 # print center region downsample median depth
 for y in range(0,480,40): print(' '.join(f'{np.nanmedian(d[y:y+40,x:x+40]):.2f}' for x in range(0,640,40)))
PY

# openrua op 12
python3 - <<'PY'
import numpy as np,cv2
D=np.load('/tmp/pot_scene/birdview_depth.npy');
for th in [2.15,2.0,1.8,1.6,1.5]:
 m=(D<th).astype('uint8'); n,l,st,c=cv2.connectedComponentsWithStats(m,8); print('\nth',th)
 for x,y,w,h,a in sorted(st[1:],key=lambda z:z[4],reverse=True)[:20]:
  if a>10: print('a',a,'box',x,y,w,h,'cent',tuple(np.round(c[np.where((st[:,0]==x)&(st[:,1]==y))[0][0]],1)))
PY

# openrua op 13
python3 - <<'PY'
import cv2,numpy as np
D=np.load('/tmp/pot_scene/birdview_depth.npy'); I=cv2.imread('/tmp/pot_scene/birdview.png'); hsv=cv2.cvtColor(I,cv2.COLOR_BGR2HSV)
mask=(hsv[:,:,1]>70)&(np.indices(D.shape)[0]>240)&(np.indices(D.shape)[0]<370)&(np.indices(D.shape)[1]>250)&(np.indices(D.shape)[1]<400)
y,x=np.where(mask); z=D[y,x]; good=np.isfinite(z)&(z>0)&(z<3); x=x[good];y=y[good];z=z[good]
X=-.2+(y-240)*z/579.411; Y=(x-320)*z/579.411; Z=3-z
for n,a in [('X',X),('Y',Y),('Z',Z)]: print(n,np.percentile(a,[1,10,50,90,99]))
print('cent',np.mean(X),np.mean(Y),np.mean(Z), 'n',len(X))
# grid central pixel sample color/depth/world
for v in [270,280,290,300,310,320,330,340]:
 print('v',v)
 for u in [270,290,310,330,350,370,390]:
  z=D[v,u]; print(u, f'{z:.2f}', end=';')
 print()
PY

# openrua op 14
rg -n "cartesian|servo|twist|trajectory|joint state|grasp|wrench|camera" docs/30-action.md docs/20-perception.md | head -100; sed -n '1,180p' docs/30-action.md; sed -n '180,330p' docs/30-action.md

# openrua op 15
python3 - <<'PY'
import cv2,numpy as np
I=cv2.imread('/tmp/pot_scene/birdview.png'); hsv=cv2.cvtColor(I,cv2.COLOR_BGR2HSV)
mask=(((hsv[:,:,0]<15)|(hsv[:,:,0]>165))&(hsv[:,:,1]>60)).astype('uint8')
n,l,st,c=cv2.connectedComponentsWithStats(mask,8)
for i in sorted(range(1,n),key=lambda i:st[i,4],reverse=True):
 x,y,w,h,a=st[i];
 if a>10: print(a,(x,y,w,h),c[i])
PY

# openrua op 16
set -e
python3 tools/action/gripper_cmd.py open --arm left > /tmp/pot_scene/open_left.log 2>&1 & p1=$!
python3 tools/action/gripper_cmd.py open --arm right > /tmp/pot_scene/open_right.log 2>&1 & p2=$!
wait $p1; wait $p2
cat /tmp/pot_scene/open_left.log; cat /tmp/pot_scene/open_right.log
ros2 topic echo /joint_states --once | sed -n '/name:/,/velocity:/p'

# openrua op 17
set -e
python3 tools/action/gripper_cmd.py closed --arm left > /tmp/pot_scene/close_left.log 2>&1 & p1=$!
python3 tools/action/gripper_cmd.py closed --arm right > /tmp/pot_scene/close_right.log 2>&1 & p2=$!
wait $p1; wait $p2
cat /tmp/pot_scene/close_left.log; cat /tmp/pot_scene/close_right.log
printf '\n-- wrench left --\n'; ros2 topic echo /left_state_broadcaster/external_wrench --once
printf '\n-- wrench right --\n'; ros2 topic echo /right_state_broadcaster/external_wrench --once
printf '\n-- joints --\n'; ros2 topic echo /joint_states --once | tail -30

# openrua op 18
python3 - <<'PY'
import rclpy, time
from geometry_msgs.msg import TwistStamped
rclpy.init(); n=rclpy.create_node('synchronized_pot_lift')
pl=n.create_publisher(TwistStamped,'/left_servo_node/delta_twist_cmds',10)
pr=n.create_publisher(TwistStamped,'/right_servo_node/delta_twist_cmds',10)
ml=TwistStamped(); mr=TwistStamped(); ml.header.frame_id='left_panda_link0'; mr.header.frame_id='right_panda_link0'
ml.twist.linear.z=0.05; mr.twist.linear.z=0.05
for _ in range(40):
    ml.header.stamp=n.get_clock().now().to_msg(); mr.header.stamp=ml.header.stamp
    pl.publish(ml); pr.publish(mr); rclpy.spin_once(n,timeout_sec=0.05)
stop=TwistStamped(); stop.header.frame_id='left_panda_link0'; stop2=TwistStamped(); stop2.header.frame_id='right_panda_link0'
for _ in range(4): pl.publish(stop); pr.publish(stop2); rclpy.spin_once(n,timeout_sec=0.05)
n.destroy_node(); rclpy.shutdown()
PY
printf '\n-- hand TF after small lift --\n'; for f in left_panda_hand right_panda_hand; do echo "### $f"; timeout 2 ros2 run tf2_ros tf2_echo world "$f" 2>/dev/null | grep -m1 Translation; done
printf '\n-- wrenches --\n'; ros2 topic echo /left_state_broadcaster/external_wrench --once | sed -n '/force:/,/torque:/p'; ros2 topic echo /right_state_broadcaster/external_wrench --once | sed -n '/force:/,/torque:/p'

# openrua op 19
python3 - <<'PY'
import rclpy
from geometry_msgs.msg import TwistStamped
rclpy.init(); n=rclpy.create_node('synchronized_pot_lift_stage2')
pl=n.create_publisher(TwistStamped,'/left_servo_node/delta_twist_cmds',10); pr=n.create_publisher(TwistStamped,'/right_servo_node/delta_twist_cmds',10)
ml=TwistStamped(); mr=TwistStamped(); ml.header.frame_id='left_panda_link0'; mr.header.frame_id='right_panda_link0'; ml.twist.linear.z=0.05; mr.twist.linear.z=0.05
for _ in range(250):
    stamp=n.get_clock().now().to_msg(); ml.header.stamp=stamp; mr.header.stamp=stamp; pl.publish(ml); pr.publish(mr); rclpy.spin_once(n,timeout_sec=0.02)
stop=TwistStamped(); stop.header.frame_id='left_panda_link0'; stop2=TwistStamped(); stop2.header.frame_id='right_panda_link0'
for _ in range(5): pl.publish(stop); pr.publish(stop2); rclpy.spin_once(n,timeout_sec=0.03)
n.destroy_node(); rclpy.shutdown()
PY
for f in left_panda_hand right_panda_hand; do echo "### $f"; timeout 2 ros2 run tf2_ros tf2_echo world "$f" 2>/dev/null | grep -m1 Translation; done
ros2 topic echo /left_state_broadcaster/external_wrench --once | sed -n '/force:/,/torque:/p'; ros2 topic echo /right_state_broadcaster/external_wrench --once | sed -n '/force:/,/torque:/p'

# openrua op 20
python3 - <<'PY'
import rclpy
from geometry_msgs.msg import TwistStamped
rclpy.init(); n=rclpy.create_node('level_pot_lift')
p=n.create_publisher(TwistStamped,'/right_servo_node/delta_twist_cmds',10)
m=TwistStamped(); m.header.frame_id='right_panda_link0'; m.twist.linear.z=0.05
for _ in range(38): m.header.stamp=n.get_clock().now().to_msg(); p.publish(m); rclpy.spin_once(n,timeout_sec=0.025)
s=TwistStamped(); s.header.frame_id='right_panda_link0'
for _ in range(5): p.publish(s); rclpy.spin_once(n,timeout_sec=0.03)
n.destroy_node(); rclpy.shutdown()
PY
printf '\n-- final hand TF --\n'; for f in left_panda_hand right_panda_hand; do echo "### $f"; timeout 2 ros2 run tf2_ros tf2_echo world "$f" 2>/dev/null | grep -m1 Translation; done
printf '\n-- final grippers --\n'; ros2 topic echo /joint_states --once | tail -24
printf '\n-- final wrench left --\n'; ros2 topic echo /left_state_broadcaster/external_wrench --once | sed -n '/force:/,/torque:/p'
printf '\n-- final wrench right --\n'; ros2 topic echo /right_state_broadcaster/external_wrench --once | sed -n '/force:/,/torque:/p'
python3 tools/perception/cam_snap.py birdview /tmp/pot_scene/final_bird.png >/tmp/pot_scene/final_bird.log 2>&1
python3 tools/perception/cam_snap.py birdview /tmp/pot_scene/final_bird_depth.png --depth >/tmp/pot_scene/final_bird_depth.log 2>&1
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/pot_scene/final_bird.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=((hsv[:,:,0]<15)|(hsv[:,:,0]>165))&(hsv[:,:,1]>60); n,l,st,c=cv2.connectedComponentsWithStats(m.astype('uint8'),8); print('\nfinal red components:',[(int(a),int(x),int(y),int(w),int(h)) for x,y,w,h,a in st[1:] if a>100])
PY

# openrua op 21
for c in frontview sideview; do python3 tools/perception/cam_snap.py "$c" "/tmp/pot_scene/final_${c}.png" >/dev/null 2>&1; done
python3 - <<'PY'
import cv2,numpy as np
for c in ['frontview','sideview']:
 print(c)
 for tag in ['', 'final_']:
  im=cv2.imread(f'/tmp/pot_scene/{tag}{c}.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=(((hsv[:,:,0]<15)|(hsv[:,:,0]>165))&(hsv[:,:,1]>60)).astype('uint8'); n,l,st,cen=cv2.connectedComponentsWithStats(m,8); comps=[(int(a),int(x),int(y),int(w),int(h)) for x,y,w,h,a in st[1:] if a>300]; print(tag or 'initial',comps)
PY

# openrua op 22
python3 tools/perception/cam_snap.py frontview /tmp/pot_scene/final_front_depth.png --depth >/dev/null 2>&1
python3 - <<'PY'
import numpy as np
for c in ['frontview','sideview']:
 a=np.load('/tmp/pot_scene/'+c+'_depth.npy'); b=np.load('/tmp/pot_scene/final_'+c+'_depth.npy') if __import__('os').path.exists('/tmp/pot_scene/final_'+c+'_depth.npy') else None
 if b is None: continue
 # object central ROI based on initial red pot area
 roi=a[240:350,250:400]; roib=b[240:350,250:400]
 print(c,'initial median/min',np.nanmedian(roi),np.nanmin(roi),'final median/min',np.nanmedian(roib),np.nanmin(roib),'mean delta',np.nanmean(roib-roi))
PY

# openrua op 23
python3 - <<'PY'
import numpy as np, os
for c,fn in [('frontview','final_front_depth.npy')]:
 a=np.load('/tmp/pot_scene/'+c+'_depth.npy'); b=np.load('/tmp/pot_scene/'+fn)
 for box in [(240,350,250,400),(250,340,280,380)]:
  y1,y2,x1,x2=box; roi=a[y1:y2,x1:x2]; roib=b[y1:y2,x1:x2]; print(box,'initial',np.nanmedian(roi),np.nanmin(roi),'final',np.nanmedian(roib),np.nanmin(roib),'delta',np.nanmean(roib-roi))
PY

# openrua op 24
python3 - <<'PY'
import numpy as np,cv2
D=np.load('/tmp/pot_scene/frontview_depth.npy'); I=cv2.imread('/tmp/pot_scene/frontview.png');
for v in [260,280,300,320,340]:
 print('v',v)
 for u in range(200,441,10):
  print(f'{u}:{D[v,u]:.2f}',end=' ')
 print()
PY
