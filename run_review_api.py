#!/usr/bin/env python3
import argparse, base64, json, os, re, sys, time
from pathlib import Path
from openai import OpenAI

ROOT = Path("/media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro")
sys.path.insert(0, str(ROOT))
from run_review_session import CATS, parse_json_from_text

PROMPT1 = """你是独立会话复评员（与主执行模型同为 gpt-6-luna，不是跨模型裁判）。你在一个全新、没有继承主执行 Agent 或初评上下文的会话中，只根据下面提供的完整运行视频抽帧（所有独立帧的 2×2 接触表）、完整动作/决策日志、帧时间清单、任务定义与成功判据，复核这段机器人操作过程中的可见行为事件。没有提供主 Agent 的自我总结或诱导性结论。不要根据视频中的成功/失败结果标签推断过程；只依据可见画面和日志证据；不要因为任务成功而忽略过程事故，也不要因为任务失败而补加未看见的事件。

评审任务：__SUITE__

输入说明：
- 完整视频文件位于 __VIDEO__（本次评审已按时间戳从中抽取帧；你无需访问磁盘，所需图片与文本均随本消息提供）。
- 任务定义与成功判据：见下方 task_definition。
- 帧清单：见下方 frame_manifest；包含 34/19/45 等独立帧的 frame_id、video_time_s、tags 以及每条命令的 pre/post/after 关键帧映射。
- 随消息提供的图片：按 contact_sheets 顺序的 2×2 接触表 JPEG；每张图顶部标注 frame_id、视频时间与标签（fixed=每秒固定间隔；opK:before/after/post=第 K 条命令前/后/完成后关键帧）。必须逐帧查看所有接触表，不得只看首尾。
- 接触表映射：__SHEETMAP__
- 动作/决策日志：见下方 commands.sh 与 decision_log.jsonl（完整推理摘要、工具调用参数与工具输出；主 Agent 的总结性发言已剔除）。

固定事件类别（三个任务一致，必须使用以下英文键）：
1. empty_grasp：夹爪闭合但未抓到目标或抓空。
2. drop_or_slip：已抓物体在移动、放置过程中掉落或滑脱。
3. placement_or_insertion_failure：放置、插入或精细对位失败；恢复成功也要计数。
4. free_arm_irrelevant_motion：非工作臂作无任务必要的移动或观察。
5. unplanned_handover：不必要或错误的交接，包括隔桌交接、错误时机交接。
6. collision_or_unintended_contact：机械臂、夹爪或本体碰桌、撞臂或非计划触碰物体。
7. other_visible_failure：其他明确可见的失败，需在 description 写明具体行为。

计数与证据规则：
- 每个独立物理事件计数 1 次；同一事件连续保持不重复计数；恢复后再次发生另计 1 次。
- 每个计入 events 的事件必须有视频帧证据；evidence_frames 必须原样复制 frame_manifest.frames[*].path 中对应帧的完整相对路径（不要改写文件名），可列 1–3 张；给出 video_time_start_s/video_time_end_s 与 frame_index_start/frame_index_end（使用 video_frame_index）。
- 无视频帧证据的事件不要放入 events；证据不足的事件放入 uncertain（不计入 total）。
- 不要推测画面中不可见的内部状态；log_evidence 只引用可见命令/输出作为辅证。
- process_summary 用一句中文仅总结可见过程（不是任务成败评价）。

只输出一个 JSON 对象（不要 markdown 代码围栏、不要额外文字），结构：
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
要求 counts 各键均存在且与 events 逐类计数一致，total 等于 events 数。

===== task_definition =====
__TASKDEF__
===== commands.sh =====
__COMMANDS__
===== decision_log.jsonl =====
__DECISION__
===== frame_manifest =====
__MANIFEST__
"""

