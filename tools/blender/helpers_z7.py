"""helpers_z7: ice, snow crust and two-colour pieces for zone 7 (on top of helpers_z5 / helpers_z6)"""
from helpers_z5 import *
from helpers_z4 import fan, fishbone
from helpers_z6 import pit, blade, plate, shards
def icicle(k,a,l,r,col,lean=(0,0),seg=5,up=.15,**kw):
    """hanging icicle: a = root on the edge; up<0 not needed, negative l makes a stalagmite"""
    a=Vector(a); s=1 if l>0 else -1; q=Vector((lean[0],lean[1],-l)); kw.setdefault('smooth',False)
    return k.tube([a+Vector((0,0,up*s)),a+q*.42,a+q],[r,r*.66,.015],col,seg=seg,studs=False,**kw)
def crust(k,r,h,col,at,rot=(0,0,0),seg=15,seed=1,j=.16,sy=1,top=.88,**kw):
    """broken slab of snow crust / ice floe: flat, jagged outline, studs on top"""
    q=random.Random(seed); m=[1+q.uniform(-j,j*.6) for _ in range(seg)]
    return hb.lathe(k,[(0,-h*.45),(r*.86,-h*.5),(r,-h*.1),(r*.97,h*.25),(r*top,h*.5),(0,h*.55)],col,seg=seg,mod=lambda a,i:m[int(round(a/360*seg))%seg],sy=sy,smooth=False,at=at,rot=rot,**kw)
def tone(k,o,col,test):
    """second colour on the faces where test(centre,normal) is true; the studs on them follow (see hook)"""
    o.data.materials.append(k.mat(col)); i=len(o.data.materials)-1
    for f in o.data.polygons:
        if test(f.center,f.normal): f.material_index=i
    if not hasattr(k,'toned'): k.toned=[]; hook(k)
    k.toned.append(o)
