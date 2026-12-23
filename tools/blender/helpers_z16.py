"""helpers_z16: storm pieces for zone 16 (on top of helpers_z7 / z8 / z10 / z13): faceted three-tone thunderheads, lightning, wind-torn cloth, flight feathers, broken marble"""
from helpers_z13 import *
from helpers_z8 import sharkteeth
from helpers_z12 import geye
INK,SLATE,STORM,HAZE,WHITE='#10131f','#2c3353','#4d5a8c','#b4bfe6','#fbfcff'
GOLD,GOLD2,BRONZE,MARB,MARB2='#f2b417','#a86a0c','#4a2f12','#ece6da','#a9a3ad'
def cloud(k,L,cols=(WHITE,HAZE,STORM),seed=1,j=.1,nu=9,nv=5,hi=.3,lo=-.2,e=.62,**kw):
    """thunderhead: hard faceted lumps L=[(x,y,z,w,d,h)], lit top / side / dark underside; studs follow the tone. never use smooth balls, they turn cute"""
    for i,(x,y,z,a,b,c) in enumerate(L):
        hb.rock(k,(a,b,c),cols[1],(x,y,z),nu=nu,nv=nv,e=e,seed=seed+i,j=j,rot=(0,0,(seed+i)*37%60),**kw); o=k.parts[-1]
        tone(k,o,cols[0],lambda p,n:n.z>hi); tone(k,o,cols[2],lambda p,n:n.z<lo)
def bolt(k,a,b,r,cols,side=(1,0,0),amp=.16,steps=3,end=.02,**kw):
    """3D lightning: straight runs with short hard side kicks, thick root, needle tip. All sections stay square to a-b and move forward only, so no face turns inside out"""
    a,b=Vector(a),Vector(b); d=b-a; L=d.length; e=d/L; u=Vector(side); u=(u-e*u.dot(e)).normalized(); v=e.cross(u); P=[a];R_=[r]
    for i in range(1,steps):
        t=i/steps; q=1-t*.55; P+=[a+d*(t-.03)+u*q*L*amp*.8,a+d*(t+.03)-u*q*L*amp*.55]; R_+=[r*q,r*q]
    P.append(b); R_.append(end); m=len(P); V=[p+(u*cos(pi*j/2)+v*sin(pi*j/2))*w for p,w in zip(P,R_) for j in range(4)]
    F=[(4*i+j,4*i+(j+1)%4,4*i+4+(j+1)%4,4*i+4+j) for i in range(m-1) for j in range(4)]+[(3,2,1,0),(4*m-4,4*m-3,4*m-2,4*m-1)]
    cols=[cols] if isinstance(cols,str) else cols; n=len(k.parts); k.mesh(V,F,cols[0],studs=False,smooth=False,**kw)
    if len(cols)>1: paint(k,n,cols,4)
def ribbon(k,P,w,cols,side=(0,0,1),n=6,th=.12,fork=.25,flutter=0,tip=.8,**kw):
    """strip of cloth in the wind along a path (diamond section, 8 triangles a step), swallow-tailed end; cols cycle along the length"""
    p=curve(P,n); S=Vector(side).normalized(); V=[];F=[];mi=[]; cols=[cols] if isinstance(cols,str) else cols; names=list(dict.fromkeys(cols))
    for i,c in enumerate(p):
        t=(p[min(i+1,n)]-p[max(i-1,0)]).normalized(); u=(S-t*S.dot(t)).normalized(); m=t.cross(u); c=c+m*flutter*sin(i*1.9); q=w/2*(1+(tip-1)*i/n); V+=[c+u*q,c+m*th/2,c-u*q,c-m*th/2]
        if i: F+=[(4*i-4+j,4*i-4+(j+1)%4,4*i+(j+1)%4,4*i+j) for j in range(4)]; mi+=[names.index(cols[(i-1)%len(cols)])]*4
    e=4*n; t=(p[-1]-p[-2]); 
    for j in (1,3): V[e+j]=V[e+j]-t*fork*4
    F+=[(3,2,1,0),(e,e+1,e+2,e+3)]; mi+=[0,mi[-1]]; i0=len(k.parts); kw.setdefault('studs',False); k.mesh(V,F,names[0],smooth=False,**kw)
    for o in k.parts[i0:]:
        for c in names[1:]: o.data.materials.append(k.mat(c))
        o.data.polygons.foreach_set('material_index',mi)
def column(k,at,r,h,rot=(0,0,0),col=MARB,dark=MARB2,flutes=9,broken=.5,base=True,seed=1,cap=None,**kw):
    """fluted marble drum, axis z, broken upper edge; base = square-cut torus ring"""
    q=random.Random(seed); n=len(k.parts); s=flutes*2; o=hb.lathe(k,[(r,0),(r,h*.5),(r,h)],col,seg=s,mod=lambda a,i:1 if int(round(a/360*s))%2 else .86,smooth=False,studs=False,**kw)
    for v in o.data.vertices:
        if v.co.z>h*.9: v.co.z+=q.uniform(-broken,broken*.4)
    tone(k,o,dark,lambda p,m:abs(m.z)<.5 and (int(round(math.degrees(math.atan2(p.y,p.x))/360*s-.5))%2==0)); k.toned.remove(o)
    if base: hb.lathe(k,[(r*1.0,-.05),(r*1.28,0),(r*1.28,h*.16),(r*1.05,h*.24)],cap or col,seg=14,smooth=False,studs=False)
    k.group(n,T(*at,rx=rot[0],ry=rot[1],rz=rot[2]))
def quills(k,L,w,cols,side,t=.16,neck=.72,tip=-.5,root=.55,**kw):
    """flight feathers as knife blades: L=[(root point, tip point)]"""
    for i,(a,b) in enumerate(L): lath(k,a,b,w[i%len(w)] if isinstance(w,(list,tuple)) else w,t,cols[i%len(cols)] if isinstance(cols[0],(list,tuple)) else cols,side=side,neck=neck,tip=tip,root=root,**kw)
def flat(k,pts,y,col,th=.16,at=(0,0),flip=1,**kw):
    """layer of a face on a flat front: outline (x,z), front at depth y"""
    return k.slab([(flip*x+at[0],z+at[1]) for x,z in pts][::flip],th,col,bevel=0,at=(0,y+th/2,0),studs=False,**kw)
