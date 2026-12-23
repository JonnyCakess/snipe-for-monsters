import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z16 import *
from helpers_z14 import loft
# griffin with a shoebill's clog of a beak: saw-cut seam, wings of thunderbolts, gilded forelimbs
k=zsetup('S126_Storm_Griffin',pitch=1.03)
B,B2,N,NL,H,H2,E='#8fb8ff','#4f7ad8','#17244e','#dbe8ff','#6d6a78','#34323f','#ffb01f'
k.blob((4.6,4.6,4.8),B,e=.75,nu=18,nv=8,at=(0,-1.0,6.0),rot=(-18,0,0)); ch=Surf(k.parts[-1])
k.blob((3.8,4.4,3.8),B2,e=.75,nu=16,nv=7,at=(0,2.7,5.2),rot=(8,0,0))
# ruff: three rows of storm feathers down the chest
for z,m,w,c in ((7.9,7,1.5,[N,B2]),(7.0,6,1.4,[B2,NL])):
    for i in range(m): a=-90+(i-(m-1)/2)*27; p,q=ch.out((0,-1.0,z-.8),pit(a,8)); lath(k,p+Vector((0,0,.7)),p+q*.75-Vector((0,0,1.7)),w,.35,c,side=(-q.y,q.x,0),neck=.5,tip=0,root=.7)
# forelegs: gilded eagle feet, one lifted to strike
for s in (1,-1):
    f=Vector((s*2.2,-2.6,.75)) if s>0 else Vector((-3.0,-4.6,3.0))
    limb(k,[(s*1.8,-1.7,5.6,1.3),(s*2.5,-1.6 if s>0 else -2.4,3.8,.95),(*f,.5)],4,B,seg=8); k.tube([f.lerp(Vector((s*2.5,-2,3.8)),.45),f],[.62,.5],GOLD2,seg=6,studs=False,smooth=False)
    for w,l in ((-42,1.5),(0,1.8),(42,1.5),(180,1.0)):
        d=Vector((sin(rad(w)),-cos(rad(w)),0)); up=Vector((0,0,.4)); c=f-Vector((0,0,.2)); m=c+d*l*.75+up*(1 if s>0 else 2.2); e=c+d*l*1.55; e.z=.03 if s>0 else c.z-.55
        k.tube([c,m],[.45,.4],GOLD,seg=5,studs=False,smooth=False); k.tube([m-d*.15,m+d*l*.4+Vector((0,0,-.1)),e],[.42,.32,.012],INK,seg=4,studs=False,smooth=False)
    limb(k,[(s*1.5,3.1,5.0,1.6),(s*2.2,2.0,3.3,1.05),(s*2.1,3.9,2.0,.6),(s*2.1,3.4,.6,.6)],5,B2,seg=8); clawfoot(k,(s*2.15,3.0,.5),(1.7,2.0,1.0),N,INK,n=3,l=.8,r=.28,mirror=False,nu=10,nv=5,studs=False)
# tail: whip ending in a bolt
limb(k,[(0,4.4,5.4,.7),(.6,5.8,5.0,.45),(1.2,6.6,6.3,.36),(1.0,6.4,7.8,.3)],7,B2,seg=7,studs=False); bolt(k,(1.0,6.4,7.6),(1.8,6.8,10.4),.55,[E,E,'#fff0b0'],amp=.17)
# storm plates on the back
for y,z,l in ((.9,8.0,1.9),(2.1,7.2,1.7),(3.3,6.8,1.3)): lath(k,(0,y,z-.6),(0,y+1.1,z+l),1.6,.7,[N,GOLD2],side=(0,1,.2),neck=.55,tip=-.4,root=.9)
# wings: arm + thunderbolt primaries, gold shin on the leading edge
for s in (1,-1):
    A_=[Vector((s*1.7,.0,7.6)),Vector((s*3.9,.7,9.2)),Vector((s*5.6,.5,11.6))]
    limb(k,[(*A_[0],1.0),(*A_[1],.75),(*A_[2],.35)],5,B,seg=8); limb(k,[(s*3.7,.2,9.2,.35),(s*4.7,.2,10.4,.42),(s*5.9,.1,12.2,.02)],4,GOLD,seg=5,studs=False,smooth=False)
    for i in range(7):
        t=i/6; q=t*2; r0=A_[int(min(q,1.99))].lerp(A_[int(min(q,1.99))+1],min(1,q-int(min(q,1.99)))); an=rad(-28+92*t); l=(3.0,3.7,4.3,4.9,5.2,5.0,4.2)[i]; d=Vector((s*cos(an),.35,sin(an))); u=Vector((-s*sin(an),0,cos(an)))
        a=r0+d*l*.5-u*.28; b=r0+d*l*.46+u*.3                                          # each feather breaks like a bolt
        lath(k,r0,r0+d*l*.62-u*.3,1.35,.3,[N,B2],side=tuple(u),neck=.85,tip=0,root=.8); lath(k,b,r0+d*l+u*.15,1.15,.26,[B2,NL,E],side=tuple(u),neck=.45,tip=0,root=.95)
    for i in range(4): t=i/3; r0=A_[0].lerp(A_[1],.3+.7*t)+Vector((0,-.45,0)); an=rad(-35+60*t); d=Vector((s*cos(an),.1,sin(an))); lath(k,r0,r0+d*2.1,1.3,.35,[B,B2],side=(-s*sin(an),0,cos(an)),neck=.5,tip=0,root=.8)
