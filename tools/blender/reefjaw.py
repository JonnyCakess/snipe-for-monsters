import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z8 import *
k=zsetup('S060_Reefjaw',pitch=.84)
B,D,DD,L,INK,GL,BONE,CO,CT='#2fb39a','#176b66','#0e3a40','#c9f2df','#071b22','#ff4a2a','#f8f4e2','#ff7f6a','#ffe3c4'
# reef shark that came ashore on four stub legs: all gape, rows of saw teeth, the reef growing on its back
limb(k,[(0,-.6,4.5,2.35),(0,1.2,4.4,2.45),(0,2.9,3.9,1.7),(.2,4.3,3.7,1.0),(.6,5.4,4.1,.62),(.8,6.0,4.6,.45)],10,B,seg=16); body=Surf(k.parts[-1]); O=(0,1.0,4.3)
# upper head: flat pointed nose far over the mouth
n=len(k.parts)
hb.lathe(k,[(0,-1.6),(2.3,-1.4),(2.4,0),(2.1,1.5),(1.45,2.9),(.7,4.2),(0,4.8)],B,seg=18,sy=.6,rot=(90,0,0)); hd=Surf(k.parts[-1])
for x,y,z in ((.62,-3.6,-1.05),): k.blob((.34,.5,.22),INK,e=1,nu=8,nv=4,at=(x,y,z),rot=(0,20,30),studs=False,mirror=True)
hb.lathe(k,[(0,-1.4),(2.25,-1.2),(2.4,0),(2.08,1.5),(1.42,2.9),(.66,4.15),(0,4.6)],L,seg=16,sy=.36,rot=(90,0,0),at=(0,0,-.72),studs=False)
k.blob((4.2,4.2,1.0),INK,e=.8,nu=16,nv=5,at=(0,-.75,-1.35),studs=False)                                        # palate
def arc(rx,ry,z,a0,a1,n): return [(Vector((rx*sin(rad(a)),-ry*cos(rad(a)),z)),Vector((sin(rad(a))*.6,-cos(rad(a)),0))) for a in [a0+(a1-a0)*i/(n-1) for i in range(n)]]
k.tube([p for p,_ in arc(2.15,2.75,-1.25,-100,100,13)],[.12]+[.3]*11+[.12],DD,seg=6,studs=False)
R1=[]; Rnd=random.Random(5)
for i,(p,m) in enumerate(arc(2.15,2.8,-1.4,-84,84,11)): l=(1.45,1.0,1.3)[i%3]*(1.15 if abs(i-5)<3 else .85); R1.append((p,p+m*.22+Vector((0,0,-l)),.38,m))
for i,(p,m) in enumerate(arc(1.65,2.1,-1.5,-66,66,8)): R1.append((p,p+Vector((0,0,-.85)),.32,m))
sharkteeth(k,R1,BONE)
E_=[(-.75,-.2),(0,-.4),(.75,-.1),(.95,.42),(.2,.34),(-.45,.1)]
for s in (1,-1): pass
k.eye((1.75,-1.7,.55),(1.35,.8),GL,INK,yaw=38,tilt=-32,slit=.15,pit=16,rim=1.3)
k.slab([(-1.3,-.1),(-.4,-.18),(.7,.05),(1.7,.75),(.7,.72),(-.4,.42),(-1.2,.25)],.7,D,bevel=.12,at=(1.65,-1.8,.98),rot=(-10,-14,38),studs=False,mirror=True)
wrapd=[(.95,-.9,1),(1.6,-.3,.6),(1.9,.3,.25)]
k.group(n,T(0,-1.5,6.45,rx=-27))
# lower jaw: hangs open like a trapdoor
n=len(k.parts)
hb.lathe(k,[(0,-1.2),(2.1,-1.0),(2.3,.4),(2.05,1.7),(1.4,2.7),(.6,3.15),(0,3.2)],L,seg=16,sy=.38,rot=(90,0,0)); jw=Surf(k.parts[-1])
k.blob((3.7,4.3,.7),INK,e=.8,nu=14,nv=4,at=(0,-.6,.72),studs=False); k.tube([(0,.6,1.0),(0,-.8,1.15),(0,-1.9,1.0)],[.8,.8,.3],'#8f3a5a',seg=8,studs=False)
R2=[]
for i,(p,m) in enumerate(arc(2.0,2.65,.45,-80,80,10)): l=(.95,1.4,.8)[i%3]; R2.append((p,p+m*.3+Vector((0,0,l+.2)),.36,m))
for i,(p,m) in enumerate(arc(1.55,2.05,.75,-62,62,7)): R2.append((p,p+Vector((0,0,.8)),.3,m))
sharkteeth(k,R2,BONE)
k.group(n,T(0,-1.25,3.15,rx=27))
k.blob((3.9,2.6,3.4),INK,e=.8,nu=12,nv=6,at=(0,-1.4,4.7),studs=False)                                          # throat
for s in (1,-1): k.tube([(s*2.0,-.9,5.7),(s*2.3,-1.3,4.5),(s*2.0,-1.1,3.2)],[.5,.42,.5],D,seg=7,studs=False)   # stretched mouth corners
# gill slashes and tiger stripes
for y in (.3,.95,1.6): wrap(k,body,(0,y,4.4),[(1,-.12,e) for e in (.42,.1,-.25,-.5)],INK,r=.13,lift=.1,seg=5,mirror=True)
for y in (2.6,3.4,4.1): wrap(k,body,(0.05*y if y>3.5 else 0,y,3.95),[(cos(rad(a)),.12*(1 if a%40 else -1),sin(rad(a))) for a in (0,35,70,110,145,180)],D,r=.19,lift=.1,seg=5)
# coral reef for a dorsal fin: two horns and a razor fan
fin=[(-.6,-.3),(.2,1.9),(1.7,3.4),(1.5,2.4),(1.95,1.9),(1.6,1.3),(2.0,.7),(1.8,-.3)]
k.slab([(x*1.25,z*1.3) for x,z in fin],.5,D,bevel=.1,at=(0,.4,6.4),rot=(-6,0,90),studs=True)
coral(k,(1.0,-.1,6.4),(.75,-.1,1),1.25,.44,CO,CT,depth=2,seed=3,flat=(0,1,0),spread=34); coral(k,(-1.0,-.1,6.4),(-.75,-.1,1),1.4,.44,CO,CT,depth=2,seed=6,flat=(0,1,0),spread=36)
for a,e,l in ((60,40,.95),(118,44,1.1),(90,30,.8),(35,30,.7),(150,28,.7)): p,m=body.out((0,1.4,4.4),pit(a,e)); k.crystal(tuple(p-m*.2),tuple(p+m*l),.34,CO,seg=5)
barnacle(k,body,O,[(pit(12,30),.45,.45),(pit(28,8),.36,.4),(pit(170,18),.48,.45)],CT,'#a06a58')
# tail: sickle
k.slab([(-.5,-.35),(.5,-1.1),(1.5,-2.3),(1.35,-1.0),(1.5,.2),(2.2,1.6),(3.3,3.4),(1.7,2.6),(.4,1.3),(-.5,.45)],.34,D,bevel=.08,at=(.75,5.8,4.5),rot=(0,0,78),studs=False)
# side fins like cleavers
k.slab([(0,-.4),(1.2,-.6),(2.7,-1.7),(2.2,-.5),(1.5,.35),(.5,.7),(0,.6)],.34,D,bevel=.08,at=(1.9,1.6,3.9),rot=(-70,14,24),studs=False,mirror=True)
# legs
for x,y,s in ((2.1,-.3,1),(1.7,3.0,.85)):
    limb(k,[(x*.7,y+.1,3.7,1.15*s),(x*1.15,y,2.5,1.0*s),(x*1.2,y-.1,1.1,.72*s)],5,B,seg=10,mirror=True)
    clawfoot(k,(x*1.22,y-.4,.5),(1.9*s,2.2*s,1.0),D,DD,l=.75,r=.26,yaw=14,nu=12,nv=5)
k.nostuds((0,-3.6,4.6),2.1); k.glow(GL); zdone(k,spots=([L,D],.25))
