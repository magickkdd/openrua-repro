#!/usr/bin/env python3
"""Native (no-Docker) runner reproducing OpenRUA zero-abstraction workspace-as-harness
on CaP-Bench Lift / Stack / Nut with Codex CLI + spacetime Responses provider."""

from __future__ import annotations

import argparse
import base64
import copy
import hashlib
import json
import os
import re
import select
import shlex
import shutil
import signal
import subprocess
import sys
import tempfile
import time
from datetime import datetime, timezone
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent
NATIVE = ROOT / "native_openrua"
CAPX = ROOT / "sources" / "cap-x"
MOVEIT = ROOT / "moveit_extract" / "opt" / "ros" / "humble"
BRIDGE_PY = "/home/czx/venvs/openrua-bridge/bin/python"
HOST_PY = "/home/czx/venvs/spar-l0/bin/python"

PROVIDER = {
    "provider": "spacetime",
    "base_url": "https://spacetimeai.cc/v1",
    "wire_api": "responses",
    "model": "gpt-6-luna",
    "reasoning_effort": "medium",
    "api_key_env": "SPACETIME_API_KEY",
    "web_search": False,
    "account_connectors": False,
}

def codex_config(provider: dict | None = None) -> str:
    p = provider or PROVIDER
    return (
        f"model = \"{p['model']}\"\n"
        f"model_reasoning_effort = \"{p['reasoning_effort']}\"\n"
        f"model_provider = \"{p['provider']}\"\n\n"
        f"[model_providers.{p['provider']}]\n"
        f"name = \"{p['provider']}\"\n"
        f"base_url = \"{p['base_url']}\"\n"
        f"wire_api = \"{p['wire_api']}\"\n"
        f"env_key = \"{p['api_key_env']}\"\n\n"
        f"[profiles.{p['provider']}]\n"
        f"model = \"{p['model']}\"\n"
        f"model_provider = \"{p['provider']}\"\n"
        f"model_reasoning_effort = \"{p['reasoning_effort']}\"\n\n"
    )


def now_iso() -> str:
    return datetime.now(timezone.utc).astimezone().isoformat(timespec="seconds")


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def sha256_text(text: str) -> str:
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


def sourced_ros_env() -> dict:
    out = subprocess.check_output(
        ["bash", "-c", "source /opt/ros/humble/setup.bash && env -0"]
    )
    env = {}
    for item in out.decode("utf-8", "replace").split("\0"):
        if "=" in item:
            k, v = item.split("=", 1)
            env[k] = v
    return env


def make_envs(domain: int, codex_home: Path | None = None,
              visualize: bool = False) -> tuple[dict, dict]:
    base = sourced_ros_env()
    base["ROS_DOMAIN_ID"] = str(domain)
    base["ROS_LOCALHOST_ONLY"] = "1"

    bridge_env = dict(base)
    bridge_env["AMENT_PREFIX_PATH"] = f"{MOVEIT}:{base.get('AMENT_PREFIX_PATH', '')}".strip(":")
    bridge_env["PYTHONPATH"] = f"{NATIVE}:{CAPX}:{base.get('PYTHONPATH', '')}".strip(":")
    if visualize:
        bridge_env.pop("PYOPENGL_PLATFORM", None)
        bridge_env["MUJOCO_GL"] = "glfw"
        if os.environ.get("DISPLAY"):
            bridge_env["DISPLAY"] = os.environ["DISPLAY"]
    else:
        bridge_env["MUJOCO_GL"] = "egl"
        bridge_env["PYOPENGL_PLATFORM"] = "egl"

    agent_env = dict(base)
    if codex_home is not None:
        agent_env["CODEX_HOME"] = str(codex_home)
        agent_env["SPACETIME_API_KEY"] = os.environ["SPACETIME_API_KEY"].rstrip("\r\n")
    return bridge_env, agent_env


def compose_config(suite: str) -> dict:
    if str(NATIVE) not in sys.path:
        sys.path.insert(0, str(NATIVE))
    from openrua import config as oconfig

    base = oconfig.compose("panda", "robosuite", "capbench").cfg
    cfg = oconfig.apply_suite_overrides(copy.deepcopy(base), suite)
    cfg = oconfig.normalize_arms(cfg)
    return cfg


def seed_workspace(cfg: dict, dest: Path) -> str:
    if str(NATIVE) not in sys.path:
        sys.path.insert(0, str(NATIVE))
    from openrua.sandbox import workspace

    shutil.rmtree(dest, ignore_errors=True)
    workspace.seed(cfg, dest)
    return workspace.template_hash(cfg)


def prompt_for(task: str) -> str:
    if str(NATIVE) not in sys.path:
        sys.path.insert(0, str(NATIVE))
    from openrua.agents import prompts

    return prompts.PROMPT.format(task=task)


def rpc(proc, req: dict, timeout: float = 180.0) -> dict:
    proc.stdin.write(json.dumps(req) + "\n")
    proc.stdin.flush()
    deadline = time.time() + timeout
    while True:
        remaining = deadline - time.time()
        if remaining <= 0:
            raise TimeoutError(f"rpc timeout: {req}")
        ready, _, _ = select.select([proc.stdout], [], [], remaining)
        if not ready:
            raise TimeoutError(f"rpc timeout: {req}")
        line = proc.stdout.readline()
        if not line:
            raise EOFError("bridge stdout closed")
        rec = json.loads(line)
        if "id" in rec and rec.get("id") != req.get("id"):
            continue
        return rec


