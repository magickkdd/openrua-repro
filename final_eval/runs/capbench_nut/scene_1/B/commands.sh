#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.json' -g '*.yaml' -g '*.yml' | head -200 && ls -la

# openrua op 1
cat README.md && cat docs/10-machine.md && cat docs/20-perception.md && cat docs/30-action.md && cat docs/40-patterns.md && cat tools/README.md && cat machine.yaml

# openrua op 2
cat tools/README.md; sed -n '1,240p' docs/20-perception.md; sed -n '1,260p' docs/30-action.md; sed -n '1,240p' docs/40-patterns.md; ros2 topic list; ros2 action list; ros2 service list

# openrua op 3
ls -la; sed -n '1,240p' docs/30-action.md; python3 tools/perception/cam_snap.py birdview /tmp/bird.png; python3 tools/perception/cam_snap.py frontview /tmp/front.png; python3 tools/perception/cam_snap.py sideview /tmp/side.png;

# openrua op 4
sed -n '1,260p' tools/action/guarded_move.py; sed -n '1,220p' tools/perception/rgbd_measure.py; sed -n '1,220p' tools/perception/px2world.py; sed -n '1,220p' tools/lib/robot_client.py; ros2 topic echo /joint_states --once

# openrua op 5
rg -n 'usage|ArgumentParser|roi|hsv|steps|type.*ik_fjt|checkpoint' tools/perception/rgbd_measure.py tools/skill_runner.py tools/action/guarded_move.py; python3 tools/perception/cam_snap.py birdview /tmp/bird.png --depth

# openrua op 6
python3 tools/perception/rgbd_measure.py --help; sed -n '1,100p' tools/skill_runner.py; sed -n '35,90p' tools/perception/rgbd_measure.py; sed -n '1,180p' tools/perception/px2world.py;

# openrua op 7
cat > /tmp/measure.json <<'EOF'
{"camera":"birdview","min_points":30,"targets":[{"name":"red","color":"red"},{"name":"blue","color":"blue"},{"name":"green","color":"green"},{"name":"yellow","color":"yellow"},{"name":"orange","color":"orange"},{"name":"purple","color":"purple"},{"name":"cyan","color":"cyan"}]}
EOF
python3 tools/perception/rgbd_measure.py --spec /tmp/measure.json --out /tmp/overlay.png --json /tmp/measure-out.json

# openrua op 8
sed -n '150,260p' tools/perception/rgbd_measure.py; sed -n '1,170p' tools/perception/cam_snap.py

# openrua op 9
python3 tools/perception/cam_snap.py birdview /tmp/bird-color.png && python3 - <<'PY'
import cv2, numpy as np
im=cv2.imread('/tmp/bird-color.png'); h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
for name,lo,hi in [('orange',(5,90,60),(25,255,255)),('red1',(0,90,60),(5,255,255)),('red2',(170,90,60),(179,255,255)),('blue',(90,90,50),(130,255,255)),('green',(35,70,40),(90,255,255)),('gray',(0,0,60),(179,50,200))]:
 m=cv2.inRange(h,np.array(lo,np.uint8),np.array(hi,np.uint8)); n,l,st,c=cv2.connectedComponentsWithStats(m)
 comps=sorted(st[1:].tolist(),key=lambda x:-x[4])[:15]
 print(name,comps)
PY

# openrua op 10
cat > /tmp/oranges.json <<'EOF'
{"camera":"birdview","min_points":15,"targets":[{"name":"orange_cluster1","color":"orange","roi":[360,150,440,230]},{"name":"orange_cluster2","color":"orange","roi":[355,345,395,390]},{"name":"gray_near1","roi":[250,170,380,280]},{"name":"gray_near2","roi":[400,170,520,290]}]}
EOF
python3 tools/perception/rgbd_measure.py --spec /tmp/oranges.json --out /tmp/oranges-overlay.png --json /tmp/oranges-out.json; python3 tools/perception/cam_snap.py frontview /tmp/front-color.png; python3 - <<'PY'
import cv2,numpy as np
for f in ['/tmp/front-color.png','/tmp/side.png']:
 im=cv2.imread(f); h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); print(f)
 for nm,lo,hi in [('orange',(5,90,60),(25,255,255)),('blue',(90,90,50),(130,255,255)),('red',(0,100,50),(10,255,255))]:
  n,l,s,c=cv2.connectedComponentsWithStats(cv2.inRange(h,np.array(lo,np.uint8),np.array(hi,np.uint8)));print(nm, sorted(s[1:].tolist(),key=lambda x:-x[4])[:8])
