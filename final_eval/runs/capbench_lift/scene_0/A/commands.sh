#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && printf '\n-- files --\n' && rg --files -g '!*~' -g '!*.pyc' | sed -n '1,120p' && printf '\n-- instructions --\n' && find .. -name AGENTS.md -print

# openrua op 1
cat README.md && printf '\n--- machine ---\n' && cat machine.yaml && printf '\n--- tools ---\n' && cat tools/README.md && printf '\n--- machine doc ---\n' && cat docs/10-machine.md && printf '\n--- perception ---\n' && cat docs/20-perception.md && printf '\n--- action ---\n' && cat docs/30-action.md && printf '\n--- patterns ---\n' && cat docs/40-patterns.md

# openrua op 2
printf '%s\n' '--- machine.yaml ---'; sed -n '1,240p' machine.yaml; printf '%s\n' '--- perception doc ---'; sed -n '1,260p' docs/20-perception.md; printf '%s\n' '--- action doc ---'; sed -n '1,320p' docs/30-action.md; printf '%s\n' '--- tools readme ---'; cat tools/README.md; printf '%s\n' '--- live topics/actions ---'; ros2 topic list; ros2 action list

# openrua op 3
printf '%s\n' '--- camera tool ---'; sed -n '1,260p' tools/perception/cam_snap.py; printf '%s\n' '--- px tool ---'; sed -n '1,300p' tools/perception/px2world.py; printf '%s\n' '--- ik tool ---'; sed -n '1,320p' tools/action/ik_move.py; printf '%s\n' '--- relevant perception/action docs ---'; rg -n "camera|pixel|depth|IK|orientation|tcp|hand|gripper|joint" docs/20-perception.md docs/30-action.md | head -120; printf '%s\n' '--- joint state ---'; ros2 topic echo /joint_states --once

# openrua op 4
mkdir -p /tmp/panda_scene && for c in agentview birdview frontview sideview; do python3 tools/perception/cam_snap.py "$c" "/tmp/panda_scene/${c}.png"; python3 tools/perception/cam_snap.py "$c" "/tmp/panda_scene/${c}_depth.png" --depth; done; python3 - <<'PY'
from pathlib import Path
import cv2, numpy as np
for p in sorted(Path('/tmp/panda_scene').glob('*.png')):
 im=cv2.imread(str(p), cv2.IMREAD_UNCHANGED)
 print(p.name, im.shape, im.dtype, 'minmax', (float(np.nanmin(im)),float(np.nanmax(im))))
 if not p.name.endswith('_depth.png'):
  hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
  mask=((hsv[:,:,0]<10)|(hsv[:,:,0]>170))&(hsv[:,:,1]>100)&(hsv[:,:,2]>80)
  n,lab,stats,cents=cv2.connectedComponentsWithStats(mask.astype('uint8'))
  comps=[]
  for i in range(1,n):
   if stats[i,cv2.CC_STAT_AREA]>20: comps.append((int(stats[i,cv2.CC_STAT_AREA]),tuple(np.round(cents[i],1)),stats[i].tolist()))
  print(' red comps',sorted(comps,reverse=True)[:10])
PY

# openrua op 5
sed -n '1,240p' tools/action/ik_move.py; sed -n '1,160p' docs/30-action.md; sed -n '60,150p' docs/20-perception.md; grep -A30 '^  notes:' machine.yaml

# openrua op 6
for p in 'agentview 340 260' 'agentview 330 250' 'agentview 350 280' 'agentview 320 270' 'agentview 360 270' 'frontview 328 305' 'sideview 271 345' 'birdview 326 295'; do printf '%-22s ' "$p"; python3 tools/perception/px2world.py $p 2>/dev/null || echo fail; done; echo '--- services ---'; ros2 service list | rg 'fk|compute_ik'; echo '--- gripper state ---'; ros2 topic echo /joint_states --once | sed -n '/panda_right_finger_joint1/,+12p'

