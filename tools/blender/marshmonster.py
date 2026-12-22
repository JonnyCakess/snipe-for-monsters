import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z5 import *
k=zsetup('S037_Marshmonster',pitch=.95)
B,S,T1,CHAR,INK,GL,FL,WD='#fff0f5','#e8c3cf','#b9713c','#2b1a18','#120808','#ff5a14','#ffc02e','#a8703a'
# towering pack beast of toasted marshmallows, skewered and still burning
O=[(0,-.7,4.6,2.05,1.9),(0,1.25,4.75,2.35,2.0),(0,3.2,4.5,2.05,1.9)]; sfs=[]
for x,y,z,r,h in O: mallow(k,r,h,B,at=(x,y,z),rot=(90,0,0),seg=16); sfs.append(Surf(k.parts[-1]))
for q,(x,y,z,r,h) in enumerate(O): glaze(k,sfs[q],(x,y,z),lambda a:[34,8,26,-6,30,12][int(a/22.4+q)%6],CHAR if q!=1 else T1,n=16,rings=4,lift=.25)
# legs: stacks that sag, burnt hooves
for x,y,k2 in ((1.5,-1.0,1),(1.55,3.3,-1)):
    for z,r,h,dx,c in ((3.15,.98,1.35,0,B),(1.95,.88,1.25,.16,B),(.85,1.02,1.2,.1,T1)): mallow(k,r,h,c,at=(x+dx,y,z),rot=(4*k2,5,0),seg=11,lite=True,mirror=True)
    for u in (-.55,0,.55): k.cone((x+.1+u,y-.7,.5),(x+.12+u*1.3,y-1.75,.02),.27,CHAR,mid=(x+.1+u*1.15,y-1.35,.6),seg=5,mirror=True)
# goo hanging from the belly
for x,y,l,r in ((-1.1,.4,1.5,.3),(.7,1.4,2.0,.34),(-.4,2.4,1.3,.27),(1.2,2.3,1.0,.22)): drip(k,(x,y,3.0),l,r,B)
# neck
for y,z,rx,r,h in ((-1.75,5.9,42,1.3,1.35),(-2.5,6.9,30,1.18,1.25),(-3.05,8.0,18,1.1,1.25)): mallow(k,r,h,B if z!=6.9 else S,at=(0,y,z),rot=(rx,0,0),seg=12,lite=True)
# head: a scorched drum, furnace inside
n=len(k.parts); mallow(k,2.0,2.7,B,rot=(90,0,0),seg=18); hd=Surf(k.parts[-1])
glaze(k,hd,(0,0,0),lambda a:[2,-16,6,-28,0,-10][int(a/15)%6] if 20<a<160 else ([4,-8] if a<=20 or a>=340 or 160<=a<=200 else [16,2,22,6])[int(a/15)%2],CHAR,pole=(0,-1,0),n=24,rings=6,lift=.17); fc=Surf(k.parts[-1])
for s in (1,-1):
    E1=[(-.62,-.38),(-.45,.05),(.2,.32),(.95,.72),(.78,.05),(.3,-.35)]; E1=[(s*x,z) for x,z in E1][::s]
    decal(k,fc,poly(s*.88,.5,E1,s=1.12,sub=1),GL,lift=.09,bulge=.1,rings=1); decal(k,fc,oval(s*.92,.52,.17,.7,6),INK,lift=.24)
    k.tube([(s*.12,-1.66,.5),(s*.9,-1.62,1.3),(s*1.6,-1.3,1.75),(s*2.2,-.9,2.5)],[.14,.27,.24,.03],CHAR,seg=5,studs=False,smooth=False)
