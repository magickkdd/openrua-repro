#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200

# openrua op 1
cat README.md && printf '\n--- machine.yaml ---\n' && cat machine.yaml && printf '\n--- docs ---\n' && for f in docs/*.md tools/README.md; do echo "--- $f ---"; cat "$f"; done && printf '\n--- tool files ---\n' && for f in tools/perception/*.py tools/action/*.py; do echo "--- $f ---"; sed -n '1,240p' "$f"; done

# openrua op 2
cat machine.yaml; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md;

# openrua op 3
cat docs/20-perception.md; cat tools/README.md; ros2 topic list; ros2 action list

# openrua op 4
ros2 topic echo /joint_states --once && for c in birdview agentview sideview robot0_robotview; do python3 tools/perception/cam_snap.py "$c" "/tmp/$c.png"; done

# openrua op 5
python3 - <<'PY'
import cv2
for n in ['birdview','agentview','sideview','robot0_robotview']:
 im=cv2.imread('/tmp/'+n+'.png')
 hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 red=cv2.inRange(hsv,(0,100,70),(12,255,255))|cv2.inRange(hsv,(168,100,70),(180,255,255))
 green=cv2.inRange(hsv,(35,70,40),(90,255,255))
 print('\n',n)
 for label,mask in [('red',red),('green',green)]:
  cnts,_=cv2.findContours(mask,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE)
  print(label,[(cv2.boundingRect(c),round(cv2.contourArea(c),1)) for c in cnts if cv2.contourArea(c)>20])
PY
for c in birdview agentview sideview robot0_robotview; do echo ---$c---; ros2 topic echo /${c}/color/camera_info --once | head -35; done

# openrua op 6
python3 tools/perception/cam_snap.py agentview /tmp/agentdepth.png --depth >/dev/null; python3 - <<'PY'
import cv2, numpy as np
im=cv2.imread('/tmp/agentview.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
d=np.load('/tmp/agentdepth.npy')
for label,mask in [('red',cv2.inRange(hsv,(0,100,70),(12,255,255))|cv2.inRange(hsv,(168,100,70),(180,255,255))),('green',cv2.inRange(hsv,(35,70,40),(90,255,255)))]:
 ys,xs=np.where(mask>0); vals=d[ys,xs]; ok=np.isfinite(vals)&(vals>0)
 print(label,'bbox',xs.min(),ys.min(),xs.max(),ys.max(),'depth quantiles',np.quantile(vals[ok],[0,.1,.25,.5,.75,.9,1]))
 # representative pixel/depth at selected quantiles
 for q in [.25,.5,.75]:
  i=np.flatnonzero(ok)[np.argmin(np.abs(vals[ok]-np.quantile(vals[ok],q)))]
  print(' ',q,(int(xs[i]),int(ys[i])),float(vals[i]))
PY

# openrua op 7
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py -0.106 -0.042 0.965 0 1 0 0 4 --at tcp

# openrua op 8
python3 tools/action/ik_move.py -0.106 -0.042 0.846 0 1 0 0 4 --at tcp && python3 tools/action/gripper_cmd.py closed

# openrua op 9
python3 tools/action/ik_move.py -0.106 -0.042 0.966 0 1 0 0 4 --at tcp && python3 tools/action/ik_move.py 0.02 -0.042 0.966 0 1 0 0 4 --at tcp && python3 tools/action/ik_move.py 0.02 -0.042 0.825 0 1 0 0 4 --at tcp && python3 tools/action/gripper_cmd.py open

# openrua op 10
python3 tools/perception/cam_snap.py agentview /tmp/agent_after_green.png && python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/agent_after_green.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for label,mask in [('red',cv2.inRange(hsv,(0,100,70),(12,255,255))|cv2.inRange(hsv,(168,100,70),(180,255,255))),('green',cv2.inRange(hsv,(35,70,40),(90,255,255)))]:
 cs,_=cv2.findContours(mask,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE)
 print(label,[(cv2.boundingRect(c),round(cv2.contourArea(c),1)) for c in cs if cv2.contourArea(c)>20])
PY

# openrua op 11
for c in agentview sideview robot0_robotview; do python3 tools/perception/cam_snap.py "$c" "/tmp/${c}_fresh.png"; done; python3 - <<'PY'
import cv2
for n in ['agentview','sideview','robot0_robotview']:
 im=cv2.imread('/tmp/'+n+'_fresh.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 print(n)
 for label,mask in [('red',cv2.inRange(hsv,(0,100,70),(12,255,255))|cv2.inRange(hsv,(168,100,70),(180,255,255))),('green',cv2.inRange(hsv,(35,70,40),(90,255,255)))]:
  cs,_=cv2.findContours(mask,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE)
  print(label,[(cv2.boundingRect(c),round(cv2.contourArea(c),1)) for c in cs if cv2.contourArea(c)>20])
PY

# openrua op 12
python3 tools/perception/px2world.py agentview 286 268; python3 tools/perception/px2world.py sideview 330 334; ros2 topic echo /joint_states --once | tail -20

# openrua op 13
python3 tools/action/ik_move.py -0.096 -0.042 0.958 0 1 0 0 4 --at tcp && python3/action/gripper_cmd.py open

# openrua op 14
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py -0.096 -0.042 0.808 0 1 0 0 4 --at tcp && python3 tools/action/gripper_cmd.py closed

# openrua op 15
python3 tools/action/ik_move.py -0.096 -0.042 0.928 0 1 0 0 4 --at tcp && python3 tools/action/ik_move.py 0.023 -0.042 0.940 0 1 0 0 4 --at tcp && python3 tools/action/ik_move.py 0.023 -0.042 0.875 0 1 0 0 4 --at tcp && python3 tools/action/gripper_cmd.py open

# openrua op 16
python3 tools/action/ik_move.py 0.023 -0.042 0.985 0 1 0 0 4 --at tcp && for c in agentview sideview robot0_robotview; do python3 tools/perception/cam_snap.py "$c" "/tmp/${c}_verify.png"; done; ros2 topic echo /joint_states --once | tail -20; python3 - <<'PY'
import cv2
for n in ['agentview','sideview','robot0_robotview']:
 im=cv2.imread('/tmp/'+n+'_verify.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 print(n)
 for label,mask in [('red',cv2.inRange(hsv,(0,100,70),(12,255,255))|cv2.inRange(hsv,(168,100,70),(180,255,255))),('green',cv2.inRange(hsv,(35,70,40),(90,255,255)))]:
  cs,_=cv2.findContours(mask,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE)
  print(label,[(cv2.boundingRect(c),round(cv2.contourArea(c),1)) for c in cs if cv2.contourArea(c)>20])
PY

# openrua op 17
ros2 topic echo /joint_states --once | sed -n '1,45p';

# openrua op 18
for p in '289 200' '288 173' '331 335' '335 323' '286 210' '285 180'; do set -- $p; echo "$p"; python3 tools/perception/px2world.py agentview "$1" "$2"; done; ros2 run tf2_ros tf2_echo world panda_hand