def wait_robot_ready(proc, log_path: Path, timeout: float = 240.0) -> None:
    deadline = time.time() + timeout
    while time.time() < deadline:
        if proc.poll() is not None:
            raise RuntimeError(f"bridge exited rc={proc.returncode}")
        try:
            if "robot ready" in log_path.read_text(errors="replace"):
                return
        except OSError:
            pass
        time.sleep(1.0)
    raise TimeoutError(f"bridge not ready within {timeout}s")


def start_bridge(suite: str, cfg_path: Path, trial_dir: Path, domain: int, env: dict,
                 record: bool = True, record_every: int = 4, timeout: float = 240.0,
                 visualize: bool = False):
    log_path = trial_dir / "bridge.log"
    log_f = open(log_path, "w")
    cmd = [
        BRIDGE_PY, "-m", "openrua.robot.sim.bridge.main",
        "--config", str(cfg_path),
        "--task-suite", suite,
        "--task-id", "0",
        "--moveit-log", str(trial_dir / "moveit.log"),
    ]
    if visualize:
        cmd.append("--visualize")
    if record:
        cmd += [
            "--record", str(trial_dir / "frames"),
            "--record-cameras", "agentview,robot0_eye_in_hand",
            "--record-every", str(record_every),
        ]
    proc = subprocess.Popen(
        cmd, env=env, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
        stderr=log_f, text=True, bufsize=1, start_new_session=True, cwd=str(CAPX),
    )
    t0 = time.time()
    try:
        wait_robot_ready(proc, log_path, timeout)
    except Exception:
        tail = log_path.read_text(errors="replace")[-5000:]
        moveit_tail = (trial_dir / "moveit.log").read_text(errors="replace")[-3000:] if (trial_dir / "moveit.log").exists() else ""
        print("--- bridge.log tail ---\n" + tail, file=sys.stderr)
        print("--- moveit.log tail ---\n" + moveit_tail, file=sys.stderr)
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except Exception:
            pass
        log_f.close()
        raise
    return proc, log_f, time.time() - t0

def stop_bridge(proc, log_f, timeout: float = 30.0) -> None:
    try:
        if proc.poll() is None:
            try:
                rpc(proc, {"id": 999, "cmd": "shutdown"}, timeout=timeout)
            except Exception:
                pass
        try:
            proc.stdin.close()
        except Exception:
            pass
        try:
            proc.wait(timeout=20)
        except Exception:
            try:
                os.killpg(proc.pid, signal.SIGTERM)
            except Exception:
                pass
            try:
                proc.wait(timeout=10)
            except Exception:
                try:
                    os.killpg(proc.pid, signal.SIGKILL)
                except Exception:
                    pass
                try:
                    proc.wait(timeout=5)
                except Exception:
                    pass
    finally:
        try:
            log_f.close()
        except Exception:
            pass


def run_cmd(cmd, env, timeout=60.0):
    try:
        p = subprocess.run(cmd, env=env, capture_output=True, text=True, timeout=timeout)
        return p.returncode, p.stdout, p.stderr
    except subprocess.TimeoutExpired as e:
        return 124, (e.stdout or ""), (e.stderr or "") + f"\n[TIMEOUT after {timeout}s]"


