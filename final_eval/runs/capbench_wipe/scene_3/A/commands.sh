#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200; ls -la

# openrua op 1
cat README.md; cat docs/10-machine.md; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; cat tools/README.md; cat machine.yaml;

# openrua op 2
cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; ls tools/perception tools/action; ros2 topic list

# openrua op 3
sed -n '1,240p' tools/perception/cam_snap.py; sed -n '1,260p' tools/action/ik_move.py; sed -n '1,220p' docs/30-action.md; python3 tools/perception/cam_snap.py birdview

# openrua op 4
python3 tools/perception/cam_snap.py birdview --depth; python3 tools/perception/cam_snap.py frontview; python3 tools/perception/cam_snap.py sideview; ros2 topic echo /joint_states --once; ros2 run tf2_ros tf2_echo world panda_hand --once

# openrua op 5
python3 - <<'PY'
import cv2,numpy as np
for f in ['birdview.png','frontview.png','sideview.png']:
 im=cv2.imread(f); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 # brown hue 5-30, moderate saturation, not bright
 m=cv2.inRange(hsv,np.array([5,45,25]),np.array([30,255,210]))
 n,l,st,cen=cv2.connectedComponentsWithStats(m)
 print('\n',f,'overall',int(m.sum()/255))
 print(sorted([(int(a[4]),tuple(map(int,c)),tuple(map(int,a[:4]))) for a,c in zip(st[1:],cen[1:])],reverse=True)[:15])
PY
ros2 topic echo /joint_states --once

# openrua op 6
python3 - <<'PY'
import cv2,numpy as np
for f in ['birdview.png','frontview.png','sideview.png']:
 a=cv2.imread(f); hsv=cv2.cvtColor(a,cv2.COLOR_BGR2HSV)
 print('\n',f)
 # dominant saturated colors
 h=hsv[:,:,0];s=hsv[:,:,1];v=hsv[:,:,2]
 for low,hi in [(0,10),(10,20),(20,30),(30,40),(40,60),(60,90),(90,130)]:
  m=(h>=low)&(h<hi)&(s>80)&(v>40)
  print((low,hi),int(m.sum()), 'bbox', (np.where(m)[1].min(),np.where(m)[0].min(),np.where(m)[1].max(),np.where(m)[0].max()) if m.any() else '-')
PY
ros2 topic echo /birdview/color/camera_info --once; python3 tools/perception/px2world.py birdview 320 240

# openrua op 7
python3 tools/perception/px2world.py birdview 308 330; python3 tools/perception/px2world.py birdview 280 330; python3 tools/perception/px2world.py birdview 335 330; python3 tools/perception/px2world.py frontview 308 295; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once; ros2 action list;

# openrua op 8
timeout 3 ros2 run tf2_ros tf2_echo world panda_hand; ros2 topic echo /robot0_eye_in_hand/color/image_raw --once >/dev/null; python3 - <<'PY'
import numpy as np
D=np.load('birdview_depth.npy')
for y in [312,320,330,340,349]:
 for x in [254,280,308,335,361]: print((x,y),D[y,x],end='; ')
 print()
PY
sed -n '1,240p' tools/action/fjt_send.py;

# openrua op 9
python3 tools/action/ik_move.py 0.126 -0.044 1.05 -0.014 0.999 0 0.043 5

# openrua op 10
timeout 2 ros2 run tf2_ros tf2_echo world panda_hand; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once; python3 tools/perception/cam_snap.py birdview;

# openrua op 11
python3 tools/action/ik_move.py 0.126 -0.044 1.03 -0.016 0.999 0 0.042 3; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 12
python3 tools/action/ik_move.py 0.126 -0.044 1.01 -0.016 0.999 0 0.042 3; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 13
python3 tools/action/ik_move.py 0.126 -0.044 0.98 -0.016 0.999 0 0.042 3; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 14
python3 tools/perception/px2world.py birdview 308 330; python3 tools/perception/px2world.py birdview 308 320; sed -n '1,240p' tools/perception/px2world.py;

