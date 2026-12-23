#!/bin/bash
# v21 moving tutorial: ./run.sh   real server steps + SKIP, hooks of ModeController / WildRenderer, the whole tutorial on the real UI (mouse, touch, gamepad)
set -e
D=$(cd "$(dirname "$0")" && pwd)
LUAU=${LUAU:-/tmp/luau/luau}
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
python3 - "$D" "$W" <<'PY'
import sys, re, subprocess
D, W = sys.argv[1:]; R = D + '/../..'
head = open(R + '/tests/hold/test_server.luau').read().split('-- ownership')[0]
open(W + '/s.luau', 'w').write(head + open(D + '/test_server.luau').read())
subprocess.check_call(['python3', R + '/tests/hold/bundle.py', 'server', W + '/server.luau', W + '/s.luau'])
t = open(R + '/src/StarterPlayer/StarterPlayerScripts/Client/WildRenderer.luau').read()
fn = t[t.index('function WildRenderer.TutorialTarget'):t.index('-- Tutorial: small yellow down-arrows')]
open(W + '/fn.luau', 'w').write('TARGET_FN = function(entries, LANE_HALF, unlockedBiomes)\nlocal WildRenderer = {}\n%s\nreturn WildRenderer\nend\n' % fn)
PY
"$LUAU" "$W/server.luau" | grep -v "BuildBlaster failed\|SHOP CHECK"
python3 "$D/../gundrop/bundle.py" "$W/hooks.luau" "$W/fn.luau" "$D/test_hooks.luau" && "$LUAU" "$W/hooks.luau"
python3 "$D/world.py" "$W/dump.txt" "$W/walls.luau" > /dev/null
python3 "$D/bundle.py" "$W/client.luau" "$W/walls.luau" "$D/test_client.luau" && "$LUAU" "$W/client.luau"
