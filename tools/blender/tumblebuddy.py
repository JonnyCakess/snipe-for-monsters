import sys; sys.path.insert(0,__file__.rsplit("/",1)[0])
from helpers_z6 import *
k=zsetup('S044_Tumblebuddy',pitch=.74)
B,D,DD,L,INK,GL,BONE,OB='#d9c08a','#a07c44','#5e4424','#f1e2b8','#20140c','#ff8a1a','#fff4d8','#33283f'
# rolling thornball with a dead ox skull stuck in it, up on four root legs
C=Vector((0,.9,5.6)); k.blob((5.9,5.9,5.9),D,e=.8,ev=.8,nu=18,nv=9,at=C); core=Surf(k.parts[-1])
rnd=random.Random(4)
for i,(ax,tl,r,c) in enumerate(((12,18,3.2,B),(130,24,3.3,L),(-35,68,3.27,B),(50,88,3.3,DD),(160,58,3.36,B),(100,60,3.24,DD))):
    k.tube([(r*(1+.035*sin(rad(j*105+i*40)))*cos(rad(j*22.5)),r*(1+.035*sin(rad(j*80+i*70)))*sin(rad(j*22.5)),.22*sin(rad(j*67.5+i*50))*(j%16>0)) for j in range(17)],[.24]*17,c,seg=5,studs=False)
    k.group(len(k.parts)-1,T(*C,rx=tl,ry=0,rz=ax))
for i in range(26):                                                                              # loose twigs and thorns
    z=1-2*(i+.5)/26; a=i*2.399; d=Vector((cos(a)*(1-z*z)**.5,sin(a)*(1-z*z)**.5,z))
    if d.y<-.55 and d.z<.6: continue
    p=C+d*2.9; s=Vector((rnd.uniform(-.7,.7),rnd.uniform(-.7,.7),rnd.uniform(-.3,.9))); l=rnd.uniform(1.0,1.9); k.cone(tuple(p),tuple(p+d*l+s*.8),.2,(B,DD,L)[i%3],mid=tuple(p+d*l*.55),seg=4,smooth=False)
