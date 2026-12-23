import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z9 import *
k=zsetup('S068_Pressure_Puff',pitch=.88)
B,D,DD,L,INK,GL,BONE,IR,LT,HORN='#ff9ad5','#d2479c','#6e1c58','#ffd3ee','#24091f','#b4ff1f','#fff4e2','#2c3448','#5a6880','#ffd98a'
# a puffer squeezed by the deep: iron hoops hold it together and the flesh swells out between them
prof=[(0,1.2),(1.3,1.25),(2.5,1.75),(3.05,2.6),(2.85,3.4),(2.3,3.85),(2.75,4.25),(3.75,5.2),(4.0,6.3),(3.65,7.4),(2.85,8.05),(2.45,8.3),(2.6,8.7),(2.35,9.5),(1.5,10.15),(0,10.35)]
hb.lathe(k,prof,B,seg=24,sy=.92); body=Surf(k.parts[-1]); O=Vector((0,0,6))
def hoop(z,r,w,tilt=0):
    n=len(k.parts); hb.lathe(k,[(r-.35,-w),(r+.12,-w),(r+.2,0),(r+.12,w),(r-.35,w)],IR,seg=18,sy=.93,loop=True,a0=0,a1=360,studs=False,smooth=False)
    for i in range(9): a=rad(40*i+10); q=(r+.14); k.blob((.5,.5,.5),LT,e=1,nu=6,nv=3,at=(q*cos(a),q*sin(a)*.93,0),studs=False)
    k.group(n,T(0,0,z,rx=tilt))
hoop(3.85,2.5,.42,3); hoop(8.3,2.6,.36,-6)
# parrot beak: four chipped plates that shear
Z=4.95
M=[(-2.05,-.5),(-1.45,.45),(-.7,.85),(.7,.85),(1.45,.45),(2.05,-.5),(1.6,-.95),(.7,-.8),(-.7,-.8),(-1.6,-.95)]
decal(k,body,poly(0,Z,M,s=1.12,sub=2),INK,lift=.06,rings=3); q=[body.at(x*1.2,Z+z*1.18) for x,z in M+M[:1]]; k.tube([a+b*.12 for a,b in q],[.34]*11,D,seg=6,studs=False)
def bplate(P,out,tip):                                           # curved tooth plate: root line on the lips, cutting edge in front
    R_=[]; 
    for x,z in P: p,m=body.at(x,Z+z); R_.append(p)
    E_=[Vector((x*.86,min(p.y for p in R_)-out,Z+tz)) for (x,z),tz in zip(P,tip)]; V=R_+E_; m=len(P); V+=[v+Vector((0,.42,0)) for v in V]; F=[(i,i+1,m+i+1,m+i) for i in range(m-1)]+[(2*m+i,3*m+i,3*m+i+1,2*m+i+1) for i in range(m-1)]+[(m+i,m+i+1,3*m+i+1,3*m+i) for i in range(m-1)]+[(i+1,i,2*m+i,2*m+i+1) for i in range(m-1)]+[(0,m,3*m,2*m),(m-1,3*m-1,4*m-1,2*m-1)]
    k.mesh(V,F,HORN,studs=False,smooth=False)
bplate([(-1.75,.02),(-1.35,.42),(-.9,.66),(-.45,.8),(-.05,.82)],.45,(-.2,-.5,-.35,-.95,-1.35)); bplate([(.05,.82),(.45,.8),(.9,.66),(1.35,.42),(1.75,.02)],.4,(-1.2,-.6,-.75,-.2,-.1))
bplate([(-1.7,-.85),(-1.3,-.88),(-.85,-.82),(-.4,-.8)],.95,(.95,-.05,.2,-.45)); bplate([(.3,-.8),(.8,-.82),(1.3,-.88),(1.7,-.85)],.9,(-.5,.1,-.25,1.25))
for x in (1.62,): p,m=body.at(x,Z-.75); k.tube([p-m*.1,p+m*.62+Vector((.12,0,.25)),p+m*.78+Vector((.2,0,1.3)),p+m*.3+Vector((.35,0,2.5))],[.42,.44,.32,.02],BONE,seg=6,studs=False,mirror=True)
# eyes: one squeezed half out of its socket, one crushed to a slit
E1=[(-.95,.1),(-.55,-.62),(.2,-.85),(.95,-.45),(1.15,.35),(.6,.6),(-.2,.42)]
p,m=body.at(-1.55,6.75); k.blob((2.5,1.9,2.2),INK,e=.95,nu=14,nv=8,at=p+m*.05,rot=(4,0,-22),studs=False); k.blob((2.05,2.0,1.85),GL,e=1,nu=14,nv=8,at=p+m*.42,rot=(4,0,-22),studs=False); k.blob((.34,.5,1.2),INK,e=1,nu=8,nv=5,at=p+m*1.24-Vector((0,0,.22)),rot=(6,-8,-22),studs=False)
k.blob((2.8,2.9,2.4),D,e=.95,nu=14,nv=4,z0=.18,at=p+m*.35+Vector((0,.1,.1)),rot=(20,24,-20),studs=False)
decal(k,body,poly(1.6,6.6,E1,8,1.12,2),INK,lift=.07); decal(k,body,poly(1.62,6.55,[(-.95,-.05),(-.3,-.5),(.55,-.35),(1.1,.4),(.1,.12)],4,1.0,2),GL,lift=.15,bulge=.08); decal(k,body,oval(1.72,6.52,.17,.62,7),INK,lift=.27)
q=[body.at(x,z) for x,z in ((.35,6.5),(1.0,6.85),(1.9,7.25),(2.9,7.5))]; k.tube([a+b*.12 for a,b in q],[.12,.36,.4,.12],D,seg=6,studs=False)
# spines blown erect
for a,e,l in ((0,8,1.7),(180,8,1.7),(22,34,1.5),(158,34,1.5),(-28,-6,1.2),(208,-6,1.2),(45,2,1.6),(135,2,1.6),(90,14,1.8),(68,38,1.4),(112,38,1.4),(75,-12,1.4),(105,-12,1.4),(20,-20,1.2),(160,-20,1.2)):
    p,m=body.out(O,pit(a,e)); k.tube([p-m*.15,p+m*.18,p+m*.3],[.62,.44,.3],D,seg=6,studs=False); k.cone(tuple(p+m*.2),tuple(p+m*(l+.2)),.3,DD,seg=5)
