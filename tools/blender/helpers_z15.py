"""helpers_z15: scrapyard machine parts for zone 15 (on top of helpers_z7 / z10 / z11 / z13): voxel bodies, pistons, cables, exhausts, saws, grabs, scrap panels, neon tube, hologram slices"""
from helpers_z13 import *
from helpers_z11 import gear, orient, spring, chips, drawn, line
INK,TAR,IRON2,STEEL,DULL,RUST,RUST2,GRIME='#0d0b14','#1d1a28','#34323f','#a9b4bf','#6d7580','#8f4524','#b8632e','#4a4038'
def vox(k,cells,s,org=(0,0,0),studs=True,**kw):
    """pixel body: cells {(i,j,l):colour}, edge s; only outside faces are made (2 triangles each). With s = pitch and org on the grid every face can carry one stud"""
    O=Vector(org); V=[];F=[];N=[];C=[]; ix={}
    def v(p):
        if p not in ix: ix[p]=len(V); V.append(O+Vector(p)*s)
        return ix[p]
    D=[((1,0,0),((1,0,0),(1,1,0),(1,1,1),(1,0,1))),((-1,0,0),((0,0,0),(0,0,1),(0,1,1),(0,1,0))),((0,1,0),((0,1,0),(0,1,1),(1,1,1),(1,1,0))),((0,-1,0),((0,0,0),(1,0,0),(1,0,1),(0,0,1))),((0,0,1),((0,0,1),(1,0,1),(1,1,1),(0,1,1))),((0,0,-1),((0,0,0),(0,1,0),(1,1,0),(1,0,0)))]
    for c,col in cells.items():
        for d,q in D:
            if tuple(a+b for a,b in zip(c,d)) in cells: continue
            F.append(tuple(v(tuple(a+b for a,b in zip(c,p))) for p in q)); N.append(Vector(d)); C.append(col)
    names=list(dict.fromkeys(C)); kw.setdefault('smooth',False); o=k.mesh(V,F,names[0],studs=studs,**kw)
    for c in names[1:]: o.data.materials.append(k.mat(c))
    for f in o.data.polygons:
        f.material_index=names.index(C[f.index])
        if f.normal.dot(N[f.index])<0: f.flip()
    o.data.update()
    if studs and len(names)>1:
        if not hasattr(k,'toned'): k.toned=[]; hook(k)
        k.toned.append(o)
    return o
def boxcells(d,x,y,z,col):
    """fill a block of cells (ranges incl. start, excl. end) in the dict d; col None digs a hole"""
    for i in range(*x):
        for j in range(*y):
            for l in range(*z):
                if col is None: d.pop((i,j,l),None)
                else: d[i,j,l]=col
def piston(k,a,b,r,body=IRON2,rod=STEEL,seg=7,cut=.55,collar=None,**kw):
    """hydraulic ram: fat cylinder, collar, bright rod"""
    a,b=Vector(a),Vector(b); m=a.lerp(b,cut); d=(b-a).normalized(); kw.setdefault('smooth',False); k.tube([a,m],[r,r],body,seg=seg,studs=False,**kw); k.tube([m-d*.05,b],[r*.52,r*.52],rod,seg=max(5,seg-2),studs=False,**kw)
    k.tube([m-d*r*.5,m+d*r*.12],[r*1.22,r*1.22],collar or DULL,seg=seg,studs=False,**kw)
def cable(k,P,r,col,n=8,seg=5,**kw):
    """sagging cable through control points"""
    p=curve(P,n); return k.tube(p,[r]*len(p),col,seg=seg,studs=False,**kw)
def bolt(k,c,ax,r,l,col,hub=None,seg=8,**kw):
    """joint: thick disc on an axis, with a smaller hub on both sides"""
    c,ax=Vector(c),Vector(ax).normalized(); k.tube([c-ax*l/2,c+ax*l/2],[r,r],col,seg=seg,studs=False,smooth=False,**kw)
    if hub: k.tube([c-ax*(l/2+r*.25),c+ax*(l/2+r*.25)],[r*.5,r*.5],hub,seg=6,studs=False,smooth=False,**kw)
