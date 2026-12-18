#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200

# openrua op 1
cat README.md && printf '\n--- tools ---\n' && cat tools/README.md && printf '\n--- machine ---\n' && cat docs/10-machine.md && printf '\n--- perception ---\n' && cat docs/20-perception.md && printf '\n--- action ---\n' && cat docs/30-action.md && printf '\n--- patterns ---\n' && cat docs/40-patterns.md && printf '\n--- config ---\n' && cat machine.yaml && printf '\n--- files ---\n' && rg --files tools

# openrua op 2
cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; sed -n '1,240p' tools/perception/cam_snap.py; sed -n '1,240p' tools/perception/px2world.py; sed -n '1,260p' tools/action/ik_move.py;

# openrua op 3
ros2 topic list; echo '--- joints ---'; ros2 topic echo /joint_states --once; echo '--- cameras ---'; ros2 topic list | rg 'color/image_raw|camera_info|depth/image_raw'; echo '--- actions ---'; ros2 action list

# openrua op 4
python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py frontview /tmp/front.png && python3 - <<'PY'
import cv2
for f in ['/tmp/bird.png','/tmp/front.png']:
 im=cv2.imread(f); print(f, im.shape)
 cv2.imwrite(f.replace('.png','_small.png'),cv2.resize(im,(640,480)))
PY

# openrua op 5
python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/bird.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for name,lo,hi in [('red',(0,90,60),(12,255,255)),('red2',(168,90,60),(180,255,255)),('green',(35,60,40),(90,255,255))]:
 m=cv2.inRange(hsv,lo,hi); n,lab,stats,cents=cv2.connectedComponentsWithStats(m)
 print(name,[(stats[i].tolist(),cents[i].tolist()) for i in range(1,n) if stats[i,cv2.CC_STAT_AREA]>80])
PY
ros2 topic echo /birdview/color/camera_info --once

# openrua op 6
python3 - <<'PY'
import cv2,numpy as np
for f in ['/tmp/bird.png','/tmp/front.png']:
 im=cv2.imread(f); print(f, 'mean',im.mean((0,1)),'colors',len(np.unique(im.reshape(-1,3),axis=0)))
 print('center',im[240,320], 'top',im[100,320])
PY

# openrua op 7
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/bird.png'); h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for cond,n in [(h[:,:,1]>20,'sat'),(h[:,:,1]>50,'sat50')]:
 ys,xs=np.where(cond); print(n,len(xs), (xs.min(),xs.max(),ys.min(),ys.max()) if len(xs) else '')
# HSV high saturation clusters
for lo in [20,30,40,50,60]:
 m=(h[:,:,1]>lo)&(h[:,:,2]>40); print(lo,np.count_nonzero(m),[(int(x),int(y),h[y,x].tolist()) for x,y in zip(*np.where(m)[::max(1,np.count_nonzero(m)//10)])][:10])
PY

# openrua op 8
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/bird.png'); h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for y in [100,200,300,400]:
 print('row',y,[(x,h[y,x].tolist()) for x in range(0,640,40)])
PY

# openrua op 9
for c in agentview sideview robot0_robotview; do python3 tools/perception/cam_snap.py "$c" "/tmp/$c.png"; done
python3 - <<'PY'
import cv2
for f in ['/tmp/agentview.png','/tmp/sideview.png','/tmp/robot0_robotview.png']:
 im=cv2.imread(f); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 print('\n',f)
 for n,mask in [('red',(hsv[:,:,0]<10)|(hsv[:,:,0]>170)),('green',(hsv[:,:,0]>35)&(hsv[:,:,0]<90))]:
  m=(mask)&(hsv[:,:,1]>80)&(hsv[:,:,2]>40); num,lab,stats,cent=cv2.connectedComponentsWithStats(m.astype('uint8'))
  print(n,[(stats[i,4],cent[i].round().tolist(),stats[i,:4].tolist()) for i in range(1,num) if stats[i,4]>10])
PY

# openrua op 10
for p in 'agentview 323 231' 'agentview 325 198' 'sideview 308 347' 'sideview 314 332'; do echo -n "$p: "; python3 tools/perception/px2world.py $p; done; echo '--- tf hand ---'; ros2 run tf2_ros tf2_echo world panda_hand