PY

# openrua op 11
rg -n 'tcp_offset|quaternion|position.*target|gripper.*min_gap|release' docs/40-patterns.md tools/action/guarded_move.py | head -70; sed -n '190,225p' tools/action/guarded_move.py; sed -n '1,150p' tools/action/ik_move.py; ros2 topic echo /franka_robot_state_broadcaster/external_wrench --once

# openrua op 12
cat > /tmp/elevated.json <<'EOF'
{"camera":"birdview","min_points":10,"targets":[{"name":"elevated","z_range":[0.845,1.2]}]}
EOF
python3 tools/perception/rgbd_measure.py --spec /tmp/elevated.json --out /tmp/elev.png --json /tmp/elev.json; cat /tmp/elev.json;

# openrua op 13
mkdir -p guarded_move_receipts && apply_patch <<'PATCH'
*** Begin Patch
*** Add File: plan.json
+{
+  "checkpoint_cameras": ["birdview", "sideview", "agentview"],
+  "steps": [
+    {
+      "type": "ik_fjt",
+      "target": {
+        "frame_id": "world",
+        "position": [-0.1068, 0.1494, 1.0534],
+        "quaternion": [1.0, 0.0, -0.03, 0.0],
+        "group": "panda_arm",
+        "hand_frame": "panda_hand",
+        "tolerance_m": 0.025
+      },
+      "seeds": [[0.0, -1.585, 0.0, -2.645, 0.0, 1.0, 0.785]],
+      "seconds": 4.0
+    }
+  ]
+}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 14
cat guarded_move_receipts/receipt.jsonl; ros2 topic echo /joint_states --once | head -20;

# openrua op 15
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-        "position": [-0.1068, 0.1494, 1.0534],
+        "position": [-0.25, 0.05, 1.25],
@@
-      "seeds": [[0.0, -1.585, 0.0, -2.645, 0.0, 1.0, 0.785]],
+      "seeds": [[0.0, -1.585, 0.0, -2.645, 0.0, 1.0, 0.785], [0.0, -0.8, 0.0, -2.2, 0.0, 1.5, 0.785], [0.0, -1.2, 0.5, -2.4, -0.5, 1.5, 0.0]],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 16
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-        "position": [-0.25, 0.05, 1.25],
+        "position": [-0.1068, 0.1494, 1.1534],
@@
-      "seeds": [[0.0, -1.585, 0.0, -2.645, 0.0, 1.0, 0.785], [0.0, -0.8, 0.0, -2.2, 0.0, 1.5, 0.785], [0.0, -1.2, 0.5, -2.4, -0.5, 1.5, 0.0]],
+      "seeds": [[-1.20106, -1.7628, 1.18042, -2.75161, 1.23175, 1.20611, -0.05157], [0.0, -0.8, 0.0, -2.2, 0.0, 1.5, 0.785]],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 17
python3 tools/perception/rgbd_measure.py --spec /tmp/surface.json --json /tmp/surface-now.json; ros2 topic echo /joint_states --once | tail -20

# openrua op 18
cat >/tmp/front-spec.json <<'EOF'
{"camera":"frontview","min_points":10,"targets":[{"name":"orange_all","color":"orange"}]}
EOF
python3 tools/perception/rgbd_measure.py --spec /tmp/front-spec.json --json /tmp/front-measure.json; cat /tmp/front-measure.json

# openrua op 19
cat >/tmp/peg.json <<'EOF'
{"camera":"birdview","min_points":10,"targets":[{"name":"peg","color":"orange","roi":[355,345,395,390],"z_range":[0.90,0.955]}]}
EOF
python3 tools/perception/rgbd_measure.py --spec /tmp/peg.json --json /tmp/peg-measure.json;

# openrua op 20
cat >/tmp/front-nut.json <<'EOF'
{"camera":"frontview","min_points":10,"targets":[{"name":"nut","color":"orange","z_range":[0.82,0.86]}]}
EOF
python3 tools/perception/rgbd_measure.py --spec /tmp/front-nut.json --json /tmp/front-nut-measure.json