def run_preflight(proc, cfg: dict, suite: str, trial_dir: Path, env: dict, seed: int) -> dict:
    out = []
    out.append(f"=== PREFLIGHT {now_iso()} suite={suite} seed={seed} ===")
    info = rpc(proc, {"id": 1, "cmd": "task_info"})
    expected_lang = cfg["task"]["task_language"][suite.replace("capbench_", "")]
    out.append(f"task_info: {json.dumps(info, ensure_ascii=False)}")
    if not info.get("ok") or info.get("language") != expected_lang:
        raise RuntimeError(f"task_info mismatch: {info}")

    machine = cfg.get("machine", {})
    arms = machine.get("arms") or [{}]
    ports = [machine.get("ports") or {}] + [a.get("ports") or {} for a in arms]
    planning = machine.get("planning") or {}
    cameras = (machine.get("cameras") or {}).get("record") or ["agentview"]

    required_nodes = ["/robot_bridge"]
    if planning.get("moveit"):
        required_nodes.extend(["/move_group", "/robot_state_publisher"])
    required_topics = ["/joint_states", "/clock"]
    for cam in cameras:
        required_topics.extend([f"/{cam}/color/image_raw", f"/{cam}/depth/image_raw"])
    required_actions = [planning["move_action"]] if planning.get("move_action") else []
    required_services = [planning["ik_service"]] if planning.get("ik_service") else []
    for port in ports:
        if port.get("twist"):
            required_topics.append(port["twist"])
        if port.get("wrench"):
            required_topics.append(port["wrench"])
        if port.get("trajectory"):
            required_actions.append(port["trajectory"])
        if port.get("gripper") and (len(arms) > 1 or machine.get("ports", {}).get("gripper")):
            required_actions.append(port["gripper"])
    required_topics = list(dict.fromkeys(required_topics))
    required_actions = list(dict.fromkeys(required_actions))
    required_services = list(dict.fromkeys(required_services))
    camera_probe_topic = f"/{cameras[0]}/color/image_raw"

    checks = {
        "nodes": (["ros2", "node", "list", "--no-daemon"], required_nodes),
        "topics": (["ros2", "topic", "list", "--no-daemon"], required_topics),
        "actions": (["ros2", "action", "list"], required_actions),
        "services": (["ros2", "service", "list", "--no-daemon"], required_services),
    }
    results = {}
    for name, (cmd, required) in checks.items():
        deadline = time.time() + 25.0
        while True:
            rc, so, se = run_cmd(cmd, env, timeout=60)
            items = {line.strip() for line in so.splitlines() if line.strip()}
            missing = [x for x in required if x not in items]
            if rc == 0 and not missing:
                break
            if time.time() >= deadline:
                break
            time.sleep(1.0)
        results[name] = {"rc": rc, "missing": missing, "count": len(items)}
        out.append(f"--- {name} (rc={rc}, count={len(items)}, missing={missing}) ---")
        out.append(so.strip())
        if se.strip():
            out.append("STDERR: " + se.strip()[-2000:])
        if rc != 0 or missing:
            (trial_dir / "preflight.log").write_text("\n".join(out) + "\n")
            raise RuntimeError(f"preflight {name} failed: missing={missing} rc={rc}")

    for label, cmd in [
        ("joint_states_probe", ["ros2", "topic", "echo", "--once", "--no-daemon", "--field", "position", "/joint_states"]),
        ("camera_probe", ["ros2", "topic", "echo", "--once", "--no-daemon", "--field", "width", camera_probe_topic]),
    ]:
        ok = False
        for _ in range(3):
            rc, so, se = run_cmd(cmd, env, timeout=45)
            if rc == 0 and so.strip():
                ok = True
                break
            time.sleep(1.0)
        out.append(f"--- {label} (rc={rc}) ---")
        out.append(so.strip()[:3000])
        if se.strip():
            out.append("STDERR: " + se.strip()[-2000:])
        results[label] = {"rc": rc}
        if not ok:
            (trial_dir / "preflight.log").write_text("\n".join(out) + "\n")
            raise RuntimeError(f"preflight {label} failed rc={rc}")

    reset = rpc(proc, {"id": 2, "cmd": "reset", "init_state_id": seed}, timeout=180)
    out.append(f"reset: {json.dumps(reset)}")
    if not reset.get("ok"):
        (trial_dir / "preflight.log").write_text("\n".join(out) + "\n")
        raise RuntimeError(f"reset failed: {reset}")
    steps = rpc(proc, {"id": 3, "cmd": "steps"})
    out.append(f"steps_after_reset: {json.dumps(steps)}")
    out.append("PREFLIGHT_PASS")
    (trial_dir / "preflight.log").write_text("\n".join(out) + "\n")
    return {"task_info": info, "checks": results, "reset": reset, "steps_after_reset": steps}


def _unwrap(command: str) -> str:
    try:
        words = shlex.split(command)
    except ValueError:
        return command
    if len(words) == 3 and words[0].rsplit("/", 1)[-1] == "bash" and words[1] == "-lc":
        return words[2]
    return command


def parse_transcript(transcript: Path) -> dict:
    commands, messages, file_changes = [], [], []
    turn_completed = 0
    usage = {}
    if not transcript.exists():
        return {"commands": commands, "messages": messages, "file_changes": file_changes,
                "turn_completed": 0, "usage": usage, "events": 0}
    events = 0
    for line in transcript.read_text(errors="replace").splitlines():
        line = line.strip()
        if not line:
            continue
        try:
            rec = json.loads(line)
        except Exception:
            continue
        events += 1
        typ = rec.get("type")
        if typ == "item.completed":
            item = rec.get("item") or {}
            it = item.get("type")
            if it == "command_execution":
                commands.append({
                    "command": item.get("command", ""),
                    "output": item.get("aggregated_output", ""),
                    "exit_code": item.get("exit_code"),
                })
            elif it == "agent_message":
                text = str(item.get("text", "")).strip()
                if text:
                    messages.append(text)
            elif it == "file_change":
                file_changes.append(item.get("changes") or [])
        elif typ == "turn.completed":
            turn_completed += 1
            u = rec.get("usage") or {}
            for k, v in u.items():
                if isinstance(v, (int, float)):
                    usage[k] = usage.get(k, 0) + int(v)
    return {"commands": commands, "messages": messages, "file_changes": file_changes,
            "turn_completed": turn_completed, "usage": usage, "events": events}


def parse_rollout(rollout: Path) -> dict:
    info = {"exists": rollout.exists(), "lines": 0, "token_count_events": 0,
            "token_usage_records": 0, "usage": {}}
    if not rollout.exists():
        return info
    for line in rollout.read_text(errors="replace").splitlines():
        line = line.strip()
        if not line:
            continue
        try:
            rec = json.loads(line)
        except Exception:
            continue
        info["lines"] += 1
        payload = rec.get("payload") if isinstance(rec.get("payload"), dict) else {}
        ptype = payload.get("type")
        if ptype == "token_count":
            info["token_count_events"] += 1
            pinfo = payload.get("info")
            tu = pinfo.get("total_token_usage") if isinstance(pinfo, dict) else None
            if not isinstance(tu, dict) or not tu:
                usage = payload.get("usage")
                tu = usage if isinstance(usage, dict) else {}
            if tu:
                info["usage"] = tu
        elif rec.get("type") == "token_usage_record":
            info["token_usage_records"] += 1
    return info


