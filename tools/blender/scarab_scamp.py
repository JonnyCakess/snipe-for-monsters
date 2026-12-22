import sys; sys.path.insert(0,__file__.rsplit("/",1)[0])
from helpers_z6 import *
k=zsetup('S045_Scarab_Scamp',pitch=.83)
B,D,DD,L,INK,GL,GO,ST,OB='#3fa9a0','#1f6f72','#0f3a42','#7fe0cf','#06191e','#ffd21f','#e8b23a','#d8b27a','#241f33'
# scarab brute reared up, about to hurl a carved ruin stone
hb.lathe(k,[(0,1.6),(.9,1.7),(1.7,2.4),(2.05,3.4),(1.9,4.4),(1.3,5.1),(0,5.3)],D,seg=18,sy=.85,at=(0,.4,0),studs=False); bd=Surf(k.parts[-1])
for z,w in ((2.35,1.15),(3.05,1.5),(3.75,1.6),(4.4,1.4)): P=[bd.at(x,z-.12*(1-(x/w)**2)) for x in [w*t for t in (-1,-.5,0,.5,1)]]; k.tube([p+q*.03 for p,q in P],[.1,.27,.32,.27,.1],GO,seg=5,studs=False,smooth=False)
k.blob((4.3,3.0,2.6),B,e=.7,ev=.75,nu=20,nv=9,at=(0,.2,5.75),rot=(14,0,0))
# split wing cases, flared like a cloak, with torn inner wings
for s in (1,-1):
    i=len(k.parts); k.blob((2.9,1.5,5.4),B,e=.8,ev=.75,nu=16,nv=9,at=(0,0,-2.3)); q=Surf(k.parts[-1])
    wrap(k,q,(0,0,-2.3),[(s*.9*cos(rad(t)),-.05,2.2*sin(rad(t))) for t in (80,45,10,-25,-60,-85)],GO,r=.2,lift=.2,seg=5)
    k.crystal((s*.5,0,-4.6),(s*.9,.1,-5.8),.4,OB,seg=4)
    k.group(i,T(s*1.35,1.75,6.2,rx=-16,ry=s*-20,rz=s*-18))
    leaf(k,[(s*.8,1.9,5.6),(s*3.1,2.5,5.0),(s*5.4,3.0,3.0)],2.0,'#e9a94a',side=(-.3*s,.1,1),nv=4,nu=2,cup=.12,studs=False)
# head
n=len(k.parts)
k.blob((2.9,2.3,2.0),D,e=.75,ev=.75,nu=18,nv=8); hd=Surf(k.parts[-1])
SP=[(-1.75,-.1),(-2.35,.75),(-1.75,.75),(-1.7,1.6),(-1.05,1.15),(-.62,2.05),(0,1.4),(.62,2.05),(1.05,1.15),(1.7,1.6),(1.75,.75),(2.35,.75),(1.75,-.1),(.8,-.3),(0,-.55),(-.8,-.3)]
k.slab(SP,.5,GO,bevel=.08,at=(0,-.95,.85),rot=(-28,0,0),studs=False)
k.tube([(0,-1.2,1.3),(0,-1.95,2.2),(0,-2.0,3.1),(0,-1.6,4.1)],[.62,.48,.38,.03],DD,seg=7,studs=False)                                  # horn
for x,z in ((.0,2.6),): k.cone((0,-1.95,2.4),(0,-2.9,3.1),.3,DD,seg=5)
E_=[(-.75,-.3),(-.05,-.42),(.6,-.1),(.95,.42),(.2,.28),(-.45,.05)]
blade(k,hd,.88,.12,E_,GL,INK,s=.92,slit=(.13,.55)); blade(k,hd,0,.42,[(0,-.38),(.24,0),(0,.38),(-.24,0)],GL,INK,s=.95,rim=1.5,mirror=False,slit=(.09,.42))
# scissor jaws crossing over a lit throat
decal(k,hd,[(-1.05,-.3),(0,-.42),(1.05,-.3),(.9,-.72),(.4,-.9),(-.4,-.9),(-.9,-.72)],INK,lift=.06); decal(k,hd,oval(0,-.68,.9,.26,8),'#ff7a1f',lift=.14)
teeth(k,hd,[(-.75,-.33),(-.38,-.38),(0,-.4),(.38,-.38),(.75,-.33)],[.42,.6,.42],'#fff3d0',r=.16,out=.2,seg=4)
for s in (1,-1):
    f=.0 if s>0 else .22; k.tube([(s*1.05,-.5,-.45),(s*2.0,-1.3,-.7),(s*2.05,-2.2-f,-1.6),(s*1.0,-2.7-f,-2.35),(s*-.55,-2.65-f,-2.45)],[.4,.5,.44,.32,.015],DD,seg=6,studs=False,smooth=False)
    for a,b in (((1.8,-1.95-f,-1.5),(.95,-2.1-f,-1.05)),((1.3,-2.5-f,-2.05),(.65,-2.45-f,-1.35)),((.55,-2.65-f,-2.3),(.2,-2.6-f,-1.7))): k.cone((s*a[0],a[1],a[2]),(s*b[0],b[1],b[2]),.2,'#fff3d0',seg=4)
