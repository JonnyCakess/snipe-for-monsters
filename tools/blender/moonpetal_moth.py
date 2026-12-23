import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z14 import *
# four crescent wings close into a full moon behind it; it stands on the points of the lower two. Lacquered mask, bottom half broken away
k=zsetup('S110_Moonpetal_Moth',pitch=1.0)
B,D,DD,L,NV,INK,GL,MO,MD,MASK,GO='#c9a6ff','#8a5fd6','#4a2f86','#e9dcff','#241640','#120a1c','#ff3b2e','#fff3b0','#e8c85a','#fbf3ea','#d9a03a'
MC=(0,8.3)
def cres(s,c,r0,c2,r1,a0,a1,y,th,col,n=10,jag=0,**kw):
    o=arcs(c,r0,r1,a0,a1,c2,n,jag); o=[(s*x,z) for x,z in o]; k.slab(o if s>0 else o[::-1],th,col,bevel=0,at=(0,y,0),**kw)
for s in (1,-1):
    M=lambda c,r,w,a0,a1,y,th,col,n=12,sx=1.12,jag=0,**kw: k.slab(moon(c,r,w,a0,a1,sx,n,jag,s),th,col,bevel=0,at=(0,y,0),**kw)
    M((.3,8.7),6.8,2.9,-42,86,2.13,.88,B,14,jag=.05)
    M((.3,8.7),5.4,1.5,-26,72,1.62,.16,DD,10,studs=False); M((.3,8.7),5.15,.95,-17,63,1.48,.14,MO,9,studs=False)
    for a in (-12,10,32,54): c,z=.3+1.12*6.6*cos(rad(a)),8.7+6.6*sin(rad(a)); d=Vector((cos(rad(a)),0,sin(rad(a)))); k.cone(tuple(Vector((s*c,1.9,z))-Vector((s*d.x,0,d.z))*.4),(s*(c+d.x*1.0-.4*d.z),1.9,z+d.z*1.0+.6),.42,DD,seg=4,smooth=False)
    # lower pair: scythes with the points in the ground
    M((.2,6.2),5.7,2.3,-80,12,2.64,.88,D,10,sx=1.0,jag=.05); M((.2,6.2),4.6,.85,-58,-8,2.13,.14,MO,7,sx=1.0,studs=False)
    q=(s*(.2+5.2*cos(rad(-66))),2.4,6.2+5.2*sin(rad(-66))); k.tube([(q[0]+s*.5,2.4,q[2]+.45),(q[0]-s*.2,2.2,q[2]-.15),(q[0]-s*.5,1.7,-.1)],[.42,.34,.02],INK,seg=4,studs=False,smooth=False)
    limb(k,[(s*.9,1.1,7.6,.75),(s*2.6,1.7,7.2,.5),(s*4.4,1.8,6.6,.25)],4,NV,seg=6,studs=False,smooth=False); limb(k,[(s*.8,1.2,6.8,.7),(s*2.2,2.1,5.4,.45),(s*3.4,2.3,4.2,.2)],4,NV,seg=6,studs=False,smooth=False)