def collect_rollout(codex_home: Path, trial_dir: Path) -> Path | None:
    logs = sorted(codex_home.glob("sessions/**/rollout-*.jsonl"), key=lambda p: p.stat().st_mtime)
    if not logs:
        return None
    out = trial_dir / "rollout.jsonl"
    with open(out, "w") as f:
        for log in logs:
            text = log.read_text(errors="replace")
            f.write(text if text.endswith("\n") else text + "\n")
    return out


def write_commands_and_ops(trial_dir: Path, parsed: dict) -> None:
    lines = [
        "#!/usr/bin/env bash",
        "# auto-extracted from transcript.jsonl (shell commands; file_change not included)",
        "",
    ]
    ops = []
    for i, c in enumerate(parsed["commands"]):
        cmd = _unwrap(c.get("command", ""))
        if not cmd.strip():
            continue
        lines += [f"# openrua op {i}", cmd, ""]
        ops.append({
            "i": i, "kind": "shell", "command": cmd,
            "output": str(c.get("output", ""))[:4000],
            "exit_code": c.get("exit_code"), "t0": None, "t1": None,
        })
    (trial_dir / "commands.sh").write_text("\n".join(lines))
    with open(trial_dir / "ops.jsonl", "w") as f:
        for op in ops:
            f.write(json.dumps(op) + "\n")

def write_codex_config(codex_home: Path, provider: dict | None = None) -> Path:
    codex_home.mkdir(parents=True, exist_ok=True)
    cfg = codex_home / "config.toml"
    cfg.write_text(codex_config(provider))
    return cfg


def run_agent(trial_dir: Path, workspace: Path, task_language: str, max_wall_min: float,
              env: dict, codex_home: Path, provider: dict | None = None) -> dict:
    p = provider or PROVIDER
    prompt = prompt_for(task_language)
    (trial_dir / "prompt.txt").write_text(prompt)
    transcript = trial_dir / "transcript.jsonl"
    stderr_path = trial_dir / "agent_stderr.log"
    cmd = [
        "codex", "exec", "--profile", p["provider"], "--json",
        "--skip-git-repo-check", "--dangerously-bypass-approvals-and-sandbox",
        "-C", str(workspace), "--model", p["model"],
        "-c", f'model_reasoning_effort="{p["reasoning_effort"]}"',
        "-c", f'model_provider="{p["provider"]}"',
        "-c", 'web_search="disabled"',
        "-c", "features.apps=false",
        "-c", "check_for_update_on_startup=false",
        prompt,
    ]
    (trial_dir / "agent_command.json").write_text(json.dumps(cmd, ensure_ascii=False, indent=2))
    t0 = time.time()
    with open(transcript, "w") as out, open(stderr_path, "w") as err:
        proc = subprocess.Popen(
            cmd, cwd=str(workspace), env=env, stdout=out, stderr=err,
            text=True, start_new_session=True,
        )
        try:
            rc = proc.wait(timeout=max_wall_min * 60.0)
            termination = "agent_finished" if rc == 0 else f"agent_exit_{rc}"
        except subprocess.TimeoutExpired:
            termination = "wall_clock"
            try:
                os.killpg(proc.pid, signal.SIGTERM)
            except Exception:
                pass
            try:
                proc.wait(timeout=15)
            except Exception:
                try:
                    os.killpg(proc.pid, signal.SIGKILL)
                except Exception:
                    pass
                try:
                    proc.wait(timeout=10)
                except Exception:
                    pass
            rc = proc.returncode
    wall = time.time() - t0
    rollout = collect_rollout(codex_home, trial_dir)
    parsed = parse_transcript(transcript)
    rollout_info = parse_rollout(rollout) if rollout else {"exists": False}
    write_commands_and_ops(trial_dir, parsed)
    return {
        "rc": rc, "termination": termination, "wall_seconds": round(wall, 3),
        "parsed": parsed, "rollout": rollout_info,
        "agent_final_message": parsed["messages"][-1] if parsed["messages"] else "",
    }


class LocalShell:
    """Persistent bash for replaying commands.sh (mirrors OpenRUA operators.Shell)."""

    PRELUDE = r"""
_openrua_state=$(mktemp -d)
_openrua_run() {
  timeout --foreground -k 5 "$1" bash -c '
    shopt -s expand_aliases; alias exit="return"
    [ -f "$1/env" ] && source "$1/env"
    [ -f "$1/cwd" ] && cd "$(cat "$1/cwd")" 2>/dev/null
    source "$1/op"; _op </dev/null; _rc=$?
    export -p > "$1/env"; pwd > "$1/cwd"
    builtin exit $_rc' _ "$_openrua_state"
  _rc=$?
  [ "$_rc" -eq 124 ] && echo "[openrua] operation killed after $1s (bounded as the recorded run was; see commands.sh)"
  return $_rc
}
"""

    def __init__(self, cwd: Path, env: dict):
        self.proc = subprocess.Popen(
            ["bash"], cwd=str(cwd), env=env, stdin=subprocess.PIPE,
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
            bufsize=1, start_new_session=True,
        )
        self.n = 0
        self.proc.stdin.write(self.PRELUDE)
        self.proc.stdin.flush()

    def run(self, command: str, timeout_s: float) -> tuple[int, str]:
        self.n += 1
        sentinel = f"__openrua_op_done_{os.getpid()}_{self.n}__"
        marker = f"__openrua_op_text_{os.getpid()}_{self.n}__"
        bound = max(1, int(timeout_s))
        self.proc.stdin.write(
            f"cat > \"$_openrua_state/op\" <<'{marker}'\n"
            f"_op() {{\n{command}\n}}\n{marker}\n"
            f"_openrua_run {bound}; echo {sentinel}:$_rc\n"
        )
        self.proc.stdin.flush()
        lines = []
        deadline = time.monotonic() + timeout_s + 10
        while True:
            remaining = deadline - time.monotonic()
            if remaining <= 0:
                break
            ready, _, _ = select.select([self.proc.stdout], [], [], remaining)
            if not ready:
                break
            line = self.proc.stdout.readline()
            if not line:
                return 1, "".join(lines) + "\n[shell closed]"
            if line.startswith(sentinel + ":"):
                rc = int(line.strip().split(":", 1)[1])
                return rc, "".join(lines)
            lines.append(line)
        return 124, "".join(lines) + f"\n[replay operation timed out after {bound}s]"

    def close(self):
        try:
            self.proc.stdin.write("builtin exit 0\n")
            self.proc.stdin.flush()
            self.proc.stdin.close()
        except Exception:
            pass
        try:
            self.proc.wait(timeout=10)
        except Exception:
            try:
                os.killpg(self.proc.pid, signal.SIGKILL)
            except Exception:
                pass


