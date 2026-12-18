#!/usr/bin/env python3
"""P4 single-arm formal runner: one episode, agent calls the P4 skill."""
from __future__ import annotations
import argparse, json, os, re, shutil, signal, subprocess, sys, time
from datetime import datetime
from pathlib import Path
ROOT = Path("/media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro")
sys.path.insert(0, str(ROOT)); sys.path.insert(0, str(ROOT/"native_openrua"))
import native_runner as nr
from openrua.sandbox import workspace as ows
PROVIDER = dict(nr.PROVIDER)
INFRA_PAT = re.compile(r"Concurrency limit exceeded|servers are currently overloaded|Upstream authentication failed|503 Service Unavailable|Service temporarily unavailable|502 Bad Gateway|504 Gateway Timeout", re.I)

def P4_PROMPT(task):
    return f"""You are controlling a Franka robot. This trial uses the P4 geometry-guided skill harness.

Run EXACTLY ONE command to perform the task, then read its output:

  python3 tools/skills/p4_manipulate.py --task {task} --out results/p4

That tool does all camera perception, geometric reconstruction, inverse kinematics,
motion execution, gripper control, closed-loop verification and recovery. It writes
results/p4/result.json and results/p4/receipt.jsonl.

After it returns, read results/p4/result.json. If "ok" is true, the skill reports the
task stage completed; reply concisely and finish. If "ok" is false, you may retry the
same command at most once (a fresh skill run re-observes the scene), then finish.

Do NOT move the robot manually. Do NOT write plan.json. Do NOT call guarded_move.py,
ik_move.py, gripper_cmd.py, fjt_send.py, cam_snap.py or skill_runner.py. The only
authorized motion path is the p4_manipulate.py skill above.
"""

def walk(o):
    if isinstance(o, dict):
        yield o
        for v in o.values(): yield from walk(v)
    elif isinstance(o, list):
        for v in o: yield from walk(v)

def seed_workspace(template_dir: Path, cfg: dict, dest: Path):
    nr.NATIVE = ROOT/"native_openrua"
    shutil.rmtree(dest, ignore_errors=True)
    shutil.copytree(template_dir/"workspace", dest, ignore=shutil.ignore_patterns("__pycache__","*.pyc"))
    ows.write_machine_manifest(cfg, dest/"machine.yaml")

