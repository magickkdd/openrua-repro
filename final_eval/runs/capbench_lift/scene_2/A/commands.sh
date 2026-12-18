#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g '*' | head -200 && printf '\n--- top-level ---\n' && ls -la

# openrua op 1
cat README.md && printf '\n--- machine ---\n' && cat machine.yaml && printf '\n--- docs ---\n' && for f in docs/*.md tools/README.md; do printf '\n### %s\n' "$f"; cat "$f"; done && printf '\n--- tool sources ---\n' && for f in tools/perception/*.py tools/action/*.py; do printf '\n### %s\n' "$f"; sed -n '1,240p' "$f"; done

# openrua op 2
printf '%s\n' '--- manifest remainder ---'; sed -n '90,240p' machine.yaml; printf '%s\n' '--- perception docs ---'; cat docs/20-perception.md; printf '%s\n' '--- action/pattern docs ---'; cat docs/30-action.md docs/40-patterns.md; printf '%s\n' '--- tools summary ---'; cat tools/README.md; printf '%s\n' '--- ROS graph ---'; ros2 topic list; ros2 action list; ros2 service list

# openrua op 3
sed -n '1,240p' tools/perception/cam_snap.py; sed -n '1,240p' tools/perception/px2world.py; ros2 topic echo /joint_states --once;

# openrua op 4
for c in birdview frontview sideview agentview robot0_robotview; do python3 tools/perception/cam_snap.py "$c" "/tmp/${c}.png" --timeout 10 || true; done; python3 - <<'PY'
import cv2, glob
for f in glob.glob('/tmp/*view.png')+glob.glob('/tmp/birdview.png'):
 im=cv2.imread(f)
 if im is None: continue
 hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 mask=cv2.inRange(hsv,(0,100,60),(12,255,255)) | cv2.inRange(hsv,(170,100,60),(180,255,255))
 n,lab,stats,cents=cv2.connectedComponentsWithStats(mask)
 vals=sorted([(int(stats[i,cv2.CC_STAT_AREA]),tuple(round(x,1) for x in cents[i]),tuple(stats[i,:4])) for i in range(1,n) if stats[i,cv2.CC_STAT_AREA]>10],reverse=True)
 print(f, im.shape, vals[:10])
PY

# openrua op 5
for spec in 'birdview 326 294' 'frontview 329 306' 'sideview 282 349' 'agentview 342 260' 'robot0_robotview 344 275'; do set -- $spec; echo -n "$1: "; python3 tools/perception/px2world.py "$1" "$2" "$3" || true; done; ros2 run tf2_ros tf2_echo world panda_hand --once

# openrua op 6
cat docs/30-action.md; cat docs/40-patterns.md; timeout 3 ros2 run tf2_ros tf2_echo world panda_hand

# openrua op 7
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.01 0.03 0.95 0.018 0.999 0.003 0.048 4 --at tcp

# openrua op 8
python3 tools/action/ik_move.py 0.01 0.03 0.82 0.018 0.999 0.003 0.048 3 --at tcp && ros2 topic echo /joint_states --once

# openrua op 9
python3 tools/action/gripper_cmd.py closed; ros2 topic echo /joint_states --once; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 10
python3 tools/action/ik_move.py 0.01 0.03 0.97 0.018 0.999 0.003 0.048 4 --at tcp && ros2 topic echo /joint_states --once && python3 tools/perception/cam_snap.py birdview /tmp/lifted_bird.png

# openrua op 11
python3 - <<'PY'
import cv2, numpy as np
im=cv2.imread('/tmp/lifted_bird.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
mask=cv2.inRange(hsv,(0,100,60),(12,255,255)) | cv2.inRange(hsv,(170,100,60),(180,255,255))
n,lab,stats,cents=cv2.connectedComponentsWithStats(mask)
for i in sorted(range(1,n),key=lambda i:stats[i,cv2.CC_STAT_AREA],reverse=True)[:8]:
 if stats[i,cv2.CC_STAT_AREA]>10: print('area',stats[i,cv2.CC_STAT_AREA],'centroid',cents[i], 'box',stats[i,:4])
PY
for c in birdview frontview sideview; do python3 tools/perception/cam_snap.py "$c" "/tmp/lift_${c}.png" --timeout 10 >/dev/null; done
python3 - <<'PY'
import cv2,numpy as np,glob
for f in ['/tmp/lift_birdview.png','/tmp/lift_frontview.png','/tmp/lift_sideview.png']:
 im=cv2.imread(f); h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=cv2.inRange(h,(0,100,60),(12,255,255))|cv2.inRange(h,(170,100,60),(180,255,255)); n,l,s,c=cv2.connectedComponentsWithStats(m); i=max(range(1,n),key=lambda i:s[i,cv2.CC_STAT_AREA]); print(f,int(s[i,4]),*c[i])
PY

# openrua op 12
python3 tools/perception/px2world.py frontview 330 258; python3 tools/perception/px2world.py sideview 283 295;