def parse_commands_script(path: Path) -> list[str]:
    ops, cur = [], []
    started = False
    for line in path.read_text().splitlines():
        if line.startswith("# openrua op "):
            if started and any(l.strip() and not l.lstrip().startswith("#") for l in cur):
                ops.append("\n".join(cur).strip("\n"))
            cur, started = [], True
        elif started:
            cur.append(line)
    if started and any(l.strip() and not l.lstrip().startswith("#") for l in cur):
        ops.append("\n".join(cur).strip("\n"))
    return ops


def scrub_tree(root: Path, secret: str) -> None:
    if not secret or not root.exists():
        return
    for p in root.rglob("*"):
        if p.is_file() and not p.is_symlink() and p.stat().st_size < 5_000_000:
            try:
                data = p.read_bytes()
            except Exception:
                continue
            if secret.encode() in data:
                p.write_bytes(data.replace(secret.encode(), b"[REDACTED]"))
                try:
                    p.chmod(0o600)
                except Exception:
                    pass


def bridge_versions() -> dict:
    code = (
        "import importlib.metadata as md, json\n"
        "names=['numpy','scipy','mujoco','robosuite','capx','gymnasium','viser','robot-descriptions','yourdfpy','trimesh','h5py','numba']\n"
        "out={}\n"
        "for n in names:\n"
        "    try: out[n]=md.version(n)\n"
        "    except Exception: out[n]='missing'\n"
        "print(json.dumps(out))\n"
    )
    try:
        return json.loads(subprocess.check_output([BRIDGE_PY, "-c", code], text=True))
    except Exception as e:
        return {"error": str(e)}


def git_head(path: Path) -> str:
    try:
        return subprocess.check_output(["git", "-C", str(path), "rev-parse", "HEAD"], text=True).strip()
    except Exception:
        return "unknown"


def hardware_info() -> dict:
    info = {}
    for key, cmd in [
        ("gpu", ["nvidia-smi", "--query-gpu=name,driver_version,memory.total,memory.used", "--format=csv,noheader"]),
        ("os", ["bash", "-c", "lsb_release -ds"]),
        ("kernel", ["uname", "-r"]),
        ("ros_packages_count", ["bash", "-c", "source /opt/ros/humble/setup.bash && ros2 pkg list | wc -l"]),
    ]:
        try:
            info[key] = subprocess.check_output(cmd, text=True, stderr=subprocess.DEVNULL).strip()
        except Exception as e:
            info[key] = f"error: {e}"
    for p in ["ros-humble-moveit-resources-panda-description", "ros-humble-moveit-resources-panda-moveit-config"]:
        try:
            info[p] = subprocess.check_output(["dpkg-query", "-W", "-f=${Version}", p], text=True, stderr=subprocess.DEVNULL).strip()
        except Exception:
            info[p] = "unknown"
    return info


def write_provenance(trial_dir: Path, cfg: dict, suite: str, prompt_text: str,
                     workspace_hash: str, provider: dict, extra: dict) -> None:
    prov = {
        "created_at": now_iso(),
        "method": "OpenRUA zero-abstraction workspace-as-harness (native adaptation, no Docker)",
        "sources": {
            "openrua_repo": "https://github.com/terminalworld/OpenRUA",
            "openrua_version": "0.33.3",
            "openrua_source": "jsDelivr CDN snapshot of terminalworld/OpenRUA@main (GitHub archive transport failed)",
            "openrua_capbench_yaml_sha256": sha256_file(NATIVE / "openrua/configs/benchmarks/capbench.yaml"),
            "native_root": str(NATIVE),
            "capx_commit": git_head(CAPX),
            "robosuite_fork_commit": git_head(CAPX / "capx/third_party/robosuite"),
            "sam3_commit": git_head(CAPX / "capx/third_party/sam3"),
            "paper": "https://arxiv.org/abs/2610.02459",
        },
        "config": {"task_suite": suite, "sha256": sha256_text(json.dumps(cfg, sort_keys=True, default=str)),
                   "file": "config.yaml"},
        "prompt_sha256": sha256_text(prompt_text),
        "workspace_template_sha256": workspace_hash,
        "provider": provider,
        "api_key_present": bool(os.environ.get("SPACETIME_API_KEY")),
        "api_key_storage": "environment variable only; not written to config or logs",
        "native_adaptation": {
            "docker": "not used",
            "bridge": "direct Python 3.10 venv (/home/czx/venvs/openrua-bridge) with ROS 2 Humble rclpy + robosuite 1.5.1 fork + capx",
            "moveit_resources": "ros-humble-moveit-resources-panda-{description,moveit-config} debs unpacked without root into moveit_extract; AMENT_PREFIX_PATH overlay",
            "openrua_cli": "trimmed non-container CLI modules; official workspace template, capbench config, prompts and bridge code reused",
            "agent": f"Codex CLI 0.116.0 with custom {provider['wire_api']} provider {provider['provider']}, model {provider['model']}, reasoning effort {provider['reasoning_effort']}",
            "api_key_in_agent_shell": "Codex 0.116 shell inherited runner env; key passed only via SPACETIME_API_KEY and all artifacts are scrubbed; native mode has no container isolation",
        },
        "versions": bridge_versions(),
        "hardware": hardware_info(),
        "run": extra,
    }
    (trial_dir / "provenance.json").write_text(json.dumps(prov, ensure_ascii=False, indent=2))


