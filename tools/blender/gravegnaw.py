import sys; sys.path.insert(0,__file__.rsplit("/",1)[0])
from helpers_z12 import *
k=zsetup('S092_Gravegnaw',pitch=.84)
G,GD,GL2,MO,ML,TS,TD,INK,EY,DT,BO='#6b8f71','#45604c','#8fb394','#3f7d2e','#6fae3c','#a3a8b8','#6d7286','#141a16','#ffb01f','#4a3a28','#dfe6cf'
# stone gargoyle squatting on a fresh grave, chewing the headstone
hb.lathe(k,[(0,0),(3.7,0),(3.5,.35),(2.4,.8),(0,1.0)],DT,seg=14,sy=.95,mod=lambda a,i:1+.08*sin(rad(3*a)),at=(0,-1.0,0),smooth=False,studs=False)
n=len(k.parts); w,h=1.95,4.1                                                      # headstone: round top with a bite out of it
O_=[(-w,0),(w,0),(w,2.6),(1.75,3.4),(1.3,3.75),(1.0,3.2),(.7,3.3),(.45,2.75),(.05,2.95),(-.3,2.6),(-.6,3.15),(-.95,3.25),(-1.2,3.85),(-1.7,3.4),(-w,2.6)]
k.slab(O_,.95,TS,bevel=.12,only=('-y','+y'),studs=True); ts=Surf(k.parts[-1])
k.slab([(x*1.13,z) for x,z in ((-w,-.1),(w,-.1),(w,.75),(-w,.75))],1.35,TD,bevel=.12,studs=False)
for P in ([(-1.2,2.3),(-.5,2.25),(.2,2.35),(1.2,2.28)],[(-1.0,1.75),(-.3,1.8),(.6,1.72)],[(-.8,1.25),(.1,1.28),(.9,1.2)],[(.45,2.7),(.6,2.0),(.35,1.6),(.62,1.1),(.5,.8)]): k.tube([ts.at(x,z)[0]+Vector((0,-.02,0)) for x,z in P],[.04]+[.09]*(len(P)-2)+[.03],INK,seg=4,studs=False,smooth=False)
k.group(n,T(.1,-3.0,.35,rx=-7,ry=5))
# haunches and spine
rk=lambda s_,at,rot=(0,0,0),c=G,**q:hb.rock(k,s_,c,at,rot=rot,**{**dict(j=.05,nu=10,nv=6),**q})
rk((4.0,3.6,3.6),(0,1.7,2.4),(-18,0,0),e=.6,seed=3); rk((4.5,3.4,4.1),(0,.5,5.2),(14,0,0),e=.55,seed=5,nu=12); B=Surf(k.parts[-1]); C=(0,.5,5.2)
for s in (1,-1):
    rk((1.9,3.6,2.5),(s*2.4,.9,1.75),(18,0,-s*20),e=.6,seed=7+s); rk((1.5,2.4,.95),(s*3.0,-1.15,.75),(0,0,-s*14),GD,e=.55,seed=4)
    for u in (-.5,0,.5): k.cone((s*3.05+u*.9,-2.1,.85),(s*3.35+u*1.5,-3.2,.05),.3,BO,mid=(s*3.2+u*1.2,-2.7,.8),seg=4,smooth=False)
# arms clamp the stone
    rk((1.7,1.7,1.9),(s*2.65,-.1,6.0),(0,s*20,0),e=.6,seed=9)
    k.tube([(s*2.75,-.3,6.0),(s*3.7,-1.2,4.5),(s*3.45,-1.9,4.0)],[.72,.62,.58],G,seg=7,smooth=False); k.tube([(s*3.55,-1.5,4.3),(s*3.1,-3.0,3.6),(s*2.3,-3.5,3.35)],[.62,.52,.55],G,seg=7,smooth=False)
    k.cone((s*3.55,-1.0,4.4),(s*4.5,-.3,4.9),.35,GD,seg=4,smooth=False)
    rk((1.0,1.3,1.2),(s*2.15,-3.6,3.3),(0,0,0),GD,e=.6,seed=5,nu=8,nv=5,studs=False)
    for z in (.5,.05,-.4): k.cone((s*2.0,-4.0,3.3+z),(s*.85,-4.35,3.05+z*1.5),.25,BO,mid=(s*1.5,-4.45,3.35+z*1.3),seg=4,smooth=False)
# spine slabs, chipped
for y,z,l in ((1.5,7.1,1.0),(2.4,6.2,1.2),(3.1,5.0,1.2),(3.4,3.6,1.0)): k.crystal((0,y-.4,z-.4),(0,y+l*.9,z+l*.55),.5,GD,seg=4,neck=.4)
k.tube([(0,3.0,1.9),(.5,4.3,1.1),(1.8,5.0,.9),(3.0,4.7,1.5),(3.4,4.2,2.4)],[.8,.6,.45,.35,.3],G,seg=7,smooth=False); k.slab([(-.9,-.1),(-.35,.9),(0,1.7),(.4,.8),(.95,-.2),(0,-.6)],.4,GD,bevel=.1,at=(3.5,4.15,2.9),rot=(0,12,30),studs=False)
# stone angel wings, one broken off
for s,N in ((1,6),(-1,6)):
    n=len(k.parts)
    k.tube([(0,0,0),(1.5,.1,1.6),(3.0,.2,2.0),(3.9,.2,1.3)] if s>0 else [(0,0,0),(1.4,.1,1.6),(2.1,.15,1.95)],[.6,.55,.45,.3] if s>0 else [.6,.55,.5],G,seg=6,smooth=False,studs=False)
    for i in range(N if s>0 else 3):
        x=.7+.62*i; l=(1.7,2.5,3.3,3.9,4.1,3.6)[i]*(1 if s>0 else (.95,.8,.45)[i]); a=8+i*7; zt=(.95,1.5,1.9,2.05,1.95,1.5)[i]
        o=[(-.42,.2),(-.46,-l*.8),(-.1 if s<0 else 0,-l),(.2,-l*(.7 if s<0 else .93)),(.44,-l*.78),(.42,.2)]; k.slab(o,.34,(G,GL2,GD)[i%3],bevel=.07,at=(x,.05+.2*(i%2),zt),rot=(0,-a,0),studs=True,only=('-y','+y'))
    M_=T(s*1.3,1.7,6.7,rx=-10,rz=s*24); k.group(n,M_@(Matrix.Scale(-1,4,(1,0,0)) if s<0 else Matrix.Identity(4)))
