import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_b import *
k=Kit('S128_Sky Titan',pitch=.865,stud_seg=6)
G,GD,GX,W,S1,S2,INK,B,BW='#ffd700','#c98a00','#6b4708','#ffffff','#8d9ac0','#3f4a70','#0c1024','#37d8ff','#dffaff'
def puff(p,r,col,sz=.86,**kw): k.blob((2.1*r,2*r,2*r*sz),col,e=.8,ev=.8,nu=14 if r>1.6 else 10,nv=7 if r>1.6 else 5,at=p,**kw)
# armoured legs: greaves with knee spikes, clawed sabatons, storm smoke in the joints
k.tube([(1.05,.2,4.7),(1.5,.1,3.2),(1.55,.15,1.0)],[.85,.6,.6],S2,seg=8,studs=False,mirror=True)
k.blob((1.9,1.9,2.5),G,e=.4,ev=.4,nu=12,nv=6,taper=1.25,at=(1.55,.1,1.75),mirror=True)
k.box((1.55,.6,.9),GD,bevel=.12,at=(1.5,-.95,3.05),rot=(-14,0,0),studs=False,mirror=True)
cone(k,(1.5,-1.1,3.15),(1.55,-2.0,3.75),.32,G,seg=5,mirror=True)
k.blob((2.0,2.8,.95),GD,e=.45,nu=16,nv=4,at=(1.6,-.4,.46),mirror=True)
for dx in(-.55,.05,.65): cone(k,(1.6+dx,-1.5,.4),(1.6+dx*1.1,-2.5,.04),.28,INK,seg=5,mid=(1.6+dx*1.1,-2.1,.42),mirror=True)
# thunderhead belly
for x,y,z,r,c in((0,.25,5.15,1.9,S1),(1.4,.2,4.7,1.2,S2),(-1.4,.2,4.7,1.2,S2),(0,1.4,4.6,1.45,S1),(.0,-.2,3.85,1.0,S2),(0,2.4,4.2,.95,W),(.1,3.2,3.9,.55,S1)): puff((x,y,z),r,c)
# its maw: a split in the storm full of lightning
def bolt(p,q,w,col,th=.22,y=0,**kw):  # flat zigzag spike in the xz plane from p to q
    a=Vector((p[0],0,p[1])); d=Vector((q[0],0,q[1]))-a; n=Vector((-d.z,0,d.x)).normalized()*w
    P=[a+n,a+d*.45+n*.15,a+d*.38+n*.95,a+d,a+d*.55-n*.75,a+d*.6-n*.0,a-n]
    k.slab([(v.x,v.z) for v in P],th,col,bevel=0,at=(0,y,0),studs=False,**kw)
n=len(k.parts)
k.slab([(-2.45,6.1),(-1.3,5.75),(0,5.6),(1.3,5.75),(2.45,6.1),(2.2,4.7),(1.3,3.65),(0,3.35),(-1.3,3.65),(-2.2,4.7)],.8,INK,bevel=.1,at=(0,-1.75,0),studs=False)
k.slab([(-1.6,5.1),(0,4.75),(1.6,5.1),(1.0,4.15),(0,3.85),(-1.0,4.15)],.2,S2,bevel=0,at=(0,-2.12,0),studs=False)
for x,l in((-2.0,.8),(-1.2,1.25),(-.4,.85),(.4,1.35),(1.2,.95),(2.0,.8)): cone(k,(x,-2.0,5.85+.06*x*x),(x*.95,-2.4,5.85+.06*x*x-l),.4,W,seg=4)
for x,l in((-1.6,.8),(-.8,1.0),(0,.7),(.8,1.05),(1.6,.8)): cone(k,(x,-2.0,3.35+.3*x*x),(x*.95,-2.4,3.35+.3*x*x+l),.34,W,seg=4)
for x in(-1.25,0,1.25):
    a,b=5.55,3.6+.3*x*x; k.tube([(x+(.24 if i%2 else -.24),-2.2-.05*(i%2),a+(b-a)*i/4) for i in range(5)],[.12,.17,.17,.15,.05],B if x else BW,seg=4,studs=False,smooth=False)
