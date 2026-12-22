import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z4 import *
k=zsetup('S031_Bogwitch_Blob',pitch=.87)
B,D,DD,L,INK,GL,BONE='#b05cff','#7a2fc4','#43186e','#dcb3ff','#170a24','#3dffd0','#f4ecd2'; POT,POT2,HAT,LEAF,WEED='#34506a','#1d2c40','#2b2350','#7fd13a','#2f6b3a'
# a cauldron that walks on bird legs
hb.lathe(k,[(0,1.9),(2.3,2.6),(2.85,3.5),(2.8,4.4),(2.4,5.0),(2.35,5.2),(2.85,5.45),(2.8,5.8),(0,5.8)],POT,seg=18); pot=Surf(k.parts[-1])
for s in (1,-1): k.tube([(2.75*s,-.55,4.5),(3.4*s,-.65,4.35),(3.55*s,0,3.7),(3.4*s,.65,4.35),(2.75*s,.55,4.5)],[.17]*5,POT2,seg=4,studs=False)
limb(k,[(1.1,.5,2.5,.75),(1.75,1.2,1.7,.55),(1.75,.35,.9,.33),(1.75,.0,.3,.36)],5,LEAF,seg=7,mirror=True,studs=False)
for a,l in ((-125,1.6),(-90,1.9),(-55,1.6),(90,1.2)): c,s=cos(rad(a)),sin(rad(a)); k.tube([(1.75,.0,.4),(1.75+c*l*.6,s*l*.6,.5),(1.75+c*l,s*l,.22)],[.34,.27,.2],LEAF,seg=5,studs=False,mirror=True); k.cone((1.75+c*l*.93,s*l*.93,.32),(1.75+c*(l+.8),s*(l+.8),.0),.22,INK,mid=(1.75+c*(l+.45),s*(l+.45),.38),seg=5,mirror=True)
# she boils over the rim
k.blob((5.5,5.5,1.5),B,e=.9,nu=16,nv=5,at=(0,0,6.05)); ov=Surf(k.parts[-1])
for a,l,r in ((-150,1.5,.5),(-115,2.3,.6),(-68,1.6,.5),(-32,2.6,.62),(20,1.6,.5),(65,2.3,.58),(118,1.7,.5),(165,2.2,.58)):
    c,s=cos(rad(a)),sin(rad(a)); limb(k,[(c*2.0,s*2.0,6.1,r*1.2),(c*2.85,s*2.85,5.85,r*1.1),(c*3.0,s*3.0,5.8-l*.45,r*.7),(c*2.98,s*2.98,5.8-l*.85,r*.95),(c*2.95,s*2.95,5.6-l,.08)],5,B if r>.52 else D,seg=6,studs=False)
# hunched pear of a body and head in one skin
hb.lathe(k,[(0,-3.2),(2.3,-3.2),(2.35,-2.3),(1.95,-1.35),(1.75,-.6),(1.95,.3),(1.95,1.1),(1.5,1.9),(0,2.1)],B,seg=20,sy=.9,at=(0,-.1,9.0)); hd=Surf(k.parts[-1])
# face: glare under the brim, hooked nose, crooked mouth, jutting chin
E=[(-.72,.30),(-.1,.24),(.45,.0),(.72,-.32),(.2,-.46),(-.4,-.3)]
for s,q in ((1,1.18),(-1,.95)):
    o=[(-x*s,y) for x,y in E][::s]; x0=.92
    decal(k,hd,poly(x0*s,9.72,o,s=q*1.18,sub=2),INK,lift=.05); decal(k,hd,poly(x0*s,9.71,o,s=q*.86,sub=2),GL,lift=.12,bulge=.05); decal(k,hd,oval(x0*s-.08*s,9.62,.13,.4*q,6),INK,lift=.24)