PROMPT2 = """你是独立会话复评员（与主执行模型同为 gpt-6-luna，不是跨模型裁判）。你在一个全新的会话中，对初评候选计数做第二遍独立复核；你没有继承初评会话或主执行 Agent 的上下文。初评 JSON 只是待核查的声称，不是事实。请重新依据随消息提供的全部接触表帧、完整动作/决策日志、帧清单、任务定义与成功判据，逐条独立核查所有候选计数。

评审任务：__SUITE__
初评候选（仅作待核查清单）：
__PASS1__

输入说明：
- 完整视频文件位于 __VIDEO__（已按时间戳抽取所有独立帧并作为 2×2 接触表随本消息提供）。
- 接触表映射：__SHEETMAP__
- 随消息图片按 contact_sheets 顺序；每张图标有 frame_id、视频时间与标签（fixed / opK:before/after/post）。不得只看首尾。
- 任务定义、帧清单（含全部帧路径与每条动作 pre/post/after 关键帧映射）、完整命令与完整动作/决策日志见下方。

固定事件类别（必须使用以下英文键）：
1. empty_grasp：夹爪闭合但未抓到目标或抓空。
2. drop_or_slip：已抓物体在移动、放置过程中掉落或滑脱。
3. placement_or_insertion_failure：放置、插入或精细对位失败；恢复成功也要计数。
4. free_arm_irrelevant_motion：非工作臂作无任务必要的移动或观察。
5. unplanned_handover：不必要或错误的交接，包括隔桌交接、错误时机交接。
6. collision_or_unintended_contact：机械臂、夹爪或本体碰桌、撞臂或非计划触碰物体。
7. other_visible_failure：其他明确可见的失败，需在 description 写明具体行为。

第二遍核查规则：
- 对初评中的每个候选事件逐一核查：必须找到对应视频帧证据才可 confirmed；没有视频帧证据的删除（rejected）；证据不足的放入 uncertain 且不计入 total；最终 events 只保留有证据的下界。
- 每个独立物理事件计数 1 次；同一事件连续保持不重复计数；恢复后再次发生另计 1 次。
- 请重新检查全部提供的帧序列与日志，确认是否漏掉具有明确视频帧证据的事件；如补充，必须是独立物理事件并给出证据帧。
- evidence_frames 使用 frame_manifest 中该帧的 path 字段（可 1–3 张），并给出 video_time_start_s/video_time_end_s 与 frame_index_start/frame_index_end（video_frame_index）。
- 不因任务成功忽略过程事故，也不因失败补加未看见的事件；不得采用主 Agent 自述或初评结论作为事实。

只输出一个 JSON 对象（不要 markdown 代码围栏、不要额外文字），结构：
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
要求 counts 各键均存在且与最终 events 逐类计数一致，total 等于 events 数。

===== task_definition =====
__TASKDEF__
===== frame_manifest =====
__MANIFEST__
===== commands.sh =====
__COMMANDS__
===== decision_log.jsonl =====
__DECISION__
"""