# mouth = fire behind black teeth
M=[(-1.5,-.35),(-.9,-.12),(0,-.32),(.9,-.12),(1.5,-.35),(1.35,-1.0),(.75,-1.5),(0,-1.62),(-.75,-1.5),(-1.35,-1.0)]
decal(k,fc,poly(0,0,M),GL,lift=.08,rings=2,centre=(0,-.8)); decal(k,fc,poly(0,-.88,[(-.75,.12),(0,.02),(.75,.12),(.5,-.35),(0,-.5),(-.5,-.35)]),FL,lift=.15,rings=1)
for x,z,l in ((-1.28,-.22,.7),(-.78,-.1,.55),(-.3,-.22,.95),(.22,-.24,.6),(.72,-.1,1.05),(1.22,-.2,.6)): p,m=fc.at(x,z); k.cone(tuple(p+m*.02),(p.x,p.y-.28,p.z-l),.27,INK,seg=4,smooth=False)
for x,z,l in ((-1.0,-1.32,.6),(-.5,-1.52,.7),(.05,-1.58,.5),(.5,-1.52,.55),(1.05,-1.3,.65)): p,m=fc.at(x,z); k.cone(tuple(p+m*.02),(p.x,p.y-.26,p.z+l),.25,INK,seg=4,smooth=False)
for x,l,r in ((-1.15,1.6,.24),(-.45,1.0,.2),(.35,2.1,.28),(1.05,1.15,.2)): z=-1.75+.3*x*x; k.tube([(x,-1.0,z+.2),(x,-1.3,z-.12),(x,-1.35,z-l*.55),(x,-1.35,z-l*.8),(x,-1.35,z-l)],[r*1.5,r*1.3,r*.55,r*.75,.03],B,seg=6,studs=False)
# skewer through the skull for horns, flames
k.tube([(-3.6,.15,.55),(-3.0,.15,.6),(3.0,.15,1.25),(3.8,.15,1.35)],[.02,.17,.17,.02],WD,seg=6,studs=False)
for s,z in ((-1,.62),(1,1.2)): mallow(k,.62,.75,T1,at=(s*2.45,.15,z),rot=(0,90,0),seg=8,lite=True,studs=False)
def flame(c,h,r,M=None):
    for a,l,q in ((0,1,1),(125,.7,.72),(240,.8,.75)):
        d=Vector((cos(rad(a)),sin(rad(a)),0))*(r*.55 if l<1 else 0); p=Vector(c)+d; k.tube([p-Vector((0,0,.25)),p+d*.5+Vector((0,.05,h*l*.35)),p+d*.6+Vector((0,.3*h*l*.5,h*l*.7)),p+d*.3+Vector((0,.2*h,h*l))],[r*q*.7,r*q,r*q*.55,.02],FL if l<1 else GL,seg=6,studs=False,smooth=False)
flame((0,.1,1.95),2.3,.62)
k.group(n,T(0,-3.75,9.1,rx=9,s=1.14))
flame((0,1.3,7.0),1.7,.55); flame((-.7,3.4,6.4),1.2,.42)
for a,b in (((1.5,.2,3.4),(2.4,1.2,9.0)),((-1.4,2.6,3.4),(-2.7,3.5,8.3))): a,b=Vector(a),Vector(b); k.tube([a.lerp(b,.0),a.lerp(b,.9),b],[.17,.17,.02],WD,seg=6,studs=False); q=len(k.parts); mallow(k,.6,.7,T1 if b.x>0 else B,seg=8,lite=True,studs=False); M=(b-a).to_track_quat('Z','Y').to_matrix().to_4x4(); M.translation=a.lerp(b,.76); k.group(q,M)
# tail: a pulled string with a burning end
p,r=curve([(0,4.0,4.9,.7),(0,5.1,5.0,.34),(0,6.2,4.3,.2),(0,7.0,5.2,.24),(0,7.0,6.0,.3)],8); k.tube(p,r,B,seg=7,studs=False); mallow(k,.8,1.1,CHAR,at=(0,7.0,6.4),rot=(-10,0,0),seg=10,lite=True); flame((0,7.05,6.95),1.3,.42)
for L in ([(-.9,5.9),(-.3,6.35),(.2,5.7),(.7,6.2)],[(2.6,5.8),(3.1,5.2),(3.6,5.7)]): hb.glow(k,[L],GL,r=.11,side='+x'); hb.glow(k,[L],GL,r=.11,side='-x')
k.nostuds((0,-5.4,8.9),2.0); k.glow(GL,FL); zdone(k)
