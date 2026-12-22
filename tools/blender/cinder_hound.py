import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z13 import *
k=zsetup('S099_Cinder_Hound',pitch=.79)
G,GD,GL_,DK,INK,O,Y,RD,W='#9a9a9a','#6f6f74','#c9c7c4','#3b393d','#141113','#ff7a1f','#ffd23f','#ff3d1a','#f1ece4'
# burnt-out hunting hound: pumice hide, a grate of ribs with live coals behind it, smoke for a mane, a forged muzzle it has bitten through
k.blob((2.7,4.6,3.0),INK,e=.85,nu=12,nv=6,at=(0,.4,5.3),studs=False)
for x,y,z,s,c in ((.7,-.9,5.0,1.5,O),(-.7,-.6,5.6,1.4,RD),(.8,.6,5.6,1.5,RD),(-.8,.8,4.9,1.5,O),(0,1.9,5.2,1.6,O)): hb.rock(k,(s,s*1.1,s),c,(x,y,z),nu=7,nv=4,seed=int(9*y+20),j=.12,studs=False)
limb(k,[(0,-2.0,6.9,.95),(0,-.4,7.0,.8),(0,1.4,6.7,.7),(0,3.0,6.4,.95)],6,G,seg=10)                                                     # spine
for y,w,z0 in ((-1.35,1.9,3.7),(-.35,1.95,3.7),(.65,1.8,4.0),(1.6,1.55,4.4)): k.tube([(.25,y,6.95),(w*.85,y-.1,6.6),(w,y-.25,5.5),(w*.82,y-.45,4.4),(.35,y-.6,z0)],[.3,.32,.3,.27,.2],GL_,seg=5,studs=False,mirror=True)
k.blob((4.6,2.9,4.4),G,e=.75,nu=16,nv=8,at=(0,-2.7,5.6),rot=(-12,0,0)); sh=Surf(k.parts[-1])
k.blob((3.7,2.7,3.3),G,e=.75,nu=14,nv=7,at=(0,3.5,5.7),rot=(10,0,0)); hp=Surf(k.parts[-1])
for sf,o,L in ((sh,(0,-2.7,5.6),((8,10),(-34,-14))),(hp,(0,3.5,5.7),((10,10),(40,-5)))):                      # clinker pores with embers in them
    for a,e in L: patch(k,sf,o,pit(a,e),oval(0,0,.8,.62,6),INK,lift=.05,mirror=True); patch(k,sf,o,pit(a,e),oval(0,0,.46,.36,5),O,lift=.1,mirror=True)
# legs: greyhound, black iron-shod paws
for s,dy,up_ in ((1,-.9,0),(-1,.3,0)):
    limb(k,[(s*1.7,-2.7,5.2,1.0),(s*2.0,-2.2+dy*.4,3.4,.68),(s*2.0,-3.0+dy,1.9,.5),(s*2.0,-3.0+dy,.6,.5)],5,G,seg=7); clawfoot(k,(s*2.0,-3.3+dy,.42),(1.45,1.7,.84),DK,INK,l=.7,r=.22,mirror=False,nu=10,nv=5,studs=False)
    limb(k,[(s*1.4,3.5,5.4,1.15),(s*1.9,2.6-dy*.5,3.6,.85),(s*1.8,4.2-dy*.6,2.3,.5),(s*1.8,3.7-dy*.6,.6,.48)],6,G,seg=7); clawfoot(k,(s*1.8,3.4-dy*.6,.42),(1.4,1.6,.84),DK,INK,l=.6,r=.22,mirror=False,nu=10,nv=5,studs=False)