def write_config_files(trial_dir: Path, cfg: dict) -> None:
    (trial_dir / "config.yaml").write_text(yaml.safe_dump(cfg, sort_keys=False, allow_unicode=True))
    (trial_dir / "config.json").write_text(json.dumps(cfg, ensure_ascii=False, indent=2))


def write_summary(trial_dir: Path, result: dict, prov: dict) -> None:
    md = f"""# OpenRUA native trial summary

- Task suite: `{result['task_suite']}` (task_id {result['task_id']}, seed {result['init_state_id']})
- Task language: {result['task_language']}
- Operator: `{result.get('operator_meta', {}).get('operator')}`
- Success: **{result['success']}** (end-state predicate: {result['success_end_state']})
- Steps total: {result.get('steps_total')}
- Wall seconds: {result.get('wall_seconds')}
- Termination: {result.get('termination')}
- Model responses / transcript turns: {result.get('operator_meta', {}).get('num_turns')} / {result.get('operator_meta', {}).get('turn_completed')}
- Shell commands: {result.get('operator_meta', {}).get('num_commands')}
- File-change events: {result.get('operator_meta', {}).get('num_file_changes')}
- Agent final message: {str(result.get('agent_final_message', ''))[:1200]}

Artifacts: `config.yaml`, `config.json`, `provenance.json`, `transcript.jsonl`, `commands.sh`, `ops.jsonl`, `workspace/`, `frames/`, `bridge.log`, `moveit.log`, `preflight.log`.
"""
    (trial_dir / "SUMMARY.md").write_text(md)

