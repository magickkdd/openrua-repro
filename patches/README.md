# Native adaptation notes and patches

Upstream references (large/unmodified repositories are not vendored):
- OpenRUA: https://github.com/terminalworld/OpenRUA (v0.33.3; upstream main commit `429a0ea029973a9ee91b92a76b669a70ee3ff42d` queried 2026-12-16; `capbench.yaml` sha256 `0bdc1a8c4da6295abe3ca15568c9f626a57bc711d0953b5f5d74291df9b00d0e`)
- CaP-X: https://github.com/capgym/cap-x commit `53e9966d7a8e2fa7494676772bccc35280f5c0ed`
- robosuite fork: https://github.com/uynitsuj/robosuite commit `97292732ed909ac3ae116579fb768607034a4dbd` (1.5.1)
- sam3 fork: https://github.com/Max-Fu/sam3 commit `6fe87d64a5beb9084923d7a9e002741178635b09`

Source transport and restoration:
- GitHub git/codeload transport failed from the workstation (HTTP/2 framing / empty reply / timeout); OpenRUA was retrieved via the jsDelivr CDN snapshot of `terminalworld/OpenRUA@main`.
- Missing CLI/config support modules were restored from the same CDN (`openrua/config/inputs.py`, `openrua/config/projects.py`, `openrua/sandbox/project.py`, CLI helper modules, `openrua/configs/cameras/openrua-sim.yaml`, etc.).
- CDN 301 redirect stubs were replaced with real upstream documents (notably `openrua/sandbox/workspace/docs/30-action.md`, 138 bytes -> 6712 bytes). The final `native_openrua` tree has zero redirect stubs and zero zero-byte Python files.
- `native_openrua/openrua/` is the modified OpenRUA runtime package used for the native bridge, workspace seeding, and config composition. Upstream UI/docs/tests/examples and benchmark tarballs are not vendored here.

Patches:
1. `moveit_pgid.patch` - in `openrua/robot/sim/bridge/main.py`, launch MoveIt `ros2 launch` in its own process group and `killpg` on shutdown so `move_group`/`robot_state_publisher` do not become orphan processes. No task, controller, observation or success-predicate semantics were changed.
2. `openrua_cli_trim.patch` - in `openrua/cli/commands/__init__.py`, trim command registration to non-container commands needed in the native runtime.
3. `workspace_30action_restored.patch` - restores the official complete 6712-byte workspace action document from the CDN redirect stub.