warp(k,lambda v: Vector((v.x,v.y+.13*v.x*v.x,v.z)),n)
# cuirass
k.blob((4.5,2.9,2.7),G,e=.42,ev=.45,nu=20,nv=8,taper=1.2,at=(0,.35,7.35))
k.slab([(-2.1,.95),(0,.35),(2.1,.95),(1.5,-.35),(0,-1.15),(-1.5,-.35)],.4,GD,bevel=.1,at=(0,-1.25,7.4),only=('-y',))
k.slab(star(4,.62,.24),.3,B,bevel=0,at=(0,-1.52,7.35),studs=False)
# storm-cloud shoulders rising higher than the head
for x,y,z,r,c in((3.05,.3,8.75,1.7,W),(2.6,.5,9.95,1.1,W),(4.15,.2,9.35,1.15,W),(3.7,-.3,7.75,1.15,S1),(2.9,1.5,8.3,1.1,S1)): puff((x,y,z),r,c,mirror=True)
for x,z,a,l in((2.7,10.6,-4,1.5),(4.4,10.0,22,1.7)): cone(k,(x,.4,z-.3),(x+.03*a,.5,z+l),.36,G,seg=6,mirror=True)
# arms: smoke and huge gauntlets with lightning talons
k.tube([(3.4,.2,7.8),(4.0,.0,6.3),(4.0,-.6,4.9)],[.8,.62,.6],S2,seg=8,studs=False,mirror=True)
k.blob((1.9,1.9,2.3),G,e=.4,ev=.4,nu=12,nv=6,taper=1.3,at=(4.05,-.45,5.25),rot=(-14,0,0),mirror=True)
k.box((1.75,1.7,1.2),GD,bevel=.18,at=(4.05,-.9,3.65),rot=(-10,0,0),mirror=True)
cone(k,(4.7,-.2,5.8),(5.4,.5,6.9),.34,GD,seg=5,mirror=True)
for dx in(-.55,0,.55): cone(k,(4.05+dx,-1.45,3.3),(4.0+dx*1.2,-2.1,1.7),.27,B,seg=5,mid=(4.05+dx*1.25,-2.1,2.9),mirror=True)
k.slab([(.25,5.2),(-.95,1.7),(-.1,1.95),(-.75,-1.0),(.0,-.75),(-.35,-4.0),(.95,.35),(.2,.1),(1.0,2.9),(.2,2.6)],.42,B,bevel=.08,at=(-4.55,-2.0,4.2),rot=(0,-10,0),only=('-y','+y'))
# helm sunk between the shoulders: one storm eye behind crossed plates
n=len(k.parts)
k.blob((2.9,2.5,2.9),G,e=.5,ev=.5,nu=18,nv=8,taper=.85,at=(0,0,0))
k.slab([(-1.25,.75),(0,.3),(1.25,.75),(1.15,-.35),(.45,-1.1),(0,-1.75),(-.45,-1.1),(-1.15,-.35)],.5,INK,bevel=0,at=(0,-1.12,.1),studs=False)
k.blob((1.75,.55,1.1),B,e=1,nu=16,nv=6,at=(0,-1.32,-.02),studs=False)
k.blob((1.0,.36,.76),BW,e=1,nu=12,nv=4,at=(0,-1.52,-.04),studs=False)
k.blob((.18,.24,.8),INK,e=1,nu=6,nv=4,at=(0,-1.68,-.04),studs=False)
k.slab([(0,.18),(1.35,.85),(1.95,1.75),(.6,1.35),(0,1.05)],.6,G,bevel=.08,at=(0,-1.42,0),studs=False,mirror=True)
k.slab([(1.62,.35),(1.5,-1.0),(.62,-2.3),(.55,-1.55),(.2,-1.0),(.62,-.72),(1.1,-.2)],.55,GD,bevel=.08,at=(0,-1.2,0),rot=(4,0,0),studs=False,mirror=True)
k.slab([(-1.5,.7),(-1.15,2.2),(-.2,2.75),(1.6,3.3),(1.2,2.35),(2.3,2.3),(1.5,1.4),(2.2,.9),(1.2,.2)],.5,G,bevel=.1,at=(0,0,0),rot=(0,0,90),only=('+x','-x'))
k.slab([(-1.62,.9),(-1.3,2.3),(-.3,2.95),(1.7,3.55),(1.2,2.9),(-.1,2.4),(-.9,1.8)],.26,B,bevel=0,at=(0,-.12,.05),rot=(0,0,90),studs=False)
warp(k,lambda v: v+Vector((0,-1.0,9.5)),n)
k.nostuds((0,-1.9,4.8),1.7); k.nostuds((0,-2.3,9.6),1.0)
done(k,flat=.7)
