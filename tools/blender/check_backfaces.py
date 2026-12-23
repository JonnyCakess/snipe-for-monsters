"""share of visible faces that are inside out: python3 tools/blender/check_backfaces.py 109 110 ... (lines start with BF; positions of the worst faces follow)"""
import bpy,sys,glob,math
from mathutils import Vector
from mathutils.bvhtree import BVHTree
D=__file__.rsplit('/tools/',1)[0]+'/models/monsters/'
for f in sorted(g for a in sys.argv[1:] for g in glob.glob(f'{D}S{int(a):03d}_*.glb')):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f)
    V=[];F=[]
    for o in bpy.context.scene.objects:
        if o.type=='MESH': n=len(V); V+=[o.matrix_world@v.co for v in o.data.vertices]; F+=[[n+i for i in p.vertices] for p in o.data.polygons]
    t=BVHTree.FromPolygons(V,F); c=sum(V,Vector())/len(V); R=max((v-c).length for v in V); tot=bad=0; B={}
    for yaw in range(0,360,30):
        for pit in (5,30):
            y,p=math.radians(yaw),math.radians(pit); d=Vector((math.sin(y)*math.cos(p),-math.cos(y)*math.cos(p),math.sin(p))); u=Vector((0,0,1)).cross(d).normalized(); w=d.cross(u)
            for i in range(-60,61):
                for j in range(-60,61):
                    l,nr,fi,_=t.ray_cast(c+d*R*2+(u*i+w*j)*R/60,-d)
                    if l is None: continue
                    tot+=1
                    if nr.dot(d)<-1e-4: bad+=1; B[fi]=B.get(fi,0)+1
    print('BF',f.split('/')[-1],tot,'bad %.2f%%'%(100*bad/tot),[(tuple(round(x,1) for x in sum((V[i] for i in F[k]),Vector())/3),n) for k,n in sorted(B.items(),key=lambda q:-q[1])[:6]])
