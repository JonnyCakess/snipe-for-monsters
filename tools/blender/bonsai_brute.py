import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z14 import *
# bonsai that outgrew its pot: pot as hips, roots as claws, one deadwood lance, copper training wire it never got off
k=zsetup('S108_Bonsai_Brute',pitch=.8)
B,D,L,DD,TR,TL,INK,GL,JIN,CU,PT,PD,PK='#6b8f4a','#4a6b34','#9dbb5e','#2f4526','#4a3530','#6d4f42','#160d0c','#ff7a1f','#f2e4c6','#e08a3c','#2f6f8f','#1c4660','#ff9ac4'
# pot, cracked
i=len(k.parts); hb.lathe(k,[(0,-1.3),(2.1,-1.3),(2.5,-1.0),(3.0,.9),(3.4,1.0),(3.4,1.55),(2.6,1.6),(0,1.2)],PT,seg=8,sy=.82,smooth=False); pot=Surf(k.parts[-1]); k.group(i,T(0,.4,3.1,ry=-5)@T(rz=22.5)); pot=Surf(k.parts[-1])
crackline(k,pot,[(-1.3,4.0),(-.7,3.2),(-1.1,2.7),(-.3,1.9)],INK,r=.13); crackline(k,pot,[(-.7,3.2),(.1,2.9),(.4,2.4)],INK,r=.1)
# trunk leaning like a windswept tree
P=[(0,.4,4.0,2.2),(-.5,.3,5.6,2.1),(.1,-.2,7.4,2.45),(.5,-.5,9.1,2.1),(-.2,-.1,10.8,1.2),(-1.9,.3,11.9,.7),(-3.4,.5,12.0,.3)]
p,r=curve(P,11); k.tube(p,[q*(1+(.05 if i%2 else -.03)) for i,q in enumerate(r)],TR,seg=13,smooth=False); tk=Surf(k.parts[-1])
for a in (-130,-50,0,180,60,120):                                         # surface roots over the pot rim
    c,s=cos(rad(a)),sin(rad(a)); k.tube([(c*1.6,.4+s*1.4,5.4),(c*2.6,.4+s*2.1,4.7),(c*3.5,.4+s*2.8,4.3),(c*3.6,.4+s*2.9,3.2)],[.5,.45,.38,.02],TR,seg=5,studs=False,smooth=False)
# face: one ember in a knot hole, bark splits into a slanting maw
hole=[(-1.35,-.1),(-.9,-.75),(0,-.95),(.95,-.6),(1.45,.25),(.7,.45),(0,.3),(-.8,.5)]
decal(k,tk,poly(.25,8.75,hole,6,1.12,2),INK,lift=.1,rings=3); decal(k,tk,poly(.25,8.68,hole,6,.78,2),GL,lift=.2,bulge=.12,rings=3); decal(k,tk,oval(.25,8.6,.24,.95,7),INK,lift=.36)
for a in ([(-1.7,8.6),(-.9,9.5),(.3,9.35),(1.4,10.0),(2.2,9.6)],[(-1.5,9.2),(-.4,10.1),(.8,10.0),(1.7,10.7)]):
    k.tube([tk.at(x,z)[0]+tk.at(x,z)[1]*.18 for x,z in a],[.2,.45,.4,.42,.1],TL,seg=5,studs=False,smooth=False)
mt=lambda t:6.75+.55*t+.35*(1-t*t)+(.18 if int((t+1)*5)%2 else -.1); mb=lambda t:6.1+.55*t-1.05*(1-t*t)
decal(k,tk,grin(1.95,mt,mb,12),INK,lift=.09,rings=3)
teeth(k,tk,[(x,mt(x/1.95)+.1) for x in (-1.5,-1.0,-.5,.05,.55,1.05,1.5)],(.6,1.15,.7,.95,1.35,.7),JIN,r=.3,out=.3,seg=4)
teeth(k,tk,[(x,mb(x/1.95)-.1) for x in (-1.2,-.65,-.05,.5,1.05)],(.7,.95,.6,1.15,.65),JIN,down=False,r=.28,out=.35,seg=4)
# cloud-pruned pads
def pad(x,y,z,w,d,h,rot=(0,0,0),nu=14): 
    k.blob((w,d,h),B,e=.8,ev=.6,nu=nu,nv=5,at=(x,y,z),rot=rot); k.blob((w*.86,d*.86,h*.7),DD,e=.8,nu=10,nv=3,at=(x,y,z-h*.38),rot=rot,studs=False)
