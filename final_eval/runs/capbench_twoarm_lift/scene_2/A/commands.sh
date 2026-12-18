#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.yaml' -g '*.json' | head -200

# openrua op 1
cat README.md && printf '\n--- machine ---\n' && cat docs/10-machine.md && printf '\n--- perception ---\n' && cat docs/20-perception.md && printf '\n--- action ---\n' && cat docs/30-action.md && printf '\n--- patterns ---\n' && cat docs/40-patterns.md && printf '\n--- config ---\n' && cat machine.yaml && printf '\n--- tools ---\n' && cat tools/README.md && printf '\n--- files ---\n' && rg --files

# openrua op 2
cat machine.yaml && printf '\n--- live graph ---\n' && ros2 topic list && printf '\n--- actions ---\n' && ros2 action list && printf '\n--- current joints ---\n' && ros2 topic echo /joint_states --once && printf '\n--- camera docs ---\n' && rg -n "camera|px2world|IK|orientation|simultaneous|two arm|arm" docs/20-perception.md docs/30-action.md docs/40-patterns.md

# openrua op 3
cat docs/20-perception.md; sed -n '1,150p' docs/30-action.md; sed -n '1,240p' tools/perception/cam_snap.py; sed -n '1,240p' tools/perception/px2world.py; sed -n '1,260p' tools/action/ik_move.py

