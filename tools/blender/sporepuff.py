import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_zone import *
k=zsetup('S010_Sporepuff',pitch=.62)
B,D,CR,INK,GL,BONE='#ff5c5c','#a81f33','#ffd9b8','#2a0710','#fff04a','#fff1d6'
# drifting earthstar: a spore bag over a collar of peeled rays, trailing hooked threads
hb.lathe(k,[(0,-2.75),(.8,-2.65),(1.75,-2.15),(2.5,-1.2),(2.75,0),(2.6,1.15),(2.0,2.1),(1.1,2.65),(.0,2.8)],B,seg=24,at=(0,0,6.2)); ball=Surf(k.parts[-1]); O=(0,0,6.2)
# one eye: a bent blade of light
E1=[(-1.45,.62),(-.7,.42),(0,.02),(.7,.42),(1.45,.62),(1.05,-.18),(.5,-.6),(0,-.72),(-.5,-.6),(-1.05,-.18)]
decal(k,ball,poly(0,7.55,E1,s=1.1,sub=2),INK,lift=.05,rings=3); decal(k,ball,poly(0,7.53,E1,s=.8,sub=2),GL,lift=.11,bulge=.1,rings=3); decal(k,ball,oval(0,7.28,.2,.62,8),INK,lift=.3)
# split seam of a mouth, opens sideways
M=[(0,6.55),(.42,6.1),(.78,5.4),(.72,4.7),(.35,4.15),(0,3.85),(-.35,4.15),(-.72,4.7),(-.78,5.4),(-.42,6.1)]
decal(k,ball,poly(0,0,M,sub=2),INK,lift=.05,rings=3,centre=(0,5.2))
L=[]
for x,z in M+M[:1]: p,m=ball.at(x*1.12,(z-5.2)*1.06+5.2); L.append(p+m*.06)
k.tube(L,[.2]*len(L),D,seg=6,studs=False)
for z,w,l in ((6.05,.45,.5),(5.7,.66,.75),(5.3,.8,.6),(4.9,.78,.85),(4.5,.62,.55)):
    for s in (1,-1): zz=z+(.1 if s<0 else -.08); p,m=ball.at(s*w,zz); k.cone(tuple(p+m*.03),(p.x-s*l,p.y-.3,zz-.06),.19,BONE,seg=5)
# spore chimneys, warts
for a,e,r,l in ((90,88,.62,.95),(35,48,.5,.8),(150,45,.55,.85),(-35,52,.36,.7),(-143,56,.42,.6),(85,30,.5,.7)):
    d=Vector((cos(rad(a))*cos(rad(e)),sin(rad(a))*cos(rad(e)),sin(rad(e)))); p,m=ball.out(O,d)
    k.tube([p-m*.2,p+m*l*.6,p+m*l],[r*1.35,r*.8,r],D,seg=9,studs=False); k.tube([p+m*(l-.1),p+m*(l+.03)],[r*.74,r*.74],INK,seg=9,studs=False)
for a,e,r in ((-30,8,.42),(-150,14,.36),(-20,-20,.3),(-160,-22,.4),(20,12,.5),(60,-5,.45),(110,8,.4),(160,2,.5)): patch(k,ball,O,(cos(rad(a))*cos(rad(e)),sin(rad(a))*cos(rad(e)),sin(rad(e))),oval(0,0,2*r,2*r,9),CR,lift=.08,bulge=.08)
# peeled star rays
for i in range(8):
    a=rad(45*i+22.5); c,s=cos(a),sin(a); q=.9+.14*(i%2)
    leaf(k,[(c*.9,s*.9,3.55),(c*2.2*q,s*2.2*q,3.6),(c*3.3*q,s*3.3*q,3.1),(c*4.1*q,s*4.1*q,2.0)],2.0,D if i%2 else B,side=(-s,c,0),cup=-.12,nv=5,th=.22,shape=lambda v:(1-v)**.75*.9+.02)
    k.cone((c*4.0*q,s*4.0*q,2.12),(c*4.5*q,s*4.5*q,1.05),.21,INK,mid=(c*4.25*q,s*4.25*q,1.85),seg=5)
hb.lathe(k,[(0,2.7),(.7,2.8),(1.5,3.35),(1.3,3.7),(0,3.8)],D,seg=12,studs=False)
# four long hooked threads touch the ground, short ones between
for a,l in ((-125,1),(-55,1),(50,1),(130,1)):
    c,s=cos(rad(a)),sin(rad(a)); k.tube([(c*.6,s*.6,3.1),(c*1.5,s*1.5,2.1),(c*1.15,s*1.15,1.1),(c*1.7,s*1.7,.35)],[.36,.26,.2,.22],D,seg=6,studs=False); 
    for u in (-28,28): cc,ss=cos(rad(a+u)),sin(rad(a+u)); k.cone((c*1.65,s*1.65,.42),(c*1.6+cc*.95,s*1.6+ss*.95,0),.17,INK,mid=(c*1.6+cc*.6,s*1.6+ss*.6,.5),seg=5)
for a,l in ((-90,1.5),(0,1.7),(90,1.6),(180,1.5)): c,s=cos(rad(a)),sin(rad(a)); k.tube([(c*.4,s*.4,3.0),(c*.75,s*.75,2.3),(c*.5,s*.5,3.0-l),(c*.8,s*.8,2.6-l)],[.26,.18,.12,.03],INK,seg=5,studs=False)
k.nostuds((0,-2.4,7.5),1.75); k.nostuds((0,-2.7,5.2),1.2); k.glow(GL); zdone(k)
