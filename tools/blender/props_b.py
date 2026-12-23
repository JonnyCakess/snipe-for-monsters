"""props of zones 7 to 12. python3 props_b.py [zones]   (see props_lib.py)"""
from props_lib import *
from props_a import leafy, ooze
def star5(r,q=.45,n=5): return hb.star(n,r,r*q)
def plate(outline,th,tok,at,rot=(0,0,0),bev=.08,**kw): K[0].slab(outline,th,c(tok),bevel=bev,at=at,rot=rot,**{'studs':False,**kw})
def boulder(size,at,tok,seed=1,**kw): rock(size,(at[0],at[1],at[2]+size[2]*.36),tok,seed=seed,**kw)
def snowcap(size,at,**kw): lump(size,at,'w',e=.6,**kw)
# ---- 7 Frostbite Peaks
@prop(7,'SnowPine','L',1.9)
def _():
    trunk([(0,0,0,1.5),(.2,0,3,1.2),(0,0,5,1)],'t',n=3,seg=7); lump((9.6,8.4,1.6),(0,0,.1),'w',e=.8,nu=14,nv=3)
    for i,(w,z,h) in enumerate(((6.2,3,5.2),(5,6.4,4.8),(3.7,9.8,4.4),(2.4,13,4))):
        n=mark(); lathe([(0,.5),(w*.72,.1),(w,-.5),(w*.93,.1),(w*.5,h*.55),(w*.16,h),(0,h)],(0,0,0),'g',seg=12,mod=lambda a,j:1+(.13 if int(round(a/30))%2 else -.05)*(j in(1,2,3)),smooth=False,t3=True)
        lathe([(w*.66,h*.36),(w*.7,h*.33),(w*.47,h*.64),(w*.14,h*1.06),(0,h*1.1)],(0,0,0),'w',seg=12,mod=lambda a,j:1+(.13 if int(round(a/30))%2 else -.05)*(j<2),smooth=False,studs=False); shift(n,.3*(i%2),0,z,2*(-1)**i,0,i*17)
    for x,y,z,l in ((-4.2,-3.4,3,1.8),(2.6,-4.4,3,2.3),(4.9,-1.6,3.2,1.4),(-1.2,-4.2,6.4,1.6),(3,-2.6,6.4,1.3)): cone((x,y,z),(x,y,z-l),.34,'i',seg=5)
    lump((1.5,1.5,1.7),(0,0,17.5),'w',e=.8,nu=7,nv=4,studs=False)
@prop(7,'FrozenArch','M')
def _():
    g=lambda a,b,r,t,s=6: gem(K[0],a,b,r,[c(t+'-'),c(t),c('w')],seg=s,cut='beryl',studs=True)
    g((-3.1,0,0),(-3,0,6),1.6,'d'); g((3.1,0,0),(3.1,.1,6.6),1.5,'d'); g((-3.4,0,5.2),(.4,0,8.4),1.35,'i'); g((3.4,0,5.8),(-.2,0,8.4),1.3,'i')
    snowcap((5.4,3.2,1.3),(0,0,8.7),nu=10,nv=4); snowcap((3,3,1),(-3.2,0,6.6),nu=8,nv=3); snowcap((2.4,2.6,.9),(3.4,0,7.3),nu=8,nv=3); lump((9,4.2,1.3),(0,0,.1),'w',e=.8,nu=12,nv=3,studs=False)
    for x,z,l in ((-1.6,6.2,2),(-.6,7,2.8),(.5,7.1,1.9),(1.4,6.5,1.4)): cone((x,-.5,z),(x,-.5,z-l),.34,'i+',seg=5)
@prop(7,'IceCrystals','M')
def _():
    for a,b,r,t in (((0,.4,0),(.5,.4,8.6),1.4,'i'),((-.9,.2,0),(-3.4,-.2,5.6),1.05,'d'),((.9,.2,0),(3.5,-.3,5.2),1.05,'d'),((.3,-.9,0),(.9,-2.5,3.4),.75,'v'),((-.5,-.8,0),(-1.6,-2.2,2.6),.6,'i'),((.8,1,0),(1.9,1.8,6),.85,'v')): gem(K[0],a,b,r,[c(t+'-'),c(t),c(t+'+')],seg=6,studs=r>1.2)
    lump((6.4,5,1.4),(0,0,.1),'w',e=.75,nu=11,nv=4); boulder((1.6,1.4,1.2),(-2.7,-1.5,0),'s',4,studs=False)
@prop(7,'SnowRock','S')
def _():
    boulder((3.6,2.8,2.4),(0,.1,0),'s',12); snowcap((3.1,2.4,.9),(0,.2,2),nu=8,nv=3)
    for x,l in ((-.9,.9),(.5,.6)): tube([(x,-.9,2.1),(x,-1.3,1.7),(x,-1.35,2-l)],[.4,.4,.14],'w',seg=5)
    snowcap((1.6,1.2,.7),(1.5,-1,.2),nu=7,nv=3,studs=False)
