#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && printf '\n-- files --\n' && rg --files -g '!*/.git/*' | head -200 && printf '\n-- dirs --\n' && find . -maxdepth 2 -type d -print

# openrua op 1
cat machine.yaml && printf '\n-- machine --\n' && cat docs/10-machine.md && printf '\n-- perception --\n' && cat docs/20-perception.md && printf '\n-- action --\n' && cat docs/30-action.md && printf '\n-- patterns --\n' && cat docs/40-patterns.md && printf '\n-- tools readme --\n' && cat tools/README.md

# openrua op 2
printf '%s\n' '-- topics --'; ros2 topic list; printf '%s\n' '-- actions --'; ros2 action list; printf '%s\n' '-- cameras --'; rg -n "camera|snapshot|depth|px2world|orientation|quaternion|tcp|IK" docs/20-perception.md docs/30-action.md machine.yaml | head -160

# openrua op 3
mkdir -p /tmp/cube_views && for c in birdview frontview sideview agentview robot0_robotview robot0_eye_in_hand; do echo "== $c =="; timeout 12s python3 tools/perception/cam_snap.py "$c" "/tmp/cube_views/${c}.png" --depth || true; done; ls -lh /tmp/cube_views

# openrua op 4
python3 - <<'PY'
from PIL import Image
import numpy as np, glob, os
for f in glob.glob('/tmp/cube_views/*.png'):
 im=np.array(Image.open(f).convert('RGB'))
 # red dominance, saturate
 m=(im[:,:,0]>100)&(im[:,:,0]>im[:,:,1]*1.5)&(im[:,:,0]>im[:,:,2]*1.5)
 ys,xs=np.where(m)
 print(os.path.basename(f), im.shape, 'red',len(xs), 'bbox', (int(xs.min()),int(ys.min()),int(xs.max()),int(ys.max())) if len(xs) else None, 'centroid', (float(xs.mean()),float(ys.mean())) if len(xs) else None)
PY
printf '\n-- camera info --\n'; for t in /birdview /frontview /sideview /agentview; do echo $t; ros2 topic echo --once "$t/color/camera_info" | rg 'height:|width:|frame_id:|k:' -A4; done

# openrua op 5
sed -n '1,240p' tools/perception/cam_snap.py; printf '\n-- image stats --\n'; python3 - <<'PY'
from PIL import Image
import numpy as np,glob,os
for f in glob.glob('/tmp/cube_views/*.png'):
 a=np.array(Image.open(f)); print(os.path.basename(f), a.shape, a.reshape(-1,3).mean(0), a.reshape(-1,3).min(0), a.reshape(-1,3).max(0), len(np.unique(a.reshape(-1,3),axis=0)))
PY

# openrua op 6
sed -n '62,125p' docs/20-perception.md; printf '\n-- joints --\n'; ros2 topic echo /joint_states --once; printf '\n-- depth stats --\n'; python3 - <<'PY'
import numpy as np,glob,os
for f in glob.glob('/tmp/cube_views/*.npy'):
 a=np.load(f); good=np.isfinite(a)&(a>0); print(os.path.basename(f),a.shape, 'range', (a[good].min(),a[good].max()), 'quant',np.percentile(a[good],[1,5,25,50,75,95,99]))
PY

