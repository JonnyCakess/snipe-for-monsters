"""helpers_z10: minerals for the crystal caverns, zone 10 (on top of helpers_z6): every species has its own stone AND its own cut"""
from helpers_z6 import *
def paint(k,n0,cols,seg):
    """colour a tube made since part n0 ring by ring (cols cycles to the tip)"""
    for o in k.parts[n0:]:
        ids=[0]
        for c in cols[1:]: o.data.materials.append(k.mat(c)); ids.append(len(o.data.materials)-1)
        nq=len(o.data.polygons)-2
        for f in o.data.polygons: f.material_index=ids[min(f.index//seg,len(cols)-1)] if f.index<nq else ids[0 if f.index==nq else min((nq-1)//seg,len(cols)-1)]
def gem(k,a,b,r,cols,cut='quartz',seg=6,neck=.7,skew=.25,**kw):
    """one crystal from a to b. cut: quartz = straight prism with a crooked pyramid; beryl = column with a flat top; tri = triangular glass prism; druse = short fat point"""
    a,b=Vector(a),Vector(b); d=b-a; cols=[cols] if isinstance(cols,str) else cols; n=len(k.parts); kw.setdefault('studs',False); kw.setdefault('smooth',False)
    if cut=='tri': seg=3
    if cut=='beryl': L,rr=[0,.55,.93,1],[r*.95,r,r,r*.74]
    elif cut=='druse': L,rr=[0,.35,1],[r,r,.02]
    elif cut=='tri': L,rr=[0,.2,.62,1],[r*.7,r*.85,r,.02]
    else: L,rr=[0,neck*.6,neck,1],[r*.92,r,r*1.02,.02]
    if cut not in('beryl','druse') and len(cols)<(3 if cut=='tri' else 2) and len(L)==4: L.pop(1); rr.pop(1)
    s=d.orthogonal().normalized()*r*skew; P=[a+d*q for q in L]
    if cut=='quartz': P[-1]=P[-1]+s
    k.tube(P,rr,cols[0],seg=seg,**kw); paint(k,n,cols,seg)
def lath(k,a,b,w,t,cols,side=(1,0,0),neck=.8,root=.8,tip=.5,ridge=0,**kw):
    """flat blade with a diamond section (selenite sword, digging claw). tip: -1..1 where across the width the point sits"""
    a,b=Vector(a),Vector(b); d=(b-a); u=Vector(side); u=(u-d.normalized()*u.dot(d.normalized())).normalized(); v=d.normalized().cross(u); cols=[cols] if isinstance(cols,str) else cols
    V=[]
    for q,m in ((0,root),(neck*.5,(1+root)/2),(neck,1)): c=a+d*q; V+=[c+u*w/2*m,c+v*t/2,c-u*w/2*m,c-v*t/2]
    V.append(b+u*w/2*tip); F=[(3,2,1,0)]+[(4*r+i,4*r+(i+1)%4,4*r+4+(i+1)%4,4*r+4+i) for r in (0,1) for i in range(4)]+[(8+i,8+(i+1)%4,12) for i in range(4)]
    n=len(k.parts); kw.setdefault('studs',False); kw.setdefault('smooth',False); k.mesh(V,F,cols[0],**kw)
    for o in k.parts[n:]:
        for j,c in enumerate(cols[1:]): o.data.materials.append(k.mat(c))
        for f in o.data.polygons: f.material_index=min(len(cols)-1,0 if f.index<5 else 1 if f.index<9 else 2)
def druse(k,sf,o,L,cols,cut='druse',seg=5,lean=(0,0,0),sink=.2,**kw):
    """crystals growing straight out of a surface: L = [(direction, length, radius)]"""
    for i,(d,l,r) in enumerate(L):
        p,n=sf.out(o,d); c=cols[i%len(cols)] if isinstance(cols[0],(list,tuple)) else cols; gem(k,p-n*sink,p+n*l+Vector(lean)*l,r,c,cut=cut,seg=seg,**kw)
def crackline(k,sf,pts,col,r=.05,lift=.3,seg=4,**kw):
    """crack / vein over the front of a surface, pts (x,z)"""
    P=[]
    for x,z in pts: l,n=sf.at(x,z); P.append(l+n*lift*r)
    k.tube(P,[r*.3]+[r]*(len(P)-2)+[r*.3],col,seg=seg,studs=False,smooth=False,**kw)
def geode(k,rings,cols,seg=22,lobe=(.07,.05),ph=0,sx=1,**kw):
    """hollow stone ball that opens towards -Y. rings = [(radius, y, z shift, colour index)] from the back pole round the rim into the cavity; the colour belongs to the strip that ENDS at the ring"""
    V=[(0,rings[0][1],rings[0][2])]; F=[]; mi=[]; m=len(rings)
    for j,(r,y,z,c) in enumerate(rings[1:]):
        w=min(1,max(0,(j-m*.25)/(m*.35)))
        for i in range(seg): a=2*pi*(i+.5)/seg; q=r*(1+w*(lobe[0]*sin(3*a+ph)+lobe[1]*sin(5*a+2*ph))); V.append((q*cos(a)*sx,y,z+q*sin(a)))
    V.append((0,rings[-1][1]+.1,rings[-1][2]))
    for i in range(seg): F.append((0,1+(i+1)%seg,1+i)); mi.append(rings[1][3])
    for j in range(m-2):
        for i in range(seg): a=1+j*seg; F.append((a+i,a+(i+1)%seg,a+seg+(i+1)%seg,a+seg+i)); mi.append(rings[j+2][3])
    a=1+(m-2)*seg
    for i in range(seg): F.append((a+i,a+(i+1)%seg,len(V)-1)); mi.append(rings[-1][3])
    o=k.mesh(V,F,cols[0],**kw)
    for c in cols[1:]: o.data.materials.append(k.mat(c))
    o.data.polygons.foreach_set('material_index',mi); return o
def prism(k,P,cols=None,col=None,cutoff=16,keel=-90,**kw):
    """triangular glass body along a path in the yz plane: P = [(x,y,z,r)], edges cut off so that studs fit on the flat sides; keel -90 = edge to the front / bottom"""
    n=len(P); V=[];F=[]; Q=[Vector(p[:3]) for p in P]; A=[keel+120*t+s*cutoff for t in range(3) for s in (-1,1)]
    for i,p in enumerate(P):
        t=(Q[min(i+1,n-1)]-Q[max(i-1,0)]).normalized(); u=Vector((1,0,0)); u=(u-t*u.dot(t)).normalized(); b=t.cross(u)
        V+=[Q[i]+(u*cos(rad(a))+b*sin(rad(a)))*p[3] for a in A]
        if i: F+=[((i-1)*6+j,(i-1)*6+(j+1)%6,i*6+(j+1)%6,i*6+j) for j in range(6)]
    F+=[tuple(range(6)),tuple((n-1)*6+j for j in range(6))]; kw.setdefault('smooth',False); i=len(k.parts); k.mesh(V,F,(cols or [col])[0],**kw)
    if cols: paint(k,i,cols,6)