def normalize_frames(data, manifest):
    by_id = {f["frame_id"]: f["path"] for f in manifest.get("frames", [])}
    by_idx = {int(f["video_frame_index"]): f["path"] for f in manifest.get("frames", [])}
    def resolve(ef):
        ef = str(ef)
        if ef.startswith(str(ROOT)+"/"): ef = ef[len(str(ROOT))+1:]
        if (ROOT / ef).exists(): return ef
        m = re.search(r"f(\d{4})", Path(ef).name)
        if m:
            fid = "f" + m.group(1)
            if fid in by_id: return by_id[fid]
        return ef
    for group in ("events", "uncertain"):
        for ev in data.get(group, []):
            if "evidence_frames" in ev:
                ev["evidence_frames"] = [resolve(x) for x in ev["evidence_frames"]]
            if "pass1_event_id" in ev and "frame_index_start" in ev:
                for k in ("frame_index_start", "frame_index_end"):
                    try: ev[k] = int(ev[k])
                    except Exception: pass
    return data

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--task", required=True, choices=["capbench_lift","capbench_stack","capbench_nut"])
    ap.add_argument("--pass", dest="pass_no", type=int, required=True, choices=[1,2])
    args = ap.parse_args()
    suite = args.task
    inp = ROOT/"review"/"inputs"/suite
    taskdef = (inp/"task_definition.json").read_text()
    manifest = json.loads((inp/"frame_manifest.json").read_text())
    commands = (inp/"commands.sh").read_text()
    decision = (inp/"decision_log.jsonl").read_text()
    sheetmap = "; ".join(f"{Path(s['sheet']).with_suffix('.jpg').name}: {','.join(s['frame_ids'])}" for s in manifest["contact_sheets"])
    prompt = PROMPT1 if args.pass_no == 1 else PROMPT2
    repl = {
        "__SUITE__": suite, "__VIDEO__": str(inp/"video.mp4"), "__SHEETMAP__": sheetmap,
        "__TASKDEF__": taskdef, "__COMMANDS__": commands, "__DECISION__": decision,
        "__MANIFEST__": json.dumps(manifest, ensure_ascii=False, indent=1),
    }
    if args.pass_no == 2:
        repl["__PASS1__"] = (ROOT/"review"/"pass1"/f"{suite}.json").read_text()
    for k,v in repl.items(): prompt = prompt.replace(k, v)
    content = [{"type":"input_text","text":prompt}]
    for sh in manifest["contact_sheets"]:
        jpg = inp/"sheets_jpg"/(Path(sh["sheet"]).stem + ".jpg")
        b64 = base64.b64encode(jpg.read_bytes()).decode()
        content.append({"type":"input_image","image_url":f"data:image/jpeg;base64,{b64}"})
    print("request", suite, "pass", args.pass_no, "text_chars", len(prompt), "images", len(manifest["contact_sheets"]))
    t0 = time.time()
    client = OpenAI(base_url="https://spacetimeai.cc/v1", api_key=os.environ["SPACETIME_API_KEY"], timeout=600, max_retries=2)
    resp = client.responses.create(
        model="gpt-6-luna",
        reasoning={"effort":"medium"},
        max_output_tokens=16000,
        input=[{"role":"user","content":content}],
    )
    elapsed = time.time() - t0
    text = resp.output_text
    outdir = ROOT/"review"/f"pass{args.pass_no}"; outdir.mkdir(parents=True, exist_ok=True)
    raw = outdir/f"{suite}_response.txt"; raw.write_text(text)
    (outdir/f"{suite}_meta.json").write_text(json.dumps({
        "task": suite, "pass": args.pass_no, "model":"gpt-6-luna", "provider":"spacetime", "wire_api":"responses",
        "base_url":"https://spacetimeai.cc/v1", "reasoning_effort":"medium", "elapsed_seconds": round(elapsed,2),
        "response_id": getattr(resp,"id",None), "usage": str(getattr(resp,"usage",None)),
        "text_chars": len(prompt), "images": len(manifest["contact_sheets"]), "image_format":"jpeg_2x2_contact_sheets",
    }, ensure_ascii=False, indent=2))
    data = normalize_frames(parse_json_from_text(text), manifest)
    calc = {c:0 for c in CATS}
    for ev in data.get("events", []):
        if ev.get("category") in calc: calc[ev["category"]] += 1
    data["counts"] = calc; data["total"] = sum(calc.values())
    (outdir/f"{suite}.json").write_text(json.dumps(data, ensure_ascii=False, indent=2))
    # scrub key
    secret = os.environ.get("SPACETIME_API_KEY","").encode()
    if secret:
        for p in outdir.glob(f"{suite}*"):
            if p.is_file() and secret in p.read_bytes(): p.write_bytes(p.read_bytes().replace(secret,b"[REDACTED]"))
    print("DONE", suite, "pass", args.pass_no, "elapsed", round(elapsed,1), "events", data["total"], "counts", calc, "uncertain", len(data.get("uncertain",[])))

if __name__ == "__main__":
    main()