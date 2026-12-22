import sys,math; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_a import *
k=setup('S072_Abyssal_Hydrake',pitch=.74,tol=.31)
B,B2,A,INK,GL,CY,TE='#131840','#222c68','#3a4ca3','#02030a','#7dfbff','#12d8f5','#dff6ff'
# hunched body, plated chest
k.blob((4.4,4.0,4.4),B,e=.65,ev=.7,nu=22,nv=12,taper=1.15,at=(0,.9,4.4))
for i,(z,w,y) in enumerate(((5.3,2.5,-1.35),(4.55,2.6,-1.32),(3.8,2.4,-1.2),(3.1,2.0,-.95))): k.box((w,.7,.68),B2,bevel=.16,at=(0,y+.15,z),rot=(8-9*i,0,0),only=('-y',))
def head(M,s,big,yaw=0):
    n=len(k.parts)
    # wedge skull and heavy undershot jaw, needle teeth (viperfish)
    k.blob((2.3,2.4,1.7),B,e=.6,nu=14,nv=7,at=(0,0,.35))
    k.slab([(-1.1,.9),(-1.0,-.9),(-.55,-2.3),(-.25,-2.6),(.25,-2.6),(.55,-2.3),(1.0,-.9),(1.1,.9)],.72,B2,bevel=.16,at=(0,0,.2),rot=(-96,0,0),only=('+z',))
    m=len(k.parts)
    k.slab([(-1.25,.9),(-1.2,-.9),(-.85,-2.5),(-.4,-3.0),(.4,-3.0),(.85,-2.5),(1.2,-.9),(1.25,.9)],.6,B,bevel=.16,rot=(-90,0,0),only=('-z',))
    k.slab([(-1.0,.8),(-.95,-.9),(-.6,-2.3),(-.25,-2.65),(.25,-2.65),(.6,-2.3),(.95,-.9),(1.0,.8)],.16,CY,bevel=0,at=(0,0,.3),rot=(-90,0,0),studs=False)
    for x,y,l in ((1.08,-1.0,.7),(.95,-1.65,1.15),(.72,-2.4,.8),(.3,-2.8,1.5 if big else 1.2)): k.cone((x,y,.15),(x*1.12,y-.25,.3+l),.15,TE,seg=5,mirror=True)
    k.group(m,T(0,.1,-1.05,rx=22))
    for x,y,l in ((.98,-.95,1.0),(.8,-1.6,.65),(.55,-2.2,1.1),(.18,-2.5,.6)): k.cone((x,y,-.02),(x*1.05,y-.12,-.05-l),.13,TE,seg=5,mirror=True)
    k.blob((1.7,2.0,.9),INK,e=.7,nu=8,nv=4,at=(0,-.3,-.55),studs=False)
    if big:
        k.eye((0,-1.12,1.12),(1.35,1.0),GL,INK,mirror=False,slit=.13,pit=28,nu=14)
        k.slab([(-.02,-.1),(.8,.1),(1.75,.85),(1.1,.75),(.5,.6),(-.02,.42)],.75,A,bevel=.09,at=(0,-1.0,1.62),rot=(-12,0,0),studs=False,mirror=True)
    else:
        k.eye((.72,-1.0,.9),(.62,.44),GL,INK,yaw=28,tilt=-24,slit=.16,pit=14,nu=8)
        k.cone((.15,-1.35,1.05),(1.5,-.55,1.55),.26,A,seg=5,mirror=True)
    # lure on a whip
    p=[(0,-.2,1.1),(0,-.1,2.3),(0,-.9,3.3),(0,-2.2,3.5),(0,-2.9,3.05)] if big else [(0,-.1,1.0),(0,.1,1.8),(0,-.7,2.4),(0,-1.6,2.1)]
    k.tube(p,[.2,.14,.11,.09,.08][:len(p)],A,seg=6,studs=False); x,y,z=p[-1]; k.blob((.8,.8,.9),CY,e=1,nu=8,nv=5,at=(x,y,z-.3),studs=False); k.cone((x,y,z-.6),(x,y-.1,z-1.15),.14,A,seg=5)
    # ragged gill fins and skull spines
    k.slab([(0,-.5),(.8,-.95),(.75,-.35),(1.55,-.15),(.95,.2),(1.5,.95),(.55,.6),(0,.5)],.16,B2,bevel=.04,at=(.95,.55,.3),rot=(0,0,32),studs=False,mirror=True)
    for y,z,l in ((.35,1.1,1.0),(1.0,.7,.9)): k.cone((0,y-.2,z-.2),(0,y+.8,z+l*.7),.26,A,seg=5)
    k.group(n,M@Matrix.Scale(s,4))
