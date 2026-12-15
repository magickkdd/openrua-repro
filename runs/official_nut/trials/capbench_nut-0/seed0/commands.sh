#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
ls -la && printf '\nFiles:\n' && rg --files -g '!*.pyc' | head -200

# openrua op 1
cat README.md; printf '\n--- machine ---\n'; cat docs/10-machine.md; printf '\n--- perception ---\n'; cat docs/20-perception.md; printf '\n--- action ---\n'; cat docs/30-action.md; printf '\n--- patterns ---\n'; cat docs/40-patterns.md; printf '\n--- tools ---\n'; cat tools/README.md; printf '\n--- yaml ---\n'; sed -n '1,240p' machine.yaml

# openrua op 2
set -o pipefail; ros2 topic list; echo '--- actions ---'; ros2 action list; echo '--- cameras ---'; ros2 topic list | rg 'color|depth|camera_info'; echo '--- joints ---'; ros2 topic echo /joint_states --once

# openrua op 3
sed -n '1,240p' tools/perception/cam_snap.py; echo '--- px2world ---'; sed -n '1,260p' tools/perception/px2world.py; echo '--- ik ---'; sed -n '1,300p' tools/action/ik_move.py; echo '--- fjt ---'; sed -n '1,260p' tools/action/fjt_send.py; echo '--- grip ---'; sed -n '1,220p' tools/action/gripper_cmd.py

# openrua op 4
mkdir -p survey; for c in birdview frontview sideview agentview robot0_robotview; do python3 tools/perception/cam_snap.py "$c" "survey/${c}.png" --timeout 10 || true; done; ls -lh survey

# openrua op 5
for c in birdview frontview sideview agentview; do echo ===$c; ros2 topic echo /$c/color/camera_info --once | sed -n '1,35p'; done; echo '--- tf frames ---'; ros2 run tf2_ros tf2_echo world birdview_optical_frame 2>/dev/null | head -30

# openrua op 6
python3 - <<'PY'
import cv2, numpy as np, glob
for f in glob.glob('survey/*.png'):
 im=cv2.imread(f); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 print('\n',f,'mean',im.mean((0,1)))
 # saturated color components
 mask=(hsv[:,:,1]>80)&(hsv[:,:,2]>50)
 n,lab,stats,cent=cv2.connectedComponentsWithStats(mask.astype('uint8'))
 for s,c in zip(stats[1:],cent[1:]):
  x,y,w,h,a=s
  if a>30: print(' comp',a,'bbox',tuple(map(int,(x,y,w,h))),'cent',tuple(np.round(c,1)))
PY

# openrua op 7
for p in '420 178' '374 366' '383 289' '359 315'; do set -- $p; echo pixel $p; python3 tools/perception/px2world.py birdview $1 $2 || true; done; echo 'front'; for p in '384 289' '359 315'; do set -- $p; python3 tools/perception/px2world.py frontview $1 $2 || true; done

# openrua op 8
cat docs/30-action.md | sed -n '1,260p'; echo '--- ik tool ---'; cat tools/action/ik_move.py

# openrua op 9
ros2 run tf2_ros tf2_echo world panda_hand 2>/dev/null | head -25; echo '--- robotview tf ---'; ros2 run tf2_ros tf2_echo world robot0_robotview_optical_frame 2>/dev/null | head -20

# openrua op 10
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('survey/birdview.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for p in [(420,178),(374,366)]:
 u,v=p
 print('\n',p,'BGR',im[v,u], 'HSV',hsv[v,u])
 for dy in [-10,0,10]:
  print([tuple(im[v+dy,x]) for x in range(u-10,u+11,5)])
PY
# inspect depth around candidate centers with current frame saved
python3 tools/perception/cam_snap.py birdview survey/bird_depth.png --depth --timeout 10
python3 - <<'PY'
import numpy as np
z=np.load('survey/bird_depth.npy')
for u,v in [(420,178),(374,366)]:
 a=z[max(0,v-10):v+11,max(0,u-10):u+11]
 print((u,v),np.nanmin(a),np.nanmax(a),np.nanmedian(a),np.unique(a)[:20])
PY

# openrua op 11
python3 tools/action/gripper_cmd.py open

# openrua op 12
python3 tools/action/ik_move.py -0.126 0.204 0.900 1 0 -0.03 0 4 --at tcp

# openrua op 13
python3 tools/action/ik_move.py -0.126 0.204 0.825 1 0 -0.03 0 3 --at tcp && python3 tools/action/gripper_cmd.py closed

# openrua op 14
python3 tools/action/ik_move.py -0.126 0.204 1.000 1 0 -0.03 0 3 --at tcp; ros2 topic echo /joint_states --once | sed -n '1,30p'; python3 tools/perception/cam_snap.py birdview survey/after_lift.png --timeout 10

# openrua op 15
python3 - <<'PY'
import cv2,numpy as np
for f in ['survey/birdview.png','survey/after_lift.png']:
 im=cv2.imread(f); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); mask=((hsv[:,:,1]>80)&(hsv[:,:,2]>50)).astype('uint8'); n,l,s,c=cv2.connectedComponentsWithStats(mask)
 print(f)
 for st,ce in zip(s[1:],c[1:]):
  if st[4]>100: print(st.tolist(),np.round(ce,1))
PY

# openrua op 16
python3 tools/action/ik_move.py 0.228 0.098 1.080 1 0 -0.03 0 3 --at tcp && python3 tools/action/ik_move.py 0.228 0.098 0.965 1 0 -0.03 0 3 --at tcp && python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.228 0.098 1.120 1 0 -0.03 0 3 --at tcp

# openrua op 17
ros2 run tf2_ros tf2_echo world panda_hand 2>/dev/null | head -12; ros2 topic echo /joint_states --once | sed -n '12,27p'

# openrua op 18
python3 tools/action/ik_move.py 0.050 0.150 1.100 1 0 -0.03 0 3 --at tcp && python3 tools/action/ik_move.py 0.228 0.098 1.080 1 0 -0.03 0 3 --at tcp

# openrua op 19
for z in 1.15 1.20 1.30; do echo z=$z; python3 tools/action/ik_move.py 0.228 0.098 $z 1 0 -0.03 0 3 --at tcp && break; done

# openrua op 20
for xy in '0.15 0.10' '0.20 0.10' '0.22 0.08'; do set -- $xy; echo $xy; python3 tools/action/ik_move.py $1 $2 1.10 1 0 -0.03 0 3 --at tcp && break; done

# openrua op 21
for xy in '0.18 0.10' '0.20 0.10' '0.22 0.10' '0.228 0.098'; do set -- $xy; echo $xy; python3 tools/action/ik_move.py $1 $2 1.10 1 0 -0.03 0 3 --at tcp || exit 1; done

# openrua op 22
python3 tools/action/ik_move.py 0.220 0.100 0.995 1 0 -0.03 0 3 --at tcp && python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.220 0.100 1.120 1 0 -0.03 0 3 --at tcp

# openrua op 23
python3 tools/perception/cam_snap.py birdview survey/final.png --timeout 10; python3 - <<'PY'
import cv2,numpy as np
for f in ['survey/birdview.png','survey/after_lift.png','survey/final.png']:
 im=cv2.imread(f); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); mask=((hsv[:,:,1]>80)&(hsv[:,:,2]>50)).astype('uint8'); n,l,s,c=cv2.connectedComponentsWithStats(mask)
 print(f)
 for st,ce in zip(s[1:],c[1:]):
  if st[4]>100: print(' ',st.tolist(),np.round(ce,1).tolist())
PY
ros2 topic echo /joint_states --once | sed -n '20,29p'