def run_trial(args) -> int:
    secret = os.environ.get("SPACETIME_API_KEY", "").rstrip("\r\n")
    os.environ["SPACETIME_API_KEY"] = secret
    if not secret:
        print("ERROR: SPACETIME_API_KEY is not present in the environment", file=sys.stderr)
        return 2
    if args.visualize and not os.environ.get("DISPLAY"):
        print("ERROR: --visualize requires DISPLAY (enable MobaXterm X11 Forwarding)", file=sys.stderr)
        return 2
    provider = {
        **PROVIDER,
        "provider": args.provider,
        "base_url": args.base_url,
        "wire_api": args.wire_api,
        "model": args.model,
        "reasoning_effort": args.reasoning_effort,
    }
    suite = args.suite
    out_root = Path(args.out_root) if args.out_root else (ROOT / "runs")
    run_dir = out_root / args.run_id
    trial_dir = run_dir / "trials" / f"{suite}-0" / f"seed{args.seed}"
    trial_dir.mkdir(parents=True, exist_ok=True)
    workspace = trial_dir / "workspace"
    codex_home = trial_dir / "codex-home"
    codex_home.mkdir(parents=True, exist_ok=True)
    write_codex_config(codex_home, provider)

    cfg = compose_config(suite)
    write_config_files(trial_dir, cfg)
    ws_hash = seed_workspace(cfg, workspace)
    task_language = cfg["task"]["task_language"][suite.replace("capbench_", "")]
    prompt_text = prompt_for(task_language)
    (trial_dir / "prompt.txt").write_text(prompt_text)

    domain = args.ros_domain or (60 + (os.getpid() % 100))
    bridge_env, agent_env = make_envs(domain, codex_home, visualize=args.visualize)

    started = now_iso()
    t_start = time.time()
    bridge_start_s = None
    proc = log_f = None
    preflight_info = {}
    agent_info = {}
    success_resp = steps_resp = {}
    try:
        proc, log_f, bridge_start_s = start_bridge(
            suite, trial_dir / "config.yaml", trial_dir, domain, bridge_env,
            record=not args.no_record, record_every=args.record_every,
            visualize=args.visualize,
        )
        preflight_info = run_preflight(proc, cfg, suite, trial_dir, agent_env, args.seed)
        scene_info = {}
        if args.scene_spec:
            spec = json.loads(Path(args.scene_spec).read_text())
            scene_info["spec"] = str(Path(args.scene_spec).resolve())
            scene_info["restore"] = rpc(proc, {"id": 18, "cmd": "scene_restore",
                                               **spec}, timeout=180)
            if not scene_info["restore"].get("ok"):
                raise RuntimeError(f"scene restore failed: {scene_info['restore']}")
        if args.save_scene:
            shot = rpc(proc, {"id": 19, "cmd": "scene_snapshot"}, timeout=180)
            target = Path(args.save_scene).resolve()
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(json.dumps(shot, ensure_ascii=False, indent=2))
            scene_info["saved"] = str(target)
            scene_info["sha256"] = shot.get("sha256")
        agent_info = run_agent(
            trial_dir, workspace, task_language, args.max_wall_min, agent_env, codex_home,
            provider=provider,
        )
        success_resp = rpc(proc, {"id": 20, "cmd": "success"}, timeout=120)
        steps_resp = rpc(proc, {"id": 21, "cmd": "steps"}, timeout=60)
    finally:
        if proc is not None:
            stop_bridge(proc, log_f)

    wall_total = time.time() - t_start
    parsed = agent_info.get("parsed", {})
    rollout_info = agent_info.get("rollout", {})
    num_turns = rollout_info.get("token_count_events", 0) or parsed.get("turn_completed", 0)
    result = {
        "task_suite": suite,
        "task_id": 0,
        "init_state_id": args.seed,
        "task_language": task_language,
        "success": bool(success_resp.get("success", False)),
        "success_end_state": bool(success_resp.get("success_end_state", False)),
        "success_at": success_resp.get("success_at"),
        "steps_total": steps_resp.get("steps", None),
        "success_latched": steps_resp.get("success_latched"),
        "wall_seconds": round(wall_total, 3),
        "agent_wall_seconds": agent_info.get("wall_seconds"),
        "bridge_start_seconds": round(bridge_start_s or 0.0, 3),
        "termination": agent_info.get("termination", "unknown"),
        "agent_rc": agent_info.get("rc"),
        "agent_final_message": agent_info.get("agent_final_message", ""),
        "operator_meta": {
            "operator": "agent",
            "agent": "codex",
            "provider": provider["provider"],
            "model": provider["model"],
            "reasoning_effort": provider["reasoning_effort"],
            "num_turns": num_turns,
            "turn_completed": parsed.get("turn_completed", 0),
            "num_commands": len(parsed.get("commands", [])),
            "num_file_changes": len(parsed.get("file_changes", [])),
            "num_agent_messages": len(parsed.get("messages", [])),
            "usage": parsed.get("usage", {}),
            "rollout": rollout_info,
            "max_wall_min": args.max_wall_min,
        },
        "preflight": preflight_info,
        "native": True,
        "backend": "native ROS 2 Humble + robosuite 1.5.1 + capx (no Docker)",
    }
    (trial_dir / "result.json").write_text(json.dumps(result, ensure_ascii=False, indent=2))
    extra = {
        "run_id": args.run_id,
        "ros_domain": domain,
        "started_at": started,
        "finished_at": now_iso(),
        "wall_seconds": round(wall_total, 3),
        "max_wall_min": args.max_wall_min,
        "record_every": None if args.no_record else args.record_every,
        "visualize": bool(args.visualize),
        "scene": scene_info,
        "mujoco_gl": bridge_env.get("MUJOCO_GL"),
        "logs": ["transcript.jsonl", "rollout.jsonl", "commands.sh", "ops.jsonl", "preflight.log", "bridge.log", "moveit.log"],
    }
    write_provenance(trial_dir, cfg, suite, prompt_text, ws_hash, provider, extra)
    write_summary(trial_dir, result, {})
    scrub_tree(trial_dir, secret)
    scrub_tree(run_dir, secret)
    print(json.dumps({"trial_dir": str(trial_dir), "success": result["success"],
                      "steps_total": result["steps_total"], "wall_seconds": result["wall_seconds"],
                      "num_turns": num_turns, "num_commands": result["operator_meta"]["num_commands"],
                      "termination": result["termination"]}, ensure_ascii=False))
    return 0


