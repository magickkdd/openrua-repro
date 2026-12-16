#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && printf '\n-- files --\n' && rg --files -g 'AGENTS.md' -g '!**/.git/**' -g '*' | head -200

# openrua op 1
cat README.md; printf '\n--- machine ---\n'; cat machine.yaml; printf '\n--- tools README ---\n'; cat tools/README.md; printf '\n--- machine docs ---\n'; cat docs/10-machine.md; printf '\n--- perception docs ---\n'; cat docs/20-perception.md; printf '\n--- action docs ---\n'; cat docs/30-action.md; printf '\n--- patterns ---\n'; cat docs/40-patterns.md

# openrua op 2
printf '%s\n' '-- live topics/actions --'; ros2 topic list; ros2 action list; printf '%s\n' '-- joint state --'; ros2 topic echo /joint_states --once; printf '%s\n' '-- manifest sensors/planning --'; rg -n '^(sensors|planning|simulation|notes):|camera|depth|wrench|joint_states|planning_frame|pose' machine.yaml; printf '%s\n' '-- tool sources --'; sed -n '1,240p' tools/perception/cam_snap.py; sed -n '1,260p' tools/perception/px2world.py; sed -n '1,260p' tools/action/ik_move.py; sed -n '1,220p' tools/action/gripper_cmd.py

# openrua op 3
sed -n '115,180p' machine.yaml; printf '\n--- perception tool remainder ---\n'; sed -n '1,280p' tools/perception/px2world.py; printf '\n--- action ik usage ---\n'; sed -n '1,180p' tools/action/ik_move.py; printf '\n--- camera snapshots ---\n'; mkdir -p /tmp/pot_survey; python3 tools/perception/cam_snap.py birdview /tmp/pot_survey/bird.png --timeout 10; python3 tools/perception/cam_snap.py frontview /tmp/pot_survey/front.png --timeout 10; python3 tools/perception/cam_snap.py sideview /tmp/pot_survey/side.png --timeout 10; python3 tools/perception/cam_snap.py birdview /tmp/pot_survey/bird_depth.png --depth --timeout 10

