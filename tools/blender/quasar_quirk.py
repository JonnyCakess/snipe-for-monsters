import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z18 import *
k=zsetup('S141_Quasar_Quirk',pitch=.74)
B,BL,BD,NV,VI,EY,W,GO='#6bff8f','#dcffe4','#1fae6a','#173a3a','#6a3fd0','#ff3dbb','#f4fff6','#ffd23a'
# a core that eats light through a shutter; three stalks keep watch, a beam shoots out of each pole
C=Vector((0,0,5.5))
k.blob((4.9,4.6,4.7),B,e=.95,ev=.85,nu=18,nv=9,at=C); S=Surf(k.parts[-1])
iris(k,T(0,-2.4,5.65,rx=-4),1.78,1.05,7,[NV,'#2f7a6d'],INK,EY,edge=W,rim=(1.66,2.2,.32,BD))
for i in range(8): a=360*i/8+10; p=Vector((2.1*cos(rad(a)),-2.5,5.65+2.1*sin(rad(a)))); k.cone(tuple(p),(p.x*1.42,p.y-.35,5.65+(p.z-5.65)*1.42),.27,INK,seg=4,smooth=False)
# accretion disc: a saw that never stops, tipped
DM=T(0,.0,4.1,rx=15,ry=-13)
orbit(k,DM,[(2.35,2.72,.4,VI),(2.8,3.78,.5,W),(3.86,4.08,.3,VI)],seg=20,seed=3,nib=0)
for i in range(12): a=30*i; q=lambda r,b,z=0:DM@Vector((r*cos(rad(b)),r*sin(rad(b)),z)); V=[q(3.9,a-11,.12),q(3.9,a+11,.12),q(4.75,a+17,0),q(3.9,a-11,-.12),q(3.9,a+11,-.12)]; k.mesh(V,[(0,1,2),(4,3,2),(0,2,3),(1,4,2),(0,3,4,1)],(VI,EY)[i%2],studs=False,smooth=False)
# beams
gem(k,(0,.1,3.9),(0,.0,.15),1.05,[NV,BD,B,W],seg=6,neck=.35); 
gem(k,(0,1.1,7.0),(0,2.3,13.2),.72,[NV,BD,B,W],seg=6,neck=.55)
for x,y,l,d in ((.75,1.2,3.0,.35),(-.75,1.2,3.6,-.32),(.3,1.7,2.4,.1)): gem(k,(x,y,6.9),(x+d*l*.7,y+l*.45,6.9+l),.42,[NV,BD,W],seg=5,neck=.5)
# three spear legs
for a,rr in ((-50,1.0),(-130,1.06),(90,.95)):
    d=Vector((cos(rad(a)),sin(rad(a)),0)); f=d*3.55*rr; limb(k,[tuple(d*1.1+Vector((0,0,4.0)))+(.62,),tuple(d*2.6+Vector((0,0,3.45)))+(.52,),tuple(d*3.45*rr+Vector((0,0,2.6)))+(.55,),tuple(f+Vector((0,0,1.1)))+(.42,)],5,B,seg=8)
    k.tube([f+Vector((0,0,1.45)),f+Vector((0,0,1.1)),f+d*.15+Vector((0,0,.0))],[.64,.56,.02],INK,seg=6,studs=False,smooth=False); k.crystal(d*3.2*rr+Vector((0,0,2.8)),d*4.2*rr+Vector((0,0,4.1)),.36,NV,seg=4,neck=.35)
# three stalks, three moods
for P,s,look,h in (([(0,.2,7.2,.72),(.35,.7,8.6,.52),(-.35,.2,9.9,.44),(0,-.7,10.7,.5)],1.12,0,0),([(-1.3,-.1,6.9,.66),(-2.7,.3,8.0,.48),(-3.2,-.4,9.0,.4),(-2.8,-1.3,9.3,.44)],.95,14,1),([(1.3,-.1,6.9,.66),(2.6,.5,7.5,.48),(3.5,-.2,8.0,.4),(3.2,-1.3,8.2,.44)],.86,-16,2)):
    p,r=curve(P,9); k.tube(p,r,B,seg=9); bands(k,p,r,[3.5,6],NV,w=.16,lift=.08,seg=9)
    n=len(k.parts); k.blob((2.1,2.0,1.95),B,e=.85,nu=12,nv=7); k.blob((2.2,1.5,2.05),NV,e=.8,nu=9,nv=4,at=(0,.55,.12),studs=False)
    cyc(k,(0,-.86,-.02),1.42,1.2,EY,INK,pit=2,core=GO,rim=1.24,nu=10)
    k.slab([(-1.25,.95),(-.95,.2),(0,-.1),(.95,.2),(1.25,.95),(.6,.75),(0,1.0),(-.6,.75)],.9,NV,bevel=.07,at=(0,-.8,.5),rot=(-10,(0,9,-9)[h],0),studs=False)
    for x,l in ((-.85,1.2),(.85,1.2),(0,1.5)) if h==0 else ((-.8,1.3),(.8,1.3)): k.crystal((x,-.1,.7),(x*1.75,.7,.7+l),.3,VI,seg=4,neck=.35)
    for x in (-.55,0,.55)[:3-2*(h>0)]: k.cone((x,-.75,-.72),(x*1.3,-1.0,-1.4-.25*(x==0)),.19,INK,seg=4,smooth=False)
    k.group(n,T(*P[-1][:3],rx=8,ry=(0,8,-10)[h],rz=look,s=s)@T(0,-.35,.25))
for d,r_ in ((pit(-28,34),.36),(pit(200,30),.3),(pit(25,20),.42),(pit(130,25),.45),(pit(80,40),.4)): patch(k,S,C,d,oval(0,0,2*r_,2.2*r_,7),BD,lift=.06); patch(k,S,C,d,oval(0,0,.9*r_,1.0*r_,5),W,lift=.12)
k.nostuds((0,-2.6,5.6),2.0); k.glow(EY); zdone(k,spots=([BL,BD],.35,lambda c,src:src==B))