pad(-3.9,.5,12.6,4.3,3.6,1.7,(0,-6,0)); pad(.7,.6,12.6,5.0,4.2,2.0,(0,8,0),16); pad(3.6,1.3,10.6,4.0,3.6,1.6,(0,12,0)); pad(-3.1,1.6,9.6,3.2,3.0,1.3,(0,-10,0),12)
k.tube([(0,0,10.6),(.6,.4,12.2)],[.9,.6],TR,seg=6,studs=False,smooth=False); k.tube([(1.2,.4,9.0),(3.4,1.2,10.2)],[.8,.45],TR,seg=6,studs=False,smooth=False); k.tube([(-1.0,.7,8.6),(-2.9,1.5,9.2)],[.6,.35],TR,seg=6,studs=False,smooth=False)
for x,y,z,q in ((-4.4,-1.2,13.0,.6),(1.9,-1.4,13.2,.75),(4.5,-.4,10.9,.6)): blossom(k,T(x,y,z,rx=-20,rz=-10),q,[PK,'#ffd9e8'],'#c21f5c')
# right arm: huge, five root claws
A=[(1.4,-.3,8.4,1.4),(4.2,-.6,8.2,1.35),(5.0,-1.6,5.8,1.2),(4.5,-2.6,3.4,1.25)]; a,q=bark(k,A,7,TR,seg=10,j=.1); 
k.tube(twist(a[2:],[x*1.02+.08 for x in q[2:]],3.2),[.13]*len(a[2:]),CU,seg=4,studs=False) if 0 else None
pp,qq=curve(A,26); k.tube(twist(pp[7:23],[x+.13 for x in qq[7:23]],3.0),[.15]*16,CU,seg=4,studs=False,smooth=False)
h=Vector((4.5,-2.7,3.0))
for u,l,f in ((-150,1.9,.2),(-118,2.5,.0),(-90,2.8,0),(-62,2.5,0),(-25,1.8,.3)): d=Vector((cos(rad(u))*.8,sin(rad(u)),0)); k.tube([h+d*.4,h+d*l*.75+Vector((0,0,-.4)),h+d*l*.95+Vector((0,0,-1.7)),h+d*l*.7+Vector((0,0,-2.95))],[.58,.5,.38,.015],TL if u%60 else TR,seg=5,studs=False,smooth=False)
# left arm: sawn stump, dead white wood splintered to a lance
A=[(-1.3,-.2,7.6,1.2),(-3.6,-.4,7.3,1.0),(-4.5,-1.6,6.2,.9)]; a,q=bark(k,A,5,TR,seg=8,j=.08)
pp,qq=curve(A,20); k.tube(twist(pp[7:19],[x+.12 for x in qq[7:19]],2.2),[.14]*12,CU,seg=4,studs=False,smooth=False)
k.tube([(-4.4,-1.5,6.3),(-4.8,-2.4,5.6),(-4.6,-3.9,4.6),(-5.0,-5.6,4.4)],[.72,.62,.4,.015],JIN,seg=5,studs=False,smooth=False); k.cone((-4.7,-2.4,5.6),(-5.9,-3.6,6.4),.36,JIN,seg=4,smooth=False); k.cone((-4.7,-2.9,5.2),(-3.8,-4.4,3.4),.34,JIN,seg=4,smooth=False)
# root legs out of the broken pot bottom
for s in (1,-1):
    bark(k,[(s*1.5,.0,2.6,1.15),(s*2.7,-.7,2.0,1.0),(s*2.8,-1.1,.7,.85)],4,TR,seg=8,j=.08,seed=5+s); claws(k,(s*2.8,-1.2,.65),(-150,-112,-72,-32),(1.7,2.1,2.1,1.7),.5,TL,h=.25)
    bark(k,[(s*1.4,1.4,2.6,1.0),(s*2.6,2.3,1.6,.8),(s*2.9,2.9,.5,.65)],4,TR,seg=7,studs=False,seed=8+s); claws(k,(s*2.9,2.9,.5),(20 if s>0 else 160,75,120),(1.4,1.6,1.3),.4,TL,h=.2)
k.nostuds((0,-3,7.6),2.5); k.glow(GL); zdone(k,spots=([L,D],.4))
