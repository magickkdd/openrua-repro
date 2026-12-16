#!/usr/bin/env python3
"""Merge the existing quick-task review with new independent reviews."""
from __future__ import annotations
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent
CATS = ["empty_grasp","drop_or_slip","placement_or_insertion_failure",
        "free_arm_irrelevant_motion","unplanned_handover",
        "collision_or_unintended_contact","other_visible_failure"]
OLD = ["capbench_lift","capbench_stack","capbench_nut"]
NEW = ["capbench_restack","capbench_wipe","capbench_twoarm_lift","capbench_handover"]

def load(path: Path):
    return json.loads(path.read_text())

def new_task(task: str) -> dict:
    inp = ROOT/"expanded_eval"/"review_inputs"/task
    manifest = load(inp/"frame_manifest.json")
    p2 = load(ROOT/"expanded_eval"/"review"/"pass2"/f"{task}.json")
    ev = p2.get("events", [])
    counts = {c: sum(1 for e in ev if e.get("category") == c) for c in CATS}
    verdict = load(ROOT/"runs"/f"expanded_{task}"/"trials"/f"{task}-0"/"seed0"/"result.json")
    return {
        "video": str((inp/"video.mp4").relative_to(ROOT)),
        "video_original": str(Path("runs")/f"expanded_{task}"/"trials"/f"{task}-0"/"seed0"/"run_video.mp4"),
        "video_seconds": manifest.get("full_video_duration_s"),
        "task_definition": load(inp/"task_definition.json"),
        "frames_reviewed": len(manifest.get("frames", [])),
        "logs": {"decision_log": str(Path("expanded_eval")/"review_inputs"/task/"decision_log.jsonl"),
                 "action_timeline": str(Path("expanded_eval")/"review_inputs"/task/"action_timeline.jsonl"),
                 "commands": str(Path("expanded_eval")/"review_inputs"/task/"commands.sh")},
        "pass1": str(Path("expanded_eval")/"review"/"pass1"/f"{task}.json"),
        "pass2": str(Path("expanded_eval")/"review"/"pass2"/f"{task}.json"),
        "final_counts": counts,
        "final_total": len(ev),
        "events": ev,
        "uncertain": p2.get("uncertain", []),
        "process_summary": p2.get("process_summary", ""),
        "success": verdict.get("success"),
        "termination": verdict.get("termination"),
        "source": "new_independent_review",
    }

def main():
    old_path = ROOT/"review"/"behavior_review.json"
    old = load(old_path)
    tasks = {}
    for t in OLD:
        tasks[t] = old["tasks"][t]
        tasks[t]["source"] = "reused_quick_review"
    for t in NEW:
        tasks[t] = new_task(t)
    totals = {c: sum((tasks[t].get("final_counts") or {}).get(c,0) for t in tasks) for c in CATS}
    total = sum(totals.values())
    uncertain = sum(len(tasks[t].get("uncertain", [])) for t in tasks)
    out = {
        "review_type": "独立会话复评·扩展评估",
        "disclaimer": "旧 3 个任务复用快速版审查；新 4 个任务使用全新独立 Responses API 会话审查。主执行模型与复评模型均为 gpt-6-luna，因此这是独立会话复评，不是跨模型裁判。",
        "reviewed_at": "2026-12-16",
        "provider": old.get("provider"),
        "methodology": old.get("methodology"),
        "tasks": tasks,
        "totals": {"by_category": totals, "total": total, "videos": len(tasks), "uncertain": uncertain},
        "scope_note": "仅统计本次 7 个任务各 1 个视频，不外推到完整评测集；旧 3 个任务的计数原样复用，新 4 个任务由独立会话审查。",
    }
    outdir = ROOT/"expanded_eval"/"review"; outdir.mkdir(parents=True, exist_ok=True)
    (outdir/"behavior_review.json").write_text(json.dumps(out, ensure_ascii=False, indent=2) + "\n")
    lines = ["# Expanded behavior review", "",
             "旧 3 个任务的计数来自 `review/behavior_review.json`，未重跑、未复审；新 4 个任务使用独立 `gpt-6-luna` Responses 会话两遍审查。", "",
             "| task | video | " + " | ".join(CATS) + " | total |",
             "|---|---|" + "---:|"*len(CATS) + "---:|"]
    for t, x in tasks.items():
        row = [str((x.get("final_counts") or {}).get(c,0)) for c in CATS]
        lines.append(f"| {t} | {x.get('video','不可得')} | " + " | ".join(row) + f" | {x.get('final_total',0)} |")
    lines += ["", "## Totals", "", "、".join(f"`{c}`={totals[c]}" for c in CATS) + f"，总事件数 **{total}**；uncertain {uncertain}。", ""]
    for t, x in tasks.items():
        lines += [f"### {t}", "", f"- 视频：`{x.get('video','不可得')}`；时长 {x.get('video_seconds','不可得')} s；审查帧 {x.get('frames_reviewed','不可得')}。",
                  f"- 结果：{x.get('success','不可得')} / {x.get('termination','不可得')}。", f"- 过程总结：{x.get('process_summary','不可得')}", ""]
        for ev in x.get("events", []):
            lines.append(f"- `{ev.get('category')}` {ev.get('video_time_start_s')}–{ev.get('video_time_end_s')} s；证据帧：{', '.join(ev.get('evidence_frames', []))}；{ev.get('description','')}")
        if not x.get("events"): lines.append("- 未记录到有证据的失败事件。")
        if x.get("uncertain"):
            lines.append(f"- uncertain：{json.dumps(x['uncertain'], ensure_ascii=False)}")
        lines.append("")
    (outdir/"behavior_review.md").write_text("\n".join(lines) + "\n")
    print(json.dumps({"tasks": len(tasks), "total": total, "by_category": totals, "uncertain": uncertain}, ensure_ascii=False))

if __name__ == "__main__":
    main()
