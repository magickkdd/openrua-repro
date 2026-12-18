#!/usr/bin/env python3
"""RGB-D geometric measurement over the machine's public camera topics.

Turns one color+depth frame into numbers the agent can reason about:
3D centroid, axis-aligned extent, point count, valid-depth ratio, pixel
bbox and a reprojection overlay image. Filters are agent-supplied (ROI,
HSV range, world-z range, optional table-plane removal).

It never reads simulator object state, task truth or success predicates,
and it never decides whether a task succeeded.

Usage:
  python3 tools/perception/rgbd_measure.py <camera> [--name NAME]
      [--roi x0 y0 x1 y1] [--color red|green|blue|yellow|orange|cyan|purple]
      [--hsv-lo H S V --hsv-hi H S V] [--z-range ZMIN ZMAX]
      [--plane-remove-m TOL] [--min-points N]
      [--out overlay.png] [--json result.json] [--timeout S]
  python3 tools/perception/rgbd_measure.py --spec spec.json [--out ...] [--json ...]

spec.json:
{
  "camera": "birdview",
  "min_points": 40,
  "targets": [
    {"name": "red_cube", "color": "red"},
    {"name": "green_cube", "color": "green", "roi": [200, 200, 420, 420]},
    {"name": "nut", "roi": [250, 240, 400, 390],
     "z_range": [0.80, 0.95], "plane_remove_m": 0.01}
  ]
}

Output (stdout, JSON):
  camera, frame, world_frame, image_size, depth_encoding,
  targets[{name, status, reason, n_points, valid_depth_ratio, mask_pixels,
           centroid_world[3], extent_world{min,max,size}, bbox_px,
           centroid_px, plane}],
  pairs[{a, b, delta_world, distance_m, dz_m}]

status is a measurement-quality verdict (ok / uncertain), never a task
verdict.
"""
from __future__ import annotations

import argparse
import json
import os
import sys
import time
from pathlib import Path

import numpy as np
import yaml

NAMED_HSV = {
    "red": [((0, 120, 60), (10, 255, 255)), ((170, 120, 60), (180, 255, 255))],
    "orange": [((10, 100, 60), (22, 255, 255))],
    "yellow": [((22, 90, 60), (35, 255, 255))],
    "green": [((35, 70, 50), (85, 255, 255))],
    "cyan": [((85, 70, 50), (100, 255, 255))],
    "blue": [((100, 70, 50), (130, 255, 255))],
    "purple": [((130, 60, 50), (160, 255, 255))],
}


def disabled(env_name: str) -> bool:
    return os.environ.get(env_name, "1").strip().lower() in ("0", "false", "off", "no")


def workspace_root() -> Path:
    cwd = (Path.cwd() / "machine.yaml").resolve()
    tpl = (Path(__file__).resolve().parents[2] / "machine.yaml").resolve()
    if cwd.exists():
        return cwd.parent
    if tpl.exists():
        return tpl.parent
    raise SystemExit(f"machine.yaml not found; tried {cwd} and {tpl}")


def load_manifest(root: Path) -> dict:
    return yaml.safe_load((root / "machine.yaml").read_text())


def camera_entry(manifest: dict, name: str) -> tuple[dict, str]:
    world = (manifest.get("frames") or {}).get("world")
    if not world:
        raise SystemExit("machine.yaml names no frames.world")
    sensors = manifest.get("sensors", [])
    for e in sensors:
        if e.get("kind") == "camera" and e.get("name") == name:
            return dict(e), world
    pattern = next((e for e in sensors if e.get("kind") == "camera_set"), None)
    if pattern is None:
        names = [e.get("name") for e in sensors if e.get("kind") == "camera"]
        raise SystemExit(f"no camera {name!r} in machine.yaml; cameras: {', '.join(map(str, names))}")
    entry = {k: (v.replace("<name>", name) if isinstance(v, str) else v)
             for k, v in pattern.items()}
    return entry, world


def grab_many(node, wants, timeout: float = 20.0) -> dict:
    got: dict = {}
    subs = []
    for key, topic, typ in wants:
        subs.append(node.create_subscription(
            typ, topic, lambda m, k=key: got.setdefault(k, m), 1))
    end = time.monotonic() + float(timeout)
    while len(got) < len(wants) and time.monotonic() < end:
        rclpy_spin(node, 0.1)
    for s in subs:
        try:
            node.destroy_subscription(s)
        except Exception:
            pass
    missing = [k for k, _, _ in wants if k not in got]
    if missing:
        raise SystemExit(f"no message on {missing} within {timeout:.0f}s")
    return got


