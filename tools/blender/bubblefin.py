import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z8 import *
k=zsetup('S057_Bubblefin',pitch=.64)
B,D,DD,L,INK,GL,BONE,FIN='#5ee0ff','#1d86c4','#123a6e','#d8fbff','#061428','#ff8a1f','#f6f1d6','#2a4fc0'
# kelpie of the shallows: armoured seahorse on a curled tail, with the bared slab teeth of a horse
P=[(0,.35,7.1,1.05),(0,1.0,6.0,1.15),(0,.55,4.7,1.75),(0,.1,3.5,1.65),(0,.55,2.2,1.15),(0,.3,1.05,.85),(.1,-1.0,.62,.62),(.2,-2.2,1.1,.5),(.25,-2.3,2.1,.38),(.2,-1.5,2.35,.27),(.2,-1.15,1.8,.16)]
p,r=curve(P,24); k.tube(p,r,B,seg=14); body=Surf(k.parts[-1])
bands(k,p,r,(3.2,5.6,8.0,10.4,12.6,14.6,16.4),D,w=.2,lift=.07,seg=14)
# belly plates
for z,w in ((5.3,.95),(4.55,1.2),(3.8,1.25),(3.05,1.05)): 
    decal(k,body,poly(0,z,[(-w,.25),(-w*.5,.33),(0,.36),(w*.5,.33),(w,.25),(w*.8,-.18),(0,-.36),(-w*.8,-.18)]),L,lift=.2,bulge=.1)
# armour thorns at the ring corners
for i in (5.6,8.0,10.4,12.6):
    j=int(i); c=p[j].lerp(p[j+1],i-j); q=r[j]
    for a,l in ((12,1.0),(62,1.1)): d=Vector((cos(rad(a)),sin(rad(a)),.25)); k.cone(tuple(c+d*q*.8),tuple(c+d*(q+l)+Vector((0,0,.25))),.24,DD,seg=4,smooth=False,mirror=True)
# back fin and big torn pectoral fins, spread like a threat
c=Vector((0,1.6,4.2)); fan(k,c,[c+Vector(v) for v in ((0,1.0,2.6),(0,2.3,2.0),(0,2.9,.7),(0,2.6,-.7),(0,1.5,-1.6))],FIN,DD,r=.2,notch=.74)
c=Vector((1.35,.5,5.2)); fan(k,c,[c+Vector(v) for v in ((.9,.7,2.6),(2.2,.6,2.1),(3.0,.4,1.0),(3.1,.2,-.3),(2.5,0,-1.5),(1.3,-.1,-2.1))],FIN,DD,r=.21,notch=.72,mirror=True)
# head
n=len(k.parts)
k.blob((2.9,3.0,2.7),B,e=.8,ev=.75,nu=20,nv=9,at=(0,0,.2)); hd=Surf(k.parts[-1])
hb.lathe(k,[(0,-.4),(1.3,-.3),(1.02,.9),(.95,1.7),(1.28,2.5),(1.2,2.95),(0,3.0)],B,seg=16,sy=.62,rot=(90,0,0),at=(0,-.7,-.15)); mz=Surf(k.parts[-1])
k.blob((2.1,.7,.5),'#a8315c',e=.6,nu=10,nv=5,at=(0,-3.25,-.45),studs=False); k.blob((1.9,2.6,1.3),INK,e=.7,nu=12,nv=6,at=(0,-1.8,-.75),studs=False)                       # gum dark behind the teeth
for x,l,w in ((.0,.78,.24),(.47,.72,.22),(-.47,.6,.22)):                                      # slab teeth, chipped
    k.slab([(-w,0),(-w*.95,-l*.8),(-w*.2,-l),(w*.9,-l*.72),(w,0)],.26,BONE,bevel=0,at=(x,-3.62,-.45),rot=(-6,0,0),studs=False)
for x,l in ((.92,1.45),): k.cone((x,-3.4,-.4),(x*1.12,-3.75,-.45-l),.23,BONE,seg=5,mirror=True)
i=len(k.parts); hb.lathe(k,[(0,-.2),(1.0,-.1),(.82,1.2),(1.08,2.2),(.95,2.6),(0,2.65)],D,seg=14,sy=.36,rot=(90,0,0)); k.blob((1.75,2.2,.3),INK,e=.7,nu=10,nv=4,at=(0,-1.4,.33),studs=False)   # dropped jaw
for x,l in ((-.28,.75),(.25,.95),(.72,.7),(-.76,1.0)): k.slab([(-.22,0),(-.19,l*.75),(.05,l),(.22,l*.7),(.22,0)],.24,BONE,bevel=0,at=(x,-2.42+.35*abs(x),.25),rot=(-8,0,0),studs=False)
for x,y,l in ((.86,-1.7,.6),(.82,-1.1,.5)): k.cone((x,y,.2),(x*1.08,y,.3+l),.18,BONE,seg=4,mirror=True)
k.group(i,T(0,-.75,-1.1,rx=35))
for x,y,l in ((.98,-2.9,.6),(.9,-2.3,.7)): k.cone((x,y,-.55),(x*1.08,y-.05,-.6-l),.19,BONE,seg=4,mirror=True)
k.tube([(-1.12,-3.35,-.42),(-.6,-3.74,-.12),(0,-3.82,-.02),(.6,-3.74,-.12),(1.12,-3.35,-.42)],[.08,.14,.17,.14,.08],DD,seg=6,studs=False)   # curled lip
for s in (1,-1): k.cone((s*.5,-3.5,.28),(s*.72,-3.0,.75),.26,DD,seg=5,smooth=False); 
E_=[(-.72,-.3),(-.05,-.42),(.6,-.12),(.95,.5),(.25,.36),(-.4,.06)]
blade(k,hd,.92,.55,E_,GL,INK,s=1.12,lift=.07,rim=1.35,slit=(.13,.6))
k.tube([(.1,-1.75,.95),(.8,-1.62,1.3),(1.6,-1.0,1.85),(2.2,-.3,2.4)],[.2,.34,.3,.03],DD,seg=5,studs=False,smooth=False,mirror=True)
# coronet of thorns, ear fins
for x,y,l,q in ((0,-.6,2.2,.36),(.5,-.2,1.9,.32),(-.5,-.2,1.6,.32),(.35,.5,1.5,.3),(-.35,.5,1.8,.3)): k.cone((x,y,1.2),(x*2.2,y+.5,1.4+l),q,DD,seg=5,smooth=False)
c=Vector((1.2,.3,.3)); fan(k,c,[c+Vector(v) for v in ((1.1,.9,1.9),(1.9,1.0,1.1),(2.1,1.0,.1),(1.5,.9,-.9))],FIN,DD,r=.17,notch=.7,mirror=True)
k.group(n,T(0,-.5,8.1,rx=4,s=1.08))
barnacle(k,body,(0,.4,4.6),[(pit(-25,35),.42,.4),(pit(-8,22),.3,.3),(pit(205,-28),.42,.4),(pit(190,-14),.28,.3)],BONE,'#8a7f6a')
foam(k,((1.0,-3.3,6.6,.32),(1.35,-3.0,6.2,.22),(1.05,-3.35,6.05,.18),(-1.3,1.2,9.3,.34),(-1.7,1.5,9.8,.22)),L)
k.nostuds((0,-3,8),1.7); k.glow(GL); zdone(k,spots=([L,D],.3))
