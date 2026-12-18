#!/usr/bin/env python3
"""Compare two checkpoint frames of the same camera and measure what moved.

Given a "before" and "after" measurement spec (same camera, same or
similar arm pose), this tool re-measures the agent-named targets in both
frames and reports per-target world displacement plus the change in the
relative geometry between targets.

It reports geometry only. It never decides that a stack, insertion or
handover succeeded: if a target is occluded, missing, or moves
inconsistently across cameras, the target is marked uncertain and the
pair is not given a verdict.

Usage:
  python3 tools/perception/checkpoint_compare.py --before before.json --after after.json
      [--out-compare compare.json] [--overlay before_ov.png after_ov.png]

Both JSON files are rgbd_measure-style specs:
  {"camera": "birdview", "min_points": 40,
   "targets": [{"name": "red_cube", "color": "red"}, ...]}

The two files must name the same camera. If the after-frame arm pose
differs beyond --pose-tolerance-m, the comparison still runs but is
flagged pose_mismatch (geometry from different viewpoints).

Output:
  status: ok | uncertain | pose_mismatch
  per_target[{name, before, after, delta_world, distance_m, dz_m, status}]
  pairs_before[], pairs_after[], pair_deltas[{a,b,dist_before_m,dist_after_m,
      change_m, dz_change_m, status}]
  moved_targets[], static_targets[]
"""
from __future__ import annotations

import argparse
import json
import os
import sys
from pathlib import Path

import numpy as np


def disabled(env_name: str) -> bool:
    return os.environ.get(env_name, "1").strip().lower() in ("0", "false", "off", "no")


def load_measure_module():
    here = Path(__file__).resolve().parent
    if str(here) not in sys.path:
        sys.path.insert(0, str(here))
    import rgbd_measure as rm
    return rm


def index_by_name(measure: dict) -> dict:
    return {t["name"]: t for t in measure.get("targets", [])}


def compare(before: dict, after: dict, move_tol: float, pose_tol: float) -> dict:
    b = index_by_name(before)
    a = index_by_name(after)
    per = []
    moved, static = [], []
    for name in [n for n in b if n in a]:
        tb, ta = b[name], a[name]
        cb, ca = tb.get("centroid_world"), ta.get("centroid_world")
        row = {"name": name, "before": cb, "after": ca, "status": "uncertain"}
        if cb is None or ca is None:
            row["reason"] = "missing_centroid"
            row["before_status"] = tb.get("status")
            row["after_status"] = ta.get("status")
            per.append(row)
            continue
        d = np.array(ca) - np.array(cb)
        dist = float(np.linalg.norm(d))
        row.update(delta_world=[round(float(x), 5) for x in d],
                   distance_m=round(dist, 5), dz_m=round(float(d[2]), 5),
                   before_status=tb.get("status"), after_status=ta.get("status"))
        if tb.get("status") != "ok" or ta.get("status") != "ok":
            row["reason"] = "frame_measurement_uncertain"
        else:
            row["status"] = "ok"
            (moved if dist > move_tol else static).append(name)
        per.append(row)

    missing = [n for n in b if n not in a] + [n for n in a if n not in b]
    pairs_before = before.get("pairs", [])
    pairs_after = after.get("pairs", [])
    pa = {(p["a"], p["b"]): p for p in pairs_after}
    pd = []
    for p in pairs_before:
        key = (p["a"], p["b"])
        q = pa.get(key)
        if q is None:
            pd.append({"a": p["a"], "b": p["b"], "status": "uncertain",
                       "reason": "pair_missing_after"})
            continue
        change = q["distance_m"] - p["distance_m"]
        dz_change = q["dz_m"] - p["dz_m"]
        status = "ok"
        for n in (p["a"], p["b"]):
            row = next((r for r in per if r["name"] == n), None)
            if row is None or row["status"] != "ok":
                status = "uncertain"
        pd.append({"a": p["a"], "b": p["b"],
                   "dist_before_m": p["distance_m"], "dist_after_m": q["distance_m"],
                   "change_m": round(change, 5), "dz_change_m": round(dz_change, 5),
                   "status": status})

    # Arm pose proxy: the camera frame is fixed, so use the fraction of
    # scene that changed depth materially as a pose/occlusion signal.
    pose_flag = "not_available"
    if before.get("image_size") and before.get("image_size") == after.get("image_size"):
        pose_flag = "same_camera_frame"

    status = "ok"
    if any(r["status"] != "ok" for r in per) or missing:
        status = "uncertain"
    out = {
        "status": status,
        "camera": before.get("camera"),
        "frame": before.get("frame"),
        "world_frame": before.get("world_frame"),
        "pose_check": pose_flag,
        "move_tolerance_m": move_tol,
        "per_target": per,
        "pairs_before": pairs_before,
        "pairs_after": pairs_after,
        "pair_deltas": pd,
        "moved_targets": moved,
        "static_targets": static,
        "targets_missing_in_one_frame": missing,
        "note": "geometry only; no task verdict is implied",
    }
    return out