limb(k,[(0,-1.6,9.75,.32),(.02,-2.4,9.6,.42),(.05,-3.3,9.2,.34),(.08,-3.7,8.6,.2),(.08,-3.55,8.2,.02)],6,D,seg=7,studs=False); k.blob((.32,.3,.32),LEAF,e=1,nu=7,nv=4,at=(.32,-2.75,9.75),studs=False)
top=lambda t:8.55+.42*t*t+.28*t; bot=lambda t:7.75+.55*t*t+.45*t
decal(k,hd,grin(1.4,top,bot,12),INK,lift=.05); 
for f in (top,bot): k.tube([hd.at(1.45*t,f(t))[0]+hd.at(1.45*t,f(t))[1]*.05 for t in [-1+i/5 for i in range(11)]],[.05]+[.13]*9+[.05],DD,seg=5,studs=False)
teeth(k,hd,[(1.4*t,top(t)) for t in (-.72,-.05,.55,.8)],[.6,.38,.85,.4],BONE,r=.19,out=.15); teeth(k,hd,[(1.4*t,bot(t)) for t in (-.4,.2,.72)],[.75,.5,.6],BONE,down=False,r=.2,out=.18)
limb(k,[(0,-1.2,7.2,.75),(0,-2.1,7.05,.55),(0,-2.75,7.3,.32),(0,-2.95,7.75,.03)],5,B,seg=8,studs=False)
# crooked hat on a lily pad brim
n=len(k.parts)
m=lambda a,i:1+(.05*sin(rad(4*a))+.03*sin(rad(7*a+50)) if 1<=i<=4 else 0)
hb.lathe(k,[(0,-.12),(3.2,-.32),(3.55,-.28),(3.3,.02),(1.75,.2),(0,.25)],LEAF,seg=20,mod=m,smooth=False)
for a in range(0,360,72): c,s=cos(rad(a+20)),sin(rad(a+20)); k.tube([(c*1.8,s*1.8,.22),(c*3.1,s*3.1,.08)],[.1,.05],WEED,seg=4,studs=False)
limb(k,[(0,0,0,1.75),(0,.1,1.3,1.35),(.1,.35,2.5,.95),(.55,.5,3.6,.62),(1.5,.3,4.3,.4),(2.5,-.1,3.9,.22),(2.8,-.3,3.2,.02)],8,HAT,seg=12)
limb(k,[(1.72*cos(rad(a)),1.72*sin(rad(a)),.42,.26) for a in range(0,361,45)],8,GL if 0 else DD,seg=4,studs=False)
k.tube([(-.1,-1.75,.62),(-.1,-2.02,.6)],[.55,.42],LEAF,seg=6,studs=False,smooth=False); k.blob((.42,.2,.62),INK,e=1,nu=8,nv=4,at=(-.1,-2.02,.6),studs=False)
drip(k,(2.75,-.3,3.5),1.1,.3,GL)
k.group(n,T(.0,.1,10.55,rx=-9,ry=7))
# weed hair
for a,l,r in ((-20,2.6,.45),(4,3.2,.55),(33,2.9,.6),(68,3.3,.6),(106,3.1,.6),(144,3.4,.6),(176,3.1,.55),(200,2.5,.45)):
    c,s=cos(rad(a)),sin(rad(a)); k.tube([(c*1.75,s*1.6,10.5),(c*2.2,s*2.0,10.4-l*.45),(c*2.05+.1,s*1.9,10.4-l*.8),(c*2.4,s*2.2,10.3-l)],[r,r*.8,r*.5,.03],WEED if a%8!=4 else D,seg=5,smooth=False,studs=False)
# arms: one ladle, one reaching claw
def hand(p,d,up,l=1.0):
    p=Vector(p); d=Vector(d).normalized(); u=Vector(up).normalized(); w=d.cross(u); k.blob((.95,.95,.75),B,e=.85,nu=9,nv=5,at=p,studs=False)
    for a in (-1.1,-.35,.4,1.15): q=d*(1-.15*abs(a))+w*a*.75; k.tube([p+w*a*.3,p+q*.75*l+u*.35,p+q*1.55*l-u*.3],[.24,.2,.02],INK,seg=5,studs=False)
limb(k,[(-1.5,-.4,7.2,.8),(-3.2,-.8,7.3,.55),(-4.3,-1.6,8.4,.42),(-4.6,-2.9,9.3,.36)],6,B,seg=7); hand((-4.6,-3.0,9.35),(-.1,-1,.35),(0,.35,1),1.15)
limb(k,[(1.5,-.4,7.2,.8),(3.3,-.5,6.9,.55),(4.2,-1.6,7.0,.42),(3.9,-2.7,7.5,.38)],6,B,seg=7); hand((3.9,-2.75,7.55),(-1,-.35,.0),(0,-.5,1),.75)
k.tube([(4.9,-2.6,11.2),(3.95,-2.85,7.6),(3.35,-3.0,5.2)],[.2,.17,.19],BONE,seg=6,studs=False); k.blob((.55,.5,.5),BONE,e=.9,nu=7,nv=4,at=(4.95,-2.6,11.3),studs=False)
k.blob((1.5,1.5,1.3),POT2,e=.95,nu=10,nv=4,z1=.2,at=(3.2,-3.0,4.9),studs=False); k.tube([(3.2,-3.0,4.85),(3.2,-3.0,5.12)],[.66,.62],GL,seg=10,studs=False); drip(k,(3.0,-3.55,4.9),1.6,.24,GL)
# eel tail out of the pot, bubbles, skull charm
limb(k,[(0,2.2,6.0,.7),(.3,3.8,6.4,.55),(.9,4.6,5.2,.45),(1.8,4.8,4.2,.35),(2.7,4.3,4.6,.02)],7,D,seg=6,studs=False)
for x,y,z,r in ((1.9,-1.5,6.75,.42),(-1.8,-1.7,6.7,.34),(2.2,.9,6.8,.5)): k.blob((2*r,2*r,2*r),L,e=1,nu=7,nv=4,at=(x,y,z),studs=False)
k.nostuds((0,-2.2,9.0),2.1); k.glow(GL); zdone(k)