for o in k.parts: o.data.transform(Matrix.Diagonal((1.06,.8,1,1)))
# head
n=len(k.parts)
k.blob((3.3,3.0,2.7),G,e=.8,ev=.75,nu=16,nv=8); skull=Surf(k.parts[-1])
k.blob((2.1,3.4,1.25),G,e=.6,nu=14,nv=6,at=(0,-2.1,-.35),rot=(5,0,0)); snout=Surf(k.parts[-1])
k.blob((1.9,3.2,.9),INK,e=.7,nu=10,nv=4,at=(0,-1.8,-.95),studs=False)
j=len(k.parts); k.blob((1.85,3.3,.75),GD,e=.65,nu=12,nv=5,at=(0,-1.9,-.3),studs=False)
for x,y,l in ((.72,-1.6,.75),(.78,-2.3,.65),(.7,-3.0,1.1),(.25,-3.4,.6)): k.cone((x,y,0),(x*1.12,y-.1,l),.2,W,seg=4,smooth=False,mirror=True)
k.group(j,T(0,-.1,-1.35,rx=20))
for x,y,l in ((.78,-1.5,.6),(.88,-2.1,.75),(.86,-2.75,1.25),(.35,-3.65,.7)): k.cone((x,y,-.75),(x*1.1,y-.12,-.8-l),.22,W,seg=4,smooth=False,mirror=True)
k.blob((.9,.5,.5),INK,e=.8,nu=8,nv=4,at=(0,-3.75,.05),studs=False)
# forged muzzle: two straps, bars, the front torn open
for y,rx,rz,a0,a1 in ((-1.75,1.4,1.42,-200,20),(-2.85,1.35,1.6,-10,190)):
    hoop(k,(0,y,-.75),rx,rz,.42,.18,IRON,rot=(90,0,0),seg=14)
    rivets(k,[((rx*cos(rad(a)),y,-.75+rz*sin(rad(a))),(cos(rad(a)),0,sin(rad(a)))) for a in (30,150)],.17,GL_)
for a in (15,165,52,128): c,s=cos(rad(a)),sin(rad(a)); k.tube([(1.37*c,-1.75,-.75+1.4*s),(1.33*c,-2.9,-.75+1.56*s)],[.12,.12],IRON,seg=4,studs=False)
for a,o in ((-15,(.9,-.5,.3)),(-55,(.7,-.7,-.6)),(195,(-1.0,-.4,-.2))): c,s=cos(rad(a)),sin(rad(a)); p=Vector((1.3*c,-2.9,-.75+1.56*s)); k.tube([p,p+Vector((o[0]*.3,-.55,o[2]*.3)),p+Vector(o)],[.13,.12,.05],IRON,seg=4,studs=False)
cyc(k,(0,-1.36,1.0),1.9,1.3,'#ff5a12',INK,pit=16,core=Y,rim=1.3)
for s in (1,-1):
    k.slab([(s*x,z) for x,z in [(-.15,-.4),(1.0,.05),(2.1,1.1),(1.0,.85),(-.1,.35)]][::s],.8,DK,bevel=.12,at=(s*.12,-1.25,1.72),rot=(-22,0,s*16),studs=False)
    k.slab([(s*x,z) for x,z in [(-.5,-.4),(.5,-.4),(.75,.8),(.4,.6),(.3,1.9),(-.1,1.0),(-.35,1.5)]][::s],.45,GD,bevel=.08,at=(s*1.35,.6,1.3),rot=(28,s*30,s*8),studs=False)
k.group(n,T(0,-3.7,6.8,rx=8,ry=6,rz=-8,s=1.12))
k.tube([(0,-2.0,6.2),(0,-3.2,6.6)],[1.5,1.25],GD,seg=10,studs=False)
hoop(k,(0,-2.75,6.4),1.75,1.75,.6,.3,IRON,rot=(78,0,0),seg=12)                                                                          # collar with a snapped chain
for i in range(3): k.box((.5,.18,.8) if i%2 else (.18,.5,.8),IRON,bevel=0,at=(.2*i,-3.3-.05*i,4.45-.62*i),studs=False)
# smoke mane and the two plumes that stand like wings
A=[O,'#3f3d41',GD,GL_]
for x,y,z,h,r,ln in ((0,-2.4,7.6,4.4,.8,.45),(-1.0,-2.0,7.4,3.7,.75,.5),(1.0,-2.0,7.4,3.4,.75,.5),(-.5,-.9,7.3,3.3,.75,.6),(.6,-.8,7.3,3.0,.7,.6),(0,.4,7.0,2.6,.62,.7)):
    fire(k,(x,y,z-.3),h,r,A,d=(x*.45,ln,1),wig=.2 if x<=0 else -.2)
for s,q in ((1,1),(-1,1.12)):
    for y,h,r,dx,dy,dz in ((-1.9,6.7*q,.85,.85,.35,1),(-1.3,5.5*q,.8,1.2,.6,.75),(-.8,3.9*q,.7,1.3,.9,.4)): fire(k,(s*1.6,y,6.7),h,r,A,d=(s*dx,dy,dz),wig=-.2*s)
for x,h,d in ((0,3.2,(.1,.9,.9)),(.3,2.3,(.6,1,.4)),(-.3,2.4,(-.5,1,.5))): fire(k,(x*.5,3.3,6.3),h,.55,A,d=d)
k.nostuds((0,-6.5,6.6),2.0); k.glow(O,Y); zdone(k,spots=([GD,GL_],.4,lambda c,src:src==G))
