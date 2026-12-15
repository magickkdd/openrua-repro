#!/usr/bin/env python3
"""Compose a labeled run video from saved camera frames + rollout command timestamps."""
import argparse, json, math, os, shutil, subprocess, sys
from datetime import datetime
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

FONTS = ["/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"]
def font(size):
    for p in FONTS:
        if os.path.exists(p):
            try: return ImageFont.truetype(p, size)
            except Exception: pass
    return ImageFont.load_default()

def parse_ts(s):
    if not s: return None
    try: return datetime.fromisoformat(str(s).replace("Z", "+00:00")).timestamp()
    except Exception: return None

def wrap(text, width):
    out = []
    for raw in str(text).splitlines():
        if len(raw) <= width: out.append(raw)
        else:
            for i in range(0, len(raw), width): out.append(raw[i:i+width])
    return out

def load_commands(trial):
    rp = trial / "rollout.jsonl"
    calls, outs = {}, {}
    if rp.exists():
        for line in rp.read_text(errors="replace").splitlines():
            try: rec = json.loads(line)
            except Exception: continue
            if rec.get("type") != "response_item": continue
            pl = rec.get("payload") or {}
            typ = pl.get("type")
            if typ == "function_call" and pl.get("name") == "exec_command":
                try: args = json.loads(pl.get("arguments") or "{}")
                except Exception: args = {}
                cmd = args.get("cmd") or pl.get("arguments") or ""
                t0 = parse_ts(rec.get("timestamp"))
                if t0 is not None:
                    calls[pl.get("call_id")] = {"t0": t0, "t1": t0, "cmd": str(cmd)}
            elif typ == "function_call_output":
                t1 = parse_ts(rec.get("timestamp"))
                if t1 is not None: outs[pl.get("call_id")] = t1
    cmds = sorted(calls.values(), key=lambda c: c["t0"])
    for cid, c in calls.items():
        if cid in outs and outs[cid] >= c["t0"]: c["t1"] = outs[cid]
    if not cmds:
        op = trial / "ops.jsonl"
        if op.exists():
            for i, line in enumerate(op.read_text(errors="replace").splitlines()):
                if not line.strip(): continue
                o = json.loads(line)
                cmds.append({"t0": float(i), "t1": float(i + 1), "cmd": o.get("command", "")})
    return cmds

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--trial-dir", required=True)
    ap.add_argument("--out", default="")
    ap.add_argument("--fps", type=int, default=8)
    args = ap.parse_args()
    trial = Path(args.trial_dir).resolve()
    out_mp4 = Path(args.out) if args.out else trial / "run_video.mp4"
    result = json.loads((trial / "result.json").read_text())
    prov = json.loads((trial / "provenance.json").read_text()) if (trial / "provenance.json").exists() else {}
    suite = result.get("task_suite", "unknown")
    success = bool(result.get("success"))
    m = result.get("operator_meta", {})
    model = m.get("model") or prov.get("provider", {}).get("model") or "gpt-6-luna"
    provider = m.get("provider") or prov.get("provider", {}).get("provider") or "spacetime"
    effort = m.get("reasoning_effort") or prov.get("provider", {}).get("reasoning_effort") or "medium"
    num_turns = m.get("num_turns", "-"); num_cmds = m.get("num_commands", "-")
    wall = result.get("wall_seconds", 0.0); steps_total = result.get("steps_total", "-")
    sa = result.get("success_at") or {}
    locked_step = sa.get("step", "-") if isinstance(sa, dict) else "-"
    res_label = "SUCCESS" if success else "FAILURE"
    res_color = (110, 235, 150) if success else (255, 120, 110)

    frames = []
    idx = trial / "frames" / "index.jsonl"
    if idx.exists():
        for line in idx.read_text(errors="replace").splitlines():
            if not line.strip(): continue
            rec = json.loads(line)
            if rec.get("t") is not None and rec.get("files"):
                frames.append({"t": float(rec["t"]), "files": rec["files"], "step": rec.get("step")})
    if not frames:
        raise SystemExit("no frames found in " + str(idx))
    cmds = load_commands(trial)
    if not cmds:
        cmds = [{"t0": frames[0]["t"], "t1": frames[-1]["t"], "cmd": "(no saved commands)"}]
    print(f"compose run: {suite} frames={len(frames)} commands={len(cmds)} success={success}")

    W, H = 1500, 640
    BANNER, FOOTER = 64, 38
    CONTENT = H - BANNER - FOOTER
    LEFT = 660
    RIGHT = W - LEFT
    canvas = Image.new("RGB", (W, H), (18, 18, 20))
    dr = ImageDraw.Draw(canvas)
    f_banner = font(24); f_title = font(21); f_body = font(17); f_small = font(14); f_card = font(22); f_card_big = font(40)

    tmp = trial / "run_video_frames_tmp"
    if tmp.exists(): shutil.rmtree(tmp)
    tmp.mkdir(parents=True)

    def draw_base(t, cmd_idx, state, frame_files, rel_s):
        canvas.paste(Image.new("RGB", (W, H), (18, 18, 20)), (0, 0))
        # Left terminal panel
        dr.rectangle([0, BANNER, LEFT, H - FOOTER], fill=(10, 10, 12))
        dr.text((16, BANNER + 10), "$ commands.sh (live run)", font=f_title, fill=(120, 220, 160))
        y = BANNER + 44
        shown = []
        for i in range(max(0, cmd_idx - 2), cmd_idx + 1):
            c = cmds[i]; prefix = "> " if i == cmd_idx else "  "
            col = (255, 220, 120) if i == cmd_idx else (135, 135, 145)
            lines = wrap(c["cmd"], 60)
            if i != cmd_idx: lines = lines[:2]
            for j, ln in enumerate(lines[:14]):
                shown.append((prefix + (ln if j == 0 else "  " + ln), col))
        for txt, col in shown[-22:]:
            dr.text((16, y), txt, font=f_body, fill=col); y += 23
        # Right camera panel
        dr.rectangle([LEFT, BANNER, W, H - FOOTER], fill=(24, 24, 28))
        ag = wr = None
        for name in frame_files:
            p = trial / "frames" / name
            if not p.exists(): continue
            low = name.lower()
            if "agentview" in low: ag = p
            elif "eye_in_hand" in low: wr = p
        if ag is None:
            for name in frame_files:
                p = trial / "frames" / name
                if p.exists(): ag = p; break
        if ag is not None:
            try:
                im = Image.open(ag).convert("RGB").resize((720, 540))
                canvas.paste(im, (LEFT + (RIGHT - 720)//2, BANNER))
            except Exception: pass
        if wr is not None:
            try:
                wim = Image.open(wr).convert("RGB").resize((224, 168))
                x0 = W - 224 - 10; y0 = H - FOOTER - 168 - 10
                dr.rectangle([x0 - 3, y0 - 3, x0 + 227, y0 + 171], outline=(255, 255, 255), width=3)
                canvas.paste(wim, (x0, y0))
                dr.text((x0 + 6, y0 + 4), "wrist", font=f_small, fill=(255, 255, 0))
            except Exception: pass
        # Progress line within terminal panel
        c = cmds[cmd_idx]
        dr.text((16, H - FOOTER - 30), f"op {cmd_idx+1}/{len(cmds)}  {state}  t={rel_s:5.1f}s", font=f_small, fill=(180, 180, 195))
        # Banner
        dr.rectangle([0, 0, W, BANNER], fill=(140, 32, 32))
        banner = f"LIVE RUN RECORDING | {suite} | {model} / {provider} / {effort} | RESULT: {res_label}"
        dr.text((16, 16), banner, font=f_banner, fill=(255, 255, 255))
        # Footer
        dr.rectangle([0, H - FOOTER, W, H], fill=(38, 38, 44))
        left = f"RESULT: {res_label} | {suite} | {model} / {provider} / {effort}"
        right = f"success step {locked_step} | total steps {steps_total} | wall {float(wall):.1f}s | turns {num_turns} | cmds {num_cmds}"
        dr.text((14, H - FOOTER + 10), left, font=f_small, fill=res_color)
        tw = dr.textlength(right, font=f_small)
        dr.text((W - 14 - tw, H - FOOTER + 10), right, font=f_small, fill=(225, 225, 235))

    vin = 0
    for fr in frames:
        t = fr["t"]
        idx_cmd = 0; state = "PENDING"
        for i, c in enumerate(cmds):
            if c["t0"] <= t:
                idx_cmd = i
                if t <= c["t1"]: state = "RUNNING"
                else: state = "DONE"
        rel_s = (t - frames[0]["t"])
        draw_base(t, idx_cmd, state, fr["files"], rel_s)
        canvas.save(tmp / f"frame_{vin:05d}.png"); vin += 1

    # End card: 2 seconds
    end_n = max(1, int(args.fps * 2.0))
    last = frames[-1]
    draw_base(last["t"], len(cmds)-1, "DONE", last["files"], last["t"] - frames[0]["t"])
    overlay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    od.rounded_rectangle([120, 150, W-120, H-130], radius=18, fill=(15, 15, 18, 225), outline=(210, 210, 220, 255), width=2)
    canvas = Image.alpha_composite(canvas.convert("RGBA"), overlay).convert("RGB")
    dr = ImageDraw.Draw(canvas)
    cx = W // 2
    def center_text(text, y, f, fill):
        tw = dr.textlength(text, font=f); dr.text((cx - tw/2, y), text, font=f, fill=fill)
    center_text(suite, 170, f_card_big, (245, 245, 250))
    center_text(f"RESULT: {res_label}", 232, f_card_big, res_color)
    center_text(f"model: {model}  |  provider: {provider}  |  wire_api: responses  |  effort: {effort}", 302, f_card, (225, 225, 235))
    center_text(f"success locked: step {locked_step}  |  total steps: {steps_total}  |  wall: {float(wall):.1f}s", 342, f_card, (225, 225, 235))
    center_text(f"OpenRUA turns: {num_turns}  |  shell commands: {num_cmds}  |  file changes: {m.get('num_file_changes','-')}", 382, f_card, (225, 225, 235))
    center_text(f"source: saved live-run frames ({len(frames)} samples, condensed)", 434, f_small, (175, 175, 190))
    for _ in range(end_n):
        canvas.save(tmp / f"frame_{vin:05d}.png"); vin += 1

    out_mp4.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", str(args.fps), "-i", str(tmp / "frame_%05d.png"),
                    "-c:v", "libx264", "-pix_fmt", "yuv420p", "-movflags", "+faststart", str(out_mp4)], check=True)
    meta = {
        "video_type": "live_run_recording (composed from saved frames + rollout logs; no rerun)",
        "task": suite, "model": model, "provider": provider, "reasoning_effort": effort,
        "result": "success" if success else "failure", "success": success,
        "success_locked_step": locked_step, "steps_total": steps_total, "wall_seconds": wall,
        "OpenRUA_turns": num_turns, "shell_commands": num_cmds,
        "fps": args.fps, "video_frames": vin, "video_seconds": round(vin / args.fps, 3),
        "camera_frames": len(frames), "command_timeline": len(cmds),
        "source_trial": str(trial), "video": str(out_mp4),
    }
    (out_mp4.parent / "run_video_metadata.json").write_text(json.dumps(meta, ensure_ascii=False, indent=2))
    shutil.rmtree(tmp, ignore_errors=True)
    print(json.dumps({"out": str(out_mp4), "video_seconds": meta["video_seconds"], "video_frames": vin}, ensure_ascii=False))

if __name__ == "__main__":
    main()