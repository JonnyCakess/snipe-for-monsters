"""Shared helpers for the S016..S080 bosses (on top of legokit)."""
import math, random
import bpy
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
import legokit
from legokit import Kit, FAST
R=__file__.rsplit('/tools/',1)[0]
def setup(name,**kw):
    k=Kit(name,**kw)
    def cone(a,b,r,col,mid=None,seg=7,tip=.015,**q):
        q.setdefault('studs',False)
        k.tube([a]+([mid] if mid else [])+[b],[r]+([r*.62] if mid else [])+[tip],col,seg=seg,**q)
    k.cone=cone
    kit_studs=k.studs
    def studs(**q):                                             # plain LEGO cylinder (22 triangles, no chamfer): room for more studs
        kit_studs(**q); n=k.seg
        for o in k.parts:
            if not o.name.startswith('studs'): continue
            v=[x.co.copy() for x in o.data.vertices]; V=[];F=[]
            for i in range(0,len(v),3*n):
                top=v[i+2*n:i+3*n]; c=sum(top,Vector())/n; b=len(V)
                V+=v[i:i+n]+[c+(t-c)*(.94/.84) for t in top]
                F+=[(b+j,b+(j+1)%n,b+n+(j+1)%n,b+n+j) for j in range(n)]+[tuple(b+n+j for j in range(n))]
            me=bpy.data.meshes.new('st'); me.from_pydata([tuple(x) for x in V],[],F); me.materials.append(o.data.materials[0]); o.data=me
    k.studs=studs
    def crystal(a,b,r,col,seg=5,neck=.68,flare=1.12,**q):      # faceted shard
        a,b=Vector(a),Vector(b); q.setdefault('studs',False); q.setdefault('smooth',False)
        k.tube([a,a+(b-a)*neck,b],[r,r*flare,.02],col,seg=seg,**q)
    k.crystal=crystal
    def eye(at,size,glow,ink,yaw=0,tilt=0,pit=0,slit=.16,mirror=True,shape=.95,rim=1.38,nu=14):
        """sunken eye: dark socket, glowing iris, slit. at = centre on the surface, faces -Y turned by yaw"""
        y=math.radians(yaw); p=math.radians(pit); f=Vector((math.sin(y)*math.cos(p),-math.cos(y)*math.cos(p),math.sin(p))); a=Vector(at); w,h=size
        d=min(w,h)
        k.blob((w*rim,d*.5,h*rim*1.12),ink,e=.9,nu=nu,nv=8,at=a,rot=(-pit,tilt,yaw),studs=False,mirror=mirror)
        k.blob((w,d*.4,h),glow,e=shape,nu=nu,nv=6,at=a+f*d*.17,rot=(-pit,tilt,yaw),studs=False,mirror=mirror)
        if slit: k.blob((w*slit,d*.24,h*.92),ink,e=1,nu=8,nv=5,at=a+f*d*.31,rot=(-pit,tilt*.4,yaw),studs=False,mirror=mirror)
    k.eye=eye
    import bmesh
    def fin(b,col,q):
        b.verts.index_update(); V=[v.co.copy() for v in b.verts]; F=[tuple(v.index for v in f.verts) for f in b.faces]; b.free()
        q.setdefault('smooth',False); return k.mesh(V,F,col,**q)
    def box(size,col,bevel=.12,**q):                             # like Kit.box/slab with a single-segment chamfer (half the triangles)
        b=bmesh.new(); bmesh.ops.create_cube(b,size=1); bmesh.ops.scale(b,vec=size,verts=b.verts)
        if bevel: bmesh.ops.bevel(b,geom=b.edges[:],offset=bevel,segments=1,profile=.5,affect='EDGES')
        return fin(b,col,q)
    def slab(outline,thick,col,bevel=.1,**q):
        b=bmesh.new(); f=b.faces.new([b.verts.new((x,-thick/2,z)) for x,z in outline])
        r=bmesh.ops.extrude_face_region(b,geom=[f]); bmesh.ops.translate(b,vec=(0,thick,0),verts=[v for v in r['geom'] if isinstance(v,bmesh.types.BMVert)])
        if bevel: bmesh.ops.bevel(b,geom=[e for e in b.edges if abs(e.verts[0].co.y-e.verts[1].co.y)<1e-6],offset=bevel,segments=1,profile=.5,affect='EDGES',clamp_overlap=True)
        return fin(b,col,q)
    k.box,k.slab=box,slab
    k.glowcols={}
    def glow(*cols,gain=1.5): k.glowcols.update({c:gain for c in cols})   # brighter in the baked texture, so eyes read as lit
    k.glow=glow
    def group(start,M,flip=False):                              # move every part made since `start`
        for o in k.parts[start:]: o.data.transform(M)
    k.group=group
    def recolor(cols,prob,test=lambda c,src:True,seed=3):       # after studs(): give single studs another colour
        rnd=random.Random(seed); nf=k.seg+1
        for o in k.parts:
            if not o.name.startswith('studs'): continue
            me=o.data; src=me.materials[0]['col']; idx={}
            for s in range(len(me.polygons)//nf):
                c=me.polygons[s*nf+nf-1].center
                if rnd.random()<prob and test(c,src):
                    q=rnd.choice(cols)
                    if q not in idx: me.materials.append(k.mat(q)); idx[q]=len(me.materials)-1
                    for f in range(nf): me.polygons[s*nf+f].material_index=idx[q]
    k.recolor=recolor
    def surface(parts,origin,d):                                # outermost hit of a ray from inside
        best=None; o=Vector(origin); d=Vector(d).normalized()
        for p in parts:
            t=BVHTree.FromPolygons([v.co for v in p.data.vertices],[tuple(f.vertices) for f in p.data.polygons])
            loc,n,_,_=t.ray_cast(o+d*40,-d)
            if loc and (best is None or (loc-o).dot(d)>(best[0]-o).dot(d)): best=(loc,n)
        return best
    k.surface=surface
    def cull(margin=.03):                                       # drop faces buried inside another closed part (never visible)
        import bmesh
        ps=[o for o in k.parts if not o.name.startswith('studs')]; D=[]
        for o in ps:
            V=[v.co.copy() for v in o.data.vertices]; t=BVHTree.FromPolygons(V,[tuple(f.vertices) for f in o.data.polygons])
            D.append((V,t,[min(v[i] for v in V) for i in range(3)],[max(v[i] for v in V) for i in range(3)]))
        dirs=[Vector(d).normalized() for d in ((.31,.52,.79),(-.61,.27,-.41),(.12,-.83,.35))]
        def inside(q,j):
            V,t,lo,hi=D[j]
            if any(q[i]<=lo[i]+margin or q[i]>=hi[i]-margin for i in range(3)): return False
            if t.find_nearest(q)[3]<margin: return False
            for d in dirs:
                n=0; o=q.copy()
                while n<40:
                    loc,_,_,_=t.ray_cast(o,d)
                    if loc is None: break
                    n+=1; o=loc+d*1e-4
                if n%2==0: return False
            return True
        cut=0
        for a,o in enumerate(ps):
            V=D[a][0]; lo,hi=D[a][2],D[a][3]; near=[j for j in range(len(ps)) if j!=a and not ps[j].get('shell') and all(D[j][2][i]<hi[i] and D[j][3][i]>lo[i] for i in range(3))]
            kill=set(); 
            for j in near:
                iv=[inside(v,j) for v in V]
                for f in o.data.polygons:
                    if f.index not in kill and all(iv[i] for i in f.vertices) and inside(f.center,j): kill.add(f.index)
            if kill:
                b=bmesh.new(); b.from_mesh(o.data); b.faces.ensure_lookup_table()
                cut+=sum(len(b.faces[i].verts)-2 for i in kill)
                bmesh.ops.delete(b,geom=[b.faces[i] for i in kill],context='FACES'); b.to_mesh(o.data); b.free()
        k.parts[:]=[o for o in k.parts if len(o.data.polygons) or bpy.data.objects.remove(o)]
        tri=lambda o:sum(len(f.vertices)-2 for f in o.data.polygons)
        print('CULL',name,'cut',cut,'body',sum(tri(o) for o in k.parts if not o.name.startswith('studs')),'studs',sum(tri(o) for o in k.parts if o.name.startswith('studs')))
    def done(views=((-28,10),(0,4),(148,14)),light=.7):
        for m in bpy.data.materials:
            g=k.glowcols.get(m.get('col'))
            if g: s=m.node_tree.nodes['Principled BSDF'].inputs['Base Color']; s.default_value=[min(3,c*g+.02) for c in s.default_value[:3]]+[1]
        cull(); k.finish(R+'/models/monsters',light=light); legokit.FAST=False
        k.shots(f'{R}/research/renders/blender/{name}.png',views=views,res=420 if FAST else 520,samples=6 if FAST else 24)
        legokit.FAST=FAST
    k.done=done
    return k
def T(x=0,y=0,z=0,rx=0,ry=0,rz=0,s=1):
    from mathutils import Euler
    return Matrix.Translation((x,y,z))@Euler([math.radians(a) for a in (rx,ry,rz)]).to_matrix().to_4x4()@Matrix.Scale(s,4)
