#!/usr/bin/env python3
"""Public ROS client for workspace tools.

One process owns all ROS connections and caches the latest public sensor
state. It uses only the documented machine interfaces: /joint_states,
TF, camera topics, wrench topics, /compute_ik, FollowJointTrajectory,
cartesian twist and GripperCommand. It never reads simulator object
state, contact truth, benchmark success predicates or oracle files.

Exit codes and semantics are policy-free: callers (the agent) choose
targets and thresholds; this client reports measurements and statuses.
"""
from __future__ import annotations

import json
import math
import time
from pathlib import Path

import rclpy
import yaml
from control_msgs.action import FollowJointTrajectory, GripperCommand
from geometry_msgs.msg import TwistStamped
from rclpy.action import ActionClient
from rclpy.duration import Duration
from sensor_msgs.msg import Image, JointState
from tf2_ros import Buffer, TransformListener

TEMPLATE_ROOT = Path(__file__).resolve().parents[2]  # packaged workspace template


def resolve_workspace_root() -> Path:
    """Prefer the seeded trial workspace (the agent's cwd), fall back to template."""
    cwd_manifest = (Path.cwd() / "machine.yaml").resolve()
    template_manifest = (TEMPLATE_ROOT / "machine.yaml").resolve()
    if cwd_manifest.exists():
        return cwd_manifest.parent
    if template_manifest.exists():
        return template_manifest.parent
    raise FileNotFoundError(
        f"machine.yaml not found; tried {cwd_manifest} and {template_manifest}")


def _quat_mult(q, r):
    x1, y1, z1, w1 = q; x2, y2, z2, w2 = r
    return (w1*x2 + x1*w2 + y1*z2 - z1*y2,
            w1*y2 - x1*z2 + y1*w2 + z1*x2,
            w1*z2 + x1*y2 - y1*x2 + z1*w2,
            w1*w2 - x1*x2 - y1*y2 - z1*z2)


def _quat_conj(q):
    return (-q[0], -q[1], -q[2], q[3])


def _rotate(q, v):
    t = (2*(q[1]*v[2]-q[2]*v[1]), 2*(q[2]*v[0]-q[0]*v[2]),
         2*(q[0]*v[1]-q[1]*v[0]))
    return (v[0] + q[3]*t[0] + q[1]*t[2] - q[2]*t[1],
            v[1] + q[3]*t[1] + q[2]*t[0] - q[0]*t[2],
            v[2] + q[3]*t[2] + q[0]*t[1] - q[1]*t[0])


