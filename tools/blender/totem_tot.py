import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z3 import *
k=zsetup('S022_Totem_Tot',pitch=.84)
B,B2,B3,D,CR,INK,GL,J,JD='#e0772e','#b9531f','#f09a4c','#7a3315','#ffe6b4','#240d06','#d8ff45','#a6f03a','#4f9a1c'
# three carved heads, knocked crooked, glued together by glowing jelly that has taken them over
SZ=(4.7,3.9,2.9)
def drops(z,w,d,seed):                                             # jelly squeezed out between two blocks
    k.blob((w,d,.75),J,e=.5,nu=20,nv=4,at=(0,0,z),studs=False); q=random.Random(seed)
    for a in range(0,360,40):
        c,s=cos(rad(a+seed)),sin(rad(a+seed)); f=lambda v:math.copysign(abs(v)**.5,v)
        if s<-.55: continue
        drip(k,(f(c)*w*.47,f(s)*d*.47,z),q.uniform(.7,1.6),q.uniform(.24,.34),J,out=(f(c)*.16,f(s)*.16,0),seg=5)
def block(size,col,bev=.32):
    k.box(size,col,bevel=bev); return -size[1]/2
def saw(x0,x1,z,n,l,col,y,down=True):                              # carved row of teeth, one saw blade
    o=[]; w=(x1-x0)/n
    for i in range(n): o+=[(x0+i*w,z),(x0+(i+.5)*w,z+(-l if down else l)*(1+.35*sin(i*2.6)))]
    o+=[(x1,z)]+[(x1,z+(.2 if down else -.2)),(x0,z+(.2 if down else -.2))]; k.slab(o,.3,col,bevel=0,at=(0,y,0),studs=False)
def panel(o,col,y,th=.24,**kw): k.slab(o,th,col,bevel=kw.pop('bevel',.05),at=(0,y,0),studs=False,**kw)
mir=lambda P:[(-x,z) for x,z in P][::-1]
# BOTTOM: the growler
n=len(k.parts); y=block((4.9,4.0,3.1),B)
M=[(-1.95,-.95),(-1.6,.0),(-.7,.32),(.7,.32),(1.6,.0),(1.95,-.95),(1.5,-1.3),(.6,-.85),(-.6,-.85),(-1.5,-1.3)]
panel([(x*1.12,(z+.4)*1.2-.4) for x,z in M],D,y-.02); panel(M,INK,y-.12)
saw(-1.5,1.5,.12,5,.62,CR,y-.24); saw(-1.3,1.3,-.92,4,.5,CR,y-.19,False)
for f in (1,-1):
    E=[(.35,.62),(1.0,.55),(1.85,.8),(1.95,1.2),(1.1,1.05)]; E=E if f>0 else mir(E); c=(1.2*f,.85); panel([(c[0]+(a-c[0])*1.25,c[1]+(b-c[1])*1.45) for a,b in E],INK,y-.03); panel(E,GL,y-.13)
k.box((4.7,.5,.4),D,bevel=.1,at=(0,y-.05,1.38),studs=False)
k.group(n,T(0,0,2.75,rz=6))
drops(4.45,4.2,3.4,5)
# MIDDLE: the beak
n=len(k.parts); y=block((4.2,3.6,2.5),B2)
for f in (1,-1):
    for r,c,l in ((.82,CR,.0),(.62,INK,.1),(.44,GL,.2)): panel(oval(1.22*f,.38,2*r,2*r,8),c,y-l)
    k.box((.13,.1,.8),INK,bevel=0,at=(1.22*f,y-.36,.38),studs=False)
    panel(poly(1.25*f,1.03,[(-.85,-.32),(.95,.02),(.95,.42),(-.85,.1)] if f>0 else mir([(-.85,-.32),(.95,.02),(.95,.42),(-.85,.1)])),D,y-.3,th=.5)