# neck, head
limb(k,[(0,-1.8,7.2,1.7),(0,-3.0,8.5,1.35),(0,-3.6,9.4,1.3)],4,B,seg=10)
n=len(k.parts)
k.blob((3.7,3.4,3.1),B,e=.75,ev=.72,nu=18,nv=8); h=Surf(k.parts[-1])
U=[(-.7,[(0,.75),(.95,.6),(1.45,-.1),(1.5,-.75),(0,-.8)]),(-2.0,[(0,.55),(.95,.35),(1.55,-.2),(1.6,-.85),(0,-.9)]),(-3.4,[(0,.45),(.85,.25),(1.4,-.25),(1.4,-.9),(0,-.95)]),(-4.4,[(0,.3),(.55,.1),(.85,-.3),(.8,-.95),(0,-1.0)]),(-4.95,[(0,-.3),(.3,-.4),(.36,-.75),(.3,-1.3),(0,-1.4)])]
loft(k,U,[H,GOLD2],pick=lambda r,i,q:int(i==0 and r<3)); k.cone((0,-4.75,-.9),(0,-4.75,-2.7),.45,GOLD,mid=(0,-5.0,-1.8),seg=5,smooth=False)
D_=[(-.5,[(0,-1.2),(1.2,-1.2),(1.25,-1.7),(.8,-2.2),(0,-2.35)]),(-2.2,[(0,-1.4),(1.35,-1.4),(1.4,-1.9),(.9,-2.4),(0,-2.55)]),(-3.6,[(0,-1.55),(1.05,-1.55),(1.1,-1.95),(.6,-2.3),(0,-2.4)]),(-4.4,[(0,-1.7),(.3,-1.7),(.3,-1.85),(.15,-2.0),(0,-2.05)])]
loft(k,D_,[H2]); k.blob((2.3,3.6,1.0),INK,e=.6,nu=10,nv=4,at=(0,-2.0,-1.15),studs=False)
for s in (1,-1):
    sharkteeth(k,[((s*w,y,-.8),(s*w*1.02,y,-.8-l),.36,(s,0,0)) for w,y,l in ((1.5,-1.35,.6),(1.56,-2.05,.8),(1.46,-2.75,.65),(1.3,-3.45,.9),(.95,-4.1,.6))],WHITE,th=.12)
    sharkteeth(k,[((s*w,y,-1.5),(s*w*1.04,y,-1.5+l),.3,(s,0,0)) for w,y,l in ((1.36,-1.7,.55),(1.34,-2.4,.6),(1.18,-3.1,.55))],WHITE,th=.12)
    k.blob((.2,.7,.22),INK,e=1,nu=6,nv=3,at=(s*.75,-2.6,.38),rot=(0,s*-30,s*-6),studs=False)
    k.slab([(s*x,z) for x,z in [(.32,-.35),(1.2,-.02),(2.4,.9),(3.6,2.4),(2.0,1.5),(1.0,.85),(.42,.4)]][::s],.6,N,bevel=.1,at=(0,-1.85,.78),rot=(-8,0,s*22),studs=False)
    bolt(k,(s*1.0,.6,1.0),(s*2.0,1.6,4.6),.32,[E,E,'#fff0b0'],side=(1,0,0),amp=.14)
    lath(k,(s*1.2,.4,.4),(s*3.6,2.0,1.5),1.3,.4,[N,B2],side=(0,.3,1),neck=.5,tip=0)
for s in (1,-1): k.eye((s*1.12,-1.38,.42),(1.5,.78),E,INK,yaw=s*28,tilt=s*-25,pit=8,slit=.15,mirror=False,rim=1.2)
k.eye((0,-1.42,1.25),(.66,1.05),E,INK,pit=32,slit=.24,mirror=False)
k.group(n,T(0,-4.0,10.0,rx=10,rz=-7,s=1.1))
k.nostuds((0,-7,9.5),2.4); k.glow(E); zdone(k)
