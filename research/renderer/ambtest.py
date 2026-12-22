#!/usr/bin/env python3
"""v13 WP1 headless test: real server build + real tags -> real FxTier / Ambience on mock services.
usage: python3 ambtest.py            (assertions + stats)
       python3 ambtest.py --frames   (also writes moved part poses to /tmp/sfm_amb_frames.txt for ambrender.py)"""
import os, re, subprocess, sys
D = os.path.dirname(os.path.abspath(__file__))
C = os.environ.get('SFM_SRC', '/home/claude/sfm/src/') + 'StarterPlayer/StarterPlayerScripts/Client/'
S = os.environ.get('SFM_SRC', '/home/claude/sfm/src/') + 'ReplicatedStorage/Shared/'
os.environ['SFM_AMB_DUMP'] = '1'
subprocess.check_call([sys.executable, os.path.join(D, 'bundle.py')])
b = open('/tmp/sfm_render_bundle.luau').read()
b = b[:b.index('io_lines = {}')]  # keep mocks + modules + PlotService.Init, drop the dump
def mod(name, path):
    s = open(path).read()
    s = re.sub(r'game:GetService\("(\w+)"\)', r'TSVC.\1', s)
    s = re.sub(r'require\((?:Shared|script\.Parent):WaitForChild\("(\w+)"\)\)', r'TMOD("\1")', s)
    s = re.sub(r'require\(script\.Parent:WaitForChild\(name, 5\) :: any\)', r'TMOD(name)', s)
    return 'TMODS.%s = (function()\nlocal os = TOS\nlocal workspace = TWS\nlocal task = TTASK\n%s\nend)()\n' % (name, s)
out = b + open(os.path.join(D, 'ambtest_mock.luau')).read()
out += 'FRAMES = %s\n' % ('true' if '--frames' in sys.argv else 'false')
out += mod('WildPath', S + 'WildPath.luau') + mod('FxTier', C + 'FxTier.luau') + mod('Ambience', C + 'Ambience.luau')
out += open(os.path.join(D, 'ambtest.luau')).read()
open('/tmp/sfm_ambtest.luau', 'w').write(out)
r = subprocess.run(['/tmp/luau/luau', '-O2', '/tmp/sfm_ambtest.luau'], capture_output=True, text=True)
lines = r.stdout.split('\n')
open('/tmp/sfm_amb_frames.txt', 'w').write('\n'.join(l for l in lines if l.startswith('@')))
print('\n'.join(l for l in lines if not l.startswith('@')))
print(r.stderr[-3000:])
sys.exit(1 if r.returncode or 'FAIL' in r.stdout or 'ALL DONE' not in r.stdout else 0)
