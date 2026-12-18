#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g '*.md' -g '*.txt' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -100; ls -la

# openrua op 1
cat README.md; cat docs/10-machine.md; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; cat tools/README.md; cat machine.yaml

# openrua op 2
sed -n '1,240p' docs/20-perception.md; sed -n '1,260p' docs/30-action.md; sed -n '1,240p' docs/40-patterns.md; ros2 topic list; ros2 action list; ros2 service list

# openrua op 3
python3 tools/perception/cam_snap.py birdview; python3 tools/perception/cam_snap.py frontview; python3 tools/perception/cam_snap.py sideview; python3 tools/perception/cam_snap.py agentview; python3 tools/perception/cam_snap.py robot0_eye_in_hand

# openrua op 4
sed -n '1,260p' tools/action/ik_move.py; sed -n '1,240p' tools/action/fjt_send.py; sed -n '1,240p' docs/30-action.md; python3 tools/perception/cam_snap.py birdview --depth; ros2 topic echo /joint_states --once; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 5
python3 - <<'PY'
import cv2, numpy as np
for n in ['birdview','frontview','sideview','agentview','robot0_eye_in_hand']:
 im=cv2.imread(n+'.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 # likely brown/orange hue 5-30, saturation high, value moderate
 mask=cv2.inRange(hsv,np.array([3,70,20]),np.array([30,255,210]))
 num,lab,stats,cents=cv2.connectedComponentsWithStats(mask)
 print('\n',n,im.shape)
 for i in sorted(range(1,num),key=lambda i:stats[i,cv2.CC_STAT_AREA],reverse=True)[:12]:
  x,y,w,h,a=stats[i];
  if a>15: print(a,tuple(round(v,1) for v in cents[i]),(x,y,w,h), 'hsv',hsv[int(cents[i,1]),int(cents[i,0])].tolist())
PY


# openrua op 6
python3 tools/perception/px2world.py birdview 276 280; ros2 run tf2_ros tf2_echo world panda_hand