# openrua op 21
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-        "position": [-0.1068, 0.1494, 1.1534],
-        "quaternion": [1.0, 0.0, -0.03, 0.0],
+        "position": [-0.0754, 0.1364, 1.10],
+        "quaternion": [0.7071, 0.7071, -0.0212, -0.0212],
@@
-      "seeds": [[-1.20106, -1.7628, 1.18042, -2.75161, 1.23175, 1.20611, -0.05157], [0.0, -0.8, 0.0, -2.2, 0.0, 1.5, 0.785]],
+      "seeds": [[-1.20106, -1.7628, 1.18042, -2.75161, 1.23175, 1.20611, -0.05157], [-1.0, -1.7, 1.0, -2.7, 1.5, 1.2, 0.5]],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 22
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-        "position": [-0.0754, 0.1364, 1.10],
+        "position": [-0.0754, 0.1364, 0.95],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 23
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-    {
-      "type": "ik_fjt",
-      "target": {
-        "frame_id": "world",
-        "position": [-0.0754, 0.1364, 0.95],
-        "quaternion": [0.7071, 0.7071, -0.0212, -0.0212],
-        "group": "panda_arm",
-        "hand_frame": "panda_hand",
-        "tolerance_m": 0.025
-      },
-      "seeds": [[-1.20106, -1.7628, 1.18042, -2.75161, 1.23175, 1.20611, -0.05157], [-1.0, -1.7, 1.0, -2.7, 1.5, 1.2, 0.5]],
-      "seconds": 4.0
-    }
+    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.01, "max_gap_m": 0.08}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 24
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/rgbd_measure.py --spec /tmp/surface.json --json /tmp/aftergrasp.json

# openrua op 25
ros2 topic echo /joint_states --once | sed -n '1,22p'

# openrua op 26
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.01, "max_gap_m": 0.08}
+    {
+      "type": "ik_fjt",
+      "target": {"frame_id": "world", "position": [-0.0754, 0.1364, 1.03], "quaternion": [0.7071, 0.7071, -0.0212, -0.0212], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.025},
+      "seeds": [[-1.50527, -1.75776, 1.91247, -2.12046, 1.88215, 1.70424, -0.05]],
+      "seconds": 4.0
+    }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 27
cat guarded_move_receipts/receipt.jsonl; ros2 topic echo /joint_states --once

# openrua op 28
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-      "seeds": [[-1.50527, -1.75776, 1.91247, -2.12046, 1.88215, 1.70424, -0.05]],
+      "seeds": [[-1.505271, -1.757759, 1.912475, -2.120460, 1.882151, 1.704241, -1.328954], [-1.0, -1.7, 1.0, -2.7, 1.5, 1.2, 0.5]],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 29
cat guarded_move_receipts/receipt.jsonl; python3 tools/perception/rgbd_measure.py --spec /tmp/surface.json --json /tmp/lifted.json; python3 tools/perception/rgbd_measure.py --spec /tmp/peg.json --json /tmp/peg-after.json;

# openrua op 30
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-      "target": {"frame_id": "world", "position": [-0.0754, 0.1364, 1.03], "quaternion": [0.7071, 0.7071, -0.0212, -0.0212], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.025},
-      "seeds": [[-1.505271, -1.757759, 1.912475, -2.120460, 1.882151, 1.704241, -1.328954], [-1.0, -1.7, 1.0, -2.7, 1.5, 1.2, 0.5]],
+      "target": {"frame_id": "world", "position": [-0.25, 0.05, 1.30], "quaternion": [0.7071, 0.7071, -0.0212, -0.0212], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.025},
+      "seeds": [[2.8973, -0.571452, -2.698562, -2.296218, -0.553803, 2.702527, -0.12582], [0.0, -1.3, 0.0, -2.0, 0.0, 1.5, 0.785]],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 31
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-    {
-      "type": "ik_fjt",
-      "target": {"frame_id": "world", "position": [-0.25, 0.05, 1.30], "quaternion": [0.7071, 0.7071, -0.0212, -0.0212], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.025},
-      "seeds": [[2.8973, -0.571452, -2.698562, -2.296218, -0.553803, 2.702527, -0.12582], [0.0, -1.3, 0.0, -2.0, 0.0, 1.5, 0.785]],
-      "seconds": 4.0
-    }
+    {"type": "gripper", "position": 0.04, "effort": 30.0, "min_gap_m": 0.07, "max_gap_m": 0.08}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json; python3 tools/perception/rgbd_measure.py --spec /tmp/surface.json --json /tmp/unobstructed.json