def rclpy_spin(node, seconds: float) -> None:
    import rclpy
    rclpy.spin_once(node, timeout_sec=float(seconds))


def depth_array(msg) -> np.ndarray:
    enc = msg.encoding
    if "32F" in enc:
        dtype, itemsize = np.float32, 4
    elif "16U" in enc:
        dtype, itemsize = np.uint16, 2
    else:
        raise SystemExit(f"unsupported depth encoding {enc!r}; use 32FC1 or 16UC1")
    row_elems = msg.step // itemsize
    flat = np.frombuffer(msg.data, dtype=dtype, count=msg.height * row_elems)
    arr = flat.reshape(msg.height, row_elems)[:, :msg.width]
    if itemsize == 2:
        return arr.astype(np.float32) * 0.001
    return arr.astype(np.float32)


def color_bgr(msg) -> np.ndarray:
    from cv_bridge import CvBridge
    return CvBridge().imgmsg_to_cv2(msg, desired_encoding="bgr8")


def tf_matrix(buf, node, target: str, source: str, timeout: float = 10.0) -> np.ndarray:
    import rclpy
    end = time.monotonic() + float(timeout)
    while time.monotonic() < end:
        rclpy_spin(node, 0.1)
        if buf.can_transform(target, source, rclpy.time.Time()):
            break
    else:
        raise SystemExit(f"TF has no transform {source} -> {target} within {timeout:.0f}s")
    t = buf.lookup_transform(target, source, rclpy.time.Time())
    q = t.transform.rotation
    x, y, z, w = q.x, q.y, q.z, q.w
    R = np.array([
        [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
        [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
        [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)],
    ])
    T = np.eye(4)
    T[:3, :3] = R
    T[:3, 3] = [t.transform.translation.x, t.transform.translation.y,
                t.transform.translation.z]
    return T


def hsv_ranges_for(spec: dict):
    rng = spec.get("hsv")
    if rng:
        if isinstance(rng[0], (int, float)):
            return [(tuple(rng[0]), tuple(rng[1]))]
        return [(tuple(lo), tuple(hi)) for lo, hi in rng]
    name = spec.get("color")
    if not name:
        return None
    if name not in NAMED_HSV:
        raise SystemExit(f"unknown color {name!r}; known: {sorted(NAMED_HSV)}")
    return NAMED_HSV[name]


def measure_target(bgr, depth, K, T, spec, min_points: int) -> dict:
    import cv2
    h, w = depth.shape[:2]
    roi = spec.get("roi") or [0, 0, w, h]
    x0, y0, x1, y1 = [int(round(float(v))) for v in roi]
    x0 = max(0, min(w - 1, x0)); x1 = max(x0 + 1, min(w, x1))
    y0 = max(0, min(h - 1, y0)); y1 = max(y0 + 1, min(h, y1))
    sub_c = bgr[y0:y1, x0:x1]
    sub_d = depth[y0:y1, x0:x1]
    valid = np.isfinite(sub_d) & (sub_d > 0)
    roi_px = int(sub_d.size)
    valid_px = int(valid.sum())
    mask = valid.copy()
    ranges = hsv_ranges_for(spec)
    if ranges:
        hsv = cv2.cvtColor(sub_c, cv2.COLOR_BGR2HSV)
        m = np.zeros(sub_d.shape, np.uint8)
        for lo, hi in ranges:
            m |= cv2.inRange(hsv, np.array(lo, np.uint8), np.array(hi, np.uint8))
        mask &= m.astype(bool)
    mask_px = int(mask.sum())
    res = {
        "name": spec.get("name") or spec.get("color") or "target",
        "roi": [x0, y0, x1, y1], "roi_pixels": roi_px,
        "valid_depth_pixels": valid_px,
        "valid_depth_ratio": round(valid_px / roi_px, 4) if roi_px else 0.0,
        "mask_pixels": mask_px, "n_points": 0,
        "status": "uncertain", "reason": None,
    }
    if mask_px == 0:
        res["reason"] = "no_pixels_match_filters"
        return res
    vs, us = np.nonzero(mask)
    z = sub_d[vs, us].astype(np.float64)
    u = (us + x0).astype(np.float64)
    v = (vs + y0).astype(np.float64)
    fx, fy = float(K[0]), float(K[4])
    cx, cy = float(K[2]), float(K[5])
    if fx == 0 or fy == 0:
        res["reason"] = "invalid_camera_intrinsics"
        return res
    pts_c = np.stack([(u - cx) * z / fx, (v - cy) * z / fy, z], axis=1)
    pts_w = pts_c @ T[:3, :3].T + T[:3, 3]

    zr = spec.get("z_range")
    if zr:
        lo_z, hi_z = float(zr[0]), float(zr[1])
        keep = (pts_w[:, 2] >= lo_z) & (pts_w[:, 2] <= hi_z)
        res["z_filter"] = {"range": [lo_z, hi_z], "kept": int(keep.sum()),
                           "dropped": int((~keep).sum())}
        pts_w = pts_w[keep]; u = u[keep]; v = v[keep]
        if len(pts_w) == 0:
            res["reason"] = "no_points_in_z_range"
            return res

    tol = spec.get("plane_remove_m")
    if tol:
        k = max(3, int(0.25 * len(pts_w)))
        idx = np.argsort(pts_w[:, 2])[:k]
        A = np.column_stack([pts_w[idx, 0], pts_w[idx, 1], np.ones(k)])
        coef, *_ = np.linalg.lstsq(A, pts_w[idx, 2], rcond=None)
        resid = pts_w[:, 2] - (coef[0] * pts_w[:, 0] + coef[1] * pts_w[:, 1] + coef[2])
        keep = resid > float(tol)
        res["plane"] = {"coef": [round(float(c), 6) for c in coef],
                        "tolerance_m": float(tol),
                        "kept": int(keep.sum()), "removed": int((~keep).sum())}
        pts_w = pts_w[keep]; u = u[keep]; v = v[keep]

    n = int(len(pts_w))
    res["n_points"] = n
    if n == 0:
        res["reason"] = "no_points_after_plane_removal"
        return res
    c = pts_w.mean(axis=0)
    lo = pts_w.min(axis=0)
    hi = pts_w.max(axis=0)
    res["centroid_world"] = [round(float(x), 5) for x in c]
    res["extent_world"] = {"min": [round(float(x), 5) for x in lo],
                           "max": [round(float(x), 5) for x in hi],
                           "size": [round(float(x), 5) for x in (hi - lo)]}
    res["bbox_px"] = [int(u.min()), int(v.min()), int(u.max()), int(v.max())]
    res["centroid_px"] = [round(float(u.mean()), 1), round(float(v.mean()), 1)]
    res["status"] = "ok"
    if res["valid_depth_ratio"] < float(spec.get("min_valid_ratio", 0.2)):
        res["status"] = "uncertain"
        res["reason"] = "low_valid_depth_ratio"
    if n < int(min_points):
        res["status"] = "uncertain"
        res["reason"] = f"too_few_points (<{min_points})"
    return res


def draw_overlay(bgr, results):
    import cv2
    ov = bgr.copy()
    palette = [(0, 0, 255), (0, 200, 0), (255, 0, 0), (0, 200, 255),
               (255, 0, 255), (255, 200, 0), (128, 0, 128)]
    for i, r in enumerate(results):
        if r.get("status") not in ("ok", "uncertain") or "bbox_px" not in r:
            continue
        col = palette[i % len(palette)]
        x0, y0, x1, y1 = r["bbox_px"]
        cv2.rectangle(ov, (x0, y0), (x1, y1), col, 2)
        if "centroid_px" in r:
            cu, cv_ = int(r["centroid_px"][0]), int(r["centroid_px"][1])
            cv2.drawMarker(ov, (cu, cv_), col, cv2.MARKER_CROSS, 14, 2)
        c = r.get("centroid_world")
        label = r["name"] + (" " + "/".join(f"{v:.3f}" for v in c) if c else " " + str(r.get("reason")))
        cv2.putText(ov, label, (max(2, x0), max(14, y0 - 6)),
                    cv2.FONT_HERSHEY_SIMPLEX, 0.45, col, 1, cv2.LINE_AA)
    return ov


def measure_spec(node, buf, root: Path, spec: dict, timeout: float = 20.0):
    from sensor_msgs.msg import CameraInfo, Image
    manifest = load_manifest(root)
    cam = spec.get("camera")
    if not cam:
        raise SystemExit("spec needs a 'camera' name from machine.yaml")
    entry, world = camera_entry(manifest, cam)
    if entry.get("depth_aligned") is False:
        raise SystemExit(f"camera {cam}: depth is not aligned to color")
    got = grab_many(node, [
        ("color", entry["color"], Image),
        ("depth", entry["depth"], Image),
        ("info", entry["info"], CameraInfo),
    ], timeout)
    bgr = color_bgr(got["color"])
    depth = depth_array(got["depth"])
    info = got["info"]
    if depth.shape[:2] != bgr.shape[:2]:
        raise SystemExit(f"depth {depth.shape[:2]} != color {bgr.shape[:2]}")
    K = list(info.k)
    T = tf_matrix(buf, node, world, info.header.frame_id, timeout=10.0)
    min_points = int(spec.get("min_points", 40))
    targets = spec.get("targets") or [{k: v for k, v in spec.items()
                                       if k not in ("camera", "targets", "min_points")}]
    results = [measure_target(bgr, depth, K, T, t, min_points) for t in targets]
    pairs = []
    ok = {r["name"]: r for r in results if r.get("centroid_world")}
    names = list(ok)
    for i in range(len(names)):
        for j in range(i + 1, len(names)):
            a, b = names[i], names[j]
            d = np.array(ok[b]["centroid_world"]) - np.array(ok[a]["centroid_world"])
            pairs.append({"a": a, "b": b,
                          "delta_world": [round(float(x), 5) for x in d],
                          "distance_m": round(float(np.linalg.norm(d)), 5),
                          "dz_m": round(float(d[2]), 5)})
    out = {"camera": cam, "frame": info.header.frame_id, "world_frame": world,
           "image_size": [int(bgr.shape[1]), int(bgr.shape[0])],
           "depth_encoding": got["depth"].encoding,
           "targets": results, "pairs": pairs}
    return out, draw_overlay(bgr, results)


def spec_from_args(args) -> dict:
    if args.spec:
        return json.loads(Path(args.spec).read_text())
    spec = {"camera": args.camera}
    if args.name:
        spec["name"] = args.name
    if args.roi:
        spec["roi"] = list(args.roi)
    if args.color:
        spec["color"] = args.color
    if args.hsv_lo and args.hsv_hi:
        spec["hsv"] = [list(args.hsv_lo), list(args.hsv_hi)]
    if args.z_range:
        spec["z_range"] = list(args.z_range)
    if args.plane_remove_m is not None:
        spec["plane_remove_m"] = float(args.plane_remove_m)
    if args.min_points is not None:
        spec["min_points"] = int(args.min_points)
    return spec


def main() -> None:
    if (workspace_root() / "require_skill_runner").exists():
        raise SystemExit('{"status":"BLOCKED","reason":"skill_runner required"}')
    if disabled("OPENRUA_P3"):
        print(json.dumps({"status": "DISABLED", "tool": "rgbd_measure"}))
        return
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("camera", nargs="?", help="camera name from machine.yaml")
    ap.add_argument("--spec", help="JSON spec with one or more targets")
    ap.add_argument("--name", help="target name for single-target mode")
    ap.add_argument("--roi", nargs=4, type=int, metavar=("X0", "Y0", "X1", "Y1"))
    ap.add_argument("--color", help=f"named color: {', '.join(sorted(NAMED_HSV))}")
    ap.add_argument("--hsv-lo", nargs=3, type=int, metavar=("H", "S", "V"))
    ap.add_argument("--hsv-hi", nargs=3, type=int, metavar=("H", "S", "V"))
    ap.add_argument("--z-range", nargs=2, type=float, metavar=("ZMIN", "ZMAX"))
    ap.add_argument("--plane-remove-m", type=float, default=None)
    ap.add_argument("--min-points", type=int, default=None)
    ap.add_argument("--out", help="write the reprojection overlay PNG here")
    ap.add_argument("--json", dest="json_out", help="write the measurement JSON here")
    ap.add_argument("--timeout", type=float, default=20.0)
    args = ap.parse_args()
    if not args.spec and not args.camera:
        raise SystemExit("give a camera name or --spec")

    import rclpy
    from tf2_ros import Buffer, TransformListener
    root = workspace_root()
    spec = spec_from_args(args)
    if not rclpy.ok():
        rclpy.init()
    node = rclpy.create_node("rgbd_measure")
    buf = Buffer(cache_time=rclpy.duration.Duration(seconds=10.0), node=node)
    TransformListener(buf, node, spin_thread=False)
    try:
        result, overlay = measure_spec(node, buf, root, spec, args.timeout)
    finally:
        node.destroy_node()
        rclpy.shutdown()

    import cv2
    if args.out:
        Path(args.out).parent.mkdir(parents=True, exist_ok=True)
        cv2.imwrite(str(args.out), overlay)
        result["overlay"] = str(Path(args.out).resolve())
    if args.json_out:
        Path(args.json_out).parent.mkdir(parents=True, exist_ok=True)
        Path(args.json_out).write_text(json.dumps(result, indent=1, ensure_ascii=False))
    print(json.dumps(result, ensure_ascii=False))


if __name__ == "__main__":
    main()