# body: fur collar, striped abdomen curling forward to a hooked sting
k.blob((3.5,3.2,3.6),B,e=.8,ev=.7,nu=16,nv=8,at=(0,.7,7.0)); th=Surf(k.parts[-1])
p,r=curve([(0,1.0,5.8,1.35),(0,1.5,4.2,1.45),(0,1.0,2.6,1.2),(0,-.6,1.7,.85),(0,-2.0,2.1,.5)],10); o=k.tube(p,r,D,seg=11); i0=len(k.parts); 
o.data.materials.append(k.mat(NV)); [setattr(f,'material_index',(f.index//11)%2) for f in o.data.polygons if f.index<110]
k.toned=getattr(k,'toned',[]); hook(k) if not k.toned else None; k.toned.append(o)
k.tube([(0,-1.8,2.05),(0,-2.7,2.5),(0,-3.1,3.6),(0,-2.7,4.5)],[.5,.45,.28,.015],MO,seg=5,studs=False,smooth=False)
for z,y,m,l,c in ((8.0,-.2,11,1.9,L),(7.2,-.3,10,1.9,D),(6.4,-.1,9,1.7,DD)):
    for i in range(m):
        a=-90+(i-(m-1)/2)*(250/m); c_,s_=cos(rad(a)),sin(rad(a)); k.tube([(c_*1.0,y+.5+s_*.8,z+.25),(c_*1.9,y+.6+s_*1.7,z-.2),(c_*2.05,y+.6+s_*1.95,z-l+(.35 if i%2 else 0))],[.55,.48,.015],c,seg=4,studs=False,smooth=False)
# head: black, mask in front
n=len(k.parts); k.blob((3.3,2.9,3.6),NV,e=.8,nu=14,nv=7,at=(0,.4,0),studs=False)
prof=[(-1.75,1.0),(-1.95,.2),(-1.75,-.55),(-1.25,-.35),(-.95,-1.15),(-.45,-.55),(-.1,-1.55),(.4,-.7),(.8,-1.35),(1.2,-.45),(1.7,-.8),(1.95,.2),(1.75,1.0),(1.15,1.75),(.35,2.1),(-.35,2.1),(-1.15,1.75)]
hs=Surf(k.parts[-1]); V=[];F=[]; m=len(prof)
fy=lambda x,z:-1.55+.22*x*x+.1*z*z
import mathutils
for h in (0,.3): 
    V+=[(x,fy(x,z)+h,z) for x,z in prof]+[(x*.62,fy(x*.62,z*.55)+h-.02,z*.55+.12) for x,z in prof]+[(0,fy(0,0)-.12+h,.3)]
q=2*m+1
for i in range(m):
    j=(i+1)%m; F+=[(i,j,m+j,m+i),(m+i,m+j,2*m),(q+i,q+m+i,q+m+j,q+j),(q+m+i,q+2*m,q+m+j),(i,q+i,q+j,j)]
k.mesh(V,F,MASK,studs=False,smooth=False); mk=Surf(k.parts[-1])
E_=[(-.72,-.38),(.0,-.42),(.72,.05),(.85,.5),(.1,.3),(-.5,.0)]
for s in (1,-1):
    e=[(s*x,z) for x,z in E_][::s]; decal(k,mk,poly(s*.92,.48,e,0,1.05,2),INK,lift=.05,deep=.1); decal(k,mk,poly(s*.92,.47,e,0,.7,2),GL,lift=.12,deep=.1); decal(k,mk,oval(s*.92,.48,.13,.5,6),INK,lift=.18,deep=.1)
    k.tube([mk.at(x*s,z)[0]+Vector((0,-.05,0)) for x,z in ((.15,.55),(.8,1.12),(1.6,1.45))],[.12,.2,.03],GO,seg=4,studs=False,smooth=False)
decal(k,mk,poly(0,1.45,[(-.32,0),(0,-.5),(.32,0),(0,.5)],0,1.0,2),INK,lift=.05,deep=.1); decal(k,mk,poly(0,1.45,[(-.2,0),(0,-.38),(.2,0),(0,.38)],0,1.0,2),GL,lift=.12,deep=.1)
crackline(k,mk,[(-1.75,.95),(-1.2,.98),(-1.05,1.35),(-.55,1.5)],GO,r=.07); crackline(k,mk,[(.4,-.6),(.25,-.1),(.5,.2)],GO,r=.07)
for x,z,l,b in ((.35,-1.25,1.5,.35),(1.0,-1.0,1.9,.7)): k.tube([(x,-.7,z),(x+b,-1.7,z-.55),(x*.45,-2.0,z-l)],[.36,.3,.015],INK if x>.5 else GO,seg=4,studs=False,smooth=False,mirror=True)
for s in (1,-1):                                                          # comb antennae, bent like twigs
    A=[Vector(v) for v in ((s*.6,-.4,1.8),(s*1.3,-.7,2.9),(s*2.6,-.6,3.6),(s*3.5,-.9,3.2 if s>0 else 4.6))]; k.tube(A,[.26,.22,.16,.015],BARK,seg=5,studs=False,smooth=False)
    for t in range(6): i=min(2,t//2); c=A[i].lerp(A[i+1],.25+.5*(t%2)); l=1.15-.12*t; k.cone(tuple(c),tuple(c+Vector((s*-.15,-.1,l))),.13,D,seg=3); k.cone(tuple(c),tuple(c+Vector((s*.45,-.2,-l*.6))),.13,D,seg=3)
k.group(n,T(0,-1.3,9.8,rx=6,rz=0,ry=-6,s=1.12))
# reaching forelegs, thin bark hooks
for s,H in ((1,(3.0,-3.6,7.0)),(-1,(-3.3,-3.2,5.6))):
    h=Vector(H); bark(k,[(s*1.1,-.3,6.9,.45),(s*2.9,-1.0,6.0 if s>0 else 7.3,.34),(*h,.26)],5,BARK,seg=5,studs=False,j=.1); 
    for u in (-.5,0,.5): k.tube([h,h+Vector((u*.9,-.8,.35)),h+Vector((u*1.1,-1.3,-.7))],[.22,.18,.012],INK,seg=4,studs=False,smooth=False)
k.nostuds((0,-3,10),1.6); k.glow(GL,MO); zdone(k,spots=([L,D],.3))