# openrua op 32
cat guarded_move_receipts/receipt.jsonl; ros2 topic echo /joint_states --once | tail -25

# openrua op 33
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/bird-color.png'); h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=cv2.inRange(h,np.array([5,90,60],np.uint8),np.array([25,255,255],np.uint8));
for y0 in range(155,211,8): print('row',y0, int((m[y0:y0+8,360:435]>0).sum()))
for x0 in range(360,436,8): print('col',x0, int((m[155:211,x0:x0+8]>0).sum()))
PY


# openrua op 34
ros2 topic echo /joint_states --once | sed -n '1,21p'; cat guarded_move_receipts/receipt.jsonl

# openrua op 35
ros2 topic echo /joint_states --once | sed -n '14,28p'

# openrua op 36
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-    {"type": "gripper", "position": 0.04, "effort": 30.0, "min_gap_m": 0.07, "max_gap_m": 0.08}
+    {
+      "type": "ik_fjt",
+      "target": {"frame_id": "world", "position": [-0.1018, 0.107, 1.10], "quaternion": [1.0, 0.0, -0.03, 0.0], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.025},
+      "seeds": [[1.082251, -1.035005, -0.858554, -2.757415, -0.696930, 1.793933, -0.012074], [0.0, -1.3, 0.0, -2.0, 0.0, 1.5, 0.785]],
+      "seconds": 4.0
+    }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 37
cat guarded_move_receipts/receipt.jsonl

# openrua op 38
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-      "target": {"frame_id": "world", "position": [-0.1018, 0.107, 1.10], "quaternion": [1.0, 0.0, -0.03, 0.0], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.025},
-      "seeds": [[1.082251, -1.035005, -0.858554, -2.757415, -0.696930, 1.793933, -0.012074], [0.0, -1.3, 0.0, -2.0, 0.0, 1.5, 0.785]],
+      "target": {"frame_id": "world", "position": [-0.1018, 0.107, 0.95], "quaternion": [1.0, 0.0, -0.03, 0.0], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.025},
+      "seeds": [[0.749106, 0.289635, -0.478366, -2.465583, 0.316151, 2.645076, 0.785115], [0.0, -1.3, 0.0, -2.0, 0.0, 1.5, 0.785]],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 39
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-    {
-      "type": "ik_fjt",
-      "target": {"frame_id": "world", "position": [-0.1018, 0.107, 0.95], "quaternion": [1.0, 0.0, -0.03, 0.0], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.025},
-      "seeds": [[0.749106, 0.289635, -0.478366, -2.465583, 0.316151, 2.645076, 0.785115], [0.0, -1.3, 0.0, -2.0, 0.0, 1.5, 0.785]],
-      "seconds": 4.0
-    }
+    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.012, "max_gap_m": 0.07}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 40
cat guarded_move_receipts/receipt.jsonl;

# openrua op 41
ros2 topic echo /joint_states --once | sed -n '14,24p'

# openrua op 42
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.012, "max_gap_m": 0.07}
+    {
+      "type": "ik_fjt",
+      "target": {"frame_id": "world", "position": [-0.1018, 0.107, 1.03], "quaternion": [1.0, 0.0, -0.03, 0.0], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.025},
+      "seeds": [[1.429286, 1.276533, -0.996700, -2.205485, 1.615962, 2.156790, 0.093503], [0.0, -1.3, 0.0, -2.0, 0.0, 1.5, 0.785]],
+      "seconds": 4.0
+    }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json; python3 tools/perception/rgbd_measure.py --spec /tmp/surface.json --json /tmp/second-lift.json

# openrua op 43
cat guarded_move_receipts/receipt.jsonl;