# openrua op 7
command -v viu || command -v chafa || command -v jp2 || command -v img2txt || true; python3 - <<'PY'
from PIL import Image
import numpy as np
im=np.array(Image.open('/tmp/cube_views/birdview.png').convert('L'))
chars=' .:-=+*#%@'
# crop/full downsample 80x30
for row in im[::16,::8]: print(''.join(chars[min(9,int(v)//26)] for v in row))
PY

# openrua op 8
python3 - <<'PY'
import numpy as np
for name in ['birdview','frontview','sideview','agentview']:
 a=np.load('/tmp/cube_views/'+name+'.npy'); a=np.nan_to_num(a,nan=3.0)
 print('\n',name)
 # each 16x8 block median, map near->dark
 b=a[::16,::8]; lo,hi=np.percentile(a,[2,98]); chars='@%#*+=-:. '
 for row in b:
  print(''.join(chars[min(8,max(0,int((v-lo)/(hi-lo)*9)))] for v in row))
PY

# openrua op 9
for t in /birdview/color/image_raw /frontview/color/image_raw; do echo $t; timeout 5s ros2 topic echo --once $t | head -20; done; printf '\n-- services --\n'; ros2 service list | head -100

# openrua op 10
cat > /tmp/find_red.py <<'PY'
import rclpy, numpy as np
from cv_bridge import CvBridge
from sensor_msgs.msg import Image
cams=['birdview','frontview','sideview','agentview','robot0_robotview','robot0_eye_in_hand']
rclpy.init(); n=rclpy.create_node('find_red'); bridge=CvBridge(); data={}
for c in cams:
 n.create_subscription(Image,f'/{c}/color/image_raw',lambda m,c=c:data.setdefault(c,m),10)
for _ in range(20):
 rclpy.spin_once(n,timeout_sec=.2)
 if len(data)==len(cams): break
for c,m in data.items():
 a=bridge.imgmsg_to_cv2(m,'rgb8'); R,G,B=[a[:,:,i].astype(float) for i in range(3)]
 mask=(R>G*1.25+10)&(R>B*1.25+10)&(R>80)
 ys,xs=np.where(mask)
 print(c, a.shape, 'red',len(xs), 'bbox', (int(xs.min()),int(ys.min()),int(xs.max()),int(ys.max())) if len(xs) else None, 'centroid', (round(xs.mean(),1),round(ys.mean(),1)) if len(xs) else None)
 if len(xs):
  # strongest points and median depth unavailable here
  score=R-G + R-B; k=np.argpartition(score.ravel(),-10)[-10:]; print(' top',[(int(i%a.shape[1]),int(i//a.shape[1]),a.reshape(-1,3)[i].tolist()) for i in k[-5:]])
rclpy.shutdown()
PY
python3 /tmp/find_red.py

# openrua op 11
for spec in 'frontview 326 306' 'birdview 325 294' 'sideview 279 347' 'agentview 336 250' 'robot0_robotview 338 265'; do set -- $spec; echo ==$spec; timeout 10s python3 tools/perception/px2world.py "$1" "$2" "$3" || true; done

# openrua op 12
sed -n '1,260p' tools/action/ik_move.py; sed -n '80,150p' docs/30-action.md; printf '\n-- fk type --\n'; ros2 interface show moveit_msgs/srv/GetPositionFK | head -80

# openrua op 13
timeout 5s ros2 run tf2_ros tf2_echo world panda_hand | head -30

# openrua op 14
python3 tools/action/gripper_cmd.py open && ros2 topic echo /joint_states --once | sed -n '/panda_right_finger_joint1/,+14p'

# openrua op 15
sed -n '1,220p' tools/action/gripper_cmd.py

# openrua op 16
python3 tools/action/ik_move.py 0.010 0.020 0.960 0.036 0.998 -0.007 0.055 4 --at tcp

# openrua op 17
python3 tools/action/ik_move.py 0.010 0.020 0.875 0.036 0.998 -0.007 0.055 3 --at tcp && python3 tools/action/gripper_cmd.py closed && ros2 topic echo /joint_states --once | sed -n '/panda_right_finger_joint1/,+14p'

# openrua op 18
python3 tools/action/ik_move.py 0.010 0.020 1.080 0.036 0.998 -0.007 0.055 4 --at tcp && python3 tools/perception/cam_snap.py frontview /tmp/cube_views/front_after_lift.png --depth && python3 /tmp/find_red.py && ros2 topic echo /joint_states --once | sed -n '/panda_right_finger_joint1/,+14p'

# openrua op 19
for spec in 'frontview 326 120' 'frontview 326 306' 'birdview 320 305' 'robot0_eye_in_hand 321 255'; do set -- $spec; echo ==$spec; timeout 10s python3 tools/perception/px2world.py "$1" "$2" "$3" || true; done; python3 - <<'PY'
import rclpy,numpy as np
from cv_bridge import CvBridge
from sensor_msgs.msg import Image
rclpy.init();n=rclpy.create_node('depthcheck');b=CvBridge(); got={}
for c in ['frontview','birdview','robot0_eye_in_hand']:
 n.create_subscription(Image,f'/{c}/depth/image_raw',lambda m,c=c:got.setdefault(c,m),10)
for _ in range(15): rclpy.spin_once(n,timeout_sec=.2)
for c,m in got.items():
 a=b.imgmsg_to_cv2(m,'passthrough'); print(c,[(p,round(float(a[p[1],p[0]]),4)) for p in ([(326,120),(326,306)] if c=='frontview' else ([(320,305)] if c=='birdview' else [(321,255)]))])
rclpy.shutdown()
PY

# openrua op 20
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.010 0.020 0.810 0.036 0.998 -0.007 0.055 3 --at tcp && python3 tools/action/gripper_cmd.py closed && ros2 topic echo /joint_states --once | sed -n '/panda_right_finger_joint1/,+14p'

# openrua op 21
python3 tools/action/ik_move.py 0.010 0.020 1.050 0.036 0.998 -0.007 0.055 4 --at tcp && python3 tools/perception/cam_snap.py frontview /tmp/cube_views/front_verified.png --depth && python3 /tmp/find_red.py && ros2 topic echo /joint_states --once | sed -n '/panda_right_finger_joint1/,+14p'

# openrua op 22
timeout 10s python3 tools/perception/px2world.py frontview 326 220; timeout 10s python3 tools/perception/px2world.py agentview 337 94; python3 - <<'PY'
import numpy as np
for f in ['/tmp/cube_views/front_verified.npy','/tmp/cube_views/frontview.npy']:
 a=np.load(f); print(f, a[220,326] if 'verified' in f else a[306,326])
PY
