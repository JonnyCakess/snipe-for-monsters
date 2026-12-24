#!/bin/bash
# v20.6 forgiving hits: runs the real WildRenderer.NearRay on made-up monsters
set -e
D=$(cd "$(dirname "$0")" && pwd)
python3 - "$D" <<'P'
import sys,re
s=open(sys.argv[1]+'/../../src/StarterPlayer/StarterPlayerScripts/Client/WildRenderer.luau').read()
i=s.index('function WildRenderer.NearRay'); j=s.index('\nend\n',i)+5
c=open(sys.argv[1]+'/../../src/ReplicatedStorage/Shared/Config.luau').read()
easy=re.search(r'Config\.HitEasy = (\{.*\})',c).group(1)
open('/tmp/sfm_hit.luau','w').write('local HitEasy = '+easy+'\nlocal WildRenderer, entries = {}, {}\nlocal function inTunnel(p) return math.abs(p.X) > 40 end\n'
 'local V = {} V.__index = function(a,k) if k=="Magnitude" then return math.sqrt(a.X^2+a.Y^2+a.Z^2) elseif k=="Unit" then return a*(1/a.Magnitude) end return V[k] end\n'
 'local function v(x,y,z) return setmetatable({X=x,Y=y,Z=z},V) end V.__add=function(a,b) return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end V.__sub=function(a,b) return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end\n'
 'V.__mul=function(a,k) return v(a.X*k,a.Y*k,a.Z*k) end function V.Dot(a,b) return a.X*b.X+a.Y*b.Y+a.Z*b.Z end\nlocal Vector3={new=v}\n'
 + s[i:j] + open(sys.argv[1]+'/test_hit.luau').read())
P
"${LUAU:-/tmp/luau/luau}" /tmp/sfm_hit.luau

python3 "$D/test_cast.py"
