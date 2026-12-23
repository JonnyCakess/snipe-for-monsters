#!/bin/bash
# v18 light, sky and zone mood tests: ./run.sh  (needs /tmp/luau/luau; LUAU=/path/to/luau to override)
set -e
D=$(cd "$(dirname "$0")" && pwd)
python3 - "$D" <<'P'
import sys, json
D = sys.argv[1]; R = D + '/../..'; sys.path.insert(0, R)
import pack
rd = lambda p: open(p, encoding='utf-8').read()
C = R + '/src/StarterPlayer/StarterPlayerScripts/Client/'
def hours(s): h, m, x = map(float, s.split(':')); return h + m / 60 + x / 3600
def val(k, v):
    if k == 'TimeOfDay': v = hours(v)
    if isinstance(v, str) and len(v) == 6 and v != 'false': v = [int(v[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    if isinstance(v, list): return '{' + ','.join(map(str, v)) + '}'
    if v in ('true', True) and not isinstance(v, (int, float)) or v is True: return 'true'
    return json.dumps(v)
tab = lambda d: '{' + ','.join('%s=%s' % (k, val(k, v)) for k, v in d.items()) + '}'
out = [rd(D + '/mock.luau'), 'PACK = ' + tab({n: v for _, n, v in pack.LIGHTING}),
       'PROJ = ' + tab(json.loads(rd(R + '/default.project.json'))['tree']['Lighting']['$properties'])]
mod = lambda par, name, p: out.append('%sMODULE(%s, "%s", function(script)\n%s\nend)' % ('AtmosphereModule = ' if name == 'Atmosphere' else '', par, name, rd(p)))
mod('SVC.ReplicatedStorage.Shared', 'Config', R + '/src/ReplicatedStorage/Shared/Config.luau')
for n in ('GradeData', 'Grade', 'LookTune'): mod('Client', n, C + n + '.luau')
mod('Client', 'Atmosphere', R + '/src/ServerScriptService/Server/Atmosphere.luau')
out.append('MODULE(Client, "ModeController", function() return { GetMode = function() return MODE end, ScopeCamPos = function() return POS end } end)')
out.append(rd(D + '/test_look.luau'))
open('/tmp/sfm_look_test.luau', 'w', encoding='utf-8').write('\n'.join(out))
P
"${LUAU:-/tmp/luau/luau}" /tmp/sfm_look_test.luau
