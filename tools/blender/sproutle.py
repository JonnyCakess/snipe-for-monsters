import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_zone import *
k=zsetup('S002_Sproutle',pitch=.57)
B,D,G,GD,INK,GL,TH='#ffd23f','#c98a12','#4fa03a','#2a6424','#221605','#ff3d2e','#fff3cf'
# spiteful round bulb on root legs
hb.lathe(k,[(0,.75),(1.2,.8),(1.95,1.35),(2.2,2.1),(1.95,2.95),(1.2,3.6),(.5,3.95),(0,4.0)],B,seg=20,at=(0,.35,0)); bulb=Surf(k.parts[-1])
hb.lathe(k,[(0,.55),(1.25,.62),(2.02,1.2),(1.98,1.5),(0,1.5)],D,seg=20,at=(0,.35,0),studs=False,mod=lambda a,i:1.03+(.05*(-1)**round(a/18) if i==3 else 0))
# three eyes in a slanting scowl, thorny lids
E=[(-.6,.3),(0,.14),(.55,-.2),(.25,-.42),(-.3,-.34)]
m=[(-a,b) for a,b in E]
decal(k,bulb,poly(-.88,2.45,E,s=1.25,sub=2),INK,lift=.05,mirror=True); decal(k,bulb,poly(-.88,2.42,E,s=.88,sub=2),GL,lift=.1,bulge=.06,mirror=True); decal(k,bulb,oval(-.78,2.38,.13,.36,8),INK,lift=.18,mirror=True)
decal(k,bulb,oval(0,3.12,.62,.72,12),INK,lift=.05); decal(k,bulb,oval(0,3.1,.4,.5,10),GL,lift=.1,bulge=.05); decal(k,bulb,oval(0,3.1,.1,.4,6),INK,lift=.17)
for x,z,dx,l in ((.35,2.62,.5,.5),(.8,2.85,.62,.62),(1.3,2.98,.7,.55)): p,n=bulb.at(x,z); k.cone(tuple(p-n*.1),tuple(p+n*.5*l+Vector((dx*.6,0,l*.8))),.17,GD,mirror=True)
# stem arching over like an angler's lure, with thorns
S=[(0,.45,3.7),(0,.75,4.7),(0,.45,5.75),(0,-.55,6.35),(0,-1.4,6.15)]
k.tube(S,[.55,.38,.34,.36,.5],G,seg=8,studs=False)
for a,b in (((.25,.75,4.6),(.85,1.0,4.95)),((-.25,.6,5.3),(-.85,.75,5.7)),((0,.6,5.7),(0,1.25,6.3)),((.2,-.2,6.4),(.55,.05,7.05)),((-.2,-.5,6.5),(-.5,-.35,7.1))): k.cone(a,b,.17,TH,seg=5)
# the snapping bud: two hooked valves with eyelash fangs
n=len(k.parts)
def valve(up):
    i=len(k.parts); k.blob((2.5,2.9,1.9),B,e=.85,ev=.8,nu=18,nv=6,z0=0,at=(0,-1.2,0)); k.blob((2.25,2.62,.3),INK,e=.85,nu=16,nv=4,at=(0,-1.2,.0),studs=False)
    for j in range(9):
        a=rad(-190+25*j); x,y=cos(a),sin(a); l=.95 if j%2 else .6
        k.cone((x*1.13,-1.2+y*1.33,.06),(x*1.2,-1.2+y*1.5,-l),.18,TH,seg=5)
    k.tube([(0,-2.55,.25),(0,-2.95,.55),(0,-3.0,1.05)],[.3,.2,.02],D,seg=6,studs=False)
    return i
i=valve(1); k.group(i,T(0,0,.1,rx=-24))
i=valve(0); k.group(i,T(0,0,-.1,rx=20)@Matrix.Diagonal((.93,.93,-.85,1)))
k.blob((1.0,1.0,1.0),G,e=.9,nu=12,nv=6,at=(0,-.1,0),studs=False)
k.blob((1.95,1.0,1.5),INK,e=.8,nu=14,nv=7,at=(0,-.5,.02),studs=False)
k.tube([(0,-.4,-.05),(0,-1.5,-.12),(0,-2.4,.1),(0,-2.75,.45)],[.4,.34,.24,.04],'#c4402a',seg=7,studs=False)
for a in (-100,-55,0,55,100): k.cone((sin(rad(a))*.35,.15,cos(rad(a))*.35),(sin(rad(a))*1.75,.05,cos(rad(a))*1.6),.36,GD,seg=5,smooth=False,mid=(sin(rad(a))*1.1,.4,cos(rad(a))*1.05))
k.group(n,T(0,-1.5,6.1,rx=8))
# dead-leaf shell on the back and side blades as arms
for x,y,z,sd in ((0,2.4,1.0,1),(1.35,2.0,1.1,1),(-1.35,2.0,1.1,1)): leaf(k,[(x*.35,1.0,3.75),(x*.9,y-.1,3.2),(x*1.15,y+.45,2.2),(x*1.25,y+.75,1.1)],1.7,G if x else GD,side=(1,-x*.55,0),cup=-.1)
leaf(k,[(1.5,.1,2.0),(2.6,-.3,2.9),(3.3,-1.1,2.7),(3.6,-1.9,1.7)],1.0,G,side=(-.2,.8,.5),nv=6,mirror=True)
# clawing roots
for a,l in ((-125,1.0),(-55,1.0),(-160,.9),(-20,.9),(60,.95),(120,.95)):
    c,s=cos(rad(a)),sin(rad(a)); k.tube([(c*1.0,.35+s*1.0,1.0),(c*1.9,.35+s*1.9,.95),(c*2.5*l,.35+s*2.5*l,.3),(c*3.2*l,.35+s*3.2*l,.02)],[.42,.34,.24,.03],D,seg=6,studs=False)
k.glow(GL); [k.nostuds((x,-1.6,2.45),.7) for x in(-.9,.9)]; k.nostuds((0,-1.4,3.1),.4)
zdone(k)