def neck(pts,rad,flip):
    k.tube(pts,rad,B,seg=11,mirror=flip)
    P=[Vector(p) for p in pts]
    for i in range(1,len(P)-1): 
        d=(P[i+1]-P[i-1]).normalized(); k.tube([P[i]-d*.13,P[i]+d*.13],[rad[i]+.07]*2,CY,seg=10,studs=False,mirror=flip)
        b=P[i]+Vector((0,rad[i]*.8,.1)); k.cone(b,b+Vector((0,.8,.35)),.28,A,seg=5,mirror=flip)
neck([(0,.6,5.6),(0,1.0,7.0),(0,.75,8.3),(0,-.3,9.0)],[1.35,1.0,.85,.85],False)
head(T(0,-.9,9.0,rx=4),1.12,True)
neck([(1.3,.6,5.4),(2.8,.7,6.2),(3.3,-.1,6.9),(3.2,-1.0,6.8)],[1.05,.78,.66,.65],True)
for s in (1,-1): head(T(s*3.15,-1.5,6.7,rx=2,rz=s*20),.8,False)
# digitigrade legs, webbed talons
k.tube([(1.5,1.0,3.5),(2.2,.4,2.3),(1.95,1.2,1.2),(1.95,.4,.4)],[1.15,.85,.5,.5],B,seg=12,mirror=True)
k.slab([(-.45,.8),(-1.15,-1.3),(-.45,-.95),(0,-1.6),(.45,-.95),(1.15,-1.3),(.45,.8)],.42,B2,bevel=.1,at=(2.0,.2,.25),rot=(-90,0,0),studs=False,mirror=True)
for dx,dy in ((-1.05,-.95),(0,-1.25),(1.05,-.95)): k.cone((2.0+dx,.2+dy,.35),(2.0+dx*1.25,-.8+dy,.02),.24,CY,seg=6,mirror=True)
# torn fin wings
w=[(0,-.5),(0,.6),(1.0,2.2),(2.9,3.6),(2.5,2.3),(3.5,2.0),(2.6,1.2),(3.3,.2),(2.1,.3),(1.9,-.8),(1.1,-.35)]
k.slab(w,.24,B2,bevel=.05,at=(1.5,2.2,4.5),rot=(0,0,30),mirror=True,only=('-y','+y'))
c,s=math.cos(math.radians(30)),math.sin(math.radians(30)); q=lambda x,z:(1.5+x*c,2.2+x*s,4.5+z)
for ex,ez in ((2.9,3.6),(3.5,2.0),(3.3,.2)): k.tube([q(0,.1),q(ex*.5,ez*.6),q(ex*1.05,ez*1.05)],[.24,.17,.02],CY if ez==2.0 else A,seg=6,studs=False,mirror=True)
# eel tail with glowing stripes and fluke
t=[(0,2.3,3.6),(0,3.5,2.4),(.3,4.4,1.5),(.9,5.1,1.5),(1.3,5.3,2.4)]; r=[1.6,1.1,.75,.5,.3]
k.tube(t,r,B,seg=12)
for i in (1,2,3): d=(Vector(t[i+1])-Vector(t[i-1])).normalized(); p=Vector(t[i]); k.tube([p-d*.12,p+d*.12],[r[i]+.07]*2,CY,seg=11,studs=False)
k.slab([(-.15,0),(-1.2,1.0),(-.5,1.1),(-.7,2.1),(0,1.5),(.7,2.1),(.5,1.1),(1.2,1.0),(.15,0)],.2,B2,bevel=.05,at=(1.3,5.3,2.2),rot=(-10,8,70),studs=False)
# lightning-like light organs on the flanks
for x0,z0 in ((1.75,5.6),(2.05,4.6)): k.tube([(x0,-.75,z0),(x0+.32,.1,z0-.35),(x0+.27,.9,z0+.05),(x0+.35,1.7,z0-.35)],[.03,.12,.12,.03],CY,seg=5,studs=False,mirror=True)
for y,z,l in ((2.4,6.4,1.1),(2.95,5.2,1.1),(3.0,4.1,.9)): k.cone((0,y-.35,z-.2),(0,y+l,z+l*.7),.4,A,seg=6)
k.glow(GL,CY); k.studs(); k.recolor([CY],.3,lambda c,s:s==B)
k.done()
