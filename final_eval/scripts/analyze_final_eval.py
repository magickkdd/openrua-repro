#!/usr/bin/env python3
"""Final paired A/B analysis: 7 suites x 5 scenes, A=original harness, B=P1d G1."""
import json, math, random
from pathlib import Path
from datetime import datetime

ROOT = Path("/media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro")
RUNS = ROOT / "artifacts/final_eval/runs"
OUT = ROOT / "artifacts/final_eval/analysis"
SUITES = ["capbench_nut", "capbench_restack", "capbench_twoarm_lift", "capbench_handover",
          "capbench_lift", "capbench_stack", "capbench_wipe"]
SHORT = {"capbench_nut": "nut", "capbench_restack": "restack", "capbench_twoarm_lift": "twoarm_lift",
         "capbench_handover": "handover", "capbench_lift": "lift", "capbench_stack": "stack",
         "capbench_wipe": "wipe"}


def pct(xs, q):
    if not xs:
        return None
    xs = sorted(xs)
    k = (len(xs) - 1) * q
    lo, hi = math.floor(k), math.ceil(k)
    if lo == hi:
        return xs[int(k)]
    return xs[lo] * (hi - k) + xs[hi] * (k - lo)


def parse_time(s):
    return datetime.fromisoformat(s.replace("Z", "+00:00"))


def rollout_metrics(tdir):
    p = tdir / "rollout.jsonl"
    ev = []
    usage = None
    if p.exists():
        for line in p.open(errors="ignore"):
            line = line.strip()
            if not line.startswith("{"):
                continue
            try:
                d = json.loads(line)
            except Exception:
                continue
            try:
                t = parse_time(d["timestamp"])
            except Exception:
                continue
            ev.append((t, d))
            pl = d.get("payload") or {}
            if d.get("type") == "event_msg" and pl.get("type") == "token_count":
                u = (pl.get("info") or {}).get("total_token_usage")
                if u:
                    usage = u
    calls = {}
    tool = []
    decisions = 0
    out_idx = []
    for i, (t, d) in enumerate(ev):
        pl = d.get("payload") or {}
        if d.get("type") != "response_item":
            continue
        ty = pl.get("type")
        if ty == "function_call":
            decisions += 1
            if pl.get("call_id"):
                calls[pl["call_id"]] = t
        elif ty == "function_call_output":
            t0 = calls.pop(pl.get("call_id"), None)
            if t0 is not None:
                tool.append(max(0.0, (t - t0).total_seconds()))
            out_idx.append(i)
    lat = []
    for i in out_idx:
        for j in range(i + 1, len(ev)):
            d = ev[j][1]
            pl = d.get("payload") or {}
            if d.get("type") == "response_item" and pl.get("type") in ("reasoning", "message", "function_call"):
                lat.append(max(0.0, (ev[j][0] - ev[i][0]).total_seconds()))
                break
    return {"decisions": decisions, "tool_time_median": pct(tool, 0.5), "tool_time_p95": pct(tool, 0.95),
            "model_latency_median": pct(lat, 0.5), "model_latency_p95": pct(lat, 0.95),
            "model_latency_n": len(lat), "tool_calls_timed": len(tool), "usage": usage}


def mcnemar_exact(b, c):
    n = b + c
    if n == 0:
        return 1.0
    k = min(b, c)
    tail = sum(math.comb(n, i) for i in range(k + 1)) / (2 ** n)
    return min(1.0, 2 * tail)


def bootstrap_ci(pairs, seed=0, n=10000):
    rnd = random.Random(seed)
    diffs = []
    for _ in range(n):
        s = [pairs[rnd.randrange(len(pairs))] for _ in range(len(pairs))]
        diffs.append(sum(x[1] - x[0] for x in s) / len(s))
    diffs.sort()
    return diffs[int(0.025 * n)], diffs[int(0.975 * n) - 1]


def med(xs):
    xs = [x for x in xs if x is not None]
    return pct(xs, 0.5) if xs else None


