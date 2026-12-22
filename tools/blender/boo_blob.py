import sys; sys.path.insert(0,__file__.rsplit("/",1)[0])
from helpers_z12 import *
k=zsetup('S089_Boo_Blob',pitch=.88)
W,S,D,INK,GL,FE,FL='#e8e8f0','#aeb4d4','#7079a8','#12101f','#ff2f4e','#2d3040','#9aa4bd'
low=lambda c,n:n.z<-.25 or c.z<1.5
# ectoplasm that swallowed a piece of graveyard fence: low, heavy, on four melting legs
k.blob((5.4,7.4,4.5),W,e=.8,ev=.7,nu=20,nv=9,at=(0,1.6,4.3)); bd=k.parts[-1]; tone(k,bd,S,lambda c,n:n.z<-.2); B=Surf(bd)
for x,y,fx,fy in ((2.0,-1.0,3.3,-2.7),(2.0,3.7,3.0,4.6)):
    for s in (1,-1):
        o=limb(k,[(s*x*.8,y,4.6,1.35),(s*(x+.75),y-.2,3.2,1.2),(s*fx,fy,1.3,.85),(s*fx,fy-.1,.35,1.15),(s*fx,fy-.1,0,1.3)],6,W,seg=11); tone(k,k.parts[-1],S,lambda c,n:c.z<1.35)
        talons(k,(s*fx,fy-.1,.42),fanout(s*18,(-52,-17,17,52)),2.15,.34,FE,h=.3)
# belly drips
for x,y,l,r in ((-1.2,-.2,1.5,.42),(.3,.9,2.0,.5),(1.3,2.0,1.4,.4),(-1.0,2.9,1.9,.46),(.5,3.9,1.3,.38)): drip(k,(x,y,2.55),l,r,S)
# head: a howl stretched out of shape
n=len(k.parts)
hb.lathe(k,[(0,-3.0),(1.5,-2.85),(2.45,-2.0),(2.75,-.7),(2.62,.6),(2.2,1.6),(1.3,2.35),(0,2.6)],W,seg=22,sy=.86); hd=k.parts[-1]; tone(k,hd,S,lambda c,n:c.z<-2.1 or n.z<-.5); H=Surf(hd)
M=[(-1.5,-.35),(-.75,.12),(.1,-.12),(.95,.2),(1.7,-.25),(1.95,-1.0),(1.55,-1.85),(.75,-2.45),(-.3,-2.6),(-1.2,-2.2),(-1.75,-1.35)]
decal(k,H,[(x*1.0,z) for x,z in M][::-1],INK,lift=.06,rings=3); decal(k,H,oval(.1,-1.75,1.7,1.0,10),D,lift=.12)
for (x,z),(x2,z2),t in (((-1.3,-.25),(-1.05,-1.35),.42),((-.7,.08),(-.62,-1.0),.42),((-.05,-.05),(.05,-1.55),.5),((.6,.1),(.55,-.85),.42),((1.25,.05),(1.0,-1.35),.42),((-1.3,-2.1),(-1.2,-1.35),.4),((-.6,-2.55),(-.45,-1.55),.45),((.45,-2.5),(.42,-1.75),.45),((1.2,-2.15),(1.3,-1.3),.4)):
    p,m=H.at(x,z); q,u=H.at(x2,z2); a=p-m*.12; b=q+u*t; k.tube([a,a.lerp(b,.5),a.lerp(b,.62),b],[.12,.12,.27,.012],FL,seg=4,studs=False,smooth=False)