# openrua op 4
python3 - <<'PY'
import cv2
import numpy as np
for f in ['/tmp/bird.png','/tmp/front.png']:
 im=cv2.cvtColor(cv2.imread(f),cv2.COLOR_BGR2RGB)
 print('\n',f, im.shape)
 pix=im.reshape(-1,3)
 # frequent colors quantized bins
 q=(pix//32)*32
 vals,c=np.unique(q,axis=0,return_counts=True)
 for i in np.argsort(c)[-20:][::-1]: print(vals[i].tolist(),int(c[i]))
PY
ros2 topic echo /birdview/color/camera_info --once;

# openrua op 5
command -v chafa viu img2txt jp2 || true; python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/bird.png')
# make ansi color block preview scaled 80x30
im=cv2.resize(im,(80,30))
for row in im:
 print(''.join('\x1b[48;2;%d;%d;%dm '%tuple(map(int,p[::-1])) for p in row)+'\x1b[0m')
PY

# openrua op 6
python3 - <<'PY'
import cv2
im=cv2.cvtColor(cv2.imread('/tmp/bird.png'),cv2.COLOR_BGR2RGB)
im=cv2.resize(im,(80,40))
for row in im:
 s=''
 for r,g,b in row:
  if r>205 and g>205 and b>205:c=' '
  elif r>160 and g<110 and b<130:c='R'
  elif r<70 and g>100 and b>120:c='B'
  elif abs(int(r)-int(g))<15 and abs(int(g)-int(b))<15:c='.'
  elif r>g+15:c='r'
  else:c='+'
  s+=c
 print(s)
PY

# openrua op 7
python3 - <<'PY'
import cv2,numpy as np
im=cv2.cvtColor(cv2.imread('/tmp/bird.png'),cv2.COLOR_BGR2RGB)
for name,mask in [('red',(im[:,:,0]>130)&(im[:,:,0]>im[:,:,1]*1.3)&(im[:,:,0]>im[:,:,2]*1.1)),('blue',(im[:,:,2]>im[:,:,0]*1.4)&(im[:,:,2]>im[:,:,1]*1.15))]:
 n,lab,st,cent=cv2.connectedComponentsWithStats(mask.astype('uint8'))
 print(name, sorted([tuple(s.tolist())+tuple(c.tolist()) for s,c in zip(st[1:],cent[1:]) if s[4]>10],key=lambda x:-x[4])[:30])
PY


# openrua op 8
for p in '314 294' '319 327' '340 303' '292 294' '341 327'; do set -- $p; echo "$p => $(python3 tools/perception/px2world.py birdview $1 $2 2>&1 | tail -1)"; done; echo '--- ik config ---'; grep -n -A15 '^planning:\|^frames:\|^hand:' machine.yaml; echo '--- relevant joints/poses ---';

# openrua op 9
sed -n '45,145p' docs/30-action.md; ros2 topic info /left_servo_node/delta_twist_cmds; ros2 topic info /right_servo_node/delta_twist_cmds; ros2 node list; ros2 service list

# openrua op 10
timeout 2 ros2 run tf2_ros tf2_echo world right_panda_hand 2>/dev/null | head -12; timeout 2 ros2 run tf2_ros tf2_echo world left_panda_link0 2>/dev/null | head -8; timeout 2 ros2 run tf2_ros tf2_echo world right_panda_link0 2>/dev/null | head -8;

# openrua op 11
for p in '280 294' '285 294' '290 294' '295 294' '300 294' '330 294' '335 294' '340 294' '345 294' '350 294' '355 294' '314 280' '314 310'; do set -- $p; printf '%s ' "$p"; python3 tools/perception/px2world.py birdview $1 $2 2>&1 | tail -1; done

# openrua op 12
python3 tools/action/gripper_cmd.py open --arm left && python3 tools/action/gripper_cmd.py open --arm right && python3 - <<'PY'
import rclpy, time
from geometry_msgs.msg import TwistStamped
rclpy.init(); n=rclpy.create_node('coordinated_approach')
pubs=[n.create_publisher(TwistStamped,t,10) for t in ['/left_servo_node/delta_twist_cmds','/right_servo_node/delta_twist_cmds']]
msg=TwistStamped(); msg.twist.linear.z=-0.035
start=time.monotonic()
while time.monotonic()-start < 2.0:
 for p in pubs: p.publish(msg)
 rclpy.spin_once(n,timeout_sec=0.02)
for p in pubs: p.publish(TwistStamped())
rclpy.shutdown()
PY


# openrua op 13
timeout 2 ros2 run tf2_ros tf2_echo world left_panda_hand 2>/dev/null | head -3; timeout 2 ros2 run tf2_ros tf2_echo world right_panda_hand 2>/dev/null | head -3; python3 tools/perception/cam_snap.py birdview /tmp/bird_after.png; ros2 topic echo /left_state_broadcaster/external_wrench --once;

# openrua op 14
timeout 2 ros2 run tf2_ros tf2_echo world right_panda_hand 2>/dev/null | head -3; timeout 2 ros2 run tf2_ros tf2_echo world left_panda_hand 2>/dev/null | head -3; timeout 2 ros2 run tf2_ros tf2_echo world right_panda_hand 2>/dev/null | head -3

# openrua op 15
python3 - <<'PY'
import rclpy,time
from geometry_msgs.msg import TwistStamped
rclpy.init(); n=rclpy.create_node('approach_burst')
pubs=[n.create_publisher(TwistStamped,t,10) for t in ['/left_servo_node/delta_twist_cmds','/right_servo_node/delta_twist_cmds']]
m=TwistStamped();m.twist.linear.z=-0.035
end=time.monotonic()+3.0
while time.monotonic()<end:
 for p in pubs:p.publish(m)
 rclpy.spin_once(n,timeout_sec=.02)
for p in pubs:p.publish(TwistStamped())
rclpy.shutdown()
PY
timeout 2 ros2 run tf2_ros tf2_echo world left_panda_hand 2>/dev/null | head -3; timeout 2 ros2 run tf2_ros tf2_echo world right_panda_hand 2>/dev/null | head -3; ros2 topic echo /joint_states --once | sed -n '1,100p'

# openrua op 16
timeout 2 ros2 run tf2_ros tf2_echo world right_panda_hand 2>/dev/null | head -3; python3 - <<'PY'
import rclpy,time
from geometry_msgs.msg import TwistStamped
rclpy.init(); n=rclpy.create_node('final_approach_burst')
pubs=[n.create_publisher(TwistStamped,t,10) for t in ['/left_servo_node/delta_twist_cmds','/right_servo_node/delta_twist_cmds']]
m=TwistStamped();m.twist.linear.z=-0.03
end=time.monotonic()+3.0
while time.monotonic()<end:
 for p in pubs:p.publish(m)
 rclpy.spin_once(n,timeout_sec=.02)
for p in pubs:p.publish(TwistStamped())
rclpy.shutdown()
PY
timeout 2 ros2 run tf2_ros tf2_echo world left_panda_hand 2>/dev/null | head -3; timeout 2 ros2 run tf2_ros tf2_echo world right_panda_hand 2>/dev/null | head -3

# openrua op 17
python3 - <<'PY'
import rclpy,time
from geometry_msgs.msg import TwistStamped
rclpy.init(); n=rclpy.create_node('right_approach')
p=n.create_publisher(TwistStamped,'/right_servo_node/delta_twist_cmds',10)
m=TwistStamped();m.header.frame_id='right_panda_link0';m.twist.linear.z=-0.03
end=time.monotonic()+3
while time.monotonic()<end:
 m.header.stamp=n.get_clock().now().to_msg();p.publish(m);rclpy.spin_once(n,timeout_sec=.02)
m.twist.linear.z=0;p.publish(m);rclpy.shutdown()
PY
timeout 2 ros2 run tf2_ros tf2_echo world right_panda_hand 2>/dev/null | head -3; python3 tools/perception/cam_snap.py birdview /tmp/bird_now.png;

# openrua op 18
python3 - <<'PY'
import rclpy,time
from geometry_msgs.msg import TwistStamped
rclpy.init();n=rclpy.create_node('right_down')
p=n.create_publisher(TwistStamped,'/right_servo_node/delta_twist_cmds',10);m=TwistStamped();m.header.frame_id='right_panda_link0';m.twist.linear.z=-0.03
end=time.monotonic()+4
while time.monotonic()<end:
 m.header.stamp=n.get_clock().now().to_msg();p.publish(m);rclpy.spin_once(n,timeout_sec=.02)
m.twist.linear.z=0.0;m.header.stamp=n.get_clock().now().to_msg();p.publish(m);rclpy.shutdown()
PY
timeout 2 ros2 run tf2_ros tf2_echo world right_panda_hand 2>/dev/null | head -3; timeout 2 ros2 run tf2_ros tf2_echo world left_panda_hand 2>/dev/null | head -3;

# openrua op 19
ros2 topic echo /right_state_broadcaster/external_wrench --once; ros2 topic echo /left_state_broadcaster/external_wrench --once;

# openrua op 20
python3 - <<'PY'
import rclpy,time
from geometry_msgs.msg import TwistStamped
rclpy.init();n=rclpy.create_node('paired_descent')
topics=[('/left_servo_node/delta_twist_cmds','left_panda_link0'),('/right_servo_node/delta_twist_cmds','right_panda_link0')]
pubs=[n.create_publisher(TwistStamped,t,10) for t,_ in topics]
msgs=[]
for _,frame in topics:
 m=TwistStamped();m.header.frame_id=frame;m.twist.linear.z=-0.05;msgs.append(m)
end=time.monotonic()+2
while time.monotonic()<end:
 for p,m in zip(pubs,msgs):m.header.stamp=n.get_clock().now().to_msg();p.publish(m)
 rclpy.spin_once(n,timeout_sec=.02)
for p,m in zip(pubs,msgs):m.twist.linear.z=0.0;m.header.stamp=n.get_clock().now().to_msg();p.publish(m)
rclpy.shutdown()
PY
timeout 2 ros2 run tf2_ros tf2_echo world left_panda_hand 2>/dev/null | head -3; timeout 2 ros2 run tf2_ros tf2_echo world right_panda_hand 2>/dev/null | head -3; ros2 topic echo /left_state_broadcaster/external_wrench --once | tail -12; ros2 topic echo /right_state_broadcaster/external_wrench --once | tail -12

# openrua op 21
python3 tools/action/gripper_cmd.py closed --arm left > /tmp/grip_left.log 2>&1 & p0=$!; python3 tools/action/gripper_cmd.py closed --arm right > /tmp/grip_right.log 2>&1 & p1=$!; wait $p0; a=$?; wait $p1; b=$?; cat /tmp/grip_left.log /tmp/grip_right.log; echo statuses:$a,$b; ros2 topic echo /joint_states --once

# openrua op 22
cat tools/action/gripper_cmd.py; python3 tools/perception/cam_snap.py birdview /tmp/bird_closed.png;

# openrua op 23
python3 tools/action/gripper_cmd.py closed --arm right; ros2 topic echo /joint_states --once | tail -45;

# openrua op 24
for p in '314 294' '314 280' '314 310'; do set -- $p; printf '%s ' "$p"; python3 tools/perception/px2world.py birdview $1 $2 2>&1 | tail -1; done;

# openrua op 25
python3 - <<'PY'
import rclpy,time
from geometry_msgs.msg import TwistStamped
rclpy.init();n=rclpy.create_node('test_lift')
topics=[('/left_servo_node/delta_twist_cmds','left_panda_link0'),('/right_servo_node/delta_twist_cmds','right_panda_link0')]
pubs=[n.create_publisher(TwistStamped,t,10) for t,_ in topics]
msgs=[]
for _,frame in topics:
 m=TwistStamped();m.header.frame_id=frame;m.twist.linear.z=0.04;msgs.append(m)
end=time.monotonic()+2
while time.monotonic()<end:
 for p,m in zip(pubs,msgs):m.header.stamp=n.get_clock().now().to_msg();p.publish(m)
 rclpy.spin_once(n,timeout_sec=.02)
for p,m in zip(pubs,msgs):m.twist.linear.z=0.0;m.header.stamp=n.get_clock().now().to_msg();p.publish(m)
rclpy.shutdown()
PY
for arm in left right; do timeout 2 ros2 run tf2_ros tf2_echo world ${arm}_panda_hand 2>/dev/null | head -3; done; for p in '314 294' '314 280' '314 310'; do set -- $p; printf '%s ' "$p"; python3 tools/perception/px2world.py birdview $1 $2 2>&1 | tail -1; done;

# openrua op 26
python3 - <<'PY'
import rclpy,time
from geometry_msgs.msg import TwistStamped
rclpy.init();n=rclpy.create_node('coordinated_lift')
topics=[('/left_servo_node/delta_twist_cmds','left_panda_link0'),('/right_servo_node/delta_twist_cmds','right_panda_link0')]
pubs=[n.create_publisher(TwistStamped,t,10) for t,_ in topics]
msgs=[]
for _,frame in topics:
 m=TwistStamped();m.header.frame_id=frame;m.twist.linear.z=0.04;msgs.append(m)
end=time.monotonic()+3
while time.monotonic()<end:
 for p,m in zip(pubs,msgs):m.header.stamp=n.get_clock().now().to_msg();p.publish(m)
 rclpy.spin_once(n,timeout_sec=.02)
for p,m in zip(pubs,msgs):m.twist.linear.z=0.0;m.header.stamp=n.get_clock().now().to_msg();p.publish(m)
rclpy.shutdown()
PY
for arm in left right; do timeout 2 ros2 run tf2_ros tf2_echo world ${arm}_panda_hand 2>/dev/null | head -3; done; for p in '314 294' '314 280' '314 310'; do set -- $p; printf '%s ' "$p"; python3 tools/perception/px2world.py birdview $1 $2 2>&1 | tail -1; done; ros2 topic echo /joint_states --once | tail -20

# openrua op 27
ros2 topic echo /joint_states --once | awk 'BEGIN{p=0} /^name:/{p=0} /^position:/{p=1;next} /^velocity:/{p=0} p{print}' | tail -18; for arm in left right; do timeout 2 ros2 run tf2_ros tf2_echo world ${arm}_panda_hand 2>/dev/null | awk '/Translation:/{print;exit}'; done; for p in '314 294' '314 280' '314 310'; do set -- $p; printf 'pot pixel %s: ' "$p"; python3 tools/perception/px2world.py birdview $1 $2 2>&1 | tail -1; done;

# openrua op 28
python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py frontview /tmp/front.png && ls -lh /tmp/{bird,front}.png && ros2 run tf2_ros tf2_echo world left_panda_hand
