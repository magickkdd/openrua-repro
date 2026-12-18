#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200

# openrua op 1
cat README.md && printf '\n--- MACHINE ---\n' && cat docs/10-machine.md && printf '\n--- PERCEPTION ---\n' && cat docs/20-perception.md && printf '\n--- ACTION ---\n' && cat docs/30-action.md && printf '\n--- PATTERNS ---\n' && cat docs/40-patterns.md && printf '\n--- TOOLS ---\n' && cat tools/README.md && printf '\n--- MACHINE YAML ---\n' && cat machine.yaml && printf '\n--- SCRIPTS HELP ---\n' && for f in tools/action/*.py tools/perception/*.py; do echo ===$f; sed -n '1,240p' "$f"; done

# openrua op 2
cat machine.yaml; cat docs/20-perception.md; cat docs/30-action.md; cat docs/40-patterns.md; cat tools/README.md; ros2 topic list; ros2 action list; ros2 node list

# openrua op 3
ros2 topic echo /joint_states --once; python3 tools/perception/cam_snap.py birdview /tmp/bird.png; python3 tools/perception/cam_snap.py agentview /tmp/agent.png; python3 tools/perception/cam_snap.py robot0_eye_in_hand /tmp/hand.png

# openrua op 4
python3 - <<'PY'
import cv2
for fn in ['/tmp/bird.png','/tmp/agent.png']:
 im=cv2.imread(fn); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
 print(fn, im.shape)
 for name,lo,hi in [('red1',(0,100,60),(12,255,255)),('red2',(170,100,60),(179,255,255)),('green',(35,70,40),(90,255,255))]:
  m=cv2.inRange(hsv,lo,hi)
  if name=='red1': red=m
  elif name=='red2': red=cv2.bitwise_or(red,m)
  else: pass
  if name=='green':
   for lab,mask in [('green',m),('red',red)]:
    n,labels,stats,cents=cv2.connectedComponentsWithStats(mask)
    print(lab, sorted([tuple(x) for x in stats[1:] if x[4]>20],key=lambda x:-x[4])[:10])
PY


# openrua op 5
python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/agent.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for lo,hi in [((0,60,40),(20,255,255)),((160,60,40),(179,255,255)),((25,40,30),(95,255,255))]:
 m=cv2.inRange(hsv,lo,hi); n,lab,st,cent=cv2.connectedComponentsWithStats(m)
 print(sorted([(tuple(s),tuple(c.round(1))) for s,c in zip(st[1:],cent[1:]) if s[4]>100],key=lambda x:-x[0][4])[:6])
PY
python3 tools/perception/px2world.py agentview 263 263; python3 tools/perception/px2world.py agentview 263 232; python3 tools/perception/px2world.py birdview 301 291

# openrua op 6
python3 tools/perception/cam_snap.py sideview /tmp/side.png; python3 tools/perception/cam_snap.py robot0_robotview /tmp/robotview.png; python3 - <<'PY'
import cv2
for fn in ['/tmp/side.png','/tmp/robotview.png']:
 im=cv2.imread(fn); h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); print(fn)
 for name,mask in [('red',cv2.bitwise_or(cv2.inRange(h,(0,60,40),(20,255,255)),cv2.inRange(h,(160,60,40),(179,255,255)))),('green',cv2.inRange(h,(25,40,30),(95,255,255)))]:
  n,l,s,c=cv2.connectedComponentsWithStats(mask)
  print(name,sorted([(tuple(x),tuple(y.round(1))) for x,y in zip(s[1:],c[1:]) if x[4]>100],key=lambda a:-a[0][4])[:5])
PY

# openrua op 7
python3 tools/perception/px2world.py robot0_robotview 258 281; python3 tools/perception/px2world.py robot0_robotview 257 244; python3 tools/perception/px2world.py sideview 284 334; python3 tools/perception/px2world.py sideview 289 319; sed -n '1,220p' tools/action/ik_move.py; sed -n '1,180p' tools/action/gripper_cmd.py

# openrua op 8
sleep 2; ros2 topic echo /joint_states --once | sed -n '1,48p'; python3 tools/perception/cam_snap.py birdview /tmp/bird2.png; python3 tools/perception/cam_snap.py agentview /tmp/agent2.png; python3 tools/perception/cam_snap.py sideview /tmp/side2.png
