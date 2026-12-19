#!/usr/bin/env python3
"""Compose a labeled P4 demo video from recorded frames (no re-simulation)."""
import argparse, json, os, subprocess, shutil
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
ap.add_argument("--run-dir",required=True); ap.add_argument("--tag",default="P4_geometry_v1")
ap.add_argument("--out",required=True); ap.add_argument("--fps",type=int,default=10)
a=ap.parse_args()
run=Path(a.run_dir); trial=run/a.tag
r=json.loads((trial/"result.json").read_text())
frames=sorted((run/"frames").glob(f"{r['suite']}_s{r['scene_idx']}_{a.tag}_*_agentview.jpg"))
if not frames:
    # fallback: resolve suite from dir
    frames=sorted((run/"frames").glob(f"*_agentview.jpg"))
if not frames: raise SystemExit("no frames")
# subsample to ~120 frames max
N=len(frames); step=max(1,N//120); sel=frames[::step]
W,H=1280,560; TOP=74; BOT=34; FW=480; FH=360
success=bool(r.get("success")); verdict="SUCCESS" if success else "FAILURE"
vcol=(110,235,150) if success else (255,120,110)
method=r.get("method","P4_geometry"); sk=r.get("skill_result") or {}
tmp=Path(a.out).with_suffix(""); tmp=tmp.parent/(tmp.name+"_frames")
if tmp.exists(): shutil.rmtree(tmp)
tmp.mkdir(parents=True)
f_h1=font(22); f_h2=font(17); f_sm=font(13)
for i,fp in enumerate(sel):
    canvas=Image.new("RGB",(W,H),(16,16,18)); dr=ImageDraw.Draw(canvas)
    dr.rectangle([0,0,W,TOP],fill=(24,26,32)); dr.rectangle([0,0,6,TOP],fill=vcol)
    dr.text((20,10),f"OpenRUA P4 geometry-guided · {r['suite']} · scene {r['scene_idx']}",font=f_h1,fill=(240,240,245))
    dr.text((20,42),f"model gpt-6-luna (medium, responses) | seed 0 | REPLAY of recorded run",font=f_sm,fill=(150,155,170))
    tw=dr.textlength(verdict,font=f_h2); dr.rectangle([W-tw-34,12,W-12,48],fill=(30,32,40),outline=vcol,width=2)
    dr.text((W-tw-23,18),verdict,font=f_h2,fill=vcol)
    ag=Image.open(fp).convert("RGB").resize((FW,FH))
    wrp=Path(str(fp).replace("_agentview.jpg","_robot0_eye_in_hand.jpg"))
    canvas.paste(ag,(20,TOP+10))
    if wrp.exists():
        wr=Image.open(wrp).convert("RGB").resize((FW,FH)); canvas.paste(wr,(20+FW+20,TOP+10))
    else:
        canvas.paste(Image.new("RGB",(FW,FH),(30,30,34)),(20+FW+20,TOP+10))
    dr.text((20,TOP+FH+18),f"sim steps: {r.get('steps_total')}   wall: {r.get('wall_seconds')}s   termination: {r.get('termination')}   skill stage: {sk.get('stage')}",font=f_h2,fill=(220,220,230))
    dr.text((20,TOP+FH+44),f"agentview (left) + wrist camera (right)   |   frame {i+1}/{len(sel)}   |   agent command timeline in transcript.jsonl",font=f_sm,fill=(150,155,170))
    dr.text((20,H-BOT+6),"Recorded-frame replay; task/solution not re-simulated. P4 skill: tools/skills/p4_manipulate.py",font=f_sm,fill=(120,125,140))
    canvas.save(tmp/f"f_{i:04d}.png")
subprocess.run(["ffmpeg","-nostdin","-y","-loglevel","error","-framerate",str(a.fps),"-i",str(tmp/"f_%04d.png"),
                "-c:v","libx264","-pix_fmt","yuv420p","-movflags","+faststart",str(a.out)],check=True)
print("wrote",a.out,len(sel),"frames")