# openrua op 44
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-      "target": {"frame_id": "world", "position": [-0.1018, 0.107, 1.03], "quaternion": [1.0, 0.0, -0.03, 0.0], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.025},
-      "seeds": [[1.429286, 1.276533, -0.996700, -2.205485, 1.615962, 2.156790, 0.093503], [0.0, -1.3, 0.0, -2.0, 0.0, 1.5, 0.785]],
+      "target": {"frame_id": "world", "position": [-0.25, 0.05, 1.30], "quaternion": [1.0, 0.0, -0.03, 0.0], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.025},
+      "seeds": [[1.493801, 1.078726, -1.126784, -2.311403, 1.409499, 2.164399, 0.145689], [0.0, -1.3, 0.0, -2.0, 0.0, 1.5, 0.785]],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 45
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-    {
-      "type": "ik_fjt",
-      "target": {"frame_id": "world", "position": [-0.25, 0.05, 1.30], "quaternion": [1.0, 0.0, -0.03, 0.0], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.025},
-      "seeds": [[1.493801, 1.078726, -1.126784, -2.311403, 1.409499, 2.164399, 0.145689], [0.0, -1.3, 0.0, -2.0, 0.0, 1.5, 0.785]],
-      "seconds": 4.0
-    }
+    {"type": "gripper", "position": 0.04, "effort": 30.0, "min_gap_m": 0.06, "max_gap_m": 0.08}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json; python3 tools/perception/rgbd_measure.py --spec /tmp/surface.json --json /tmp/recheck.json

# openrua op 46
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/bird-color.png'); hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=cv2.inRange(hsv,np.array([5,90,60],np.uint8),np.array([25,255,255],np.uint8)); roi=m[150:220,350:440]; n,l,s,c=cv2.connectedComponentsWithStats(roi); print(sorted(s[1:].tolist(),key=lambda r:-r[4])[:10]);
for k in range(1,n):
 if s[k,4]>100:
  cm=(l==k).astype('uint8'); cs,_=cv2.findContours(cm,cv2.RETR_TREE,cv2.CHAIN_APPROX_SIMPLE)
  for q in sorted(cs,key=cv2.contourArea,reverse=True)[:3]:
   print('area',cv2.contourArea(q),'approx',cv2.approxPolyDP(q,2,True).reshape(-1,2).tolist())
PY

# openrua op 47
cat >/tmp/part-pieces.json <<'EOF'
{"camera":"birdview","min_points":15,"targets":[{"name":"body","color":"orange","roi":[365,160,412,210],"z_range":[0.82,0.85]},{"name":"handle","color":"orange","roi":[408,168,432,191],"z_range":[0.82,0.85]}]}
EOF
python3 tools/perception/rgbd_measure.py --spec /tmp/part-pieces.json --json /tmp/pieces.json

# openrua op 48
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-    {"type": "gripper", "position": 0.04, "effort": 30.0, "min_gap_m": 0.06, "max_gap_m": 0.08}
+    {
+      "type": "ik_fjt",
+      "target": {"frame_id": "world", "position": [-0.1118, 0.1956, 1.10], "quaternion": [1.0, 0.0, -0.03, 0.0], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.025},
+      "seeds": [[1.493801, 1.078726, -1.126784, -2.311403, 1.409499, 2.164399, 0.145689], [0.0, -1.3, 0.0, -2.0, 0.0, 1.5, 0.785]],
+      "seconds": 4.0
+    }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 49
cat guarded_move_receipts/receipt.jsonl

# openrua op 50
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-      "target": {"frame_id": "world", "position": [-0.1118, 0.1956, 1.10], "quaternion": [1.0, 0.0, -0.03, 0.0], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.025},
-      "seeds": [[1.493801, 1.078726, -1.126784, -2.311403, 1.409499, 2.164399, 0.145689], [0.0, -1.3, 0.0, -2.0, 0.0, 1.5, 0.785]],
+      "target": {"frame_id": "world", "position": [-0.1118, 0.1956, 0.95], "quaternion": [1.0, 0.0, -0.03, 0.0], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.025},
+      "seeds": [[2.8973, -0.361013, -2.532868, -2.400916, -0.370468, 2.613615, 1.453744], [1.0, -1.1, 1.0, -2.2, -1.0, 1.8, 0.0]],
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 51
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-    {
-      "type": "ik_fjt",
-      "target": {"frame_id": "world", "position": [-0.1118, 0.1956, 0.95], "quaternion": [1.0, 0.0, -0.03, 0.0], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.025},
-      "seeds": [[2.8973, -0.361013, -2.532868, -2.400916, -0.370468, 2.613615, 1.453744], [1.0, -1.1, 1.0, -2.2, -1.0, 1.8, 0.0]],
-      "seconds": 4.0
-    }
+    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.025, "max_gap_m": 0.06}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 52
cat guarded_move_receipts/receipt.jsonl

