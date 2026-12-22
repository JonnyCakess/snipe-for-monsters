import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z3 import *
k=zsetup('S019_Wobblewump',pitch=1.05)
B,D,DD,L,INK,GL,BONE,TG='#7fd8ff','#3a8fd0','#1d4f8a','#d4f5ff','#06182c','#ff8a1f','#f6f0dc','#7a2f6e'
# knuckle-dragging jelly snail: sliding foot, rearing chest, spiked spiral house
hb.lathe(k,[(0,0),(2.1,0),(2.35,.35),(2.1,.95),(1.5,1.5),(0,1.7)],B,seg=26,sy=2.0,at=(0,1.6,0),mod=lambda a,i:1+(.05*cos(rad(a*9)) if i in(1,2) else 0))
limb(k,[(0,1.8,1.6,1.6),(0,-.2,2.2,1.95),(0,-1.3,3.6,1.95),(0,-1.9,5.0,1.75),(0,-2.1,6.2,1.0)],8,B,seg=18); fc=Surf(k.parts[-1])
# shell spiral
S=[];R_=[];C=Vector((0,3.0,4.45)); N=26
for i in range(N+1):
    t=i/N; a=rad(38-800*(1-t)); r=.12+2.4*t**1.5; S.append(C+Vector((0,-cos(a)*r*1.05,-sin(a)*r))); R_.append(.34+1.7*t**1.25)
R_[-1]*=1.02; k.tube(S,R_,D,seg=11); sh=k.parts[-1]
for i in range(12,N-3,1):
    if i%2: continue
    d=(S[i]-C).normalized(); r=R_[i]; t=(S[min(N,i+1)]-S[i-1]).normalized(); ring=[S[i]+(Vector((1,0,0))*cos(q)+d*sin(q))*r*1.03 for q in [pi*j/8 for j in range(9)]]
    if i>=N-12: k.tube(ring,[.06]+[.17]*7+[.06],DD,seg=4,studs=False); k.crystal(S[i]+d*r*.9,S[i]+d*(r+1.25)+t*-.35,.42,L,seg=5)
k.blob((2.9,3.3,3.3),D,e=1,ev=.9,nu=14,nv=8,at=C+Vector((0,.15,.1)),studs=False); hub=Surf(k.parts[-1])
c=C+Vector((0,.15,.1)); P=[]
for i in range(17): a=rad(40*i); r=1.5*(1-i/17.5); l,m=hub.at(c.y+r*cos(a),c.z+r*sin(a),d=(-1,0,0)); P.append(l+m*.05)
k.tube(P,[.17]*16+[.1],DD,seg=5,studs=False,mirror=True)
# face on the rearing chest: three-way mouth
def lp(P,l,r,c): q=[fc.at(x,z) for x,z in P]; k.tube([a+b*l for a,b in q],[r]*len(q),c,seg=5,studs=False)
Y=[(-1.75,3.75),(-1.45,4.75),(-.8,5.15),(0,4.8),(.8,5.15),(1.45,4.75),(1.75,3.75),(1.0,3.35),(.5,2.75),(0,1.85),(-.5,2.75),(-1.0,3.35)]
decal(k,fc,poly(0,0,Y,sub=2),INK,lift=.06,rings=4,centre=(0,4.1)); decal(k,fc,oval(0,3.15,1.15,1.35,12),TG,lift=.13,rings=2); lp(Y+Y[:1],.05,.17,D)
def tooth(x,z,dx,dz,l,r=.24): p,m=fc.at(x,z); k.cone(tuple(p+m*.02),tuple(p+m*.35+Vector((dx*l,0,dz*l))),r,BONE,seg=5)
for x,z,l in ((1.45,3.6,.75),(1.02,3.4,.95),(.66,3.0,.6),(.4,2.6,.5)):
    for s in (1,-1): tooth(s*x,z,-s*.3,(.95 if x>.8 else .5),l)
for x,z,l in ((.33,4.9,1.1),(.8,5.08,1.6),(1.22,4.88,.8),(1.55,4.5,.5)):
    for s in ((1,-1) if x else (1,)): tooth(s*x,z,s*.02,-1,l)
# eyes on stalks, heavy lids
n=len(k.parts); limb(k,[(.7,-2.0,5.7,.62),(1.25,-2.4,6.7,.5),(1.35,-2.9,7.5,.72)],4,B,seg=9,studs=False,mirror=True)
k.eye((1.38,-3.35,7.6),(1.15,.95),GL,INK,yaw=6,tilt=0,pit=-4,slit=.16,rim=1.3)
k.tube([(.45,-3.45,7.55),(1.0,-3.75,7.92),(1.7,-3.65,8.28),(2.35,-3.1,8.5)],[.12,.33,.34,.05],DD,seg=6,studs=False,mirror=True)
for x,z,l in ((0,6.9,1.5),(.42,6.75,.9),(-.42,6.75,.9)): k.crystal((x,-1.9,z-.3),(x*2.2,-1.5,z+l),.27,L)
# wump fists
limb(k,[(1.3,-1.0,4.6,.9),(2.8,-1.3,4.4,1.05),(3.5,-2.1,3.0,.85),(3.45,-2.9,1.5,1.05)],7,B,seg=11,mirror=True)
k.blob((2.5,2.3,1.9),D,e=.65,nu=16,nv=7,at=(3.45,-3.1,.95),mirror=True)
for i in range(3): x=2.75+.7*i; k.cone((x,-3.95,.9),(x+(i-1)*.12,-4.95,.05),.32,INK,mid=(x+(i-1)*.08,-4.7,.95),seg=6,mirror=True)
# drips along arms and chin
for x,y,z,l in ((2.4,-1.35,3.6,1.1),(3.0,-1.5,3.4,.8),(1.7,-1.2,3.7,.7)): drip(k,(x,y,z),l,.28,B,mirror=True)
k.nostuds((0,-3.6,4.0),1.75); k.glow(GL); zdone(k,spots=([L],.3))