class RobotClient:
    def __init__(self, spin_timeout: float = 0.2):
        self.root = resolve_workspace_root()
        self.manifest = yaml.safe_load((self.root / "machine.yaml").read_text())
        if not rclpy.ok():
            rclpy.init()
        self.node = rclpy.create_node("robot_client")
        self.state = {"joint": None, "wrench": {}, "image": {}}
        self.node.create_subscription(JointState, "/joint_states", self._on_joint, 10)
        for arm in self.manifest.get("actuators", []):
            if arm.get("kind") == "wrench":
                from geometry_msgs.msg import WrenchStamped
                self.node.create_subscription(
                    WrenchStamped, arm["port"],
                    lambda msg, a=arm: self.state["wrench"].__setitem__(a.get("arm"), msg), 10)
        self.tf = Buffer(cache_time=Duration(seconds=10.0), node=self.node)
        self.listener = TransformListener(self.tf, self.node, spin_thread=False)
        self._ik = self.node.create_client(self._ik_type(), self._ik_service())
        self.spin_timeout = spin_timeout

    @staticmethod
    def _ik_type():
        from moveit_msgs.srv import GetPositionIK
        return GetPositionIK

    def _ik_service(self):
        planning = self.manifest.get("planning") or {}
        return planning.get("ik_service", "/compute_ik")

    def manifest_entry(self, kind, arm=None):
        rows = [a for a in self.manifest.get("actuators", []) if a.get("kind") == kind]
        if arm is not None:
            tagged = [a for a in rows if a.get("arm") == arm]
            if tagged:
                return tagged[0]
            # Single-arm machines omit the arm tag; use the untagged entry.
            untagged = [a for a in rows if a.get("arm") is None]
            return untagged[0] if untagged else None
        return rows[0] if rows else None

    def _on_joint(self, msg):
        self.state["joint"] = {
            "name": list(msg.name), "position": list(msg.position),
            "velocity": list(msg.velocity), "effort": list(msg.effort)}

    def spin(self, seconds=None):
        end = time.monotonic() + (self.spin_timeout if seconds is None else seconds)
        while time.monotonic() < end:
            rclpy.spin_once(self.node, timeout_sec=min(0.05, max(0.0, end-time.monotonic())))

    def joint(self, name):
        st = self.state["joint"]
        if st is None or name not in st["name"]:
            return None
        i = st["name"].index(name)
        return {"position": float(st["position"][i]),
                "velocity": float(st["velocity"][i]) if i < len(st["velocity"]) else None,
                "effort": float(st["effort"][i]) if i < len(st["effort"]) else None}

    def joints(self, names):
        return [self.joint(n) for n in names]

    def gripper(self, arm=None):
        entry = self.manifest_entry("gripper", arm)
        if entry is None:
            return {"available": False}
        j = self.joint(entry.get("joint", ""))
        width = None if j is None else j["position"]
        gap = None if width is None or entry.get("unit") == "m" else 2*width
        if width is not None and entry.get("unit") == "m":
            gap = 2*width
        return {"available": True, "port": entry.get("port"),
                "joint": entry.get("joint"), "unit": entry.get("unit", ""),
                "measured_per_finger": width, "gap_m": gap,
                "effort": None if j is None else j["effort"],
                "commanded_open": entry.get("open"), "commanded_closed": entry.get("closed")}

    def wrench(self, arm="default"):
        msg = self.state["wrench"].get(arm)
        if msg is None:
            # Single-arm manifests omit the arm tag; fall back to the
            # untagged/default wrench stream.
            msg = self.state["wrench"].get(None) or self.state["wrench"].get("default")
        if msg is None:
            return None
        return {"force": [float(msg.wrench.force.x), float(msg.wrench.force.y), float(msg.wrench.force.z)],
                "torque": [float(msg.wrench.torque.x), float(msg.wrench.torque.y), float(msg.wrench.torque.z)]}

    def transform(self, target, source):
        try:
            tr = self.tf.lookup_transform(target, source, rclpy.time.Time())
        except Exception:
            return None
        t = tr.transform.translation; q = tr.transform.rotation
        return {"translation": [float(t.x), float(t.y), float(t.z)],
                "rotation": [float(q.x), float(q.y), float(q.z), float(q.w)]}

    def solve_ik(self, target, seeds):
        """Try multiple seed joint states through MoveIt /compute_ik.
        target: {frame_id, position:[x,y,z], orientation:[x,y,z,w], group}
        seeds: list of lists of joint values (arm joints only).
        Automatically retries with the current joint configuration and up to
        4 candidates when the caller omits seeds, then returns the first
        valid solution. The receipt records every attempt and its error code.
        Returns {joints, error_code, attempts:[{seed,error_code}]}.
        """
        traj_entry = self.manifest_entry("joint_trajectory")
        names = list(traj_entry.get("joints", [])) if traj_entry else []
        attempts = []
        # Candidate seeds: caller's seeds first, then current joints, then a
        # small deterministic set spread across the joint limits.
        cand = []
        for s in (seeds or []):
            cand.append((s, "caller"))
        cur = []
        for n in names:
            j = self.joint(n)
            cur.append(None if j is None else float(j["position"]))
        if all(c is not None for c in cur) and len(cur) == len(names):
            cand.append((cur, "current"))
        # machine.yaml limits_rad is one [min,max] pair per joint, e.g.
        # [(-2.9,2.9), (-1.76,1.76), ...]. Parse it into (lo,hi) pairs so the
        # spread seeds are valid; a flat [min,max,min,max,...] list is also
        # accepted. Any parse failure simply means no spread candidates.
        limits = []
        raw = (traj_entry or {}).get("limits_rad") or []
        for it in raw:
            if isinstance(it, (list, tuple)) and len(it) >= 2:
                limits.append((float(it[0]), float(it[1])))
        if not limits and raw:
            flat = [float(x) for x in raw]
            if len(flat) >= 2 * len(names):
                limits = [(flat[2*i], flat[2*i+1]) for i in range(len(names))]
        if len(limits) == len(names) and names:
            for k in range(4):
                frac = (k + 1) / 5.0
                cand.append(([lo + frac * (hi - lo) for lo, hi in limits],
                             f"spread_{k}"))
        req = self._ik_type().Request()
        req.ik_request.group_name = target["group"]
        req.ik_request.ik_link_name = self.manifest.get("frames", {}).get("hand", "")
        # Empty frame_id = planner model frame, matching action/ik_move.py.
        req.ik_request.pose_stamped.header.frame_id = ""
        pos = [float(v) for v in target["position"]]
        q = [float(v) for v in target["orientation"]]
        req.ik_request.pose_stamped.pose.position.x, req.ik_request.pose_stamped.pose.position.y, req.ik_request.pose_stamped.pose.position.z = pos
        req.ik_request.pose_stamped.pose.orientation.x, req.ik_request.pose_stamped.pose.orientation.y, req.ik_request.pose_stamped.pose.orientation.z, req.ik_request.pose_stamped.pose.orientation.w = q
        seen = set()
        for seed, src in cand:
            key = tuple(round(float(x), 6) for x in seed)
            if key in seen:
                continue
            seen.add(key)
            if len(seed) != len(names):
                attempts.append({"source": src, "error_code": -3, "note": "seed length mismatch"})
                continue
            req.ik_request.robot_state.joint_state.name = names
            req.ik_request.robot_state.joint_state.position = [float(x) for x in seed]
            fut = self._ik.call_async(req)
            rclpy.spin_until_future_complete(self.node, fut, timeout_sec=30.0)
            if fut.done() and fut.result() is not None:
                res = fut.result()
                ec = int(res.error_code.val)
                if res.error_code.val == res.error_code.SUCCESS:
                    sol = res.solution.joint_state
                    idx = [sol.name.index(n) for n in names if n in sol.name]
                    if len(idx) != len(names):
                        attempts.append({"source": src, "error_code": -2, "note": "solution name mismatch"})
                        continue
                    attempts.append({"source": src, "error_code": 1})
                    return {"joints": [float(sol.position[i]) for i in idx],
                            "names": names, "error_code": 1, "attempts": attempts}
                attempts.append({"source": src, "error_code": ec})
            else:
                attempts.append({"source": src, "error_code": -1, "note": "service timeout"})
        last = attempts[-1]["error_code"] if attempts else -1
        return {"joints": None, "names": names, "error_code": last, "attempts": attempts}

    def fk_error(self, target, frame_id):
        """Compare the published hand TF with the agent's target pose.
        This is a post-motion check using only public TF. Returns null
        when the requested TF frame is not published.
        target: {position:[x,y,z], orientation:[x,y,z,w]}
        frame_id: hand frame name from machine.yaml (e.g. panda_hand).
        """
        planning = self.manifest.get("planning") or {}
        base = planning.get("planning_frame") or "world"
        tr = self.transform(base, frame_id)
        if tr is None:
            return None
        pos_err = math.dist(tr["translation"], target["position"])
        want_q = target.get("orientation") or target.get("quaternion")
        if want_q is None:
            return None
        qa, qb = tr["rotation"], want_q
        dot = abs(sum(a*b for a, b in zip(qa, qb)))
        rot_err = 2*math.acos(min(1.0, max(-1.0, dot)))
        return {"position_error_m": pos_err, "rotation_error_rad": rot_err,
                "frame": frame_id, "reference_frame": base,
                "planner_link": self.manifest.get("frames", {}).get("hand", "")}

    def send_trajectory(self, positions, seconds, arm=None):
        entry = self.manifest_entry("joint_trajectory", arm)
        if entry is None:
            return {"status": "NO_PORT"}
        names = entry.get("joints", [])
        port = entry["port"]
        client = ActionClient(self.node, FollowJointTrajectory, port)
        if not client.wait_for_server(timeout_sec=10.0):
            return {"status": "NO_SERVER"}
        goal = FollowJointTrajectory.Goal()
        from builtin_interfaces.msg import Duration as RosDuration
        from trajectory_msgs.msg import JointTrajectoryPoint
        goal.trajectory.joint_names = names
        st = self.state.get("joint")
        start = None
        if st is not None and all(n in st["name"] for n in names):
            start = [float(st["position"][st["name"].index(n)]) for n in names]
        if start is None:
            start = [float(v) for v in positions]
        n_pts = max(2, int(seconds / 0.05))
        for i in range(1, n_pts + 1):
            frac = i / n_pts
            pt = JointTrajectoryPoint()
            pt.positions = [start[j] + (float(positions[j]) - start[j]) * frac for j in range(len(names))]
            t = seconds * frac
            pt.time_from_start = RosDuration(sec=int(t), nanosec=int((t % 1) * 1e9))
            goal.trajectory.points.append(pt)
        fut = client.send_goal_async(goal)
        rclpy.spin_until_future_complete(self.node, fut, timeout_sec=10.0)
        handle = fut.result()
        if handle is None or not handle.accepted:
            return {"status": "REJECTED"}
        resf = handle.get_result_async()
        rclpy.spin_until_future_complete(self.node, resf, timeout_sec=120.0)
        res = resf.result()
        return {"status": "DONE" if res.status == 4 else "ABORT",
                "error_code": int(res.result.error_code)}

    def send_twist(self, frame, linear, angular, arm=None):
        entry = self.manifest_entry("cartesian_twist", arm)
        if entry is None:
            return {"status": "NO_PORT"}
        pub = self.node.create_publisher(TwistStamped, entry["port"], 10)
        msg = TwistStamped()
        msg.header.frame_id = frame
        msg.header.stamp = self.node.get_clock().now().to_msg()
        msg.twist.linear.x, msg.twist.linear.y, msg.twist.linear.z = map(float, linear)
        msg.twist.angular.x, msg.twist.angular.y, msg.twist.angular.z = map(float, angular)
        pub.publish(msg)
        return {"status": "SENT"}

    def gripper_command(self, position, effort, arm=None):
        entry = self.manifest_entry("gripper", arm)
        if entry is None:
            return {"status": "NO_PORT"}
        client = ActionClient(self.node, GripperCommand, entry["port"])
        if not client.wait_for_server(timeout_sec=10.0):
            return {"status": "NO_SERVER"}
        goal = GripperCommand.Goal()
        goal.command.position = float(position)
        goal.command.max_effort = float(effort if effort is not None else entry["max_effort"])
        fut = client.send_goal_async(goal)
        rclpy.spin_until_future_complete(self.node, fut, timeout_sec=10.0)
        handle = fut.result()
        if handle is None or not handle.accepted:
            return {"status": "REJECTED"}
        rf = handle.get_result_async()
        rclpy.spin_until_future_complete(self.node, rf, timeout_sec=30.0)
        res = rf.result().result
        self.spin(0.3)
        return {"status": "DONE", "action_position": float(res.position),
                "reached_goal": bool(res.reached_goal), "stalled": bool(res.stalled),
                "measured": self.gripper(arm)}

    def camera_checkpoint(self, name, dest):
        topic = None
        sensors = self.manifest.get("sensors", [])
        for e in sensors:
            if e.get("kind") == "camera" and e.get("name") == name:
                topic = e.get("color")
                break
        if topic is None:
            pattern = next((e for e in sensors if e.get("kind") == "camera_set"), None)
            if pattern and pattern.get("color"):
                topic = pattern["color"].replace("<name>", name)
        if not topic:
            return {"saved": False, "reason": "no camera topic", "topic": topic}
        got = {"msg": None}
        sub = self.node.create_subscription(Image, topic, lambda m: got.__setitem__("msg", m), 1)
        deadline = time.monotonic() + 10.0
        while got["msg"] is None and time.monotonic() < deadline:
            rclpy.spin_once(self.node, timeout_sec=0.1)
        if got["msg"] is None:
            return {"saved": False, "reason": "no frame", "topic": topic}
        try:
            import cv2
            from cv_bridge import CvBridge
            arr = CvBridge().imgmsg_to_cv2(got["msg"], "bgr8")
            Path(dest).parent.mkdir(parents=True, exist_ok=True)
            cv2.imwrite(str(dest), arr)
            return {"saved": True, "path": str(dest), "topic": topic}
        except Exception as exc:
            return {"saved": False, "reason": f"{type(exc).__name__}: {exc}", "topic": topic}

    def close(self):
        self.node.destroy_node()
        rclpy.shutdown()


def skill_runner_required() -> bool:
    """True when this workspace is in skill-runner-only mode."""
    try:
        root = resolve_workspace_root()
    except FileNotFoundError:
        return False
    return (root / "require_skill_runner").exists()
