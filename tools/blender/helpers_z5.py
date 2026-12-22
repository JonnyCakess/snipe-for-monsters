"""helpers_z5: candy pieces for zone 5 (on top of helpers_zone / helpers_z3): candy-cane bones, glaze that drips down a body, marshmallows, twisted rock, swirl discs"""
from helpers_z3 import *
def polar(pole=(0,0,1)):
    """(a,e) -> direction round any pole. Pole up: a is the compass angle (-90 = front). Pole to the front (0,-1,0): a=90 is up"""
    p=Vector(pole).normalized(); u=Vector((1,0,0)) if abs(p.x)<.9 else Vector((0,1,0)); u=(u-p*u.dot(p)).normalized(); v=p.cross(u)
    if v.z<-.01 or (abs(v.z)<=.01 and v.y<0): v=-v
    return lambda a,e:(u*cos(rad(a))+v*sin(rad(a)))*cos(rad(e))+p*sin(rad(e))
def glaze(k,sf,O,edge,col,pole=(0,0,1),n=24,rings=4,lift=.16,deep=.2,**kw):
    """crust / icing poured over a pole of a body. edge(a) = elevation where it ends (low = long drip)"""
    D=polar(pole); O=Vector(O); V=[]; F=[]; l,m=sf.out(O,D(0,90)); V.append(l+m*lift)
    for r in range(1,rings+1):
        for i in range(n):
            a=360*i/n; l,m=sf.out(O,D(a,90-(90-edge(a))*r/rings)); V.append(l+m*lift*(1 if r<rings else .8))
    for i in range(n): a=360*i/n; l,m=sf.out(O,D(a,edge(a)-1.5)); V.append(l-m*deep)
    V.append(O); e=len(V)-1
    for i in range(n):
        j=(i+1)%n; F.append((0,1+i,1+j))
        for r in range(rings): a=1+r*n; F.append((a+i,a+n+i,a+n+j,a+j))
        F.append((1+rings*n+i,e,1+rings*n+j))
    return k.mesh(V,F,col,**kw)
def cane(k,pts,rad_,cols,n=8,seg=7,mirror=False,smooth=True):
    """candy-cane bone: smooth path in rings of two colours. pts with radius as 4th number or rad_ list"""
    P=[tuple(p)+(r,) for p,r in zip(pts,rad_)] if rad_ else pts; p,r=curve(P,n); o0=len(k.parts); k.tube(p,r,cols[0],seg=seg,studs=False,mirror=mirror,smooth=smooth)
    for o in k.parts[o0:]:
        o.data.materials.append(k.mat(cols[1]))
        for f in o.data.polygons:
            if f.index<n*seg: f.material_index=(f.index//seg)%2
def mallow(k,r,h,col,at=(0,0,0),rot=(0,0,0),seg=16,lite=False,**kw):
    """marshmallow / pill: short cylinder (axis z) with soft edges"""
    if lite: return hb.lathe(k,[(0,-h/2),(r*.78,-h/2),(r,-h*.24),(r,h*.24),(r*.78,h/2),(0,h/2)],col,seg=seg,at=at,rot=rot,**kw)
    return hb.lathe(k,[(0,-h/2),(r*.72,-h/2),(r*.94,-h*.4),(r,-h*.14),(r,h*.14),(r*.94,h*.4),(r*.72,h/2),(0,h/2)],col,seg=seg,at=at,rot=rot,**kw)
def rope(k,path,rads,cols,seg=12,twist_=14,lobes=4,depth=.1,**kw):
    """twisted sugar rope: lobed tube whose colour strips spiral. cols = one colour per lobe (cycles)"""
    V=[];F=[];mi=[]; up=Vector((1,0,0)); n=len(path); names=list(dict.fromkeys(cols)); s=seg//lobes
    for i,p in enumerate(path):
        t=(path[min(i+1,n-1)]-path[max(i-1,0)]).normalized(); up=(up-t*up.dot(t)).normalized(); b=t.cross(up)
        for j in range(seg): a=2*pi*j/seg+rad(twist_*i); q=rads[i]*(1-depth*(j%s==0)); V.append(p+(up*cos(a)+b*sin(a))*q)
        if i:
            for j in range(seg): j2=(j+1)%seg; F.append(((i-1)*seg+j,(i-1)*seg+j2,i*seg+j2,i*seg+j)); mi.append(names.index(cols[(j//s)%len(cols)]))
    F+=[tuple(range(seg)),tuple((n-1)*seg+j for j in range(seg))]; mi+=[0,0]
    o=k.mesh(V,F,names[0],**kw)
    for c in names[1:]: o.data.materials.append(k.mat(c))
    o.data.polygons.foreach_set('material_index',mi); return o
def swirl(k,r0,r1,y,cols,turn=110,arms=4,fill=.5,n=7,th=.12,face=-1,keep=None):
    """pinwheel arms on a flat disc in the xz plane (front face at depth y). keep(x,z) drops the parts that are broken off"""
    for q in range(arms):
        V=[];F=[]
        for i in range(n+1):
            t=i/n; r=r0+(r1-r0)*t; a=360*q/arms+turn*t; w=360/arms*fill*(.35+.65*t)
            for da in (-w/2,w/2):
                x,z=r*cos(rad(a+da)),r*sin(rad(a+da)); V+=[(x,y+face*th,z),(x,y-face*.1,z)]
        for i in range(n):
            if keep and not all(keep(V[(i+u)*4+2*c][0],V[(i+u)*4+2*c][2]) for u in(0,1) for c in(0,1)): continue
            a,b=i*4,i*4+4; F+=[(a,a+2,b+2,b),(a,b,b+1,a+1),(a+2,a+3,b+3,b+2),(a+1,b+1,b+3,a+3)]
        runs_=sorted({f[0]//4 for f in F}); runs_=[i for i in runs_]
        F+=[(4*i,4*i+1,4*i+3,4*i+2) for i in runs_ if i-1 not in runs_]+[(4*i+4,4*i+6,4*i+7,4*i+5) for i in runs_ if i+1 not in runs_]      # end caps
        if F:
            us=sorted({i for f in F for i in f}); mp={u:i for i,u in enumerate(us)}
            k.mesh([V[u] for u in us],[tuple(mp[i] for i in f) for f in F],cols[q%len(cols)],studs=False,smooth=False)