k.group(n,T(0,-1.45,6.45,rx=4,s=1.18))
# the ruin stone, chipped, with a lit sun sign
n=len(k.parts); hb.rock(k,(5.0,4.6,4.5),ST,(0,0,0),e=.82,seed=8,j=.045,nu=12,nv=7); rk=Surf(k.parts[-1]); g=dict(studs=False)
for a in (-90,): patch(k,rk,(0,0,0),(0,-1,.12),oval(0,0,1.6,1.6,12),'#6b4a26',lift=.06,rings=2); patch(k,rk,(0,0,0),(0,-1,.12),oval(0,0,1.0,1.0,10),GL,lift=.15,rings=2); patch(k,rk,(0,0,0),(0,-1,.12),oval(0,0,.22,.85,6),INK,lift=.24)
for i in range(8): a=rad(45*i+22); p,q=rk.at(cos(a)*1.25,sin(a)*1.25+.28); p2,q2=rk.at(cos(a)*1.65,sin(a)*1.6+.28); k.tube([p+q*.02,p2+q2*.02],[.13,.1],'#6b4a26',seg=4,**g)
for L_ in (((20,60),(5,30),(20,5),(8,-25)),((95,50),(120,25),(100,0),(130,-20)),((200,40),(215,15),(195,-5))): wrap(k,rk,(0,0,0),[pit(*q) for q in L_],'#6b4a26',r=.13,lift=.1,seg=4)
k.group(n,T(.35,.1,12.2,rx=8,ry=9,rz=-6))
# six limbs: two hold the stone, two threaten, two stand
for s,e in ((1,0),(-1,.35)):
    limb(k,[(s*1.8,.1,6.3,.68),(s*3.3,.2,7.1+e,.55),(s*3.75,-.1,8.9,.45),(s*2.75+.3,-.2,10.6,.42)],7,B,seg=8)
    for j in range(3): y=-.9+.75*j; k.tube([(s*2.75+.3,-.15,10.3),(s*2.75+.35,y*1.1-.2,10.9),(s*2.25+.35,y*1.3-.2,12.0)],[.34,.27,.02],OB,seg=4,studs=False,smooth=False)
    k.cone((s*3.5,.2,7.4),(s*4.6,.5,7.4),.3,DD,seg=4)
limb(k,[(1.6,-.2,4.7,.5),(2.9,-.7,4.0,.42),(3.4,-1.9,4.0,.36),(2.9,-2.8,4.5,.34)],5,D,seg=6,studs=False,mirror=True)
for u in (-.4,.1,.6): k.tube([(2.9+u*.3,-2.7,4.5),(2.75+u,-3.5,4.75-.3*u),(2.45+u*.9,-3.95,4.0-.3*u)],[.24,.2,.015],OB,seg=4,studs=False,smooth=False,mirror=True)
limb(k,[(1.0,.5,2.6,.95),(2.0,-.2,2.7,.85),(1.95,.5,1.4,.5),(2.0,.1,.5,.5)],7,B,seg=9,mirror=True)
for u in (-.5,0,.5): k.tube([(2.0+u*.6,-.1,.5),(2.0+u*1.7,-1.0,.6),(2.0+u*2.1,-1.9,.03)],[.36,.3,.015],OB,seg=4,studs=False,smooth=False,mirror=True)
k.cone((2.0,.4,.7),(2.1,1.5,.05),.3,OB,seg=5,mirror=True); k.cone((2.4,-.3,2.9),(3.4,-.9,3.5),.3,DD,seg=4,mirror=True)
k.tube([(0,1.0,2.4),(0,2.4,1.5),(0,3.6,1.6),(0,4.3,2.5)],[.8,.55,.35,.02],DD,seg=7,studs=False)
k.nostuds((0,-3.2,6.4),1.6); k.nostuds((.3,-2.1,11.9),1.1); k.glow(GL); zdone(k,spots=([L],.3,lambda c,src:src!=ST))
