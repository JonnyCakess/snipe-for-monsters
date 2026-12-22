import sys; sys.path.insert(0,__file__.rsplit("/",1)[0])
from helpers_z7 import *
k=zsetup('S049_Snowpuff',pitch=.78)
B,S,ICE,ID,INK,GL,WD,WL='#f4f9ff','#b4cfec','#a9dcf7','#5f9fd0','#0c1526','#ff3b1f','#1f2638','#3d4a66'
# avalanche on legs: cracked snow slabs over a black hollow, dead branches for limbs
def slab7(*a,**q): o=crust(*a,**q); tone(k,o,S,lambda c,n:n.z<.25); return o
k.blob((7.6,5.8,3.4),S,e=.7,ev=.7,nu=20,nv=8,at=(0,.9,2.6))
slab7(k,4.5,1.7,B,(0,.3,4.0),rot=(-5,-5,20),seed=3,sy=.86,seg=17)
slab7(k,3.5,1.6,B,(.55,1.1,5.25),rot=(-9,7,0),seed=5,sy=.86,seg=14)
slab7(k,2.3,1.5,B,(-.45,1.8,6.45),rot=(-14,-9,40),seed=8,sy=.9,seg=11)
for x,y,z,l,r,dx in ((-.3,1.7,6.9,1.9,.55,-.35),(.5,2.1,6.8,1.2,.42,.6),(-1.2,2.2,6.7,1.0,.4,-.7),(2.9,1.6,5.6,1.2,.45,.7),(-3.4,1.4,4.4,1.2,.45,-.8)): k.crystal((x,y,z-.3),(x+dx,y+.6,z+l),r,ICE if l>1.1 else ID,neck=.45)
# the hollow
k.blob((6.0,2.8,3.1),INK,e=.8,ev=.8,nu=20,nv=9,at=(0,-1.9,2.55),studs=False); fc=Surf(k.parts[-1])
slab7(k,3.7,1.15,B,(0,-1.0,.85),rot=(7,2,0),seed=11,sy=.8,seg=15,j=.12)
E_=[(-.78,.0),(-.3,-.32),(.35,-.3),(.8,.42),(.1,.22)]
blade(k,fc,1.22,2.72,E_,GL,'#451018',s=.98,rim=1.22,slit=(.13,.5),tilt=8)
blade(k,fc,0,2.98,[(0,-.42),(.27,0),(0,.42),(-.27,0)],GL,'#451018',s=1.0,rim=1.3,mirror=False,slit=(.1,.5))
# icicle bars from the overhang, stumps from below
for x,l,r in ((-3.05,2.0,.34),(-2.45,2.7,.42),(-1.95,1.0,.26),(-.62,.5,.18),(.62,.62,.2),(2.0,1.2,.27),(2.5,2.3,.4),(3.1,1.5,.32),(-1.2,.45,.2),(1.2,.4,.2)):
    y=-3.55+.1*x*x*.9; icicle(k,(x,y+.15,3.65),l,r,ICE if l>.6 else B,lean=(x*.03,-.25))
for x,l,r in ((-2.1,.9,.32),(-1.45,1.35,.36),(-.75,.8,.28),(-.05,.95,.3),(.65,.7,.27),(1.3,1.25,.36),(2.0,.8,.3)):
    y=-3.45+.13*x*x; icicle(k,(x,y,1.15),-l,r,ICE if abs(x)>.7 and l>1 else '#e8f7ff',lean=(x*.05,-.3))
# dead branch antlers, frozen
for s,q in ((1,1),(-1,.82)):
    limb(k,[(s*2.6,.2,4.2,.5),(s*4.0,-.2,5.0,.4),(s*4.7,-.7,6.3*q+.4,.28),(s*4.3,-1.2,7.8*q,.03)],6,WD,seg=6,studs=False,smooth=False)
    k.tube([(s*4.15,-.25,5.1),(s*5.3,-.5,5.5),(s*6.0,-1.0,6.3)],[.28,.2,.02],WD,seg=5,studs=False,smooth=False)
    if s>0: k.tube([(4.68,-.75,6.4),(5.4,-.6,7.3)],[.2,.02],WD,seg=5,studs=False)
    for x,z,l in ((3.5,4.75,1.0),(4.9,5.3,1.2),(5.4,5.5,.7)): icicle(k,(s*x,-.35,z-.15),l,.17,ICE,seg=4)
# six branch legs with rime cuffs
for hx,hy,kx,ky,fx,fy,h in ((2.7,-1.6,4.6,-2.7,4.5,-4.5,3.1),(3.2,.9,5.4,.8,6.0,.2,3.2),(2.7,3.0,4.3,4.2,4.8,5.0,2.9)):
    limb(k,[(hx,hy,2.4,.72),(kx,ky,h,.58),((kx+fx)/2+.2,(ky+fy)/2,1.6,.4),(fx,fy,.4,.4)],6,WD,seg=7,studs=False,smooth=False,mirror=True)
    k.crystal((kx-.1,ky,h-.1),(kx+.5,ky+.3,h+1.1),.34,ICE,seg=4,neck=.4,mirror=True)
    crust(k,.85,.55,B,(kx*.93,ky*.95,h+.42),rot=(0,14,0),seg=8,seed=4,mirror=True,studs=False)
    a0=math.degrees(math.atan2(fy-hy*.4,fx))
    for u in (-48,0,46): a=rad(a0+u); d=Vector((cos(a),sin(a),0)); f=Vector((fx,fy,.4)); k.tube([f,f+d*.85+Vector((0,0,.3)),f+d*1.7-Vector((0,0,.38))],[.32,.24,.015],WD,seg=5,studs=False,smooth=False,mirror=True)
k.nostuds((0,-3.4,2.6),1.8); k.glow(GL); zdone(k,spots=([S,ICE],.25))