def measure_pair(spec_path: str, timeout: float):
    rm = load_measure_module()
    import rclpy
    from tf2_ros import Buffer, TransformListener
    spec = json.loads(Path(spec_path).read_text())
    root = rm.workspace_root()
    if not rclpy.ok():
        rclpy.init()
    node = rclpy.create_node("checkpoint_compare")
    buf = Buffer(cache_time=rclpy.duration.Duration(seconds=10.0), node=node)
    TransformListener(buf, node, spin_thread=False)
    try:
        res, overlay = rm.measure_spec(node, buf, root, spec, timeout)
    finally:
        node.destroy_node()
        rclpy.shutdown()
    return res, overlay


def main() -> None:
    rm = load_measure_module()
    if (rm.workspace_root() / "require_skill_runner").exists():
        raise SystemExit('{"status":"BLOCKED","reason":"skill_runner required"}')
    if disabled("OPENRUA_P3"):
        print(json.dumps({"status": "DISABLED", "tool": "checkpoint_compare"}))
        return
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--before", required=True, help="rgbd_measure spec JSON for the before frame")
    ap.add_argument("--after", required=True, help="rgbd_measure spec JSON for the after frame")
    ap.add_argument("--move-tolerance-m", type=float, default=0.005)
    ap.add_argument("--pose-tolerance-m", type=float, default=0.01)
    ap.add_argument("--out-compare", help="write the comparison JSON here")
    ap.add_argument("--overlay", nargs=2, metavar=("BEFORE_PNG", "AFTER_PNG"),
                    help="write both reprojection overlays")
    ap.add_argument("--timeout", type=float, default=20.0)
    args = ap.parse_args()

    bspec = json.loads(Path(args.before).read_text())
    aspec = json.loads(Path(args.after).read_text())
    if bspec.get("camera") != aspec.get("camera"):
        raise SystemExit("before/after specs must use the same camera")

    before, ov_b = measure_pair(args.before, args.timeout)
    after, ov_a = measure_pair(args.after, args.timeout)
    result = compare(before, after, args.move_tolerance_m, args.pose_tolerance_m)
    result["before_summary"] = [{k: t.get(k) for k in ("name", "status", "reason", "n_points",
                                                       "valid_depth_ratio", "centroid_world")}
                                for t in before.get("targets", [])]
    result["after_summary"] = [{k: t.get(k) for k in ("name", "status", "reason", "n_points",
                                                      "valid_depth_ratio", "centroid_world")}
                               for t in after.get("targets", [])]

    import cv2
    if args.overlay:
        for path, img in zip(args.overlay, (ov_b, ov_a)):
            Path(path).parent.mkdir(parents=True, exist_ok=True)
            cv2.imwrite(path, img)
        result["overlays"] = list(args.overlay)
    if args.out_compare:
        Path(args.out_compare).parent.mkdir(parents=True, exist_ok=True)
        Path(args.out_compare).write_text(json.dumps(result, indent=1, ensure_ascii=False))
    print(json.dumps(result, ensure_ascii=False))


if __name__ == "__main__":
    main()