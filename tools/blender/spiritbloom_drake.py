import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z14 import *
# long wingless drake wound round the cherry tree it strangled; mane of petals, lower jaw split in two
k=zsetup('S111_Spiritbloom_Drake',pitch=.8)
B,D,DD,L,INK,GL,PK,PD,PL,W,BE='#7df9ff','#2fb4d0','#175a7a','#d8feff','#0c1826','#ff8a1f','#ff7fc0','#c22f7c','#ffd3e8','#fffaf0','#effcff'
# dead cherry trunk
bark(k,[(.2,1.0,-.1,2.3),(-.1,1.0,1.4,1.55),(.3,1.1,3.6,1.3),(-.1,1.0,6.0,1.2),(.1,1.2,7.6,1.25)],8,BARK,seg=9,studs=False)
for a in range(20,380,60): c,s=cos(rad(a)),sin(rad(a)); k.tube([(c*1.1,1+s*1.1,.9),(c*2.4,1+s*2.4,.5),(c*3.7,1+s*3.7,.02)],[.65,.48,.02],BARK,seg=5,studs=False,smooth=False)
for a,l in ((0,1.3),(70,2.0),(140,1.2),(210,1.7),(290,1.0)): c,s=cos(rad(a)),sin(rad(a)); k.cone((c*.8,1.2+s*.8,7.2),(c*.95,1.2+s*.95,7.5+l),.5,BARK2,seg=4,smooth=False)
br=[Vector(v) for v in ((-.6,1.4,6.4),(-2.6,2.0,7.6),(-3.3,1.9,9.3),(-4.9,2.2,10.3))]; k.tube(br,[.6,.45,.34,.02],BARK,seg=6,studs=False,smooth=False); k.tube([br[1],(-4.2,1.6,7.7),(-5.2,1.3,8.5)],[.36,.26,.02],BARK,seg=5,studs=False,smooth=False)
for x,y,z,q,z_ in ((-3.5,1.3,9.5,1.0,-10),(-4.5,1.2,8.1,.85,-25),(-4.9,1.9,10.3,.7,10)): blossom(k,T(x,y-.2,z,rx=-15,rz=z_),q,[PD,PK,PL],'#ffe14d')
# body helix
C=Vector((.1,1.0,0)); H=[]
def hx(a,R_,z,r): return (C.x+R_*cos(rad(a)),C.y+R_*sin(rad(a)),z,r)
PP=[(6.9,3.4,3.6,.12),(5.6,3.6,2.1,.5)]+[hx(a,R_,z,r) for a,R_,z,r in ((40,3.9,1.3,.85),(-10,3.2,1.5,1.1),(-60,3.05,1.9,1.25),(-110,3.0,2.4,1.3),(-160,2.95,3.0,1.35),(-210,2.95,3.7,1.4),(-260,3.0,4.5,1.4),(-310,3.0,5.2,1.4),(-360,2.9,5.9,1.35),(-405,2.6,7.2,1.25))]+[(.9,1.6,9.6,1.15),(.3,-.4,10.4,1.1),(0,-1.9,9.7,1.1)]
N=34; p,r=curve(PP,N); o=k.tube(p,r,B,seg=10); bd=Surf(o)
# pale belly bands on the side that hugs the tree; dorsal blades outside
def frame(i): t=(p[min(i+1,N)]-p[max(i-1,0)]).normalized(); c=Vector((C.x,C.y,p[i].z)); u=p[i]-c; u=(u-t*u.dot(t)).normalized(); return t,u
tone(k,o,D,lambda c,n:n.z<-.45)
for i in range(3,N-3,2):
    t,u=frame(i); up=(u*.75+Vector((0,0,.75))) if i<26 else Vector((u.x*.3,.9 if i<30 else .6,.8 if i>27 else .4)); up=(up-t*up.dot(t)).normalized(); b=p[i]+up*r[i]*.85
    petal(k,b,b+up*(1.25 if i%4==1 else .95)-t*-.0+(-t)*.9,1.0,[DD,PK if i%4==1 else D,PL if i%4==1 else L],side=tuple(t),th=.13)
# tail bloom: mace of blades
t,_=frame(1); i=len(k.parts); blossom(k,T(0,0,0,s=1),1.7,[PD,PK,PL],GL,n=5,lift=.45); q=(p[0]-p[1]).normalized(); k.group(i,Matrix.Translation(p[0]+q*.1)@(-q).to_track_quat('Y','Z').to_matrix().to_4x4())
k.cone(tuple(p[0]),tuple(p[0]+q*2.0),.32,INK,seg=5,smooth=False)
# legs: two grip the trunk low, two reach out in front
for i,s in ((13,1),(20,-1)):
    t,u=frame(i); a=p[i]+u*r[i]*.5; e=a+u*1.5+Vector((0,0,.6)); f=e+t*s*1.0+u*.35+Vector((0,0,-1.5)); limb(k,[(*a,.75),(*e,.52),(*f,.4)],4,B,seg=7,studs=False)
    for w in (-40,0,40): d=(Matrix.Rotation(rad(w),3,'Z')@(u+t*s*.4)).normalized(); k.tube([f,f+d*.8+Vector((0,0,.15)),f+d*1.2+Vector((0,0,-.75))],[.3,.24,.012],INK,seg=4,studs=False,smooth=False)