for a,l in ((-50,.9),(-130,.9),(0,1.1),(180,1.1),(50,1.1),(130,1.1)): p,m=body.out((0,0,2.6),pit(a,-8)); k.cone(tuple(p-m*.1),tuple(p+m*l),.32,DD,seg=5)
# bubble-valve antennae burst through the cap
for s,h in ((1,1.0),(-1,.4)):
    limb(k,[(s*.8,-.2,9.9,.4),(s*1.3,-.7,10.7+h*.5,.3),(s*2.2,-1.7,11.0+h,.22),(s*2.6,-3.0,10.6+h,.17),(s*2.5,-3.6,10.0+h,.15)],7,DD,seg=6,studs=False); e=Vector((s*2.5,-3.65,9.8+h)); lamp(k,e,(0,-.6,-1),.42,GL,IR,h=1.1)
    for a in (0,120,240): c,q=cos(rad(a)),sin(rad(a)); k.tube([e+Vector((c*.3,q*.3,.25)),e+Vector((c*.75,q*.6,-.35)),e+Vector((c*.35,q*.3-.2,-1.15))],[.2,.16,.02],IR,seg=4,studs=False)
# iron ball and chain it cannot shake off
def link(p,q,r=.12): 
    p,q=Vector(p),Vector(q); k.box(((q-p).length*1.25,.42,.2),LT,bevel=.07,at=(p+q)/2,rot=(0,math.degrees(-math.asin((q-p).normalized().z)),math.degrees(math.atan2(q.y-p.y,q.x-p.x))),studs=False)
C_=curve([(2.6,-.3,3.6),(3.9,-1.0,2.4),(4.5,-1.6,1.0),(4.9,-2.0,.9)],6)
for a,b in zip(C_,C_[1:]): link(a,b)
k.blob((2.1,2.1,2.1),IR,e=1,nu=11,nv=6,at=(5.4,-2.3,1.05),studs=False)
for a,e in ((-90,10),(-20,20),(40,85),(180,10),(-120,60),(-50,50)): d=Vector(pit(a,e)); c=Vector((5.4,-2.3,1.05)); k.cone(tuple(c+d*.9),tuple(c+d*1.7),.27,LT,seg=4)
# stub legs with webbed claws, fin arms balled up
for x in (1.75,):
    k.tube([(x,0,2.3),(x+.25,-.15,1.2),(x+.2,-.2,.4)],[1.15,.95,.85],B,seg=10,mirror=True); clawfoot(k,(x+.2,-.65,.42),(2.0,2.3,.84),D,INK,n=3,l=.8,r=.27,nu=12,nv=5)
for s in (1,-1): c=Vector((s*3.6,-.5,5.7)); fan(k,c,[c+Vector((s*x,y,z)) for x,y,z in ((1.4,-.6,1.3),(2.1,-.9,.35),(2.0,-1.0,-.8),(1.2,-.8,-1.7))],D,DD,r=.24,th=.2)
c=Vector((0,3.2,5.6)); fan(k,c,[c+Vector(v) for v in ((-.2,1.4,2.2),(0,2.4,1.0),(0,2.4,-.6),(.2,1.4,-1.8))],D,DD,r=.26,th=.2)
k.nostuds((0,-3.8,5.9),2.7); k.glow(GL); zdone(k,spots=([L,D],.35))
