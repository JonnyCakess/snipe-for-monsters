#!/bin/bash
# PROJECT TITAN: all 150 monsters walk 10 s and stand 10 s with their real joints (also with joints an importer has turned)
set -e
D=$(cd "$(dirname "$0")" && pwd); LUAU=${LUAU:-/tmp/luau/luau}; W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
python3 "$D/bundle.py" "$W/t.luau" "$D/test_titan.luau"
"$LUAU" -O2 "$W/t.luau" | tee "$W/o"; grep -q ", 0 failed" "$W/o"
python3 "$D/gamebundle.py" "$W/g.luau" "$D/test_game.luau"
"$LUAU" -O2 "$W/g.luau" | tee "$W/o"; grep -q ", 0 failed" "$W/o"
