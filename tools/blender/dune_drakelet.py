import sys; sys.path.insert(0,__file__.rsplit("/",1)[0])
from helpers_z6 import *
k=zsetup('S047_Dune_Drakelet',pitch=.92)
B,D,DD,L,INK,GL,BONE,OB,ST,HOT='#ff7b2e','#c44a14','#6e2410','#ffc98a','#240d08','#5cf0ff','#fff1cf','#2b2036','#dcb981','#ffd84a'
# low stalking drake that broke out of a buried temple: ruin ring on the neck, column drum on the tail
P,Q=curve([(0,2.9,3.6,1.3),(0,1.5,4.0,1.85),(0,-.3,4.2,1.95),(0,-1.9,4.6,1.45),(0,-3.0,5.7,1.05),(0,-3.6,6.9,.95)],12); k.tube(P,Q,B,seg=13); body=Surf(k.parts[-1])
A,R2=curve([(0,2.8,3.6,1.3),(0,4.6,2.9,.85),(.9,6.2,2.2,.62),(2.3,7.0,2.6,.5),(3.3,6.7,3.9,.4)],11); k.tube(A,R2,B,seg=10)
for i in range(3,11): t=(P[i+1]-P[i-1]).normalized(); u=t.cross(Vector((1,0,0))); u=u if u.z<0 else -u; c=P[i]+u*Q[i]*.93; w=Q[i]*.62; k.tube([c+Vector((x*w,0,0))-u*(.42*x*x*Q[i]*.6) for x in (-1,-.5,0,.5,1)],[.1,.3,.34,.3,.1],L,seg=5,studs=False,smooth=False)
for i,l in ((1,1.2),(3,1.7),(5,2.1),(7,1.9)):
    t=(P[i+1]-P[i-1]).normalized(); u=t.cross(Vector((1,0,0))); u=u if u.z>0 else -u; b=P[i]+u*Q[i]*.8; k.crystal(b,b+u*l+Vector((0,l*.55,.2)),.5,OB,seg=4,neck=.4)
for i,l in ((2,1.0),(4,.9),(6,.8)): k.crystal(A[i]+Vector((0,0,R2[i]*.7)),A[i]+Vector((0,.5,R2[i]+l)),.32,OB,seg=4,neck=.4)
# tail club: broken column drum with obsidian through it
n=len(k.parts); hb.lathe(k,[(0,-.9),(1.15,-.9),(1.2,-.6),(.98,-.5),(.98,.55),(1.2,.65),(1.15,.95),(0,1.0)],ST,seg=12,smooth=False,studs=False)
for a in range(0,360,72): k.crystal((cos(rad(a))*.7,sin(rad(a))*.7,0),(cos(rad(a))*2.1,sin(rad(a))*2.1,.25),.36,OB,seg=4,neck=.5)
k.crystal((0,0,.8),(0,0,2.3),.4,OB,seg=4); k.group(n,T(*A[-1],ry=24,rx=8))
# ruin ring worn as a collar, lit runes
n=len(k.parts); hb.lathe(k,[(1.15,-.55),(1.85,-.5),(1.95,0),(1.85,.5),(1.15,.55)],ST,seg=10,loop=True,smooth=False,studs=False); rg=Surf(k.parts[-1])
for a in (-90,-54,-126,-18,198): decal_=patch(k,rg,(0,0,0),(cos(rad(a)),sin(rad(a)),0),([(-.28,-.3),(.28,-.3),(0,.05),(.28,.32),(-.28,.32)],[(0,-.32),(.3,0),(0,.32),(-.3,0)])[abs(a)%4==2],GL,lift=.04)
k.cone((1.6,.8,.4),(2.5,1.0,1.1),.4,ST,seg=4,smooth=False); k.group(n,T(0,-2.95,5.75,rx=-24+58,ry=5))
# head: furnace jaws shut tight, heat leaking between the fangs, one eye
n=len(k.parts)
k.blob((3.2,2.8,3.1),B,e=.78,ev=.75,nu=20,nv=9,at=(0,.2,.85)); hd=Surf(k.parts[-1])
hb.lathe(k,[(0,-.4),(1.3,-.3),(1.22,.6),(1.0,1.6),(.86,2.4),(.55,2.9),(0,3.0)],B,seg=14,sy=.52,rot=(90,0,0),at=(0,-.8,-.02)); sn=Surf(k.parts[-1])
k.blob((2.15,3.3,.42),HOT,e=.7,nu=14,nv=4,at=(0,-1.85,-.62),studs=False)
k.blob((2.35,3.5,.85),D,e=.7,nu=16,nv=6,at=(0,-1.7,-1.12),studs=False)
for x,y in ((.0,-3.42),(.5,-3.35),(.86,-2.95),(1.08,-2.4),(1.17,-1.85),(1.2,-1.3)):
    for s in ((1,-1) if x else (1,)): 
        j=int(abs(y*10))%2; k.cone((s*x,y,-.3),(s*x*1.06,y-.12,-1.05-.35*j),.23,BONE,seg=4)
