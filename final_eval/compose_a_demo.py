#!/usr/bin/env python3
"""Compose an A-baseline demo from the saved keyframes (no re-simulation)."""
import argparse, json, os, shutil, subprocess
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
FONTS=["/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf","/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"]
def font(sz):
    for p in FONTS:
        if os.path.exists(p):
            try: return ImageFont.truetype(p, sz)
            except Exception: pass
    return ImageFont.load_default()
ap=argparse.ArgumentParser()
ap.add_argument("--run-dir",required=True); ap.add_argument("--out",required=True)
ap.add_argument("--fps",type=int,default=10); ap.add_argument("--hold",type=float,default=2.0)
a=ap.parse_args()
run=Path(a.run_dir); r=json.loads((run/"result.json").read_text())
kf=sorted((run/"keyframes").glob("*_agentview.jpg"))
frames=[]
for f in kf:
    w=Path(str(f).replace("_agentview.jpg","_robot0_eye_in_hand.jpg"))
    frames.append((f,w if w.exists() else None))
success=bool(r.get("success")); verdict="SUCCESS" if success else "FAILURE"
vcol=(110,235,150) if success else (255,120,110)
W,H=1280,560; TOP=74; BOT=34; FW=480; FH=360
tmp=Path(a.out).with_suffix(""); tmp=tmp.parent/(tmp.name+"_frames")
if tmp.exists(): shutil.rmtree(tmp)
tmp.mkdir(parents=True)
f_h1=font(22); f_h2=font(17); f_sm=font(13)
per=max(1,int(a.fps*a.hold))
seq=[]
for fp,wp in frames:
    for _ in range(per): seq.append((fp,wp))
if not seq: seq=[(None,None)]
f_sm2=font(20)
for i,(fp,wp) in enumerate(seq):
    canvas=Image.new("RGB",(W,H),(16,16,18)); dr=ImageDraw.Draw(canvas)
    dr.rectangle([0,0,W,TOP],fill=(24,26,32)); dr.rectangle([0,0,6,TOP],fill=vcol)
    dr.text((20,10),f"OpenRUA · {r['suite']} · scene {r['scene_idx']} · A (original harness)",font=f_h1,fill=(240,240,245))
    dr.text((20,42),f"model gpt-6-luna (medium, responses) | seed 0 | RECORDED KEYFRAME REPLAY",font=f_sm,fill=(150,155,170))
    tw=dr.textlength(verdict,font=f_h2); dr.rectangle([W-tw-34,12,W-12,48],fill=(30,32,40),outline=vcol,width=2)
    dr.text((W-tw-23,18),verdict,font=f_h2,fill=vcol)
    if fp is None:
        canvas.paste(Image.new("RGB",(FW*2+20,FH),(30,30,34)),(20,TOP+10))
        dr.text((40,TOP+FH//2-10),"No valid agentview/wrist frames for this run (0 simulation steps).",font=f_sm2,fill=(230,180,120))
    else:
        ag=Image.open(fp).convert("RGB").resize((FW,FH)); canvas.paste(ag,(20,TOP+10))
        if wp:
            wr=Image.open(wp).convert("RGB").resize((FW,FH)); canvas.paste(wr,(20+FW+20,TOP+10))
        else:
            canvas.paste(Image.new("RGB",(FW,FH),(30,30,34)),(20+FW+20,TOP+10))
    dr.text((20,TOP+FH+18),f"steps: {r.get('steps_total')}   turns: {r.get('num_turns')}   wall: {r.get('wall_seconds')}s   termination: {r.get('termination')}",font=f_h2,fill=(220,220,230))
    dr.text((20,TOP+FH+44),f"agentview (left) + wrist (right)   |   {len(frames)} saved keyframes   |   frame hold {a.hold:.0f}s",font=f_sm,fill=(150,155,170))
    dr.text((20,H-BOT+6),"A-baseline keyframe replay; no re-simulation. Full A frame dump unavailable; 3 keyframes were saved per run.",font=f_sm,fill=(120,125,140))
    canvas.save(tmp/f"f_{i:04d}.png")
subprocess.run(["ffmpeg","-nostdin","-y","-loglevel","error","-framerate",str(a.fps),"-i",str(tmp/"f_%04d.png"),
                "-c:v","libx264","-pix_fmt","yuv420p","-movflags","+faststart",str(a.out)],check=True)
print("wrote",a.out,len(seq),"frames",len(frames),"keyframes")