def exhaust(k,P,r,col,n=5,seg=8,flare=1.15,ink=INK,tip=None,**kw):
    """pipe with a wider, hollow-looking mouth at the end of the path"""
    p=curve(P,n); d=(p[-1]-p[-2]).normalized(); k.tube(p,[r]*len(p),col,seg=seg,studs=False,smooth=False,**kw); e=p[-1]
    k.tube([e-d*r*.7,e+d*r*.25],[r*flare,r*flare*1.05],tip or col,seg=seg,studs=False,smooth=False,**kw); k.tube([e,e+d*r*.31],[r*.8,r*.82],ink,seg=seg,studs=False,smooth=False,**kw)
def sawblade(k,M,r,n,th=.16,col=STEEL,hub=DULL,tooth=None,skew=9,edge=None):
    """circular saw, axis = local y, raked teeth"""
    i=len(k.parts); t=tooth or r*.24; O=[]
    for j in range(n):
        a=360*j/n; w=360/n; O+=[((r-t)*sin(rad(a)),(r-t)*cos(rad(a))),(r*sin(rad(a+w*.8)),r*cos(rad(a+w*.8)))]
    k.slab(O,th,col,bevel=0,studs=False)
    if hub: k.tube([(0,-th*1.6,0),(0,th*1.6,0)],[r*.34,r*.34],hub,seg=7,studs=False,smooth=False)
    k.group(i,M)
def panel(k,M,outline,th,col,riv=(),rcol=DULL,rr=.13,bevel=.06,studs=True,**kw):
    """scrap plate: outline (x,z), front face local -y, rivets at riv"""
    i=len(k.parts); k.slab(outline,th,col,bevel=bevel,studs=studs,**kw)
    for x,z in riv: k.tube([(x,-th/2+.05,z),(x,-th/2-rr*.6,z)],[rr,rr*.7],rcol,seg=5,studs=False,smooth=False)
    k.group(i,M)
def grab(k,M,n,l,r,col,palm=IRON2,open_=.5,hook_=.5,seg=4,pr=None):
    """hydraulic claw: n two-jointed prongs round local +z"""
    i=len(k.parts); q=pr or l*.3; k.tube([(0,0,-q*.8),(0,0,q*.35)],[q*.8,q],palm,seg=7,studs=False,smooth=False)
    for j in range(n):
        a=rad(360*j/n+90); u=Vector((cos(a),sin(a),0)); z=Vector((0,0,1)); k.tube([u*q*.6,u*(q*.8+l*open_)+z*l*.42,u*(q*.6+l*open_*(1-hook_))+z*l],[r,r*.85,.02],col,seg=seg,studs=False,smooth=False)
    k.group(i,M)
def neon(k,P,r,col,seg=4,**kw):
    """hard neon tube, straight pieces"""
    return k.tube([Vector(p) for p in P],[r]*len(P),col,seg=seg,studs=False,smooth=False,**kw)
def slices(k,L,cols,th=.2,studs=False,**kw):
    """hologram: horizontal slabs L=[(z,[(x,y),...])] with gaps between them, cols cycle"""
    for i,(z,O) in enumerate(L):
        n=len(O); V=[(x,y,z-th/2) for x,y in O]+[(x,y,z+th/2) for x,y in O]; k.mesh(V,[tuple(range(n))[::-1],tuple(range(n,2*n))]+[(j,(j+1)%n,n+(j+1)%n,n+j) for j in range(n)],cols[i%len(cols)],studs=studs,smooth=False,**kw)
def shard(k,a,b,w,t,col,n=(0,-1,0),**kw):
    """flat splinter of glass from a wide root a to a point b"""
    a,b=Vector(a),Vector(b); n=Vector(n); u=(b-a).cross(n).normalized()*w; h=n*t/2; k.mesh([a-u-h,a+u-h,b-h*.3,a-u+h,a+u+h,b+h*.3],[(0,1,2),(5,4,3),(0,3,4,1),(1,4,5,2),(2,5,3,0)],col,studs=False,smooth=False,**kw)
