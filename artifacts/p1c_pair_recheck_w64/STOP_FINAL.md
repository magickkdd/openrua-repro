# P1c first-observation consistency report

Status: STOPPED. Do NOT enter Stage 2 (46-trial A/B).

## Root cause
- MuJoCo full-physics state replay is reliable: `scene_restore` and repeated snapshots return the same sha256.
- The original recording wrote the same `000000_*.jpg` on preflight reset and again on restore, so A/B had different numbers/order of frame-0 writes and different final JPEGs.
- Added render warmup and a deterministic post-restore frame write. Warmup stabilizes each variant internally, but A/B still differ systematically in RGB and depth hashes.
- Likely remaining source: A/B use different native roots (P1 vs pre-P1 controllers/tools/docs). Confirmed resource files from cap-x/capbench config are identical; only the intended P1 files and pycache differ. The controller difference should not change physics state (state hash is identical), but it changes bridge reset/refresh side effects and thus agent-visible render synchronization. Exact causal link is 待核对.
- TF fingerprint is 不可得: `engine.body_pose` in this robosuite version does not match the assumed 2-value return; scene_observe records the error rather than fabricating TF.
- Depth is now obtained from `engine.render(..., depth=True)`, stable, but A/B depth hashes still differ.

## Changes made
- `native_openrua/openrua/robot/sim/bridge/rpc.py` and A_baseline copy: `scene_restore` now performs configurable `render_warmup_frames`, calls `on_reset`, then records one post-restore frame; provenance includes warmup count and render_call_count.
- Added evaluator-only `scene_observe` RPC returning RGB hash, depth hash, joint_state, TF error/camera_info, and original success predicate result; not reachable from agent workspace.
- No P1 tool logic, success predicate, evaluator, task config, or oracle/benchmark access paths were changed.

## Paired recheck table (3 scene specs × A/B × 2 restores, warmup=64)

| variant | scene | rep | physical sha | agentview RGB | wrist RGB | agentview depth | success |
|---|---|---:|---|---|---|---|---|
| A | scene_0 | 0 | 5ad2ee37b81e | 043783add64c | f9b35ab06e27 | e6bd2ba8ca0a | False |
| A | scene_0 | 1 | 5ad2ee37b81e | 043783add64c | f9b35ab06e27 | e6bd2ba8ca0a | False |
| A | scene_1 | 0 | 5ad2ee37b81e | 198ec9a4068d | f9b35ab06e27 | e6bd2ba8ca0a | False |
| A | scene_1 | 1 | 5ad2ee37b81e | 043783add64c | f9b35ab06e27 | e6bd2ba8ca0a | False |
| A | scene_2 | 0 | 5ad2ee37b81e | 043783add64c | f9b35ab06e27 | e6bd2ba8ca0a | False |
| A | scene_2 | 1 | 5ad2ee37b81e | 043783add64c | f9b35ab06e27 | e6bd2ba8ca0a | False |
| B | scene_0 | 0 | 5ad2ee37b81e | 3f75f7ee33e7 | 0e2b21a40d65 | a1b43fcf6fdd | False |
| B | scene_0 | 1 | 5ad2ee37b81e | 3f75f7ee33e7 | 0e2b21a40d65 | a1b43fcf6fdd | False |
| B | scene_1 | 0 | 5ad2ee37b81e | 3f75f7ee33e7 | 0e2b21a40d65 | a1b43fcf6fdd | False |
| B | scene_1 | 1 | 5ad2ee37b81e | 3f75f7ee33e7 | 0e2b21a40d65 | a1b43fcf6fdd | False |
| B | scene_2 | 0 | 5ad2ee37b81e | 3f75f7ee33e7 | 0e2b21a40d65 | a1b43fcf6fdd | False |
| B | scene_2 | 1 | 5ad2ee37b81e | 3f75f7ee33e7 | 0e2b21a40d65 | a1b43fcf6fdd | False |

## Standard
- Required: same scene spec => identical physical state and identical agent-visible first observation (RGB + depth; joint_state/TF where available).
- Observed: physical state identical; joint_state stable; RGB/depth differ between A/B; A had one unstable RGB observation at scene_1 rep0 even with warmup=64.
- No pixel-level tolerance is adopted: task decisions depend on fine geometry and color; a made-up tolerance would be unjustified.

## Decision
NOT ALLOWED to enter Stage 2. Paired initial observations are not equivalent.

## Workspace leakage
- Previous A/B checks: `grep -RIl 'state_b64|scene_snapshot|scene_restore'` in both workspaces => NO_LEAK.
- scene_observe is evaluator-only and not seeded into workspace.

## Artifacts
- `artifacts/p1c_pair_recheck/results.json` (warmup=8)
- `artifacts/p1c_pair_recheck_w64/results.json` (warmup=64, final)
- `artifacts/p1c_paired/STOP_CHECKPOINT.md` (previous stop)
- `artifacts/p1c_pair_recheck_w64.py`, `artifacts/p1c_pair_recheck.py`
