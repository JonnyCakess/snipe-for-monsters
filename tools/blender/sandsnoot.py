import sys; sys.path.insert(0,__file__.rsplit("/",1)[0])
from helpers_z6 import *
k=zsetup('S041_Sandsnoot',pitch=.72)
B,D,DD,L,INK,GL,BONE,OB='#e0b070','#b5793c','#7a4a22','#f3d9a4','#2a1608','#1ff5c0','#fbeed0','#33283f'
# upright armoured digger: trunk ends in a three-pronged grab
hb.lathe(k,[(0,1.0),(1.5,1.1),(2.2,1.9),(2.45,3.1),(2.3,4.4),(1.9,5.6),(1.2,6.5),(0,6.8)],B,seg=20,sy=.92,at=(0,.7,0)); body=Surf(k.parts[-1]); O=(0,.7,3.4)
for e,n_,w in ((52,3,1.7),(26,4,1.8),(0,5,1.8),(-24,4,1.7)):
    for i in range(n_): a=90+(i-(n_-1)/2)*38; plate(k,body,O,pit(a,e),w,1.75,(D,B)[(i+(e==26))%2],raise_=.55,down=(0,.1,-1))
for i,z in enumerate((1.75,2.6,3.45)): P=[body.at(x,z-.12*abs(x)) for x in (-1.35,-.7,0,.7,1.35)]; k.tube([p+m*.05 for p,m in P],[.12,.2,.22,.2,.12],D,seg=4,studs=False,smooth=False)
for i,(e,l,r) in enumerate(((78,1.5,.4),(50,2.0,.5),(18,1.7,.45),(-10,1.2,.36))): shards(k,body,O,[(pit(90,e),l,r)],OB,seg=5,back=(0,.2,.75),sink=.4)
# head
n=len(k.parts)
k.blob((3.7,3.0,2.9),B,e=.78,ev=.7,nu=20,nv=9,at=(0,.3,.35)); hd=Surf(k.parts[-1])
P,Q=curve([(0,-.6,-.35,1.12),(0,-1.8,-.4,.98),(0,-3.0,-.55,.8),(0,-4.0,-1.05,.66),(0,-4.6,-1.9,.62)],10); k.tube(P,Q,B,seg=12,studs=False)
for i in range(2,11,2): t=(P[i]-P[i-1]).normalized(); k.tube([P[i]-t*.2,P[i]+t*.12],[Q[i]+.05,Q[i]+.15],D,seg=12,studs=False,smooth=False)
t=(P[-1]-P[-2]).normalized(); u=Vector((1,0,0)); v=u.cross(t); e_=P[-1]
k.tube([e_-t*.1,e_+t*.2],[.75,.66],INK,seg=12,studs=False)
for a in (90,210,330):
    w=u*cos(rad(a))+v*sin(rad(a)); w=-w; k.tube([e_-t*.3+w*.45,e_+t*.55+w*1.05,e_+t*1.35+w*.95,e_+t*1.95+w*.2],[.4,.44,.32,.015],BONE,seg=6,studs=False,smooth=False)
    for b in (-35,35): c=u*cos(rad(a+180+b))+v*sin(rad(a+180+b)); k.cone(tuple(e_+c*.52+t*.05),tuple(e_+c*.35+t*.85),.17,BONE,seg=4)
E_=[(-.72,-.05),(-.35,-.32),(.25,-.3),(.72,.05),(.55,.34),(-.1,.22)]
blade(k,hd,1.02,.62,E_,GL,INK,s=1.0,tilt=18)
blade(k,hd,0,1.22,[(0,-.42),(.3,-.05),(0,.42),(-.3,-.05)],GL,INK,s=1,rim=1.5,mirror=False,slit=(.1,.5))
# sandstone brow blocks, stepped like a ruin
k.box((1.5,.8,.42),D,bevel=.08,at=(1.0,-1.1,1.33),rot=(0,-18,14),studs=False,mirror=True); k.box((1.0,.8,.42),DD,bevel=.08,at=(1.75,-.75,1.8),rot=(0,-18,26),studs=False,mirror=True)
for x,y,z,l in ((.0,-.2,1.7,1.5),(.0,.8,1.7,1.7),(1.15,.35,1.45,1.2),(-1.15,.35,1.45,1.2)): k.crystal((x,y,z-.2),(x*1.5,y+.65,z+l),.36,OB,seg=5,neck=.45)
k.tube([(1.6,.3,.0),(2.3,.6,.1),(2.9,1.2,.7)],[.5,.4,.03],D,seg=5,studs=False,mirror=True,smooth=False)
k.group(n,T(0,-1.0,7.0,rx=4,s=1.08))
# arms: shovels
limb(k,[(1.7,.4,5.3,.95),(3.1,.2,4.9,.9),(3.7,-.7,3.7,.75),(3.5,-1.6,3.2,.85)],7,B,seg=10,mirror=True)
k.blob((2.3,1.3,2.0),D,e=.7,nu=12,nv=6,at=(3.5,-1.85,2.75),rot=(18,0,0),mirror=True)
for u,l in ((-.8,2.0),(-.27,2.5),(.27,2.4),(.8,1.9)): k.tube([(3.5+u,-2.0,2.45),(3.5+u*1.35,-2.8,1.75),(3.5+u*1.3,-2.8-.2*l,2.6-l)],[.32,.36,.02],OB,seg=5,studs=False,smooth=False,mirror=True)
for x,y,z in ((2.7,.6,5.7),(3.7,.0,4.8)): k.crystal((x,y,z),(x+.7,y+.5,z+1.0),.32,OB,seg=4,neck=.4,mirror=True)
# legs + tail prop
limb(k,[(1.1,.6,2.0,1.05),(1.75,.1,1.3,.9),(1.7,.1,.5,.75)],4,B,seg=9,mirror=True); clawfoot(k,(1.75,-.4,.42),(1.7,2.0,.84),D,OB,n=3,l=.65,r=.24,nu=12,nv=5)
P,Q=curve([(0,2.2,2.2,1.2),(0,3.6,1.3,.85),(0,5.0,.8,.5),(0,6.2,1.0,.06)],7); k.tube(P,Q,B,seg=9)
for y,z,l in ((3.1,2.3,1.0),(4.2,1.7,.9),(5.2,1.2,.7)): k.crystal((0,y,z-.3),(0,y+.6,z+l),.32,OB,seg=4,neck=.4)
k.nostuds((0,-3.2,7.7),1.6); k.glow(GL); zdone(k,spots=([L,D],.35))
