#!/usr/bin/env bash
# auto-extracted from transcript.jsonl (shell commands; file_change not included)

# openrua op 0
pwd && rg --files -g 'AGENTS.md' -g 'README*' -g '*.md' -g '*.py' -g '*.sh' -g '*.yaml' -g '*.json' | head -200

# openrua op 1
cat README.md && printf '\n--- MACHINE ---\n' && cat docs/10-machine.md && printf '\n--- PERCEPTION ---\n' && cat docs/20-perception.md && printf '\n--- ACTION ---\n' && cat docs/30-action.md && printf '\n--- PATTERNS ---\n' && cat docs/40-patterns.md && printf '\n--- TOOLS ---\n' && cat tools/README.md && printf '\n--- CONFIG ---\n' && cat machine.yaml

# openrua op 2
sed -n '1,140p' machine.yaml; printf '\n--- ACTION DOC ---\n'; sed -n '1,240p' docs/30-action.md; printf '\n--- TOOL HELP ---\n'; for f in tools/perception/cam_snap.py tools/perception/px2world.py tools/action/ik_move.py tools/action/gripper_cmd.py tools/action/guarded_move.py; do echo "--- $f"; sed -n '1,220p' "$f"; done; printf '\n--- GRAPH ---\n'; ros2 topic list

# openrua op 3
python3 tools/perception/cam_snap.py --help; python3 tools/action/ik_move.py --help; python3 tools/action/gripper_cmd.py --help; ros2 action list; sed -n '1,220p' tools/perception/cam_snap.py; sed -n '1,220p' tools/action/ik_move.py; sed -n '1,180p' tools/action/gripper_cmd.py

# openrua op 4
python3 tools/perception/cam_snap.py birdview /tmp/bird.png --timeout 20 && python3 tools/perception/cam_snap.py sideview /tmp/side.png --timeout 20 && file /tmp/bird.png /tmp/side.png && (chafa -f symbols -s 100x40 /tmp/bird.png 2>/dev/null || jp2 -i /tmp/bird.png -o /tmp/bird.txt 2>/dev/null || true)

# openrua op 5
command -v chafa viu img2txt jp2 catimg viu tesseract; sed -n '1,180p' tools/perception/px2world.py; sed -n '1,130p' tools/action/ik_move.py; ros2 topic echo /joint_states --once