@prop(7,'IceShards','S')
def _():
    for a,b,r,t in (((0,.2,0),(.3,.2,3.8),.6,'i'),((-.4,0,0),(-1.6,-.3,2.5),.48,'d'),((.4,0,0),(1.6,-.2,2.2),.48,'v'),((0,-.4,0),(.3,-1.3,1.4),.36,'i')): gem(K[0],a,b,r,[c(t+'-'),c(t),c('w')],seg=5)
    lump((3,2.5,.9),(0,0,.1),'w',e=.8,nu=9,nv=3)
@prop(7,'SnowStump','S')
def _():
    lathe([(0,0),(1.35,0),(1.05,.7),(1.1,2),(0,2.05)],(0,0,0),'t',seg=9,smooth=False,studs=False); snowcap((2.7,2.6,1),(0,0,2.2),nu=9,nv=4)
    for a in (-60,40,150,220): x,y=cos(rad(a)),sin(rad(a)); tube([(x*.8,y*.8,.8),(x*1.5,y*1.5,.35),(x*1.95,y*1.95,.02)],[.45,.3,.1],'t-',seg=5)
    for x,l in ((-.7,1.1),(.2,1.5),(.8,.8)): cone((x,-1.15,2),(x,-1.2,2-l),.18,'i',seg=4)
    lump((3.4,2.8,.6),(.1,-.1,0),'w',e=.8,nu=9,nv=3,studs=False)
# ---- 8 Bubble Lagoon
@prop(8,'CoralTree','L')
def _():
    boulder((8.4,6.4,3.4),(0,0,0),'s',3,nu=11); boulder((5,4,2.6),(.6,.6,1.6),'s',8,nu=9)
    def arm(P,t='c',seg=8):
        p=curve(P,6); n=mark(); K[0].tube([q[0:3] if 0 else q for q in p[0]],p[1],c(t),seg=seg,smooth=False); three(t,K[0].parts[n:])
    arm([(0,0,2,1.9),(-.2,0,6,1.5),(.2,0,9.4,1.35),(.4,0,12.4,1.05),(.2,0,16.2,1.25)]); arm([(0,0,6.4,1.2),(-2.4,0,8.6,1.15),(-4.8,-.2,10.6,1.0),(-5,-.2,14,1.2)]); arm([(.2,0,8.4,1.2),(2.8,.2,10,1.1),(5,.2,12,1),(5.4,.2,15,1.15)]); arm([(-3.4,-.2,9.6,.8),(-2.6,-1.4,11.6,.75),(-2.4,-1.8,13.2,.85)],seg=7); arm([(3.4,.2,10.6,.8),(3.2,-1.6,12,.7),(3,-2,13.4,.8)],seg=7)
    for x,y,z,r in ((.2,0,16.4,1.3),(-5,-.2,14.2,1.25),(5.4,.2,15.2,1.2),(-2.4,-1.8,13.3,.9),(3,-2,13.5,.85)): lump((r*2,r*2,r*1.2),(x,y,z),'c+',e=.9,nu=8,nv=4,studs=False)
    coral(K[0],(3.2,-2.2,.8),(.3,-.2,1),1.5,.42,c('p'),c('p+'),depth=2,seed=4); coral(K[0],(-3.2,-2,1),(-.3,-.2,1),1.3,.4,c('b'),c('b+'),depth=2,seed=2)
    n=mark(); lathe([(0,0),(1.3,0),(1.1,.4),(0,.55)],(0,0,0),'w',seg=9,studs=False); shift(n,.6,-2.6,2.6,70,0,0)
@prop(8,'GiantClam','M')
def _():
    def shell(sg,n0,tok):
        k=K[0]; m=11
        def fn(u,v): a=rad(-82+164*u); r=3.9*(v**.75)*(1+.07*cos(u*2*pi*5.5)); return Vector((sin(a)*r,-cos(a)*r*.0+(-cos(a)*r+1.8)*1.0,sg*(1.55*sin(pi*min(1,v*1.02)*.62)+.12*cos(u*2*pi*5.5)*v)))
        n=mark(); hb.sheet(k,fn,m,5,.4,c(tok),smooth=False); three(tok,k.parts[n:]); return n
    n=shell(-1,0,'p'); shift(n,0,.2,1.7); n=shell(1,0,'p'); shift(n,0,1.9,2.2,-52,0,0)
    lump((6,4.4,1.3),(0,-.3,1.6),'c',e=.8,nu=12,nv=4,studs=False,t3=False); lump((2,2,2),(0,-.9,2.8),'w+',e=1,nu=11,nv=7,studs=False,t3=False); lump((.55,.35,.55),(-.4,-1.75,3.3),'#ffffff',e=1,nu=6,nv=3,studs=False,t3=False)
    boulder((2,1.6,1.1),(-3,-1.7,0),'s',5,studs=False); coral(K[0],(3.1,-1.2,.2),(.2,-.1,1),1.1,.34,c('b'),c('b+'),depth=1,seed=3); lump((7.4,5.6,1),(0,0,.05),'s+',e=.8,nu=12,nv=3,studs=False)
