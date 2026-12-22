import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z13 import *
k=zsetup('S101_Obsidigon',pitch=.72,tol=.36)
B,D2,L,LL,INK,O,RD,Y,GL='#2a2233','#3d3350','#5d4d7e','#8f7bc4','#0d0912','#ff7a1f','#e8301a','#ffd23f','#ff4fb0'
EDGE=[B,D2,B,RD,O]
# volcanic-glass gargoyle: knapped, never smooth; wings are two standing sickles, still soft and glowing at the rim
F=dict(smooth=False)
hb.lathe(k,[(0,-2.6),(1.35,-2.3),(2.05,-.7),(2.2,.9),(1.5,2.3),(0,2.8)],B,seg=9,sy=.85,at=(0,.5,5.5),rot=(16,0,0),**F); bd=Surf(k.parts[-1]); C=(0,.5,5.5)
def shade(c,q): 
    r=random.Random(int(abs(c.x*31+c.z*17+c.y*7)*10)).random(); return r<q
for z,w,l in ((6.9,1.9,1.5),(6.0,1.7,1.4),(5.1,1.45,1.3),(4.3,1.2,1.1)): plate(k,bd,(0,.5,z),(0,-1,-.05),w,l,(L if int(z)%2 else D2),th=.3,raise_=.45,down=(0,-.3,-1))
# legs: hocked, all splinters
for s in (1,-1):
    k.tube([(s*1.1,.5,4.4),(s*2.3,-.6,3.7),(s*2.1,1.1,1.9),(s*2.2,.1,.5)],[1.25,1.05,.62,.55],B,seg=7,**F)
    for a,b,r in (((s*2.4,-.9,3.8),(s*2.75,-2.1,4.7),.62),((s*2.15,1.2,1.9),(s*2.4,2.7,2.7),.42)): gem(k,a,b,r,[D2,O],seg=5)
    for u in (-.75,0,.75): k.tube([(s*2.2+u*.5,.0,.55),(s*2.2+u,-1.0,.75),(s*2.2+u*1.35,-1.95,.0)],[.42,.34,.015],D2,seg=5,studs=False,**F)
    k.cone((s*2.2,.4,.4),(s*2.3,1.4,.0),.34,D2,seg=5,**F)
    # arms: held low, sickle hands
    limb(k,[(s*1.7,-.4,7.1,.85),(s*3.0,-.9,6.1,.62),(s*3.0,-2.3,5.2,.5)],3,B,seg=7,**F)
    for u,z in ((-.45,.1),(0,-.1),(.45,.1)): p=Vector((s*(3.0+u*.6),-2.4,5.2+z)); k.tube([p,p+Vector((s*u*.8,-1.0,.15)),p+Vector((s*(u*1.0-.2),-1.75,-.95))],[.27,.23,.015],(D2,L)[u==0],seg=4,studs=False,**F)
    gem(k,(s*3.05,-.7,6.0),(s*3.7,.6,6.3),.4,[D2,O],seg=4)
# wings: blades fanned from one root
def blade_(a,b,w,s,rim=O):
    a,b=Vector(a),Vector(b); d=(b-a); L_=d.length; d.normalize(); x=Vector((s,-.35,0)); x=(x-d*x.dot(d)).normalized(); y=d.cross(x); P=[(-.32,0),(-.5,.35),(-.36,.72),(.05,1.0),(.42,.7),(.5,.38),(.3,0)]
    f=lambda q,t,h:a+x*q*w+d*t*L_+y*h
    V=[f(q,t,0) for q,t in P]; V+=[f(q*.62,.08+(t-.08)*.86,.2) for q,t in P]+[f(q*.62,.08+(t-.08)*.86,-.2) for q,t in P]; V+=[f(-.02,.42,.34),f(-.02,.42,-.34)]; n=len(P); F_=[]; mi=[]
    for i in range(n):
        j=(i+1)%n; F_+=[(i,j,n+j,n+i),(j,i,2*n+i,2*n+j),(n+i,n+j,3*n),(2*n+j,2*n+i,3*n+1)]; hot=1 if i in(2,3) else 2 if i in(1,4) else 0; mi+=[hot,hot,3 if i%3==0 else 0,3 if i%3==1 else 0]
    o=k.mesh(V,F_,B,studs=True,smooth=False)
    for c in (rim,RD,D2): o.data.materials.append(k.mat(c))
    o.data.polygons.foreach_set('material_index',mi)
for s in (1,-1):
    k.tube([(s*1.0,1.6,7.2),(s*2.0,2.2,8.2),(s*2.9,2.0,9.4)],[.75,.6,.5],B,seg=6,studs=False,**F)
    for b,w in (((s*3.3,1.6,15.0),2.5),((s*4.9,2.0,13.0),2.2),((s*5.6,2.4,10.6),1.9),((s*5.0,2.8,8.2),1.6)): blade_((s*2.4,2.1+.25*w%.3,8.6),b,w,s)
    k.cone((s*2.8,1.8,9.4),(s*2.2,.2,10.6),.42,LL,seg=4,**F)