# head
n=len(k.parts)
rk((3.7,3.1,2.7),(0,0,.45),(0,0,0),e=.62,seed=12,nu=14,nv=7,j=.03); H=Surf(k.parts[-1])
rk((3.1,1.8,1.1),(0,-1.35,-.35),(8,0,0),e=.6,seed=2,nu=12,nv=5,studs=False)                        # muzzle
for s in (1,-1): k.tube([(s*.3,-2.3,-.1),(s*.6,-2.35,.12),(s*.85,-2.1,-.1)],[.06,.17,.06],INK,seg=4,studs=False,smooth=False)
rk((3.5,3.1,1.0),(0,-.75,-2.05),(14,0,0),GD,e=.55,seed=6,nu=14,nv=5); k.blob((2.6,2.6,1.5),INK,e=.7,nu=10,nv=5,at=(0,-.6,-1.25),studs=False)
for x,y,L in ((1.4,-1.35,.75),(.95,-1.95,1.15),(.35,-2.15,.6),(-.35,-2.15,.85),(-.95,-1.95,.6),(-1.4,-1.35,.95),(1.5,-.6,.6),(-1.5,-.6,.6)): k.crystal((x,y,-.7),(x*1.02,y-.1,-.95-L),.3,BO,seg=4,neck=.3)
for x,y,L in ((1.35,-1.6,1.45),(.7,-2.15,.6),(0,-2.25,.7),(-.7,-2.15,.75),(-1.35,-1.6,1.15),(1.5,-.8,.7),(-1.5,-.8,.7)): k.crystal((x,y,-1.95),(x*1.05,y-.2,-1.65+L),.32,BO,seg=4,neck=.3)
hb.rock(k,(1.3,.95,.95),TS,(.1,-2.1,-1.35),rot=(20,15,10),j=.12,nu=7,nv=4,seed=8,studs=False)
decal(k,H,poly(0,.75,[(-1.35,.35),(-.95,-.35),(-.35,-.62),(.35,-.62),(.95,-.35),(1.35,.35),(.6,.3),(0,.12),(-.6,.3)]),INK,lift=.1,rings=2); decal(k,H,poly(0,.72,[(-1.05,.18),(-.7,-.26),(-.2,-.46),(.2,-.46),(.7,-.26),(1.05,.18),(.5,.22),(0,.1),(-.5,.22)],sub=1),EY,lift=.19,bulge=.12); decal(k,H,oval(0,.58,.2,.62,7),INK,lift=.36)
for s,P in ((1,[(.0,-1.65,.95,.24),(.9,-1.6,1.35,.4),(1.7,-.7,1.75,.62),(2.7,.0,2.3,.55),(3.3,-.3,3.3,.4),(3.0,-1.1,4.2,.03)]),(-1,[(-.0,-1.65,.95,.24),(-.9,-1.6,1.35,.4),(-1.7,-.7,1.75,.62),(-2.6,-.1,2.2,.56),(-2.95,-.2,2.7,.5)])):
    p,r=curve(P,11 if s>0 else 9); r=[q*(1.1 if i%2 else .93) for i,q in enumerate(r)]; k.tube(p,r,GD,seg=6,studs=False,smooth=False)
for s in (1,-1): k.slab([(0,-.4),(1.1,-.1),(1.9,.5),(.9,.6),(0,.5)],.3,G,bevel=.06,at=(1.6,.1,.4),rot=(0,0,-10),studs=False) if s>0 else k.slab([(0,-.4),(-1.0,-.1),(-1.2,.3),(-.9,.6),(0,.5)],.3,G,bevel=.06,at=(-1.6,.1,.4),rot=(0,0,10),studs=False)
k.group(n,T(0,-1.9,8.1,rx=9,ry=-6,s=1.06))
# moss and crumbs
glaze(k,B,C,lambda a:38+24*sin(rad(a*3+20))-14*(int(a/15)%2),MO,n=24,rings=3,lift=.18)
for x,y,z,l in ((-2.6,-.6,6.5,1.5),(2.7,-.5,6.6,1.9),(-3.0,-.3,6.4,1.0),(-1.5,-1.3,6.1,1.3),(1.6,-1.35,6.1,1.0)): k.cone((x,y,z),(x*1.05,y-.15,z-l),.32,ML,seg=4,smooth=False)
for i,(x,y,r) in enumerate(((-2.3,-4.3,.42),(1.5,-4.5,.5),(2.6,-4.0,.3),(-.6,-4.7,.3))): hb.rock(k,(r*2,r*1.7,r*1.6),TS,(x,y,r*.6),j=.15,nu=6,nv=4,seed=i,studs=False)
k.nostuds((0,-4.6,7.9),2.6); k.glow(EY); zdone(k,spots=([GL2,ML],.3))
