#!/bin/bash
# v23: weekly boss, friend bonus, onboarding funnel, on the real server code
set -e
D=$(cd "$(dirname "$0")" && pwd)
python3 - "$D" <<'PY'
import sys
D = sys.argv[1]; S = D + '/../../src/'
out = ['SOURCES = {}']
V='ServerScriptService/Server/'
for f in ['ReplicatedStorage/Shared/%s.luau' % n for n in ('Config', 'Net', 'Odds')] + [V + n + '.luau' for n in ('GameService','DataService','Guide','HoldService','BossService','FriendService','FunnelService','RewardService','EventService','MiniService')]:
    out.append('SOURCES["%s"] = [=====[\n%s]=====]' % (f, open(S + f).read()))
fx = open(D + '/../balance/test_fixes.luau').read()
head = fx[:fx.index('-- 1 policy')]   # same set-up as the balance tests
out += [open(D + '/../eggs/mock_server.luau').read(), open(D + '/setup.luau').read(), head, open(D + '/test_social.luau').read(), open(D + '/test_rewards.luau').read(), open(D + '/test_event.luau').read(), open(D + '/test_mini.luau').read()]
open('/tmp/sfm_social.luau', 'w').write('\n'.join(out))
PY
${LUAU:-/tmp/luau/luau} /tmp/sfm_social.luau
python3 "$D/../gundrop/bundle.py" /tmp/sfm_boss_client.luau "$D/test_boss_client.luau" && ${LUAU:-/tmp/luau/luau} /tmp/sfm_boss_client.luau
