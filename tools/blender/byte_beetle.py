import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z15 import *
k=zsetup('S117_Byte_Beetle',pitch=.66)
O,O2,CY,RED,PCB,PCB2,G,KEY,KEY2='#ff8200','#b34d00','#19f0ff','#ff2a4d','#14533f','#1f8a60','#ffc23d','#e9e2cf','#b9b09a'
# scrap beetle on its hind legs: keyboard keys on the wing cases, cooling fans under them, a shredder for a mouth
n=len(k.parts)
k.blob((5.4,4.2,6.4),TAR,e=.8,ev=.8,nu=18,nv=9,at=(0,0,0),studs=False); core=Surf(k.parts[-1])
for i,(z,w,h) in enumerate(((1.35,4.7,1.25),(.1,4.9,1.15),(-1.05,4.4,1.0),(-2.05,3.3,.85))):          # belly plates, each a size off
    k.box((w,1.1,h),(O,O2,O,RUST2)[i],bevel=.18,at=((0,.12,-.1,.05)[i],-1.75+.22*abs(i-1),z),rot=((14,0,-14,-26)[i],(0,3,-4,5)[i],0),only=('-y','+x','-x'))
    if i<3: neon(k,[(-w*.36,-2.36+.24*abs(i-1),z-h*.42),(w*.3,-2.36+.24*abs(i-1),z-h*.42)],.08,CY)
