#!/usr/bin/env python3
"""Prepare expanded-eval behavior-review inputs from a run's saved frames/log.

Keyframe timing: the run video is composed from frames/index.jsonl in order at
--fps, so sample i sits at video time i/fps. Command start/end times come from
rollout.jsonl (ops.jsonl t0/t1 are null in these runs); a unix time is mapped to
the last sampled frame at or before it.
"""
from __future__ import annotations
import argparse, bisect, json, math, shutil, subprocess
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent
CATEGORIES = [
    "empty_grasp", "drop_or_slip", "placement_or_insertion_failure",
    "free_arm_irrelevant_motion", "unplanned_handover",
    "collision_or_unintended_contact", "other_visible_failure",
]


def build_decision_log(trial: Path, dest: Path) -> Path:
    src = trial / "decision_log.jsonl"
    out = dest / "decision_log.jsonl"
    if src.exists():
        shutil.copyfile(src, out)
        return out
    rows = []
    roll = trial / "rollout.jsonl"
    if roll.exists():
        for line in roll.read_text(errors="replace").splitlines():
            try: r = json.loads(line)
            except Exception: continue
            ts = r.get("timestamp")
            pl = r.get("payload") or {}
            typ = pl.get("type")
            if typ == "reasoning":
                rows.append({"timestamp": ts, "kind": "reasoning_summary",
                             "text": pl.get("summary") or pl.get("text") or ""})
            elif typ == "function_call":
                rows.append({"timestamp": ts, "kind": "function_call", "name": pl.get("name"),
                             "call_id": pl.get("call_id"), "arguments": pl.get("arguments")})
            elif typ == "function_call_output":
                rows.append({"timestamp": ts, "kind": "function_call_output",
                             "call_id": pl.get("call_id"), "output": pl.get("output")})
    out.write_text("\n".join(json.dumps(x, ensure_ascii=False) for x in rows) + ("\n" if rows else ""))
    return out


def parse_ts(s):
    if not s: return None
    try: return datetime.fromisoformat(str(s).replace("Z", "+00:00")).timestamp()
    except Exception: return None


def load_frame_times(trial: Path):
    ts = []
    for line in (trial / "frames" / "index.jsonl").read_text(errors="replace").splitlines():
        if not line.strip(): continue
        rec = json.loads(line)
        if rec.get("t") is not None and rec.get("files"):
            ts.append(float(rec["t"]))
    if not ts: raise SystemExit("no frame timestamps in " + str(trial / "frames" / "index.jsonl"))
    for a, b in zip(ts, ts[1:]):
        if b < a: raise SystemExit("frames/index.jsonl timestamps not ascending")
    return ts


def load_command_intervals(trial: Path):
    rp = trial / "rollout.jsonl"
    calls, outs = {}, {}
    if not rp.exists(): return []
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
    for cid, c in calls.items():
        if cid in outs and outs[cid] >= c["t0"]: c["t1"] = outs[cid]
    return sorted(calls.values(), key=lambda c: c["t0"])


def norm(s: str) -> str:
    return " ".join(str(s).split())