for s in (1,-1):
    f=Vector((s*3.0,-3.0,7.6 if s>0 else 8.6)); limb(k,[(s*.6,-.3,9.7,.85),(s*2.7,.2,9.0,.6),(*f,.42)],5,B,seg=8,studs=False)
    for u in (-.7,-.1,.5): k.tube([f,f+Vector((u*.8,-.9,.35)),f+Vector((u*1.2,-1.6,-.9))],[.32,.27,.012],INK,seg=4,studs=False,smooth=False)
# head
n=len(k.parts)
S=[(1.4,[(0,1.2),(1.0,1.0),(1.35,0),(.9,-.6),(0,-.7)]),(-.2,[(0,1.6),(1.35,1.3),(1.85,.1),(1.2,-.7),(0,-.75)]),(-1.6,[(0,.95),(1.05,.7),(1.4,-.1),(1.0,-.7),(0,-.7)]),(-3.2,[(0,.45),(.75,.35),(1.0,-.2),(.75,-.65),(0,-.65)]),(-4.3,[(0,.55),(.55,.4),(.75,-.1),(.5,-.55),(0,-.6)])]
loft(k,S,[B,D],pick=lambda r,i,q:int(i>=3)); hd=Surf(k.parts[-1])
for s in (1,-1):
    k.eye((s*1.18,-1.35,.62),(1.05,.72),GL,INK,yaw=s*40,tilt=s*-26,pit=14,slit=.2,mirror=False)
    k.tube([(s*.25,-2.3,.75),(s*.95,-1.95,1.2),(s*1.75,-1.0,1.6),(s*2.6,.3,1.9)],[.2,.36,.34,.02],DD,seg=5,studs=False,smooth=False)
    k.blob((.34,.5,.24),INK,e=1,nu=6,nv=3,at=(s*.42,-4.05,.5),rot=(10,s*20,0),studs=False)
    # thorny bark horns, short fork
    k.tube([(s*.7,.1,1.3),(s*1.3,1.0,2.4),(s*1.5,2.4,3.0),(s*2.2,3.5,4.1)],[.42,.36,.27,.015],BARK,seg=5,studs=False,smooth=False); k.cone((s*1.45,1.7,2.7),(s*2.6,1.5,3.7),.26,BARK,seg=4,smooth=False)
    k.tube([(s*.75,-3.9,-.05),(s*2.1,-4.6,.3),(s*3.3,-3.8,-.6),(s*3.6,-2.8,.5),(s*4.4,-2.3,.2)],[.22,.18,.15,.11,.012],PK,seg=4,studs=False,smooth=False)
    for j,(y,l) in enumerate(((-4.1,.75),(-3.6,1.25),(-3.0,.6),(-2.4,.95),(-1.8,.55),(-1.2,.8))): w=.55+.4*min(1,(-y-1)/-3+1.0)*.9; k.cone((s*w,y,-.45),(s*w*1.06,y-.08,-.5-l),.2,W,seg=4,smooth=False)
    # split mandible: each half swings out on its own
    i=len(k.parts); k.tube([(0,0,0),(s*.25,-1.6,-.15),(s*.1,-3.0,.05),(-s*.15,-3.9,.6)],[.62,.5,.4,.02],D,seg=6,studs=False,smooth=False)
    for y,l in ((-.8,.7),(-1.5,1.05),(-2.2,.7),(-2.9,.95)): k.cone((-s*.05+s*.15,y,.25),(-s*.25,y-.1,.35+l),.19,W,seg=4,smooth=False)
    k.group(i,T(s*.75,.0,-.75,rx=24,rz=s*20))
# mane of petals: three rows round the skull
for (y,z,m,l,w,c) in ((.6,.3,9,2.6,1.5,[D,B,L]),(1.2,.3,10,3.5,1.7,[PD,PK,PL])):
    for j in range(m): a=-42+264*j/(m-1); c_,s_=cos(rad(a)),sin(rad(a)); b=Vector((c_*1.2,y,z+s_*.95)); petal(k,b,b+Vector((c_*l*.8,1.7 if c[0]==D else 1.5,s_*l*.8)),w,c,side=(-s_,0,c_),bow=(0,.3,0),th=.13)
k.blob((2.0,2.0,1.1),INK,e=.8,nu=10,nv=4,at=(0,-.5,-.75),studs=False)
i=len(k.parts); k.tube([(0,-.6,-.8),(0,-2.0,-1.25),(.15,-3.0,-1.0),(-.1,-4.2,-1.5)],[.4,.42,.28,.015],GL,seg=5,studs=False,smooth=False); paint(k,i,['#ffd9a0',GL,PD],5)
k.group(n,T(0,-2.0,9.4,rx=12,rz=-10,s=1.05))
k.nostuds((0,-4,10),1.8); k.glow(GL); zdone(k,spots=([L,D],.3))