@prop(8,'LagoonPalm','M')
def _():
    lump((5.4,4.4,1.6),(-.6,0,.1),'s',e=.75,nu=11,nv=4); p,r=curve([(-1.6,0,0,.95),(-1.2,0,3,.7),(0,0,6.4,.6),(1.5,0,9.2,.55)],8)
    for i in range(8): cone(p[i],p[i+1]+(p[i+1]-p[i])*.12,r[i]*1.12,'t' if i%2 else 't+',seg=7) if 0 else tube([p[i],p[i+1]],[r[i]*.86,r[i]*1.16],'t' if i%2 else 't+',seg=7,smooth=False)
    for i in range(7): blade((1.5,0,9.2),i*51.4+12,4.9-(i%2)*.8,1.9,('g','g+','g-')[i%3],up=.24 if i%2 else .4,droop=.72,nv=5,studs=i%2==0,th=.24)
    for x,y in ((1.0,-.8),(2.2,-.7),(1.7,.8)): lump((1.05,1.05,1.05),(x,y,8.7),'t-',e=1,nu=7,nv=4,studs=False,t3=False)
    n=mark(); plate(star5(.95),.4,'r',(0,0,0),(80,0,14)); shift(n,1,-1.8,.62)
@prop(8,'CoralBush','S')
def _():
    boulder((2.6,2.2,1.1),(0,0,0),'s',6)
    for i,(x,y,a) in enumerate(((0,.1,(0,0,1)),(-.6,-.2,(-.7,-.2,1)),(.6,-.2,(.7,-.3,1)))): coral(K[0],(x,y,.6),a,1.25,.34,c('p'),c('p+'),depth=1,seed=i+5,split=3 if i==0 else 2,seg=5)
@prop(8,'StarRock','S')
def _():
    boulder((3.6,2.6,2.3),(0,.2,0),'s',14); n=mark(); plate(star5(1.15,.48),.45,'r',(0,0,0)); lump((.5,.4,.5),(0,-.2,0),'y',e=1,nu=6,nv=3,studs=False,t3=False); shift(n,-.3,-1.15,1.2,-22,8,0)
    lump((1.6,1.4,.6),(.6,.4,2.2),'g',e=.6,nu=7,nv=3,studs=False)
    n=mark(); lathe([(0,0),(.55,0),(.42,.3),(.2,.7),(0,1.1)],(0,0,0),'w',seg=7,studs=False,smooth=False); shift(n,1.7,-1,.15,58,0,24)
@prop(8,'Anchor','S')
def _():
    n=mark(); t='b--'; tube([(0,0,.3),(0,0,3.7)],.28,t,seg=6); tube([(-1.1,0,3.1),(1.1,0,3.1)],.24,t,seg=6); tube([(-1.5,0,1.4),(-1.2,0,.6),(0,0,.2),(1.2,0,.6),(1.5,0,1.4)],[.1,.3,.36,.3,.1],t,seg=6)
    for s in (-1,1): cone((s*1.35,0,1.0),(s*1.75,0,1.9),.42,t,seg=4)
    hoop(K[0],(0,0,4.15),.5,.5,.2,.2,c(t),rot=(90,0,0),seg=9); shift(n,.1,0,0,8,14,0); lump((3.4,2.4,.9),(0,0,.1),'s+',e=.8,nu=9,nv=3); lump((.9,.7,1),(-1,-.7,.5),'c',e=.7,nu=6,nv=4,studs=False)
# ---- 9 Abyssal Trench
@prop(9,'KelpTower','L')
def _():
    boulder((9.4,7.6,4.6),(0,0,0),'r',21,nu=11,nv=5); K[0].glow(c('g'),c('y'))
    for i,(x,y,h,ph) in enumerate(((-2.4,.4,17,0),(1,1.2,21,2),(3.5,-.7,13,4))):
        P=[(x+sin(ph+j*1.25)*.95,y+cos(ph+j*1.25)*.3,2+h*j/6,(.75-.09*j)) for j in range(7)]; p,r=curve(P,12); tube(p,r,'k',seg=6,smooth=False)
        for j in range(1,12):
            a=0 if j%2 else 180; q=p[j]; blade(tuple(q),a+(-35 if a==0 else 35),2.7-j*.09,1.05,'k+' if j%3 else 'k',up=.55,droop=.35,nv=3,th=.16)
        for j in (4,8): q=p[j]; lump((1,1,1.1),(q.x+.75,q.y-.8,q.z),'g',e=1,nu=8,nv=5,studs=False,t3=False)
    lump((1.6,.6,1.6),(-2.2,-3.1,2),'v',e=.9,nu=8,nv=4,studs=False); lump((1,.5,1),(1.8,-3.3,1.6),'v+',e=.9,nu=7,nv=3,studs=False)
