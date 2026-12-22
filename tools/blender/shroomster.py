import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_zone import *
k=zsetup('S011_Shroomster',pitch=.62)
B,D,DD,INK,GL,BONE='#f2e6c9','#c2a878','#7d6446','#17131c','#ff2f3f','#fffaf0'
# rotting ink cap: gaunt stalker under a tall bell that melts into black ink
k.tube([(0,1.1,2.7),(0,1.35,3.7),(0,.95,4.9),(0,.1,5.9),(0,-.5,6.4)],[.95,.85,1.15,1.05,.7],B,seg=12); 
for z,y,w in ((3.5,.55,.75),(4.05,.3,.9),(4.6,.05,1.0)): k.tube([(-w,y+.55,z+.15),(-w*.5,y-.02,z-.1),(0,y-.12,z-.2),(w*.5,y-.02,z-.1),(w,y+.55,z+.15)],[.05,.14,.12,.14,.05],D,seg=5,studs=False)
# ragged ring collar
c0=(0,.35,5.35); tufts(k,[(cos(rad(a))*1.15,.35+sin(rad(a))*1.1,5.55-.2*sin(rad(a))) for a in range(0,360,36)],c0,(.9,1.35,.7),.42,(B,D),seg=5)
n=len(k.parts)
hb.lathe(k,[(0,5.9),(.28,5.7),(.62,5.0),(1.05,4.1),(1.45,3.15),(1.7,2.2),(1.88,1.3),(2.12,.5),(2.4,.05),(2.15,-.1),(1.9,.1),(0,.35)],B,seg=22); 
for v in k.parts[-1].data.vertices: v.co.y+=.09*max(0,v.co.z-3.2)**2; v.co.x+=.04*max(0,v.co.z-3.6)**2
bell=Surf(k.parts[-1])
hb.lathe(k,[(0,0),(2.0,0),(2.2,-.02),(2.42,.12),(2.3,.5),(2.05,.62),(0,.6)],INK,seg=22,mod=lambda a,i:1.02+(.02 if int(a/16.4)%2 else -.01),studs=False)
for i in range(20):                                              # ink runs down off the rim
    a=18*i+9; c,s=cos(rad(a)),sin(rad(a)); 
    if s<-.72: continue
    l=(.8,1.5,.55,1.1,1.9)[(i*3)%5]; k.cone((c*2.25,s*2.25,.35),(c*2.4,s*2.4,-l),.34,INK,mid=(c*2.38,s*2.38,-l*.35),seg=5)
# shaggy scales, curled up
for z,r0,m,o in ((4.75,0,4,45),(3.95,0,6,0),(3.1,0,7,20),(2.2,0,8,5)):
    for i in range(m):
        a=360*i/m+o; c,s=cos(rad(a)),sin(rad(a))
        if s<-.45 and z<3.6: continue
        p,q=bell.out((0,0,z),(c,s,.1)); k.cone(tuple(p-q*.1-Vector((0,0,.25))),tuple(p+q*.55+Vector((0,0,.55))),.34,D,mid=tuple(p+q*.3),seg=4,smooth=False)
# hollow eyes, ink weeping down
E1=[(-.62,.6),(-.05,.34),(.52,-.12),(.42,-.5),(-.1,-.62),(-.55,-.3)]
decal(k,bell,poly(-.82,2.05,E1,s=1.22,sub=2),INK,lift=.05,mirror=True)
for x,z,w in ((-1.12,1.0,.3),(-.72,.95,.22)): decal(k,bell,[(x-w/2,z+.75),(x+w/2,z+.75),(x+w*.35,z-.5),(x-w*.35,z-.5)],INK,lift=.045,mirror=True)
decal(k,bell,poly(-.82,2.02,E1,s=.86,sub=2),GL,lift=.11,bulge=.1,mirror=True); decal(k,bell,oval(-.72,1.98,.15,.5,8),INK,lift=.25,mirror=True)
# the rim bites: fangs above, a loose jaw below
for i,(a,l) in enumerate(((-128,.6),(-114,1.0),(-101,.55),(-89,.85),(-76,.5),(-63,1.15),(-51,.6))): c,s=cos(rad(a)),sin(rad(a)); k.cone((c*2.15,s*2.15,.12),(c*2.2,s*2.25,-l),.22,BONE,seg=5)
k.blob((2.7,2.4,1.9),INK,e=.8,nu=14,nv=6,at=(0,-.45,-.3),studs=False)
i=len(k.parts); hb.lathe(k,[(0,-.75),(1.0,-.7),(1.65,-.35),(1.8,.1),(1.55,.12),(0,-.1)],B,seg=16,studs=False)
for a,l in ((-150,.5),(-128,.75),(-106,.45),(-82,.8),(-58,.5),(-34,.7)): c,s=cos(rad(a)),sin(rad(a)); k.cone((c*1.62,s*1.62,0),(c*1.7,s*1.75,l),.2,BONE,seg=5)
k.group(i,T(0,-.35,-1.15,rx=14))
k.group(n,T(0,-1.15,6.55,rx=9))
# arms: left drags, right reaches out; ink-black finger blades
def arm(S,P,tips):
    k.tube(P,[.55,.42,.36,.3],B,seg=8); w=Vector(P[-1]); k.blob((.95,.95,.8),INK,e=.8,nu=10,nv=6,at=w,studs=False)
    k.tube([Vector(P[1]).lerp(w,.62),w],[.4,.4],INK,seg=8,studs=False)
    e=Vector(P[1]); k.cone(tuple(e),tuple(e+Vector((S*.35,.95,.3))),.3,DD,seg=5)
    for m,t in tips: k.cone(tuple(w),t,.2,INK,mid=m,seg=5)
arm(1,[(.8,.3,5.6),(2.5,.9,4.6),(2.95,-.3,3.1),(3.0,-.9,2.1)],[((2.6+.42*i,-1.7-.1*(i%2),1.6),(2.45+.5*i,-1.9,.1+.12*(i%2))) for i in range(4)])
arm(-1,[(-.8,.3,5.6),(-2.6,.5,5.0),(-3.2,-1.3,5.0),(-3.2,-2.1,5.3)],[((-3.75+.4*i,-3.0,6.0-.12*abs(i-1.5)),(-4.0+.52*i,-3.9,5.3-.1*abs(i-1.5))) for i in range(4)])
# backwards-bent legs
k.tube([(.6,1.1,2.9),(1.15,-.1,2.2),(1.2,1.2,1.2),(1.25,.45,.35)],[.7,.5,.33,.36],B,seg=8,mirror=True)
clawfoot(k,(1.25,.1,.3),(1.0,1.3,.6),DD,INK,l=.7,r=.18,studs=False,nu=12,nv=5)
k.nostuds((0,-3.2,8.4),1.7); k.glow(GL); zdone(k)