def run_replay(args) -> int:
    secret = os.environ.get("SPACETIME_API_KEY", "").rstrip("\r\n")
    os.environ["SPACETIME_API_KEY"] = secret
    source_trial = Path(args.replay_from).resolve()
    if not (source_trial / "commands.sh").is_file():
        print(f"ERROR: {source_trial}/commands.sh not found", file=sys.stderr)
        return 2
    if args.visualize and not os.environ.get("DISPLAY"):
        print("ERROR: --visualize requires DISPLAY (enable MobaXterm X11 Forwarding)", file=sys.stderr)
        return 2
    provider = {
        **PROVIDER,
        "provider": args.provider,
        "base_url": args.base_url,
        "wire_api": args.wire_api,
        "model": args.model,
        "reasoning_effort": args.reasoning_effort,
    }
    suite = args.suite
    out_root = Path(args.out_root) if args.out_root else (ROOT / "runs")
    run_dir = out_root / args.run_id
    trial_dir = run_dir / "trials" / f"{suite}-0" / "seed0"
    trial_dir.mkdir(parents=True, exist_ok=True)
    workspace = trial_dir / "workspace"

    cfg = compose_config(suite)
    write_config_files(trial_dir, cfg)
    ws_hash = seed_workspace(cfg, workspace)
    task_language = cfg["task"]["task_language"][suite.replace("capbench_", "")]
    prompt_text = prompt_for(task_language)
    shutil.copyfile(source_trial / "commands.sh", trial_dir / "commands.sh")
    ops = parse_commands_script(trial_dir / "commands.sh")
    (trial_dir / "replay_source.json").write_text(json.dumps({
        "source_trial": str(source_trial), "label": "replay", "num_ops": len(ops),
    }, ensure_ascii=False, indent=2))

    domain = args.ros_domain or (160 + (os.getpid() % 50))
    bridge_env, agent_env = make_envs(domain, None, visualize=args.visualize)
    agent_env.pop("SPACETIME_API_KEY", None)

    started = now_iso()
    t_start = time.time()
    proc = log_f = None
    ops_log = []
    success_resp = steps_resp = {}
    preflight_info = {}
    try:
        proc, log_f, bridge_start_s = start_bridge(
            suite, trial_dir / "config.yaml", trial_dir, domain, bridge_env,
            record=not args.no_record, record_every=args.record_every,
            visualize=args.visualize,
        )
        preflight_info = run_preflight(proc, cfg, suite, trial_dir, agent_env, 0)
        shell = LocalShell(workspace, agent_env)
        try:
            for i, op in enumerate(ops):
                t0 = time.time()
                rc, out = shell.run(op, timeout_s=args.op_timeout)
                t1 = time.time()
                ops_log.append({
                    "i": i, "kind": "shell", "command": op,
                    "output": out[:4000], "exit_code": rc,
                    "t0": t0, "t1": t1, "wall_seconds": round(t1 - t0, 3),
                })
                print(f"[replay] op {i} rc={rc} in {t1 - t0:.2f}s", flush=True)
                if (time.time() - t_start) > args.max_wall_min * 60:
                    break
        finally:
            shell.close()
        success_resp = rpc(proc, {"id": 20, "cmd": "success"}, timeout=120)
        steps_resp = rpc(proc, {"id": 21, "cmd": "steps"}, timeout=60)
    finally:
        if proc is not None:
            stop_bridge(proc, log_f)

    with open(trial_dir / "ops.jsonl", "w") as f:
        for op in ops_log:
            f.write(json.dumps(op) + "\n")
    wall_total = time.time() - t_start
    result = {
        "task_suite": suite,
        "task_id": 0,
        "init_state_id": 0,
        "task_language": task_language,
        "success": bool(success_resp.get("success", False)),
        "success_end_state": bool(success_resp.get("success_end_state", False)),
        "success_at": success_resp.get("success_at"),
        "steps_total": steps_resp.get("steps", None),
        "success_latched": steps_resp.get("success_latched"),
        "wall_seconds": round(wall_total, 3),
        "termination": "replay_finished",
        "operator_meta": {
            "operator": "script",
            "label": "replay",
            "source_trial": str(source_trial),
            "num_ops": len(ops),
            "completed_ops": len(ops_log),
            "nonzero_ops": sum(1 for o in ops_log if o["exit_code"] != 0),
        },
        "preflight": preflight_info,
        "native": True,
        "replay": True,
    }
    (trial_dir / "result.json").write_text(json.dumps(result, ensure_ascii=False, indent=2))
    extra = {
        "run_id": args.run_id, "ros_domain": domain, "started_at": started,
        "finished_at": now_iso(), "wall_seconds": round(wall_total, 3),
        "label": "replay", "source_trial": str(source_trial),
        "record_every": None if args.no_record else args.record_every,
        "visualize": bool(args.visualize),
        "mujoco_gl": bridge_env.get("MUJOCO_GL"),
    }
    write_provenance(trial_dir, cfg, suite, prompt_text, ws_hash, provider, extra)
    write_summary(trial_dir, result, {})
    scrub_tree(trial_dir, secret)
    scrub_tree(run_dir, secret)
    print(json.dumps({"trial_dir": str(trial_dir), "success": result["success"],
                      "steps_total": result["steps_total"], "wall_seconds": result["wall_seconds"],
                      "num_ops": len(ops), "label": "replay"}, ensure_ascii=False))
    return 0


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--suite", required=True, choices=[
        "capbench_lift", "capbench_stack", "capbench_nut", "capbench_restack",
        "capbench_wipe", "capbench_twoarm_lift", "capbench_handover",
    ])
    ap.add_argument("--run-id", required=True)
    ap.add_argument("--seed", type=int, default=0)
    ap.add_argument("--max-wall-min", type=float, default=10.0)
    ap.add_argument("--ros-domain", type=int, default=0)
    ap.add_argument("--record-every", type=int, default=4)
    ap.add_argument("--no-record", action="store_true")
    ap.add_argument("--out-root", default=None)
    ap.add_argument("--replay-from", default=None)
    ap.add_argument("--op-timeout", type=float, default=120.0)
    ap.add_argument("--provider", default=PROVIDER["provider"])
    ap.add_argument("--base-url", default=PROVIDER["base_url"])
    ap.add_argument("--wire-api", default=PROVIDER["wire_api"])
    ap.add_argument("--model", default=PROVIDER["model"])
    ap.add_argument("--reasoning-effort", default=PROVIDER["reasoning_effort"])
    ap.add_argument("--native-root", default=None,
                    help="override native_openrua package root for A/B isolation")
    ap.add_argument("--scene-spec", default=None,
                    help="evaluator-only scene snapshot JSON to restore before the agent starts")
    ap.add_argument("--save-scene", default=None,
                    help="save evaluator-only scene snapshot JSON after preflight reset")
    ap.add_argument("--visualize", action="store_true",
                    help="open a real MuJoCo window on $DISPLAY and sync it after each sim step")
    args = ap.parse_args()
    global NATIVE
    if args.native_root:
        NATIVE = Path(args.native_root).resolve()
    if args.replay_from:
        return run_replay(args)
    return run_trial(args)


if __name__ == "__main__":
    sys.exit(main())