import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z18 import *
k=zsetup('S140_Comet_Hound',pitch=.7)
B,BL,BD,NV,I1,I2,I3,EY='#ffd86b','#fff3c4','#e09a2a','#2a2350','#2b6fd6','#6fd8ff','#f0fdff','#35f0ff'
# a falling star with teeth: it lands on its two front paws, everything behind the ribs is comet
limb(k,[(0,-2.6,5.6,1.2),(0,-1.6,5.4,1.85),(0,-.2,6.2,1.7),(0,1.1,7.5,1.25),(0,2.0,8.7,.7)],10,B,seg=14); S=Surf(k.parts[-1])
D=Vector((0,.62,.8)); A=Vector((0,1.0,7.4))
I=[I1,I2,I3]
for i,(x,y,z,l,rr,dx,dy,dz) in enumerate(((0,1.6,8.0,8.0,1.05,0,.42,1),(.85,1.3,7.6,5.6,.76,.16,.45,1),(-.85,1.3,7.6,6.6,.8,-.16,.4,1),(.0,2.0,7.2,4.6,.72,.05,.8,.8),(1.15,.9,6.7,3.6,.6,.55,.6,.6),(-1.15,.9,6.7,3.3,.6,-.6,.6,.6),(.45,1.0,8.2,4.6,.6,.12,.25,1),(-.5,.9,8.2,4.0,.55,-.2,.2,1),(-.55,1.9,6.5,2.8,.55,-.25,1,.2),(.6,1.9,6.6,3.0,.55,.35,1,.3))):
    d=Vector((dx,dy,dz)).normalized(); n0=len(k.parts); gem(k,(x,y,z),Vector((x,y,z))+d*l,rr,I,seg=6,neck=.62,studs=i<4); follow(k,n0)
for a,(x,y,z,l) in enumerate(((.5,1.0,8.6,3.4),(-.3,1.8,8.2,4.4),(1.0,1.6,7.4,3.0),(-1.1,1.5,7.2,2.7))): fire(k,(x,y,z),l,.34,[BD,B,BL,I3],d=(x*.45,.62,.9),wig=.1)
# broken edge where gold turns to ice
for j in range(9): a=2*pi*j/9; t=Vector((0,.68,.73)); u=Vector((1,0,0)); v=t.cross(u); d=u*cos(a)+v*sin(a); l,n=S.out((0,.9,7.25),d); k.crystal(l-n*.35-t*.5,l+n*.55+t*(1.0+.5*(j%2)),.5,I1 if j%2 else I2,seg=4,neck=.35)
# mane of ice splinters swept back
for y,z,L in ((-1.9,5.6,((-62,1.7),(-22,2.0),(22,2.1),(62,1.6))),(-.7,5.9,((-78,1.4),(-38,1.9),(0,2.3),(40,1.8),(80,1.5)))):
    for a,l in L: d=Vector((sin(rad(a)),.0,cos(rad(a)))); p,n=S.out((0,y,z),d); gem(k,p-d*.3,p+(d*.55+Vector((0,.9,.35))).normalized()*l,.38,[I1,I2,I3],seg=4,neck=.35)
# front legs braced, one paw ahead
for s,dy in ((1,-.9),(-1,.7)):
    limb(k,[(s*1.2,-1.7,5.5,1.25),(s*2.3,-1.2+dy*.3,4.1,.92),(s*2.35,-2.4+dy*.8,2.3,.6),(s*2.4,-2.7+dy,.7,.52)],7,B,seg=9); hb.lathe(k,[(.62,0),(.72,.5),(.6,1.0),(.8,1.35),(.55,1.3)],NV,seg=8,studs=False,smooth=False,at=(s*2.4,-2.68+dy,.35),mod=lambda a,j:1.0)
    k.blob((1.7,1.9,.95),NV,e=.7,nu=10,nv=5,at=(s*2.42,-3.0+dy,.46),studs=False); claws(k,(s*2.42,-3.3+dy,.46),[-118,-100,-80,-62],1.55,.25,I2,h=.45)
    gem(k,(s*2.4,-.9+dy*.4,3.9),(s*3.0,.7+dy*.4,4.9),.42,I,seg=4,neck=.35)