def mean(xs):
    xs = [x for x in xs if x is not None]
    return sum(xs) / len(xs) if xs else None


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    rows = []
    missing = []
    for suite in SUITES:
        for idx in range(5):
            d = RUNS / suite / f"scene_{idx}"
            pp = d / "pair_result.json"
            if not pp.exists():
                missing.append(f"{suite}/scene_{idx}")
                continue
            pair = json.loads(pp.read_text())
            if pair.get("pair_infra_failed"):
                missing.append(f"{suite}/scene_{idx} (infra)")
                continue
            for tag in ("A", "B"):
                r = pair.get(tag)
                if r is None:
                    missing.append(f"{suite}/scene_{idx}/{tag} missing")
                    continue
                rm = rollout_metrics(d / tag)
                row = dict(r)
                row.update({k: rm[k] for k in ("decisions", "tool_time_median", "tool_time_p95",
                                               "model_latency_median", "model_latency_p95",
                                               "model_latency_n", "tool_calls_timed")})
                if rm.get("usage"):
                    row["tokens_final"] = rm["usage"]
                rows.append(row)
    (OUT / "episodes.json").write_text(json.dumps(rows, indent=1, ensure_ascii=False))
    lines = ["# Final paired evaluation", ""]
    overall_pairs = []
    summary = {}
    for suite in SUITES:
        srows = [r for r in rows if r["suite"] == suite]
        A = {r["scene_idx"]: r for r in srows if r["tag"] == "A"}
        B = {r["scene_idx"]: r for r in srows if r["tag"] == "B"}
        idxs = sorted(set(A) & set(B))
        pairs = [(1 if A[i]["success"] else 0, 1 if B[i]["success"] else 0) for i in idxs]
        overall_pairs += pairs
        b = sum(1 for a, bb in pairs if not a and bb)
        c = sum(1 for a, bb in pairs if a and not bb)
        sa = sum(a for a, _ in pairs); sb = sum(bb for _, bb in pairs)
        s = {"n": len(pairs), "A_success": sa, "B_success": sb, "diff": (sb - sa) / len(pairs) if pairs else None,
             "b": b, "c": c, "p_mcnemar": mcnemar_exact(b, c) if pairs else None}
        for arm, group in (("A", A), ("B", B)):
            sel = [group[i] for i in idxs if i in group]
            for key in ("steps_total", "decisions", "wall_seconds", "first_motion_seconds", "model_latency_median"):
                s[f"{arm}_{key}_median"] = med([r.get(key) for r in sel])
            s[f"{arm}_tokens_median"] = med([(r.get("tokens_final") or {}).get("total_tokens") or
                                             (r.get("tokens") or {}).get("total_tokens") for r in sel])
            s[f"{arm}_gm_calls"] = sum((r.get("ops_counts") or {}).get("guarded_move", 0) for r in sel)
        summary[suite] = s
        if not pairs:
            lines.append(f"## {SHORT[suite]}")
            lines.append("- no completed pairs yet")
            lines.append("")
            continue
        lines.append(f"## {SHORT[suite]}")
        lines.append(f"- pairs={len(pairs)} A={sa}/{len(pairs)} B={sb}/{len(pairs)} diff={s['diff']:+.2f} b={b} c={c} McNemar p={s['p_mcnemar']:.3f}")
        lines.append(f"- steps median A/B: {s['A_steps_total_median']}/{s['B_steps_total_median']}; "
                     f"decisions: {s['A_decisions_median']}/{s['B_decisions_median']}; "
                     f"wall s: {s['A_wall_seconds_median']}/{s['B_wall_seconds_median']}; "
                     f"first motion s: {s['A_first_motion_seconds_median']}/{s['B_first_motion_seconds_median']}")
        for i in idxs:
            a = A[i]; bb = B[i]
            lines.append(f"  - scene_{i}: A={'S' if a['success'] else 'F'} B={'S' if bb['success'] else 'F'} "
                         f"(A steps {a['steps_total']}, B steps {bb['steps_total']}, "
                         f"A gm {a['ops_counts']['guarded_move']}, B gm {bb['ops_counts']['guarded_move']})")
        lines.append("")
    n = len(overall_pairs)
    b = sum(1 for a, bb in overall_pairs if not a and bb)
    c = sum(1 for a, bb in overall_pairs if a and not bb)
    sa = sum(a for a, _ in overall_pairs); sb = sum(bb for _, bb in overall_pairs)
    lo, hi = bootstrap_ci(overall_pairs) if overall_pairs else (None, None)
    overall = {"n": n, "A_success": sa, "B_success": sb, "diff": (sb - sa) / n if n else None,
               "b": b, "c": c, "mcnemar_p": mcnemar_exact(b, c) if n else None,
               "bootstrap_ci95": [lo, hi]}
    if n:
        lines.insert(1, f"Overall: n={n} A={sa} B={sb} diff={(sb-sa)/n:+.3f} b={b} c={c} "
                        f"McNemar p={overall['mcnemar_p']:.3f} bootstrap95=[{lo:+.3f},{hi:+.3f}]")
    else:
        lines.insert(1, "Overall: no completed pairs yet")
    failed_motion = [r for r in rows if not r["success"] and (r.get("steps_total") or 0) == 0]
    overall["episodes_zero_step"] = len(failed_motion)
    overall["guarded_move_calls_B"] = sum((r.get("ops_counts") or {}).get("guarded_move", 0)
                                          for r in rows if r["tag"] == "B")
    overall["missing"] = missing
    (OUT / "summary.json").write_text(json.dumps({"overall": overall, "per_suite": summary}, indent=1))
    lines.append(f"Missing pairs: {len(missing)}")
    for m in missing:
        lines.append(f"- {m}")
    (OUT / "RESULTS.md").write_text("\n".join(lines) + "\n")
    print("\n".join(lines[:4]))
    print("missing", missing)


if __name__ == "__main__":
    main()