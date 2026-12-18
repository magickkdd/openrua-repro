#!/usr/bin/env python3
"""Compose a labeled demo video for one final_eval arm (A=baseline, B=P1d G1).

Frames come from the recorded run (frames/index.jsonl); nothing is re-simulated.
Overlay shows task, method, verdict, steps/turns/wall, guarded_move calls and a
command timeline, plus a persistent "replay from recorded frames" marker.
"""
import argparse, json, os, shutil, subprocess
from datetime import datetime
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

FONTS = ["/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf",
         "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"]

def font(size):
    for p in FONTS:
        if os.path.exists(p):
            try:
                return ImageFont.truetype(p, size)
            except Exception:
                pass
    return ImageFont.load_default()

def ts(s):
    try:
        return datetime.fromisoformat(str(s).replace("Z", "+00:00")).timestamp()
    except Exception:
        return None

def wrap(text, width):
    out = []
    for raw in str(text).splitlines() or [""]:
        while len(raw) > width:
            out.append(raw[:width]); raw = raw[width:]
        out.append(raw)
    return out

def load_calls(trial):
    calls, outs = {}, {}
    p = trial / "rollout.jsonl"
    if not p.exists():
        return []
    for line in p.open(errors="ignore"):
        line = line.strip()
        if not line.startswith("{"):
            continue
        try:
            d = json.loads(line)
        except Exception:
            continue
        if d.get("type") != "response_item":
            continue
        pl = d.get("payload") or {}
        if pl.get("type") == "function_call":
            t0 = ts(d.get("timestamp"))
            try:
                a = json.loads(pl.get("arguments") or "{}")
            except Exception:
                a = {}
            cmd = a.get("cmd") or a.get("path") or ""
            if t0 is not None:
                calls[pl.get("call_id")] = {"t0": t0, "t1": t0, "cmd": str(cmd)}
        elif pl.get("type") == "function_call_output":
            t1 = ts(d.get("timestamp"))
            if t1 is not None and pl.get("call_id") in calls:
                calls[pl["call_id"]]["t1"] = t1
    return sorted(calls.values(), key=lambda c: c["t0"])

