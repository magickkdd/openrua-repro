import json, subprocess, sys
from pathlib import Path
FE=Path("/media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro/artifacts/final_eval")
REPO=Path("/media/ubuntu/504ff5d5-0368-471d-8c13-c62e40c733e71/czx-station/openrua_repro/upload_staging/github_repo")
PY=sys.executable
SCENES=[("capbench_nut",i) for i in range(5)]+[("capbench_restack",0),("capbench_restack",2)]+[("capbench_stack",0),("capbench_stack",3)]+[("capbench_wipe",3),("capbench_wipe",4)]
def run(cmd):
    r=subprocess.run(cmd,stdin=subprocess.DEVNULL,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
    print(r.stdout.strip()[-300:])
    if r.returncode: raise SystemExit(f"FAIL {cmd}")
for suite,idx in SCENES:
    short=suite.replace("capbench_","")
    # A baseline
    ad=REPO/f"final_eval/runs/{suite}/scene_{idx}/A"
    ar=json.load(open(ad/"result.json"))
    an=f"A_{short}_s{idx}_{'success' if ar.get('success') else 'failure'}.mp4"
    run([PY,str(FE/"compose_a_demo.py"),"--run-dir",str(ad),"--out",str(FE/"p4_demos_final"/an)])
    # P4
    if suite=="capbench_stack" and idx==0:
        pd=FE/"p4_ab_runs_v4b/capbench_stack_s0"; tag="P4_geometry_v4b"
    else:
        pd=FE/f"p4_ab_runs_v4/{suite}_s{idx}"; tag="P4_geometry_v4"
    pr=json.load(open(pd/tag/"result.json"))
    pn=f"P4_{short}_s{idx}_{'success' if pr.get('success') else 'failure'}.mp4"
    run([PY,str(FE/"compose_p4_demo.py"),"--run-dir",str(pd),"--tag",tag,"--out",str(FE/"p4_demos_final"/pn),"--fps","10"])
print("DONE")
