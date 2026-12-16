#!/usr/bin/env python3
"""Build expanded evaluation tables from existing quick runs + new four runs."""
from __future__ import annotations
import csv, json, math, statistics
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parent
TASKS = [
    ("capbench_lift", ROOT/"runs/official_lift/trials/capbench_lift-0/seed0", "quick_existing"),
    ("capbench_stack", ROOT/"runs/official_stack/trials/capbench_stack-0/seed0", "quick_existing"),
    ("capbench_nut", ROOT/"runs/official_nut/trials/capbench_nut-0/seed0", "quick_existing"),
    ("capbench_restack", ROOT/"runs/expanded_capbench_restack/trials/capbench_restack-0/seed0", "expanded_new"),
    ("capbench_wipe", ROOT/"runs/expanded_capbench_wipe/trials/capbench_wipe-0/seed0", "expanded_new"),
    ("capbench_twoarm_lift", ROOT/"runs/expanded_capbench_twoarm_lift/trials/capbench_twoarm_lift-0/seed0", "expanded_new"),
    ("capbench_handover", ROOT/"runs/expanded_capbench_handover/trials/capbench_handover-0/seed0", "expanded_new"),
]
CATEGORIES = ["empty_grasp","drop_or_slip","placement_or_insertion_failure",
              "free_arm_irrelevant_motion","unplanned_handover",
              "collision_or_unintended_contact","other_visible_failure"]

def parse_ts(x):
    if not x: return None
    try: return datetime.fromisoformat(x.replace("Z", "+00:00")).timestamp()
    except Exception: return None

def pct(vals, q):
    vals=sorted(float(v) for v in vals if v is not None)
    if not vals: return None
    k=max(1, min(len(vals), int(math.ceil(q*len(vals)))))
    return vals[k-1]

def wilson(n, N, z=1.96):
    if N == 0: return [None, None]
    p=n/N; den=1+z*z/N
    centre=(p+z*z/(2*N))/den
    half=z*math.sqrt(p*(1-p)/N+z*z/(4*N*N))/den
    return [max(0.0, centre-half), min(1.0, centre+half)]

def parse_rollout(path: Path):
    if not path.exists():
        return {"available": False, "turns": [], "tool_seconds": [], "model_latency_s": []}
    rows=[]
    for line in path.read_text(errors="replace").splitlines():
        try: r=json.loads(line)
        except Exception: continue
        ts=parse_ts(r.get("timestamp")); pl=r.get("payload") or {}
        if ts is not None: rows.append((ts, pl))
    start=rows[0][0] if rows else None
    calls=[]; calls_by_id={}; outputs={}
    for ts, pl in rows:
        typ=pl.get("type")
        if typ=="function_call":
            cid=pl.get("call_id"); rec={"call_id":cid,"name":pl.get("name"),"call_ts":ts,
                                        "model_latency_s":None,"tool_seconds":None}
            calls.append(rec); calls_by_id[cid]=rec
        elif typ=="function_call_output":
            cid=pl.get("call_id"); outputs[cid]=ts
            if cid in calls_by_id:
                rec=calls_by_id[cid]; rec["output_ts"]=ts
                rec["tool_seconds"]=round(max(0.0,ts-rec["call_ts"]),3)
    # Model latency: previous tool output (or session start) -> this model tool-call response.
    last_anchor=start
    for rec in calls:
        if rec["call_ts"] is not None and last_anchor is not None:
            rec["model_latency_s"]=round(max(0.0,rec["call_ts"]-last_anchor),3)
        out=outputs.get(rec["call_id"])
        if out is not None: last_anchor=out
    turns=[]
    for i,rec in enumerate(calls,1):
        turns.append({"turn":i,"tool":rec.get("name"),"model_latency_s":rec.get("model_latency_s"),
                      "tool_seconds":rec.get("tool_seconds"),"call_timestamp":rec.get("call_ts")})
    return {"available":True,"start_timestamp":start,"turns":turns,
            "tool_seconds":[r["tool_seconds"] for r in calls if r["tool_seconds"] is not None],
            "model_latency_s":[r["model_latency_s"] for r in calls if r["model_latency_s"] is not None],
            "tool_call_count":len(calls)}