def hook(k):
    """studs take the colour of the face they stand on, for parts coloured with tone()"""
    old=k.studs
    def studs(**q):
        ts=[]
        old(**q); T_=[(o,BVHTree.FromPolygons([v.co.copy() for v in o.data.vertices],[tuple(f.vertices) for f in o.data.polygons])) for o in k.toned]; nf=k.seg+1
        for o in k.parts:
            if not o.name.startswith('studs'): continue
            me=o.data; idx={me.materials[0].name:0}
            for s in range(len(me.polygons)//nf):
                c=me.polygons[s*nf+nf-1].center; best=None
                for p,t in T_:
                    l,n,fi,d=t.find_nearest(c)
                    if l is not None and d<.3*k.pitch and (best is None or d<best[0]): best=(d,p.data.materials[p.data.polygons[fi].material_index])
                if best and best[1].name!=me.materials[0].name:
                    m=best[1]
                    if m.name not in idx: me.materials.append(m); idx[m.name]=len(me.materials)-1
                    for f in range(nf): me.polygons[s*nf+f].material_index=idx[m.name]
    k.studs=studs
def trident(k,p,tip,r,col,side=(0,1,0),seg=4):
    """leopard-seal tooth: long middle prong, a short one on each side"""
    p,tip=Vector(p),Vector(tip); d=tip-p; s=Vector(side).normalized()*r
    k.cone(tuple(p-d*.1),tuple(tip),r,col,seg=seg,smooth=False)
    for q in (1,-1): k.cone(tuple(p+s*q*.75-d*.1),tuple(p+s*q*1.75+d*.52),r*.62,col,seg=seg,smooth=False)
def dome(k,c,r,edge,cout,cin,n=24,rows=5,e0=-50,th=.22,**kw):
    """broken glass ball: edge(i)=elevation where column i ends; open bowl with its own inside colour"""
    c=Vector(c); V=[]; F=[]; d=lambda i,j:Vector(pit(360*i/n-90,e0+(edge(i)-e0)*j/rows))
    for q in (r,r-th):
        for j in range(rows+1): V+=[c+d(i,j)*q for i in range(n)]
    w=(rows+1)*n
    for i in range(n):
        i2=(i+1)%n
        for j in range(rows): a,b=j*n+i,j*n+i2; F+=[(a,b,b+n,a+n),(w+a,w+a+n,w+b+n,w+b)]
        a,b=rows*n+i,rows*n+i2; F.append((a,b,w+b,w+a)); F.append((i2,i,w+i,w+i2))
    o=k.mesh(V,F,cout,smooth=False,**kw); o.data.materials.append(k.mat(cin))
    for f in o.data.polygons:
        if f.normal.dot(f.center-c)<0: f.material_index=1
    return o
def curtain(k,path,h,cols,lean=(0,0,0),amp=.35,waves=4,n=16,jag=.3,th=.16,seed=2,hook_=0,**kw):
    """aurora ribbon: ruffled sheet that stands on a path; cols = one colour per row from the bottom up, ragged top"""
    q=random.Random(seed); P=curve(path,n); m=len(cols); V=[]; F=[]; mi=[]; N=[]
    for i,p in enumerate(P):
        t=(P[min(i+1,n)]-P[max(i-1,0)]); t.z=0; N.append(Vector((-t.y,t.x,0)).normalized())
    H=[h(i/n)*(1+(jag if i%2 else -jag)*q.uniform(.5,1)) for i in range(n+1)]
    Hm=sum(H)/len(H)                                                # lean follows the height, or the jagged top folds over itself
    for s in (1,-1):
        for j in range(m+1):
            v=j/m
            for i,p in enumerate(P):
                w=amp*sin(2*pi*waves*i/n+v*1.2)*(.35+.65*v); V.append(p+N[i]*(w+s*th/2)+Vector((0,0,H[i]*v))+Vector(lean)*(v*H[i]/Hm)**2)
    c=n+1; W=(m+1)*c
    for j in range(m):
        for i in range(n):
            a=j*c+i; F+=[(a,a+1,a+1+c,a+c),(W+a,W+a+c,W+a+1+c,W+a+1)]; mi+=[j,j]
        for a,b in ((j*c,(j+1)*c),(j*c+n,(j+1)*c+n)): F.append((a,b,W+b,W+a)); mi.append(j)
    for i in range(n): F.append((i,i+1,W+i+1,W+i)); mi.append(0); a=m*c+i; F.append((a,a+1,W+a+1,W+a)); mi.append(m-1)
    kw.setdefault('studs',False); o=k.mesh(V,F,cols[0],smooth=False,**kw)
    names=list(dict.fromkeys(cols))
    for x in names[1:]: o.data.materials.append(k.mat(x))
    o.data.polygons.foreach_set('material_index',[names.index(cols[i]) for i in mi]); return o
_zdone=zdone
def zdone(k,**kw):
    """QUICK=1: no bake, no export, plain colours; picture goes to $QUICK_DIR (default /tmp). For shapes only"""
    if os.environ.get('QUICK'):
        import legokit
        def fin(*a,**q):
            bpy.ops.object.select_all(action='DESELECT')
            for o in k.parts: o.select_set(True)
            bpy.context.view_layer.objects.active=k.parts[0]; bpy.ops.object.join(); o=bpy.context.object; lo=min(v.co.z for v in o.data.vertices); o.data.transform(Matrix.Translation((0,0,-lo)))
            sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.max_bounces=2; w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; k.obj=o
            bpy.context.view_layer.update(); d=o.dimensions; me=o.data; n=sum(len(p.vertices)-2 for p in me.polygons); print(f'MODEL {k.name} tris={n} studs={k.nstud} size={d.x:.1f}x{d.y:.1f}x{d.z:.1f}')
            bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.quads_convert_to_tris(); bpy.ops.object.mode_set(mode='OBJECT')
        sh=k.shots; k.finish=fin
        k.shots=lambda path,**q: sh(os.environ.get('QUICK_DIR','/tmp')+'/'+k.name+'.png',**{**q,'res':520,'samples':5})
    _zdone(k,**kw)
