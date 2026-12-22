import sys,math; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_a import *
k=setup('S080_Diamond_Behemoth',pitch=.7,tol=.3)
W,I,S,D,INK,GL,GD='#ffffff','#c4e6ff','#7db8ea','#3f6fb5','#0b1530','#2fe0ff','#1a7fe0'
def gem(size,col,at,rot=(0,0,0),nu=8,nv=4,e=.75,ev=.8,**q): k.blob(size,col,e=e,ev=ev,nu=nu,nv=nv,at=at,rot=rot,smooth=False,**q)
# mountain of a torso: giant forequarters, low rump
gem((7.0,4.6,5.2),W,(0,-.6,5.0),nu=12,nv=6,e=.62,ev=.62)
gem((5.4,5.0,3.9),W,(0,2.9,4.1),nu=12,nv=6,e=.62,ev=.62)
gem((4.8,6.6,1.6),S,(0,1.2,2.6),nu=10,nv=3,studs=False)
# pillar legs, front pair bowed out like a charging bull
for x,y,z0,r in ((3.0,-1.3,5.0,1.65),(2.35,4.0,3.7,1.35)):
    k.tube([(x-.3,y,z0),(x+.75,y-.1,z0*.56),(x+.6,y-.2,1.0)],[r,r*.92,r*.72],W,seg=8,smooth=False,mirror=True)
    k.tube([(x+.6,y-.2,1.35),(x+.6,y-.3,.6),(x+.6,y-.3,0)],[r*.85,r*1.02,r*.95],S,seg=8,smooth=False,studs=False,mirror=True)
    for dx in (-.75,0,.75): k.crystal((x+.6+dx,y-r*.75,.45),(x+.6+dx*1.25,y-r*.75-1.35,.04),.4,I,neck=.35,mirror=True)
    k.crystal((x+.9,y,z0*.6),(x+2.2,y+.4,z0*.95),.5,S,mirror=True)
# head: anvil wedge slung low between the shoulders
n=len(k.parts)
gem((4.2,3.0,3.3),W,(0,0,.35),nu=10,nv=6,e=.6,ev=.6)
gem((3.9,2.7,1.7),I,(0,-.55,-1.55),nu=10,nv=4,e=.5,ev=.5,only=('+x','-x','-y'))
# hexagonal furnace eye under a shard brow
for r,y,c in ((1.12,-1.62,INK),(.86,-1.72,GD),(.66,-1.8,GL)): k.tube([(0,y+.5,.75),(0,y,.75)],[r*1.05,r],c,seg=6,smooth=False,studs=False)
k.slab([(0,.58),(.17,0),(0,-.58),(-.17,0)],.2,INK,bevel=0,at=(0,-1.82,.75),studs=False)
k.slab([(-.02,-.25),(.75,.05),(1.75,.55),(2.6,1.45),(1.3,1.25),(-.02,.7)],1.1,S,bevel=0,at=(0,-1.45,1.5),rot=(-8,0,0),studs=False,mirror=True)
# mouth is a jagged fracture; light leaks through between the shards
z=[(-1.9,.0),(-1.45,.35),(-1.0,-.05),(-.5,.35),(0,-.05),(.5,.35),(1.0,-.05),(1.45,.35),(1.9,.0)]
k.slab([(x,h-.35) for x,h in z]+[(x*.95,h-1.15) for x,h in z[::-1]],1.0,INK,bevel=0,at=(0,-1.42,-.42),studs=False)
k.slab([(x*.85,h-.5) for x,h in z]+[(x*.8,h-1.0) for x,h in z[::-1]],1.0,GL,bevel=0,at=(0,-1.47,-.42),studs=False)
for i in range(6): x=-1.5+.6*i; k.crystal((x,-1.6,-.35),(x,-2.0,-1.35-.25*(i%2)),.33,W,seg=4,neck=.15)
for i in range(5): x=-1.2+.6*i; k.crystal((x,-1.8,-1.85),(x,-2.15,-.95+.1*(i%2)),.31,I,seg=4,neck=.15)
for a,b,r in (((1.75,-1.2,-1.4),(2.35,-2.6,.35),.55),((1.95,-.3,-.9),(3.2,-1.1,.25),.45)): k.crystal(a,b,r,S,neck=.45,mirror=True)      # tusk shards
k.crystal((0,-1.6,-2.0),(0,-2.3,-3.0),.55,S)
# glowing crystal antennae, bent back like horns
k.tube([(1.0,-.2,1.6),(1.6,-.3,2.7),(2.3,.1,3.5)],[.28,.2,.16],D,seg=6,smooth=False,studs=False,mirror=True)
k.crystal((2.2,.05,3.3),(3.0,.3,4.9),.42,GL,neck=.45,mirror=True)
k.group(n,T(0,-3.3,4.55,rx=5))
# diamond range along the back
for x,y,z,dx,dy,l,r,c in ((0,-.7,7.0,0,.3,3.2,1.0,I),(0,1.2,6.4,0,.9,2.7,.9,W),(0,3.0,5.5,0,1.2,2.2,.8,I),(0,4.6,4.9,0,1.5,1.3,.6,S)): k.crystal((x,y,z-.6),(x+dx,y+dy,z+l),r,c,seg=6,neck=.6)
for x,y,z,dx,dy,l,r,c in ((1.4,-.6,6.9,.9,.2,2.0,.65,S),(1.5,1.0,6.0,1.1,.6,1.7,.6,I),(1.4,2.8,5.4,1.0,1.0,1.4,.55,S),(2.6,-.5,6.4,1.3,.1,1.4,.6,W)): k.crystal((x,y,z-.5),(x+dx,y+dy,z+l),r,c,seg=5,neck=.6,mirror=True)
# shard wings
for i,(a,l) in enumerate(((68,3.4),(44,3.7),(20,3.0))): a_=math.radians(a); k.slab([(0,-.35),(l*.6,-.5),(l,0),(l*.55,.4),(0,.3)],.3,I if i%2 else S,bevel=0,at=(2.1,1.5+.3*i,6.0-.35*i),rot=(0,-a,28),studs=False,mirror=True)
# glowing fractures and blunt shard tail
for P in ([(2.2,-2.75,6.6),(2.6,-2.85,5.9),(2.25,-2.95,5.4),(2.7,-2.85,4.7)],[(2.75,2.0,5.0),(2.85,2.7,4.4),(2.8,3.0,4.9),(2.75,3.8,4.2)]): k.tube(P,[.03,.13,.13,.03],GL,seg=5,smooth=False,studs=False,mirror=True)
k.crystal((0,5.0,4.0),(0,7.3,3.2),.8,S,seg=6,neck=.35)
k.nostuds((0,-5,4.6),2.0)
k.glow(GL); k.studs(); k.done()