# neck and head
k.tube([(0,.3,7.5),(0,-.5,8.7),(0,-1.4,9.7)],[1.25,1.0,.95],B,seg=8,**F)
for y,z,l in ((1.3,8.6,1.2),(.7,9.7,1.3)): gem(k,(0,y-.7,z-.2),(0,y+.6,z+l*.8),.45,[D2,O],seg=4)
n=len(k.parts)
V=[(-1.35,.9,.2),(1.35,.9,.2),(-1.1,.8,1.5),(1.1,.8,1.5),(-1.6,-.5,.35),(1.6,-.5,.35),(-.95,-.6,1.75),(.95,-.6,1.75),(-.85,-2.0,.2),(.85,-2.0,.2),(-.5,-1.9,.95),(.5,-1.9,.95),(-.3,-3.5,-.05),(.3,-3.5,-.05),(0,-3.3,.5)]
k.mesh(V,[(0,1,3,2),(2,3,7,6),(6,7,11,10),(10,11,14),(0,2,6,4),(1,5,7,3),(4,6,10,8),(5,9,11,7),(8,10,14,12),(9,13,14,11),(12,14,13),(1,0,4,5),(5,4,8,9),(9,8,12,13)],D2,smooth=False,studs=False); hd=Surf(k.parts[-1])
# upper jaw: overlapping flakes, each one a tooth; hot along the broken edge
def flake(a,b,r,side,c=D2): lath(k,a,b,r*2,.32,[c,c,O],side=side,neck=.5,root=.9,tip=0)
for s in (1,-1):
    for (x,y,z),l,r in (((1.25,-.5,.4),1.5,.55),((1.0,-1.5,.35),2.1,.55),((.62,-2.5,.25),1.4,.48),((.25,-3.3,.2),1.9,.36)): flake((s*x,y,z),(s*(x*1.12+.05),y-.35,z-l),r,(0,1,0) if y>-3 else (1,0,0),(D2,L)[int(l*10)%2])
i=len(k.parts); V=[(-1.2,.6,.1),(1.2,.6,.1),(-1.0,.5,-.6),(1.0,.5,-.6),(-.95,-1.4,.05),(.95,-1.4,.05),(-.6,-1.4,-.55),(.6,-1.4,-.55),(-.3,-3.0,.1),(.3,-3.0,.1),(0,-2.9,-.4)]
k.mesh(V,[(0,1,3,2),(2,3,7,6),(6,7,10),(0,2,6,4),(1,5,7,3),(4,6,10,8),(5,9,10,7),(8,10,9),(1,0,4,5),(5,4,8,9)],B,smooth=False,studs=False)
k.blob((1.5,2.6,.3),RD,e=.7,nu=8,nv=3,at=(0,-1.0,.12),studs=False); k.blob((.8,1.9,.3),Y,e=.7,nu=8,nv=3,at=(0,-1.0,.24),studs=False)
for s in (1,-1):
    for (x,y),l,r in (((1.0,-.6),1.0,.42),((.85,-1.5),.8,.4),((.5,-2.5),1.35,.36)): flake((s*x,y,-.1),(s*x*1.15,y-.3,l),r,(0,1,0),(L,D2)[int(l*10)%2])
k.group(i,T(0,.1,-.65,rx=26))
k.blob((1.8,1.5,1.5),INK,e=.8,nu=8,nv=4,at=(0,.3,-.2),studs=False)
for s in (1,-1):
    k.eye((s*.92,-1.25,.98),(1.0,.62),GL,INK,yaw=s*34,tilt=-s*26,pit=24,mirror=False,rim=1.4,nu=10)
    lath(k,(s*.25,-1.9,1.05),(s*2.3,.3,2.5),.9,.4,[D2,L],side=(0,.6,-1),neck=.4)
    k.tube([(s*.8,.2,1.5),(s*1.7,1.0,2.6),(s*1.9,1.0,4.2),(s*1.35,.1,5.4)],[.55,.46,.3,.015],D2,seg=5,studs=False,**F); 
    gem(k,(s*1.2,.4,.6),(s*2.5,1.3,.5),.42,[D2,O],seg=4)
    gem(k,(s*1.1,.6,.2),(s*2.0,1.4,-.6),.36,[D2,O],seg=4)
k.eye((0,-1.35,1.45),(.5,.75),GL,INK,pit=40,mirror=False,rim=1.45,nu=10)
k.group(n,T(0,-1.7,9.9,rx=20,s=1.12))
# tail: a chain of shards round the feet, ends in a glowing cleaver
P=curve([(0,1.6,4.0),(.6,3.0,2.6),(2.2,3.6,1.3),(4.0,2.4,.8),(4.5,.3,1.0)],8); k.tube(P,[1.0,.85,.72,.62,.52,.45,.38,.32,.28],B,seg=6,**F)
for i in (1,2,3,4,5,6): gem(k,P[i],P[i]+Vector((.2,.35,1.15-.08*i)),.34,[D2,O],seg=4)
lath(k,(4.5,.5,1.0),(4.3,-2.2,1.7),1.3,.4,[D2,RD,O],side=(0,0,1),neck=.55,tip=.3)
for t,o in enumerate(k.parts):                                                                                # glassy glints on single facets
    if o.data.materials[0]['col']==B and len(o.data.polygons)>20 and o['studs']: tone(k,o,D2,lambda c,m:shade(c,.3)); tone(k,o,L,lambda c,m:shade(c*1.7,.13))
k.nostuds((0,-3.4,10),2.2); k.glow(GL,Y,O); zdone(k)
