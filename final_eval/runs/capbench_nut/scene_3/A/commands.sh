#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g '*' | head -200

# openrua op 1
cat README.md && printf '\n--- MACHINE ---\n' && cat machine.yaml && printf '\n--- DOCS ---\n' && for f in docs/*.md tools/README.md; do echo "--- $f"; cat "$f"; done && printf '\n--- TOOLS ---\n' && for f in tools/action/*.py tools/perception/*.py; do echo "--- $f"; sed -n '1,240p' "$f"; done

# openrua op 2
cat docs/20-perception.md docs/30-action.md docs/40-patterns.md tools/README.md; printf '\n--- manifest remainder ---\n'; sed -n '75,220p' machine.yaml; printf '\n--- live graph ---\n'; ros2 topic list

# openrua op 3
cat docs/30-action.md; cat tools/action/ik_move.py; printf '\n--- joint state ---\n'; ros2 topic echo /joint_states --once; printf '\n--- actions/services ---\n'; ros2 action list; ros2 service list | rg 'compute_ik|compute_fk'

# openrua op 4
python3 tools/perception/cam_snap.py birdview /tmp/bird.png && python3 tools/perception/cam_snap.py frontview /tmp/front.png && python3 tools/perception/cam_snap.py agentview /tmp/agent.png

# openrua op 5
python3 - <<'PY'
import cv2
import numpy as np
for f in ['/tmp/bird.png','/tmp/front.png','/tmp/agent.png']:
 im=cv2.imread(f); h,w=im.shape[:2]
 small=cv2.resize(im,(64,48),interpolation=cv2.INTER_AREA)
 print('\n',f)
 # dominant quantized colors and pixel counts, excluding grayscale background
 q=(small//32)*32
 colors,n=np.unique(q.reshape(-1,3),axis=0,return_counts=True)
 print(sorted(zip(n.tolist(),colors.tolist()),reverse=True)[:15])
 # coarse 8x16 grid: dominant chroma color per cell
 for y in range(0,48,3):
  print(''.join(' .:-=+*#%@'[min(9,int(np.linalg.norm(small[y:y+3,x:x+4].mean((0,1))-np.array([110,110,110]))/22))] for x in range(0,64,4)))
PY

# openrua op 6
python3 tools/perception/cam_snap.py birdview /tmp/birddepth.png --depth && python3 - <<'PY'
import numpy as np
x=np.load('/tmp/birddepth.npy'); print(x.shape,x.dtype,np.nanmin(x),np.nanmax(x));
for y in range(0,480,20):
 vals=x[y:y+20]
 print(y, ' '.join(f'{np.nanmedian(vals[:,a:a+32]):.2f}' if np.isfinite(np.nanmedian(vals[:,a:a+32])) else 'nan' for a in range(0,640,32)))
PY
ros2 topic echo /birdview/color/camera_info --once

# openrua op 7
python3 - <<'PY'
import cv2,numpy as np
x=np.load('/tmp/birddepth.npy'); im=cv2.imread('/tmp/bird.png')
# quantify connected pixels notably nearer than broad tabletop 1.18
for thr in [1.17,1.16,1.15,1.12,1.10]:
 m=(x<thr).astype('uint8'); n,l,st,cen=cv2.connectedComponentsWithStats(m)
 print('\nthreshold',thr)
 for i in sorted(range(1,n),key=lambda i:st[i,cv2.CC_STAT_AREA],reverse=True)[:20]:
  xx,yy,w,h,a=st[i];
  if a>=2: print(a,(xx,yy,w,h),'center',cen[i].round(1), 'BGR',im[yy:yy+h,xx:xx+w].reshape(-1,3).mean(0).round())
PY
ros2 run tf2_ros tf2_echo world panda_hand --once

# openrua op 8
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.2193 0.0960 1.10 1 0 0 0 4 --at tcp

# openrua op 9
python3 tools/action/ik_move.py 0.2193 0.0960 0.966 1 0 0 0 3 --at tcp

# openrua op 10
python3 tools/action/gripper_cmd.py closed && python3 tools/perception/cam_snap.py birdview /tmp/aftergrasp.png && python3 tools/perception/cam_snap.py birdview /tmp/aftergrasp_depth.png --depth

# openrua op 11
python3 tools/action/ik_move.py 0.2193 0.0960 1.06 1 0 0 0 3 --at tcp && python3 tools/perception/cam_snap.py birdview /tmp/lifted.png && python3 tools/perception/cam_snap.py birdview /tmp/lifted_depth.png --depth

# openrua op 12
python3 - <<'PY'
import cv2,numpy as np
for f in ['/tmp/bird.png','/tmp/aftergrasp.png','/tmp/lifted.png']:
 im=cv2.imread(f); b,g,r=cv2.split(im)
 m=((b.astype(int)>r.astype(int)+15)&(b.astype(int)>g.astype(int)+10)&(b>35)).astype('uint8')
 n,l,s,c=cv2.connectedComponentsWithStats(m)
 print('\n',f)
 for i in sorted(range(1,n),key=lambda i:s[i,cv2.CC_STAT_AREA],reverse=True)[:15]:
  x,y,w,h,a=s[i]
  if a>8: print(a,(x,y,w,h),c[i].round(1),im[y:y+h,x:x+w].reshape(-1,3).mean(0).round())
PY

# openrua op 13
python3 - <<'PY'
import cv2,numpy as np
for f in ['/tmp/bird.png','/tmp/aftergrasp.png','/tmp/lifted.png']:
 im=cv2.imread(f); b,g,r=cv2.split(im)
 m=((r.astype(int)>b.astype(int)+15)&(r.astype(int)>g.astype(int)+10)&(r>35)).astype('uint8')
 n,l,s,c=cv2.connectedComponentsWithStats(m)
 print('\n',f)
 for i in sorted(range(1,n),key=lambda i:s[i,cv2.CC_STAT_AREA],reverse=True)[:15]:
  x,y,w,h,a=s[i]
  if a>8: print(a,(x,y,w,h),c[i].round(1),im[y:y+h,x:x+w].reshape(-1,3).mean(0).round())
PY
python3 - <<'PY'
import numpy as np,cv2
for f in ['/tmp/aftergrasp_depth.npy','/tmp/lifted_depth.npy']:
 d=np.load(f); print(f)
 for region in [(340,400,330,410),(240,290,340,385)]:
  x1,x2,y1,y2=region; a=d[y1:y2,x1:x2]; print(region,np.nanmin(a),np.nanpercentile(a,[1,5,10,50]))
PY

# openrua op 14
python3 tools/action/ik_move.py 0.2193 -0.0979 1.08 1 0 0 0 4 --at tcp && python3 tools/action/ik_move.py 0.2193 -0.0979 0.98 1 0 0 0 3 --at tcp

# openrua op 15
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.2193 -0.0979 1.08 1 0 0 0 3 --at tcp && python3 tools/perception/cam_snap.py birdview /tmp/placed.png && python3 tools/perception/cam_snap.py birdview /tmp/placed_depth.png --depth

# openrua op 16
python3 - <<'PY'
import cv2,numpy as np
for f in ['/tmp/bird.png','/tmp/placed.png']:
 im=cv2.imread(f); b,g,r=cv2.split(im)
 m=((r.astype(int)>b.astype(int)+15)&(r.astype(int)>g.astype(int)+10)&(r>35)).astype('uint8')
 n,l,s,c=cv2.connectedComponentsWithStats(m)
 print(f)
 for i in sorted(range(1,n),key=lambda i:s[i,cv2.CC_STAT_AREA],reverse=True):
  x,y,w,h,a=s[i]
  if 25<a<10000: print(a,(x,y,w,h),c[i].round(1),im[y:y+h,x:x+w].reshape(-1,3).mean(0).round())
 d=np.load(f.replace('.png','_depth.npy')) if f.endswith('.png') and f!='/tmp/bird.png' else np.load('/tmp/birddepth.npy')
 for cx,cy in [(266,361),(373,361)]:
  a=d[cy-10:cy+11,cx-10:cx+11]; print((cx,cy),'min/med',np.nanmin(a),np.nanmedian(a))
PY

# openrua op 17
python3 tools/action/ik_move.py 0.2193 0.0960 1.10 1 0 0 0 3 --at tcp && python3/action/ik_move.py

# openrua op 18
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.2193 0.0960 0.966 1 0 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py closed && python3 tools/action/ik_move.py 0.2193 0.0960 1.08 1 0 0 0 3 --at tcp && python3 tools/action/ik_move.py 0.30 0.18 1.08 1 0 0 0 3 --at tcp

# openrua op 19
python3 tools/action/ik_move.py 0.25 0.0 1.08 1 0 0 0 3 --at tcp && python3 tools/perception/cam_snap.py birdview /tmp/checkheld.png && python3 tools/perception/cam_snap.py birdview /tmp/checkheld_depth.png --depth

# openrua op 20
python3 tools/action/ik_move.py 0.2193 -0.0979 1.08 1 0 0 0 4 --at tcp && python3 tools/perception/cam_snap.py birdview /tmp/checkheld.png && python3 tools/perception/cam_snap.py birdview /tmp/checkheld_depth.png --depth

# openrua op 21
python3 - <<'PY'
import cv2,numpy as np
for f in ['/tmp/bird.png','/tmp/placed.png','/tmp/checkheld.png']:
 im=cv2.imread(f); b,g,r=cv2.split(im)
 m=((r.astype(int)>b.astype(int)+15)&(r.astype(int)>g.astype(int)+10)&(r>35)).astype('uint8'); n,l,s,c=cv2.connectedComponentsWithStats(m)
 print(f)
 for i in sorted(range(1,n),key=lambda i:s[i,cv2.CC_STAT_AREA],reverse=True):
  x,y,w,h,a=s[i]
  if 25<a<10000: print(a,(x,y,w,h),c[i].round(1))
PY

# openrua op 22
python3 - <<'PY'
import numpy as np
for fn in ['/tmp/birddepth.npy','/tmp/aftergrasp_depth.npy','/tmp/lifted_depth.npy','/tmp/placed_depth.npy','/tmp/checkheld_depth.npy']:
 d=np.load(fn); print('\n',fn)
 for x,y in [(266,361),(373,361),(374,366),(410,185)]:
  a=d[y-8:y+9,x-8:x+9]; print((x,y), np.nanmin(a).round(3),np.nanmedian(a).round(3))
PY

# openrua op 23
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.2193 -0.0979 1.10 1 0 0 0 4 --at tcp && python3 tools/action/ik_move.py 0.2193 -0.0979 0.966 1 0 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py closed

# openrua op 24
python3 tools/action/ik_move.py 0.2193 -0.0979 1.08 1 0 0 0 3 --at tcp && python3 tools/action/ik_move.py 0.2193 0.0960 1.08 1 0 0 0 4 --at tcp && python3 tools/action/ik_move.py 0.2193 0.0960 0.98 1 0 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.2193 0.0960 1.10 1 0 0 0 3 --at tcp

# openrua op 25
python3 tools/perception/cam_snap.py birdview /tmp/final.png && python3 tools/perception/cam_snap.py birdview /tmp/final_depth.png --depth && python3 - <<'PY'
import cv2,numpy as np
for fn in ['/tmp/bird.png','/tmp/final.png']:
 im=cv2.imread(fn);d=np.load(fn.replace('.png','_depth.npy'))
 print(fn)
 for x,y in [(266,361),(373,361)]:
  roi=im[y-15:y+16,x-15:x+16]; dep=d[y-15:y+16,x-15:x+16]
  print((x,y),'RGBmean',roi.mean((0,1))[::-1].round(1),'depth min/median',round(float(np.nanmin(dep)),3),round(float(np.nanmedian(dep)),3))
 # pixel change regions and components for surfaces
 b,g,r=cv2.split(im); mask=((r.astype(int)>b.astype(int)+15)&(r.astype(int)>g.astype(int)+10)&(r>35)).astype('uint8'); n,l,s,c=cv2.connectedComponentsWithStats(mask)
 print([(int(s[i,4]),tuple(s[i,:4]),c[i].round(1).tolist()) for i in range(1,n) if s[i,4]>30 and s[i,4]<10000])
PY

# openrua op 26
ls /tmp/final*;

# openrua op 27
python3 - <<'PY'
import cv2,numpy as np
for fn,df in [('/tmp/bird.png','/tmp/birddepth.npy'),('/tmp/final.png','/tmp/final_depth.npy')]:
 im=cv2.imread(fn);d=np.load(df); print(fn)
 for x,y in [(266,361),(373,361)]:
  roi=im[y-15:y+16,x-15:x+16];dep=d[y-15:y+16,x-15:x+16]
  print((x,y),'BGR',roi.mean((0,1)).round(1),'depth',round(float(np.nanmin(dep)),3),round(float(np.nanmedian(dep)),3))
 b,g,r=cv2.split(im);mask=((r.astype(int)>b.astype(int)+15)&(r.astype(int)>g.astype(int)+10)&(r>35)).astype('uint8');n,l,s,c=cv2.connectedComponentsWithStats(mask)
 print([(int(s[i,4]),tuple(s[i,:4]),c[i].round(1).tolist()) for i in range(1,n) if 30<s[i,4]<10000])
PY

# openrua op 28
python3 - <<'PY'
import cv2
im=cv2.imread('/tmp/bird.png');
for box in [(245,335,290,385),(355,345,395,390)]:
 x1,y1,x2,y2=box;print('\n',box)
 for y in range(y1,y2,2):
  s=''
  for x in range(x1,x2,2):
   b,g,r=map(int,im[y,x]);
   if max(b,g,r)<80:c='@'
   elif r>g+12:c='R'
   elif b>r+12:c='B'
   elif max(b,g,r)-min(b,g,r)<12:c=' '
   else:c='.'
   s+=c
  print(s)
PY

# openrua op 29
for p in '266 375' '266 350' '256 361' '276 361' '266 380' '373 361'; do set -- $p; echo -n "$p "; python3 tools/perception/px2world.py birdview "$1" "$2"; done

# openrua op 30
python3 tools/action/fjt_send.py 0,-1.585,0,-2.645,0,1,0.785 4 && python3 tools/perception/cam_snap.py birdview /tmp/clear.png && python3 tools/perception/cam_snap.py birdview /tmp/clear_depth.png --depth

# openrua op 31
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/clear.png');d=np.load('/tmp/clear_depth.npy')
for y in range(340,390,2):
 print(''.join('@' if max(im[y,x])<80 else 'R' if im[y,x,2]>im[y,x,1]+12 else 'B' if im[y,x,0]>im[y,x,2]+12 else '.' if max(im[y,x])-min(im[y,x])>12 else ' ' for x in range(245,395,2)))
print('components')
for x,y in [(266,361),(373,361)]:
 a=d[y-10:y+11,x-10:x+11]; print(x,y,np.nanmin(a),np.nanmedian(a))
PY

# openrua op 32
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.2446 -0.0979 1.10 1 0 0 0 4 --at tcp && python3 tools/action/ik_move.py 0.2446 -0.0979 0.966 1 0 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py closed

# openrua op 33
python3 tools/action/ik_move.py 0.23 -0.0979 1.10 1 0 0 0 4 --at tcp && python3 tools/action/ik_move.py 0.23 -0.0979 0.966 1 0 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py closed

# openrua op 34
python3 tools/action/ik_move.py 0.23 -0.0979 1.08 1 0 0 0 3 --at tcp && python3 tools/action/fjt_send.py 0,-1.585,0,-2.645,0,1,0.785 4 && python3 tools/perception/cam_snap.py birdview /tmp/verify.png && python3 tools/perception/cam_snap.py birdview /tmp/verify_depth.png --depth

# openrua op 35
python3 - <<'PY'
import cv2,numpy as np
for f in ['/tmp/clear.png','/tmp/verify.png']:
 im=cv2.imread(f); print(f)
 for x,y in [(266,361),(373,361)]:
  a=im[y-15:y+16,x-15:x+16]; print(x,y,a.mean((0,1)).round(1))
PY

# openrua op 36
python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.2193 -0.0979 1.10 0.707107 0.707107 0 0 4 --at tcp && python3 tools/action/ik_move.py 0.2193 -0.0979 0.966 0.707107 0.707107 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py closed && python3 tools/action/ik_move.py 0.2193 -0.0979 1.08 0.707107 0.707107 0 0 3 --at tcp

# openrua op 37
python3 tools/action/ik_move.py 0.2193 0.0960 1.08 0.707107 0.707107 0 0 4 --at tcp && python3 tools/action/ik_move.py 0.2193 0.0960 0.98 0.707107 0.707107 0 0 3 --at tcp && python3 tools/action/gripper_cmd.py open && python3 tools/action/ik_move.py 0.2193 0.0960 1.10 0.707107 0.707107 0 0 3 --at tcp && python3 tools/action/fjt_send.py 0,-1.585,0,-2.645,0,1,0.785 4 && python3 tools/perception/cam_snap.py birdview /tmp/last.png

# openrua op 38
python3 - <<'PY'
import cv2,numpy as np
im=cv2.imread('/tmp/last.png')
for x,y in [(266,361),(373,361)]: print(x,y,im[y-15:y+16,x-15:x+16].mean((0,1)).round(1))
PY

# openrua op 39
python3 tools/perception/px2world.py birdview 266 361 && python3 tools/perception/px2world.py birdview 373 361 && ros2 run tf2_ros tf2_echo world birdview_optical_frame -t 4