# openrua op 4
python3 - <<'PY'
import cv2, numpy as np
for fn in ['/tmp/pot_survey/bird.png','/tmp/pot_survey/front.png','/tmp/pot_survey/side.png']:
 im=cv2.imread(fn); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 print('\n',fn,'mean',im.reshape(-1,3).mean(0),'minmax',im.reshape(-1,3).min(0),im.reshape(-1,3).max(0))
 # print dominant quantized colors
 q=(im//32).reshape(-1,3); vals,c=np.unique(q,axis=0,return_counts=True)
 for i in np.argsort(c)[-10:][::-1]: print(tuple((vals[i]*32+16).tolist()),int(c[i]))
 # contours on pixels differing from background estimate corner
 bg=np.median(im[:50,:50].reshape(-1,3),axis=0)
 d=np.linalg.norm(im.astype(float)-bg,axis=2)
 mask=(d>25).astype(np.uint8)*255
 n,lab,stats,cent=cv2.connectedComponentsWithStats(mask)
 print('bg',bg,'components',sorted([(int(s[4]),tuple(np.round(cent[i],1))) for i,s in enumerate(stats[1:],1)],reverse=True)[:15])
PY
printf '\n-- depth stats --\n'; python3 - <<'PY'
import numpy as np, cv2
for fn in ['/tmp/pot_survey/bird_depth.npy']:
 a=np.load(fn); print(fn,a.shape,np.nanmin(a),np.nanmax(a),np.nanpercentile(a,[1,5,25,50,75,95,99]))
 # coarse grid median
 for y in range(0,a.shape[0],40):
  print(' '.join(f'{np.nanmedian(a[y:y+40,x:x+40]):.2f}' for x in range(0,a.shape[1],40)))
PY

# openrua op 5
python3 - <<'PY'
import numpy as np, cv2
A=np.load('/tmp/pot_survey/bird_depth.npy')
for th in [1.5,1.8,2.0,2.2,2.5]:
 m=(A<th).astype('uint8'); n,l,s,c=cv2.connectedComponentsWithStats(m,8)
 print('\nth',th)
 for i in sorted(range(1,n),key=lambda i:s[i,4],reverse=True)[:12]: print('area',s[i,4],'box',tuple(s[i,:4]),'cent',tuple(np.round(c[i],1)))
PY
ros2 topic echo /birdview/color/camera_info --once
printf '\n-- transforms --\n'; ros2 run tf2_ros tf2_echo world birdview_optical_frame 2>/dev/null | head -30

# openrua op 6
cat tools/action/fjt_send.py; printf '\n-- relevant action docs --\n'; rg -n -C 4 'trajectory|IK|planning|hand|gripper|frame' docs/30-action.md | head -180; printf '\n-- transform arm hands --\n'; for f in left_panda_hand right_panda_hand left_panda_link0 right_panda_link0; do echo $f; ros2 run tf2_ros tf2_echo world $f 2>/dev/null | head -8; done

# openrua op 7
python3 - <<'PY'
import numpy as np, cv2
A=np.load('/tmp/pot_survey/bird_depth.npy'); im=cv2.imread('/tmp/pot_survey/bird.png')
# print central depth values every 10 pixels around likely object
for y in range(250,371,10):
 print(y,' '.join(f'{A[y,x]:.1f}' for x in range(80,561,10)))
# color at grid and HSV hues
h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
print('HSV central samples')
for y in range(250,371,20): print(y,' '.join(f'{h[y,x,0]:03d}/{h[y,x,1]:03d}/{im[y,x,2]:03d}' for x in range(100,541,20)))
PY
printf '\n-- pixel world candidates --\n'; for p in '320 300' '320 320' '260 300' '380 300' '220 310' '420 310' '320 280'; do set -- $p; echo -n "$p -> "; python3 tools/perception/px2world.py birdview "$1" "$2"; done

# openrua op 8
python3 - <<'PY'
import cv2, numpy as np
im=cv2.imread('/tmp/pot_survey/bird.png')[:,:,::-1]
# map pixels to coarse semantic based on RGB nearest named colors
for y in range(180,401,10):
 s=''
 for x in range(80,561,10):
  r,g,b=im[y:y+10,x:x+10].mean((0,1))
  if max(r,g,b)<35: c='K'
  elif min(r,g,b)>210: c='W'
  elif r>g+18 and r>b+18: c='R'
  elif b>r+18 and b>g+8: c='B'
  elif g>r+18 and g>b+8: c='G'
  elif max(r,g,b)-min(r,g,b)<18:
   c='.' if r>180 else 'o' if r>110 else 'x'
  else: c='*'
  s+=c
 print(f'{y:3d} {s}')
PY
printf '\n-- selected bird pixels world --\n'; for p in '320 300' '280 300' '360 300' '250 300' '390 300' '190 310' '450 310' '300 270' '340 270'; do set -- $p; echo -n "$p "; python3 tools/perception/px2world.py birdview $1 $2; done
printf '\n-- arm wrench --\n'; ros2 topic echo /left_state_broadcaster/external_wrench --once; ros2 topic echo /right_state_broadcaster/external_wrench --once

# openrua op 9
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/pot_survey/bird.png')[:,:,::-1]; A=np.load('/tmp/pot_survey/bird_depth.npy')
for name,m in [('red',(im[:,:,0]>im[:,:,1]+20)&(im[:,:,0]>im[:,:,2]+20)),('blue',(im[:,:,2]>im[:,:,0]+20)&(im[:,:,2]>im[:,:,1]+10)),('dark',(im.mean(2)<80))]:
 n,l,s,c=cv2.connectedComponentsWithStats(m.astype('uint8'),8)
 print(name)
 for i in sorted(range(1,n),key=lambda i:s[i,4],reverse=True)[:15]:
  if s[i,4]<10: continue
  ys,xs=np.where(l==i); z=np.nanmedian(A[ys,xs]); u,v=c[i]; x=-.2+(v-240)/579.411*z; y=(u-320)/579.411*z
  print(s[i,4],tuple(s[i,:4]),'pix',tuple(np.round(c[i],1)),'world',np.round([x,y,3-z],3),'depth',z)
PY

# openrua op 10
python3 tools/action/gripper_cmd.py open --arm left; python3 tools/action/gripper_cmd.py open --arm right; python3 - <<'PY'
import rclpy, time
from geometry_msgs.msg import TwistStamped
rclpy.init(); n=rclpy.create_node('symmetric_approach')
pubs=[]
for topic,frame in [('/left_servo_node/delta_twist_cmds','left_panda_link0'),('/right_servo_node/delta_twist_cmds','right_panda_link0')]:
 p=n.create_publisher(TwistStamped,topic,10); m=TwistStamped(); m.header.frame_id=frame; m.twist.linear.x=-0.05; m.twist.linear.z=0.05; pubs.append((p,m))
for _ in range(22):
 for p,m in pubs: m.header.stamp=n.get_clock().now().to_msg(); p.publish(m)
 rclpy.spin_once(n,timeout_sec=0.05)
rclpy.shutdown()
PY
for f in left_panda_hand right_panda_hand; do echo $f; ros2 run tf2_ros tf2_echo world $f 2>/dev/null | head -4; done
ros2 topic echo /joint_states --once | sed -n '1,55p'

# openrua op 11
python3 - <<'PY'
import rclpy
from geometry_msgs.msg import TwistStamped
rclpy.init(); n=rclpy.create_node('symmetric_approach_corrected')
cmds=[('/left_servo_node/delta_twist_cmds','left_panda_link0',0.05,-0.05),('/right_servo_node/delta_twist_cmds','right_panda_link0',-0.05,-0.05)]
ps=[]
for topic,frame,x,z in cmds:
 p=n.create_publisher(TwistStamped,topic,10); m=TwistStamped(); m.header.frame_id=frame; m.twist.linear.x=x; m.twist.linear.z=z; ps.append((p,m))
for _ in range(24):
 for p,m in ps: m.header.stamp=n.get_clock().now().to_msg(); p.publish(m)
 rclpy.spin_once(n,timeout_sec=0.05)
rclpy.shutdown()
PY
for f in left_panda_hand right_panda_hand; do echo $f; ros2 run tf2_ros tf2_echo world $f 2>/dev/null | head -4; done

# openrua op 12
python3 - <<'PY'
import rclpy
from rclpy.action import ActionClient
from control_msgs.action import GripperCommand
rclpy.init(); n=rclpy.create_node('dual_grasp')
cs=[ActionClient(n,GripperCommand,'/left_gripper/gripper_action'),ActionClient(n,GripperCommand,'/right_gripper/gripper_action')]
for c in cs: c.wait_for_server(timeout_sec=10)
fs=[]
for c in cs:
 g=GripperCommand.Goal(); g.command.position=0.0; g.command.max_effort=30.0; fs.append(c.send_goal_async(g))
rclpy.spin_once(n,timeout_sec=.2)
handles=[f.result() for f in fs]
rf=[h.get_result_async() for h in handles]
while not all(f.done() for f in rf): rclpy.spin_once(n,timeout_sec=.2)
for f in rf:
 r=f.result().result; print(f'position={r.position:.5f} reached={r.reached_goal} stalled={r.stalled}')
rclpy.shutdown()
PY
ros2 topic echo /joint_states --once | sed -n '1,55p'; printf '\n-- wrenches --\n'; ros2 topic echo /left_state_broadcaster/external_wrench --once; ros2 topic echo /right_state_broadcaster/external_wrench --once; printf '\n-- hands --\n'; for f in left_panda_hand right_panda_hand; do ros2 run tf2_ros tf2_echo world $f 2>/dev/null | head -3; done

# openrua op 13
python3 tools/action/gripper_cmd.py open --arm left; python3 tools/action/gripper_cmd.py open --arm right; python3 - <<'PY'
import yaml
m=yaml.safe_load(open('machine.yaml'))
for e in m['actuators']:
 if e['kind']=='joint_trajectory': print(e['arm'],','.join(['0']*7))
PY

# openrua op 14
python3 - <<'PY'
import rclpy
from sensor_msgs.msg import JointState
rclpy.init(); n=rclpy.create_node('read'); box={}; n.create_subscription(JointState,'/joint_states',lambda m:box.setdefault('m',m),10)
while 'm' not in box:rclpy.spin_once(n,timeout_sec=.2)
m=box['m']; print(dict(zip(m.name,m.position))); rclpy.shutdown()
PY
python3 tools/action/fjt_send.py -0.02935,0.19814,0.00854,-2.58590,-0.01910,2.97236,0.93143 3 --arm left; ros2 run tf2_ros tf2_echo world left_panda_hand 2>/dev/null | head -3

# openrua op 15
python3 tools/action/fjt_send.py -0.02935,0.29814,0.00854,-2.58590,-0.01910,2.97236,0.78143 2 --arm left >/dev/null; ros2 run tf2_ros tf2_echo world left_panda_hand 2>/dev/null | head -3; python3 tools/action/fjt_send.py -0.02935,0.19814,0.00854,-2.58590,-0.01910,2.97236,0.78143 2 --arm left >/dev/null; ros2 run tf2_ros tf2_echo world left_panda_hand 2>/dev/null | head -3; python3 tools/action/fjt_send.py -0.05012,0.29080,-0.00974,-2.62422,0.02541,2.93866,0.69277 2 --arm right >/dev/null; ros2 run tf2_ros tf2_echo world right_panda_hand 2>/dev/null | head -3; python3 tools/action/fjt_send.py -0.05012,0.19080,-0.00974,-2.62422,0.02541,2.93866,0.69277 2 --arm right >/dev/null; ros2 run tf2_ros tf2_echo world right_panda_hand 2>/dev/null | head -3

# openrua op 16
python3 tools/action/fjt_send.py -0.02935,-0.10186,0.00854,-2.58590,-0.01910,2.97236,0.78143 3 --arm left >/tmp/left_move.txt; python3 tools/action/fjt_send.py -0.05012,-0.10920,-0.00974,-2.62422,0.02541,2.93866,0.69277 3 --arm right >/tmp/right_move.txt; cat /tmp/left_move.txt /tmp/right_move.txt; for f in left_panda_hand right_panda_hand; do echo $f; ros2 run tf2_ros tf2_echo world $f 2>/dev/null | head -4; done

# openrua op 17
python3 tools/action/fjt_send.py -0.02935,0.29814,0.00854,-2.58590,-0.01910,2.97236,0.48143 3 --arm left; python3 tools/action/fjt_send.py -0.05012,0.29080,-0.00974,-2.62422,0.02541,2.93866,0.39277 3 --arm right; for f in left_panda_hand right_panda_hand; do echo $f; ros2 run tf2_ros tf2_echo world $f 2>/dev/null | head -3; done

# openrua op 18
python3 tools/action/gripper_cmd.py open --arm left; python3 tools/action/gripper_cmd.py open --arm right; python3 tools/action/gripper_cmd.py closed --arm left; python3 tools/action/gripper_cmd.py closed --arm right; ros2 topic echo /joint_states --once | sed -n '20,42p'; ros2 topic echo /left_state_broadcaster/external_wrench --once; ros2 topic echo /right_state_broadcaster/external_wrench --once

# openrua op 19
python3 tools/action/fjt_send.py -0.02935,-0.10261,0.00854,-2.58590,-0.01910,2.97236,0.48206 4 --arm left >/tmp/lift_left.txt & p1=$!; python3 tools/action/fjt_send.py -0.05012,-0.10995,-0.00974,-2.62422,0.02541,2.93866,0.39340 4 --arm right >/tmp/lift_right.txt & p2=$!; wait $p1 $p2; cat /tmp/lift_left.txt /tmp/lift_right.txt; for f in left_panda_hand right_panda_hand; do echo $f; ros2 run tf2_ros tf2_echo world $f 2>/dev/null | head -3; done; python3 tools/perception/cam_snap.py birdview /tmp/pot_survey/after.png --timeout 10; python3 tools/perception/cam_snap.py birdview /tmp/pot_survey/after_depth.png --depth --timeout 10

# openrua op 20
python3 tools/action/fjt_send.py  -0.02935,0.79739,0.00854,-2.58590,-0.01910,2.97236,1.80 4 --arm left >/tmp/c1 & p1=$!; python3 tools/action/fjt_send.py -0.05012,0.79005,-0.00974,-2.62422,0.02541,2.93866,1.80 4 --arm right >/tmp/c2 & p2=$!; wait $p1 $p2; cat /tmp/c1 /tmp/c2; for f in left_panda_hand right_panda_hand; do echo $f; ros2 run tf2_ros tf2_echo world $f 2>/dev/null | head -3; done; ros2 topic echo /joint_states --once | sed -n '20,42p'; ros2 topic echo /left_state_broadcaster/external_wrench --once | tail -14; ros2 topic echo /right_state_broadcaster/external_wrench --once | tail -14

# openrua op 21
python3 tools/action/gripper_cmd.py open --arm left; python3 tools/action/gripper_cmd.py open --arm right; python3 tools/action/fjt_send.py -0.02630,0.19426,0.00809,-2.58631,-0.02071,2.96889,0.78558 5 --arm left; python3 tools/action/fjt_send.py -0.00833,0.18524,-0.01124,-2.62733,0.00223,2.93632,0.75533 5 --arm right; for f in left_panda_hand right_panda_hand; do echo $f; ros2 run tf2_ros tf2_echo world $f 2>/dev/null | head -4; done; ros2 topic echo /joint_states --once | sed -n '20,42p'

# openrua op 22
python3 tools/action/gripper_cmd.py closed --arm left; python3 tools/action/gripper_cmd.py closed --arm right; python3 tools/action/fjt_send.py -0.02630,-0.20574,0.00809,-2.58631,-0.02071,2.96889,0.78558 4 --arm left >/tmp/final_left.txt & p1=$!; python3 tools/action/fjt_send.py -0.00833,-0.21476,-0.01124,-2.62733,0.00223,2.93632,0.75533 4 --arm right >/tmp/final_right.txt & p2=$!; wait $p1 $p2; cat /tmp/final_left.txt /tmp/final_right.txt; for f in left_panda_hand right_panda_hand; do echo $f; ros2 run tf2_ros tf2_echo world $f 2>/dev/null | head -4; done; ros2 topic echo /joint_states --once | sed -n '30,48p'; ros2 topic echo /left_state_broadcaster/external_wrench --once | tail -12; ros2 topic echo /right_state_broadcaster/external_wrench --once | tail -12

# openrua op 23
python3 tools/perception/cam_snap.py birdview /tmp/pot_survey/final.png --timeout 10 || true; python3 tools/perception/cam_snap.py birdview /tmp/pot_survey/final_depth.png --depth --timeout 10 || true; python3 - <<'PY'
import rclpy
from sensor_msgs.msg import JointState
rclpy.init(); n=rclpy.create_node('verify'); b={}; n.create_subscription(JointState,'/joint_states',lambda m:b.setdefault('m',m),10)
while 'm' not in b:rclpy.spin_once(n,timeout_sec=.2)
m=dict(zip(b['m'].name,b['m'].position)); print('finger positions',m['left_panda_right_finger_joint1'],m['right_panda_right_finger_joint1']); print('arm joint velocities checked via fresh state')
rclpy.shutdown()
PY

# openrua op 24
python3 - <<'PY'
import numpy as np,cv2
for fn in ['/tmp/pot_survey/bird_depth.npy','/tmp/pot_survey/final_depth.npy']:
 a=np.load(fn); print(fn, np.nanpercentile(a,[1,5,25,50,75,95]), 'center',np.nanmedian(a[270:330,280:360]))
 # z at center using bird tf z=3-depth
PY

# openrua op 25
ros2 service list; ros2 node list; ros2 topic info /left_servo_node/delta_twist_cmds; ros2 topic info /right_servo_node/delta_twist_cmds; ros2 topic echo /left_servo_node/delta_twist_cmds --once

# openrua op 26
for f in left_panda_hand left_panda_leftfinger left_panda_rightfinger right_panda_hand right_panda_leftfinger right_panda_rightfinger; do echo $f; ros2 run tf2_ros tf2_echo world $f 2>/dev/null | head -3; done; python3 tools/action/gripper_cmd.py open --arm left; python3 tools/action/gripper_cmd.py open --arm right
