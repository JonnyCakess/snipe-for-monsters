import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_b import *
k=Kit('S120_Neon Overlord',pitch=.62,stud_seg=7)
RD,RD2,BK,GY,CY,CY2,MG='#ff3355','#b3122f','#15121f','#2e2b42','#19f0ff','#c8fdff','#ff2bd6'
def plate(o,th,col,at,rot=(0,0,0),bevel=.1,**kw): k.slab(o,th,col,bevel=bevel,at=at,rot=rot,**kw)   # outline is x,z; use rot z=90 for side profiles
def side(o,th,col,x,**kw): # outline in (y,z)
    k.slab([(y,z) for y,z in o],th,col,rot=(0,0,90),at=(x,0,0),**kw)
# predator body: armoured wedge, huge shoulders, thin waist
k.box((2.3,5.2,1.7),BK,bevel=.2,at=(0,.7,4.3),studs=False)
k.blob((4.3,3.1,2.9),RD,e=.35,ev=.42,nu=20,nv=8,taper=.72,at=(0,-.75,4.95),rot=(-8,0,0))
k.blob((3.3,2.3,2.1),RD,e=.35,ev=.42,nu=20,nv=8,taper=.75,at=(0,2.75,4.7),rot=(8,0,0))
k.box((2.5,1.1,1.9),GY,bevel=.15,at=(0,1.2,4.5),only=('+x','-x','+z'))
# forelegs: pistons with bladed shoulder pylons; hind legs bent like a hound
for y,kn,ft,s in((-1.0,-1.45,-1.55,1),(2.9,3.6,2.75,.9)):
    k.tube([(1.7,y,4.6),(2.35,y-.1 if s==1 else y-.5,3.2),(2.4,kn,1.9),(2.4,ft,.6)],[.62,.5,.36,.42],BK,seg=8,studs=False,mirror=True)
    k.box((1.3*s,1.9*s,2.3*s),RD,bevel=.2,at=(2.15,y,4.35),rot=(-14 if s==1 else 16,-9,0),mirror=True)
    k.box((1.15,1.1,1.75),RD,bevel=.18,at=(2.42,(kn+ft)/2-.1,1.5),rot=(6 if s==1 else -26,0,0),mirror=True,only=('+x','-x','-y'))
    k.box((1.75,2.0,.85),RD2,bevel=.18,at=(2.42,ft-.25,.45),mirror=True)
    for dx in(-.55,0,.55): cone(k,(2.42+dx,ft-1.1,.5),(2.42+dx*1.15,ft-2.0,.05),.26,CY,seg=4,mid=(2.42+dx*1.15,ft-1.65,.5),mirror=True)
    cone(k,(2.42,kn+.3,2.2),(2.5,kn+1.35,2.9),.3,BK,seg=4,mirror=True)
for dy,h in((-.35,2.1),(.45,1.5)): k.slab([(-.32,0),(.32,0),(.75,h),(.1,h*.6)],.24,GY,bevel=0,at=(2.3,-1.0+dy,5.35),rot=(0,14,0),studs=False,mirror=True)
# low-slung wedge head: visor slash, sawtooth jaws
n=len(k.parts)
k.slab([(-1.55,.1),(-1.75,.75),(-1.1,1.55),(1.1,1.55),(1.75,.75),(1.55,.1),(0,-.25)],2.3,RD,bevel=.16,at=(0,0,0),only=('+x','-x','+z'))
k.slab([(-1.62,.95),(-1.35,1.75),(-.35,1.4),(0,1.12),(.35,1.4),(1.35,1.75),(1.62,.95),(0,.62)],.5,RD2,bevel=.08,at=(0,-1.2,.1),studs=False)
k.slab([(-1.5,.98),(0,.45),(1.5,.98),(1.38,.42),(.45,.2),(0,-.02),(-.45,.2),(-1.38,.42)],.5,BK,bevel=0,at=(0,-1.12,0),studs=False)
k.slab([(-1.38,.86),(-.2,.44),(-.45,.3),(-1.22,.5)],.3,CY,bevel=0,at=(0,-1.3,0),studs=False,mirror=True)
k.slab([(-1.15,.72),(-.45,.44),(-.6,.38),(-1.05,.56)],.12,CY2,bevel=0,at=(0,-1.44,0),studs=False,mirror=True)
k.box((2.3,1.6,.9),BK,bevel=.12,at=(0,-.45,-.35),studs=False)
def saw(n,w,z,a,b): 
    o=[]
    for i in range(n): x=-w+2*w*i/n; d=2*w/n; o+=[(x,z),(x+d/2,b if i%2 else a)]
    return o+[(w,z)]
