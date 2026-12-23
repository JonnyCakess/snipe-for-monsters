#!/bin/bash
# v14 exclusive egg tests: server (counts, placing, opening, rejoin, reset, random actions), pen pets, client flow, egg meshes
set -e
D=$(cd "$(dirname "$0")" && pwd)
LUAU=${LUAU:-/tmp/luau/luau}
python3 - "$D" <<'PY'
import sys
D = sys.argv[1]; S = D + '/../../src/'
out = ['SOURCES = {}']
for f in ['ReplicatedStorage/Shared/Config.luau', 'ReplicatedStorage/Shared/Net.luau', 'ReplicatedStorage/Shared/Odds.luau'] + ['ServerScriptService/Server/%sService.luau' % n for n in ('Game', 'Data', 'Admin', 'Tag')] + ['ServerScriptService/Server/Guide.luau', 'ServerScriptService/Server/HoldService.luau']:
    out.append('SOURCES["%s"] = [=====[\n%s]=====]' % (f, open(S + f).read()))
out += [open(D + '/mock_server.luau').read(), open(D + '/test_eggs_server.luau').read()]
open('/tmp/sfm_eggs_server.luau', 'w').write('\n'.join(out))
PY
"$LUAU" /tmp/sfm_eggs_server.luau | grep -v "egg hatch failed\|BuildBlaster"
python3 "$D/test_pen_eggs.py" | tail -2
python3 "$D/../../research/renderer/egg/eggflow.py"
python3 "$D/../mesh/bundle.py" "$D/../mesh/test_eggs.luau" /tmp/sfm_eggmesh.luau && "$LUAU" /tmp/sfm_eggmesh.luau
