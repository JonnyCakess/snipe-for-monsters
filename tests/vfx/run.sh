#!/bin/bash
# v18 effects: ./run.sh   1) Vfx alone (leaks, budgets, tiers)  2) the bullet camera suite with the real Vfx + FxTier in it
set -e
D=$(cd "$(dirname "$0")" && pwd)
LUAU=${LUAU:-/tmp/luau/luau}
python3 - "$D" <<'PY'
import sys
D = sys.argv[1]; R = D + '/../../'; S = R + 'src/ReplicatedStorage/Shared/'; C = R + 'src/StarterPlayer/StarterPlayerScripts/Client/'
rd = lambda p: open(p, encoding='utf-8').read()
def bundle(out, names, tail):
    o = ['REAL_CLOCK = os.clock', 'SOURCES = {}']
    for n, d in names: o.append('SOURCES["%s"] = [=====[\n%s]=====]' % (n, rd(d + n + '.luau')))
    open(out, 'w').write('\n'.join(o + [rd(R + 'research/renderer/bullet/mock_client.luau')] + tail))
bundle('/tmp/sfm_vfx_test.luau', [('Config', S), ('FxTier', C), ('Vfx', C)], [rd(D + '/test_vfx.luau')])
t = rd(R + 'research/renderer/bullet/test_bulletcam.luau')
a = 'STUB(Client, "Effects", Effects)\n'
assert a in t
t = t.replace(a, a + '''MODULE(Client, "FxTier", "FxTier")
MODULE(Client, "Vfx", "Vfx")
STUB(SHARED, "MonsterBuilder", { Build = function(s) local m = Instance.new("Model") local p = Instance.new("Part") p.Parent = m m.PrimaryPart = p return m end })
''') + '''
RUN(3)
do
	local s = require(Client.Vfx).Stats()
	print("after the suite: live " .. s.live .. ", strokes " .. s.stroke .. ", bound " .. tostring(s.bound))
	assert(s.live == 0 and s.stroke == 0 and not s.bound, "effects left after the shots")
	RUN(13, 0.1)
	assert(workspace:FindFirstChild("ClientVfx") == nil, "pool left")
end
'''
bundle('/tmp/sfm_vfx_flow.luau', [('Config', S), ('WildPath', S)] + [(n, C) for n in ('FxTier', 'Vfx', 'BulletCam', 'GunDrop', 'ModeController', 'Cinematic')], [t])
PY
$LUAU /tmp/sfm_vfx_test.luau
$LUAU /tmp/sfm_vfx_flow.luau | grep "RESULT\|FAIL\|WARN\|ERROR\|after the suite"