k.slab(saw(6,1.25,-.02,-.75,-.5)+[(1.3,.2),(-1.3,.2)],.3,CY2,bevel=0,at=(0,-1.2,0),studs=False)
k.slab(saw(5,1.2,-.98,-.42,-.6)+[(1.25,-1.25),(-1.25,-1.25)],.3,CY2,bevel=0,at=(0,-1.32,0),studs=False)
k.slab([(-1.5,-.7),(-1.3,-1.45),(-.5,-1.65),(.5,-1.65),(1.3,-1.45),(1.5,-.7),(1.2,-1.0),(-1.2,-1.0)],2.5,RD2,bevel=.1,at=(0,-.3,0),only=('+x','-x'))
for sy in(0,.75): cone(k,(1.5,sy-.3,.9),(2.55,sy+1.0,1.9-sy*.5),.36,BK,seg=4,mirror=True)
warp(k,lambda v: Vector((v.x*(1+.09*v.y),v.y,v.z)),n)
from mathutils import Matrix
H=Matrix.Translation((0,-3.0,4.75))@Matrix.Rotation(rad(6),4,'X'); warp(k,lambda v: H@v,n)
k.tube([(0,-1.6,5.0),(0,-2.6,4.95)],[1.05,.95],BK,seg=8,studs=False)
# neon mohawk of blades running down the spine
for i,(y,z,h) in enumerate(((-3.3,6.15,1.5),(-2.45,6.3,2.1),(-1.55,6.35,2.5),(-.6,6.3,2.2),(.35,5.9,1.8),(1.3,5.4,1.5),(2.2,5.7,1.3))):
    side([(y-.45,z-.35),(y+.5,z-.35),(y+1.15,z+h),(y+.15,z+h*.55)],.2,CY if i%2==0 else MG,0,bevel=0,studs=False)
# scorpion tail with an energy blade
T=[(0,3.6,4.9),(0,4.9,5.4),(0,5.6,6.7),(0,5.3,8.1),(0,4.2,9.0)]
k.tube(T,[.55,.48,.42,.36,.3],BK,seg=8,studs=False)
for i,p in enumerate(T[1:4]): k.box((1.25-.15*i,.95,.9-.1*i),RD,bevel=.14,at=p,rot=(-(25+32*i) if 0 else (35,70,105)[i],0,0))
side([(4.5,8.75),(4.1,9.5),(2.9,9.75),(1.3,8.6),(2.7,8.95),(3.6,8.6)],.34,CY,0,bevel=0,studs=False)
side([(4.7,8.6),(4.4,9.6),(3.7,9.7),(3.9,8.5)],.6,RD2,0,bevel=.08,studs=False)
# light strips cut into the armour
t=tree(k)
glow(k,[[(y,5.5),(y+.35,4.6),(y-.1,4.1)] for y in(-1.3,2.7)]+[[(-1.9,1.9),(-1.6,1.3)],[(3.0,2.0),(3.3,1.4)],[(.2,5.1),(1.2,4.7),(2.0,5.1)]],CY,r=.09,side='+x',t=t)
glow(k,[[(y,5.5),(y+.35,4.6),(y-.1,4.1)] for y in(-1.3,2.7)]+[[(-1.9,1.9),(-1.6,1.3)],[(3.0,2.0),(3.3,1.4)],[(.2,5.1),(1.2,4.7),(2.0,5.1)]],CY,r=.09,side='-x',t=t)
glow(k,[[(s*2.0,5.1),(s*2.45,4.5),(s*2.1,3.7)] for s in(1,-1)]+[[(s*2.2,2.1),(s*2.6,1.7),(s*2.4,1.2)] for s in(1,-1)],CY,r=.09,t=t)
glow(k,[[(-.9,5.3),(0,4.5),(.9,5.3)]],CY,r=.09,side='+y',t=t)
k.nostuds((0,-4.3,4.9),1.6)
done(k)
