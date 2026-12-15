#!/usr/bin/env python3
"""Compose a labeled REPLAY demo video: terminal commands (left) + camera frames (right)."""
import argparse, json, math, os, shutil, subprocess, sys, time
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

FONT_CANDIDATES = [
    "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    "/usr/share/fonts/truetype/liberation/LiberationMono-Regular.ttf",
]

def get_font(size):
    for p in FONT_CANDIDATES:
        if os.path.exists(p):
            try:
                return ImageFont.truetype(p, size)
            except Exception:
                pass
    return ImageFont.load_default()

def wrap_lines(text, width):
    out = []
    for raw in text.splitlines():
        if len(raw) <= width:
            out.append(raw)
        else:
            for i in range(0, len(raw), width):
                out.append(raw[i:i+width])
    return out

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--trial-dir", required=True)
    ap.add_argument("--source-trial", default="")
    ap.add_argument("--out", default="")
    ap.add_argument("--speed", type=float, default=4.0)
    ap.add_argument("--fps", type=int, default=8)
    args = ap.parse_args()
    trial = Path(args.trial_dir).resolve()
    out_mp4 = Path(args.out) if args.out else trial / "demo_replay.mp4"
    frames_dir = trial / "frames"
    ops_path = trial / "ops.jsonl"
    index_path = frames_dir / "index.jsonl"

    ops = []
    if ops_path.exists():
        for line in ops_path.read_text().splitlines():
            if line.strip():
                ops.append(json.loads(line))
    frames = []
    if index_path.exists():
        base_t = None
        for line in index_path.read_text().splitlines():
            if not line.strip():
                continue
            rec = json.loads(line)
            if rec.get("t") is None or not rec.get("files"):
                continue
            t = float(rec["t"])
            if base_t is None:
                base_t = t
            frames.append({"t": t, "rel": t - base_t, "files": rec["files"], "step": rec.get("step")})
        for f in frames:
            f["t"] = f["rel"]
    # Align ops times to frames times when both have unix timestamps.
    for i, op in enumerate(ops):
        t0 = op.get("t0")
        t1 = op.get("t1")
        if t0 is None or t1 is None:
            op["rel_t0"] = i * 2.0
            op["rel_t1"] = (i + 1) * 2.0
        else:
            base = frames[0].get("unix_t", None) if False else None
    # index.jsonl t values are unix times; frames list retained original t above after rel patch.
    # Re-read original unix times for alignment.
    frame_unix = []
    if index_path.exists():
        for line in index_path.read_text().splitlines():
            if line.strip():
                rec = json.loads(line)
                if rec.get("t") is not None:
                    frame_unix.append(float(rec["t"]))
    if frame_unix and ops and ops[0].get("t0") is not None:
        base = min(frame_unix[0], ops[0]["t0"])
        for f, fu in zip(frames, frame_unix):
            f["t"] = fu - base
        for op in ops:
            op["rel_t0"] = float(op.get("t0", base)) - base
            op["rel_t1"] = float(op.get("t1", op.get("t0", base))) - base
        end_t = max([f["t"] for f in frames] + [op["rel_t1"] for op in ops])
    else:
        for i, op in enumerate(ops):
            op["rel_t0"] = i * 2.0
            op["rel_t1"] = (i + 1) * 2.0
        for f in frames:
            f["t"] = f.get("step", 0) * 0.5
        end_t = max([f["t"] for f in frames] + [op["rel_t1"] for op in ops] + [1.0])

    result = {}
    rp = trial / "result.json"
    if rp.exists():
        result = json.loads(rp.read_text())
    suite = result.get("task_suite", trial.parent.parent.name if trial.parent.parent else "capbench")
    success = result.get("success")
    src_label = Path(args.source_trial).name if args.source_trial else ""

    W, H, BANNER = 1500, 620, 64
    LEFT = 660
    RIGHT = W - LEFT
    CONTENT = H - BANNER
    canvas = Image.new("RGB", (W, H), (18, 18, 20))
    dr = ImageDraw.Draw(canvas)
    f_banner = get_font(28)
    f_title = get_font(22)
    f_body = get_font(18)
    f_small = get_font(15)

    demo_frames_dir = trial / "demo_frames"
    if demo_frames_dir.exists():
        shutil.rmtree(demo_frames_dir)
    demo_frames_dir.mkdir(parents=True)

    duration = max(end_t, 0.5)
    step = (args.speed / args.fps) if args.speed > 0 else 1.0 / args.fps
    n_video = max(1, int(math.ceil(duration / step)))
    print(f"compose: duration={duration:.2f}s speed={args.speed} fps={args.fps} video_frames={n_video} ops={len(ops)} cam_frames={len(frames)}")

    def load_frame_at(t):
        if not frames:
            return None, None
        chosen = frames[0]
        for f in frames:
            if f["t"] <= t:
                chosen = f
            else:
                break
        ag = wr = None
        for name in chosen["files"]:
            p = frames_dir / name
            if not p.exists():
                continue
            low = name.lower()
            if "agentview" in low:
                ag = p
            elif "eye_in_hand" in low:
                wr = p
        if ag is None:
            for name in chosen["files"]:
                p = frames_dir / name
                if p.exists():
                    ag = p
                    break
        return ag, wr

    for vi in range(n_video):
        t = vi * step
        cur_op_idx = -1
        for i, op in enumerate(ops):
            if op["rel_t0"] <= t:
                cur_op_idx = i
        # Left terminal panel
        dr.rectangle([0, BANNER, LEFT, H], fill=(10, 10, 12))
        dr.text((18, BANNER + 14), "$ REPLAY commands.sh", font=f_title, fill=(120, 220, 160))
        y = BANNER + 52
        shown = []
        for i in range(max(0, cur_op_idx - 2), cur_op_idx + 1):
            cmd = ops[i].get("command", "")
            prefix = "> " if i == cur_op_idx else "  "
            colored = (255, 220, 120) if i == cur_op_idx else (140, 140, 150)
            lines = wrap_lines(cmd, 62)
            if i != cur_op_idx:
                lines = lines[:3]
            for j, ln in enumerate(lines[:14]):
                shown.append((prefix + (ln if j == 0 else "  " + ln), colored))
        max_lines = 21
        for text, color in shown[-max_lines:]:
            dr.text((18, y), text, font=f_body, fill=color)
            y += 25
        if ops:
            op_i = max(cur_op_idx, 0)
            op = ops[op_i]
            status = "RUNNING" if op["rel_t0"] <= t <= op["rel_t1"] else ("DONE" if t > op["rel_t1"] else "PENDING")
            dr.text((18, H - 34), f"op {op_i + 1}/{len(ops)}  {status}  t={t:5.1f}s", font=f_small, fill=(180, 180, 190))
        else:
            dr.text((18, H - 34), "no commands", font=f_small, fill=(180, 180, 190))

        # Right camera panel
        ag_path, wr_path = load_frame_at(t)
        dr.rectangle([LEFT, BANNER, W, H], fill=(24, 24, 28))
        if ag_path is not None:
            try:
                im = Image.open(ag_path).convert("RGB")
                tw = RIGHT
                th = int(im.height * tw / im.width)
                im = im.resize((tw, th))
                canvas.paste(im, (LEFT, BANNER))
            except Exception:
                pass
        else:
            dr.text((LEFT + 30, BANNER + 60), "no camera frames recorded", font=f_title, fill=(200, 200, 200))
        if wr_path is not None:
            try:
                wim = Image.open(wr_path).convert("RGB").resize((232, 174))
                x0 = W - 232 - 12
                y0 = H - 174 - 12
                dr.rectangle([x0 - 3, y0 - 3, x0 + 235, y0 + 177], outline=(255, 255, 255), width=3)
                canvas.paste(wim, (x0, y0))
                dr.text((x0 + 6, y0 + 4), "wrist", font=f_small, fill=(255, 255, 0))
            except Exception:
                pass

        # Banner (always on top)
        dr.rectangle([0, 0, W, BANNER], fill=(140, 32, 32))
        label = f"REPLAY (not live agent run)  |  {suite}  |  success={success}  |  {args.speed:g}x"
        dr.text((18, 16), label, font=f_banner, fill=(255, 255, 255))
        canvas.save(demo_frames_dir / f"frame_{vi:05d}.png")

    out_mp4.parent.mkdir(parents=True, exist_ok=True)
    cmd = [
        "ffmpeg", "-y", "-loglevel", "error", "-framerate", str(args.fps),
        "-i", str(demo_frames_dir / "frame_%05d.png"),
        "-c:v", "libx264", "-pix_fmt", "yuv420p", "-movflags", "+faststart", str(out_mp4),
    ]
    subprocess.run(cmd, check=True)
    meta = {
        "label": "replay",
        "note": "Replay of agent-generated commands.sh; not a live agent run.",
        "source_trial": str(args.source_trial or ""),
        "replay_trial": str(trial),
        "suite": suite,
        "success": success,
        "speed": args.speed,
        "fps": args.fps,
        "duration_replay_seconds": round(duration, 3),
        "video_seconds": round(n_video / args.fps, 3),
        "ops": len(ops),
        "camera_frames": len(frames),
        "video": str(out_mp4),
    }
    (trial / "demo_metadata.json").write_text(json.dumps(meta, ensure_ascii=False, indent=2))
    print(json.dumps({"out": str(out_mp4), "video_seconds": meta["video_seconds"]}, ensure_ascii=False))

if __name__ == "__main__":
    main()