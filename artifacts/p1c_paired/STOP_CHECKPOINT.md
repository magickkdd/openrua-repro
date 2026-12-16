# P1c STOP CHECKPOINT

Status: STOPPED at Stage 1 (paired-scene infrastructure), hard-stop condition 1.

Reason:
- Full MuJoCo state snapshot/restore works at the privileged state level:
  repeated restores return scene sha256 `5ad2ee37...c03` exactly.
- However, agent-visible initial camera frames differ between A and B even
  when both trials restore the same scene-spec:
  - `pair_lift_A2_seed0/.../frames/000000_agentview.jpg`: `8de9b89c...`
  - `pair_lift_B_seed0/.../frames/000000_agentview.jpg`: `29bc12f7...`
- Therefore the current scene replay does not guarantee identical agent-visible
  initial conditions. Running the 46-trial A/B would violate the plan's
  paired-scene requirement.

Completed before stop:
- B_P1 snapshot: `artifacts/B_P1_snapshot/` and `artifacts/B_P1_native_openrua_*`
- A_baseline package: `artifacts/A_baseline/native_openrua` (restored from git
  commit 95e07f5; controllers sha differs from B_P1; no guarded_move tools)
- evaluator-only scene snapshot/restore RPC added consistently to both
  A_baseline and B native_openrua (`rpc.py`)
- native_runner scene CLI additions (`--scene-spec`, `--save-scene`,
  `--native-root`) only; success/evaluator logic untouched
- no scene truth found in either agent workspace (grep NO_LEAK)
- both A/B results come from original evaluator fields and show success=false

Known files:
- scene spec: `artifacts/p1c_paired/scenes/lift_s0.json`
- scene replay smoke: `artifacts/p1c_scene_check/result.json`
- paired trials: `artifacts/p1c_paired/pair_lift_A_seed0`,
  `pair_lift_A2_seed0`, `pair_lift_B_seed0`

Next work if resumed:
1. Make the recorder emit a fresh post-restore camera frame before the agent
   starts, or move recording to begin after restoration.
2. Investigate whether robosuite/robosuite-model camera randomization or
   `mjSTATE_FULLPHYSICS` omits render-relevant state. If agent-visible frames
   still differ, capture a privileged initial-scene bundle including all
   render-relevant RNG/state and restore it before recording.
3. Re-run the minimum A/B initial-state check. Only after byte-identical or
   demonstrably equivalent initial observations should the 46-trial A/B start.

Do not proceed to formal A/B with the current replay mechanism.
