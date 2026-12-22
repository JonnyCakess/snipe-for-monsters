import sys; sys.path.insert(0,__file__.rsplit("/",1)[0])
from helpers_z6 import *
k=zsetup('S046_Mirage_Moth',pitch=.74)
B,D,DD,L,INK,GL,BONE,HOT,OB='#b58cff','#7a4fd0','#3b2170','#e9d8ff','#150a2a','#e6ff3a','#fff1cf','#ff9d3a','#2a2140'
# the wings are the mirage: spread out they show the face of something far bigger
UP=[(.2,-.5),(1.2,1.6),(2.6,3.5),(4.6,5.0),(7.0,5.7),(6.5,4.5),(7.1,3.7),(6.3,3.0),(6.6,1.9),(5.6,1.3),(5.5,.2),(3.6,-.6),(1.6,-.9)]
LO=[(.2,-.3),(1.7,.0),(3.7,.0),(5.5,.1),(5.9,-1.1),(5.2,-1.5),(5.3,-2.7),(4.3,-2.7),(4.0,-3.8),(3.0,-3.3),(2.2,-3.6),(1.2,-2.4),(.3,-1.6)]
for s in (1,-1):
    f=lambda P,sx=1,ox=0,oz=0:[(s*(x*sx+ox),z*sx+oz) for x,z in (P if s>0 else P[::-1])]
    i=len(k.parts)
    k.slab(f(UP),.42,B,bevel=.1,only=('-y','+y')); k.slab(f(LO),.36,D,bevel=.08,at=(0,.3,0),only=('-y','+y'))
    k.slab(f([(3.0,3.9),(4.6,5.0),(7.0,5.7),(6.5,4.5),(5.2,4.3),(3.9,3.4)]),.1,DD,bevel=0,at=(0,-.25,0),studs=False)
    k.slab(f([(1.2,.1),(2.1,2.55),(3.6,3.35),(5.9,3.55),(5.4,2.6),(5.7,1.7),(4.5,.75),(2.8,-.2)]),.1,INK,bevel=0,at=(0,-.26,0),studs=False)       # great false eye
    k.slab(f([(1.95,.8),(2.7,2.0),(4.0,2.6),(5.2,2.75),(4.7,1.7),(3.4,.8)]),.1,HOT,bevel=0,at=(0,-.34,0),studs=False)
    k.slab(f([(2.3,1.0),(2.9,1.75),(4.0,2.2),(4.6,2.25),(4.2,1.6),(3.3,1.0)]),.1,GL,bevel=0,at=(0,-.41,0),studs=False)
    k.slab(f([(3.35,.75),(3.12,1.55),(3.4,2.5),(3.68,1.6)]),.1,INK,bevel=0,at=(0,-.48,0),studs=False)
    k.slab(f([(.6,-.3),(2.2,-.55),(4.9,-.35),(4.6,-1.3),(3.6,-2.35),(2.0,-2.45),(.8,-1.7)]),.1,INK,bevel=0,at=(0,.07,0),studs=False)             # false maw
    for x,z,l in ((1.4,-.42,-.95),(2.1,-.5,-.7),(2.8,-.52,-1.2),(3.5,-.45,-.75),(4.2,-.38,-.95)): k.slab(f([(x-.33,z),(x+.33,z),(x+.05,z+l)] if l>0 else [(x-.33,z),(x+.05,z+l),(x+.33,z)]),.12,BONE,bevel=0,at=(0,-.02,0),studs=False)
    for x,z,l in ((1.75,-2.3,.85),(2.45,-2.4,.7),(3.15,-2.35,1.0),(3.8,-2.05,.7)): k.slab(f([(x-.3,z),(x+.3,z),(x,z+l)]),.12,BONE,bevel=0,at=(0,-.05,0),studs=False)
    for P in (((.3,-.2),(1.4,2.0),(2.8,3.8),(4.7,5.2),(7.1,5.85)),): k.tube([(s*x,-.05,z) for x,z in P],[.42,.4,.34,.27,.03],DD,seg=6,studs=False)      # leading edge, hooked
    k.cone((s*2.7,-.1,3.6),(s*2.2,-.5,5.0),.3,OB,seg=5)
    k.group(i,T(s*.55,1.0,6.6,rx=-8,ry=0,rz=s*-20))
