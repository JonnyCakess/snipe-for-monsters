import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z10 import *
# rearing rock grub; stone: rough brown boulders, crystal only INSIDE: agate bands and blue points in its mouth and between its segments
k=zsetup('S077_Geode_Grub',pitch=.75)
B,D,DD,L,INK,GL,CR,OR,BL,W='#c98b4f','#94592b','#4d2c17','#eec48c','#140b0a','#ffe23d','#fff0cf','#e0632a','#2f7bff','#a8e6ff'
BD='#123a8f'
P,Q=curve([(0,7.6,1.0,.8),(0,6.0,1.45,1.35),(0,4.0,1.8,1.75),(0,2.1,2.3,2.05),(0,.7,3.7,2.2),(0,.2,5.6,2.1)],12)
k.tube([p for p in P],[q*.8 for q in Q],BD,seg=10,studs=False,smooth=False)
import random; rn=random.Random(5)
for i in (0,2,4,6,8,10):                                                  # boulder segments with crystal seams between them
    a,b=P[i],P[min(i+2,12)]; t=(b-a).normalized(); c=(a+b)/2; r=max(Q[i],Q[min(i+1,12)])*1.06; h=(b-a).length*.5
    ang=math.degrees(math.atan2(-t.y,t.z)); n=len(k.parts)
    hb.lathe(k,[(0,-h*.88),(r*.8,-h*.86),(r*1.03,-h*.42),(r*1.03,h*.42),(r*.8,h*.86),(0,h*.88)],B if i%4 else D,seg=13,smooth=False,mod=lambda a_,j,s=i:1+.045*sin(rad(a_*4+s*50))); k.group(n,T(*c,rx=ang))
    if i: 
        for w in (20,50,130,160,90): 
            u=Vector((cos(rad(w)),0,0))+t.cross(Vector((1,0,0)))*sin(rad(w)); gem(k,a+u*r*.62,a+u*(r+(.62 if w!=90 else 1.35)),.34 if w!=90 else .5,[BD,BL,W],cut='druse',seg=5)
# tail plug: a broken geode full of points
n=len(k.parts); geode(k,[(0,1.2,0,0),(.75,.9,0,0),(1.05,.2,0,0),(1.0,-.35,0,0),(.8,-.42,0,1),(.62,-.3,0,2),(.3,.1,0,3),(0,.15,0,3)],[D,CR,OR,BD],seg=11,smooth=False,studs=False)
for a in (90,210,330): gem(k,(.35*cos(rad(a)),0,.35*sin(rad(a))),(.5*cos(rad(a)),-1.3,.5*sin(rad(a))),.26,[BL,W],cut='druse',seg=5)
k.group(n,T(0,8.0,1.25,rz=180,rx=0,s=1.15))
# head: the big geode, bitten open
n=len(k.parts)
geode(k,[(0,3.0,.2,0),(1.7,2.7,.2,0),(2.85,1.6,.15,0),(3.3,.2,.1,0),(3.2,-1.1,0,0),(2.95,-1.75,-.12,0),(2.62,-1.9,-.3,1),(2.36,-1.82,-.36,2),(2.12,-1.7,-.42,3),(1.9,-1.5,-.46,4),(1.25,-.5,-.5,5),(0,.1,-.5,5)],[B,DD,CR,OR,W,INK],seg=24,sx=1.16,ph=.6,lobe=(.09,.07),smooth=False)
hd=Surf(k.parts[-1])
for a,l,r in ((66,1.75,.46),(90,.95,.4),(112,2.0,.5),(40,1.0,.36),(140,1.0,.38),(14,.6,.34),(166,.6,.32),(-14,.65,.34),(-164,.7,.34),(-40,1.0,.4),(-140,1.55,.46),(-64,1.85,.5),(-113,.9,.4),(-90,1.1,.4)):
    u=Vector((cos(rad(a))*1.16,0,sin(rad(a)))); b=u*2.0+Vector((0,-1.3,-.44)); gem(k,b,b-u*l+Vector((0,-.75,0)),r,[BD,BL,W],cut='druse',seg=5)
# eyes on the shell: slits between crust slabs
E_=[(-.72,-.05),(-.15,-.36),(.62,.0),(.78,.42),(0,.18)]
for s in (1,-1):
    o=[(s*x,z) for x,z in E_][::s]; i=len(k.parts)
    k.slab([(x*1.32,z*1.4) for x,z in o],.5,INK,bevel=0,studs=False); k.slab(o,.5,GL,bevel=.06,at=(0,-.13,0),studs=False); k.slab([(-.07,-.34),(.07,-.34),(.1,.3),(-.04,.3)],.2,INK,bevel=0,at=(s*.02,-.36,0),studs=False)
    k.slab([(s*x,z) for x,z in ((-1.0,-.1),(-.1,.28),(1.05,.5),(1.35,1.0),(.3,1.02),(-.95,.5))][::s],1.1,DD,bevel=.08,at=(0,-.05,.02),studs=False)
    k.group(i,T(s*1.28,-1.45,2.62,rx=-20,rz=s*16))
# broken crust plates round the crown, points through the cracks
for a,e,w in ((40,40,1.3),(140,40,1.3),(5,20,1.2),(175,20,1.2)): plate(k,hd,(0,.3,.2),pit(a,e),w,1.5,D,raise_=.55,down=(cos(rad(a)),1.2,.3),th=.3)
for x,l,r in ((0,2.2,.5),(-.75,1.5,.4),(.8,1.7,.42)): p,m=hd.out((0,0,.2),(x*.55,.1,1)); gem(k,p-m*.3,p+m*l+Vector((x*.4,.5*l,0)),r,[BD,BL,W],seg=6)
k.group(n,T(0,-1.2,6.6,rx=5))
# pick-claw arms in front, stumps behind
for x,y,z,l,h in ((1.7,-.6,4.6,1.0,.2),(1.8,-.7,3.3,.85,-.2)):
    A=[(x,y,z,.62),(x+1.5*l,y-.9,z-.2+h,.52),(x+1.7*l,y-2.3*l,z-.5+h,.42)]; limb(k,A,4,D,seg=8,studs=False,mirror=True); e=A[-1]
    k.tube([(e[0],e[1]+.2,e[2]),(e[0]-.1,e[1]-.8,e[2]+.1),(e[0]-.35,e[1]-1.7,e[2]-.9)],[.5,.36,.02],DD,seg=5,studs=False,smooth=False,mirror=True)
for y in (1.4,3.3,5.2):
    x=1.55-.12*(y-1.4); limb(k,[(x,y,1.7,.75),(x+.9,y-.1,1.2,.62),(x+1.0,y-.2,.4,.6)],3,D,seg=8,studs=False,mirror=True)
    for u in (-.3,.3): k.cone((x+1.0+u,y-.5,.35),(x+1.1+u*1.6,y-1.3,.03),.24,DD,seg=4,mirror=True)
k.nostuds((0,-3.5,6.4),2.6); k.glow(GL,OR); zdone(k,spots=([L,D],.35))