def short(cmd):
    c = " ".join(cmd.split())
    for marker in ("guarded_move.py", "ik_move.py", "gripper_cmd.py", "cam_snap.py",
                   "fjt_send.py", "rgbd_measure.py", "skill_runner.py", "base_goto.py"):
        if marker in c:
            i = c.index(marker)
            return ("..." if i > 0 else "") + c[i:]
    return c[:96]

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--pair-dir", required=True)
    ap.add_argument("--tag", required=True, choices=["A", "B"])
    ap.add_argument("--out", required=True)
    ap.add_argument("--fps", type=int, default=10)
    ap.add_argument("--label", default="")
    args = ap.parse_args()

    pair = json.loads((Path(args.pair_dir) / "pair_result.json").read_text())
    trial = Path(args.pair_dir) / args.tag
    r = json.loads((trial / "result.json").read_text())
    frames = []
    idx = Path(args.pair_dir) / "frames" / "index.jsonl"
    for line in idx.read_text(errors="ignore").splitlines():
        if not line.strip():
            continue
        rec = json.loads(line)
        files = rec.get("files") or []
        if not rec.get("files") or not str(files[0]).startswith(f"{r['suite']}_s{r['scene_idx']}_{args.tag}_"):
            continue
        frames.append(rec)
    if not frames:
        raise SystemExit("no frames for tag " + args.tag)

    calls = load_calls(trial)
    t0 = frames[0]["t"]; t1 = frames[-1]["t"]
    span = max(1e-6, t1 - t0)
    success = bool(r.get("success"))
    verdict = "SUCCESS" if success else "FAILURE"
    vcol = (110, 235, 150) if success else (255, 120, 110)
    method = r.get("method", "?")
    gm = (r.get("ops_counts") or {}).get("guarded_move", 0)
    ops = r.get("ops_counts") or {}

    W, H = 1536, 720
    TOP, BOT = 74, 44
    CH = H - TOP - BOT
    LW = 620
    RW = W - LW
    canvas = Image.new("RGB", (W, H), (16, 16, 18))
    dr = ImageDraw.Draw(canvas)
    f_h1 = font(26); f_h2 = font(19); f_body = font(16); f_small = font(13); f_mono = font(15)

    tmp = Path(args.out).with_suffix("")
    tmp = tmp.parent / (tmp.name + "_frames")
    if tmp.exists():
        shutil.rmtree(tmp)
    tmp.mkdir(parents=True)

    out_frames = []
    step = 1
    for i, rec in enumerate(frames):
        if i % step:
            continue
        canvas.paste(Image.new("RGB", (W, H), (16, 16, 18)), (0, 0))
        dr.rectangle([0, 0, W, TOP], fill=(24, 26, 32))
        dr.rectangle([0, 0, 6, TOP], fill=vcol)
        dr.text((20, 10), f"OpenRUA paired eval · {r['suite']} · scene {r['scene_idx']}", font=f_h1, fill=(240, 240, 245))
        dr.text((20, 44), f"method: {method}   |   model gpt-6-luna (medium, responses)   |   seed 0   |   REPLAY of recorded run",
                font=f_small, fill=(150, 155, 170))
        tag_txt = verdict + ("  (label: %s)" % args.label if args.label else "")
        tw = dr.textlength(tag_txt, font=f_h2)
        dr.rectangle([W - tw - 34, 12, W - 12, 48], fill=(30, 32, 40), outline=vcol, width=2)
        dr.text((W - tw - 23, 18), tag_txt, font=f_h2, fill=vcol)

        rel = rec["t"] - t0
        dr.rectangle([0, TOP, LW, H - BOT], fill=(9, 9, 11))
        dr.text((14, TOP + 8), "command timeline (agent shell)", font=f_small, fill=(120, 220, 160))
        shown = [c for c in calls if c["t0"] - t0 <= rel][-13:]
        y = TOP + 30
        for c in shown:
            mark = ">" if (c["t0"] - t0) > rel - 12 else " "
            col = (255, 220, 120) if mark == ">" else (130, 132, 145)
            for k, ln in enumerate(wrap(short(c["cmd"]), 62)[:3]):
                dr.text((14, y), (mark + " " if k == 0 else "  ") + ln, font=f_mono, fill=col)
                y += 19
            if y > H - BOT - 232:
                break

        stats = [
            f"sim steps      {r.get('steps_total')}",
            f"turns          {r.get('num_turns')}   cmds {r.get('num_commands')}",
            f"wall           {float(r.get('wall_seconds') or 0):.0f}s",
            f"first motion   {r.get('first_motion_seconds')}",
            f"guarded_move   {gm}",
            f"ik_move {ops.get('ik_move',0)}  gripper {ops.get('gripper_cmd',0)}  rgbd {ops.get('rgbd_measure',0)}",
            f"termination    {r.get('termination')}",
        ]
        y = H - BOT - 16 - 20 * len(stats)
        dr.line([14, y - 28, LW - 14, y - 28], fill=(55, 60, 70), width=1)
        dr.text((14, y - 24), "run metrics", font=f_small, fill=(120, 220, 160))
        for s in stats:
            dr.text((14, y), s, font=f_mono, fill=(190, 195, 210))
            y += 20

        ag = wr = None
        for name in rec["files"]:
            p = Path(args.pair_dir) / "frames" / name
            if not p.exists():
                continue
            low = name.lower()
            if "agentview" in low:
                ag = p
            elif "eye_in_hand" in low:
                wr = p
        dr.rectangle([LW, TOP, W, H - BOT], fill=(22, 22, 26))
        if ag:
            im = Image.open(ag).convert("RGB").resize((RW, CH), Image.LANCZOS)
            canvas.paste(im, (LW, TOP))
            dr.text((LW + 10, TOP + 8), "agentview", font=f_small, fill=(255, 240, 150))
        if wr:
            small = Image.open(wr).convert("RGB").resize((300, 225), Image.LANCZOS)
            x0 = W - 312; y0 = TOP + 26
            canvas.paste(small, (x0, y0))
            dr.rectangle([x0 - 1, y0 - 1, x0 + 300, y0 + 225], outline=(255, 240, 150), width=1)
            dr.text((x0, y0 - 16), "wrist", font=f_small, fill=(255, 240, 150))

        dr.rectangle([0, H - BOT, W, H], fill=(24, 26, 32))
        dr.text((14, H - BOT + 12), f"t+{rel:6.1f}s of {span:.0f}s   ·   frames from recorded run, {args.fps} fps   ·   success judged by original evaluator only",
                font=f_small, fill=(150, 155, 170))
        fp = tmp / f"f{i:05d}.png"
        canvas.save(fp)
        out_frames.append(fp)

    out = Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    cmd = ["ffmpeg", "-y", "-loglevel", "error", "-framerate", str(args.fps),
           "-i", str(tmp / "f%05d.png"), "-c:v", "libx264", "-pix_fmt", "yuv420p",
           "-crf", "24", str(out)]
    subprocess.run(cmd, check=True)
    shutil.rmtree(tmp)
    meta = {"pair_dir": str(Path(args.pair_dir).resolve()), "tag": args.tag, "method": method,
            "suite": r["suite"], "scene_idx": r["scene_idx"], "success": success,
            "steps_total": r.get("steps_total"), "num_turns": r.get("num_turns"),
            "wall_seconds": r.get("wall_seconds"), "guarded_move": gm,
            "frames_used": len(out_frames), "fps": args.fps,
            "note": "Composed from recorded camera frames and rollout log; simulation was not re-run."}
    out.with_suffix(".json").write_text(json.dumps(meta, indent=1))
    print(json.dumps(meta))

if __name__ == "__main__":
    main()