k.group(n,T(0,.7,4.9,rx=-10))
# cooling fans, one blade missing on the right
for s in (1,-1):
    i=len(k.parts); R_=1.95; hoop(k,(0,0,0),R_,R_,.6,.24,IRON2,seg=14); k.blob((1.0,1.0,.8),(RED,DULL)[s<0],e=.9,nu=8,nv=4,studs=False)
    for j in range(6):
        if s>0 and j==1: continue
        a=60*j; m=T(rz=a); k.mesh([m@Vector(v) for v in ((.3,-.2,-.2),(.3,.25,.2),(1.68,.75,.28),(1.68,-.35,-.28),(.3,-.2,-.3),(.3,.25,.1),(1.68,.75,.18),(1.68,-.35,-.38))],[(0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],(STEEL,CY)[s>0],studs=False,smooth=False)
    k.group(i,Matrix.Translation((s*2.75,1.7,7.9))@orient((s*.12,-1,.22)))
    k.tube([(s*1.2,1.6,6.8),(s*2.75,2.0,7.9)],[.4,.3],TAR,seg=6,studs=False)
# wing cases: bent sheets flung up, full of key caps
for s in (1,-1):
    a0=Vector((s*.7,2.4,7.2)); ax=Vector((s*.52,.32,.78)).normalized(); si=Vector((s*.8,.25,-.62)).normalized(); no=ax.cross(si).normalized(); no=no if no.y>0 else -no
    def sh(u,v,a0=a0,ax=ax,si=si,no=no): w=2.15*sin(pi*min(1,.22+.75*v))**.6*(1 if v<.95 else .8); q=(u-.5)*2; return a0+ax*(4.4*v-1.6)+si*(q*w)+no*(1.0*(1-q*q)*.8+.25)
    hb.sheet(k,sh,4,5,.34,(O,O2)[s<0],studs=True,smooth=False); o=k.parts[-1]
    q=random.Random(5+s)
    for r in range(6):
        for c in range(4):
            if q.random()<.2: continue
            u,v=.17+.22*c,.12+.145*r; p=sh(u,v); du=(sh(u+.03,v)-sh(u-.03,v)).normalized(); dv=(sh(u,v+.03)-sh(u,v-.03)).normalized(); nn=du.cross(dv).normalized(); nn=nn if nn.dot(no)>0 else -nn; w=2.15*.21
            f=lambda a,b,h:p+du*a*w+dv*b*.27+nn*h; V=[f(-1,-1,.1),f(1,-1,.1),f(1,1,.1),f(-1,1,.1),f(-.72,-.72,.5),f(.72,-.72,.5),f(.72,.72,.5),f(-.72,.72,.5)]
            k.mesh(V,[(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(3,2,1,0)],q.choice((KEY,KEY2,TAR,TAR,KEY,RED)),studs=False,smooth=False)
    k.box((.5,.9,.9),IRON2,bevel=.1,at=a0+Vector((0,-.2,-.9)),studs=False)
# legs: four on the ground, none from the same machine
def foot(p,a):
    for d in (-38,0,38): u=Vector((cos(rad(a+d)),sin(rad(a+d)),0)); k.tube([Vector(p)+u*.15,Vector(p)+u*.8+Vector((0,0,.12)),Vector(p)+u*1.45+Vector((0,0,.03-p[2]))],[.25,.2,.015],STEEL,seg=4,studs=False,smooth=False)
for s,(h_,kn,ft,c,t) in ((1,((1.7,-.3,3.6),(3.7,-1.0,4.1),(3.5,-2.4,.45),O,0)),(-1,((1.7,-.3,3.6),(3.6,-1.1,4.4),(3.9,-2.1,.45),RUST2,1)),(1,((1.6,1.6,3.2),(3.6,2.4,3.6),(3.7,3.1,.45),TAR,1)),(-1,((1.6,1.6,3.2),(3.7,2.2,3.3),(3.4,3.4,.45),O2,0))):
    a,b,c_=[Vector((s*q[0],q[1],q[2])) for q in (h_,kn,ft)]; k.tube([a,b],[.62,.5],c,seg=7,smooth=False,studs=False); bolt(k,b,(s*.3,-1,0),.62,.95,(DULL,RUST)[t],TAR)
    if t: piston(k,b,c_,.42,TAR,seg=6)
    else: k.tube([b,b.lerp(c_,.35),c_],[.34,.58,.26],O if c==TAR or c==O2 else IRON2,seg=7,studs=False,smooth=False)
    foot(c_,math.degrees(math.atan2(c_.y-.6,c_.x)))
# arms: a drill and a bolt cutter
a,b,c=Vector((2.1,-.9,6.2)),Vector((4.0,-1.8,5.4)),Vector((3.4,-3.2,6.4)); k.tube([a,b],[.55,.45],O,seg=7,studs=False,smooth=False); bolt(k,b,(0,.6,1),.6,.9,DULL,TAR); k.tube([b,c],[.4,.55],TAR,seg=7,studs=False,smooth=False)
d=Vector((-.12,-.75,.65)).normalized(); k.tube([c-d*.2,c+d*.5],[.72,.72],RUST,seg=8,studs=False,smooth=False); k.tube([c+d*.4,c+d*.6,c+d*2.3],[.45,.62,.02],STEEL,seg=6,studs=False,smooth=False)
P=[c+d*(.6+1.6*i/13) for i in range(14)]; k.tube(twist(P,[.62*(1-i/13.5) for i in range(14)],3.2),[.15*(1-.6*i/13) for i in range(14)],IRON2,seg=4,studs=False,smooth=False)
a,b,c=Vector((-2.1,-.9,6.1)),Vector((-4.0,-1.5,5.6)),Vector((-3.7,-3.0,4.9)); k.tube([a,b],[.55,.42],TAR,seg=7,studs=False,smooth=False); bolt(k,b,(0,.6,1),.6,.9,RUST,TAR); piston(k,b,c,.42,O2,seg=6); grab(k,Matrix.Translation(c)@orient((.2,-.8,-.5)),2,2.1,.32,STEEL,palm=TAR,open_=.5,hook_=.9,pr=.6)
# head
n=len(k.parts)
k.blob((4.7,3.3,2.7),O,e=.5,ev=.45,nu=18,nv=8,at=(0,.2,.85)); hd=Surf(k.parts[-1])
k.box((3.6,2.0,3.3),INK,bevel=.1,at=(0,-.5,-1.1),studs=False)
for s in (1,-1):                                                  # cheek plates hold the rollers
    k.slab([(s*z*0+y,z) for y,z in ((-1.5,.35),(1.0,.5),(1.1,-2.5),(-.6,-3.3),(-1.75,-2.4))],.45,(O,DULL)[s<0],bevel=.1,at=(s*2.05,-.75,0),rot=(0,0,90),only=('+x','-x'))
    for z in (-.3,-2.15): bolt(k,(s*2.3,-1.55,z),(1,0,0),.42,.3,(RUST,TAR)[s<0],STEEL,seg=6)
for z,ph,sg in ((-.3,0,1),(-2.15,18,-1)):                          # toothed drums, one turns against the other
    k.tube([(-1.9,-1.55,z),(1.9,-1.55,z)],[.42,.42],IRON2,seg=7,studs=False)
    for j in range(5): sawblade(k,Matrix.Translation((-1.5+.7*j+(.17 if sg<0 else -.17),-1.55,z))@T(ry=0,rz=90)@T(ry=ph+j*23),1.06,6,th=.3,col=('#dfe6ea',DULL)[j%2],hub=None,tooth=.58)
for x,l,c,ry in ((-1.0,2.0,PCB2,8),(-.35,2.7,PCB,-5),(.3,1.5,PCB2,4),(.95,2.3,PCB,-9)):                     # what is left of the last computer
    i=len(k.parts); k.box((.52,.14,l),c,bevel=0,at=(0,0,-l/2),studs=False); k.box((.12,.2,l*.8),G,bevel=0,at=(-.1,-.02,-l*.55),studs=False); k.box((.24,.24,.24),INK,bevel=0,at=(.08,-.05,-l*.7),studs=False); k.group(i,T(x,-2.0,-2.6,ry=ry,rx=10))
for s in (1,-1):                                                  # eyes: cracked compound lamps
    k.eye((s*1.35,-1.25,1.0),(1.8,.86),CY,INK,yaw=s*20,tilt=-s*28,pit=4,mirror=False,nu=10,slit=.14); 
    k.slab([(s*x,z) for x,z in ((-1.2,-.5),(.3,-.1),(1.5,.7),(2.2,1.7),(.5,.75),(-1.1,.1))][::s],1.0,(O2,RUST)[s<0],bevel=.1,at=(s*1.3,-1.4,1.6),rot=(-10,0,s*14),studs=False)
    e=[(s*2.15,-.9,-1.2),(s*3.3,-2.2,-1.3),(s*2.9,-3.7,-1.5),(s*1.2,-4.2,-1.6)]; k.tube(curve(e,5),[.5,.55,.5,.42,.3,.02],O2,seg=5,studs=False,smooth=False); k.cone((s*3.1,-3.0,-1.4),(s*2.1,-3.2,-1.5),.24,STEEL,seg=4)
k.eye((.05,-1.55,1.75),(.5,.5),RED,INK,pit=20,mirror=False,nu=8,slit=0)
neon(k,[(-.9,-.2,1.9),(-1.5,-.5,3.3),(-3.0,-1.2,3.7)],.11,STEEL); neon(k,[(.9,-.2,1.9),(1.3,-.6,3.4)],.11,STEEL); k.blob((.45,.45,.45),RED,e=1,nu=6,nv=3,at=(-3.0,-1.2,3.7),studs=False)
k.group(n,T(0,-2.0,7.9,rx=6,ry=5,rz=-7))
k.nostuds((0,-4.2,8.4),1.1); k.glow(CY,RED); zdone(k,spots=([O2,'#ffa23d'],.25,lambda c,src:src==O))