@prop(9,'VentChimney','M')
def _():
    K[0].glow(c('y')); boulder((6.6,5.4,2.4),(0,0,0),'d',22,nu=10)
    def vent(x,y,h,r,s):
        n=mark(); q=random.Random(s); prof=[(0,0),(r*1.35,0),(r*1.05,h*.3),(r*1.1,h*.45),(r*.85,h*.7),(r*.95,h*.95),(r*.75,h),(r*.5,h*.9),(0,h*.88)]; lathe(prof,(0,0,0),'r',seg=9,mod=lambda a,i:1+.06*sin(rad(a*3+i*50)),smooth=False,t3=True); lathe([(0,0),(r*.55,0),(0,.2)],(0,0,h*.93),'y',seg=8,studs=False); shift(n,x,y,.6,0,3,0)
    vent(-.7,.4,7.6,1.7,1); vent(2,-.7,3.4,1.0,2); vent(1.7,1.4,5,.85,3)
    for P in ([(-1.2,-1.6,2.4),(-.8,-1.5,3.4),(-1.2,-1.35,4.3)],[(-2,-2.35,1),(-1.6,-2.2,1.6),(-1.9,-1.9,2.2)]): tube(P,[.16,.24,.08],'y',seg=4)
@prop(9,'WhaleRibs','M')
def _():
    p=curve([(-4.2,0,.6),(-1.4,0,.95),(1.6,0,.9),(4.2,0,.5)],7)
    for q in p: lump((1.15,1.5,.9),tuple(q),'b',e=.6,nu=7,nv=3,t3=False,studs=False)
    for i in range(4):
        x=-3.2+i*2.1; h=(6.2,7.4,6.8,5)[i]
        for s in (-1,1): tube([(x,s*.5,.7),(x-.1,s*2.5,h*.2),(x,s*2.9,h*.5),(x+.2,s*2.1,h*.84),(x+.45,s*.9,h)],[.42,.55,.5,.4,.07],'b' if s<0 else 'b-',seg=6)
    lump((9,6.4,1),(0,0,.05),'d',e=.8,nu=12,nv=3); K[0].glow(c('g')); 
    for x,y in ((-1.9,-1.4),(2.3,.9)): tube([(x,y,.3),(x,y,1.3)],[.2,.16],'p',seg=5); lump((.7,.7,.6),(x,y,1.5),'g',e=1,nu=6,nv=4,studs=False,t3=False)
@prop(9,'GlowTubes','S')
def _():
    K[0].glow(c('g'))
    for x,y,h,r in ((-.9,.2,2.7,.52),(0,-.5,1.8,.46),(.8,.45,3.5,.55),(1.35,-.5,1.3,.38)): lathe([(0,0),(r*.8,0),(r*.75,h*.7),(r*1.1,h),(r*.7,h*1.02),(0,h*.96)],(x,y,.2),'p',seg=8,studs=False,t3=True); lump((r*1.1,r*1.1,.35),(x,y,h+.22),'g',e=1,nu=7,nv=3,studs=False,t3=False)
    lump((3.4,2.6,1),(.1,0,.1),'d',e=.7,nu=9,nv=3)
@prop(9,'LampCoral','S')
def _():
    K[0].glow(c('g')); boulder((2.4,2.1,1),(0,0,0),'r',7)
    for P,s in (([(0,0,.5),(-.2,0,1.6),(-1.1,-.1,2.4),(-1.2,-.3,3)],.85),([(0,0,.8),(.4,0,1.9),(1.2,-.1,2.9),(1.1,-.4,3.7)],.95),([(0,-.1,.5),(.4,-.6,1.2),(.5,-1.1,1.7)],.6)): tube(P,[.34]+[.27]*(len(P)-2)+[.18],'v',seg=6); q=P[-1]; lump((s,s,s*1.1),(q[0],q[1],q[2]+s*.3),'g',e=1,nu=8,nv=4,studs=False,t3=False)
@prop(9,'AbyssRock','S',1.5)
def _():
    boulder((3.6,3,2.7),(0,.1,0),'r',31)
    for x,y,z,s in ((-.8,-1.35,1.3,1),(.6,-1.3,1.9,.7),(.1,-1.5,.6,.55))[:2]: n=mark(); hoop(K[0],(0,0,0),s*.5,s*.5,.25,s*.16,c('v'),rot=(80,0,0),seg=8); shift(n,x,y,z)
    lump((1.8,1.5,.6),(.5,.3,2.5),'k',e=.6,nu=7,nv=3,studs=False); tuft((-1.4,-.9,0),4,1.5,[c('k'),c('k+')],r=.2,spread=.5)
# ---- 10 Crystal Caverns
def gm(a,b,r,t,s=6,**kw): gem(K[0],a,b,r,[c(t+'-'),c(t),c(t+'+')],seg=s,**kw)
@prop(10,'CrystalSpire','L')
def _():
    boulder((10.4,8.4,4),(0,0,0),'r',41,nu=11,nv=5)
    for a,b,r,t in (((0,.4,1),(.6,.5,21),2.5,'c'),((-1.6,0,1),(-6,-.6,14),1.7,'v'),((1.7,.2,1),(6.2,-.4,15.4),1.75,'p'),((.6,-1.4,1),(1.7,-4,9),1.2,'c'),((-2.6,.6,1),(-6.6,.8,7.4),1.1,'p'),((2.8,-.6,1),(6.8,-1.4,7),1,'v'),((-.8,-1.8,1),(-2,-4,5.6),.8,'p'),((1.4,1.8,1),(2.6,3.2,12),1.2,'v')): gm(a,b,r,t,studs=r>1.6)
    for x,y,z in ((-3.4,-3.2,1.2),(3.2,-3.2,1)): boulder((2.2,1.8,1.6),(x,y,0),'d',int(x*x))
