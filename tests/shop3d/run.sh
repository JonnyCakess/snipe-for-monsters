#!/bin/bash
# v15 3D shop items: builders, camera fit, fallback, visibility, tiers, open/close leaks, purchases (mocked Roblox GUI)
set -e
D=$(cd "$(dirname "$0")" && pwd)
LUAU=${LUAU:-/tmp/luau/luau}
python3 - "$D" <<'PY'
import sys, os
D = sys.argv[1]
sys.path.insert(0, D + '/../../research/renderer/gui')
import gui_render as G
os.replace(G.bundle(D + '/../../src', D + '/test_shop3d.luau', 1280, 720, 'rich', False), '/tmp/sfm_shop3d_test.luau')
PY
"$LUAU" /tmp/sfm_shop3d_test.luau
