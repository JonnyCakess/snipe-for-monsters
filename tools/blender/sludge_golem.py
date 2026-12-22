import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z4 import *
k=zsetup('S030_Sludge_Golem',pitch=.93)
B,D,DD,L,INK,GL,BONE='#7d3cff','#4d1fb8','#2c1170','#b48cff','#12081f','#c6ff2e','#efe9d2'; DR,DR2,RUST='#5fb3a6','#3f857d','#c4612f'; IRON='#3a3f52'
# a landslide of sludge wearing a drum for a head
puddle(k,4.3,DD,.5,at=(0,.7,0),ph=70,seg=28,sy=.9)
hb.lathe(k,[(0,2.0),(2.3,2.1),(2.9,3.0),(2.95,4.2),(3.3,5.6),(3.3,6.8),(2.5,7.7),(1.2,8.2),(0,8.3)],B,seg=20,sy=.8,at=(0,.9,0)); body=Surf(k.parts[-1]); O=(0,.9,5.2)
for x,y,q in ((1.75,-.6,1),(1.75,2.6,1)): k.tube([(x-.3,y,3.0),(x,y,1.6),(x+.1,y,.6),(x+.15,y,.1)],[1.5,1.05,1.2,1.65],B,seg=10,mirror=True)
# drum on its side, mouth of it to the front
n=len(k.parts); Rr=2.0
hb.lathe(k,[(1.62,1.0),(Rr,1.0),(Rr*1.06,1.06),(Rr*1.06,1.3),(Rr,1.36),(Rr,-.2),(Rr*1.06,-.26),(Rr*1.06,-.5),(Rr,-.56),(Rr,-2.4),(0,-2.4),(0,.2),(1.62,.2)][1:] and [(0,-2.2),(Rr,-2.2),(Rr,-.65),(Rr*1.07,-.55),(Rr*1.07,-.3),(Rr,-.2),(Rr,.9),(Rr,1.3),(1.0,1.3),(0,1.3)],DR,seg=18,rot=(90,0,0))
k.tube([(0,-1.0,0),(0,-1.38,0)],[2.17,2.17],RUST,seg=18,studs=False,smooth=False); hb.lathe(k,[(1.74,-.1),(1.74,.05),(1.66,.05),(1.66,-.1)],INK,seg=14,rot=(90,0,0),at=(0,-1.4,0),loop=True,studs=False); k.tube([(0,-1.3,0),(0,-1.41,0)],[1.7,1.7],INK,seg=16,studs=False)
# lid cut open like a tin can: top half = face plate, bottom half = hanging jaw; the torn edges are the teeth
def half(up,jag,r=1.74,N=9): return [(r*cos(rad(a)),r*sin(rad(a))*(1 if up else -1)) for a in [180*i/N for i in range(N+1)]]+jag
k.slab(half(True,[(-1.35,-.75),(-1.05,.0),(-.72,-.6),(-.42,.02),(-.05,-1.0),(.32,.02),(.68,-.7),(1.05,.0),(1.4,-1.05)]),.16,DR,bevel=0,at=(0,-1.52,.12),studs=False)
def pl(p,y,c): k.slab(p,.1,c,bevel=0,at=(0,y,.12),studs=False)
pl([(-1.45,1.05),(-.3,.62),(-.2,.3),(-.75,.22),(-1.35,.5)],-1.6,INK); pl([(-1.28,.88),(-.42,.55),(-.38,.4),(-.78,.35),(-1.2,.56)],-1.66,GL)       # one eye torn wide
pl([(.22,.35),(1.3,1.12),(1.5,.8),(.5,.22)],-1.6,INK); pl([(.4,.42),(1.27,.98),(1.36,.82),(.52,.34)],-1.66,GL)                                         # the other a slash
for x,z in ((-1.0,1.28),(.0,1.5),(.75,1.38)): k.tube([(x,-1.55,z+.12),(x,-1.72,z+.12)],[.15,.12],RUST,seg=6,studs=False,smooth=False)
i=len(k.parts); k.slab(half(False,[(-1.4,.75),(-1.05,.0),(-.7,.55),(-.35,.0),(.05,.95),(.4,.0),(.75,.6),(1.1,.0),(1.42,.85)]),.18,DR2,bevel=0,studs=False)
k.blob((2.3,.8,1.3),GL,e=.8,nu=10,nv=4,at=(0,.25,-.55),studs=False); k.group(i,T(0,-1.5,-1.7,rx=52)@T(0,0,1.74))
for x,l,r in ((-.85,1.9,.3),(1.2,1.2,.24),(.35,.8,.2)): limb(k,[(x,-2.5,-1.0,r*1.1),(x*1.05,-3.05,-1.05,r),(x*1.05,-3.1,-1.0-l*.5,r*.65),(x*1.05,-3.1,-.95-l*.9,r*1.05),(x*1.05,-3.1,-1.05-l-.3*r,.04)],6,GL,seg=6,studs=False)
# sludge hair
k.blob((3.4,3.4,1.5),B,e=.85,nu=14,nv=6,at=(0,1.0,1.95),rot=(8,0,0))
for x,y,l,r in ((-1.5,-.3,1.7,.5),(-.85,-.75,.75,.4),(1.0,-.6,1.0,.42),(1.65,.3,2.1,.5),(-1.9,1.0,2.2,.45)): limb(k,[(x*.7,y+.4,2.35,r*1.2),(x,y-.1,2.2-.1*abs(x),r),(x*1.13,y-.3,1.9-l*.6,r*.6),(x*1.13,y-.3,1.8-l,r*.85),(x*1.13,y-.3,1.45-l,.05)],5,B if r>.42 else D,seg=6,studs=False)
k.group(n,T(0,-1.3,8.3,rx=9,ry=-5))
# exhaust stacks and a gear stuck in the back
for x,y,z,l in ((-2.3,1.9,7.0,4.6),(-1.3,2.7,7.0,3.6)): k.tube([(x,y,z),(x*1.15,y+.5,z+l)],[.5,.5],IRON,seg=9,studs=False); k.tube([(x*1.13,y+.45,z+l-.3),(x*1.16,y+.52,z+l+.12)],[.64,.64],RUST,seg=9,studs=False); k.tube([(x*1.15,y+.5,z+l),(x*1.18,y+.57,z+l+.2)],[.42,.42],INK,seg=9,studs=False)
g=len(k.parts); k.slab([((1.35 if j%4<2 else 1.0)*cos(rad(15*j)),(1.35 if j%4<2 else 1.0)*sin(rad(15*j))) for j in range(24)],.4,RUST,bevel=0,studs=False); k.tube([(0,-.3,0),(0,.3,0)],[.45,.45],INK,seg=8,studs=False); k.group(g,T(1.1,3.62,4.9,rx=-6,ry=10,rz=12))
# left arm: a huge sludge fist through a tyre; right arm: thinner, claws of bent rebar
limb(k,[(2.4,.6,6.6,1.5),(4.1,.1,6.2,1.25),(4.9,-.7,4.3,1.0),(4.9,-1.4,2.8,1.1)],6,B,seg=10)
k.blob((2.9,2.8,2.6),B,e=.65,nu=14,nv=7,at=(4.9,-1.6,1.75))
for u in (-.9,0,.9): k.cone((4.9+u,-2.7,1.6),(4.95+u*1.25,-4.0,.35),.36,BONE,mid=(4.9+u*1.15,-3.5,1.45),seg=6)
t=len(k.parts); hb.lathe(k,[(1.15,-.42),(1.7,-.42),(1.95,-.2),(1.95,.2),(1.7,.42),(1.15,.42)],INK,seg=14,loop=True,studs=False,smooth=False)
for j in range(10): a=36*j; k.box((.2,.42,.95),IRON,bevel=0,at=(1.93*cos(rad(a)),1.93*sin(rad(a)),0),rot=(0,0,a),studs=False)
k.group(t,T(4.2,.0,5.9,rx=22,ry=48))
limb(k,[(-2.4,.6,6.6,1.4),(-4.0,.0,6.6,.95),(-5.0,-1.3,5.2,.72),(-4.9,-2.9,4.6,.85)],6,B,seg=9)
for a,l in ((-50,1.9),(-10,2.2),(30,2.1),(75,1.7)): c,s=cos(rad(a)),sin(rad(a)); k.tube([(-4.9-.35*s,-3.0,4.6+.4*c),(-4.9-1.0*s,-4.1,4.6+1.0*c),(-4.9-.85*s,-3.0-l*1.1,4.5+.55*c)],[.24,.2,.03],RUST,seg=5,studs=False)
runs(k,body,O,[(-60,30,-25,1),(-120,34,-32,1.2),(20,30,-20,1.1),(100,32,-35,1.3)],D,r=.34)
for a,e,r in ((-40,-12,.42),(-138,-6,.5),(-75,-22,.36),(60,5,.5),(125,10,.42)): patch(k,body,O,pit(a,e),oval(0,0,2*r,2*r,8),GL if r<.45 else L,lift=.1,bulge=.12)
0 and limb(k,[(-4.0,.1,5.9,.4),(-4.1,.0,5.0,.25),(-4.1,.0,4.4,.36),(-4.1,.0,4.0,.05)],5,D,seg=6,studs=False)
k.nostuds((0,-3.4,8.4),1.9); k.glow(GL); zdone(k)