@prop(10,'GeodeRock','M',1.6)
def _():
    n=mark(); boulder((7,4.6,7),(0,.5,-.4),'r',44,nu=12,nv=6)
    def ring(r,y,t,jag=.06,seed=1): q=random.Random(seed); n=mark(); hb.lathe(K[0],[(0,0),(r,0),(r*.96,.3),(0,.3)],c(t),seg=12,sy=1.12,mod=lambda a,i,q=q,m=[1+q.uniform(-jag,jag) for _ in range(13)]:m[int(round(a/30))%12],smooth=False,studs=False); shift(n,0,y,2.75,90,0,0)
    ring(2.35,-1.55,'o'); ring(2.05,-1.72,'w'); ring(1.75,-1.88,'v-')
    q=random.Random(3)
    for i in range(11): a=rad(i*33); d=1.25 if i%3 else .5; x,z=cos(a)*d,2.75+sin(a)*d*1.1; gm((x*1.1,-1.8,z),(x*.8,-2.6-q.uniform(0,.8),z+q.uniform(-.2,.3)),.42,('c','p','v')[i%3],5)
    boulder((2,1.6,1.3),(-3.4,-1.5,0),'r',3,studs=False); gm((3,-1,0),(3.8,-1.8,2),.45,'p',5)
@prop(10,'CrystalFan','M')
def _():
    boulder((5.8,4,2),(0,.1,0),'r',47,nu=9)
    for i,(a,l,t,r) in enumerate(((0,9.4,'p',1.15),(-24,7.8,'v',1),(24,8,'c',1),(-48,6,'c',.85),(48,5.8,'p',.85),(-72,3.8,'v',.65),(72,3.8,'v',.65))): d=(sin(rad(a)),-.06*(i%2),cos(rad(a))); gm((d[0]*.6,.2-.2*(i%2),.8),(d[0]*l,d[1]*l-.1,.8+d[2]*l),r,t,studs=r>.9)
    for x in (-1.2,.4,1.5): gm((x,-1.2,.6),(x*1.2,-2.3,2.2),.42,'c',5)
@prop(10,'GemShards','S')
def _():
    for a,b,r,t in (((0,.2,0),(.2,.2,4),.62,'c'),((-.4,0,0),(-1.7,-.3,2.8),.5,'p'),((.4,0,0),(1.7,-.2,2.6),.5,'v'),((0,-.4,0),(-.3,-1.4,1.5),.36,'c')): gm(a,b,r,t,5)
    boulder((2.8,2.3,.9),(0,0,0),'r',9)
@prop(10,'Stalagmite','S')
def _():
    lathe([(0,0),(1.5,0),(1.2,.7),(1.05,1.3),(.7,2),(.62,2.7),(.3,3.6),(.1,4.2),(0,4.25)],(-.1,.2,0),'r',seg=8,mod=lambda a,i:1+.08*sin(rad(a*3+i*60)),smooth=False,t3=True); lathe([(0,0),(.8,0),(.55,.8),(.25,1.7),(0,1.9)],(1.2,-.7,0),'r',seg=7,smooth=False,t3=True,studs=False)
    gm((-1,-.7,.1),(-1.6,-1.5,1.3),.3,'c',5); gm((-.5,-1,0),(-.6,-1.7,.9),.24,'p',5)
@prop(10,'OreRock','S')
def _():
    boulder((3.6,2.8,2.6),(0,.1,0),'r',52)
    for x,y,z,s in ((-.9,-1.25,1,1),(.6,-1.2,1.7,.8),(.2,-1.45,.5,.6),(.8,.1,2.5,.9)): rock((s,s*.7,s*.8),(x,y,z),'o',seed=int(z*10),nu=6,nv=3,studs=False)
# ---- 11 Toybox Carnival
@prop(11,'CircusTent','L',2.1)
def _():
    k=K[0]
    def stripes(prof,seg,cols,z0=0,**kw):
        n=mark(); hb.lathe(k,prof,c(cols[0]),seg=seg,smooth=False,**kw); o=k.parts[n]; tone(k,o,c(cols[1]),lambda p,m:int((math.degrees(math.atan2(p.y,p.x))%360)/(360/(seg/2)))%2==1); shift(n,0,0,z0)
    stripes([(6,0),(6.2,0),(6.3,6.4),(6,6.4)],16,('r','w')); stripes([(7.3,0),(7.5,.3),(3.4,4.6),(1.1,8),(.5,9.4),(0,9.5)],16,('r','w'),5.9)
    n=mark(); hb.lathe(k,[(6.6,.7),(7.55,.5),(7.7,-.7),(7.3,-.75)],c('y'),seg=16,mod=lambda a,i:1,smooth=False,studs=False); shift(n,0,0,5.9)
    for i in range(16): a=rad(22.5*i+11); lump((1.5,.5,1.4),(cos(a)*7.4,sin(a)*7.4,5.1),'y' if i%2 else 'b',e=.8,nu=6,nv=3,rot=(0,0,math.degrees(a)+90),studs=False,t3=False)
    plate([(-1.9,0),(1.9,0),(1.5,3),(0,5.2),(-1.5,3)],.5,'b-',(0,-6.1,0)); 
    for s in (-1,1): plate([(0,0),(1.5,0),(1.2,1.5),(.1,4.6)],.5,'y',(s*.6,-6.35,.1),(0,0,0)) if s>0 else plate([(0,0),(-1.5,0),(-1.2,1.5),(-.1,4.6)],.5,'y',(-.6,-6.35,.1))
    tube([(0,0,15),(0,0,18.6)],.2,'t',seg=5); plate([(0,0),(2.8,-.4),(2,-1),(2.8,-1.6),(0,-2)],.3,'b',(.1,0,18.6)); lump((.8,.8,.8),(0,0,18.8),'y',e=1,nu=6,nv=4,studs=False,t3=False)
