#!/usr/bin/env bash
# Runs every automated check. Usage: GODOT=/path/to/godot tools/run_tests.sh
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
echo "== unit + smoke tests"
"$GODOT" --headless --path . --script res://tests/run_tests.gd
echo "== effect looks on and off"
"$GODOT" --headless --path . res://tools/effect_shots.tscn -- --check | grep "EFFECT CHECK"
echo "== in-engine end-to-end loop"
"$GODOT" --headless --path . -- --e2e | grep -E "E2E"
echo "== 10 s world run"
"$GODOT" --headless --path . -- --smoke-run=10 | grep "SMOKE RUN OK"
