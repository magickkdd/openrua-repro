#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200 && ls -la

# openrua op 1
cat README.md && printf '\n--- machine ---\n' && cat machine.yaml && printf '\n--- docs ---\n' && for f in docs/*.md tools/README.md; do echo "### $f"; cat "$f"; done && printf '\n--- scripts ---\n' && for f in tools/action/*.py tools/perception/*.py tools/lib/*.py; do echo "### $f"; sed -n '1,240p' "$f"; done

# openrua op 2
cat docs/10-machine.md docs/20-perception.md docs/30-action.md docs/40-patterns.md tools/README.md; printf '\n--- manifest remainder ---\n'; sed -n '65,220p' machine.yaml; printf '\n--- ROS graph ---\n'; ros2 topic list; ros2 action list; ros2 service list

# openrua op 3
cat tools/README.md; sed -n '1,220p' tools/perception/cam_snap.py; sed -n '1,220p' tools/perception/px2world.py; sed -n '1,220p' tools/action/ik_move.py; sed -n '1,180p' tools/action/gripper_cmd.py; sed -n '1,180p' tools/action/guarded_move.py; ros2 topic echo /joint_states --once

# openrua op 4
sed -n '1,220p' docs/30-action.md; sed -n '1,240p' docs/40-patterns.md; sed -n '1,200p' tools/action/guarded_move.py; sed -n '45,130p' machine.yaml; mkdir -p /tmp/robotshots; for c in birdview frontview sideview agentview robot0_robotview; do python3 tools/perception/cam_snap.py "$c" "/tmp/robotshots/$c.png" --timeout 8 || true; done; ls -lh /tmp/robotshots

# openrua op 5
python3 - <<'PY'
import cv2
for name in ['birdview','frontview','sideview','agentview','robot0_robotview']:
 im=cv2.imread('/tmp/robotshots/'+name+'.png')
 hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 masks={'red':cv2.inRange(hsv,(0,90,60),(12,255,255))|cv2.inRange(hsv,(168,90,60),(180,255,255)), 'green':cv2.inRange(hsv,(35,65,40),(90,255,255))}
 print(name)
 for k,m in masks.items():
  n,l,st,cen=cv2.connectedComponentsWithStats(m)
  print(k,[(tuple(st[i,:]),tuple(cen[i].round(1))) for i in range(1,n) if st[i,cv2.CC_STAT_AREA]>100])
PY
python3 tools/perception/px2world.py birdview 320 240

# openrua op 6
python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/robotshots/birdview.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for rng in [((25,20,20),(100,255,255)),((30,30,25),(95,255,255)),((0,25,20),(180,255,255))]:
 m=cv2.inRange(hsv,*rng); n,l,s,c=cv2.connectedComponentsWithStats(m)
 print(rng, sorted([(int(s[i,4]),tuple(s[i,:4]),tuple(c[i].round(1))) for i in range(1,n)],reverse=True)[:12])
PY
cat docs/40-patterns.md

# openrua op 7
python3 tools/perception/px2world.py agentview 287 300; python3 tools/perception/px2world.py agentview 278 267; python3 tools/perception/px2world.py sideview 260 338; python3 tools/perception/px2world.py sideview 265 323; sed -n '1,160p' tools/action/guarded_move.py;

# openrua op 8
ros2 run tf2_ros tf2_echo world panda_hand --once; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once; python3 tools/perception/cam_snap.py birdview /tmp/robotshots/birdview2.png --timeout 8

# openrua op 9
timeout 3 ros2 run tf2_ros tf2_echo world panda_hand | head -20; rg -n 'plan.json|ik_fjt|orientation|checkpoint_cameras|guards' docs tools/action/guarded_move.py | head -80; sed -n '1,160p' tools/action/ik_move.py;

# openrua op 10
command -v chafa viu img2txt jp2 || true; cat tools/perception/px2world.py | sed -n '1,220p';