@prop(11,'ToyBlocks','M')
def _():
    def cube(s,at,t,yaw,sign):
        n=mark(); block((s,s,s),(0,0,0),t,bev=.32); block((s*.74,.24,s*.74),(0,-s/2,s*.13),'w',studs=False,bev=.1)
        if sign=='star': plate(star5(s*.32),.3,t+'-',(0,-s/2-.1,s*.5),(0,0,0))
        elif sign=='moon': plate([(cos(rad(a))*s*.3,sin(rad(a))*s*.3) for a in range(40,321,28)]+[(.05*s+cos(rad(a))*s*.2,sin(rad(a))*s*.2) for a in range(300,59,-30)],.3,t+'-',(0,-s/2-.1,s*.5))
        else: plate([(cos(rad(a))*s*.28,sin(rad(a))*s*.28) for a in range(0,360,40)],.3,t+'-',(0,-s/2-.1,s*.5))
        shift(n,*at,0,0,yaw)
    cube(3.5,(-1.8,.2,0),'r',8,'star'); cube(3.3,(1.9,0,0),'b',-14,'moon'); cube(3,(0,.2,3.4),'y',20,'dot'); cube(2.1,(.1,.2,6.4),'g',-12,'star')
    lump((1.4,1.4,1.4),(-.4,-2.4,.7),'p',e=1,nu=9,nv=5,studs=False)
