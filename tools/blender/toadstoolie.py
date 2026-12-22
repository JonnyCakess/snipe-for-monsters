import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_zone import *
k=zsetup('S012_Toadstoolie',pitch=.77)
B,D,CR,CAP,INK,GL,BONE='#ffb347','#b8561a','#ffe3b0','#e8781e','#25100a','#2effd5','#fff0d2'
# the toadstool grows out of its neck and stands up behind the head: gills in front, warty dome behind
n=len(k.parts)
w=lambda a,i:1+(.045*sin(rad(a*7+30)) if 1<i<6 else 0)
hb.lathe(k,[(0,1.7),(1.3,1.55),(2.6,1.05),(3.6,.35),(4.05,-.25),(3.85,-.5),(3.3,-.25),(0,.1)],CAP,seg=24,mod=w); cap=Surf(k.parts[-1])
hb.lathe(k,[(0,-.35),(3.45,-.42),(3.6,-.1),(0,.2)],INK,seg=14,studs=False)
for i in range(17): a=rad(-90+14*(i-8)); k.tube([(cos(a)*1.6,sin(a)*1.6,-.4),(cos(a)*3.72,sin(a)*3.72,-.4)],[.1,.2],CR,seg=4,studs=False)
for a,e,r in ((0,42,.62),(-62,36,.8),(-120,42,.62),(180,40,.7),(30,72,.7),(-140,76,.55),(-92,20,.45),(-25,24,.4)):
    patch(k,cap,(0,0,-1.6),(cos(rad(a))*cos(rad(e)),sin(rad(a))*cos(rad(e)),sin(rad(e))),oval(0,0,2*r,1.8*r,7,p=.8),CR,lift=.2,bulge=.12)
for i in range(9): a=rad(-90+27*(i-4)); k.cone((cos(a)*3.8,sin(a)*3.8,-.25),(cos(a)*4.95,sin(a)*4.95,-.75),.3,INK,seg=5)
k.group(n,T(0,1.35,4.75,rx=-60))
# squat toad: one wide body and head
k.blob((5.0,5.0,3.4),B,e=.8,ev=.8,nu=16,nv=7,at=(0,1.2,2.2),rot=(14,0,0)); 
hb.lathe(k,[(0,-1.55),(1.6,-1.45),(2.55,-.95),(2.95,-.25),(2.9,.35),(2.35,1.05),(1.35,1.5),(0,1.6)],B,seg=26,sy=.78,at=(0,-1.35,3.15)); hd=Surf(k.parts[-1])
# sour mouth: a down-turned slash from ear to ear, snaggle fangs crossing it
top=lambda t:3.12-1.0*abs(t)**2.2; bot=lambda t:2.5-.75*abs(t)**1.8
decal(k,hd,grin(2.45,top,bot,14),INK,lift=.05,rings=2)
for f,r in ((top,.17),(bot,.2)):
    P=[]
    for i in range(13): t=-1+i/6; p,m=hd.at(2.5*t,f(t)); P.append(p+m*.05)
    k.tube(P,[.07]+[r]*11+[.07],D,seg=6,studs=False)
teeth(k,hd,[(2.45*t,bot(t)) for t in (-.78,-.5,-.2,.12,.42,.76)],[1.5,.55,.72,.55,1.05,.7],BONE,down=False,r=.27,out=.3)
teeth(k,hd,[(2.45*t,top(t)) for t in (-.63,-.34,-.06,.27,.6,.88)],[.5,.62,.42,.55,.7,.4],BONE,r=.18,out=.16)
for x in (.32,): decal(k,hd,oval(x,3.5,.2,.3,8,tilt=-30),INK,lift=.04,mirror=True)
# the one eye: a turret with a heavy lid
k.blob((2.7,2.2,2.2),B,e=.9,nu=16,nv=7,at=(0,-1.6,4.95),studs=False)
k.eye((0,-2.5,4.95),(1.95,1.25),GL,INK,mirror=False,slit=.13,rim=1.16,nu=14)
k.slab([(-1.75,1.35),(-.7,1.25),(0,.85),(.7,1.25),(1.75,1.35),(1.4,.5),(0,-.08),(-1.4,.5)],.75,D,bevel=.12,at=(0,-2.72,5.2),rot=(-16,0,0),studs=False)
k.blob((2.7,2.0,1.9),D,e=.85,nu=14,nv=4,z0=.25,at=(0,-1.5,5.1),studs=False)
for x,z,l in ((-.8,5.85,.8),(0,6.0,1.1),(.8,5.85,.8)): k.cone((x,-1.5,z-.15),(x*1.4,-1.3,z+l),.26,INK,seg=5)
# swollen throat, veined
k.blob((3.0,1.9,2.0),CR,e=.95,nu=14,nv=7,at=(0,-2.35,1.55),studs=False); th=Surf(k.parts[-1])
for a in (-62,-90,-118): wrap(k,th,(0,-2.35,1.55),[(cos(rad(a))*1.0,sin(rad(a)),z) for z in (.55,.1,-.4)],D,r=.08)
# splayed arms, folded hind legs
k.tube([(2.0,-.6,2.3),(3.3,-1.3,2.2),(3.1,-2.0,1.1),(3.1,-2.5,.35)],[.8,.62,.5,.5],B,seg=9,mirror=True)
k.blob((1.9,3.4,2.4),B,e=.75,nu=14,nv=7,at=(2.75,2.2,1.75),rot=(28,0,-24),mirror=True)
k.tube([(3.2,3.3,.8),(3.5,2.0,.5),(3.6,1.0,.35)],[.5,.5,.45],B,seg=8,mirror=True,studs=False)
for x,y,yaw,s in ((3.1,-2.5,18,1),(3.65,.8,26,1.05)):
    k.blob((1.2*s,1.0*s,.6),D,e=.7,nu=12,nv=5,at=(x,y,.32),studs=False,mirror=True)
    for u in (-42,-12,20,48): q=rad(-90+u+yaw); c,z=cos(q),sin(q); k.tube([(x,y,.35),(x+c*1.3*s,y+z*1.3*s,.26)],[.24,.22],D,seg=5,studs=False,mirror=True); k.cone((x+c*1.25*s,y+z*1.25*s,.3),(x+c*1.85*s,y+z*1.85*s,.02),.17,INK,seg=5,mirror=True)
k.nostuds((0,-3.4,2.9),2.0); k.glow(GL); zdone(k)
