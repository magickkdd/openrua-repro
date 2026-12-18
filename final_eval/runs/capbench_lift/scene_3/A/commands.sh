#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g '*' | head -200

# openrua op 1
cat README.md; cat docs/10-machine.md; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; cat tools/README.md; cat machine.yaml

# openrua op 2
cat tools/README.md; sed -n '1,240p' docs/20-perception.md; sed -n '1,260p' docs/30-action.md; for f in tools/perception/* tools/action/*; do echo ==== $f; sed -n '1,240p' "$f"; done; ros2 topic list

# openrua op 3
python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py frontview /tmp/front.png && python3 tools/perception/cam_snap.py agentview /tmp/agent.png

# openrua op 4
sed -n '1,260p' tools/perception/px2world.py; ros2 topic echo /joint_states --once

# openrua op 5
python3 - <<'PY'
import cv2
for f in ['/tmp/bird.png','/tmp/front.png','/tmp/agent.png']:
 im=cv2.imread(f); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 m=cv2.inRange(hsv,(0,100,60),(12,255,255)) | cv2.inRange(hsv,(168,100,60),(180,255,255))
 n,l,s,c=cv2.connectedComponentsWithStats(m)
 print(f, sorted([(int(x),int(y),int(w),int(h),int(a),tuple(map(float,cc))) for (x,y,w,h,a),cc in zip(s[1:],c[1:]) if a>10],key=lambda q:-q[4])[:12])
PY


# openrua op 6
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.005 0.007 0.91 0.018 0.998 0.004 0.054 4 --at tcp

# openrua op 7
python3 tools/action/ik_move.py 0.005 0.007 0.818 0.018 0.998 0.004 0.054 4 --at tcp

# openrua op 8
python3 tools/action/gripper_cmd.py closed

# openrua op 9
sed -n '1,220p' tools/action/gripper_cmd.py; ros2 topic echo /joint_states --once

# openrua op 10
python3 tools/action/ik_move.py 0.005 0.007 0.98 0.018 0.998 0.004 0.054 4 --at tcp; python3 tools/perception/cam_snap.py birdview /tmp/bird_lift.png; python3 tools/perception/cam_snap.py sideview /tmp/side_lift.png; python3 tools/perception/px2world.py birdview 322 295

# openrua op 11
python3 - <<'PY'
import cv2
for f in ['/tmp/bird_lift.png','/tmp/side_lift.png']:
 im=cv2.imread(f); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=cv2.inRange(hsv,(0,100,60),(12,255,255))|cv2.inRange(hsv,(168,100,60),(180,255,255)); n,l,s,c=cv2.connectedComponentsWithStats(m); print(f,sorted([(int(x),int(y),int(w),int(h),int(a),tuple(round(float(v),1) for v in cc)) for (x,y,w,h,a),cc in zip(s[1:],c[1:]) if a>10],key=lambda q:-q[4])[:10])
PY


# openrua op 12
python3 tools/perception/px2world.py sideview 282 342; python3 tools/perception/cam_snap.py agentview /tmp/agent_lift.png; python3 - <<'PY'
import cv2
f='/tmp/agent_lift.png'; im=cv2.imread(f); h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=cv2.inRange(h,(0,100,60),(12,255,255))|cv2.inRange(h,(168,100,60),(180,255,255)); n,l,s,c=cv2.connectedComponentsWithStats(m); print(sorted([(int(x),int(y),int(w),int(h),int(a),tuple(round(float(v),1) for v in cc)) for (x,y,w,h,a),cc in zip(s[1:],c[1:]) if a>10],key=lambda q:-q[4])[:10])
PY

# openrua op 13
python3 tools/action/gripper_cmd.py open; python3 tools/action/ik_move.py 0.005 0.012 0.835 0.018 0.998 0.004 0.054 4 --at tcp; python3 tools/action/gripper_cmd.py closed

# openrua op 14
python3 tools/action/ik_move.py 0.005 0.012 0.98 0.018 0.998 0.004 0.054 4 --at tcp; python3 tools/perception/cam_snap.py sideview /tmp/side_final.png; python3 tools/perception/cam_snap.py birdview /tmp/bird_final.png; python3 tools/perception/px2world.py sideview 282 342; ros2 topic echo /joint_states --once

# openrua op 15
python3 - <<'PY'
import cv2
for f in ['/tmp/side_final.png','/tmp/bird_final.png']:
 im=cv2.imread(f); h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=cv2.inRange(h,(0,100,60),(12,255,255))|cv2.inRange(h,(168,100,60),(180,255,255)); n,l,s,c=cv2.connectedComponentsWithStats(m); print(f,sorted([(int(x),int(y),int(w),int(h),int(a),tuple(round(float(v),1) for v in cc)) for (x,y,w,h,a),cc in zip(s[1:],c[1:]) if a>10],key=lambda q:-q[4])[:10])
PY

# openrua op 16
python3 tools/perception/px2world.py sideview 287 285; python3 tools/perception/px2world.py sideview 274 287

# openrua op 17
python3 tools/perception/px2world.py birdview 322 295; python3 tools/perception/px2world.py frontview 323 307; ros2 run tf2_ros tf2_echo world panda_hand