@prop(11,'PopcornCart','M')
def _():
    block((5,3,2.4),(0,0,1.1),'r',bev=.3); block((5.5,3.5,.5),(0,0,3.5),'y',bev=.12); block((4.4,2.6,1.7),(0,0,4),'w-',bev=.1,studs=False)
    q=random.Random(4)
    for i in range(8): lump((1.25,1.25,1),(-1.6+i%4*1.05+q.uniform(-.2,.2),-.6+i//4*1.2,5.7+q.uniform(0,.5)*(1 if i%4 in(1,2) else .3)),'w' if i%3 else 'y+',e=.9,nu=6,nv=3,studs=False,t3=False)
    for x in (-2.35,2.35):
        for y in (-1.3,1.3): tube([(x,y,3.9),(x,y,8.3)],.16,'y',seg=5)
    for i in range(6): block((.98,4.2,.7),(-2.45+i*.98,0,8.2),'r' if i%2 else 'w',bev=.12); n=mark(); lathe([(0,0),(.49,0),(.49,.3),(0,.3)],(0,0,0),'r' if i%2 else 'w',seg=8,studs=False); shift(n,-2.45+i*.98,-1.95,8.25,90,0,0)
    for x in (-1.5,1.5): n=mark(); hoop(K[0],(0,0,0),1.35,1.35,.35,.3,c('y'),rot=(0,0,0),seg=12); [tube([(cos(rad(a))*1.2,sin(rad(a))*1.2,0),(-cos(rad(a))*1.2,-sin(rad(a))*1.2,0)],.1,'y',seg=4) for a in (0,60,120)]; lathe([(0,-.25),(.4,-.25),(.4,.25),(0,.25)],(0,0,0),'b',seg=7,studs=False); shift(n,x,-1.75,1.3,90,0,0)
    tube([(2.5,0,3),(3.5,0,3.2),(3.8,0,3.1)],.18,'t',seg=5)
@prop(11,'StarBall','S')
def _():
    k=K[0]; n=mark(); k.blob((2.9,2.9,2.8),c('y'),e=1,nu=12,nv=8,at=(0,0,1.35),smooth=False); o=k.parts[n]; tone(k,o,c('r'),lambda p,m:p.z>1.75); tone(k,o,c('b'),lambda p,m:p.z<.95)
    n=mark(); plate(star5(.75),.3,'w',(0,0,0)); shift(n,0,-1.38,1.4)
@prop(11,'PartyDrum','S')
def _():
    lathe([(0,0),(1.3,0),(1.3,.4),(1.18,.45),(1.18,1.85),(1.3,1.9),(1.3,2.3),(0,2.35)],(0,0,0),'b',seg=12,studs=False); 
    for z in (0,1.88): lathe([(1.15,0),(1.4,0),(1.4,.45),(1.15,.45)],(0,0,z),'y',seg=12,studs=False)
    lathe([(0,0),(1.2,0),(0,.12)],(0,0,2.32),'w',seg=12,studs=False)
    for i in range(4): a,b=rad(90*i-120),rad(90*i-75); tube([(cos(a)*1.24,sin(a)*1.24,.4),(cos(b)*1.24,sin(b)*1.24,1.95)],.08,'w',seg=3)
    for y,s in ((-.35,1),(.25,-1)): tube([(-1.5*s,y,2.6),(1.1*s,y+.3*s,2.75)],[.1,.14],'t+',seg=5); lump((.45,.4,.4),(1.2*s,y+.3*s,2.75),'r',e=1,nu=6,nv=3,studs=False,t3=False)
@prop(11,'GiftBox','S')
def _():
    n=mark(); block((2.5,2.5,2),(0,0,0),'p',bev=.12); block((2.8,2.8,.7),(0,0,1.95),'p+',bev=.12); block((.6,2.9,2.72),(0,0,0),'y',bev=.05,studs=False); block((2.9,.6,2.74),(0,0,0),'y',bev=.05,studs=False)
    for s in (-1,1): tube([(0,0,2.7),(s*.7,0,3.4),(s*1.3,0,3.2),(s*.9,0,2.75),(0,0,2.75)],[.18,.26,.28,.24,.16],'y+',seg=5)
    lump((.6,.6,.5),(0,0,2.85),'y',e=.9,nu=6,nv=3,studs=False,t3=False); shift(n,0,0,0,0,0,14)
# ---- 12 Haunted Hollow
@prop(12,'HollowOak','L')
def _():
    trunk([(0,0,0,2.3),(-.1,0,3,1.75),(-.6,0,7,1.55),(-1.4,0,10.6,1.3),(-1.8,0,13,.8),(-1.4,0,16.4,.15)],'t',n=9,seg=9,seed=7,j=.16,studs=True)
    for i,(a,l) in enumerate(((-65,4),(0,3.6),(80,3.6),(170,4.2),(225,3.7))): x,y=cos(rad(a)),sin(rad(a)); trunk([(x,y,2.2,1.1),(x*l*.55,y*l*.55,1,.75),(x*l,y*l,0,.2)],'t-',n=3,seg=6,seed=i)
    trunk([(-.8,0,8.6,1),(2,-.2,11,.85),(4.6,0,13.2,.65),(5.4,.2,17,.12)],'t',n=6,seg=7,seed=2); trunk([(3.9,0,12.6,.55),(6.4,-.4,13.6,.4),(7.6,-.4,15.6,.08)],'t',n=4,seg=6,seed=3); trunk([(-1.1,0,9.6,.95),(-4,-.2,11.4,.75),(-6.2,0,13.6,.5),(-6.4,.3,16.6,.1)],'t',n=6,seg=7,seed=4); trunk([(-4.6,0,12,.45),(-6.8,-.6,11.8,.35),(-8,-.8,12.9,.08)],'t',n=3,seg=5,seed=5)
    K[0].glow(c('l')); 
    for x,z,s in ((-.9,5.8,1),(.35,5.6,1.15)): plate([(-.6*s,.5*s),(.5*s,.1*s),(.45*s,-.45*s),(-.35*s,-.35*s)][::1 if x<0 else 1],.5,'l',(x,-1.6,z),(0,0 if x<0 else 180,0))
    plate([(-1.2,.2),(-.6,-.1),(-.1,.25),(.5,-.1),(1.1,.3),(.8,-.6),(.2,-.35),(-.3,-.8),(-.8,-.4)],.5,'l',(-.25,-1.65,3.9))
    tube([(4.8,-.1,13.2),(4.8,-.3,9.6)],.09,'d',seg=4); n=mark(); gourd(K[0],[(.55,-.8),(1.05,-.35),(1.05,.35),(.5,.8)],c('o'),c('o-'),lobes=6,studs=False); tube([(0,0,.7),(.1,0,1.2)],[.2,.12],'g',seg=4); shift(n,4.8,-.3,8.5)
    lump((3.6,2.6,.7),(-3.4,-2.6,.1),'m',e=.7,nu=9,nv=3,studs=False)
@prop(12,'Crypt','M',1.7)
def _():
    block((8.2,6.2,.8),(0,0,0),'s-',bev=.2); block((6.6,4.6,5),(0,.4,.8),'s',bev=.25); block((2.7,.5,3.8),(0,-1.95,.8),'d-',studs=False,bev=.12); K[0].glow(c('l'))
    for x in (-2.6,2.6): lathe([(0,0),(.8,0),(.8,.4),(.52,.6),(.5,4.4),(.8,4.7),(.8,5),(0,5)],(x,-2.3,.8),'s+',seg=8,studs=False)
    n=mark(); K[0].slab([(-4.1,0),(4.1,0),(0,3)],6.2,c('s'),bevel=.15,at=(0,0,5.8),studs=True); three('s',K[0].parts[n:]); block((7.8,6,.6),(0,0,5.5),'s-',bev=.12,studs=False)
    n=mark(); hoop(K[0],(0,0,0),.75,.75,.3,.3,c('l'),seg=10); shift(n,0,-3.1,7,90,0,0); lump((.6,.4,.6),(0,-3.15,7),'l',e=1,nu=6,nv=3,studs=False,t3=False)
    lump((3.4,3,.8),(-2.3,.6,7.4),'m',e=.6,nu=9,nv=3,rot=(0,-36,0)); 
    for i in range(3): tube([(-.75+.75*i,-2.25,1),(-.75+.75*i,-2.25,4.3)],.09,'s-',seg=4)
    boulder((1.6,1.3,1),(3.8,-2.4,.5),'s',4,studs=False); tuft((-3.8,-2.6,.6),4,1.3,[c('g'),c('g+')],r=.2,spread=.6)
@prop(12,'IronFence','M')
def _():
    for x in (-3.9,3.9): block((1.5,1.5,1),(x,0,0),'s-',bev=.15); block((1.2,1.2,3.2),(x,0,1),'s',bev=.15); block((1.7,1.7,.5),(x,0,4.2),'s+',bev=.12); 
    lathe([(0,0),(.7,.2),(.75,.9),(0,1.4)],(3.9,0,4.7),'s',seg=8,studs=False); n=mark(); gourd(K[0],[(.55,-.65),(.95,-.3),(.95,.3),(.45,.65)],c('o'),c('o-'),lobes=6,studs=False); tube([(0,0,.6),(.15,0,1)],[.18,.1],'g',seg=4); shift(n,-3.9,0,5.3)
    K[0].glow(c('l'))
    for i in range(5): x=-2.6+i*1.3; l=(4.2,4.4,5,3.4,4.3)[i]; s=(0,0,0,.5,0)[i]; tube([(x,0,.2),(x+s,-s*.6,l)],.17,'d',seg=5); cone((x+s,-s*.6,l-.1),(x+s*1.2,-s*.7,l+.9),.34,'d',seg=4)
    for z in (1.1,3): tube([(-3.4,0,z),(3.4,0,z)],.14,'d',seg=5)
    rag(K[0],(-1.6,-.2,3.1),(.2,-.2,3.05),1.9,c('p'),m=4,rows=2,studs=False); boulder((1.3,1,.8),(1.8,-.7,0),'s',2,studs=False)
@prop(12,'Tombstone','S')
def _():
    n=mark(); K[0].slab([(-1.15,0),(1.15,0),(1.2,2.2),(.95,2.9),(.35,3.3),(-.3,3.3),(-.9,2.9),(-1.2,2.2)],.9,c('s'),bevel=.14,studs=True); three('s',K[0].parts[n:]); block((1.3,.2,.28),(0,-.48,2),'d',studs=False); block((.9,.2,.28),(-.1,-.48,1.45),'d',studs=False); shift(n,0,.35,.3,4,7,0)
    block((3,2.2,.6),(0,0,0),'s-',bev=.15); lump((1.8,1.2,.6),(.8,-.6,.6),'m',e=.6,nu=7,nv=3,studs=False); tuft((-1.3,-.9,0),4,1.1,[c('g'),c('g+')],r=.18,spread=.5)
@prop(12,'PumpkinPatch','S')
def _():
    K[0].glow(c('l'))
    for x,y,s in ((-.75,.3,1),(1.15,-.6,.62)):
        n=mark(); gourd(K[0],[(.6,.05),(1.15,.45),(1.2,1.1),(.6,1.6)],c('o'),c('o-'),lobes=6,w=8,studs=False); tube([(0,0,1.5),(.1,0,2),(.4,-.1,2.2)],[.25,.16,.1],'g',seg=4)
        if s==1:
            for q in (-1,1): plate([(-.3,.18),(.25,.02),(.2,-.2),(-.2,-.2)],.5,'l',(q*.42,-1.05,1.12),(0,0 if q<0 else 180,0),bev=0)
            plate([(-.7,.1),(-.3,-.05),(0,.12),(.35,-.05),(.7,.1),(.3,-.35),(-.3,-.35)],.5,'l',(0,-1.05,.62),bev=0)
        K[0].group(n,T(x,y,0,0,0,-8 if s==1 else 20,s))
@prop(12,'GraveLantern','S')
def _():
    K[0].glow(c('l')); block((1.9,1.9,.6),(0,0,0),'s-',bev=.15); tube([(0,0,.5),(0,0,2.7)],[.3,.22],'d',seg=6); block((1.6,1.6,.3),(0,0,2.6),'d',bev=.08,studs=False); block((.95,.95,1.2),(0,0,2.9),'l',studs=False,bev=.1)
    for x in (-1,1):
        for y in (-1,1): tube([(x*.62,y*.62,2.8),(x*.62,y*.62,4.1)],.1,'d',seg=4)
    lathe([(0,0),(1.15,0),(.35,.8),(.2,1.1),(0,1.15)],(0,0,4.05),'d',seg=4,rot=(0,0,45),smooth=False,studs=False); tuft((.9,-.7,0),3,.9,[c('g'),c('g+')],r=.18,spread=.4)
if __name__=='__main__':
    for z in list(P):
        if z<7: del P[z]
    main()