# lean furred body, tail curled under with a sting aimed at you
k.blob((2.5,2.9,2.6),D,e=.85,ev=.85,nu=16,nv=8,at=(0,.2,6.5)); th=Surf(k.parts[-1])
P,Q=curve([(0,1.0,5.8,1.05),(0,1.9,4.5,1.15),(0,1.9,3.0,1.0),(0,.7,1.9,.75),(0,-.9,1.7,.5),(0,-2.0,2.3,.38)],11); k.tube(P,Q,B,seg=11)
for i in (2,4,6,8,10): t=(P[i+1]-P[i-1]).normalized(); k.tube([P[i]-t*.16,P[i]+t*.16],[Q[i]+.1]*2,DD,seg=11,studs=False)
k.crystal(P[-1]-Vector((0,-.2,.1)),P[-1]+Vector((0,-1.5,1.5)),.5,OB,seg=5,neck=.35); k.cone((.2,-2.0,2.4),(1.0,-2.6,3.0),.2,OB,seg=4,mirror=True)
R_=[]
for i in range(13): a=rad(200+320*i/13); R_.append((cos(a)*1.15,.0+sin(a)*1.1,7.35-.25*abs(sin(a))))
tufts(k,R_,(0,0,0),[1.5,1.05,1.75,1.2],.48,[L,L,B],seg=4)
# head: one tall eye
n=len(k.parts)
k.blob((2.5,2.2,2.4),D,e=.88,ev=.85,nu=20,nv=9,studs=False); hd=Surf(k.parts[-1])
E_=[(-1.0,.25),(-.45,-.38),(0,-.62),(.45,-.38),(1.0,.25),(.45,.42),(0,.36),(-.45,.42)]
blade(k,hd,0,.2,E_,GL,INK,s=.92,rim=1.3,mirror=False,slit=(.17,.8))
lid=[hd.at(x,z) for x,z in ((-1.08,.95),(-.55,.78),(0,.62),(.55,.78),(1.08,.95))]; k.tube([p+q*.14 for p,q in lid],[.12,.3,.36,.3,.12],DD,seg=5,studs=False,smooth=False)
for s in (1,-1):                                                                                         # comb antennae like antlers
    A=[Vector(p) for p in ((s*.5,-.2,1.0),(s*1.0,-.7,2.1),(s*1.9,-1.1,2.9),(s*3.0,-1.3,3.1))]; k.tube(A,[.22,.18,.14,.02],OB,seg=5,studs=False)
    for a,l in ((.75,.8),(1.3,1.05),(1.8,1.05),(2.3,.8)): i=int(a); p=A[i].lerp(A[i+1],a-i); k.cone(tuple(p),tuple(p+Vector((-s*.12,-.1,l))),.12,OB,seg=4); k.cone(tuple(p),tuple(p+Vector((s*.55,-.1,-.75*l))),.12,OB,seg=4)
# harpoon tongue between two sickle palps
k.tube([(0,-.8,-.62),(0,-1.7,-.75),(0,-2.5,-1.3),(0,-2.8,-2.2)],[.34,.27,.2,.2],DD,seg=6,studs=False); k.crystal((0,-2.75,-2.0),(0,-2.95,-3.6),.32,BONE,seg=4,neck=.3)
for s in (1,-1): k.cone((s*.1,-2.85,-2.5),(s*.62,-2.75,-1.95),.15,BONE,seg=4); k.tube([(s*.6,-.8,-.6),(s*1.2,-1.35,-.95),(s*1.05,-1.75,-1.7),(s*.45,-1.85,-2.3)],[.3,.32,.24,.015],BONE,seg=5,studs=False)
k.group(n,T(0,-1.5,7.6,rx=8,s=1.12))
# four thin legs with sickle feet, two raised
for x,y,kx,ky,kz,fx,fy,fz in ((.9,-.4,2.6,-1.6,4.9,3.0,-2.6,.35),(.9,.9,3.0,2.0,5.0,3.5,2.6,.35)):
    limb(k,[(x,y,5.9,.42),(kx,ky,kz,.36),(kx+.35,ky-.1,2.6,.26),(fx,fy,fz,.22)],6,DD,seg=6,studs=False,mirror=True); k.cone((kx,ky,kz-.1),(kx+.8,ky+.4,kz+.8),.22,OB,seg=4,mirror=True)
    for u in (-40,0,40): a=rad(-70+u); k.cone((fx,fy,fz),(fx+cos(a)*1.1,fy+sin(a)*1.1,.03),.17,OB,seg=4,mirror=True)
k.nostuds((0,-2.5,7.6),1.9); k.glow(GL,HOT); zdone(k,spots=([L],.22))
