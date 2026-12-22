import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z9 import *
k=zsetup('S065_Glowgulp',pitch=.93)
B,D,DD,L,INK,GL,BONE,LT='#3fe0ff','#1a7fc4','#123a78','#b4f6ff','#06102a','#ff9a1f','#eafcf4','#fff25a'
# gulper eel: nothing but a mouth. A flat skull hinged on a pouch as big as the rest of it; its own tail hangs over its head as the bait
def rim(a):                                                     # -90 = front lip, low; +90 = hinge at the nape, high
    c,s=cos(rad(a)),sin(rad(a)); f=(1-s)/2; return Vector((c*(3.0+.1*f),-1.5+s*(2.5 if s>0 else 3.9),6.4-2.7*f**1.25))
BT=Vector((0,-1.2,.75))
def sack(a,v):
    r=rim(a); w=(1-v**2.3)**.62; return Vector((BT.x+(r.x-BT.x)*w*(1+.12*sin(pi*v)),BT.y+(r.y-BT.y)*w*(1+.10*sin(pi*v)),r.z+(BT.z-r.z)*v))
bowl(k,sack,18,6,.3,B,INK); pouch=Surf(k.parts[-1])
k.tube([rim(20*i) for i in range(19)],[.27]*19,D,seg=5,studs=False)
for a in (-170,-140,-115,-90,-65,-40,-10):                                    # rib rays stretch the skin, inside and out
    p=[sack(a,v) for v in (.0,.2,.45,.7,.93)]; o=[(q-Vector((0,-1.2,q.z))).normalized() for q in p]
    k.tube([q+m*.16 for q,m in zip(p,o)],[.2,.22,.2,.17,.05],DD,seg=4,studs=False)
# last meal still glows down there
k.blob((2.3,2.3,2.3),LT,e=1,nu=9,nv=4,at=(.2,-2.2,3.6),studs=False)
for a in range(-90,270,72): c,q=cos(rad(a)),sin(rad(a)); k.tube([(.2+c*.9,-2.2+q*.9,1.9),(.2+c*1.3,-2.2+q*1.3,3.6),(.2+c*.8,-2.2+q*.8,4.9)],[.2,.22,.02],D,seg=4,studs=False)
# needles on the lower lip
for a,l in ((-90,1.5),(-70,.85),(-110,1.0),(-50,1.4),(-130,1.7),(-28,.8),(-152,.85),(-5,1.1),(185,1.15)):
    p=rim(a); needle(k,p,p+Vector((cos(rad(a))*.25,sin(rad(a))*.35,l)),.17,BONE,bow=(cos(rad(a))*.18,sin(rad(a))*.2,0))
# skull: flat shovel with the eyes right at the tip
n=len(k.parts)
k.blob((5.0,5.6,1.7),B,e=.8,ev=.75,nu=18,nv=7,at=(0,-2.1,0),taper=.8); sk=Surf(k.parts[-1])
k.blob((4.3,4.9,.5),INK,e=.8,nu=14,nv=3,at=(0,-2.15,-.72),studs=False)
for x,y,l in ((.35,-4.6,1.3),(1.05,-4.35,.8),(1.6,-3.8,1.6),(2.0,-3.0,.8),(2.15,-2.2,1.2),(2.1,-1.4,.7)): needle(k,(x,y,-.55),(x*1.05,y-.15,-.65-l),.18,BONE,bow=(x*.05,-.2,0),mirror=True)
blade(k,sk,1.2,.1,[(-.95,-.36),(-.2,-.5),(.6,-.2),(.95,.42),(.25,.42),(-.5,.1)],GL,INK,s=1,rim=1.32,slit=(.17,.8),sx=.05,bulge=.1)
k.tube([(-.0,-4.75,.1),(0,-4.2,.95),(0,-2.6,1.05),(0,-.6,1.0),(0,.8,.6)],[.05,.24,.3,.28,.2],DD,seg=6,studs=False)     # keel
for a,l,r in ((8,2.3,.3),(30,2.0,.32),(56,1.5,.3)):              # three quills fan out over each eye
    k.crystal((.35,-4.35,.75),(.35+cos(rad(a))*l*1.25,-4.45+.75*(l-1.2),.8+sin(rad(a))*l*.95),r,DD,seg=4,neck=.5,mirror=True)
