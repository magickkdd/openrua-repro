#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd; rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' | head -200

# openrua op 1
cat README.md; cat tools/README.md; cat docs/10-machine.md; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md

# openrua op 2
cat machine.yaml; printf '\n--- ROS ---\n'; ros2 topic list; printf '\n--- actions ---\n'; ros2 action list; printf '\n--- files ---\n'; rg --files

# openrua op 3
sed -n '1,240p' docs/30-action.md; sed -n '1,260p' tools/action/guarded_move.py; sed -n '1,220p' tools/lib/robot_client.py

# openrua op 4
head -160 tools/action/guarded_move.py; python3 tools/perception/cam_snap.py birdview /tmp/bird.png; python3 tools/perception/cam_snap.py frontview /tmp/front.png; ros2 topic echo /joint_states --once

# openrua op 5
sed -n '1,240p' tools/perception/rgbd_measure.py; sed -n '1,160p' tools/perception/cam_snap.py; sed -n '160,260p' tools/action/guarded_move.py

# openrua op 6
for c in red orange yellow green blue; do python3 tools/perception/rgbd_measure.py birdview --color $c --min-points 10 --json /tmp/$c.json; done

# openrua op 7
for cam in frontview sideview agentview; do for c in red orange yellow green blue purple; do python3 tools/perception/rgbd_measure.py $cam --color $c --min-points 8; done; done

# openrua op 8
command -v chafa viu img2txt jp2 || true; ros2 topic echo /tf --once

# openrua op 9
python3 tools/perception/cam_snap.py agentview /tmp/a.png; python3 -c 'import cv2,numpy as n; im=cv2.imread("/tmp/a.png"); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=cv2.inRange(hsv,n.array([10,100,60]),n.array([22,255,255])); ys,xs=n.where(m); x0,x1=xs.min(),xs.max(); y0,y1=ys.min(),ys.max(); print(x0,y0,x1,y1); crop=m[y0:y1+1,x0:x1+1]; print("\\n".join("".join("#" if crop[y:y+3,x:x+3].mean()>100 else " " for x in range(0,crop.shape[1],3)) for y in range(0,crop.shape[0],3)))'

# openrua op 10
ros2 service list; sed -n '1,130p' tools/lib/robot_client.py; rg 'planning|group|frame_id' docs tools/README.md
