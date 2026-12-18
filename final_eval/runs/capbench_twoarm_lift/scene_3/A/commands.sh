#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' -g '*.txt' | head -200

# openrua op 1
cat README.md && printf '\n--- machine ---\n' && cat machine.yaml && printf '\n--- docs ---\n' && for f in docs/*.md tools/README.md; do echo "--- $f"; cat "$f"; done && printf '\n--- tool help ---\n' && for f in tools/perception/cam_snap.py tools/action/ik_move.py tools/action/gripper_cmd.py tools/action/fjt_send.py; do echo "--- $f"; sed -n '1,240p' "$f"; done

# openrua op 2
rg -n "camera|handle|pot|frame|ik_move|base_goto|joint_states|world" machine.yaml docs/20-perception.md docs/30-action.md docs/40-patterns.md tools/README.md && printf '\n--- live ROS ---\n' && ros2 topic list && ros2 topic echo /joint_states --once

# openrua op 3
sed -n '131,175p' machine.yaml; sed -n '62,118p' docs/20-perception.md; sed -n '90,145p' docs/30-action.md; sed -n '1,220p' tools/action/ik_move.py; sed -n '1,140p' tools/perception/cam_snap.py; sed -n '1,140p' tools/perception/px2world.py

# openrua op 4
python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py frontview /tmp/front.png && python3 tools/perception/cam_snap.py sideview /tmp/side.png && ls -l /tmp/{bird,front,side}.png && ros2 service list && ros2 action list

# openrua op 5
command -v chafa || command -v viu || command -v jp2 || true; python3 - <<'PY'
from PIL import Image
for fn in ['/tmp/bird.png','/tmp/front.png','/tmp/side.png']:
 im=Image.open(fn).convert('RGB').resize((80,40))
 print('\n',fn)
 for y in range(40):
  s=''
  for x in range(80):
   r,g,b=im.getpixel((x,y))
   if r>g*1.3 and r>b*1.2: c='R'
   elif g>r*1.25 and g>b*1.1: c='G'
   elif b>r*1.25 and b>g*1.1: c='B'
   elif max(r,g,b)<70:c='#'
   elif min(r,g,b)>180:c=' '
   else:c='.'
   s+=c
  print(s)
PY

# openrua op 6
for p in '320 300' '285 295' '355 295' '320 280' '320 315'; do set -- $p; echo -n "$p: "; python3 tools/perception/px2world.py birdview "$1" "$2"; done

# openrua op 7
for x in 270 280 290 300 310 320 330 340 350 360 370; do printf "$x: "; python3 tools/perception/px2world.py birdview $x 300 2>&1 | head -1; done

# openrua op 8
sed -n '1,240p' tools/action/ik_move.py; sed -n '1,90p' tools/action/gripper_cmd.py; sed -n '105,130p' docs/30-action.md

# openrua op 9
python3 - <<'PY'
import rclpy,time
from geometry_msgs.msg import TwistStamped
rclpy.init(); n=rclpy.create_node('coordinated_servo')
topics=['/left_servo_node/delta_twist_cmds','/right_servo_node/delta_twist_cmds']
ps=[n.create_publisher(TwistStamped,t,10) for t in topics]
frames=['left_panda_link0','right_panda_link0']
def burst(vs,d):
 end=time.monotonic()+d
 while time.monotonic()<end:
  for p,frame,v in zip(ps,frames,vs):
   m=TwistStamped();m.header.frame_id=frame
   m.twist.linear.x=float(v[0]);m.twist.linear.y=float(v[1]);m.twist.linear.z=float(v[2]);p.publish(m)
  rclpy.spin_once(n,timeout_sec=.01)
 time.sleep(.3)
burst([(0.04,0.08,0.0),(0.10,-0.10,0.0)],0.5)
burst([(0.0,0.0,-0.06),(0.0,0.0,-0.06)],2.0)
for p,frame in zip(ps,frames):
 m=TwistStamped();m.header.frame_id=frame;p.publish(m)
n.destroy_node();rclpy.shutdown()
PY

# openrua op 10
timeout 2 ros2 run tf2_ros tf2_echo world left_panda_hand 2>/dev/null | head -9; timeout 2 ros2 run tf2_ros tf2_echo world right_panda_hand 2>/dev/null | head -9; ros2 topic echo /joint_states --once | sed -n '1,40p'

# openrua op 11
timeout 2 ros2 run tf2_ros tf2_echo world left_panda_link0 2>/dev/null | head -8; timeout 2 ros2 run tf2_ros tf2_echo world right_panda_link0 2>/dev/null | head -8; ros2 param list /left_servo_node; ros2 param list /right_servo_node

# openrua op 12
timeout 2 ros2 run tf2_ros tf2_echo world right_panda_link0 2>/dev/null | head -8;

# openrua op 13
python3 tools/action/gripper_cmd.py open --arm left && python3 tools/action/gripper_cmd.py open --arm right && python3 - <<'PY'
import rclpy,time
from geometry_msgs.msg import TwistStamped
rclpy.init();n=rclpy.create_node('lower_to_handles')
t=['/left_servo_node/delta_twist_cmds','/right_servo_node/delta_twist_cmds']; f=['left_panda_link0','right_panda_link0'];p=[n.create_publisher(TwistStamped,x,10) for x in t]
end=time.monotonic()+1.8
while time.monotonic()<end:
 for pub,frame in zip(p,f):
  m=TwistStamped();m.header.frame_id=frame;m.twist.linear.z=-0.06;pub.publish(m)
 rclpy.spin_once(n,timeout_sec=.01)
for pub,frame in zip(p,f):
 m=TwistStamped();m.header.frame_id=frame;pub.publish(m)
n.destroy_node();rclpy.shutdown()
PY


# openrua op 14
timeout 2 ros2 run tf2_ros tf2_echo world left_panda_hand 2>/dev/null | head -3; timeout 2 ros2 run tf2_ros tf2_echo world right_panda_hand 2>/dev/null | head -3; python3 tools/perception/cam_snap.py birdview /tmp/bird_after.png; python3 tools/perception/cam_snap.py birdview --depth >/dev/null

# openrua op 15
ros2 topic info /left_servo_node/delta_twist_cmds -v; python3 - <<'PY'
from PIL import Image
import numpy as np
im=np.array(Image.open('/tmp/bird_after.png').convert('RGB'));r,g,b=im[:,:,0],im[:,:,1],im[:,:,2]
mask=(r>120)&(r>g*1.3)&(r>b*1.2);y,x=np.where(mask);print('red',x.min(),x.max(),y.min(),y.max())
PY

# openrua op 16
python3 - <<'PY'
import rclpy,time
from geometry_msgs.msg import TwistStamped
rclpy.init();n=rclpy.create_node('servo_descent')
ps=[n.create_publisher(TwistStamped,t,10) for t in ['/left_servo_node/delta_twist_cmds','/right_servo_node/delta_twist_cmds']];fs=['left_panda_link0','right_panda_link0']
end=time.monotonic()+6.0
while time.monotonic()<end:
 for p,f in zip(ps,fs):
  m=TwistStamped();m.header.frame_id=f;m.twist.linear.z=-0.04;p.publish(m)
 rclpy.spin_once(n,timeout_sec=.02)
 time.sleep(.02)
for p,f in zip(ps,fs):
 m=TwistStamped();m.header.frame_id=f;p.publish(m)
n.destroy_node();rclpy.shutdown()
PY
timeout 2 ros2 run tf2_ros tf2_echo world left_panda_hand 2>/dev/null | head -3; timeout 2 ros2 run tf2_ros tf2_echo world right_panda_hand 2>/dev/null | head -3

# openrua op 17
python3 - <<'PY'
import rclpy,time
from geometry_msgs.msg import TwistStamped
rclpy.init();n=rclpy.create_node('left_nudge');p=n.create_publisher(TwistStamped,'/left_servo_node/delta_twist_cmds',10);end=time.monotonic()+3
while time.monotonic()<end:
 m=TwistStamped();m.header.frame_id='left_panda_link0';m.twist.linear.z=-0.05;p.publish(m);rclpy.spin_once(n,timeout_sec=.02);time.sleep(.03)
n.destroy_node();rclpy.shutdown()
PY
timeout 2 ros2 run tf2_ros tf2_echo world left_panda_hand 2>/dev/null | head -3; ros2 topic echo /left_state_broadcaster/external_wrench --once

# openrua op 18
python3 - <<'PY'
import rclpy,time
from geometry_msgs.msg import TwistStamped
rclpy.init();n=rclpy.create_node('retreat_from_contact');ps=[n.create_publisher(TwistStamped,t,10) for t in ['/left_servo_node/delta_twist_cmds','/right_servo_node/delta_twist_cmds']];fs=['left_panda_link0','right_panda_link0'];end=time.monotonic()+2
while time.monotonic()<end:
 for p,f in zip(ps,fs):
  m=TwistStamped();m.header.frame_id=f;m.twist.linear.z=0.03;p.publish(m)
 rclpy.spin_once(n,timeout_sec=.02);time.sleep(.03)
for p,f in zip(ps,fs):
 m=TwistStamped();m.header.frame_id=f;p.publish(m)
n.destroy_node();rclpy.shutdown()
PY
timeout 2 ros2 run tf2_ros tf2_echo world left_panda_hand 2>/dev/null | head -3; timeout 2 ros2 run tf2_ros tf2_echo world right_panda_hand 2>/dev/null | head -3; ros2 topic echo /left_state_broadcaster/external_wrench --once | sed -n '1,18p'; ros2 topic echo /right_state_broadcaster/external_wrench --once | sed -n '1,18p'

# openrua op 19
python3 - <<'PY'
import rclpy,time
from geometry_msgs.msg import TwistStamped
rclpy.init(); n=rclpy.create_node('coordinated_servo')
ps=[n.create_publisher(TwistStamped,t,10) for t in ['/left_servo_node/delta_twist_cmds','/right_servo_node/delta_twist_cmds']]
def burst(vs,d):
 end=time.monotonic()+d
 while time.monotonic()<end:
  for p,v in zip(ps,vs):
   m=TwistStamped();m.header.frame_id='left_panda_link0' if p==ps[0] else 'right_panda_link0';m.twist.linear.x,m.twist.linear.y,m.twist.linear.z=v;p.publish(m)
  rclpy.spin_once(n,timeout_sec=.01)
 time.sleep(.3)
# Move laterally and forward over the pot while remaining high.
burst([(0.04,0.08,0),(0.10,-0.10,0)],0.5)
# Lower together by about 18 cm toward the two handle grasp points.
burst([(0,0,-0.08),(0,0,-0.08)],2.2)
for p in ps:p.publish(TwistStamped())
n.destroy_node();rclpy.shutdown()
PY
ros2 run tf2_ros tf2_echo world left_panda_hand

# openrua op 20
python3 - <<'PY'
from PIL import Image
import numpy as np
im=np.array(Image.open('/tmp/bird.png').convert('RGB'))
r,g,b=im[:,:,0],im[:,:,1],im[:,:,2]
mask=(r>120)&(r>g*1.3)&(r>b*1.2)
y,x=np.where(mask)
print('red bbox',x.min(),x.max(),y.min(),y.max(),'count',len(x))
# rows x ranges with robust red pixels
for yy in range(y.min(),y.max()+1,5):
 xx=np.where(mask[yy])[0]
 if len(xx): print(yy,xx.min(),xx.max(),len(xx))
PY
python3 tools/perception/cam_snap.py birdview --depth >/dev/null
ros2 topic echo /birdview/color/camera_info --once | head -35
ros2 run tf2_ros tf2_echo world birdview_optical_frame

# openrua op 21
sed -n '1,55p' docs/30-action.md; sed -n '90,130p' machine.yaml; ros2 run tf2_ros tf2_echo world left_panda_hand

# openrua op 22
ros2 run tf2_ros tf2_echo world right_panda_hand