# head: thin jackal wedge
n=len(k.parts)
hb.lathe(k,[(0,-1.4),(.95,-1.25),(1.6,-.5),(1.75,.25),(1.35,1.1),(0,1.45)],B,seg=16,sy=.95); H=Surf(k.parts[-1])
def wedge(S_,c,**kw):
    V=[];F=[]; m=8
    for y,w,z0,z1 in S_: V+=[(w*x,y,z0+(z1-z0)*t) for x,t in ((.55,0),(1,.3),(1,.62),(.5,1),(-.5,1),(-1,.62),(-1,.3),(-.55,0))]
    for j in range(len(S_)-1): F+=[(j*m+i,j*m+(i+1)%m,(j+1)*m+(i+1)%m,(j+1)*m+i) for i in range(m)]
    F+=[tuple(range(m)),tuple((len(S_)-1)*m+i for i in range(m))]; return k.mesh(V,F,c,smooth=False,**kw)
wedge([(-.6,1.45,-.75,.75),(-1.9,1.05,-.72,.5),(-3.3,.75,-.7,.22),(-4.3,.5,-.62,.1)],B,studs=False); SN=Surf(k.parts[-1])
wedge([(-.2,1.4,-1.75,-.95),(-1.8,1.05,-1.7,-.98),(-3.1,.72,-1.55,-.95),(-3.95,.42,-1.3,-.9)],BD,studs=False)
wedge([(-.4,1.3,-1.15,-.6),(-3.9,.42,-1.05,-.6)],INK,studs=False)
wedge([(-3.75,.5,-.15,.42),(-4.5,.42,-.2,.3)],NV,studs=False)
W=lambda y:.5+(1.12-.5)*max(0,min(1,(y+4.3)/3.4))
for i,(y,lu,ld) in enumerate(((-1.0,.5,.45),(-1.45,.8,.5),(-1.9,.55,.75),(-2.35,.85,.5),(-2.8,.55,.8),(-3.25,.8,.5),(-3.7,1.5,.7),(-4.1,.6,.4))):          # icicle zip, outside the lips
    for s in (1,-1):
        k.cone((s*W(y),y,-.62),(s*(W(y)+.12),y-.08,-.72-lu),.2,I3,seg=4,smooth=False)
        if i<7: k.cone((s*(W(y)-.1),y-.22,-1.3),(s*(W(y)+.02),y-.27,-1.12+ld),.17,I2,seg=4,smooth=False)
for z,l in ((-.62,.5),): k.cone((.0,-4.25,z),(0,-4.4,z-l),.17,I3,seg=4,smooth=False)
geye(k,H,(0,0,.3),(.58,-.9,.18),[(-.72,-.4),(.05,-.45),(.7,.05),(.95,.62),(.1,.42),(-.5,.0)],EY,INK,s=1.0,slit=(.08,-.05,.15,.75))
for s in (1,-1):
    k.slab([(s*x,z) for x,z in [(-.25,-.6),(.6,-.2),(1.6,.35),(2.5,1.15),(1.3,.95),(.2,.35),(-.3,-.05)]][::s],.6,NV,bevel=.08,at=(s*.28,-1.35,.85),rot=(-24,0,s*30),studs=False)
    lath(k,(s*.95,.2,.9),(s*2.3,1.6,4.6),1.5,.5,[BD,B,I2],side=(1,.3,0),neck=.6,tip=0); lath(k,(s*1.0,-.12,1.05),(s*1.98,.95,3.7),.8,.4,[NV,NV,NV],side=(1,.3,0),neck=.6,tip=0)
    for z,l in ((.2,1.5),(-.5,1.2)): gem(k,(s*1.3,.1,z),(s*2.3,1.0+l*.4,z+.35),.36,I,seg=4,neck=.35)
gem(k,(0,-.75,1.0),(0,.4,3.4),.42,I,seg=4,neck=.4)
k.group(n,T(0,-3.0,6.0,rx=17,ry=-5,rz=9,s=1.12)@Matrix.Diagonal((1.06,.9,1.06,1)))
k.nostuds((0,-6,5),1.8); k.glow(EY); zdone(k,spots=([BL,BD],.35,lambda c,src:src==B))
