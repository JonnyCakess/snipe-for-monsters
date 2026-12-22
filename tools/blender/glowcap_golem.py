import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_zone import *
k=zsetup('S015_Glowcap_Golem',pitch=.9,tol=.34)
C,CD,S,SD,ST,INK,GL,W='#7dfcff','#2fb3cf','#44799a','#274a63','#a9d3dc','#081824','#7dfcfe','#f2ffff'
# walking standing-stone: slab torso, boulder arms joined by light, one vast glowing cap for a roof, tipped back off the face
rk=lambda sz,col,at,rot=(0,0,0),sd=1,e=.4,**q: hb.rock(k,sz,col,at,rot=rot,seed=sd,e=e,j=q.pop('j',.05),nu=q.pop('nu',8),nv=q.pop('nv',4),**q)
hb.lathe(k,[(0,1.9),(1.6,2.0),(2.35,3.0),(2.75,4.4),(2.85,5.8),(2.55,7.2),(2.0,7.9),(0,8.0)],S,seg=12,sy=.76,smooth=False); body=Surf(k.parts[-1])
# three lamps in a triangle under the brim, sockets joined into one jagged visor
decal(k,body,poly(0,6.3,[(0,1.35),(.55,.55),(1.35,.8),(2.05,.95),(1.85,.15),(1.1,-.5),(.4,-.2),(0,-.35),(-.4,-.2),(-1.1,-.5),(-1.85,.15),(-2.05,.95),(-1.35,.8),(-.55,.55)],sub=2),INK,lift=.07,rings=3)
decal(k,body,poly(-1.12,6.42,[(-.66,.34),(0,.12),(.5,-.16),(.12,-.48),(-.5,-.16)],s=1.12,sub=2),GL,lift=.15,bulge=.08,mirror=True)
decal(k,body,poly(0,6.72,[(0,.62),(.27,.05),(0,-.42),(-.27,.05)],s=1.05,sub=2),GL,lift=.15,bulge=.08)
# mouth: a fault line cracked across the chest, light welling out behind broken stones
up=[(-2.15,5.3),(-1.5,4.85),(-1.05,5.2),(-.45,4.7),(.1,5.1),(.6,4.65),(1.1,5.1),(1.6,4.75),(2.2,5.35)]; lo=[(1.85,4.2),(1.25,3.55),(.65,3.9),(.1,3.1),(-.45,3.6),(-1.05,3.25),(-1.75,4.1)]
sc=lambda a,b:[(x*a,(z-4.3)*b+4.3) for x,z in up+lo]
decal(k,body,poly(0,0,sc(1,1),sub=2),INK,lift=.07,rings=2,centre=(0,4.3)); decal(k,body,poly(0,0,sc(.86,.62)),C,lift=.14,rings=2,centre=(0,4.3))
def stone(x,z,l,r,s): p,m=body.at(x,z); k.tube([p+m*.02,p+m*.3+Vector((0,0,s*l*.55)),p+m*.25+Vector((0,0,s*l))],[r,r*.85,r*.12],ST,seg=4,studs=False,smooth=False)
for x,z,l,r in ((-1.6,5.05,.95,.3),(-.75,5.05,.6,.26),(.05,5.0,1.2,.36),(1.45,5.0,.8,.3)): stone(x,z,l,r,-1)
for x,z,l,r in ((-1.1,3.4,1.05,.34),(.62,3.6,.8,.32),(1.35,3.75,.6,.26)): stone(x,z,l,r,1)
for P in ([(-.45,3.5),(-.7,2.9),(-.35,2.5)],[(1.25,3.5),(1.5,3.0),(1.2,2.5)]): k.tube([body.at(x,z)[0]+body.at(x,z)[1]*.03 for x,z in P],[.13,.1,.03],C,seg=4,studs=False)
# the cap on its glowing stem
k.tube([(0,.25,7.6),(0,.6,8.6)],[1.75,1.35],W,seg=9,studs=False)
n=len(k.parts)
hb.lathe(k,[(0,2.9),(1.4,2.7),(2.6,2.1),(3.6,1.2),(4.3,.2),(4.45,-.4),(4.1,-.65),(3.4,-.15),(0,.3)],C,seg=22,mod=lambda a,i:1+(.035*sin(rad(a*5)) if 1<i<7 else 0)); cap=Surf(k.parts[-1])
hb.lathe(k,[(0,-.3),(3.45,-.35),(3.75,-.05),(0,.2)],W,seg=16,studs=False)
for i in range(16): a=rad(22.5*i+11); k.tube([(cos(a)*2.2,sin(a)*2.2,-.32),(cos(a)*3.7,sin(a)*3.7,-.36)],[.12,.22],CD,seg=3,studs=False)
for i in range(14):
    a=rad(360/14*i); l=(.5,1.3,.8)[(i*5)%3] if sin(a)>-.6 else .35; k.cone((cos(a)*4.2,sin(a)*4.2,-.35),(cos(a)*4.35,sin(a)*4.35,-.65-l),.3,CD,seg=4,smooth=False)