def make_contact_sheets(dest: Path, frame_rows, row_width: int = 800, row_height: int = 450,
                        cols: int = 4, rows: int = 4):
    from PIL import Image
    sheets = []
    per = cols * rows
    for n in range(0, len(frame_rows), per):
        chunk = frame_rows[n:n+per]
        canvas = Image.new("RGB", (row_width*cols, row_height*rows), (24, 24, 24))
        for j, row in enumerate(chunk):
            ci, ri = j % cols, j // cols
            try:
                im = Image.open(ROOT / row["path"]).convert("RGB")
                im.thumbnail((row_width, row_height))
                x = ci * row_width + (row_width - im.width)//2
                y = ri * row_height + (row_height - im.height)//2
                canvas.paste(im, (x, y))
            except Exception:
                pass
            row["contact_sheet"] = str((dest / "sheets" / f"sheet_{n//per:02d}.png").relative_to(dest.parent.parent))
            row["sheet_slot"] = [ri, ci]
        png = dest / "sheets" / f"sheet_{n//per:02d}.png"
        jpg = dest / "sheets_jpg" / f"sheet_{n//per:02d}.jpg"
        canvas.save(png)
        rgb = canvas.convert("RGB")
        rgb.save(jpg, quality=88)
        small = dest / "sheets_jpg" / f"sheet_{n//per:02d}_small.jpg"
        rgb.resize((1280, int(1280*rows/cols))).save(small, quality=80)
        sheets.append({"sheet": str(png.relative_to(dest.parent.parent)),
                       "frame_ids": [x["frame_id"] for x in chunk]})
    return sheets


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--trial-dir", required=True)
    ap.add_argument("--task", required=True)
    ap.add_argument("--fps", type=float, default=8.0)
    args = ap.parse_args()
    trial = Path(args.trial_dir).resolve()
    task = args.task
    dest = ROOT / "expanded_eval" / "review_inputs" / task
    for sub in ("frames", "sheets", "sheets_jpg"):
        target = dest / sub
        if target.exists(): shutil.rmtree(target)
        target.mkdir(parents=True, exist_ok=True)
    video_src = trial / "run_video.mp4"
    video = dest / "video.mp4"
    shutil.copyfile(video_src, video)
    ops = []
    op_path = trial / "ops.jsonl"
    if op_path.exists():
        for line in op_path.read_text(errors="replace").splitlines():
            try: ops.append(json.loads(line))
            except Exception: pass
    if (trial / "commands.sh").exists():
        shutil.copyfile(trial / "commands.sh", dest / "commands.sh")
    build_decision_log(trial, dest)

    frame_ts = load_frame_times(trial)
    n_samples = len(frame_ts)
    intervals = load_command_intervals(trial)

    op_by_cmd = {}
    for o in ops:
        op_by_cmd.setdefault(norm(o.get("command", "")), []).append(int(o.get("i")))
    matched = []
    for iv in intervals:
        key = norm(iv["cmd"])
        bucket = op_by_cmd.get(key)
        if not bucket:
            continue
        op_i = bucket.pop(0)
        s = bisect.bisect_right(frame_ts, iv["t0"]) - 1
        e = bisect.bisect_left(frame_ts, iv["t1"])
        s = max(0, min(s, n_samples - 1))
        e = max(s, min(e, n_samples - 1))
        matched.append({"op": op_i, "cmd": iv["cmd"], "t0_unix": iv["t0"], "t1_unix": iv["t1"],
                        "start_index": s, "end_index": e,
                        "video_time_start_s": round(s / args.fps, 3),
                        "video_time_end_s": round(e / args.fps, 3)})

    timeline = []
    for o in ops:
        hit = next((m for m in matched if m["op"] == int(o.get("i", -1))), None)
        timeline.append({"op": o.get("i"),
                         "cmd_first_line": str(o.get("command", "")).splitlines()[0][:300] if o.get("command") else "",
                         "cmd": o.get("command"), "output": o.get("output"),
                         "exit_code": o.get("exit_code"),
                         "t0_unix": (hit or {}).get("t0_unix"), "t1_unix": (hit or {}).get("t1_unix"),
                         "video_time_start_s": (hit or {}).get("video_time_start_s"),
                         "video_time_end_s": (hit or {}).get("video_time_end_s"),
                         "wall_seconds": (hit["t1_unix"] - hit["t0_unix"]) if hit else None})
    (dest / "action_timeline.jsonl").write_text("\n".join(json.dumps(o, ensure_ascii=False) for o in timeline) + ("\n" if timeline else ""))

    cfg = trial / "config.yaml"
    result = trial / "result.json"
    task_def = {
        "task_suite": task,
        "task_language": json.loads(result.read_text()).get("task_language") if result.exists() else None,
        "success_criterion": "The task's original _check_success() from its CaP-X/robosuite environment class.",
        "config_sha256_file": str(cfg.relative_to(ROOT)) if cfg.exists() else None,
    }
    (dest / "task_definition.json").write_text(json.dumps(task_def, ensure_ascii=False, indent=2) + "\n")
    (dest / "README.txt").write_text(
        "Inputs for independent behavior review. Frames are extracted at fixed 1-second "
        "intervals plus before/after keyframes for each recorded operation, timed from "
        "rollout.jsonl command timestamps mapped onto the saved frame sequence. "
        "Main-agent self-summary is excluded from decision_log.jsonl and action_timeline.jsonl.\n"
    )

    probe = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0",
                            "-show_entries", "format=duration", "-of", "default=nw=1:nk=1", str(video)],
                           capture_output=True, text=True, check=True)
    duration = float(probe.stdout.strip())
    nb = int(math.ceil(duration * args.fps))
    end_card_frames = int(round(2.0 * args.fps))
    if nb not in (n_samples, n_samples + end_card_frames):
        raise SystemExit("video frames %d != saved samples %d (+%d end card); video/frames out of sync"
                         % (nb, n_samples, end_card_frames))

    fps_interval = max(1, int(round(args.fps)))
    wanted = {}
    for idx in range(n_samples):
        if idx % fps_interval == 0:
            wanted.setdefault(idx, []).append("fixed")
    for m in matched:
        tag = "op%d" % m["op"]
        for k, name in ((m["start_index"] - 1, "before"), (m["start_index"], "before"),
                        (m["end_index"], "after"), (m["end_index"] + 1, "after")):
            k = max(0, min(k, n_samples - 1))
            wanted.setdefault(k, []).append("%s:%s" % (tag, name))

    frame_rows = []
    for idx in sorted(wanted):
        t = idx / args.fps
        frame = dest / "frames" / ("frame_f%04d_v%05.2fs.png" % (idx, t))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-ss", "%.3f" % (t+0.015),
                        "-i", str(video), "-frames:v", "1", str(frame)], check=True)
        frame_rows.append({
            "frame_id": "f%04d" % idx, "video_frame_index": idx, "video_time_s": round(t, 3),
            "wall_time_unix": round(frame_ts[idx], 3), "path": str(frame.relative_to(ROOT)),
            "tags": wanted[idx],
        })
    sheets = make_contact_sheets(dest, frame_rows, cols=4, rows=4)
    manifest = {
        "root": str(ROOT), "task": task, "video": str(video.relative_to(ROOT)),
        "fps": args.fps, "video_frames": nb, "full_video_duration_s": round(duration, 3),
        "fixed_interval_s": 1.0, "saved_samples": n_samples, "end_card_frames": end_card_frames,
        "timing_method": "ops.jsonl t0/t1 are null; command t0/t1 parsed from rollout.jsonl "
                         "response_item timestamps, then mapped to frame index via frames/index.jsonl "
                         "(video sample i == video time i/fps)",
        "extraction_method": "ffmpeg frame extraction from the generated run video; fixed 1s + operation before/after keyframes",
        "actions": timeline, "matched_intervals": matched,
        "frames": frame_rows, "contact_sheets": sheets, "categories": CATEGORIES,
    }
    (dest / "frame_manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n")
    # Compact artifacts for the API prompt (full manifest+logs are too large for one request).
    (dest / "action_timeline_compact.jsonl").write_text("\n".join(json.dumps({
        "op": o.get("op"), "cmd_first_line": o.get("cmd_first_line"),
        "video_time_start_s": o.get("video_time_start_s"), "video_time_end_s": o.get("video_time_end_s"),
        "exit_code": o.get("exit_code"), "wall_seconds": o.get("wall_seconds"),
    }, ensure_ascii=False) for o in timeline) + ("\n" if timeline else ""))
    compact_decision = []
    for line in (dest / "decision_log.jsonl").read_text(errors="replace").splitlines():
        try: r = json.loads(line)
        except Exception: continue
        kind = r.get("kind")
        if kind == "reasoning_summary":
            compact_decision.append({"kind": kind, "timestamp": r.get("timestamp"),
                                     "text": str(r.get("text", ""))[:600]})
        elif kind == "function_call":
            compact_decision.append({"kind": kind, "timestamp": r.get("timestamp"),
                                     "name": r.get("name"), "call_id": r.get("call_id"),
                                     "arguments": str(r.get("arguments", ""))[:400]})
        elif kind == "function_call_output":
            compact_decision.append({"kind": kind, "timestamp": r.get("timestamp"),
                                     "call_id": r.get("call_id"), "output": str(r.get("output", ""))[:250]})
    (dest / "decision_log_compact.jsonl").write_text("\n".join(json.dumps(x, ensure_ascii=False) for x in compact_decision)
                                                     + ("\n" if compact_decision else ""))
    manifest_compact = {
        "task": task, "video": str(video.relative_to(ROOT)), "fps": args.fps,
        "full_video_duration_s": round(duration, 3), "fixed_interval_s": 1.0,
        "categories": CATEGORIES, "contact_sheets": sheets,
        "frames": [{k: r[k] for k in ("frame_id","video_frame_index","video_time_s","path",
                                      "contact_sheet","sheet_slot","tags")} for r in frame_rows],
    }
    (dest / "frame_manifest_compact.json").write_text(json.dumps(manifest_compact, ensure_ascii=False, indent=1) + "\n")
    keyframe_tagged = sum(1 for r in frame_rows if any(t != "fixed" for t in r["tags"]))
    print(json.dumps({"task": task, "video": str(video), "frames": len(frame_rows),
                      "keyframe_rows": keyframe_tagged, "ops_matched": len(matched), "ops_total": len(ops),
                      "manifest": str(dest / "frame_manifest.json"), "duration_s": round(duration, 3)}, ensure_ascii=False))


if __name__ == "__main__":
    main()