def run_agent_p4(trial_dir: Path, workspace: Path, prompt: str, max_wall_min: float, env: dict, codex_home: Path):
    (trial_dir/"prompt.txt").write_text(prompt)
    transcript = trial_dir/"transcript.jsonl"; stderr_path = trial_dir/"agent_stderr.log"
    cmd = ["codex","exec","--profile",PROVIDER["provider"],"--json","--skip-git-repo-check",
           "--dangerously-bypass-approvals-and-sandbox","-C",str(workspace),"--model",PROVIDER["model"],
           "-c",f'model_reasoning_effort="{PROVIDER["reasoning_effort"]}"',"-c",f'model_provider="{PROVIDER["provider"]}"',
           "-c",'web_search="disabled"',"-c","features.apps=false","-c","check_for_update_on_startup=false", prompt]
    (trial_dir/"agent_command.json").write_text(json.dumps(cmd, ensure_ascii=False, indent=2))
    t0=time.time()
    with open(transcript,"w") as out, open(stderr_path,"w") as err:
        proc=subprocess.Popen(cmd,cwd=str(workspace),env=env,stdout=out,stderr=err,text=True,start_new_session=True)
        try:
            rc=proc.wait(timeout=max_wall_min*60.0); termination="agent_finished" if rc==0 else f"agent_exit_{rc}"
        except subprocess.TimeoutExpired:
            termination="wall_clock"
            try: os.killpg(proc.pid, signal.SIGTERM)
            except Exception: pass
            try: proc.wait(timeout=15)
            except Exception:
                try: os.killpg(proc.pid, signal.SIGKILL)
                except Exception: pass
                try: proc.wait(timeout=10)
                except Exception: pass
            rc=proc.returncode
    wall=time.time()-t0
    rollout=nr.collect_rollout(codex_home, trial_dir); parsed=nr.parse_transcript(transcript)
    rollout_info=nr.parse_rollout(rollout) if rollout else {"exists":False}
    nr.write_commands_and_ops(trial_dir, parsed)
    return {"rc":rc,"termination":termination,"wall_seconds":round(wall,3),"parsed":parsed,"rollout":rollout_info,
            "agent_final_message":parsed["messages"][-1] if parsed["messages"] else ""}

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("--suite",required=True); ap.add_argument("--task",required=True)
    ap.add_argument("--scene-idx",type=int,required=True)
    ap.add_argument("--scenes-dir",default=str(ROOT/"artifacts/final_eval/scenes"))
    ap.add_argument("--out",required=True); ap.add_argument("--domain",type=int,required=True)
    ap.add_argument("--max-wall-min",type=float,default=20); ap.add_argument("--tag",default="P4_geometry_v1")
    args=ap.parse_args()
    out=Path(args.out).resolve(); out.mkdir(parents=True,exist_ok=True)
    scene=json.loads((Path(args.scenes_dir)/args.suite/f"scene_{args.scene_idx}.json").read_text())
    scene["scene_idx"]=args.scene_idx
    cfg=nr.compose_config(args.suite); nr.write_config_files(out,cfg)
    env,_=nr.make_envs(args.domain)
    key=os.environ.get("SPACETIME_API_KEY","").rstrip("\r\n"); env["SPACETIME_API_KEY"]=key
    (out/"tmp").mkdir(exist_ok=True); (out/"roslog").mkdir(exist_ok=True)
    env["TMPDIR"]=str(out/"tmp"); env["TMP"]=str(out/"tmp"); env["TEMP"]=str(out/"tmp"); env["ROS_LOG_DIR"]=str(out/"roslog")
    ws=out/f"workspace_{args.tag}"; seed_workspace(ROOT/"artifacts/final_eval/template_P4", cfg, ws)
    tdir=out/args.tag; tdir.mkdir(parents=True,exist_ok=True); ch=tdir/"codex-home"; ch.mkdir(exist_ok=True)
    nr.write_codex_config(ch, PROVIDER); env["CODEX_HOME"]=str(ch)
    proc,logf,boot=nr.start_bridge(args.suite,out/"config.yaml",out,args.domain,env,record=True,record_every=4,timeout=500)
    row={"tag":args.tag,"suite":args.suite,"task":args.task,"scene_idx":scene.get("scene_idx"),
         "scene_sha256":scene.get("sha256"),"method":"P4_geometry"}
    try:
        time.sleep(4)
        nr.rpc(proc,{"id":900,"cmd":"record_prefix","prefix":f"{args.suite}_s{scene.get('scene_idx')}_{args.tag}"},timeout=60)
        restore=nr.rpc(proc,{"id":902,"cmd":"scene_restore",**scene,"render_warmup_frames":64},timeout=240)
        obs=nr.rpc(proc,{"id":903,"cmd":"scene_observe","cameras":["agentview","robot0_eye_in_hand"],"warmup_frames":64},timeout=240)
        row["readback_match"]=restore.get("readback_sha256")==scene.get("sha256")
        t0=time.time()
        info=run_agent_p4(tdir, ws, P4_PROMPT(args.task), args.max_wall_min, env, ch)
        succ=nr.rpc(proc,{"id":910,"cmd":"success"},timeout=120); steps=nr.rpc(proc,{"id":911,"cmd":"steps"},timeout=60)
        res=ws/"results"/"p4"/"result.json"
        skill_res=None
        if res.exists():
            try: skill_res=json.loads(res.read_text())
            except Exception: pass
        row.update({"success":bool(succ.get("success",False)),"success_at":succ.get("success_at"),
            "steps_total":steps.get("steps"),"wall_seconds":round(time.time()-t0,3),
            "agent_wall_seconds":info.get("wall_seconds"),"termination":info.get("termination"),
            "num_turns":(info.get("rollout") or {}).get("token_count_events"),
            "num_commands":len((info.get("parsed") or {}).get("commands",[])),
            "tokens":((info.get("rollout") or {}).get("usage") or {}),
            "skill_result":skill_res})
        (tdir/"result.json").write_text(json.dumps(row,indent=1,ensure_ascii=False))
        print(json.dumps({k:row[k] for k in ("tag","suite","task","scene_idx","success","steps_total","wall_seconds","termination")},ensure_ascii=False),flush=True)
    finally:
        nr.stop_bridge(proc,logf)

if __name__=="__main__": main()
