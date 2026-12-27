"""TITAN tests and films: the real MonsterMotion + CreatureRig with the real joints of all 150 monsters.
usage: python3 bundle.py OUT.luau script.luau ... (joints from research/titan/rigs.json)"""
import sys,json,os
R=os.path.abspath(__file__).rsplit('/tests/',1)[0]; rd=lambda p:open(R+'/'+p).read(); CL='src/StarterPlayer/StarterPlayerScripts/Client/'; SH='src/ReplicatedStorage/Shared/'
J=json.load(open(R+'/research/titan/rigs.json')); f=lambda v:'{'+','.join('%.4g'%x for x in v)+'}'
o=[rd('research/renderer/mock.luau'),"""
do local new=CFrame.new CFrame.new=function(x,y,z,a,b,c,d) if d==nil then return new(x,y,z) end
 return CFrame.fromMatrix(Vector3.new(x,y,z),Vector3.new(1-2*(b*b+c*c),2*(a*b+c*d),2*(a*c-b*d)),Vector3.new(2*(a*b-c*d),1-2*(a*a+c*c),2*(b*c+a*d)),Vector3.new(2*(a*c+b*d),2*(b*c-a*d),1-2*(a*a+b*b))) end end
do local Cm=getmetatable(CFrame.new()) local old=Cm.__index Cm.__index=function(t,k) if k=='Rotation' then return CFrame.fromMatrix(Vector3.zero,t.x,t.y,t.z) end return old(t,k) end
 Cm.Inverse=function(c) local x,y,z,p=c.x,c.y,c.z,c.p return CFrame.fromMatrix(Vector3.new(-x:Dot(p),-y:Dot(p),-z:Dot(p)),Vector3.new(x.X,y.X,z.X),Vector3.new(x.Y,y.Y,z.Y),Vector3.new(x.Z,y.Z,z.Z)) end end
local MODS={} function MOD(n) return MODS[n] end
"""]
def mod(n,src,pre=''): o.append(f"MODS['{n}']=(function() {pre}\n{src}\nend)()")
mod('VoxelSizes',rd(SH+'VoxelSizes.luau')); mod('Profiles',rd(SH+'CreatureProfiles.luau')); mod('Motion',rd(CL+'MonsterMotion.luau'))
mod('Rig',rd(CL+'CreatureRig.luau').replace("""pcall(function()
	return require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("CreatureProfiles"))
end)""","true, MOD('Profiles')"))
o.append('RIGS={'+',\n'.join('{name="%s",H=%.4g,lo=%s,hi=%s,bones={%s}}'%(v['name'],v['H'],f(v['lo']),f(v['hi']),','.join('{"%s",%d,%s}'%(n,p+1,f(q)) for n,p,q in zip(v['bones'],v['parent'],v['pos']))) for k,v in sorted(J.items()))+'}')
o.append(rd('tests/titan/world.luau'))
for a in sys.argv[2:]: o.append(open(a).read())
open(sys.argv[1],'w').write('\n'.join(o))
