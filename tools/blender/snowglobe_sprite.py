import sys; sys.path.insert(0,__file__.rsplit("/",1)[0])
from helpers_z7 import *
k=zsetup('S054_Snowglobe_Sprite',pitch=.96)
B,S,ICE,ID,INK,GL,WD,WL,BR,BD,PK,NV='#e0f7ff','#9ccbe6','#b4e6fb','#4b8fc4','#0b1230','#ff2a9d','#3a2350','#5d3a7d','#e3b23c','#94661a','#3f7f6a','#16305e'
# the storm got out: broken globe walking on its brass claw feet
hb.lathe(k,[(0,1.5),(2.3,1.5),(3.3,2.1),(2.8,2.65),(2.75,3.1),(3.05,3.35),(2.6,3.6),(0,3.6)],WD,seg=20); bs=Surf(k.parts[-1])
for z,r in ((2.15,3.3),(3.36,3.0)): k.tube([(r*cos(rad(a)),r*sin(rad(a)),z) for a in range(0,361,20)],[.17]*19,BR,seg=4,studs=False,smooth=False)
patch(k,bs,(0,0,2.85),(0,-1,0),[(-.95,-.3),(.95,-.3),(1.1,0),(.95,.3),(-.95,.3),(-1.1,0)],BR,lift=.1); k.tube([(-.5,-2.98,2.98),(-.1,-3.0,2.75),(.15,-3.0,2.95),(.6,-2.96,2.7)],[.03,.06,.06,.02],INK,seg=4,studs=False)
C=(0,0,5.6); ed=[-24,-10,-22,2,-6,20,14,38,26,50,34,58,40,62,36,46,52,30,40,16,20,-8,4,-20]
dome(k,C,3.35,lambda i:ed[i%24],'#7cc4ee',ID,n=24,rows=4,e0=-46,studs=True)
GB=Surf(k.parts[-1])
for a,e,h in ((-128,-4,1.5),(-118,-10,.8),(30,8,1.7),(42,2,.9),(150,12,1.6)): patch(k,GB,C,pit(a,e),[(-.16,-h/2),(.16,-h/2+.1),(.16,h/2),(-.16,h/2-.1)],'#ffffff',lift=.05)
crust(k,2.75,.8,'#ffffff',(0,0,4.15),seed=3,seg=14,j=.06,studs=False)
# drowned village: crooked house with a lit window, pines
k.box((1.0,.9,1.0),WL,bevel=.05,at=(1.4,-1.5,4.95),rot=(0,9,-20),studs=False); n=len(k.parts); k.slab([(-.8,0),(.8,0),(0,.85)],1.15,'#ffffff',bevel=.05,studs=False); k.group(n,T(1.47,-1.5,5.4,ry=9,rz=-20)); k.box((.36,.12,.4),'#ffe14a',bevel=0,at=(1.25,-2.0,5.0),rot=(0,9,-20),studs=False)
for x,y,h in ((-1.7,-1.35,1.9),(2.2,-.2,1.6)):
    for j in range(3): k.cone((x+.06*j,y,4.45+h*.27*j),(x+.16*j+.05,y,4.45+h*(.27*j+.48)),.55-.13*j,PK if j%2==0 else '#ffffff',seg=6,smooth=False)
# legs: curved brass, talons that grip
for a in (-42,42,138,222):
    d=Vector((sin(rad(a)),-cos(rad(a)),0)); p,r=curve([tuple(d*2.2)[:2]+(2.0,.6),tuple(d*4.0)[:2]+(2.7,.52),tuple(d*4.6)[:2]+(1.4,.36),tuple(d*4.9)[:2]+(.45,.42)],7); k.tube(p,r,BR,seg=8,studs=False)
    k.blob((1.0,1.0,.8),BD,e=.8,nu=8,nv=5,at=d*4.95+Vector((0,0,.5)),studs=False); k.cone(tuple(d*4.0+Vector((0,0,2.8))),tuple(d*5.0+Vector((0,0,3.7))),.34,BR,seg=5)
    for u in (-50,0,50): e=Vector((sin(rad(a+u)),-cos(rad(a+u)),0)); f=d*4.95+Vector((0,0,.5)); k.tube([f+e*.25,f+e*.95+Vector((0,0,.18)),f+e*1.65-Vector((0,0,.48))],[.32,.25,.015],INK,seg=5,studs=False,smooth=False)
# the sprite: a twisting blizzard
p,r=curve([(.0,.9,4.0,.45),(.9,1.1,5.0,.8),(.5,1.3,6.4,1.05),(-.7,.9,7.6,1.35),(-.35,.1,8.9,1.45),(0,-.4,10.0,1.2)],11); rope(k,p,r,[B,S,'#ffffff',B,ID],seg=15,twist_=33,lobes=5,depth=.14)
for i,(q,R0,t) in enumerate(((9,2.0,16),)):                          # snow bands flung out
    k.tube([p[q]+Vector((R0*cos(rad(a))*(1+.0012*a),R0*sin(rad(a))*(1+.0012*a),.6*sin(rad(a+60*i))+a*.0025)) for a in range(-150+60*i,151+60*i,30)],[.02]+[.2,.27,.3,.3,.3,.3,.27,.24,.2]+[.02],('#ffffff',S)[i],seg=4,studs=False,smooth=False)
