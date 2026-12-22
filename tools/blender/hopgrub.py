import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_zone import *
k=zsetup('S004_Hopgrub',pitch=.62)
B,D,P,INK,GL,BONE='#6ec6ff','#2a5fa8','#d8f1ff','#0a1428','#ffd21a','#f4efd2'
# fat maggot rearing up on locust legs: overlapping armoured rings
C=[((0,2.9,1.5),1.25,60),((0,1.75,1.75),1.65,75),((0,.6,2.35),1.85,55),((0,-.25,3.45),1.75,30),((0,-.65,4.6),1.55,8)]
rings=[]
for i,(c,r,tilt) in enumerate(C):
    k.blob((2*r,2*r*.94,2*r*.86),B if i%2==0 else D,e=.9,ev=.85,nu=18,nv=8,at=c,rot=(-tilt if i<3 else -tilt,0,0)); rings.append(k.parts[-1])
k.cone((0,3.4,1.5),(0,5.1,2.0),.8,D,mid=(0,4.4,1.35),seg=8)
# pale belly plates
bs=Surf(rings)
# head: a helmet with three eyes in a triangle, thrust forward
n=len(k.parts)
k.blob((3.0,2.7,2.6),B,e=.75,ev=.8,nu=20,nv=9,at=(0,0,0)); hd=Surf(k.parts[-1])
k.slab([(0,-.35),(.45,-.1),(1.35,.55),(1.75,1.25),(.95,.95),(0,.35)],.6,D,bevel=.1,at=(0,-1.12,.4),rot=(-16,0,10),mirror=True,studs=False)
seye(k,hd,.74,.12,(1.0,.56),GL,INK,tilt=-27,slit=.15,shape=.8,rim=1.3)
seye(k,hd,0,1.0,(.6,.62),GL,INK,mirror=False,slit=.2)
# drooling pit of a mouth guarded by two sideways sickle mandibles and small feelers
decal(k,hd,oval(0,-.72,1.6,1.12,16),INK,lift=.06,rings=3); decal(k,hd,oval(0,-.74,.8,.5,10),'#2f3f9a',lift=.11,bulge=.04)
for a in (22,55,90,125,158,205,245,295,335): c,s=cos(rad(a)),sin(rad(a)); p,_=hd.at(c*.74,-.72+s*.5); k.cone(tuple(p),(c*.36,p.y-.2,-.72+s*.12),.15,BONE,seg=4)
k.tube([(1.0,-.7,-.75),(1.6,-1.5,-.7),(1.25,-2.35,-.85),(.3,-2.6,-1.0)],[.46,.38,.27,.02],BONE,seg=7,studs=False,mirror=True)
k.cone((1.42,-1.95,-.78),(.72,-1.9,-.85),.17,BONE,seg=5,mirror=True)
k.tube([(.95,-.5,-.75),(1.32,-1.02,-.73)],[.62,.52],D,seg=8,studs=False,mirror=True)
k.tube([(.55,-.5,1.1),(.95,-.7,2.0),(1.5,-1.5,2.35),(1.75,-2.2,2.0)],[.17,.12,.09,.02],D,seg=5,studs=False,mirror=True)
k.group(n,T(0,-1.25,5.35,rx=4))
# bristling collar (mane) behind the head
for i in range(13):
    a=rad(-35+250*i/12); c,s=cos(a),sin(a); l=1.15 if i%2 else .75; k.cone((c*1.2,-.75,4.95+s*1.15),(c*(1.5+l),-.35+.3,4.95+s*(1.45+l)),.36,P if i%2 else D,seg=5,smooth=False)
# spikes along the back
for p,d,l in (((0,.95,4.4),(0,.8,.6),1.1),((0,1.6,3.3),(0,.7,.8),1.25),((0,2.0,2.9),(0,.35,1),1.2),((0,2.9,2.5),(0,.35,1),.95)): k.cone(p,tuple(Vector(p)+Vector(d)*l),.36,BONE,seg=6)
# huge folded hopping legs
k.tube([(1.3,1.3,2.0),(2.35,1.0,2.9),(2.75,1.9,4.9)],[.75,1.0,.42],B,seg=10,mirror=True)
k.blob((.95,.95,.95),D,e=.9,nu=10,nv=6,at=(2.75,1.95,4.9),studs=False,mirror=True)
k.tube([(2.75,1.95,4.8),(2.85,2.35,2.6),(2.85,1.9,.55)],[.4,.3,.36],D,seg=8,studs=False,mirror=True)
for z,y in ((3.9,2.2),(3.1,2.32),(2.3,2.3)): k.cone((2.8,y,z),(2.85,y+.65,z-.15),.17,BONE,seg=4,mirror=True)
clawfoot(k,(2.85,1.1,.35),(1.15,2.2,.7),B,INK,l=.7,r=.18)
# grabbing forelegs: jointed hooks
for z,x,l in ((3.55,1.45,1.0),(2.75,1.6,.85)):
    k.tube([(x-.3,-.9,z),(x+.55*l,-1.75,z+.25),(x+.35*l,-2.35,z-.45)],[.33,.25,.2],D,seg=6,studs=False,mirror=True); k.cone((x+.35*l,-2.3,z-.4),(x-.15,-3.0*l-.1,z-1.0),.2,INK,seg=5,mirror=True)
k.nostuds((0,-2.4,5.2),1.3)
k.glow(GL); zdone(k)