def evaluate_task(task, trial, source):
    result_path=trial/"result.json"
    d=json.loads(result_path.read_text()) if result_path.exists() else {}
    rollout=parse_rollout(trial/"rollout.jsonl")
    steps=d.get("steps_total")
    sim_s=round(float(steps)*0.05,3) if isinstance(steps,(int,float)) else None
    usage=(d.get("operator_meta") or {}).get("usage") or {}
    rollout_usage=(d.get("operator_meta") or {}).get("rollout",{}).get("usage") or {}
    total_tokens=rollout_usage.get("total_tokens") or (usage.get("input_tokens",0)+usage.get("output_tokens",0) or None)
    nums=rollout.get("model_latency_s") or []
    tool=rollout.get("tool_seconds") or []
    return {
        "task": task, "source": source, "trial_dir": str(trial.relative_to(ROOT)),
        "result_path": str(result_path.relative_to(ROOT)) if result_path.exists() else None,
        "success": bool(d.get("success",False)) if d else None,
        "score": 1.0 if d.get("success") else 0.0 if d else None,
        "end_reason": d.get("termination") or None,
        "episode_wall_seconds": d.get("wall_seconds"),
        "agent_wall_seconds": d.get("agent_wall_seconds"),
        "bridge_start_seconds": d.get("bridge_start_seconds"),
        "decision_turns": (d.get("operator_meta") or {}).get("num_turns"),
        "sim_steps": steps,
        "success_at": d.get("success_at"),
        "tokens_input": usage.get("input_tokens"),
        "tokens_output": usage.get("output_tokens"),
        "tokens_cached": usage.get("cached_input_tokens"),
        "tokens_total": total_tokens,
        "model_latency_median_s": round(statistics.median(nums),3) if nums else None,
        "model_latency_p95_s": round(pct(nums,.95),3) if nums else None,
        "tool_execution_total_s": round(sum(tool),3) if tool else (0.0 if rollout.get("available") else None),
        "tool_execution_median_s": round(statistics.median(tool),3) if tool else None,
        "sim_execution_seconds_est": sim_s,
        "sim_time_method": "steps_total * 0.05 s per control tick (robosuite control_freq=20); estimate, not a separate wall-clock trace" if sim_s is not None else "不可得",
        "rollout_available": rollout.get("available",False),
        "tool_call_count": rollout.get("tool_call_count"),
        "turns": rollout.get("turns",[]),
    }

