#!/bin/bash
# Playtest review: ./run.sh       server fixes + odds test on the real server code
#                  ./run.sh sim   economy simulation (HOURS=160 SEEDS=5) -> research/balance_v16.csv + chart
set -e
D=$(cd "$(dirname "$0")" && pwd)
LUAU=${LUAU:-/tmp/luau/luau}
if [ "$1" = sim ]; then exec python3 "$D/report.py"; fi
python3 - "$D" <<'PY'
import sys
D = sys.argv[1]; S = D + '/../../src/'
out = ['SOURCES = {}']
for f in ['ReplicatedStorage/Shared/%s.luau' % n for n in ('Config', 'Net', 'Odds')] + ['ServerScriptService/Server/%sService.luau' % n for n in ('Game', 'Data')] + ['ServerScriptService/Server/Guide.luau', 'ServerScriptService/Server/HoldService.luau'] + ['StarterPlayer/StarterPlayerScripts/Client/PadSigns.luau']:
    out.append('SOURCES["%s"] = [=====[\n%s]=====]' % (f, open(S + f).read()))
out += [open(D + '/../eggs/mock_server.luau').read(), open(D + '/test_fixes.luau').read()]
open('/tmp/sfm_fixes.luau', 'w').write('\n'.join(out))
PY
"$LUAU" /tmp/sfm_fixes.luau
python3 - "$D" <<'PY'
import sys, os
D = sys.argv[1]
sys.path.insert(0, D + '/../../research/renderer/gui')
import gui_render as G
for t in ('shop_policy', 'guide_hud'):
    os.replace(G.bundle(D + '/../../src', D + '/test_%s.luau' % t, 1280, 720, 'rich', False), '/tmp/sfm_%s.luau' % t)
PY
"$LUAU" /tmp/sfm_shop_policy.luau
"$LUAU" /tmp/sfm_guide_hud.luau