for x,y,l in ((.26,-3.45,.65),(.7,-3.2,.85),(1.02,-2.7,.6),(1.17,-2.1,.8),(1.22,-1.55,.6)): k.cone((x,y,-.98),(x*1.08,y-.14,-.98+l),.21,BONE,seg=4,mirror=True)
k.cone((.72,-3.0,-1.3),(1.0,-3.7,-2.3),.27,OB,seg=4,mirror=True); k.cone((.0,-3.1,-1.4),(0,-3.8,-2.5),.27,OB,seg=4)
k.cone((.45,-3.2,.15),(.8,-3.35,.8),.26,DD,seg=4,mirror=True)
E_=[(-1.15,.4),(-.6,-.35),(0,-.68),(.6,-.35),(1.15,.4),(.5,.36),(0,.24),(-.5,.36)]
blade(k,hd,0,1.32,E_,GL,INK,s=1.12,rim=1.24,mirror=False,slit=(.18,.8))
for s in (1,-1): k.tube([(0,-1.12,2.02),(s*.8,-1.0,2.32),(s*1.5,-.4,2.7),(s*2.2,.5,3.3),(s*2.0,1.4,4.4)],[.36,.4,.42,.3,.02],DD,seg=5,studs=False,smooth=False)
for x,y,z,l in ((1.45,.6,.9,2.4),(1.5,.6,.2,2.0),(1.3,.5,-.5,1.5)): k.crystal((x*.8,y,z),(x+l*.85,y+1.0,z+.35*l*(z+.1)),.34,OB,seg=4,neck=.4,mirror=True)          # cheek frill
# antennae: heat feelers, hooked
limb(k,[(1.45,-.7,.7,.2),(2.3,-1.5,1.0,.16),(2.9,-2.6,.6,.12),(2.8,-3.6,-.3,.02)],5,DD,seg=5,studs=False,mirror=True)
k.group(n,T(0,-4.0,7.5,rx=11,s=1.12))
# ragged sail wings, held high
w=[(0,-.4),(-.1,.7),(1.3,3.2),(1.1,5.2),(2.2,4.4),(2.9,4.9),(3.2,3.6),(4.3,3.6),(4.0,2.4),(4.9,1.7),(3.7,1.1),(3.6,.1),(2.3,.4),(1.2,-.7)]
for s in (1,-1):
    i=len(k.parts); k.slab([(s*x,z) for x,z in (w if s>0 else w[::-1])],.3,L,bevel=.06,only=('-y','+y'))
    k.tube([(0,0,-.1),(s*-.1,-.1,.8),(s*1.2,-.15,3.2),(s*1.15,-.1,5.5)],[.5,.45,.34,.03],D,seg=6,studs=False)
    for x,z in ((2.95,5.1),(4.45,3.75),(5.05,1.7)): k.tube([(s*1.2,-.1,3.1),(s*(1.2+(x-1.2)*.55),-.2,3.1+(z-3.1)*.5+.25),(s*x,-.1,z)],[.26,.2,.02],D,seg=5,studs=False)
    k.cone((s*1.15,-.1,3.0),(s*.5,-.9,3.9),.3,OB,seg=4)
    k.group(i,T(s*1.2,.6,5.3,rx=-14,ry=s*14,rz=s*30))
# prowling legs
for hx,hy,hz,kx,ky,kz,fx,fy,r in ((1.3,-1.2,4.3,2.9,-1.2,3.6,2.8,-2.9,.9),(1.3,2.0,3.9,3.0,1.2,3.6,3.1,2.0,1.05)):
    limb(k,[(hx,hy,hz,r*1.15),(kx,ky,kz,r),(kx+.1,ky+(.9 if hy<0 else 1.6),1.9,r*.6),(fx,fy,.55,r*.62)],7,B,seg=9,mirror=True); k.crystal((kx+.2,ky+.2,kz+.3),(kx+1.0,ky+.9,kz+1.5),.36,OB,seg=4,neck=.4,mirror=True)
    k.blob((1.6,1.5,.8),D,e=.65,nu=9,nv=4,at=(fx,fy-.2,.4),studs=False,mirror=True)
    for u in (-.5,0,.5): k.cone((fx+u,fy-.75,.5),(fx+u*1.6,fy-1.75,.03),.25,OB,mid=(fx+u*1.3,fy-1.3,.5),seg=4,mirror=True)
k.nostuds((0,-6.0,7.3),2.6); k.glow(GL,HOT); zdone(k,spots=([L,D],.3))
