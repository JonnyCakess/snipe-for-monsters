import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z4 import *
k=zsetup('S029_Croakoze',pitch=.77)
B,D,DD,CR,INK,GL,BONE,SAC='#9be07a','#4a9a52','#17352b','#f2f7c4','#0d1f18','#ffa41a','#f7f3dc','#ff6a4a'
# six-legged stilt frog: small body slung between knees that stand above its head
k.blob((3.5,5.0,3.0),B,e=.8,ev=.8,nu=14,nv=7,at=(0,1.7,4.6),rot=(-16,0,0)); body=Surf(k.parts[-1]); O=(0,1.7,4.6)
for a in (28,62): wrap(k,body,O,[Vector((cos(rad(a))*.62,t,sin(rad(a))*.62)) for t in (-1.2,0,1.2)],DD,r=.3,lift=.05,mirror=True)
n=len(k.parts)
hb.lathe(k,[(0,-1.5),(1.3,-1.4),(2.15,-.95),(2.5,-.2),(2.4,.45),(1.8,1.1),(.9,1.45),(0,1.5)],B,seg=22,sy=.85); hd=Surf(k.parts[-1])
# the croak: jaw dropped wide, one crossed pair of fangs in every corner
M=[(-2.0,.12),(-1.2,.42),(0,.5),(1.2,.42),(2.0,.12),(1.75,-.55),(1.15,-1.05),(0,-1.2),(-1.15,-1.05),(-1.75,-.55)]
decal(k,hd,poly(0,0,M,sub=2),INK,lift=.12,rings=3,centre=(0,-.3)); decal(k,hd,oval(0,-.72,1.7,.62,8),'#a3324f',lift=.2)
L=[]
for x,z in poly(0,0,M,sub=2)+[M[0]]: p,m=hd.at(x*1.04,-.3+(z+.3)*1.08); L.append(p+m*.05)
k.tube(L,[.17]*len(L),D,seg=5,studs=False)
teeth(k,hd,[(-1.45,.42),(1.45,.42)],[1.5],BONE,r=.3,out=.4,lean=-.12); teeth(k,hd,[(-.95,.5),(-.4,.55),(.15,.55),(.75,.52)],[.38,.55,.35,.5],BONE,r=.2,out=.4)
teeth(k,hd,[(-1.0,-1.1),(1.0,-1.1)],[1.0],BONE,down=False,r=.24,out=.3,lean=.12)
# whip tongue with a barbed hook
limb(k,[(.1,-1.7,-.6,.38),(.4,-3.0,-.9,.34),(1.5,-4.1,-.9,.3),(2.7,-4.5,-.1,.26),(2.7,-4.6,.9,.26),(2.0,-4.7,.9,.32)],8,'#d9486b',seg=6,studs=False)
for d in ((-.7,-.1,-.6),(-.75,-.3,.35),(-.1,-.5,.75)): k.cone((2.0,-4.7,.9),(2.0+d[0]*1.1,-4.7+d[1],.9+d[2]*1.1),.2,INK,seg=5)
# two throat bladders blown up beside the jaw
for r,z in ((1.25,-.75),): 
    k.blob((2.3,2.2,2.3),SAC,e=.95,nu=11,nv=6,at=(2.75,-.35,-1.0),mirror=True,studs=False); s=Surf(k.parts[-2])
    for a in (-115,-65): wrap(k,s,(2.75,-.35,-1.0),[(cos(rad(a))+.35,sin(rad(a)),t) for t in (.8,.1,-.7)],'#a82a2e',r=.1,seg=4,mirror=True)
# bulging eyes, heavy lids, whip antennae
k.blob((1.75,1.7,1.7),B,e=.95,nu=11,nv=5,at=(1.45,-.55,1.5),mirror=True,studs=False)
k.eye((1.55,-1.3,1.55),(1.45,1.1),GL,INK,yaw=16,tilt=-16,slit=.14)
k.blob((2.15,2.2,2.0),DD,e=.95,nu=11,nv=3,z0=.1,at=(1.5,-.74,1.66),rot=(13,-28,14),mirror=True,studs=False)
for x in (.35,): decal(k,hd,oval(x,.95,.18,.34,7,tilt=-30),INK,lift=.05,mirror=True)
for s,q in ((1,1),(-1,1.2)): limb(k,[(.55*s,-.4,1.3,.2),(.8*s,-.7,2.8*q,.12),(1.5*s,-1.6,3.7*q,.09),(2.0*s,-2.3,3.3*q,.12)],6,DD,seg=5,studs=False); k.crystal((2.0*s,-2.25,3.45*q),(2.1*s,-2.5,2.6*q),.28,SAC)
k.group(n,T(0,-1.5,5.2,rx=6,s=1.2))
k.blob((3.0,3.2,1.6),CR,e=.8,nu=12,nv=5,at=(0,.4,3.6),rot=(-10,0,0),studs=False)
# six stilts, knees high, banded; sucker toes with hooks
for hx,hy,kx,ky,kz,fx,fy,r in ((1.2,-.6,3.5,-1.9,6.0,4.3,-3.3,.62),(1.5,1.4,4.2,1.3,7.0,5.4,.7,.66),(1.2,3.2,3.4,4.6,7.6,4.3,5.0,.8)):
    P=[(hx,hy,4.5,r*1.15),(hx+(kx-hx)*.55,hy+(ky-hy)*.55,4.5+(kz-4.5)*.68,r*1.05),(kx,ky,kz,r*.8),(kx+(fx-kx)*.62,ky+(fy-ky)*.55,3.4,r*.55),(fx,fy,.45,r*.5)]
    limb(k,P,7,B,seg=7,mirror=True); p,q=curve(P,20)
    for i in (5,14): k.tube([p[i-1],p[i],p[i+1]],[q[i-1]*1.06,q[i]*1.1,q[i+1]*1.06],DD,seg=7,studs=False,mirror=True)
    k.cone(tuple(p[10]-Vector((0,0,.05))),tuple(p[10]+Vector((.35,.1,1.15))),q[10]*.7,DD,seg=5,mirror=True)
    y0=math.degrees(math.atan2(fy-hy,fx-hx))*.5-35
    for u in (-48,0,48):
        a=rad(y0+u); c=Vector((cos(a),sin(a),0)); f=Vector((fx,fy,.4)); t=f+c*1.0; t.z=.2; k.tube([f,f+c*.7-Vector((0,0,.12)),t,t+c*.3],[r*.42,.15,.3,.1],SAC,seg=5,studs=False,mirror=True)
        k.cone(tuple(t+Vector((0,0,.03))+c*.1),tuple(t+c*.8-Vector((0,0,.18))),.13,INK,seg=4,mirror=True)
for x,y,l in ((.5,1.3,.9),(-.6,2.2,1.2),(.3,3.0,.7)): drip(k,(x,y,3.4),l,.3,D,seg=5)
k.nostuds((0,-3.6,5.2),2.3); k.glow(GL); zdone(k)