for x,z,l,r in ((-1.7,-1.7,2.0,.42),(-.95,-2.5,2.3,.5),(.0,-2.75,1.5,.4),(.85,-2.55,2.7,.52),(1.7,-1.75,1.6,.4)): p,m=H.at(x,z); drip(k,p-m*.2+Vector((0,0,.2)),l,r,W if r>.45 else S,out=(0,-.12,0))
# hollow eyes that run down the face, one bigger
for x,z,s,sc in ((-1.12,.95,1,1.12),(1.15,1.0,-1,.86)):
    decal(k,H,[(x+s*a*sc,z+b*sc) for a,b in ((-1.0,.72),(-.2,.42),(.75,-.02),(.82,-.35),(.45,-.62),(.3,-1.15),(.12,-.66),(-.3,-.72),(-.5,-1.35),(-.68,-.6),(-1.02,-.1))][::s],INK,lift=.1,rings=2)
    decal(k,H,[(x+s*a*sc,z+b*sc) for a,b in ((-.8,.42),(-.2,.2),(.5,-.14),(.35,-.42),(-.3,-.48),(-.75,-.12))][::s],GL,lift=.17,bulge=.08); decal(k,H,oval(x-s*.12*sc,z-.1*sc,.17,.56*sc,7),INK,lift=.31)
# brow: a fence rail driven through the head, bent into a V, scrolls at the ends
R_=[(-3.5,-.3,2.05),(-2.75,-.75,2.15),(-1.5,-2.1,1.95),(-.1,-2.55,1.15),(1.5,-2.1,1.85),(2.75,-.75,2.2),(3.4,-.3,2.5)]
k.tube(curve(R_,14),[.2]*15,FE,seg=5,studs=False,smooth=False)
for s,z in ((-1,2.05),(1,2.5)): k.tube([(s*(3.45+.55*sin(rad(t))*(1-t/500)),-.3,z+.5-.5*cos(rad(t))*(1-t/500)) for t in range(0,361,45)],[.19,.18,.17,.16,.15,.14,.13,.11,.05],FE,seg=4,studs=False,smooth=False)
for x,y,h,l in ((-1.0,.2,2.2,1.3),(.1,.3,2.3,2.0),(1.1,.4,2.0,1.1)): k.tube([(x,y,h-.4),(x*1.2+.2,y+.5,h+l*.5),(x*1.3-.3,y+1.3,h+l)],[.55,.36,.02],W,seg=6,studs=False)
k.group(n,T(0,-2.7,5.8,rx=-3,rz=0,ry=-4))
# the rest of the fence stands out of its back
for y,z in ((-.9,8.2),(.1,9.4),(1.15,8.9),(2.2,9.6),(3.25,8.6),(4.3,7.7)): spear(k,(.12*sin(y*3),y,5.6),(.7*sin(y*2.3),y+.9,z+1.7),.17,FE,head=.42,tip=FL)
k.tube([(-.1,-.7,8.6),(0,.9,8.75),(.1,2.7,8.6),(.1,4.3,7.9)],[.15]*4,FE,seg=4,studs=False,smooth=False); k.tube([(0,-1.6,7.25),(0,.6,7.45),(.05,2.6,7.3),(.1,4.6,6.75),(.3,5.3,6.8)],[.16]*5,FE,seg=4,studs=False,smooth=False)
for s,y,z in ((1,.6,4.6),(-1,2.4,5.2)): spear(k,(s*1.8,y,z-.1),(s*4.3,y-.7,z+1.1),.17,FE,head=.42,tip=FL)
# goo running over the back, tail like torn smoke
runs(k,B,(0,1.6,4.3),[(35,60,-5,1),(75,55,5,.9),(110,60,-12,1.1),(150,60,0,1),(-10,58,10,.9),(190,58,8,.9)],S,r=.36)
limb(k,[(0,4.6,4.4,1.3),(.2,6.0,4.2,.95),(.9,7.2,5.2,.75),(.5,7.6,6.9,.6),(-.7,7.2,8.0,.4),(-1.2,6.6,9.2,.02)],10,W,seg=9); limb(k,[(.7,7.5,6.4,.45),(1.5,7.9,7.2,.36),(1.6,7.6,8.4,.02)],4,S,seg=6,studs=False)
k.nostuds((0,-5.0,5.3),2.2); k.glow(GL); zdone(k,spots=([S,'#ffffff'],.3))