# skull
n=len(k.parts)
k.blob((3.3,2.5,2.5),BONE,e=.75,ev=.75,nu=18,nv=9,at=(0,.2,.6)); sk=Surf(k.parts[-1])
hb.lathe(k,[(0,-.3),(1.18,-.2),(1.02,.9),(.82,2.0),(.92,2.75),(.7,3.15),(0,3.2)],BONE,seg=14,sy=.78,rot=(128,0,0),at=(0,-.55,.35)); sn=Surf(k.parts[-1])
E_=[(-.62,-.34),(0,-.52),(.5,-.3),(.66,.3),(.15,.42),(-.5,.02)]
blade(k,sk,.98,.55,E_,GL,INK,s=.72,rim=1.75,slit=(.12,.4),tilt=8)
k.tube([(.15,-1.15,1.02),(.8,-1.12,1.3),(1.55,-.65,1.62),(1.9,-.1,1.75)],[.16,.34,.34,.2],BONE,seg=5,studs=False,smooth=False,mirror=True)
d=(0,-cos(rad(38)),-sin(rad(38)))
for s in (1,-1): patch(k,sn,Vector((s*.42,-.55,.35))+Vector(d)*2.35,(0,-.62,.78),[(-.1,-.5),(.1,-.5),(.16,.1),(.02,.55),(-.14,.1)],INK,lift=.05)
k.tube([(.35,-1.15,1.45),(.1,-1.2,1.15),(.3,-1.22,.85),(.12,-1.3,.6)],[.03,.08,.07,.02],DD,seg=4,studs=False)                                  # crack
for x,q,l in ((.55,3.0,.55),(.2,3.1,.4),(-.2,3.1,.6),(-.55,3.0,.35)): p=Vector((x,-.55,.35))+Vector(d)*q; k.cone(tuple(p+Vector((0,.1,-.2))),tuple(p+Vector((0,-.15,-.35-l))),.2,BONE,seg=4)
for q,l in ((.9,.6),(1.4,.85),(1.9,.6),(2.4,.9)): p=Vector((.78,-.45,.05))+Vector(d)*q; k.cone(tuple(p),tuple(p+Vector((.08,.1,-.35-l))),.2,BONE,seg=4,mirror=True)
# unhinged jaw
i=len(k.parts)
for s in (1,-1): k.tube([(s*1.2,.3,.5),(s*1.15,-.2,-.1),(s*.85,-1.6,-.05),(s*.35,-2.75,.1),(0,-2.95,.12)],[.3,.42,.36,.36,.36],BONE,seg=6,studs=False)
k.blob((1.5,2.6,.3),INK,e=.8,nu=10,nv=4,at=(0,-1.3,-.05),studs=False)
for x,y,l in ((.98,-.9,.6),(.85,-1.45,.95),(.62,-2.05,.65),(.3,-2.8,1.05)): k.cone((x,y,.15),(x*1.05,y-.12,.3+l),.19,BONE,seg=4,mirror=True)
k.group(i,T(0,-.1,-1.35,rx=50))
# horns: one whole, one snapped and splinted with weed
limb(k,[(1.3,.1,1.35,.55),(2.7,-.1,1.35,.5),(3.9,-.6,2.1,.38),(4.2,-1.3,3.5,.22),(3.9,-1.7,4.4,.03)],9,BONE,seg=8,studs=False); limb(k,[(-1.3,.1,1.35,.55),(-2.6,-.1,1.4,.5),(-3.5,-.5,2.0,.42)],4,BONE,seg=8,studs=False)
for a in range(4): k.cone((-3.4+.15*cos(a*1.57),-.45,1.9+.15*sin(a*1.57)),(-4.1+.25*cos(a*1.57),-.75-.1*a,2.5+.3*sin(a*1.57)),.2,BONE,seg=4,smooth=False)
for x,z in ((2.0,1.38),(2.45,1.36)): k.tube([(x-.12,-.05,z),(x+.12,-.08,z)],[.62,.62],DD,seg=8,studs=False); k.tube([(-x-.12,-.08,z),(-x+.12,-.05,z)],[.62,.62],DD,seg=8,studs=False)
k.group(n,T(0,-2.15,5.9,rx=-2,s=1.12))
# thorn crest
for x,y,z,l in ((0,-.9,8.2,1.9),(-.8,-.2,8.4,1.5),(.9,.1,8.35,1.7),(0,.9,8.5,2.1),(.1,2.0,8.2,1.6)): k.tube([(x,y,z),(x*1.3,y+.1,z+l*.5),(x*1.6+.3,y+.7,z+l)],[.32,.24,.02],DD,seg=5,studs=False,smooth=False)
# root legs, twisted in pairs, ending in hooks
for x,y,kx,ky,fx,fy in ((1.9,-.7,3.7,-2.1,3.5,-3.0),(1.9,2.3,3.9,3.7,3.9,4.1)):
    P,Q=curve([(x,y,4.0,.7),(kx,ky,4.1,.62),(kx+.25,ky,2.4,.5),(fx,fy,.6,.45)],8); k.tube(P,Q,B,seg=7,mirror=True); k.tube(twist(P,[r*1.0 for r in Q],1.4),[.12]+[.2]*7+[.1],DD,seg=4,studs=False,mirror=True)
    k.cone(tuple(P[4]),tuple(P[4]+Vector((1.3,.4,1.0))),.28,OB,seg=4,smooth=False,mirror=True)
    for u in (-62,-20,22,64): a=rad(-75+u); c=Vector((cos(a),sin(a),0)); f=Vector((fx,fy,.55)); k.tube([f,f+c*.75+Vector((0,0,.2)),f+c*1.7-Vector((0,0,.52))],[.34,.28,.015],OB,seg=4,studs=False,smooth=False,mirror=True)
k.nostuds((0,-4.0,5.3),2.1); k.glow(GL); zdone(k,spots=([L,DD,B],.6))
