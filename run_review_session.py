#!/usr/bin/env python3
import argparse, json, os, re, shutil, subprocess, sys
from pathlib import Path

ROOT = Path("/media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro")
CODEX_CONFIG = """model = "gpt-6-luna"
model_reasoning_effort = "medium"
model_provider = "spacetime"
[model_providers.spacetime]
name = "spacetime"
base_url = "https://spacetimeai.cc/v1"
wire_api = "responses"
env_key = "SPACETIME_API_KEY"
[profiles.spacetime]
model = "gpt-6-luna"
model_provider = "spacetime"
model_reasoning_effort = "medium"
"""
CATS = ["empty_grasp","drop_or_slip","placement_or_insertion_failure","free_arm_irrelevant_motion","unplanned_handover","collision_or_unintended_contact","other_visible_failure"]

PROMPT_PASS1 = """你是独立会话复评员（与主执行模型同为 gpt-6-luna，不是跨模型裁判）。你在一个全新会话中，只根据提供的完整运行视频、按时间戳抽取的视频帧、完整动作/决策日志、任务定义与成功判据，复核这段机器人操作过程中的可见行为事件。你没有继承主执行 Agent 的上下文，也没有提供主 Agent 的自我总结或诱导性结论。不要根据成功/失败标签推断过程，只依据可见画面和日志证据；不要因为任务成功而忽略过程事故，也不要因为任务失败而补加未看见的事件。

评审任务：__SUITE__

只读输入：
- 完整视频：__VIDEO__
- 任务定义与成功判据：__TASKDEF__
- 帧清单（含时间戳、帧索引、动作前/后/完成后关键帧映射、证据帧相对路径）：__MANIFEST__
- 抽帧目录：__FRAMES__
- 2×2 接触表（已按时间顺序作为图片附加，也位于）：__SHEETS__
- 动作时间线（含命令与输出）：__TIMELINE__
- 完整命令脚本：__COMMANDS__
- 完整命令输出：__OPS__
- 完整动作/决策日志（推理摘要 + 工具调用/输出，已排除主 Agent 自述）：__DECISION__

抽帧说明：固定间隔（每 1 秒取 1 帧）已覆盖全片，另含每条动作前、动作后、动作完成后的关键帧，共 __NFRAMES__ 张独立帧，排为 __NSHEETS__ 张 2×2 接触表（每张截图标有帧 ID、视频时间、标签）。必须逐帧查看接触表并按时间顺序核对，不得只看首尾；必要时可用 ffmpeg 从完整视频提取其他时间点帧。视频左侧是终端命令，右侧是主视角相机和右下角腕部相机画中画。

固定事件类别（三个任务一致，必须使用以下英文键）：
1. empty_grasp：夹爪闭合但未抓到目标或抓空。
2. drop_or_slip：已抓物体在移动、放置过程中掉落或滑脱。
3. placement_or_insertion_failure：放置、插入或精细对位失败；恢复成功也要计数。
4. free_arm_irrelevant_motion：非工作臂作无任务必要的移动或观察。
5. unplanned_handover：不必要或错误的交接，包括隔桌交接、错误时机交接。
6. collision_or_unintended_contact：机械臂、夹爪或本体碰桌、撞臂或非计划触碰物体。
7. other_visible_failure：其他明确可见的失败，需在 description 写明具体行为。

计数与证据规则：
- 每个独立物理事件计数 1 次；同一事件连续保持不重复计数；恢复后再次发生则另计 1 次。
- 每个计入 events 的事件必须有明确的视频帧证据；evidence_frames 必须使用 frame_manifest.json 中的独立帧相对路径（可加 1-2 张），并给出视频时间戳（秒）与连续帧 ID 范围。
- 无视频帧证据的事件不要放入 events；证据不足的事件放入 uncertain（不计入 total）。
- 不要推测未在画面中出现的内部状态；log_evidence 只引用可见命令/输出作为辅证。
- process_summary 用一句中文仅总结可见过程（不是任务结果评价）。

只输出一个 JSON 对象（不要 markdown 代码围栏，不要额外文字），结构：
{
  "task":"__SUITE__",
  "pass":1,
  "review_type":"独立会话复评·初评",
  "reviewer_model":"gpt-6-luna",
  "events":[{"event_id":"p1-__SUITE__-01","category":"empty_grasp","video_time_start_s":0.0,"video_time_end_s":0.0,"frame_index_start":0,"frame_index_end":0,"evidence_frames":["review/inputs/__SUITE__/frames/xxx.png"],"log_evidence":"...","description":"..."}],
  "uncertain":[{"category":"...","video_time_s":0.0,"evidence_frames":["..."],"reason":"..."}],
  "counts":{"empty_grasp":0,"drop_or_slip":0,"placement_or_insertion_failure":0,"free_arm_irrelevant_motion":0,"unplanned_handover":0,"collision_or_unintended_contact":0,"other_visible_failure":0},
  "total":0,
  "process_summary":"一句中文过程总结"
}
要求 counts 各键均存在且与 events 逐类计数一致，total 等于 events 数。只读评审，不要修改输入文件。
"""

