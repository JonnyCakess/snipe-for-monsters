import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z16 import *
# hunting owl mantling over a broken temple column, head wrenched round, mouth torn along both edges of its face disc
k=zsetup('S124_Halo_Owl',pitch=.94)
P,P2,PL,PM,E='#ffa6d2','#d65f9e','#4a1540','#2a0c28','#3ff0d8'
column(k,(0,.3,0),2.5,2.5,flutes=9,broken=.35,seed=3)
k.box((6.6,6.2,.6),MARB2,bevel=.12,at=(0,.3,.1),rot=(0,0,6),only=('-y','+x','-x','+z'))
# body
k.blob((5.4,4.6,6.4),P,e=.75,nu=20,nv=9,at=(0,.4,6.4),rot=(-6,0,0),taper=.95); b=Surf(k.parts[-1])
for z,m,o in ((7.4,4,0),(6.3,5,.5),(5.2,4,0)):                                         # breast scallops
    for i in range(m):
        a=-90+(i-(m-1)/2)*24; p,n=b.out((0,.4,z),pit(a,0)); lath(k,p+n*.02+Vector((0,0,.5)),p+n*.4-Vector((0,0,.95)),1.05,.3,[P2,PL],side=(-n.y,n.x,0),neck=.55,tip=0,root=.7)
# legs: feathered thighs, gilded talons sunk in the marble
for s in (1,-1):
    k.blob((2.2,2.5,2.7),P2,e=.75,nu=12,nv=6,at=(s*1.35,-.5,4.1)); k.tube([(s*1.4,-.8,3.3),(s*1.45,-1.0,2.7)],[.6,.55],GOLD2,seg=7,studs=False,smooth=False)
    for w,l in ((-42,1.7),(0,2.0),(42,1.7)):
        d=Vector((sin(rad(w+s*12)),-cos(rad(w+s*12)),0)); c=Vector((s*1.45,-1.0,2.75)); k.tube([c,c+d*l*.55+Vector((0,0,.35)),c+d*l-Vector((0,0,.15))],[.5,.45,.38],GOLD,seg=5,studs=False,smooth=False); q=c+d*l; k.tube([q+Vector((0,0,.1)),q+d*.55-Vector((0,0,.35)),q+d*.45-Vector((0,0,1.35))],[.36,.28,.012],INK,seg=4,studs=False,smooth=False)
# mantled wings: a tent of blades
for s in (1,-1):
    limb(k,[(s*2.0,.8,8.2,1.0),(s*4.0,1.0,9.8,.85),(s*6.0,.1,9.3,.6),(s*6.9,-.9,8.3,.35)],6,P,seg=9)
    L=[]
    for i in range(8):
        t=i/7; r0=Vector((s*(2.3+4.4*t),.9-1.6*t*t,9.0+.6*sin(pi*t)-.5*t)); L.append((r0,Vector((s*(3.0+5.0*t),1.7-3.6*t,3.0+3.2*t**2.2-(.5 if i%2 else 0)))))
    quills(k,L,1.55,[[P2,PL,PM],[P,P2,PL]],side=(1,-.35*s,0),t=.3,neck=.78,tip=-.4*s,root=.75)
    for i in range(5):
        t=i/4; r0=Vector((s*(2.7+3.6*t),.45-1.4*t*t,9.4-.3*t)); lath(k,r0,r0+Vector((s*.5,-.35,-2.6)),1.5,.3,[P,P2],side=(1,-.35*s,0),neck=.6,tip=0,root=.8)
    k.cone((s*4.0,.7,10.2),(s*4.6,.0,12.0),.4,GOLD,mid=(s*4.0,.4,11.2),seg=5,smooth=False)
for i in range(5): a=(i-2)*13; lath(k,(sin(rad(a))*1.0,2.3,4.4),(sin(rad(a))*4.2,3.9,1.1+.12*i*(4-i)*-1+.4),1.3,.25,[P2,PL,PM],side=(1,0,0),tip=0)
# head
n=len(k.parts)
k.blob((5.6,4.4,4.8),P,e=.78,ev=.75,nu=22,nv=10); h=Surf(k.parts[-1])
lobe=[(0,1.05),(.55,1.6),(1.35,1.85),(2.05,1.45),(2.35,.55),(2.15,-.55),(1.55,-1.35),(.8,-1.75),(.2,-1.35),(0,-.9)]
for s in (1,-1): decal(k,h,poly(0,0,[(s*x*1.07,z*1.07) for x,z in lobe],sub=2),GOLD2,lift=.06,centre=(s*1.1,0)); decal(k,h,poly(0,0,[(s*x*.95+s*.06,z*.95) for x,z in lobe],sub=2),PL,lift=.15,centre=(s*1.1,0))
for s in (1,-1):                                                                      # W mouth: teeth hang along the lower rim of both lobes
    M_=[(2.12,-.35),(1.78,-.95),(1.3,-1.35),(.8,-1.55),(.3,-1.2)]
    decal(k,h,[(s*x,z) for x,z in ((2.3,-.1),(2.25,-.7),(1.7,-1.55),(.85,-1.95),(.1,-1.5),(.1,-.95),(.75,-1.05),(1.35,-.75),(1.85,-.2))],PM,lift=.22)
    teeth(k,h,[(s*x*.98,z+.42) for x,z in M_],[.8,1.05,.75,1.2,.7],WHITE,r=.2,seg=4,out=.42,base=0,smooth=False)
    k.eye((s*1.12,-1.95,.45),(1.6,1.2),E,INK,yaw=s*20,pit=0,slit=.2,mirror=False,rim=1.25)
    k.slab([(s*x,z) for x,z in [(-.05,-.25),(1.2,.0),(2.5,.95),(3.9,2.9),(2.2,2.0),(1.0,1.15),(-.05,.55)]][::s],.6,P2,bevel=.1,at=(0,-2.38,.74),rot=(-6,0,s*17),studs=False)
    lath(k,(s*1.6,-.6,1.9),(s*3.7,.6,5.2),1.3,.5,[P2,PL,PM],side=(1,0,-.6*s),neck=.5,tip=0,root=.8)
k.tube([(0,-2.1,.35),(0,-3.0,-.05),(0,-3.1,-.9),(0,-2.55,-1.75)],[.5,.55,.38,.012],GOLD,seg=6,studs=False,smooth=False)
# the halo: a gilded trap ring, sprung open, spiked, rammed behind the skull
i=len(k.parts); R_=3.7; hb.lathe(k,[(R_-.32,-.2),(R_+.32,-.2),(R_+.32,.2),(R_-.32,.2)],GOLD,seg=22,a0=-62,a1=236,loop=True,studs=False,smooth=False)
for a in range(-50,235,26): c,s_=cos(rad(a)),sin(rad(a)); L=1.5 if (a+50)//26%2 else .85; k.cone((c*(R_+.2),s_*(R_+.2),0),(c*(R_+L),s_*(R_+L),0),.36,GOLD2 if L<1 else GOLD,seg=4,smooth=False)
for a in (0,180,90): c,s_=cos(rad(a)),sin(rad(a)); k.tube([(c*1.5,s_*1.5,0),(c*R_,s_*R_,0)],[.3,.24],GOLD2,seg=5,studs=False,smooth=False)
k.group(i,T(0,1.2,.3,rx=90))
k.group(n,T(0,-1.6,10.0,rx=8,ry=17,rz=0,s=1.05))
k.nostuds((0,-4,9.8),2.6); k.glow(E); zdone(k)
