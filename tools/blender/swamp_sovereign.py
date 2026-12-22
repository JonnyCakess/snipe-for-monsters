import sys,math; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_a import *
k=setup('S032_Swamp_Sovereign',pitch=.72,tol=.3)
G,D,Y,INK,GL,BONE,CR,PAD='#00ff9c','#078a57','#d6ef7a','#04180f','#ff5a1f','#f3edc4','#7dff4a','#2d7a35'
# squat toad-like bulk
k.blob((5.4,5.4,3.5),G,e=.6,ev=.62,nu=24,nv=11,at=(0,1.5,3.3))
k.blob((4.4,3.0,3.4),G,e=.6,ev=.62,nu=20,nv=10,at=(0,-.6,4.0))
k.blob((4.4,4.6,1.4),Y,e=.6,nu=22,nv=7,at=(0,.7,2.15))
# crocodile jaws, gaping
n=len(k.parts)
def ol(w0,w1,l): return [(-w0,0),(-w0*.96,-l*.35),(-w1*.8,-l*.62),(-w1,-l*.86),(-w1*.6,-l),(w1*.6,-l),(w1,-l*.86),(w1*.8,-l*.62),(w0*.96,-l*.35),(w0,0)]
import bpy
def jaw(w0,w1,l,th,col,z,**q): k.slab([(x,y) for x,y in ol(w0,w1,l)],th,col,bevel=.2,at=(0,0,z),rot=(-90,0,0),**q)   # outline laid flat: (x,z)->(x,y)
jaw(1.95,1.3,4.6,1.0,G,.55)
k.blob((3.9,2.0,1.6),G,e=.55,nu=22,nv=10,at=(0,-.1,.85))
jaw(1.75,1.12,4.35,.35,INK,-.02,studs=False)
for s in (1,): 
    k.blob((.8,.85,.6),G,e=.7,nu=12,nv=7,at=(.6,-3.95,1.1),mirror=True,studs=False); k.blob((.3,.2,.26),INK,e=1,nu=8,nv=5,at=(.72,-4.36,1.16),studs=False,mirror=True)
W=[(1.86,-.75),(1.84,-1.5),(1.45,-2.3),(1.08,-2.95),(1.2,-3.6),(1.12,-4.15)]
for i,(x,y) in enumerate(W): k.cone((x-.1,y,.12),(x+.08,y-.08,-.62-.42*(i%2)-(.35 if i==4 else 0)),.25,BONE,seg=5,mirror=True)
for x in (.35,): k.cone((x,-4.42,.12),(x,-4.55,-.75),.22,BONE,seg=5,mirror=True)
for i in range(3): k.cone((.8,-1.5-.85*i,.95),(1.0,-1.35-.85*i,1.55-.1*i),.32,D,seg=6,mirror=True)
# periscope eyes with scowling hoods
k.blob((1.7,1.6,1.9),G,e=.8,nu=16,nv=9,at=(1.15,-.5,2.0),mirror=True)
k.eye((1.18,-1.28,2.1),(1.08,.86),GL,INK,yaw=8,tilt=-12,slit=.17)
k.box((2.0,1.25,.6),D,bevel=.16,at=(1.12,-1.2,2.68),rot=(-8,-27,8),mirror=True,studs=False)
k.group(n,T(0,-.9,4.95,rx=-15))
n=len(k.parts)
jaw(1.8,1.2,4.3,.75,G,-.3); jaw(1.6,1.02,4.05,.3,INK,.14,studs=False)
k.blob((1.5,3.0,.4),'#b04ad0',e=.7,nu=14,nv=6,at=(0,-1.9,.38),studs=False)
for i,(x,y) in enumerate([(1.7,-1.0),(1.58,-1.8),(1.12,-2.5),(1.02,-3.2),(1.1,-3.8)]): k.cone((x-.1,y,0),(x+.08,y-.05,.6+.35*((i+1)%2)),.23,BONE,seg=5,mirror=True)
k.cone((.4,-4.1,0),(.42,-4.2,1.0),.24,BONE,seg=5,mirror=True)
for i in range(5): k.cone((-1.2+.6*i,-.8-1.2*(1-abs(i-2)/2),-.6),(-1.25+.62*i,-.9-1.3*(1-abs(i-2)/2),-1.45),.36,Y,seg=6)
k.group(n,T(0,-1.0,3.45,rx=17))
k.blob((3.2,1.0,2.0),INK,e=.7,nu=18,nv=8,at=(0,-1.75,4.35),studs=False)
# lily-pad crown: torn pad ring with thorn points and one glowing bud
n=len(k.parts)
k.tube([(0,-.35,7.15),(0,-.35,7.4)],[1.2,1.7],PAD,seg=9,smooth=False,studs=False)
for i in range(9):
    a=2*math.pi*(i+.5)/9; c,s=math.cos(a),math.sin(a); l=1.15 if i%2 else .75
    k.slab([(-.42,0),(.42,0),(.3,.4),(0,l*1.25),(-.3,.4)],.2,PAD if i%2 else CR,bevel=.05,at=(c*1.45,-.35+s*1.45,7.3),rot=(14,0,math.degrees(a)+90),studs=False)