# head: one eye over a whirlpool of teeth
n=len(k.parts)
hb.lathe(k,[(0,-2.25),(1.1,-2.2),(1.85,-1.6),(2.12,-.7),(2.1,.4),(1.95,1.2),(1.4,1.9),(0,2.25)],B,seg=20,sy=.88); hd=Surf(k.parts[-1])
mz=-1.3; mk=[(-1.62,1.6),(-1.0,1.65),(0,1.35),(1.0,1.65),(1.62,1.6),(1.75,.4),(1.5,-.2),(1.72,-.8),(1.6,-1.45),(.95,-2.0),(0,-2.12),(-.95,-2.0),(-1.6,-1.45),(-1.72,-.8),(-1.5,-.2),(-1.75,.4)]
decal(k,hd,mk[::-1],INK,lift=.05,rings=3,centre=(0,-.3))
sp=[]; 
for i in range(22):
    t=i/21; a=rad(200-t*760); R0=1.55*(1-t)**.85+.05; x,z=R0*cos(a),mz+R0*.76*sin(a); q,m=hd.at(x,z); sp.append(q+m*.1)
k.tube(sp,[.05]+[.17-.10*i/21 for i in range(1,21)]+[.02],S,seg=4,studs=False,smooth=False)
for i in range(13):
    a=360*i/13+8; x,z=1.5*cos(rad(a)),mz+.98*sin(rad(a)); q,m=hd.at(x,z); l=(.75,.45,.6)[i%3]; x2,z2=(1.5-l)*cos(rad(a-24)),mz+(.98-l*.7)*sin(rad(a-24)); q2,m2=hd.at(x2,z2); k.cone(tuple(q+m*.04),tuple(q2+m2*.42),.22,'#ffffff',seg=4,smooth=False)
E_=[(-1.25,.42),(-.8,-.22),(0,-.52),(.8,-.22),(1.25,.42),(.55,.32),(0,.1),(-.55,.32)]
E_=[(-1.15,.5),(-1.0,-.12),(-.5,-.55),(0,-.68),(.5,-.55),(1.0,-.12),(1.15,.5),(.55,.4),(0,.2),(-.55,.4)]
decal(k,hd,poly(0,.5,[(-1.38,.66),(-1.05,-.1),(-.55,-.56),(0,-.74),(.55,-.56),(1.05,-.1),(1.38,.66),(.62,.5),(0,.38),(-.62,.5)]),GL,lift=.14,bulge=.12,rings=2,centre=(0,.33)); decal(k,hd,oval(0,.32,.26,1.12,8),INK,lift=.33)
for s in (1,-1):                                                                              # brow: two gusts that curl up into the horns
    p1,r1=curve([(s*.03,-1.8,1.24,.22),(s*.95,-1.62,1.7,.34),(s*1.8,-.9,2.15,.42),(s*2.7,-.4,2.6,.36),(s*3.0,-.6,3.8,.25),(s*2.3,-1.1,4.6,.02)],10); k.tube(p1,r1,ID,seg=7,studs=False,smooth=False)
    for x,y,z,x2,y2,z2 in ((1.75,.2,-.3,3.0,1.0,-.1),(1.6,.3,.5,2.8,1.2,1.1),(1.5,.3,-1.0,2.5,1.0,-1.3)): k.crystal((s*x,y,z),(s*x2,y2,z2),.36,(ICE,'#ffffff',S)[int(abs(z*10))%3],seg=4,neck=.4)
for x,l in ((-.7,1.3),(0,2.1),(.75,1.5)): k.crystal((x,.2,1.6),(x*1.6,.9,2.0+l),.4,'#ffffff' if x==0 else ICE,seg=5,neck=.4)
k.group(n,T(0,-1.1,10.2,rx=9,s=1.0))
# storm arms, black ice hands: one grips the broken rim, one reaches
for s,pts,hv in ((-1,[(-1.0,.3,8.5,.7),(-3.0,.2,8.2,.55),(-4.2,-.9,7.0,.4),(-3.6,-2.2,6.1,.42)],(.35,-.2,-1)),(1,[(1.0,.1,8.6,.7),(3.0,.1,8.9,.55),(4.2,-1.4,8.8,.4),(4.4,-2.9,9.2,.42)],(.1,-1,.15))):
    p,r=curve(pts,8); rope(k,p,r,[B,S,'#ffffff'],seg=9,twist_=30,lobes=3,depth=.12,studs=False); h=p[-1]; hv=Vector(hv).normalized(); k.blob((1.0,1.0,.9),NV,e=.8,nu=8,nv=5,at=h,studs=False); sd=hv.cross(Vector((0,.3,1))).normalized(); dn=Vector((0,-.2,-1))
    for u in (-.75,-.25,.25,.75): b=h+sd*u*.55; k.tube([b,b+hv*.8+sd*u*.5+Vector((0,-.1,.15)),b+hv*1.5+sd*u*.75+dn*(.6 if s>0 else .1)+Vector((0,.25 if s<0 else 0,0))],[.25,.2,.012],NV,seg=5,studs=False,smooth=False)
k.nostuds((0,-3,10.2),2.1); k.glow(GL,'#ffe14a'); zdone(k,spots=(['#ffffff',S],.3))