# openrua op 7
python3 - <<'PY'
from pathlib import Path
p=Path('/tmp/panda_scene')
import cv2,numpy as np
for c in ['agentview','frontview','sideview','birdview']:
 im=cv2.imread(str(p/f'{c}.png')); d=np.load(p/f'{c}_depth.npy')
 hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=((hsv[:,:,0]<10)|(hsv[:,:,0]>170))&(hsv[:,:,1]>100)&(hsv[:,:,2]>80)
 vals=d[m]; print(c,'depth red median/min/max',np.nanmedian(vals),np.nanmin(vals),np.nanmax(vals),'n',len(vals))
 ys,xs=np.where(m)
 for q in [0.1,0.5,0.9]:
  print(' ',q, np.quantile(xs,q),np.quantile(ys,q),np.quantile(vals,q))
PY
python3 tools/action/gripper_cmd.py open

# openrua op 8
python3 tools/action/ik_move.py 0.03 0.03 0.93 1 0 0 0 4 --at tcp; rc=$?; echo rc=$rc; ros2 topic echo /joint_states --once | sed -n '1,55p'; exit $rc

# openrua op 9
python3 tools/action/ik_move.py 0.03 0.03 0.80 1 0 0 0 3 --at tcp; rc=$?; echo rc=$rc; ros2 run tf2_ros tf2_echo world panda_hand 2>/dev/null | head -18; exit $rc

# openrua op 10
python3 tools/action/gripper_cmd.py closed; rc=$?; echo rc=$rc; echo '--- joints ---'; ros2 topic echo /joint_states --once | sed -n '/name:/,/velocity:/p'; echo '--- wrench ---'; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once; exit 0

# openrua op 11
python3 tools/action/ik_move.py 0.03 0.03 0.95 1 0 0 0 3 --at tcp; rc=$?; echo rc=$rc; echo '--- gripper/wrench after lift ---'; ros2 topic echo /joint_states --once | sed -n '/name:/,/velocity:/p'; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once; exit $rc

# openrua op 12
rm -f /tmp/panda_scene/after*; python3 tools/perception/cam_snap.py agentview /tmp/panda_scene/after_agent.png; python3 tools/perception/cam_snap.py frontview /tmp/panda_scene/after_front.png; python3 - <<'PY'
import cv2,numpy as np
for c in ['agent','front']:
 im=cv2.imread('/tmp/panda_scene/after_'+c+'.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=((hsv[:,:,0]<10)|(hsv[:,:,0]>170))&(hsv[:,:,1]>100)&(hsv[:,:,2]>80)
 n,l,s,cent=cv2.connectedComponentsWithStats(m.astype('uint8'))
 print(c,[(int(s[i,4]),tuple(np.round(cent[i],1)),s[i,:4].tolist()) for i in range(1,n) if s[i,4]>20])
PY
for p in 'agentview 345 240' 'frontview 328 280'; do echo "$p =>"; python3 tools/perception/px2world.py $p; done

# openrua op 13
echo 'front red center:'; python3 tools/perception/px2world.py frontview 330 262; echo 'hand pose:'; timeout 3 ros2 run tf2_ros tf2_echo world panda_hand 2>/dev/null | head -8; echo 'fresh red depth/color evidence:'; python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/panda_scene/after_front.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=((hsv[:,:,0]<10)|(hsv[:,:,0]>170))&(hsv[:,:,1]>100)&(hsv[:,:,2]>80); ys,xs=m.nonzero(); print('bbox',xs.min(),ys.min(),xs.max(),ys.max(),'pixels',len(xs))
PY

# openrua op 14
for args in 'agentview 345 266' 'birdview 326 299' 'frontview 328 309' 'sideview 271 348'; do echo "$args =>"; python3 tools/perception/px2world.py $args || true; done; echo '--- camera infos ---'; for c in agentview birdview frontview sideview; do echo "$c"; ros2 topic echo "/$c/color/camera_info" --once | rg 'frame_id|height:|width:|k:' -A10; done; echo '--- tf hand ---'; ros2 run tf2_ros tf2_echo world panda_hand