# openrua op 53
ros2 topic echo /joint_states --once | sed -n '14,24p'

# openrua op 54
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.025, "max_gap_m": 0.06}
+    {
+      "type": "ik_fjt",
+      "target": {"frame_id": "world", "position": [-0.1118, 0.1956, 1.03], "quaternion": [1.0, 0.0, -0.03, 0.0], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.025},
+      "seeds": [[2.897299, -0.849413, -2.637849, -2.192772, -1.032621, 2.714127, 1.903372], [1.0, -1.1, 1.0, -2.2, -1.0, 1.8, 0.0]],
+      "seconds": 4.0
+    }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json; python3 tools/perception/rgbd_measure.py --spec /tmp/surface.json --json /tmp/handle-lift.json

# openrua op 55
cat >/tmp/held-side.json <<'EOF'
{"camera":"sideview","min_points":10,"targets":[{"name":"orange_raised","color":"orange","z_range":[0.85,1.05]}]}
EOF
python3 tools/perception/rgbd_measure.py --spec /tmp/held-side.json --json /tmp/held-side-out.json

# openrua op 56
ros2 topic echo /joint_states --once | sed -n '14,25p'; cat guarded_move_receipts/receipt.jsonl

# openrua op 57
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-    {
-      "type": "ik_fjt",
-      "target": {"frame_id": "world", "position": [-0.1118, 0.1956, 1.03], "quaternion": [1.0, 0.0, -0.03, 0.0], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.025},
-      "seeds": [[2.897299, -0.849413, -2.637849, -2.192772, -1.032621, 2.714127, 1.903372], [1.0, -1.1, 1.0, -2.2, -1.0, 1.8, 0.0]],
-      "seconds": 4.0
-    }
+    {"type": "gripper", "position": 0.04, "effort": 30.0, "min_gap_m": 0.06, "max_gap_m": 0.08}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 58
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-    {"type": "gripper", "position": 0.04, "effort": 30.0, "min_gap_m": 0.06, "max_gap_m": 0.08}
+    {
+      "type": "ik_fjt",
+      "target": {"frame_id": "world", "position": [-0.1118, 0.1956, 0.933], "quaternion": [1.0, 0.0, -0.03, 0.0], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.025},
+      "seeds": [[1.151519, 0.624844, -0.634329, -2.310942, 0.863066, 2.620272, 0.587565], [1.0, -1.1, 1.0, -2.2, -1.0, 1.8, 0.0]],
+      "seconds": 4.0
+    }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 59
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-    {
-      "type": "ik_fjt",
-      "target": {"frame_id": "world", "position": [-0.1118, 0.1956, 0.933], "quaternion": [1.0, 0.0, -0.03, 0.0], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.025},
-      "seeds": [[1.151519, 0.624844, -0.634329, -2.310942, 0.863066, 2.620272, 0.587565], [1.0, -1.1, 1.0, -2.2, -1.0, 1.8, 0.0]],
-      "seconds": 4.0
-    }
+    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.025, "max_gap_m": 0.06}
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json

# openrua op 60
cat guarded_move_receipts/receipt.jsonl

# openrua op 61
ros2 topic echo /joint_states --once | sed -n '14,24p';

# openrua op 62
apply_patch <<'PATCH'
*** Begin Patch
*** Update File: plan.json
@@
-    {"type": "gripper", "position": 0.0, "effort": 30.0, "min_gap_m": 0.025, "max_gap_m": 0.06}
+    {
+      "type": "ik_fjt",
+      "target": {"frame_id": "world", "position": [-0.1118, 0.1956, 1.03], "quaternion": [1.0, 0.0, -0.03, 0.0], "group": "panda_arm", "hand_frame": "panda_hand", "tolerance_m": 0.025},
+      "seeds": [[0.980418, 0.865871, -0.422868, -2.161888, 1.062441, 2.731237, 0.441054], [1.0, -1.1, 1.0, -2.2, -1.0, 1.8, 0.0]],
+      "seconds": 4.0
+    }
*** End Patch
PATCH
python3 tools/action/guarded_move.py plan.json; python3 tools/perception/rgbd_measure.py --spec /tmp/surface.json --json /tmp/low-grasp-lift.json; python3 tools/perception/rgbd_measure.py --spec /tmp/held-side.json --json /tmp/low-grasp-side.json