k.crystal((0,-.35,7.2),(0,-.4,8.9),.55,CR,seg=6)
k.group(n,T(0,.95,.35,rx=-6,s=1.0))
# elbows-out front legs, giant frog haunches, claws
k.tube([(1.9,-.3,3.9),(3.2,-.2,3.6),(3.35,-.9,2.0),(3.1,-1.5,.7)],[.95,.8,.6,.62],G,seg=12,mirror=True)
k.blob((1.6,1.7,.8),D,e=.6,nu=16,nv=7,at=(3.1,-1.75,.42),studs=False,mirror=True)
k.blob((2.2,3.4,2.8),G,e=.7,nu=18,nv=10,at=(2.55,2.7,2.5),rot=(-18,0,0),mirror=True)
k.tube([(2.9,3.4,1.5),(3.0,2.4,.55),(3.0,1.5,.4)],[.7,.55,.5],D,seg=10,studs=False,mirror=True)
for y in (-2.3,1.2):
    for dx in (-.55,0,.55): k.cone((3.05+dx,y,.4),(3.1+dx*1.4,y-.95,.02),.25,BONE,seg=5,mid=(3.05+dx*1.25,y-.65,.42),mirror=True)
# tail
t=[(0,3.6,3.0),(.2,4.8,2.0),(1.2,5.5,1.35),(2.7,5.5,1.45),(3.9,4.9,2.3),(4.3,4.3,3.5)]; r=[1.35,.95,.72,.52,.32,.03]
k.tube(t,r,G,seg=11)
for i in (1,2,3,4): x,y,z=t[i]; k.cone((x,y+.1,z+r[i]*.6),(x+.15,y+.45,z+r[i]+.75),.34,D,seg=5)
# spikes and crystals on the back
for y,z,l in ((.5,5.4,1.7),(1.6,5.0,2.0),(2.7,4.75,1.7),(3.7,4.0,1.2)): k.slab([(-.55,-.4),(.55,-.4),(.6,.1),(.35,.55),(.45,l),(-.1,l*.55),(-.5,.2)],.4,D,bevel=.09,at=(0,y,z),rot=(-10,0,90),studs=False)
for x,y,z,dx,dy,l,r in ((1.3,.5,4.8,.7,.1,1.5,.38),(1.55,1.7,4.6,.8,.3,1.8,.45),(1.3,2.9,4.3,.6,.7,1.3,.36),(1.9,1.1,4.4,1.1,-.1,1.0,.3)): k.crystal((x,y,z),(x+dx,y+dy,z+l),r,CR,mirror=True)
k.nostuds((0,-4,4.5),1.2)
k.glow(GL); k.studs(); k.done()
