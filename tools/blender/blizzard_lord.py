import sys,math; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_a import *
k=setup('S056_Blizzard_Lord',pitch=.68,tol=.3)
B,D,W,FACE,INK,GL,ICE,ID='#00e5ff','#0a94c4','#f2fbff','#123a63','#06182c','#f4ffff','#b8f3ff','#4fc4f2'
def fur(x,y,z,dx,dy,l,r,c,**q): k.cone((x,y,z),(x+dx,y+dy,z-l),r,c,seg=5,**q)
# top-heavy hulk
k.blob((4.6,3.4,5.0),B,e=.6,ev=.65,nu=24,nv=12,taper=1.35,at=(0,.4,4.7))
k.blob((6.8,3.6,2.8),B,e=.7,ev=.7,nu=26,nv=11,at=(0,.35,6.6))
# shaggy white chest
for r,(z,n,w) in enumerate(((5.7,5,1.45),(4.9,6,1.55),(4.1,5,1.35),(3.35,4,1.1))):
    for i in range(n):
        x=w*(2*i/(n-1)-1); fur(x,-1.35+abs(x)*.12+.08*r,z+.35,x*.1,-.38,1.25+.25*(i%2),.52,W if (i+r)%4 else ICE)
# skirt of matted fur
for i in range(14):
    a=2*math.pi*(i+.5)/14; c,s=math.cos(a),math.sin(a); fur(c*1.75,.4+s*1.25,3.0,c*.35,s*.35,1.35+.35*(i%2),.58,D if i%2 else B)
# short thick legs, wide feet
k.tube([(1.15,.4,3.0),(1.45,.3,1.6),(1.45,.1,.6)],[1.1,.95,.95],B,seg=12,mirror=True)
k.blob((2.1,2.6,1.0),FACE,e=.6,nu=16,nv=7,at=(1.5,-.4,.5),studs=False,mirror=True)
for dx in (-.65,0,.65): k.crystal((1.5+dx,-1.35,.45),(1.55+dx*1.2,-2.35,.05),.27,ICE,mirror=True)
# very long arms with frozen fists
k.tube([(2.7,.3,7.0),(4.0,.1,5.9),(4.35,-.5,4.0),(4.05,-1.3,2.4)],[1.35,1.05,.8,.9],B,seg=14,mirror=True)
for i,(x,y,z) in enumerate(((3.6,.55,6.5),(4.35,.35,5.4),(4.6,-.05,4.3))): 
    for dy in (-.45,.35): fur(x+.35,y+dy,z+.3,.55,.1,1.3,.45,D if i%2 else B,mirror=True)
for i in range(7):
    a=2*math.pi*i/7; fur(4.08+.72*math.cos(a),-1.05+.72*math.sin(a),3.05,.32*math.cos(a),.32*math.sin(a)-.25,1.35,.5,W,mirror=True)
k.blob((1.7,1.7,1.4),FACE,e=.55,nu=14,nv=8,at=(4.0,-1.65,1.75),studs=False,mirror=True)
for dx,dz in ((-.6,0),(0,.1),(.6,0)): k.crystal((4.0+dx,-2.2,1.6+dz),(3.95+dx*1.35,-3.0,.05+dz),.32,ICE,neck=.4,mirror=True)
k.crystal((3.3,-1.8,2.0),(2.6,-2.7,1.2),.26,ICE,neck=.4,mirror=True)
# ice boulders on the shoulders
for x,y,z,dx,dy,l,r in ((2.4,.4,7.6,.9,.2,2.0,.62),(3.2,.2,7.3,1.3,0,1.3,.5),(2.7,1.1,7.3,1.0,.9,1.4,.5),(1.9,-.2,7.6,.3,-.3,1.1,.42)): k.crystal((x,y,z),(x+dx,y+dy,z+l),r,ICE if l>1.35 else ID,mirror=True)
# head sunk between the shoulders: fur hood round a dark hollow face
n=len(k.parts)
k.blob((3.2,2.4,3.0),B,e=.65,nu=20,nv=10,at=(0,.2,.1))
k.blob((2.4,.9,2.3),FACE,e=.6,nu=18,nv=9,at=(0,-.85,0),studs=False)
for i in range(11):
    a=math.radians(-25+230*i/10); c,s=math.cos(a),math.sin(a); k.cone((c*1.2,-.75,s*1.15),(c*1.95,-1.05,s*1.65-.25),.46,W if i%2 else B,seg=5)
k.slab([(-1.45,.75),(-1.0,.7),(0,.3),(1.0,.7),(1.45,.75),(1.1,.3),(.35,-.02),(0,-.42),(-.35,-.02),(-1.1,.3)],.6,D,bevel=.1,at=(0,-1.3,.5),studs=False)
k.eye((.62,-1.34,.17),(.98,.34),GL,INK,yaw=12,tilt=-27,slit=0)
k.blob((.6,.4,.36),INK,e=.8,nu=10,nv=5,at=(0,-1.35,-.18),studs=False)
# frowning mouth, boar tusks, icicle beard
k.slab([(-.95,-.35),(-.6,.05),(0,.18),(.6,.05),(.95,-.35),(.55,-.3),(0,-.2),(-.55,-.3)],.3,INK,bevel=.04,at=(0,-1.32,-.68),studs=False)
for x in (-.35,0,.35): k.cone((x,-1.35,-.5),(x,-1.52,-.86),.13,W,seg=5)
k.tube([(.78,-1.15,-1.05),(1.15,-1.6,-.95),(1.42,-1.75,-.5),(1.45,-1.7,.0)],[.27,.24,.16,.01],'#fff1cf',seg=7,studs=False,mirror=True)
for i in range(7): x=-1.05+.35*i; k.crystal((x,-1.0,-.95),(x*1.02,-1.45,-1.9-1.0*(1-abs(x)/1.2)),.25,ICE if i%2 else W,neck=.25)
# crown of jagged ice
k.tube([(0,.1,1.3),(0,.1,1.65)],[1.42,1.5],ID,seg=10,smooth=False,studs=False)
for i in range(9):
    a=2*math.pi*(i+.25)/9; c,s=math.cos(a),math.sin(a); l=1.7 if s<-.7 else (1.2 if i%2 else .8); k.crystal((c*1.25,.1+s*1.25,1.3),(c*1.75,.1+s*1.7,1.5+l),.36,ICE if i%2 else ID)
k.group(n,T(0,-1.95,7.2,rx=6,s=1.27))
# wings: fans of frozen blade feathers
for i,(a,l) in enumerate(((78,3.2),(56,3.6),(34,3.3),(12,2.6))):
    a=math.radians(a); x0,z0=1.3,6.3-.25*i; k.slab([(0,-.3),(l*.6,-.42),(l,0),(l*.6,.32),(0,.3)],.22,ICE if i%2 else ID,bevel=.05,at=(x0,2.1+.12*i,z0),rot=(0,-math.degrees(a),24),studs=False,mirror=True)
k.nostuds((0,-3,7),1.5)
k.glow(GL); k.studs(); k.done()
