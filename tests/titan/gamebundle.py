"""usage: gamebundle.py OUT.luau test.luau : the mesh test bundle (whole game code) + bones"""
import sys,os,subprocess,tempfile
D=os.path.dirname(os.path.abspath(__file__)); R=D+'/../..'; sys.argv_=sys.argv; rd=lambda p:open(p).read()
import json
J=json.load(open(R+'/research/titan/rigs.json')); f=lambda v:'{'+','.join('%.4g'%x for x in v)+'}'
rigs='RIGS={'+',\n'.join('{name="%s",H=%.4g,lo=%s,hi=%s,bones={%s}}'%(v['name'],v['H'],f(v['lo']),f(v['hi']),','.join('{"%s",%d,%s}'%(n,p+1,f(q)) for n,p,q in zip(v['bones'],v['parent'],v['pos']))) for k,v in sorted(J.items()))+'}\n'
t=tempfile.NamedTemporaryFile('w',suffix='.luau',delete=False); t.write(rigs+rd(D+'/bonemock.luau')+rd(sys.argv[2])); t.close()
subprocess.check_call([sys.executable,R+'/tests/mesh/bundle.py',t.name,sys.argv[1]]); os.unlink(t.name)
s=rd(sys.argv[1]); s=s.replace("DEFMOD('MonsterBuilder'","DEFMOD('VoxelSizes', SHARED, function(script)\n%s\nend)\nDEFMOD('MonsterBuilder'"%rd(R+'/src/ReplicatedStorage/Shared/VoxelSizes.luau'),1)
i=s.index("do local MODS") if "do local MODS" in s else 0
seven="""do local new=CFrame.new CFrame.new=function(x,y,z,a,b,c,d) if d==nil then return new(x,y,z) end
 return CFrame.fromMatrix(Vector3.new(x,y,z),Vector3.new(1-2*(b*b+c*c),2*(a*b+c*d),2*(a*c-b*d)),Vector3.new(2*(a*b-c*d),1-2*(a*a+c*c),2*(b*c+a*d)),Vector3.new(2*(a*c+b*d),2*(b*c-a*d),1-2*(a*a+b*b))) end end
"""
k=s.index("-- ===== Instances ====="); s=s[:k]+seven+s[k:]; open(sys.argv[1],'w').write(s)
