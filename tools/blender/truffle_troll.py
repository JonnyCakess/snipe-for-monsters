import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_zone import *
k=zsetup('S013_Truffle_Troll',pitch=.78)
B,D,DD,V,INK,GL,BONE,CR='#9c6bff','#5d35b0','#3a2070','#cdb4ff','#140a24','#ffb21a','#efe4cd','#e9d6ff'; CLUB='#d23f78'
# hunchbacked hulk, all shoulders; the hump is a warty truffle
hb.lathe(k,[(0,2.0),(1.5,2.1),(2.2,2.9),(2.5,4.0),(2.75,5.1),(2.6,6.1),(1.8,6.9),(0,7.2)],B,seg=20,sy=.78,at=(0,.4,0)); body=Surf(k.parts[-1])
hb.rock(k,(5.4,3.7,4.0),DD,(0,1.7,6.2),rot=(-14,0,0),e=.7,seed=5,j=.05,nu=12,nv=7); hump=Surf(k.parts[-1])
for a,e in ((20,10),(55,32),(90,8),(125,30),(160,12),(90,58),(35,60),(145,60),(70,-22),(112,-24),(-8,40),(188,40)):
    p,m=hump.out((0,1.7,6.2),(cos(rad(a))*cos(rad(e)),sin(rad(a))*cos(rad(e)),sin(rad(e)))); k.tube([p-m*.15,p+m*.4,p+m*.62],[.55,.36,.05],D,seg=5,studs=False,smooth=False)
# head hangs in front of the chest
n=len(k.parts)
k.blob((2.9,2.3,2.4),B,e=.75,ev=.8,nu=20,nv=9); hd=Surf(k.parts[-1])
k.eye((0,-1.12,.52),(1.8,1.05),GL,INK,mirror=False,slit=.1,rim=1.22,nu=16)
k.tube([(-1.45,-.8,1.35),(-.55,-1.4,1.12),(.15,-1.48,.98),(1.0,-1.2,1.3),(1.6,-.7,1.75)],[.12,.36,.36,.3,.05],DD,seg=6,studs=False,smooth=False)      # one crooked brow, torn at the end
k.tube([(0,-1.0,-.3),(0,-1.6,-.42),(.05,-2.15,-.62),(.08,-2.2,-1.15)],[.25,.36,.42,.05],D,seg=8,studs=False); k.cone((.2,-2.45,-.35),(.38,-2.75,-.08),.16,V,seg=5)
i=len(k.parts); k.blob((3.2,2.3,1.35),B,e=.65,ev=.8,nu=18,nv=7,at=(0,-.35,0),studs=False); k.blob((2.7,1.95,.4),INK,e=.65,nu=12,nv=4,at=(0,-.35,.52),studs=False)
for x,y,l,r,b in ((1.12,-1.15,1.75,.34,.35),(.62,-1.35,.45,.24,0),(1.4,-.6,.5,.22,0)): k.cone((x,y,.45),(x*1.02+b,y-.12,.5+l),r,BONE,mid=(x+b*1.1,y-.28,.5+l*.5),seg=6,mirror=True)
k.cone((-.15,-1.42,.45),(-.1,-1.5,.85),.22,BONE,seg=5); k.group(i,T(0,-.35,-1.35,rx=6))
k.tube([(1.2,.1,.1),(2.1,.35,.5),(3.0,.5,.35)],[.35,.42,.02],D,seg=5,studs=False,mirror=True,smooth=False)
for y,l,r in ((-.75,.9,.3),(-.2,1.45,.4),(.45,1.6,.42),(1.0,1.1,.34)): k.crystal((0,y,.85),(0,y+.55,1.15+l),r,CLUB,seg=5)
k.group(n,T(0,-2.35,5.9,rx=6,s=1.12))
# arms: one drags its knuckles, one shoulders an uprooted toadstool for a club
k.tube([(2.2,.2,5.8),(3.6,.1,4.7),(3.75,-.7,3.1),(3.6,-1.2,1.7)],[1.15,.95,.85,1.0],B,seg=9)
k.blob((2.1,2.0,1.7),D,e=.65,nu=12,nv=6,at=(3.6,-1.35,1.05))
for i in range(4): x=2.9+.46*i; k.blob((.52,.9,.75),D,e=.7,nu=8,nv=5,at=(x,-2.2,.55),studs=False); k.cone((x,-2.45,.45),(x+.03,-3.05,.03),.18,INK,seg=5)
k.tube([(-2.2,.2,5.9),(-3.8,-.1,5.3),(-4.2,-1.1,4.6),(-3.95,-1.9,4.9)],[1.15,.95,.8,.75],B,seg=10)
n=len(k.parts)
k.tube([(0,0,-2.3),(.05,0,-.6),(-.05,0,1.2),(0,0,2.9)],[.32,.42,.45,.62],BONE,seg=9,studs=False)
for a in range(0,360,60): k.cone((cos(rad(a))*.15,sin(rad(a))*.15,-2.1),(cos(rad(a))*.8,sin(rad(a))*.8,-3.0-.2*(a%120>0)),.17,CR,seg=4)
hb.lathe(k,[(0,4.7),(.9,4.5),(1.6,3.85),(1.95,3.0),(1.85,2.65),(1.3,2.75),(0,2.8)],CLUB,seg=15); cp=Surf(k.parts[-1])
for i in range(9): a=rad(40*i); p,m=cp.out((0,0,3.2),(cos(a),sin(a),(.12,.75)[i%2])); k.cone(tuple(p-m*.1),tuple(p+m*.9),.34,BONE,seg=5)
k.blob((1.35,1.5,1.3),D,e=.7,nu=12,nv=6,at=(0,.05,-.2),studs=False)
for i in range(3): k.tube([(.5,-.35,.25-.42*i),(-.1,-.75,.25-.42*i),(-.6,-.35,.25-.42*i)],[.24,.26,.2],D,seg=6,studs=False)
k.group(n,T(-3.95,-2.15,5.15,rx=8,ry=-24))
# short bowed legs, stump tail
k.tube([(1.1,.4,2.8),(1.75,.1,1.7),(1.5,.0,.6)],[1.0,.85,.75],B,seg=9,mirror=True)
clawfoot(k,(1.6,-.35,.42),(1.7,1.8,.84),D,INK,n=3,l=.6,r=.22,nu=12,nv=5)
k.tube([(0,1.7,2.9),(0,2.9,2.3),(0,3.7,2.7)],[.7,.42,.04],D,seg=7,studs=False)
k.nostuds((0,-3.6,5.6),1.9); k.glow(GL); zdone(k)