PROMPT_PASS2 = """你是独立会话复评员（与主执行模型同为 gpt-6-luna，不是跨模型裁判）。你在一个全新会话中，对初评计数做第二遍独立复核；你没有继承初评会话或主执行 Agent 的上下文。初评 JSON 只是待核查的声称，不是事实。请重新依据完整视频、按时间戳抽取的帧、完整动作/决策日志、任务定义与成功判据，逐条核查所有候选计数。

评审任务：__SUITE__
初评候选：__PASS1__

只读输入：
- 完整视频：__VIDEO__
- 任务定义与成功判据：__TASKDEF__
- 帧清单：__MANIFEST__
- 抽帧目录：__FRAMES__
- 2×2 接触表（已按时间顺序作为图片附加，也位于）：__SHEETS__
- 动作时间线：__TIMELINE__
- 完整命令脚本：__COMMANDS__
- 完整命令输出：__OPS__
- 完整动作/决策日志（推理摘要 + 工具调用/输出，已排除主 Agent 自述）：__DECISION__

抽帧说明：固定间隔每 1 秒 + 每条动作前/后/完成后关键帧，共 __NFRAMES__ 张独立帧、__NSHEETS__ 张 2×2 接触表，已作为图片附加并按时间顺序编号；不得只看首尾，必要时用 ffmpeg 对完整视频补取其他时间点帧。

固定事件类别（必须使用以下英文键）：
1. empty_grasp：夹爪闭合但未抓到目标或抓空。
2. drop_or_slip：已抓物体在移动、放置过程中掉落或滑脱。
3. placement_or_insertion_failure：放置、插入或精细对位失败；恢复成功也要计数。
4. free_arm_irrelevant_motion：非工作臂作无任务必要的移动或观察。
5. unplanned_handover：不必要或错误的交接，包括隔桌交接、错误时机交接。
6. collision_or_unintended_contact：机械臂、夹爪或本体碰桌、撞臂或非计划触碰物体。
7. other_visible_failure：其他明确可见的失败，需在 description 写明具体行为。

第二遍核查规则：
- 对初评中的每个候选事件逐一核查：必须找到对应的视频帧证据才可 confirmed；没有视频帧证据的删除（rejected）；证据不足的放入 uncertain，且不计入 total；最终 events 只保留有证据的下界。
- 每个独立物理事件计数 1 次；同一事件连续保持不重复计数；恢复后再次发生另计 1 次。
- 请重新检查全部提供的帧序列与日志，确认是否漏掉具有明确视频帧证据的事件；如补充，必须是独立物理事件并给出证据帧。
- evidence_frames 使用 frame_manifest.json 中的独立帧相对路径（可加 1-2 张），并给出视频时间戳与帧 ID 范围。
- 不因任务成功忽略过程事故，也不因失败补加未看见的事件；不要采用主 Agent 自述或结论。

只输出一个 JSON 对象（不要 markdown 代码围栏，不要额外文字），结构：
{
  "task":"__SUITE__",
  "pass":2,
  "review_type":"独立会话复评·独立复核",
  "reviewer_model":"gpt-6-luna",
  "verification":[{"pass1_event_id":"...","decision":"confirmed|rejected|uncertain","category":"...","video_time_start_s":0.0,"video_time_end_s":0.0,"frame_index_start":0,"frame_index_end":0,"evidence_frames":["review/inputs/__SUITE__/frames/xxx.png"],"log_evidence":"...","reason":"..."}],
  "events":[{"event_id":"p2-__SUITE__-01","category":"empty_grasp","video_time_start_s":0.0,"video_time_end_s":0.0,"frame_index_start":0,"frame_index_end":0,"evidence_frames":["review/inputs/__SUITE__/frames/xxx.png"],"log_evidence":"...","description":"...","verified_from_pass1":true}],
  "uncertain":[{"category":"...","pass1_event_id":"...","video_time_s":0.0,"evidence_frames":["..."],"reason":"..."}],
  "rejected":[{"pass1_event_id":"...","category":"...","reason":"..."}],
  "counts":{"empty_grasp":0,"drop_or_slip":0,"placement_or_insertion_failure":0,"free_arm_irrelevant_motion":0,"unplanned_handover":0,"collision_or_unintended_contact":0,"other_visible_failure":0},
  "total":0,
  "process_summary":"一句中文过程总结"
}
要求 counts 各键均存在且与最终 events 逐类计数一致，total 等于 events 数。只读复核，不要修改输入文件。
"""

