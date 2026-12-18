#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && printf '\n-- files --\n' && rg --files -g '!*.pyc' -g '!node_modules' | head -200 && printf '\n-- top-level --\n' && ls -la

# openrua op 1
cat README.md; printf '\n-- machine --\n'; cat machine.yaml; printf '\n-- machine docs --\n'; cat docs/10-machine.md; printf '\n-- perception docs --\n'; cat docs/20-perception.md; printf '\n-- action docs --\n'; cat docs/30-action.md; printf '\n-- patterns --\n'; cat docs/40-patterns.md; printf '\n-- tools --\n'; cat tools/README.md

# openrua op 2
printf '%s\n' '-- machine simulation/notes --'; rg -n -A80 '^simulation:|^notes:|^cameras:|^  cameras:|^sensors:' machine.yaml; printf '%s\n' '-- perception doc --'; sed -n '1,240p' docs/20-perception.md; printf '%s\n' '-- action doc --'; sed -n '1,280p' docs/30-action.md; printf '%s\n' '-- tool source --'; sed -n '1,240p' tools/perception/cam_snap.py; sed -n '1,240p' tools/perception/px2world.py; sed -n '1,240p' tools/action/ik_move.py; sed -n '1,180p' tools/action/gripper_cmd.py

# openrua op 3
printf '%s\n' '-- topics --'; ros2 topic list; printf '%s\n' '-- actions --'; ros2 action list; printf '%s\n' '-- joints --'; ros2 topic echo /joint_states --once

# openrua op 4
mkdir -p /tmp/pickup && for c in birdview frontview sideview agentview robot0_robotview robot0_eye_in_hand; do python3 tools/perception/cam_snap.py "$c" "/tmp/pickup/${c}.png" --depth || true; done; ls -lh /tmp/pickup

# openrua op 5
python3 - <<'PY'
import cv2, numpy as np, glob, os
for fn in glob.glob('/tmp/pickup/*.png'):
    if fn.endswith('.png'):
        im=cv2.imread(fn)
        hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
        m=((hsv[:,:,0]<10)|(hsv[:,:,0]>170))&(hsv[:,:,1]>100)&(hsv[:,:,2]>80)
        ys,xs=np.where(m)
        print(os.path.basename(fn), im.shape, 'red',len(xs), 'bbox', (int(xs.min()),int(ys.min()),int(xs.max()),int(ys.max())) if len(xs) else None, 'centroid', (float(xs.mean()),float(ys.mean())) if len(xs) else None)
        if len(xs):
            d=np.load(fn.replace('.png','.npy'))
            vals=d[m]; vals=vals[np.isfinite(vals)&(vals>0)]
            print(' depth median',np.median(vals) if len(vals) else None,'range', (np.percentile(vals,[10,90]).tolist() if len(vals) else None))
PY

# openrua op 6
sed -n '1,260p' tools/perception/cam_snap.py; python3 - <<'PY'
from PIL import Image
import numpy as np
for f in ['/tmp/pickup/frontview.png','/tmp/pickup/birdview.png']:
 im=np.array(Image.open(f)); print(f,im.shape,im.dtype,im.min(),im.max(),np.unique(im.reshape(-1,im.shape[-1]),axis=0)[:10] if im.ndim==3 else np.unique(im)[:20])
PY

# openrua op 7
rm -rf /tmp/pickup/*; for c in birdview frontview sideview agentview robot0_robotview robot0_eye_in_hand; do python3 tools/perception/cam_snap.py "$c" "/tmp/pickup/${c}_color.png"; python3 tools/perception/cam_snap.py "$c" "/tmp/pickup/${c}_depth.png" --depth; done; python3 - <<'PY'
import cv2,numpy as np,glob,os
for fn in glob.glob('/tmp/pickup/*_color.png'):
 im=cv2.imread(fn); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 m=(((hsv[:,:,0]<15)|(hsv[:,:,0]>165))&(hsv[:,:,1]>80)&(hsv[:,:,2]>50)).astype('uint8')
 m=cv2.morphologyEx(m,cv2.MORPH_OPEN,np.ones((3,3),np.uint8))
 n,lab,stats,cent=cv2.connectedComponentsWithStats(m)
 comps=[]
 for i in range(1,n):
  if stats[i,cv2.CC_STAT_AREA]>20: comps.append((stats[i,cv2.CC_STAT_AREA],cent[i].tolist(),stats[i,:4].tolist()))
 print(os.path.basename(fn), sorted(comps,reverse=True)[:5])
PY

# openrua op 8
for spec in 'robot0_robotview 335 279' 'agentview 334 262' 'sideview 280 347' 'frontview 326 307' 'birdview 324 295'; do echo "$spec"; python3 tools/perception/px2world.py $spec || true; done; printf '\n-- camera info --\n'; for t in /robot0_robotview/color/camera_info /agentview/color/camera_info /sideview/color/camera_info /frontview/color/camera_info /birdview/color/camera_info; do echo $t; ros2 topic echo $t --once | head -35; done

# openrua op 9
rg -n "quat|orientation|tcp|approach|pick|grasp|ik_move" docs README.md machine.yaml tools/action/ik_move.py | head -120; sed -n '1,220p' tools/action/ik_move.py

# openrua op 10
ros2 run tf2_ros tf2_echo world panda_hand 2>/dev/null | head -30

# openrua op 11
python3 tools/action/gripper_cmd.py open && ros2 topic echo /joint_states --once | sed -n '/panda_right_finger_joint/,+4p'

# openrua op 12
python3 tools/action/ik_move.py 0.026 0.017 0.94 0 1 0 0 4 --at tcp

# openrua op 13
python3 tools/action/ik_move.py 0.026 0.017 0.82 0 1 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py closed

# openrua op 14
python3 tools/action/ik_move.py 0.026 0.017 1.02 0 1 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py closed

# openrua op 15
rm -f /tmp/pickup/verify_*; python3 tools/perception/cam_snap.py robot0_robotview /tmp/pickup/verify_color.png; python3 tools/perception/cam_snap.py robot0_robotview /tmp/pickup/verify_depth.png --depth; python3 tools/perception/cam_snap.py birdview /tmp/pickup/verify_bird_color.png; python3 tools/perception/cam_snap.py birdview /tmp/pickup/verify_bird_depth.png --depth; python3 - <<'PY'
import cv2,numpy as np,glob,os
for fn in ['/tmp/pickup/verify_color.png','/tmp/pickup/verify_bird_color.png']:
 im=cv2.imread(fn); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 m=(((hsv[:,:,0]<15)|(hsv[:,:,0]>165))&(hsv[:,:,1]>80)&(hsv[:,:,2]>50)).astype('uint8')
 n,lab,stats,cent=cv2.connectedComponentsWithStats(m)
 comps=[]
 for i in range(1,n):
  if stats[i,cv2.CC_STAT_AREA]>10: comps.append((int(stats[i,cv2.CC_STAT_AREA]),cent[i].tolist(),stats[i,:4].tolist()))
 print(os.path.basename(fn), sorted(comps,reverse=True)[:10])
PY
printf '\n-- hand TF --\n'; ros2 run tf2_ros tf2_echo world panda_hand 2>/dev/null | head -12; printf '\n-- gripper joints --\n'; ros2 topic echo /joint_states --once

# openrua op 16
python3 tools/perception/px2world.py robot0_robotview 340 137; python3 - <<'PY'
import numpy as np
for f in ['/tmp/pickup/verify_depth.npy']:
 d=np.load(f); y,x=137,340; print('depth center',d[y,x], 'local median',np.nanmedian(d[y-10:y+11,x-10:x+11]))
PY