# openrua op 15
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('birdview.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=cv2.inRange(hsv,np.array([10,100,35]),np.array([20,255,245])); n,l,s,c=cv2.connectedComponentsWithStats(m);print(sorted([(int(a[4]),tuple(c[i].round(1)),tuple(a[:4])) for i,a in enumerate(s) if i],reverse=True)[:10])
PY


# openrua op 16
python3 tools/perception/px2world.py birdview 265 334; python3 tools/perception/px2world.py birdview 347 325; ros2 topic echo /joint_states --once

# openrua op 17
python3 tools/action/ik_move.py 0.140 -0.199 1.05 -0.016 0.999 0 0.042 5; timeout 2 ros2 run tf2_ros tf2_echo world panda_hand

# openrua op 18
python3 tools/action/ik_move.py 0.140 -0.199 1.02 -0.019 0.999 0 0.042 3; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once;

# openrua op 19
python3 tools/action/ik_move.py 0.140 -0.199 0.99 -0.019 0.999 0 0.042 3; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once; python3 tools/perception/cam_snap.py birdview

# openrua op 20
python3 tools/action/ik_move.py 0.140 -0.199 0.96 -0.019 0.999 0 0.042 3; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once;

# openrua op 21
python3 tools/action/ik_move.py 0.140 -0.245 0.96 -0.019 0.999 0 0.042 4; python3 tools/action/ik_move.py 0.140 -0.145 0.96 -0.019 0.999 0 0.042 4; python3 tools/action/ik_move.py 0.140 -0.245 0.96 -0.019 0.999 0 0.042 4; python3 tools/perception/cam_snap.py birdview

# openrua op 22
ros2 topic echo /joint_states --once; python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('birdview.png');h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for bounds in [([10,100,35],[20,255,245]),([5,45,25],[30,255,210])]:
 m=cv2.inRange(h,np.array(bounds[0]),np.array(bounds[1])); n,l,s,c=cv2.connectedComponentsWithStats(m);print('area',int(m.sum()/255),'comps',sorted([int(a[4]) for a in s[1:]],reverse=True)[:8])
PY
timeout 3 ros2 run tf2_ros tf2_echo world panda_hand

# openrua op 23
python3 tools/action/ik_move.py 0.140 -0.199 1.15 -0.019 0.999 0 0.042 6

# openrua op 24
python3 - <<'PY'
import rclpy,yaml
from geometry_msgs.msg import TwistStamped
rclpy.init();n=rclpy.create_node('wipe_servo_step');p=n.create_publisher(TwistStamped,'/servo_node/delta_twist_cmds',10)
m=TwistStamped();m.header.frame_id='panda_link0';m.twist.linear.z=-0.04
for _ in range(12):
 m.header.stamp=n.get_clock().now().to_msg();p.publish(m);rclpy.spin_once(n,timeout_sec=0.05)
n.destroy_node();rclpy.shutdown()
PY
ros2 topic echo /joint_states --once; timeout 2 ros2 run tf2_ros tf2_echo world panda_hand

# openrua op 25
python3 tools/action/ik_move.py 0.140 -0.199 0.90 -0.019 0.999 0 0.042 4; ros2 topic echo /joint_states --once; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 26
python3 tools/action/ik_move.py 0.140 -0.199 1.15 -0.019 0.999 0 0.042 6; ros2 topic echo /joint_states --once; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 27
python3 tools/perception/cam_snap.py birdview; python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('birdview.png');h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV);m=cv2.inRange(h,np.array([10,100,35]),np.array([20,255,245]));n,l,s,c=cv2.connectedComponentsWithStats(m);print('brown pixels',int(m.sum()/255),'largest components',sorted(map(int,s[1:,4]),reverse=True)[:5])
PY
