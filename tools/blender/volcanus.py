import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_b import *
import random; q=random.Random(5)
k=Kit('S104_Volcanus',pitch=.72,stud_seg=7,stud_r=.29,tol=.42)
C1,C2,C3,INK,Y,O,DO='#3a3438','#2a2529','#4d444a','#120c0e','#ffe14d','#ff7a1a','#d93a10'
N=16; J=[[1+q.uniform(-.06,.07) for _ in range(N)] for _ in range(12)]
def tier(prof,col,row,sx=1.08,sy=.92,at=(0,.2,0),**kw):
    lathe(k,prof,col,seg=N,sx=sx,sy=sy,mod=lambda a,i:J[(row+i//2)%12][round(a/360*N)%N],smooth=False,at=at,**kw)
# the monster IS the mountain: three broken terraces up to a crater
tier([(2.7,1.2),(3.75,1.7),(3.5,3.9),(3.2,4.15),(2.0,4.2)],C1,0)
tier([(2.6,4.0),(2.95,4.2),(2.55,6.0),(2.3,6.2),(1.6,6.25)],C3,3,at=(0,.05,0))
tier([(1.8,6.0),(2.0,6.2),(1.5,7.7),(1.7,8.2),(1.45,8.4),(1.2,8.1),(1.1,7.7)],C1,6,at=(0,.15,0))
lathe(k,[(1.3,7.6),(1.25,8.15),(.2,8.4)],O,seg=12,at=(0,.15,0),studs=False)
# eruption: twisting tongues of lava throwing up rocks
for x,y,h,b,r,c in((0,.1,3.0,.5,.75,Y),(-.65,.0,2.1,-.7,.5,O),(.7,.1,2.3,.75,.5,O),(.1,.8,1.6,.2,.5,DO),(-.1,-.5,1.3,-.35,.42,DO)):
    k.tube([(x,y+.1,8.0),(x+b*.2,y,8.4+h*.3),(x-b*.25,y,8.4+h*.62),(x+b,y,8.4+h)],[r,r*.85,r*.45,.02],c,seg=8,studs=False)
for i in range(9):   # shattered crater rim
    a=-70+40*i; h=(1.2,.7,1.5,.8,1.3,.7,1.4,.9,.6)[i]; cone(k,pol(1.5,a,7.9,.15),pol(1.95,a+6,8.3+h,.15),.42,C2,seg=5)
# furnace mouth: a jagged split with obsidian fangs against the glow
def zig(w,z0,n,amp,seed):
    a=random.Random(seed); return [(-w+2*w*i/n,z0+(amp if i%2 else -amp)*a.uniform(.5,1)) for i in range(n+1)]
up=[(-2.75,3.9)]+[(x,z+.75-abs(x)*.12) for x,z in zig(2.2,4.0,8,.16,2)]+[(2.75,3.9)]
lo=[(x,z-.62+abs(x)*.2) for x,z in zig(2.2,3.5,8,.14,3)]
def bow(since,k0=.115,y0=0): warp(k,lambda v: Vector((v.x,v.y+k0*v.x*v.x,v.z)),since)
n=len(k.parts); k.slab(up+lo[::-1],1.0,INK,bevel=0,at=(0,-2.85,0),studs=False)
k.slab([(x*.9,(z-3.75)*.74+3.75) for x,z in up+lo[::-1]],.5,O,bevel=0,at=(0,-3.2,0),studs=False)
k.slab([(x*.7,(z-3.6)*.42+3.6) for x,z in up+lo[::-1]],.4,Y,bevel=0,at=(0,-3.32,0),studs=False)
for x,l,w in((-2.0,.95,.34),(-1.25,1.4,.42),(-.5,.85,.36),(.25,1.5,.44),(1.05,.9,.38),(1.8,1.2,.38)): cone(k,(x,-3.25,4.85-abs(x)*.12),(x+.1,-3.6,4.72-l),w,INK,seg=4)
for x,l,w in((-1.65,.8,.36),(-.88,1.2,.42),(-.12,.75,.36),(.66,1.25,.42),(1.42,.85,.36)): cone(k,(x,-3.25,2.85+abs(x)*.2),(x,-3.6,2.85+l),w,INK,seg=4)
bow(n)
# jutting rock lip
for x,w,z,s in((-1.5,1.45,2.55,1),(0,1.6,2.35,2),(1.5,1.45,2.55,3)): rock(k,(w,1.15,.85),C2,(x,-3.1+.12*x*x,z),seed=s,j=.05,nu=12,nv=4,rot=(0,0,x*14))
# single burning eye, wedged under a split basalt brow
k.blob((2.5,.9,1.5),INK,e=.85,nu=16,nv=6,at=(0,-2.5,5.75),studs=False)
k.blob((2.05,.7,1.1),O,e=.95,nu=16,nv=6,at=(0,-2.72,5.7),studs=False)
k.blob((1.3,.5,.9),Y,e=1,nu=12,nv=6,at=(0,-2.9,5.7),studs=False)
k.blob((.24,.3,.85),INK,e=1,nu=8,nv=4,at=(0,-3.1,5.7),studs=False)
k.box((2.0,1.25,.78),C2,bevel=.12,at=(1.05,-2.55,6.62),rot=(0,-22,-8),mirror=True,only=('-y','+z'))
# columns of basalt growing off the shoulders
for x,y,z,h,r in((2.55,.5,4.0,2.1,.55),(3.1,-.2,3.9,1.3,.48),(2.3,1.4,4.0,2.7,.5),(2.95,1.2,3.6,1.6,.45)):
    lathe(k,[(r,0),(r*.95,h),(r*.7,h+.1)],C2 if r<.5 else C1,seg=6,at=(x,y,z),rot=(0,14,0),smooth=False,mirror=True)
# boulder arms with molten joints, fists on the ground
k.tube([(2.9,-.2,4.6),(4.1,-.6,4.2),(4.6,-1.1,2.4),(4.6,-1.4,1.0)],[.6,.62,.6,.6],O,seg=8,studs=False,mirror=True)
rock(k,(1.9,1.9,1.7),C1,(3.75,-.4,4.55),rot=(0,20,0),seed=11,mirror=True)
rock(k,(1.7,1.7,1.45),C3,(4.6,-1.0,2.95),rot=(0,-6,0),seed=12,mirror=True)
rock(k,(2.2,2.3,1.65),C1,(4.6,-1.6,.95),seed=13,mirror=True)
for dx in(-.7,0,.7): cone(k,(4.6+dx,-2.4,.95),(4.6+dx*1.1,-3.45,.12),.36,INK,mid=(4.6+dx*1.15,-3.05,.9),seg=5,mirror=True)
# stump legs
k.tube([(1.5,.2,2.2),(1.6,.1,.6)],[1.0,.9],O,seg=8,studs=False,mirror=True)
rock(k,(2.3,2.5,1.15),C2,(1.65,-.05,.6),seed=21,nv=4,mirror=True)
for dx in(-.6,.1,.75): cone(k,(1.65+dx,-1.05,.4),(1.65+dx*1.2,-1.75,.05),.3,INK,seg=5,mirror=True)
# lava fin crest down the back
for i,(y,z,h) in enumerate(((1.75,7.5,1.7),(2.45,6.1,1.9),(3.0,4.7,1.8),(3.2,3.1,1.4))):
    k.tube([(0,y-.4,z),(0,y+.4,z+h*.35),(0,y+.7,z+h)],[.62,.42,.02],(Y,O,O,DO)[i],seg=6,studs=False)
# rivers running off the rim, cracks everywhere
t=tree(k)
glow(k,[[(-.9,8.25),(-1.1,7.6),(-1.0,7.0)],[(.95,8.25),(1.1,7.5),(1.5,6.9)]],O,r=.3,step=.3,t=t,maxjump=1.2,ends=.7)
glow(k,[[(2.6,5.9),(2.1,5.1),(2.5,4.3),(2.3,3.7)],[(-2.5,5.9),(-2.05,5.2),(-2.5,4.4),(-2.35,3.8)],[(-2.9,3.4),(-2.5,2.7),(-2.9,2.0)],[(2.8,3.3),(3.0,2.7),(2.6,2.1)],[(4.2,3.4),(4.7,3.0),(4.4,2.4)],[(-4.3,3.4),(-4.8,3.0),(-4.5,2.4)]],Y,r=.11,t=t,maxjump=1)
glow(k,[[(-.6,8.2),(-1.4,7.2),(-.8,6.5),(-1.2,5.5),(-.7,4.6)],[(1.0,6.0),(1.5,4.9),(1.0,3.8),(1.6,2.6)],[(-1.4,3.8),(-1.7,3.0),(-1.2,2.3)]],O,r=.17,side='+y',t=t,maxjump=1.2)
k.nostuds((0,-2.9,5.7),1.0); k.nostuds((0,-3.2,3.7),1.2)
done(k,flat=.66)