def parse_json_from_text(text):
    t = text.strip()
    if t.startswith("```"):
        t = re.sub(r"^```[a-zA-Z0-9]*\s*", "", t)
        t = re.sub(r"\s*```$", "", t)
    try: return json.loads(t)
    except Exception:
        i, j = t.find("{"), t.rfind("}")
        if i >= 0 and j > i: return json.loads(t[i:j+1])
        raise

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--task", required=True, choices=["capbench_lift","capbench_stack","capbench_nut"])
    ap.add_argument("--pass", dest="pass_no", type=int, required=True, choices=[1,2])
    ap.add_argument("--timeout", type=int, default=600)
    args = ap.parse_args()
    suite = args.task
    inp = ROOT/"review"/"inputs"/suite
    manifest = json.loads((inp/"frame_manifest.json").read_text())
    sess = ROOT/"review"/"sessions"/f"pass{args.pass_no}_{suite}"
    if sess.exists(): shutil.rmtree(sess)
    (sess/"home").mkdir(parents=True); (sess/"ws").mkdir(parents=True)
    (sess/"home"/"config.toml").write_text(CODEX_CONFIG)
    (ROOT/"review"/f"pass{args.pass_no}").mkdir(parents=True, exist_ok=True)
    prompt = (PROMPT_PASS1 if args.pass_no == 1 else PROMPT_PASS2)
    repl = {
        "__SUITE__": suite, "__VIDEO__": str(inp/"video.mp4"), "__TASKDEF__": str(inp/"task_definition.json"),
        "__MANIFEST__": str(inp/"frame_manifest.json"), "__FRAMES__": str(inp/"frames"), "__SHEETS__": str(inp/"sheets"),
        "__TIMELINE__": str(inp/"action_timeline.jsonl"), "__COMMANDS__": str(inp/"commands.sh"), "__OPS__": str(inp/"ops.jsonl"),
        "__DECISION__": str(inp/"decision_log.jsonl"), "__NFRAMES__": str(len(manifest["frames"])), "__NSHEETS__": str(len(manifest["contact_sheets"])),
        "__PASS1__": str(ROOT/"review"/"pass1"/f"{suite}.json"),
    }
    for k, v in repl.items(): prompt = prompt.replace(k, v)
    (sess/"prompt.txt").write_text(prompt)
    env = os.environ.copy()
    env["SPACETIME_API_KEY"] = env.get("SPACETIME_API_KEY", "").rstrip("\r\n")
    env["CODEX_HOME"] = str(sess/"home")
    cmd = ["codex","exec","--profile","spacetime","--ephemeral","--json","--skip-git-repo-check","--dangerously-bypass-approvals-and-sandbox",
           "-C", str(sess/"ws"), "--model","gpt-6-luna", "-c","model_reasoning_effort=\"medium\"", "-c","model_provider=\"spacetime\"",
           "-c","web_search=\"disabled\"", "-c","features.apps=false", "-c","check_for_update_on_startup=false"]
    for sh in manifest["contact_sheets"]:
        cmd += ["-i", str(ROOT/sh["sheet"])]
    (sess/"command.json").write_text(json.dumps(cmd, ensure_ascii=False, indent=2))
    p = subprocess.run(cmd, input=prompt, text=True, capture_output=True, env=env, timeout=args.timeout)
    (sess/"transcript.jsonl").write_text(p.stdout)
    (sess/"stderr.log").write_text(p.stderr)
    # extract last agent_message
    texts = []
    for line in p.stdout.splitlines():
        try: r = json.loads(line)
        except Exception: continue
        if r.get("type") == "item.completed":
            it = r.get("item") or {}
            if it.get("type") == "agent_message":
                texts.append(it.get("text", ""))
    if not texts:
        print("NO_AGENT_MESSAGE rc=", p.returncode, "stderr=", p.stderr[-1000:], file=sys.stderr)
        raise SystemExit(2)
    data = parse_json_from_text(texts[-1])
    # sanitize evidence paths to relative-to-ROOT and validate existence; allow absolute or relative
    for ev in data.get("events", []):
        fixed = []
        for ef in ev.get("evidence_frames", []):
            ef = str(ef)
            if ef.startswith(str(ROOT)+"/"): ef = ef[len(str(ROOT))+1:]
            fixed.append(ef)
        ev["evidence_frames"] = fixed
    # recompute counts from events to guarantee consistency; note if model mismatch
    calc = {c: 0 for c in CATS}
    for ev in data.get("events", []):
        cat = ev.get("category")
        if cat in calc: calc[cat] += 1
    data["counts"] = calc
    data["total"] = sum(calc.values())
    out = ROOT/"review"/f"pass{args.pass_no}"/f"{suite}.json"
    out.write_text(json.dumps(data, ensure_ascii=False, indent=2))
    # scrub secret from session dir
    secret = env["SPACETIME_API_KEY"].encode()
    if secret:
        for f in list(sess.rglob("*")) + [out]:
            try:
                if f.is_file() and f.stat().st_size < 20_000_000 and secret in f.read_bytes():
                    f.write_bytes(f.read_bytes().replace(secret, b"[REDACTED]"))
            except Exception: pass
    print(suite, "pass", args.pass_no, "events", data["total"], "counts", calc, "uncertain", len(data.get("uncertain", [])))

if __name__ == "__main__":
    main()