for y,l in ((-2.9,1.0),(-1.8,1.35),(-.7,1.1)): k.crystal((0,y,.7),(0,y+.65,.95+l),.32,D,seg=4)
for x,y in ((1.0,-2.2),(1.55,-1.3),(.95,-.4)): p,m=sk.out((0,y,0),(x*.75,0,.8)); lamp(k,p,m,.24,LT,INK,mirror=True)
k.group(n,T(0,.35,6.75,rx=-9))
# eel body: from the nape down, along the ground, up and over
P=[(0,1.2,6.5,1.3),(0,2.6,5.2,1.7),(0,3.0,3.3,1.75),(.2,3.9,1.9,1.5),(1.2,5.7,1.9,1.15),(2.4,6.6,4.2,.9),(2.7,6.0,7.6,.72),(2.4,4.0,10.4,.52),(1.6,1.2,11.8,.38),(.7,-1.6,11.7,.28),(.4,-2.9,11.0,.22)]
p,r=curve(P,18); k.tube(p,r,B,seg=9); eel=Surf(k.parts[-1])
for i in (5,8,11,14): k.tube([p[i]-(p[i+1]-p[i])*.25,p[i],p[i]+(p[i+1]-p[i])*.25],[r[i]*1.03,r[i]*1.09,r[i]*.99],D,seg=9,studs=False)
for i in range(5,15,2):
    t=(p[i+1]-p[i-1]).normalized(); s=Vector((1,0,0)); u=s.cross(t).normalized(); u=u if u.dot(p[i]-Vector((0,2.0,5.5)))>0 else -u
    k.crystal(p[i]+u*r[i]*.7,p[i]+u*(r[i]+.95-.03*i)-t*.0+t*.4,.3,DD,seg=4)
e=p[-1]; k.blob((1.6,1.6,1.9),LT,e=1,nu=8,nv=5,at=e+Vector((0,-.1,-.6)),studs=False)                                         # bait
for a in range(0,360,90): c,s=cos(rad(a)),sin(rad(a)); k.tube([e+Vector((c*.1,s*.1-.05,.2)),e+Vector((c*.92,s*.92-.1,-.4)),e+Vector((c*.6,s*.6-.1,-1.95))],[.2,.17,.02],DD,seg=4,studs=False)
for i in (4,6,9): 
    t=(p[i+1]-p[i-1]).normalized(); q,m=eel.out(p[i],Vector((1,0,0))-t*t.x); lamp(k,q,m,.26,LT,INK); q,m=eel.out(p[i],Vector((-1,0,0))+t*t.x); lamp(k,q,m,.26,LT,INK)
# gill frills and four clawed fin-legs
c=Vector((1.5,1.6,5.6)); fan(k,c,[c+Vector(v) for v in ((1.4,.4,1.9),(2.2,.6,1.0),(2.4,.7,-.1),(1.9,.6,-1.1))],D,DD,r=.2,mirror=True)
for A,(X,Y),a0 in (([(2.3,.3,3.0,.85),(3.7,-.1,3.1,.7),(3.95,-1.0,1.4,.45)],(4.0,-1.35),-88),([(1.0,3.0,2.6,1.0),(2.7,3.5,2.8,.75),(3.2,3.7,1.3,.45)],(3.3,3.5),-60)):
    limb(k,A+[(X,Y,.4,.42)],5,B,seg=7,mirror=True); c=(X,Y,.5); fan(k,c,[(X+cos(rad(a0+u))*1.8,Y+sin(rad(a0+u))*1.8,.05) for u in (-46,0,46)],D,INK,r=.24,notch=.7,mirror=True)
k.nostuds((0,-4.6,7.4),1.9); k.glow(GL,LT); zdone(k,spots=([L,D],.3))
