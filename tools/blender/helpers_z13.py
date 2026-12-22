"""helpers_z13: cooling lava, forged iron, charcoal and smoke for zone 13 (on top of helpers_z7 / helpers_z10)"""
from helpers_z7 import *
from helpers_z10 import paint, gem, lath, crackline
CHAR,BASALT,IRON,SOOT='#2b2422','#474049','#5a6068','#130c0c'
def cells(n,seed=1,jit=.35):
    """n scattered directions (spiral + noise): seeds for crustplates()"""
    q=random.Random(seed); o=[]
    for i in range(n):
        z=1-2*(i+.5)/n; r=math.sqrt(1-z*z); a=2.39996*i; s=jit*2/math.sqrt(n)
        o.append(Vector((r*cos(a)+q.gauss(0,s),r*sin(a)+q.gauss(0,s),z+q.gauss(0,s))).normalized())
    return o
def crustplates(k,sf,O,seeds,cols,gap=.13,lift=.2,deep=.12,scale=(1,1,1),keep=None,slope=.12,jag=0,seed=1,**kw):
    """cooling-lava crust: one plate per spherical Voronoi cell, laid on a (glowing) body; the cracks between them stay open.
    cols cycles or cols(d,i); keep(d) drops plates; lift = thickness (number or f(d)). about 20 triangles a plate"""
    O=Vector(O); S=Vector(scale); q=random.Random(seed); kw.setdefault('smooth',False)
    for i,s in enumerate(seeds):
        if keep and not keep(s): continue
        u=s.orthogonal().normalized(); v=s.cross(u); P=[(-3,-3),(3,-3),(3,3),(-3,3)]
        near=sorted((t for t in seeds if t is not s),key=lambda t:-t.dot(s))[:14]
        for t in near:                                             # clip against the bisector, moved inwards by half a gap
            n=s-t; a,b,c=u.dot(n),v.dot(n),s.dot(n)-gap/2*n.length; Q=[]
            f=lambda p:p[0]*a+p[1]*b+c
            for p,r in zip(P,P[1:]+P[:1]):
                fp,fr=f(p),f(r)
                if fp>=0: Q.append(p)
                if fp*fr<0: w=fp/(fp-fr); Q.append((p[0]+(r[0]-p[0])*w,p[1]+(r[1]-p[1])*w))
            P=Q
            if len(P)<3: break
        if len(P)<3: continue
        R_=[]
        for p in P:                                                # drop corners that sit on top of each other
            if not R_ or math.hypot(p[0]-R_[-1][0],p[1]-R_[-1][1])>.09: R_.append(p)
        if len(R_)>3 and math.hypot(R_[0][0]-R_[-1][0],R_[0][1]-R_[-1][1])<.09: R_.pop()
        P=R_; n=len(P)
        if n<3: continue
        cx=sum(p[0] for p in P)/n; cy=sum(p[1] for p in P)/n; L=lift(s) if callable(lift) else lift*q.uniform(.75,1.25)
        def pt(x,y,h):
            d=s+u*x+v*y; d=Vector((d.x*S.x,d.y*S.y,d.z*S.z)); l,m=sf.out(O,d); return l+m*h
        V=[pt(cx,cy,L*1.15)]+[pt(cx+(x-cx)*(1-slope),cy+(y-cy)*(1-slope),L*(1+q.uniform(-jag,jag))) for x,y in P]+[pt(x,y,-deep) for x,y in P]
        F=[(0,1+j,1+(j+1)%n) for j in range(n)]+[(1+j,1+n+j,1+n+(j+1)%n,1+(j+1)%n) for j in range(n)]+[tuple(1+n+j for j in range(n))]
        k.mesh(V,F,cols(s,i) if callable(cols) else cols[i%len(cols)],**kw)
def fire(k,at,h,r,cols,lean=(0,0),seg=6,wig=.22,d=None,rows=(0,.16,.4,.66,1),**kw):
    """tongue of flame, one colour per ring from the root up; d = direction instead of up"""
    a=Vector(at); D=Vector(d).normalized() if d else Vector((0,0,1)); s=D.orthogonal().normalized() if abs(D.z)<.9 else Vector((1,0,0)); n=len(k.parts); m=len(rows); P=[];R_=[]
    for i,t in enumerate(rows): P.append(a+D*h*t+s*wig*h*(sin(t*5.2)*.5)+Vector((lean[0]*h*t*t,lean[1]*h*t*t,0))); R_.append(r*(.72,1,.8,.45,.0)[min(4,int(t*4+.5))] if t<1 else .015)
    kw.setdefault('smooth',False); k.tube(P,R_,cols[0],seg=seg,studs=False,**kw); paint(k,n,cols,seg)
def smoke(k,P,n,cols,seg=7,puff=.22,**kw):
    """thick curl of ash smoke: P = (x,y,z,r) control points, lumpy radius, colour per ring"""
    p,r=curve(P,n); r=[q*(1+puff if i%2 else 1-puff*1.3) for i,q in enumerate(r)]; r[-1]=.02; i=len(k.parts); k.tube(p,r,cols[0],seg=seg,**{'studs':False,**kw}); paint(k,i,cols,seg)
def log(k,a,b,r,cols,seg=6,j=.1,seed=1,**kw):
    """charred stick / firewood: crooked, flat ends, last ring glowing"""
    q=random.Random(seed); a,b=Vector(a),Vector(b); d=b-a; m=len(cols)+1; L=[i/(m-1) for i in range(m)]; L[-2]=max(L[-2],1-.55/max(.6,d.length)*1.2)
    P=[a+d*t+Vector([q.uniform(-j,j) for _ in range(3)])*(0<t<1) for t in L]; n=len(k.parts); kw.setdefault('smooth',False); kw.setdefault('studs',False)
    k.tube(P,[r*q.uniform(.85,1.1) for _ in L[:-1]]+[r*.7],cols[0],seg=seg,**kw); paint(k,n,cols,seg)
def rivets(k,pts,r,col,seg=6,**kw):
    """pts = [(point, normal)]: low domes"""
    for p,n in pts: p,n=Vector(p),Vector(n).normalized(); k.tube([p-n*.1,p+n*r*.45,p+n*r*.8],[r,r*.9,r*.4],col,seg=seg,studs=False,**kw)
def hoop(k,c,rx,ry,w,t,col,rot=(0,0,0),seg=16,a0=None,a1=None,z=0,**kw):
    """flat iron band, axis z, outer size rx,ry; a0,a1 = open band"""
    kw.setdefault('studs',False); kw.setdefault('smooth',False)
    return hb.lathe(k,[(rx-t,-w/2),(rx,-w/2),(rx,w/2),(rx-t,w/2)],col,seg=seg,a0=a0,a1=a1,loop=True,sy=ry/rx,at=c,rot=rot,**kw)
def cyc(k,at,w,h,glow,ink,pit=0,slit=.13,hs=.62,core=None,**kw):
    """single big eye whose slit stops short of the lids: a full-height slit splits one eye into two"""
    p=rad(pit); f=Vector((0,-cos(p),sin(p))); d=min(w,h); a=Vector(at); k.eye(at,(w,h),glow,ink,pit=pit,slit=0,mirror=False,**kw)
    if core: k.blob((w*.5,d*.3,h*.72),core,e=1,nu=10,nv=5,at=a+f*d*.27,rot=(-pit,0,0),studs=False)
    k.blob((w*slit,d*.24,h*hs),ink,e=1,nu=8,nv=5,at=a+f*d*(.35 if core else .31),rot=(-pit,0,0),studs=False)