for a,e,r in ((-60,34,.6),(-118,40,.75),(-90,66,.5),(0,38,.7),(60,45,.6),(120,36,.75),(180,42,.6)): patch(k,cap,(0,0,-1.5),(cos(rad(a))*cos(rad(e)),sin(rad(a))*cos(rad(e)),sin(rad(e))),oval(0,0,2*r,2*r,7),CD,lift=.09,bulge=.05)
k.group(n,T(0,.95,8.5,rx=-15,ry=-4))
# shoulders and arms: floating boulders bound by cyan light
a,b,c,f=(3.15,.1,6.0),(3.95,-.2,4.2),(4.15,-1.0,2.65),(4.15,-1.6,1.05)
k.tube([(2.0,.1,5.8),a,b,c,f],[.6,.65,.62,.58,.5],C,seg=6,studs=False,mirror=True)
rk((2.3,2.4,2.1),S,a,rot=(0,-18,0),sd=3,nu=10,nv=5,mirror=True); rk((1.8,1.8,1.35),SD,b,rot=(10,12,0),sd=4,mirror=True); rk((2.0,2.0,1.25),S,c,rot=(14,-5,0),sd=5,mirror=True); rk((2.6,2.7,1.8),SD,f,sd=6,nu=10,nv=5,mirror=True)
for x in (-.78,0,.78): k.crystal((f[0]+x,f[1]-1.0,.75),(f[0]+x*1.15,f[1]-2.3,.05),.36,C,seg=4,mirror=True)
for x,y,z,l in ((3.9,.3,6.6,1.5),(4.2,-.3,6.1,1.0),(4.0,.9,6.1,1.0)): k.crystal((x-.2,y,z-.3),(x+.7,y+.15,z+l),.32,C,seg=4,mirror=True)
# stump legs, back plates
k.tube([(1.2,.5,2.6),(1.5,.6,.8)],[.6,.5],C,seg=6,studs=False,mirror=True); rk((2.0,2.1,1.1),S,(1.4,.55,2.05),sd=7,mirror=True); rk((2.2,2.5,1.2),SD,(1.6,.4,.6),sd=8,mirror=True)
for x in (-.55,.55): k.crystal((1.6+x,-.6,.5),(1.6+x*1.2,-1.45,.05),.3,C,seg=4,mirror=True)
for x,y,z,s,r in ((.3,1.95,5.8,1.15,8),(-1.0,1.9,4.2,1.0,10),(1.1,1.75,3.5,.95,-6)): rk((2.1*s,.8,1.9*s),SD,(x,y,z),rot=(6,r,0),sd=int(z*10))
# young caps on the stone
for x,y,z,s in ((4.75,-.1,5.0,.9),(-4.75,-.9,3.45,1.0),(-4.6,-.2,5.0,.65)):
    k.tube([(x*.92,y,z-.5*s),(x,y,z)],[.15*s,.2*s],W,seg=5,studs=False); k.blob((1.25*s,1.25*s,1.1*s),C,e=1,nu=9,nv=3,z0=0,at=(x,y,z-.1),studs=False)
k.nostuds((0,-2.2,6.5),1.9); k.nostuds((0,-2.2,4.3),1.9); k.glow(GL,gain=1.35); k.glow(W,gain=1.2); k.glow(C,gain=1.1); zdone(k)