k.tube([(0,y+.3,.35),(0,y-.9,.4),(0,y-1.9,.05),(0,y-2.35,-.75)],[.8,.7,.45,.03],CR,seg=6,studs=False,smooth=False)
k.tube([(0,y+.3,-.4),(0,y-.7,-.5),(0,y-1.4,-.85)],[.62,.46,.03],B3,seg=6,studs=False,smooth=False); k.blob((.95,1.7,.35),INK,e=.7,nu=8,nv=4,at=(0,y-.45,-.13),studs=False)
k.group(n,T(.15,-.05,5.95,rz=-13,ry=-3))
drops(7.4,3.6,3.1,60)
# TOP: one tall eye over hanging fangs, horned
n=len(k.parts); y=block((4.7,3.9,2.7),B3)
panel([(0,-.85),(.55,-.3),(.72,.3),(.45,.85),(0,1.12),(-.45,.85),(-.72,.3),(-.55,-.3)],INK,y-.03); panel(poly(0,.12,[(0,-.75),(.42,-.2),(.48,.25),(.28,.62),(0,.78),(-.28,.62),(-.48,.25),(-.42,-.2)]),GL,y-.14); k.box((.17,.1,1.15),INK,bevel=0,at=(0,y-.29,.13),studs=False)
for f in (1,-1):
    for q,c,l in (([(.85,.95),(2.05,1.25),(2.05,.75),(1.0,.35)],D,.05),([(.95,.1),(2.0,.45),(2.0,.05),(1.0,-.25)],CR,.05),([(.9,-.45),(1.95,-.2),(1.95,-.6),(.95,-.8)],D,.05)): panel(q if f>0 else mir(q),c,y-l)
k.box((4.4,.7,.45),D,bevel=.1,at=(0,y+.1,-1.2),studs=False)
for x,l in ((.3,.6),(.72,.95),(1.9,2.1)): k.cone((x,y-.05,-1.25),(x*1.03,y-.25,-1.3-l),.3,CR,seg=4,smooth=False,mirror=True)
k.tube([(1.9,.1,.8),(3.1,.1,1.0),(3.75,0,1.9),(3.5,-.3,3.1)],[.75,.62,.42,.03],D,seg=6,studs=False,smooth=False,mirror=True)
for x,l in ((0,1.6),(.75,1.15),(1.45,.8)): 
    for s in ((1,-1) if x else (1,)): k.crystal((s*x,-.2,1.2),(s*x*1.25,.25,1.35+l),.42,J if x==0 else JD,seg=5)
k.group(n,T(-.1,-.35,8.9,rx=5,rz=8,ry=3))
# jelly arms carrying wooden claws, set in the middle block
for s,P in ((1,[(1.8,0,5.9,.6),(3.5,-.2,6.3,.55),(4.7,-.9,5.4,.5),(4.6,-1.9,4.2,.5)]),(-1,[(-1.8,0,5.9,.6),(-3.4,-.3,5.3,.55),(-4.3,-.9,3.9,.5),(-4.1,-1.7,2.6,.5)])):
    limb(k,P,7,J,seg=8); x,y_,z,_=P[-1]
    m=len(k.parts); k.box((1.9,1.5,1.3),B,bevel=.22,at=(0,0,-.2))
    for i in (-1,0,1): k.cone((i*.58,-.6,-.35),(i*.8,-1.5,-1.75),.3,CR,mid=(i*.72,-1.45,-.65),seg=4,smooth=False)
    k.cone((-s*.8,-.2,-.3),(-s*1.35,-.9,-1.2),.26,CR,seg=4,smooth=False); k.group(m,T(x,y_,z-.35,rx=-8,rz=s*8))
# four stump legs
for x,y in ((1.6,-1.25),(1.6,1.25)):
    k.tube([(x,y,1.6),(x*1.12,y*1.15,.9)],[.75,.7],J,seg=8,studs=False,mirror=True); k.box((1.75,1.85,1.05),B2,bevel=.22,at=(x*1.18,y*1.25,.53),mirror=True)
    for i in (-1,0,1):
        if y<0: k.cone((x*1.18+i*.5,y*1.25-.8,.4),(x*1.18+i*.6,y*1.25-1.55,.03),.24,CR,seg=4,smooth=False,mirror=True)
k.nostuds((0,-2.4,2.6),2.2); k.nostuds((0,-2.2,6.1),2.2); k.nostuds((0,-2.6,9.0),2.2); k.glow(GL); zdone(k,spots=([B3,D],.12))