def main():
    out=ROOT/"expanded_eval"; out.mkdir(exist_ok=True)
    episodes=[evaluate_task(t,p,s) for t,p,s in TASKS]
    for e in episodes:
        video=ROOT/e["trial_dir"]/"run_video.mp4"
        e["video"] = str(video.relative_to(ROOT)) if video.exists() else None
    # Flatten turn metrics.
    with (out/"turn_metrics.csv").open("w",newline="") as f:
        w=csv.DictWriter(f,fieldnames=["task","turn","tool","episode_success","episode_score","end_reason",
                                       "episode_wall_seconds","model_latency_s","tool_seconds",
                                       "sim_execution_seconds_turn","call_timestamp"])
        w.writeheader()
        for e in episodes:
            for r in e["turns"]:
                w.writerow({"task":e["task"],**r,
                            "episode_success":e["success"],"episode_score":e["score"],
                            "end_reason":e["end_reason"],"episode_wall_seconds":e["episode_wall_seconds"],
                            "sim_execution_seconds_turn":None})
    with (out/"episodes.csv").open("w",newline="") as f:
        fields=["task","source","success","score","end_reason","episode_wall_seconds","agent_wall_seconds",
                "decision_turns","sim_steps","tokens_input","tokens_output","tokens_cached","tokens_total",
                "model_latency_median_s","model_latency_p95_s","tool_execution_total_s",
                "tool_execution_median_s","sim_execution_seconds_est","video","trial_dir"]
        w=csv.DictWriter(f,fieldnames=fields,extrasaction="ignore"); w.writeheader()
        for e in episodes: w.writerow(e)
    # Task-level success with Wilson CI, and aggregate duration/latency.
    task_rows=[]
    for task,_,_ in TASKS:
        es=[e for e in episodes if e["task"]==task]
        n=sum(1 for e in es if e["success"]); N=len(es)
        ci=wilson(n,N)
        ds=[e["episode_wall_seconds"] for e in es if e["episode_wall_seconds"] is not None]
        latencies=[r["model_latency_s"] for e in es for r in e["turns"] if r.get("model_latency_s") is not None]
        task_rows.append({"task":task,"n":n,"N":N,"success_rate":n/N if N else None,
                          "ci95_low":ci[0],"ci95_high":ci[1],"episodes":N,
                          "duration_min_s":min(ds) if ds else None,"duration_median_s":statistics.median(ds) if ds else None,
                          "duration_max_s":max(ds) if ds else None,
                          "turn_latency_median_s":round(statistics.median(latencies),3) if latencies else None,
                          "turn_latency_p95_s":round(pct(latencies,.95),3) if latencies else None,
                          "sim_steps":sum(e["sim_steps"] or 0 for e in es),
                          "tokens_total":sum(e["tokens_total"] or 0 for e in es)})
    all_turns=[r["model_latency_s"] for e in episodes for r in e["turns"] if r.get("model_latency_s") is not None]
    all_ds=[e["episode_wall_seconds"] for e in episodes if e["episode_wall_seconds"] is not None]
    all_tokens=sum(e["tokens_total"] or 0 for e in episodes)
    n=sum(1 for e in episodes if e["success"]); N=len(episodes); ci=wilson(n,N)
    aggregate={"n":n,"N":N,"success_rate":n/N if N else None,"ci95_low":ci[0],"ci95_high":ci[1],
               "duration_min_s":min(all_ds) if all_ds else None,"duration_median_s":statistics.median(all_ds) if all_ds else None,
               "duration_max_s":max(all_ds) if all_ds else None,
               "turn_latency_median_s":statistics.median(all_turns) if all_turns else None,
               "tokens_total":all_tokens,"note":"95% CI is Wilson score interval; new tasks n=1 per task, so task-level CI is wide."}
    with (out/"task_summary.json").open("w") as f:
        json.dump({"aggregate":aggregate,"tasks":task_rows,"episodes":episodes},f,ensure_ascii=False,indent=2)
    with (out/"task_summary.csv").open("w",newline="") as f:
        w=csv.DictWriter(f,fieldnames=list(task_rows[0])); w.writeheader(); w.writerows(task_rows)
    # markdown
    lines=["# Expanded evaluation", "",
           "Old three tasks are reused from `runs/official_*`; new four are from `runs/expanded_*`. No old run was rerun.", "",
           "## Overall", "",
           f"- Success: {n}/{N} ({100*n/N:.1f}%), Wilson 95% CI {100*ci[0]:.1f}%–{100*ci[1]:.1f}%.",
           f"- Episode wall time: min {aggregate['duration_min_s']:.1f}s, median {aggregate['duration_median_s']:.1f}s, max {aggregate['duration_max_s']:.1f}s.",
           f"- Model request latency (turn medians): median {aggregate['turn_latency_median_s']:.3f}s." if aggregate['turn_latency_median_s'] is not None else "- Model request latency: 不可得.",
           f"- Total tokens: {all_tokens}.", "",
           "## Per task", "",
           "| task | success | Wilson 95% CI | duration min/median/max (s) | turn latency median/P95 (s) | tokens |",
           "|---|---:|---|---:|---:|---:|"]
    for r in task_rows:
        ci_txt = "{:.1f}%–{:.1f}%".format(100*r["ci95_low"], 100*r["ci95_high"]) if r["ci95_low"] is not None else "不可得"
        dur = "{:.1f}/{:.1f}/{:.1f}".format(r["duration_min_s"], r["duration_median_s"], r["duration_max_s"]) if r["duration_min_s"] is not None else "不可得"
        lat, p95 = r["turn_latency_median_s"], r["turn_latency_p95_s"]
        lines.append("| {} | {}/{} | {} | {} | {} / {} | {} |".format(
            r["task"], r["n"], r["N"], ci_txt, dur,
            lat if lat is not None else "不可得", p95 if p95 is not None else "不可得", r["tokens_total"]))
    lines += ["", "## Per episode", "",
              "| task | success | end reason | wall s | decisions | sim steps | model latency median/P95 s | tool exec s | sim exec est. s | tokens |",
              "|---|---:|---|---:|---:|---:|---:|---:|---:|---:|"]
    for e in episodes:
        lines.append(f"| {e['task']} | {e['success']} | {e['end_reason'] or '不可得'} | {e['episode_wall_seconds'] if e['episode_wall_seconds'] is not None else '不可得'} | {e['decision_turns'] if e['decision_turns'] is not None else '不可得'} | {e['sim_steps'] if e['sim_steps'] is not None else '不可得'} | {e['model_latency_median_s'] if e['model_latency_median_s'] is not None else '不可得'} / {e['model_latency_p95_s'] if e['model_latency_p95_s'] is not None else '不可得'} | {e['tool_execution_total_s'] if e['tool_execution_total_s'] is not None else '不可得'} | {e['sim_execution_seconds_est'] if e['sim_execution_seconds_est'] is not None else '不可得'} | {e['tokens_total'] if e['tokens_total'] is not None else '不可得'} |")
    lines += ["", "Notes: model latency is the interval from the prior tool result (or session start) to the next model tool-call response; tool execution is measured from rollout `function_call` to matching `function_call_output`; simulator time is estimated as `sim_steps × 0.05 s` because the paused-clock bridge does not emit a separate sim-execution timer. Missing values are marked `不可得`. Per-turn simulator execution time is not separable from the paused-clock bridge logs, so `turn_metrics.csv` leaves `sim_execution_seconds_turn` empty; episode totals use the `steps_total x 0.05 s` estimate.", ""]
    (out/"summary.md").write_text("\n".join(lines))
    print(json.dumps({"out":str(out),"episodes":len(episodes),"aggregate":aggregate},ensure_ascii=False))

if __name__=="__main__":
    main()
