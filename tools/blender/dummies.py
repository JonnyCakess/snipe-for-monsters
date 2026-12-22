"""The 23 training dummies. python3 tools/blender/dummies.py [names | numbers | a-b]   (FAST=1 for a quick look; pictures in $SHOTS or /tmp/gear)
Units: game studs before the final fit (stud pitch P), feet / base on z=0, front = -Y. Crossed-out X eyes are the family sign."""
import sys,math; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_gear import *
F3=('-y','+x','-x','+z'); A4=('-y','+y','+x','-x','+z'); P=.6
def new(n,**k): k.setdefault('stud_seg',7); k.setdefault('pitch',P); return G(n,**k)
def pol(a,r,z=0): return (r*math.sin(rd(a)),-r*math.cos(rd(a)),z)          # a=0 is the front
def base(k,col,top,r=2.3,seg=12,h=.6,studs=True):                          # round plinth
    k.lathe([(0,r+.12),(.12,r+.2),(h*.7,r+.2),(h*.85,r+.08)],col,axis='z',seg=seg,studs=False); k.lathe([(h*.5,r-.05),(h+.12,r-.05),(h+.22,r-.17)],top,axis='z',seg=seg,studs=studs,only=('+z',))
def bull(k,at,r,yaw=0,cols=('#c9302c','#f4ead2','#c9302c')):               # painted target on the chest
    for i,c in enumerate(cols): q=r*(1-.34*i); d=.05+.05*i; k.lathe([(0,q),(-d,q),(-d-.03,q-.04)],c,at=at,seg=14,studs=False,rot=(0,0,yaw))
def maw(k,at,w,h,n,col=BONE,ink=INK,glow=None,l=None,r=None,low=True,e=.7,d=.35):       # jagged mouth
    x,y,z=at; k.blob((w,d,h),ink,e=e,nu=14,nv=5,at=at,studs=False); l=l or h*.55; r=r or w/n*.5
    if glow: k.blob((w*.55,d*.8,h*.35),glow,e=.9,nu=10,nv=4,at=(x,y-d*.22,z-h*.08),studs=False)
    k.teeth((x-w*.44,y-d*.35,z+h*.42),(x+w*.44,y-d*.35,z+h*.42),n,l,r,col=col,lean=(0,-.05))
    if low: k.teeth((x-w*.38,y-d*.35,z-h*.42),(x+w*.38,y-d*.35,z-h*.42),max(2,n-1),l*.8,r*.9,col=col,up=1,lean=(0,-.05),jag=(1,.6,.8))
def claws(k,at,n,l,r,col=BONE,spread=.3,fwd=-.35,mirror=True,seg=5):
    for i in range(n): d=(i-(n-1)/2)*spread; k.cone((at[0]+d,at[1],at[2]),(at[0]+d*1.5,at[1]+fwd,at[2]-l),r,col,mid=(at[0]+d*1.4,at[1]+fwd*.9,at[2]-l*.45),seg=seg,mirror=mirror)

def wood_dummy():
    k=new('Wood_Dummy'); C,D,L,R='#9b6a3c','#5a3a1e','#c4935a','#8d7448'
    k.box((4.6,1.2,.5),D,bevel=.1,at=(0,0,.25),only=('+z','-y')); k.box((1.2,4.4,.5),D,bevel=.1,at=(0,0,.32),only=('+z','-y'))
    k.lathe([(.3,.62),(2.4,.55)],D,axis='z',seg=9,studs=False,smooth=False)
    for x in (.62,): k.cone((x*2.2,-.1,.5),(.35,0,2.0),.2,D,mirror=True)
    k.lathe([(1.9,1.2),(2.05,1.36),(4.9,1.3),(5.05,1.15)],C,axis='z',seg=12)
    for z in (2.5,4.55): k.ring((0,0,z),1.33,.16,R,axis='z',seg=12); 
    bull(k,(0,-1.28,3.55),.82)
    # crossbar arms, splintered ends
    k.lathe([(-2.9,.38),(-2.8,.46),(2.8,.46),(2.9,.38)],D,at=(0,.1,4.75),axis='x',seg=9,only=('-y','+y','+z'))
    for a in range(5): c,s=math.cos(1.26*a),math.sin(1.26*a); k.cone((2.75,.1+c*.22,4.75+s*.22),(3.35+.25*(a%2),.1+c*.3,4.75+s*.34),.2,L,seg=4,mirror=True)
    k.ring((1.9,.1,4.75),.5,.13,R,axis='x',seg=9,mirror=True)
    # log head with a hacked-in face and a split top
    k.lathe([(4.95,1.0),(5.1,1.2),(7.0,1.16)],C,axis='z',seg=12); k.lathe([(6.95,1.02),(7.06,.98)],L,axis='z',seg=12,studs=False)
    for a,l in ((20,.9),(75,.5),(130,1.1),(190,.6),(240,1.25),(310,.7)): p=pol(a,.88,6.8); k.cone(p,(p[0]*1.15,p[1]*1.15,7.0+l),.36,C,seg=4)
    k.xeye((.48,-1.12,6.25),.5,'#ffd23a',back=INK,mirror=True,yaw=14); k.box((.95,.25,.24),D,bevel=.05,at=(.5,-1.2,6.72),rot=(0,-20,14),studs=False,mirror=True)
    maw(k,(0,-1.12,5.5),1.25,.5,5,col=L)
    k.horn([(-.3,.2,7.0),(-.35,.2,7.6),(-.7,.1,7.9)],.12,'#4d7a2c',n=3); k.blob((.55,.16,.3),'#6fb53a',e=1,nu=8,nv=4,at=(-.95,.1,7.95),rot=(0,25,0),studs=False)
    for x,z in ((.9,2.9),(-.95,4.2)): k.cone((x,-1.0,z),(x*1.15,-1.75,z+.12),.09,STEEL,seg=5)
    k.done('dummy',1)

def straw_dummy():
    k=new('Straw_Dummy'); C,D,B,RD,SK='#e8c46a','#b98a34','#5d3b20','#b3261e','#cdb27a'
    base(k,B,'#7b5230',r=1.9,seg=10,h=.45); k.lathe([(.4,.26),(5.4,.24)],B,axis='z',seg=8,studs=False); k.lathe([(-2.95,.24),(2.95,.24)],B,at=(0,.15,4.75),axis='x',seg=7,studs=False)
    # ragged coat
    k.blob((2.7,1.75,2.9),'#6b4a34',e=.5,ev=.6,nu=18,nv=8,taper=.95,at=(0,0,3.75),only=A4)
    for i in range(12): a=30*i+10; p=pol(a,1.0,2.7); k.slab([(-.36,.2),(.36,.2),(.1,-.75-.4*(i%3)),(-.1,-.6)],.14,'#6b4a34' if i%2 else '#54382a',bevel=0,at=(p[0]*1.22,p[1]*.82,2.75),rot=(0,0,a),studs=False)
    for i in range(9): a=40*i; p=pol(a,.7,2.7); k.cone(p,(p[0]*1.5,p[1]*1.4,1.35+.25*(i%3)),.26,C,seg=4)
    k.box((.95,.12,.95),RD,bevel=0,at=(.45,-.88,3.9),rot=(0,8,0),studs=False); k.line([(0,-.9,4.3),(.1,-1.0,3.95),(-.05,-.98,3.6)],.05,C)
    k.ring((0,0,2.9),1.12,.13,C,axis='z',seg=12,sq=1)
    k.limb([(.9,.1,4.8),(1.9,.12,4.85),(2.6,.0,4.35)],.62,.55,'#6b4a34',n=3,seg=9,mirror=True)
    for i in range(6): d=(i-2.5)*.16; k.cone((2.55+d*.4,0+d*.7,4.45),(3.0+d*.9,-.35+d*1.6,3.3-.3*(i%2)),.17,C,seg=4,mirror=True)
    # sack head, stitched grin, drooping hat
    k.blob((2.1,1.9,2.0),SK,e=.75,nu=16,nv=9,at=(0,-.1,6.1)); k.ring((0,0,5.2),.62,.17,RD,axis='z',seg=10)
    k.xeye((.46,-.98,6.3),.52,'#ffb02e',back=INK,mirror=True,yaw=16)
    M=[(-.75,-.9,5.85),(-.4,-1.08,5.55),(0,-1.14,5.5),(.4,-1.08,5.55),(.75,-.9,5.85)]; k.line(M,.075,INK)
    for i in range(7): t=i/6; x=-.66+1.32*t; k.box((.07,.12,.34),INK,bevel=0,at=(x,-1.1+abs(x)*.22,5.5+x*x*.55),studs=False)
    k.lathe([(6.9,2.05),(7.0,2.1),(7.12,1.95),(7.25,1.1)],C,axis='z',seg=14,rot=(-6,5,0),only=('+z',)); k.tube([(0,0,7.0),(.05,.1,7.7),(.15,.2,8.4),(.6,.35,8.95),(1.15,.3,8.85)],[1.12,.9,.62,.36,.05],C,seg=10,only=('-y','+y','+x','-x')); k.ring((.02,.05,7.32),1.08,.17,RD,axis='z',seg=12)
    for i in range(11): a=33*i; p=pol(a,1.95,7.0); k.cone(p,(p[0]*1.25,p[1]*1.25,6.55+.12*(i%3)),.17,D,seg=4)
    k.done('dummy',2)

def stone_dummy():
    k=new('Stone_Dummy'); C,D,L,M='#9aa3ad','#5e6670','#bcc4cc','#5f8f3a'
    for x,y,s in ((1.0,.2,1.5),(-1.1,.1,1.4)): k.blob((s,1.7,1.4),D,e=.4,nu=10,nv=5,at=(x,y,.7),smooth=False,only=F3)
    k.blob((3.5,2.5,2.9),C,e=.42,nu=14,nv=8,taper=1.25,at=(0,.1,2.9),smooth=False,only=A4); k.blob((3.3,2.3,.6),D,e=.5,nu=12,nv=3,at=(0,.1,1.75),smooth=False,studs=False)
    for i in range(7): p=pol(-66+22*i,1.62,1.8); k.blob((.55,.4,.45),L,e=.6,nu=8,nv=4,at=(p[0],p[1]*.78+.05,1.85),studs=False,smooth=False)
    # sunken head
    k.blob((2.3,2.0,1.8),L,e=.42,nu=14,nv=7,at=(0,-.75,4.9),smooth=False); k.box((2.3,.7,.5),D,bevel=.12,at=(0,-1.65,5.35),rot=(8,0,0),studs=False)
    k.xeye((.5,-1.76,4.95),.42,'#7dffcf',back=INK,mirror=True); maw(k,(0,-1.72,4.35),1.5,.55,4,col=C,e=.5)
    # shoulder boulders, one arm bigger, fists on the ground
    k.blob((2.0,1.9,1.7),C,e=.45,nu=12,nv=6,at=(2.0,.1,4.6),smooth=False,only=A4); k.blob((1.7,1.7,1.5),D,e=.45,nu=12,nv=6,at=(-1.95,.1,4.45),smooth=False,only=A4)
    k.limb([(2.3,0,4.2),(2.75,-.2,3.0)],.62,.6,D,n=1,seg=7,smooth=False,studs=False); k.limb([(-2.2,0,4.0),(-2.5,-.2,3.0)],.52,.5,C,n=1,seg=7,smooth=False,studs=False)
    k.blob((1.5,1.6,1.9),C,e=.42,nu=10,nv=6,at=(2.75,-.45,1.9),smooth=False,only=F3); k.blob((1.2,1.3,1.4),L,e=.42,nu=10,nv=6,at=(-2.55,-.4,2.2),smooth=False,only=F3)
    for x in (2.35,2.75,3.15): k.blob((.36,.45,.6),D,e=.5,nu=6,nv=4,at=(x,-1.15,1.35),studs=False,smooth=False)
    for x in (-2.85,-2.5,-2.15): k.blob((.32,.4,.5),D,e=.5,nu=6,nv=4,at=(x,-1.0,1.75),studs=False,smooth=False)
    # moss, rock spikes, glowing cracks
    for x,y,z,s in ((1.9,.1,5.42,1.5),(-1.9,.2,5.15,1.2),(.4,-.4,5.78,.9)): k.blob((s,s*.9,.35),M,e=.8,nu=10,nv=4,at=(x,y,z),studs=False)
    for a,b,r in (((2.4,.5,5.1),(3.1,1.0,6.4),.42),((1.6,.7,5.2),(1.7,1.3,6.7),.45),((-2.2,.5,4.9),(-2.9,.9,6.0),.4),((-.2,.7,5.0),(-.3,1.3,6.6),.5)): k.cone(a,b,r,D,seg=5,smooth=False)
    for Q in ([(-1.25,-1.15,4.0),(-.8,-1.22,3.55),(-1.05,-1.2,3.1),(-.5,-1.15,2.6)],[(1.35,-1.12,3.7),(.95,-1.2,3.2),(1.3,-1.1,2.7)]): k.line(Q,.09,'#7dffcf')
    k.done('dummy',3)

def cactus_dummy():
    k=new('Cactus_Dummy'); C,D,S,PK='#4fae4a','#2f7a37','#f4ecc4','#ff5fa8'
    k.lathe([(0,1.65),(.15,1.75),(1.0,2.0),(1.15,2.1),(1.35,2.1),(1.4,1.85)],'#a5512f',axis='z',seg=12,studs=False); k.lathe([(1.2,1.8),(1.48,1.7)],'#d9b36c',axis='z',seg=12,only=('+z',))
    k.lathe([(1.3,1.15),(2.2,1.38),(4.5,1.42),(6.3,1.3),(7.0,.95),(7.35,.4)],C,axis='z',seg=14)
    for a in range(20,360,40):
        p=lambda z,r:(pol(a,r)[0],pol(a,r)[1],z); 
        if a not in (20,340): k.tube([p(1.4,1.1),p(3.2,1.38),p(5.4,1.36),p(7.1,.85)],[.14,.2,.2,.08],D,seg=4,studs=False)
    # mismatched arms with thorn fingers
    k.limb([(1.2,0,3.3),(3.1,0,2.9),(2.7,0,5.6)],.66,.6,C,n=6,seg=10); k.ball((2.76,0,5.55),.62,C,nu=10,nv=6); k.limb([(-1.2,0,4.0),(-2.9,0,3.8),(-2.8,-.6,2.2)],.62,.55,C,n=6,seg=10)
    for i in range(5): a=72*i; k.cone((2.76+.35*math.cos(rd(a)),.35*math.sin(rd(a)),5.9),(2.76+.8*math.cos(rd(a)),.8*math.sin(rd(a)),6.95),.15,S,seg=4)
    claws(k,(-2.8,-.55,2.2),3,1.0,.15,col=S,spread=.32,mirror=False)
    for a,z in ((65,2.0),(60,4.9),(62,6.2),(-60,2.6),(-62,5.6),(-58,3.1),(150,3),(205,4.4),(170,5.8),(110,5.5),(250,6.2),(0,2.2)): p=pol(a,1.3,z); k.cone(p,(p[0]*1.55,p[1]*1.55,z+.18),.13,S,seg=4)
    for x,z in ((2.95,3.3),(3.3,4.2),(-2.85,4.2),(-3.15,3.0)): k.cone((x,-.3,z),(x*1.05,-1.0,z+.1),.12,S,seg=4)
    # hollow glowing face
    k.nostuds((0,-1.4,5.3),1.1); k.xeye((.55,-1.32,5.75),.55,'#ffe14a',back=INK,mirror=True,yaw=20); k.box((1.0,.28,.24),D,bevel=.05,at=(.58,-1.4,6.25),rot=(0,-22,20),studs=False,mirror=True)
    maw(k,(0,-1.36,4.65),1.5,.95,5,col=S,glow='#e33b7a')
    # carnivorous flower crown
    for i in range(7): a=360/7*i; k.blob((.6,.2,1.0),PK,e=.9,nu=8,nv=4,at=pol(a,.55,7.6),rot=(-38,0,a),studs=False)
    k.ball((0,0,7.5),.42,'#7a1240',nu=8,nv=5)
    for i in range(5): a=72*i+20; p=pol(a,.32,7.7); k.cone(p,(p[0]*.6,p[1]*.6,8.2),.1,S,seg=4)
    k.done('dummy',4)

def legs(k,col,foot,x=.62,z=1.9,r=.5,top=2.7,fs=(1.05,1.5,.7),studs=True):
    k.limb([(x,0,top),(x*1.12,0,.9)],r*1.1,r,col,n=1,seg=9,studs=False,mirror=True); k.blob((fs[0],fs[1],fs[2]),foot,e=.45,nu=12,nv=5,z0=-.75,at=(x*1.18,-.2,.95),mirror=True,studs=studs,only=('-y','+x','-x','+z'))

def knight_dummy():
    k=new('Knight_Dummy'); C,D,R,GO,DK='#b8c2cc','#6d7886','#b3202a','#e0a92e','#333a45'
    base(k,DK,D,r=2.15); legs(k,DK,C); k.lathe([(1.5,.62),(2.1,.72)],C,at=(.7,0,0),axis='z',seg=9,studs=False,mirror=True); k.cone((.72,-.5,1.85),(.72,-1.05,2.0),.22,GO,mirror=True)
    k.blob((2.9,1.9,2.5),C,e=.45,ev=.55,nu=18,nv=8,taper=1.15,at=(0,0,3.9),only=A4)
    for i in range(8): a=45*i+22; p=pol(a,1.18,2.7); k.slab([(-.48,.35),(.48,.35),(.4,-.75),(0,-1.0),(-.4,-.75)],.16,D if i%2 else R,bevel=0,at=(p[0]*1.08,p[1]*.8,2.75),rot=(-12,0,a),studs=False)
    k.box((2.75,1.95,.3),GO,bevel=.06,at=(0,0,2.95),studs=False); k.side([(-.4,0),(0,.0),(0,1.9),(-.15,1.9)],.35,GO,y=-.86,z=3.0,bevel=.05,studs=False)
    # layered spiked pauldrons
    for s,z,g in ((1.7,5.0,C),(1.45,4.55,D)): k.blob((s,1.75,.95),g,e=.6,nu=14,nv=6,z0=-.35,at=(1.75,0,z),rot=(0,18,0),mirror=True,studs=g==C)
    for x,l in ((1.5,1.1),(2.1,1.35)): k.cone((x,0,5.3),(x*1.25,0,5.3+l),.26,GO,seg=5,mirror=True)
    k.limb([(1.9,0,4.5),(2.3,-.1,3.4),(2.2,-.7,2.8)],.46,.44,DK,n=3,seg=8,studs=False,mirror=True); k.blob((.95,1.0,.9),C,e=.5,nu=10,nv=5,at=(2.2,-.8,2.7),studs=False,mirror=True)
    # broken tower shield on the arm (chest stays free)
    k.slab([(-.85,.95),(-.3,1.15),(0,.85),(.3,1.15),(.85,.95),(.85,-.3),(0,-1.35),(-.85,-.3)],.28,R,bevel=.06,at=(-2.45,-1.25,2.95),only=('-y',)); k.slab(star(4,.62,.2),.4,GO,bevel=0,at=(-2.45,-1.25,2.95),studs=False)
    # great helm: slit visor, horns, plume
    k.lathe([(5.3,.95),(5.6,1.12),(6.6,1.12),(7.2,.85),(7.5,.4)],C,axis='z',seg=12,only=('+y','+x','-x','+z')); k.side([(-.55,5.35),(-.95,5.45),(-1.45,6.0),(-1.25,6.9),(-.5,7.2)],1.2,C,bevel=.2,studs=False)
    k.box((1.5,.4,.62),INK,bevel=.05,at=(0,-1.22,6.35),studs=False); k.box((1.7,.5,.2),GO,bevel=.04,at=(0,-1.3,6.76),studs=False); k.xeye((.38,-1.38,6.35),.36,'#ff4a2a',t=.08,mirror=True)
    for x in (-.32,0,.32): k.box((.1,.16,.42),INK,bevel=0,at=(x,-1.3+abs(x)*.2,5.72),studs=False)
    k.horn([(.95,0,6.6),(2.0,0,6.7),(1.9,-.1,8.1)],.34,BONE,n=5,mirror=True); k.ring((1.1,0,6.62),.32,.12,GO,axis='x',seg=9,ms=4,mirror=True)
    for i,(a,b,c) in enumerate((((0,-.3,7.4),(0,-.4,8.9),(0,.8,9.0)),((0,.1,7.4),(0,.3,8.8),(0,1.7,8.3)),((0,.4,7.1),(0,1.1,8.0),(0,2.0,7.0)))): k.horn([a,b,c],.42,R,n=4,seg=5)
    k.done('dummy',5)

def pirate_dummy():
    k=new('Pirate_Dummy'); C,BK,GO,RD,BN='#7a4a2a','#1c1a22','#e0a92e','#b3202a','#e6dcb8'
    base(k,'#4a2f1c','#7b5230',r=2.1,seg=8); [k.box((.06,4.0,.1),'#2c1a0e',bevel=0,at=(x,0,.8),studs=False) for x in (-.9,.3)]
    k.limb([(.65,0,2.6),(.7,0,1.2)],.5,.46,BK,n=1,seg=9,studs=False); k.blob((1.05,1.5,.8),BK,e=.45,nu=12,nv=5,at=(.72,-.2,1.05),studs=False)
    k.lathe([(.7,.18),(1.7,.24),(1.75,.42),(2.7,.45)],'#b98146',at=(-.68,0,0),axis='z',seg=7,studs=False)
    # coat with torn tails, open over a bone ribcage
    k.blob((2.8,1.8,2.7),C,e=.5,ev=.6,nu=18,nv=8,taper=1.12,at=(0,.05,3.9),only=A4); k.blob((1.15,.6,1.9),INK,e=.6,nu=10,nv=6,at=(0,-.72,4.0),studs=False)
    for i,z in enumerate((4.55,4.2,3.85,3.5)): k.horn([(.0,-1.06,z),(.4,-1.08,z+.05),(.62,-.8,z-.14)],.12,BN,n=2,seg=4,pw=.4,mirror=True)
    k.line([(0,-1.0,4.8),(0,-1.1,4.1),(0,-1.0,3.2)],.12,BN,seg=5)
    for i in range(7): a=60+40*i; p=pol(a,1.15,2.9); k.slab([(-.45,.3),(.45,.3),(.3,-1.2-.35*(i%2)),(-.05,-.8),(-.35,-1.3)],.16,C,bevel=0,at=(p[0]*1.1,p[1]*.8,2.75),rot=(-10,0,a),studs=False)
    k.box((2.75,1.95,.42),RD,bevel=.1,at=(0,.02,2.85),studs=False); k.slab([(-.3,.3),(.3,.3),(.1,-1.0),(-.3,-.8)],.14,RD,bevel=0,at=(-.95,-1.0,2.6),studs=False); k.slab(disc(.34,8),.2,GO,bevel=.04,at=(.2,-1.0,2.85),studs=False)
    for x in (1.45,): k.lathe([(-.12,.62),(.12,.68)],GO,at=(x+.1,0,5.0),axis='z',seg=9,studs=False,mirror=True)
    k.limb([(1.35,0,4.8),(2.35,0,4.6),(2.4,-.4,3.2)],.55,.5,C,n=4,seg=9,mirror=True); k.lathe([(-.2,.58),(.2,.66)],BK,at=(2.4,-.36,3.3),axis='z',seg=8,studs=False,mirror=True)
    k.horn([(2.4,-.4,3.1),(2.4,-.4,1.5),(2.4,-1.9,1.5),(2.4,-1.35,2.6)],.24,'#c9d0d8',n=7,seg=6,pw=.5); k.ball((-2.4,-.45,2.8),.42,BN,nu=8,nv=5); claws(k,(-2.4,-.55,2.7),3,.9,.14,col=BN,spread=.26,mirror=False)
    # skull face, one glowing eye, patch
    k.blob((2.0,1.9,1.7),BN,e=.7,nu=14,nv=8,at=(0,-.1,6.35),studs=False); k.blob((1.35,1.1,.8),BN,e=.55,nu=12,nv=5,at=(0,-.5,5.5),studs=False)
    k.xeye((.45,-1.0,6.4),.5,'#5dffb0',back=INK,yaw=14); k.blob((.72,.24,.7),BK,e=.7,nu=10,nv=4,at=(-.46,-1.0,6.4),rot=(0,0,-14),studs=False); k.line([(-1.0,-.5,6.95),(-.3,-1.05,6.6),(.9,-.6,7.0)],.07,BK)
    k.slab([(0,.18),(.13,-.12),(-.13,-.12)],.2,INK,bevel=0,at=(0,-1.08,6.02),studs=False); k.box((1.2,.2,.3),INK,bevel=0,at=(0,-1.0,5.62),studs=False); k.teeth((-.55,-1.08,5.8),(.55,-1.08,5.8),5,.24,.1,col='#fffbe8'); k.teeth((-.5,-1.08,5.44),(.5,-1.08,5.44),4,.2,.1,col='#fffbe8',up=1)
    # tricorne
    k.slab([(-2.1,.35),(-1.2,-.05),(1.2,-.05),(2.1,.35),(1.3,1.0),(.5,1.25),(0,1.7),(-.5,1.25),(-1.3,1.0)],.34,BK,bevel=.06,at=(0,-.95,7.05),rot=(-12,0,0),only=('-y',)); k.slab([(-2.1,.35),(-1.2,-.05),(1.2,-.05),(2.1,.35),(0,1.3)],.34,BK,bevel=.06,at=(0,.85,7.05),rot=(16,0,0),only=('+y',)); k.blob((2.3,2.0,1.6),BK,e=.6,nu=14,nv=6,at=(0,0,7.3),studs=False)
    k.line([(-2.1,-1.1,7.42),(-1.2,-1.14,7.03),(0,-1.16,6.98),(1.2,-1.14,7.03),(2.1,-1.1,7.42)],.1,GO); k.slab(disc(.34,10),.2,BN,bevel=0,at=(0,-1.05,7.85),studs=False); [k.blob((.17,.1,.2),INK,e=1,nu=6,nv=4,at=(x,-1.2,7.88),studs=False) for x in (-.13,.13)]
    k.horn([(1.2,.3,7.6),(2.0,.8,8.8),(1.5,1.6,8.9)],.3,RD,n=4,seg=4)
    k.done('dummy',6)

def gold_dummy():
    k=new('Gold_Dummy'); C,D,L,R='#ffc93a','#a8690f','#ffe58a','#ff2338'
    for s,z,h in ((4.3,.3,.6),(3.4,.85,.6)): k.box((s,s,h),D if z<.5 else C,bevel=.1,at=(0,0,z),only=('+z','-y') if z>.5 else ('-y','+x','-x'))
    # seated-idol block body, crossed arms, stern square lines
    k.box((1.0,1.5,1.6),D,bevel=.12,at=(.66,-.1,1.85),studs=False,mirror=True); k.box((2.6,1.7,2.5),C,bevel=.22,at=(0,0,3.75),only=A4); k.box((2.8,1.9,.45),D,bevel=.08,at=(0,0,2.7),studs=False); k.slab(star(8,.42,.26),.3,R,bevel=0,at=(0,-.98,2.72),studs=False)
    k.slab([(-1.55,.0),(1.55,0),(1.2,-.62),(.4,-1.0),(-.4,-1.0),(-1.2,-.62)],.3,D,bevel=.06,at=(0,-.86,4.95),studs=False); [k.slab(disc(.2,6),.2,R if i%2 else L,bevel=0,at=(x,-1.02,4.62-.1*(2-abs(i-2))),studs=False) for i,x in enumerate((-.85,-.42,0,.42,.85))]
    k.box((1.35,1.7,1.1),C,bevel=.2,at=(1.85,0,4.65),mirror=True); k.box((1.5,1.85,.3),D,bevel=.06,at=(1.85,0,4.2),studs=False,mirror=True); k.cone((1.9,0,5.1),(2.4,0,6.3),.4,L,seg=4,smooth=False,mirror=True); k.box((.95,1.15,1.7),C,bevel=.15,at=(1.95,-.05,3.3),only=A4,mirror=True); k.box((1.1,1.3,.75),D,bevel=.12,at=(1.95,-.15,2.35),studs=False,mirror=True)
    claws(k,(1.95,-.7,2.3),3,.75,.15,col=L,spread=.32,seg=4)
    # mask head
    k.box((2.3,1.9,2.0),C,bevel=.25,at=(0,0,6.25),only=('+x','-x','+y')); k.slab([(-1.35,.95),(1.35,.95),(1.45,.1),(1.0,-1.05),(0,-1.35),(-1.0,-1.05),(-1.45,.1)],.35,L,bevel=.08,at=(0,-1.0,6.3),studs=False)
    k.eye((.58,-1.2,6.55),.72,.4,R,tilt=-22,slit=False,mirror=True); k.xeye((.58,-1.34,6.55),.3,'#fff0c0',t=.06,mirror=True); k.box((1.15,.3,.26),D,bevel=.05,at=(.6,-1.25,6.98),rot=(0,-20,0),studs=False,mirror=True); k.side([(0,.55),(-.35,-.25),(0,-.35)],.34,D,y=-1.15,z=6.35,bevel=.04,studs=False)
    maw(k,(0,-1.2,5.55),1.35,.5,4,col='#fff6da',e=.4); k.cone((.55,-1.35,5.7),(.62,-1.5,4.95),.14,'#fff6da',mirror=True)
    # spiked crown
    k.lathe([(7.1,1.25),(7.2,1.36),(7.6,1.3),(7.65,1.15)],D,axis='z',seg=12,studs=False)
    for i in range(8): p=pol(45*i,1.15,7.5); k.cone(p,(p[0]*1.35,p[1]*1.35,9.1 if i%2==0 else 8.4),.34,C,seg=4,smooth=False)
    k.crystal((0,-1.28,7.05),(0,-1.42,8.0),.3,R,seg=6)
    for x,y in ((1.75,-1.75),(-1.85,-1.6),(1.3,-1.95),(-1.3,-1.9)): k.lathe([(0,.3),(.12,.3)],L,at=(x,y,.62),axis='z',seg=8,studs=False)
    k.done('dummy',7)

def candy_dummy():
    k=new('Candy_Dummy',stud_seg=6); C,W,R,PU,TQ='#ff8fc8','#fff6fa','#e0263c','#8a3fd0','#38d6c0'
    base(k,'#6a3420','#8d4a2e',r=2.1,seg=12); 
    for i in range(7): a=51*i+12; p=pol(a,2.2,.6); k.tube([p,(p[0]*1.03,p[1]*1.03,.3),(p[0]*1.03,p[1]*1.03,.08)],[.42,.32,.24],C,seg=6,studs=False)
    for x in (.7,-.7):
        for i in range(4): k.lathe([(.7+i*.5,.45),(1.2+i*.5,.45)],R if i%2 else W,at=(x,0,0),axis='z',seg=9,studs=False,smooth=True)
    # gumdrop body
    k.lathe([(2.3,1.55),(2.6,1.72),(4.3,1.35),(5.1,.95),(5.4,.5)],C,axis='z',seg=16); k.lathe([(2.15,1.45),(2.45,1.82),(2.7,1.75)],W,axis='z',seg=16,studs=False)
    for a,z in ((55,3.1),(-58,3.4),(62,4.1),(-50,4.5),(120,3.5),(180,3.3),(235,4.0)): p=pol(a,1.62-.24*(z-2.6)); k.ball((p[0],p[1],z),.2,(PU,TQ,'#ffe14a')[int(z*10)%3],nu=6,nv=4)
    bull(k,(0,-1.6,3.45),.55,cols=(R,W,R))
    # candy-cane sickle arms
    for m in (1,-1):
        Q=bez([(m*1.0,0,4.6),(m*2.7,0,5.6),(m*3.1,-.3,3.2),(m*2.8,-1.6,2.0)],8)
        for i in range(8): r=.42-.02*i if i<6 else .42-.02*i-.1*(i-5); k.tube([Q[i],Q[i+1]],[r,max(.03,r-.02) if i<7 else .03],R if i%2 else W,seg=8,studs=False)
    # cracked jawbreaker head, candy-corn fangs
    k.ball((0,-.1,6.35),1.35,W,nu=16,nv=10); k.blob((2.72,2.72,2.72),C,e=1,nu=16,nv=4,z0=.25,grow=.05,at=(0,-.1,6.35),studs=True)
    k.xeye((.55,-1.26,6.5),.55,'#ff2f5e',back=INK,mirror=True,yaw=20); k.nostuds((0,-1.4,6.2),1.0)
    k.blob((1.8,.5,.8),INK,e=.75,nu=14,nv=5,at=(0,-1.22,5.65),rot=(12,0,0),studs=False)
    for i in range(5):
        x=-.68+.34*i; l=.55 if i%2==0 else .4; y=-1.5+abs(x)*.15; k.tube([(x,y+.08,6.0),(x,y,6.0-l*.45)],[.18,.12],'#ff9b2f',seg=5,studs=False); k.cone((x,y,6.02-l*.45),(x,y-.04,5.98-l),.12,W,seg=5)
    for i in range(4): x=-.5+.33*i; k.cone((x,-1.4,5.3),(x,-1.5,5.65),.14,'#ffe14a',seg=5)
    # swirl lollipop
    k.lathe([(7.5,.14),(8.6,.14)],W,axis='z',seg=6,studs=False); k.lathe([(-.28,1.2),(-.2,1.32),(.2,1.32),(.28,1.2)],C,at=(0,0,9.3),seg=16,studs=False)
    for y in (-.3,.3):
        S=[(1.12*(1-i/17)*math.cos(i*.8),y,9.3+1.12*(1-i/17)*math.sin(i*.8)) for i in range(16)]; k.tube(S,[.13]*15+[.05],R,seg=4,studs=False)
    for a in (-60,-20,20,60): k.cone((1.25*math.sin(rd(a)),0,9.3+1.25*math.cos(rd(a))),(1.85*math.sin(rd(a)),0,9.3+1.85*math.cos(rd(a))),.2,R,seg=5)
    k.done('dummy',8)

def ice_dummy():
    k=new('Ice_Dummy'); C,D,L,S='#bfe9ff','#4f9fd6','#e6f8ff','#ffffff'
    # ice shards instead of legs
    k.lathe([(0,2.0),(.3,2.1),(.6,1.7)],S,axis='z',seg=10,studs=False)
    for i in range(9): a=40*i; p=pol(a,1.55,.3); k.crystal(p,(p[0]*(1.35 if i%2 else 1.15),p[1]*(1.35 if i%2 else 1.15),1.6+.5*(i%3)),.45,(D,L,C)[i%3])
    k.tube([(0,.1,.4),(0,.1,1.6),(0,0,2.8)],[1.35,.85,1.05],D,seg=8,smooth=False,studs=False)
    k.blob((2.9,1.9,2.6),C,e=.45,ev=.55,nu=16,nv=8,taper=1.25,at=(0,0,3.85),only=A4); k.crystal((0,-.7,3.4),(0,-1.25,4.7),.4,'#38c8ff',seg=6)
    for x,z,l in ((-1.0,2.75,.9),(-.5,2.6,1.3),(0,2.6,1.0),(.5,2.6,1.4),(1.0,2.75,.8)): k.cone((x,-.75,z+.1),(x,-.8,z-l),.22,L,seg=5)
    # shoulder crystal ranges, long arms, icicle fingers
    for x,y,b,r in ((1.6,0,(2.5,.1,7.4),.55),(2.1,-.2,(3.2,-.3,6.5),.45),(1.4,.4,(1.8,1.1,6.7),.42),(2.0,.3,(3.0,.9,5.9),.38)): k.crystal((x,y,4.7),b,r,(L,D)[x>1.9],mirror=True)
    k.limb([(1.6,0,4.7),(2.6,.1,4.2),(2.5,-.4,2.8)],.62,.5,C,n=4,seg=9,mirror=True)
    for i in range(4): d=(i-1.5)*.25; k.cone((2.5+d,-.5,2.9),(2.55+d*1.6,-1.0,1.35-.25*(i%2)),.16,L,mid=(2.52+d*1.4,-.85,2.2),seg=5,mirror=True)
    # head: hollow glare under a snow hood, icicle beard
    k.blob((2.1,1.9,1.9),C,e=.55,nu=14,nv=8,at=(0,-.15,6.2)); k.nostuds((0,-1.1,6.1),1.0); k.blob((2.4,2.2,1.1),S,e=.7,nu=14,nv=5,z0=-.3,at=(0,-.05,6.85),studs=True)
    k.xeye((.48,-1.05,6.3),.5,'#38c8ff',back=INK,mirror=True,yaw=12); k.box((1.0,.3,.26),D,bevel=.06,at=(.52,-1.15,6.72),rot=(0,-22,12),studs=False,mirror=True)
    maw(k,(0,-1.08,5.7),1.35,.55,5,col=S); [k.cone((x,-.95,5.45),(x*1.1,-1.15,5.4-l),.2,L,seg=5) for x,l in ((-.75,.7),(-.4,1.1),(0,1.45),(.4,1.1),(.75,.7))]
    for a,b,r in (((0,.1,7.0),(0,.2,9.2),.42),((.55,.1,7.0),(1.0,.2,8.5),.36),((-.55,.1,7.0),(-1.0,.2,8.4),.36),((.9,.2,6.8),(1.8,.4,7.6),.28),((-.9,.2,6.8),(-1.8,.4,7.6),.28)): k.crystal(a,b,r,D if b[0]==0 else L)
    k.done('dummy',9)

def coral_dummy():
    k=new('Coral_Dummy'); C,D,L,SA,BL='#ff7a8a','#b83a5a','#ffb0a8','#d9bf8a','#2a6f8f'
    k.lathe([(0,2.3),(.3,2.2),(.7,1.6),(.8,1.2)],SA,axis='z',seg=12,only=('+z',)); 
    for a in (30,-50,150): p=pol(a,1.8,.5); [k.blob((.18,.7,.18),L,e=.9,nu=6,nv=4,at=(p[0]+.18*q,p[1],p[2]+.1),rot=(0,0,a+q*22),studs=False) for q in (-1,0,1)]
    k.tube([(0,.1,.5),(0,.1,1.4),(0,0,2.6)],[1.35,1.0,1.1],D,seg=10,studs=False)
    for i in range(6): a=60*i+20; p=pol(a,.9,1.2); k.horn([p,(p[0]*1.9,p[1]*1.9,1.3),(p[0]*2.2,p[1]*2.2,.3)],.3,D,n=4,seg=5,pw=.4)
    k.blob((2.8,1.9,2.6),C,e=.6,nu=16,nv=8,taper=1.15,at=(0,0,3.8),only=A4); k.slab(star(5,.85,.36),.3,'#ffb23a',bevel=.06,at=(0,-1.0,3.85),studs=False); k.ball((0,-1.15,3.85),.17,INK,nu=6,nv=4)
    # crusher claw + tentacle arm
    k.limb([(1.3,0,4.6),(2.5,0,4.9),(2.7,-.5,3.7)],.55,.5,D,n=4,seg=8,studs=False); k.blob((1.5,1.6,1.6),C,e=.6,nu=12,nv=6,at=(2.65,-.8,3.0),only=A4)
    k.tube([(2.95,-1.2,2.9),(3.3,-1.9,2.5),(2.9,-2.5,1.9)],[.55,.45,.03],C,seg=6,studs=False); k.tube([(2.3,-1.2,2.9),(1.95,-1.8,2.6),(2.3,-2.35,2.1)],[.42,.32,.03],D,seg=6,studs=False); k.teeth((2.6,-1.5,2.8),(2.75,-2.2,2.3),3,.35,.12)
    k.horn([(-1.3,0,4.6),(-2.8,0,5.0),(-3.2,-.3,3.0),(-2.0,-.9,2.2),(-2.6,-1.4,1.6)],.6,C,n=9,seg=8,pw=.6); [k.ball((x,y,z),.15,L,nu=6,nv=4) for x,y,z in ((-2.4,-.55,4.1),(-2.65,-.6,3.6),(-2.6,-.75,3.1))]
    # head: brain coral with clam jaws and antler reef
    k.blob((2.2,2.0,1.8),C,e=.75,nu=16,nv=8,at=(0,-.1,6.0)); k.nostuds((0,-1.1,5.9),1.0); k.xeye((.5,-1.05,6.2),.5,'#59f0ff',back=INK,mirror=True,yaw=14); k.box((1.0,.3,.24),D,bevel=.05,at=(.52,-1.12,6.62),rot=(0,-20,14),studs=False,mirror=True)
    maw(k,(0,-1.0,5.4),1.6,.7,6,glow='#59f0ff')
    for Q in ([(.6,0,6.7),(1.0,.1,7.5),(.9,.1,8.5)],[(.95,.1,7.3),(1.7,.0,7.8),(1.9,0,8.6)],[(1.4,.05,7.55),(2.2,.1,7.4),(2.6,.1,7.9)],[(.0,.2,6.7),(.1,.3,7.8),(-.1,.3,8.75)]): k.tube(Q,[.3,.26,.2],D if Q[0][0]==.6 else C,seg=6,studs=False,mirror=Q[0][0]>0)
    for x,z in ((.9,8.55),(1.9,8.65),(2.62,7.95)): k.ball((x,.1 if x!=1.9 else 0,z),.24,L,nu=6,nv=4,mirror=True)
    k.ball((-.1,.3,8.8),.25,L,nu=6,nv=4)
    for x,z,b in ((1.3,5.0,(1.9,.2,5.9)),(1.0,5.0,(1.2,.9,5.9))): k.cone((x,.2,z),b,.3,L,seg=5,mirror=True)
    k.done('dummy',10)

def zappy_dummy():
    k=new('Zappy_Dummy'); C,D,DK,SP='#ffe600','#d99a00','#2b2f3f','#7df3ff'
    k.lathe([(0,2.2),(.15,2.3),(.5,2.3),(.65,2.1)],DK,axis='z',seg=8,only=('+z',),smooth=False); 
    for a in (45,135,225,315): p=pol(a,1.85); k.lathe([(.6,.3),(.9,.3),(.95,.2),(1.2,.2)],D,at=(p[0],p[1],0),axis='z',seg=7,studs=False); k.ball((p[0],p[1],1.35),.28,SP,nu=7,nv=5)
    # tesla-coil lower body
    k.lathe([(.6,.8),(2.6,.62)],DK,axis='z',seg=9,studs=False); [k.ring((0,0,.95+.42*i),.98-.05*i,.17,'#e07a2c',axis='z',seg=12,ms=4) for i in range(4)]
    k.box((2.7,1.8,2.5),C,bevel=.28,at=(0,0,3.85),only=A4); k.box((2.8,1.9,.35),DK,bevel=.06,at=(0,0,2.85),studs=False); k.slab(sc(BOLT,1.0,1.05),.3,DK,bevel=0,at=(0,-.9,3.95),studs=False); k.slab(sc(BOLT,.72,.8),.3,SP,bevel=0,at=(0,-1.0,3.95),studs=False)
    # coil arms ending in jagged bolts
    k.lathe([(1.2,.4),(2.3,.36)],DK,at=(0,0,4.7),axis='x',seg=8,studs=False,mirror=True); [k.ring((1.55+.32*i,0,4.7),.5,.13,'#e07a2c',axis='x',seg=9,ms=4,mirror=True) for i in range(3)]; k.ball((2.5,0,4.7),.52,D,nu=9,nv=6,mirror=True)
    k.slab([(-.3,.2),(.35,.3),(.5,-.75),(.95,-.6),(.35,-2.6),(.15,-1.2),(-.25,-1.35)],.36,C,bevel=.06,at=(2.45,0,4.5),rot=(18,0,0),studs=False,mirror=True)
    # box head, furious battery face
    k.box((2.2,1.9,1.8),C,bevel=.25,at=(0,-.05,6.2),only=('+x','-x','+y','+z')); k.box((1.95,.3,1.5),INK,bevel=.1,at=(0,-.96,6.2),studs=False); k.xeye((.48,-1.16,6.45),.55,SP,mirror=True); k.lathe([(5.1,.5),(5.4,.5)],DK,axis='z',seg=8,studs=False)
    Z=[(-.8,-1.17,5.95),(-.55,-1.17,5.55),(-.3,-1.17,5.9),(0,-1.17,5.5),(.3,-1.17,5.9),(.55,-1.17,5.55),(.8,-1.17,5.95)]; k.tube(Z,[.08]*7,SP,seg=4,studs=False)
    # lightning antlers
    k.slab([(0,-.2),(.5,-.1),(.55,.7),(1.05,.5),(1.0,1.35),(1.5,1.2),(1.35,2.4),(.85,1.75),(.6,1.95),(.45,1.15),(.05,1.2)],.4,C,bevel=.07,at=(.35,0,7.1),studs=False,mirror=True); k.lathe([(6.95,.55),(7.2,.45)],DK,at=(.65,0,0),axis='z',seg=8,studs=False,mirror=True)
    k.crystal((1.05,0,6.2),(1.9,.1,6.5),.3,D,seg=4,mirror=True); [k.cone((0,.9,z),(0,1.7,z+.5),.3,D,seg=4) for z in (3.3,4.2,5.0)]
    k.done('dummy',11)

def tiki_dummy():
    k=new('Tiki_Dummy',stud_seg=6); C,D,L,OR,GR='#b5733a','#6b3d1c','#dca35e','#ff9a1f','#3f9f3f'
    base(k,'#4b2c16',D,r=1.95,seg=10,h=.5)
    # lower totem face
    k.lathe([(.5,1.35),(.65,1.5),(2.7,1.5),(2.85,1.35)],D,axis='z',seg=12,only=('+x','-x','+y')); maw(k,(0,-1.42,1.35),2.0,.9,5,glow=OR,e=.45); k.blob((.55,.4,.4),INK,e=.8,nu=8,nv=4,at=(.6,-1.4,2.2),studs=False,mirror=True); k.ball((.6,-1.56,2.2),.13,OR,nu=6,nv=4,mirror=True); k.box((.9,.4,.25),L,bevel=.05,at=(.62,-1.45,2.55),rot=(0,-14,8),studs=False,mirror=True)
    for i in range(14): a=360/14*i; p=pol(a,1.5); k.cone((p[0],p[1],3.45),(p[0]*1.35,p[1]*1.35,2.35-.2*(i%2)),.34,'#c9b04a' if i%2 else GR,seg=4)
    # middle body
    k.lathe([(2.8,1.25),(3.0,1.42),(4.7,1.42),(4.85,1.25)],C,axis='z',seg=12); k.ring((0,0,4.75),1.42,.14,L,axis='z',seg=12,ms=4); k.slab([(0,.5),(.5,0),(0,-.5),(-.5,0)],.3,OR,bevel=0,at=(0,-1.42,4.0),studs=False); k.slab([(0,.75),(.75,0),(0,-.75),(-.75,0)],.2,D,bevel=0,at=(0,-1.38,4.0),studs=False)
    k.limb([(1.2,0,4.3),(2.5,0,4.4),(2.45,-.3,5.6)],.42,.4,C,n=4,seg=8,studs=False,mirror=True); k.ring((2.5,-.2,5.1),.42,.11,L,axis='z',seg=8,ms=4,mirror=True); k.tube([(2.45,-.3,5.5),(2.45,-.3,6.0)],[.34,.5],D,seg=7,studs=False,mirror=True)
    for x,h,c in ((-.18,.9,OR),(.16,1.25,'#ffd23a'),(.3,.7,OR)): k.cone((2.45+x,-.3,5.9),(2.5+x*1.3,-.3,5.9+h),.26,c,seg=5,mirror=True)
    # great mask, bigger than the body
    k.slab([(-1.5,1.4),(-.8,1.75),(.8,1.75),(1.5,1.4),(1.75,.3),(1.4,-1.0),(.6,-1.75),(-.6,-1.75),(-1.4,-1.0),(-1.75,.3)],1.3,C,bevel=.2,at=(0,-.55,6.6),only=('-y','+y','+x','-x')); k.nostuds((0,-1.2,6.3),1.35)
    k.blob((1.1,.4,.8),INK,e=.6,nu=12,nv=5,at=(.72,-1.2,6.9),rot=(0,-16,0),studs=False,mirror=True); k.xeye((.72,-1.38,6.9),.46,OR,mirror=True); k.box((1.4,.4,.35),L,bevel=.08,at=(.78,-1.3,7.55),rot=(0,-20,0),studs=False,mirror=True); k.side([(0,1.0),(-.55,-.25),(-.35,-.45),(0,-.4)],.42,D,y=-1.15,z=6.5,bevel=.06,studs=False)
    maw(k,(0,-1.2,5.55),2.0,.85,6,col='#fff1cf',e=.45,glow=OR); [k.box((.5,.2,.14),'#f2f0e4',bevel=0,at=(1.32,-1.2,z),rot=(0,20,0),studs=False,mirror=True) for z in (6.3,6.0)]
    k.horn([(1.3,-.9,5.4),(2.2,-1.6,5.2),(1.9,-2.0,6.4)],.24,'#fff1cf',n=4,seg=5,mirror=True)
    for x,h,t in ((0,2.0,0),(.6,1.7,16),(1.15,1.25,34),(1.55,.8,55)):
        for m in ((1,-1) if x else (1,)): k.slab([(0,0),(.38,h*.45),(.0,h),(-.38,h*.45)],.18,GR if (x*10)%2<1 else '#2c7a34',bevel=0,at=(m*x,-.45+.12*x,8.1-.12*x),rot=(0,m*t,0),studs=False)
    k.done('dummy',12)

def obsidian_dummy():
    k=new('Obsidian_Dummy'); C,D,L,V='#2a2233','#15101c','#4a3d5e','#b04bff'
    for i in range(8): a=45*i+15; p=pol(a,1.4,.1); k.crystal(p,(p[0]*1.45,p[1]*1.45,1.3+.6*(i%2)),.5,(D,L)[i%2])
    k.lathe([(0,1.9),(.35,1.7),(.5,1.2)],D,axis='z',seg=7,smooth=False,studs=False)
    k.box((.95,1.1,2.0),D,bevel=.2,at=(.72,0,1.3),rot=(0,-6,0),studs=False,mirror=True); k.cone((.75,-.4,2.0),(.85,-1.1,2.6),.3,L,seg=4,smooth=False,mirror=True)
    # faceted hexagonal torso
    k.slab([(-.8,-1.3),(.8,-1.3),(1.75,.9),(1.2,1.45),(-1.2,1.45),(-1.75,.9)],1.7,C,bevel=.32,at=(0,0,3.75),only=('-y','+y','+z')); k.crystal((0,-.75,3.1),(0,-1.1,4.6),.42,V,seg=4)
    for Q in ([(.2,-.95,3.9),(.7,-.93,4.35),(.95,-.93,3.9),(1.4,-.88,4.6)],[(.15,-.95,3.6),(.55,-.93,3.1),(.35,-.93,2.75)]): k.line(Q,.1,V,mirror=True)
    # shard shoulders and scythe arms
    for x,y,b,r,c in ((1.5,0,(2.4,.1,7.3),.6,C),(1.9,.2,(3.2,.5,6.4),.5,L),(1.6,-.3,(2.7,-1.0,5.9),.42,D),(1.3,.5,(1.6,1.4,6.6),.45,D)): k.crystal((x,y,4.5),b,r,c,seg=5,mirror=True)
    k.limb([(1.6,0,4.7),(2.5,.1,3.8)],.55,.45,D,n=1,seg=6,smooth=False,studs=False,mirror=True); k.side([(.35,.4),(-.45,.3),(-1.2,-.9),(-1.5,-2.5),(-.4,-1.4),(.25,-.6)],.45,C,x=2.6,y=.1,z=3.7,bevel=.14,yaw=8,studs=False,mirror=True); k.line([(2.86,-.2,3.6),(2.95,-.8,2.7),(2.9,-1.2,1.8)],.08,V,mirror=True)
    # wedge head without a neck
    k.slab([(-.75,-1.0),(0,-1.35),(.75,-1.0),(1.1,.3),(.7,1.0),(-.7,1.0),(-1.1,.3)],1.7,C,bevel=.35,at=(0,-.35,6.1),studs=False); k.box((1.15,.5,.3),L,bevel=.06,at=(.52,-1.22,6.6),rot=(0,-28,8),studs=False,mirror=True)
    k.xeye((.5,-1.25,6.2),.44,V,back=D,mirror=True); 
    for i in range(5): x=-.52+.26*i; k.cone((x,-1.15,5.75),(x*.8,-1.3,5.2-.15*(i%2)),.15,V if 0 else '#d9c2ff',seg=4)
    for a,b,r,c in (((.5,-.2,6.9),(1.1,-.1,9.1),.42,C),((.95,0,6.6),(2.0,.1,7.9),.36,L)): k.crystal(a,b,r,c,seg=5,mirror=True)
    k.crystal((0,-.1,6.9),(0,.5,8.4),.42,D); [k.crystal((0,.7,z),(0,2.0-.2*i,z+1.0),.42,(L,D)[i%2]) for i,z in enumerate((4.7,3.8,3.0))]
    k.done('dummy',13)

def pumpkin_dummy():
    k=new('Pumpkin_Dummy',stud_seg=6); C,D,V,Y,ST='#ff8c1a','#c75a0c','#3f6b2a','#ffe03a','#d9b45a'
    k.lathe([(0,2.0),(.25,2.0),(.55,1.3)],'#5a3d24',axis='z',seg=10,studs=False)
    for i in range(6): a=60*i+15; p=pol(a,.5,1.0); k.horn([p,(p[0]*3.0,p[1]*3.0,1.3),(p[0]*4.2,p[1]*4.2,.12)],.34,V,n=4,seg=6,pw=.5)
    # twisted vine body stuffed with straw, cape
    for q in (0,120,240): k.tube([(.45*math.cos(rd(q+t*50)),.45*math.sin(rd(q+t*50)),.7+t*.55) for t in range(8)],[.42]*8,V if q else '#5a8a35',seg=6,studs=False)
    k.blob((2.2,1.5,1.9),ST,e=.6,nu=14,nv=7,at=(0,0,3.85),only=('-y','+x','-x')); k.line([(-.5,-.78,4.3),(0,-.85,3.9),(.5,-.78,4.3)],.07,'#5a3d24'); bull(k,(0,-.74,3.7),.46)
    k.slab([(-1.5,.2),(-1.3,1.0),(1.3,1.0),(1.5,.2),(1.7,-3.2),(1.2,-2.4),(.8,-3.4),(.3,-2.5),(-.2,-3.5),(-.7,-2.6),(-1.2,-3.3),(-1.6,-2.5)],.25,'#3a1f45',bevel=.05,at=(0,.85,4.2),rot=(-6,0,0),only=('+y',)); 
    for i in range(7): a=-105+35*i; p=pol(a,.95,4.75); k.slab([(-.4,-.3),(.4,-.3),(.05,.85)],.14,'#4a2a5a',bevel=0,at=(p[0]*1.2,p[1]*.95,4.75),rot=(28,0,a),studs=False)
    # vine arms, twig claws
    k.horn([(.9,0,4.5),(2.4,.2,5.4),(3.2,-.1,4.0),(2.6,-.7,3.2)],.36,V,n=7,seg=7,pw=.25,mirror=True); claws(k,(2.6,-.65,3.3),4,1.25,.14,col='#8a5f34',spread=.27); [k.cone(a,b,.12,V,seg=4,mirror=True) for a,b in (((2.0,.1,4.9),(2.1,.1,5.6)),((2.75,0,4.5),(3.4,.1,4.8)))]
    # huge carved head: lobes, glowing inside
    for i in range(8): a=45*i+22.5; p=pol(a,.62,6.35); k.blob((1.75,1.75,2.35),C if i%2 else '#f47c10',e=.95,nu=12,nv=7,at=p,studs=True)
    k.nostuds((0,-1.4,6.2),1.35)
    T=lambda o,at,yaw,mir=False:(k.slab(sc(o,1.18),.36,D,bevel=0,at=at,rot=(0,0,yaw),studs=False,mirror=mir),k.slab(o,.46,Y,bevel=0,at=at,rot=(0,0,yaw),studs=False,mirror=mir))
    T([(-.42,-.2),(.45,-.05),(.55,.45)],(.6,-1.38,6.55),18,True); k.xeye((.68,-1.66,6.62),.2,INK,yaw=18,t=.05,mirror=True); T([(-.14,-.12),(.14,-.12),(0,.18)],(0,-1.42,6.3),0)
    T([(-1.15,.35),(-.75,.12),(-.6,.3),(-.42,.02),(-.2,.2),(0,-.04),(.2,.2),(.42,.02),(.6,.3),(.75,.12),(1.15,.35),(.8,-.3),(.5,-.2),(.35,-.5),(.12,-.3),(-.12,-.55),(-.35,-.3),(-.55,-.5),(-.8,-.25)],(0,-1.38,5.75),0)
    k.tube([(0,0,7.3),(.05,0,7.8),(.35,.1,8.3),(.8,.1,8.45)],[.42,.3,.24,.2],V,seg=6,studs=False); k.horn([(-.1,0,7.5),(-1.2,-.2,8.5),(-1.5,-.4,7.6),(-.9,-.6,7.7)],.13,V,n=7,seg=5,pw=.3)
    k.done('dummy',14)

def fire_dummy():
    k=new('Fire_Dummy',stud_seg=6); C,D,O,Y='#ff4a1f','#33201f','#ff8a1a','#ffd23a'
    k.lathe([(0,2.4),(.3,2.2),(.55,1.6)],D,axis='z',seg=9,smooth=False,studs=False); k.lathe([(.3,1.85),(.42,1.7)],Y,axis='z',seg=9,studs=False)
    for i in range(7): a=51.4*i; p=pol(a,1.75,.2); k.blob((1.1,.9,1.0),D,e=.45,nu=8,nv=4,at=(p[0],p[1],.45),smooth=False,studs=False,rot=(0,0,a))
    k.tube([(0,.1,.4),(0,.1,1.5),(0,0,2.7)],[1.45,1.0,1.15],C,seg=9,smooth=False,studs=False)
    for a,l in ((20,1.3),(75,1.0),(140,1.4),(200,1.1),(265,1.3),(320,1.0)): p=pol(a,1.05,.7); k.cone(p,(p[0]*1.35,p[1]*1.35,.8+l),.42,(O,Y)[a%2],seg=5)
    k.blob((3.1,2.0,2.7),C,e=.42,ev=.5,nu=16,nv=8,taper=1.2,at=(0,0,3.9),only=A4); [k.blob((1.0,.5,.7),D,e=.45,nu=8,nv=4,at=(x,-.92,z),smooth=False,studs=False) for x,z in ((-.95,4.75),(.95,4.65),(-.75,2.95),(.85,3.0))]
    for Q in ([(-.75,-1.06,4.4),(-.2,-1.12,4.0),(-.5,-1.12,3.6),(.1,-1.08,3.1)],[(.75,-1.06,4.3),(.3,-1.12,3.9),(.65,-1.1,3.5)]): k.line(Q,.11,Y)
    # rock shoulders on fire, burning fists
    k.blob((1.5,1.6,1.2),D,e=.42,nu=10,nv=5,at=(1.95,0,4.95),smooth=False,mirror=True,only=A4); [k.cone((x,.1,5.3),(x*1.12,.3,5.4+l),.36,c,seg=5,mirror=True) for x,l,c in ((1.7,1.6,O),(2.2,1.2,Y),(2.45,.8,C))]
    k.limb([(1.9,0,4.5),(2.7,0,3.9),(2.55,-.5,3.0)],.55,.55,C,n=3,seg=8,studs=False,mirror=True); k.blob((1.3,1.3,1.1),D,e=.42,nu=10,nv=5,at=(2.55,-.6,2.6),smooth=False,mirror=True,only=F3)
    [k.cone((2.55+x,y,2.6),(2.55+x*1.8,y*1.4-.2,2.3+l),.32,c,seg=5,mirror=True) for x,y,l,c in ((.5,-.4,1.5,O),(-.45,-.5,1.2,Y),(.1,-1.0,1.0,Y))]
    # skull of rock inside a towering flame
    k.blob((2.1,1.8,1.9),D,e=.5,nu=12,nv=7,at=(0,-.3,6.15),smooth=False,studs=False); k.eye((.5,-1.14,6.4),.75,.5,Y,tilt=-24,slit=False,mirror=True); k.xeye((.5,-1.3,6.4),.28,C,t=.06,mirror=True); maw(k,(0,-1.1,5.6),1.5,.75,5,col=Y,ink='#7a1508',glow=O)
    k.horn([(.85,-.3,6.7),(1.9,-.4,7.0),(1.9,-.6,8.2)],.32,D,n=4,seg=5,mirror=True)
    for a,r,l,c in ((180,.35,2.9,C),(120,.65,2.0,O),(240,.65,2.2,O),(60,.6,1.4,C),(-60,.6,1.3,C),(0,.15,1.9,Y),(150,.9,1.2,Y),(210,.9,1.3,Y)): p=pol(a,r,6.7); k.horn([p,(p[0]*1.9,p[1]*1.9,6.9+l*.55),(p[0]*.8+.2,p[1]*.8+.25,7.0+l)],.52,c,n=4,seg=6,pw=.9)
    k.done('dummy',15)

def samurai_dummy():
    k=new('Samurai_Dummy',stud_seg=6); W,R,BK,GO='#e8e8e8','#c8262e','#1a1a22','#e8b02e'
    base(k,BK,'#5a4636',r=2.1,seg=8,h=.45); legs(k,BK,W,z=1.7,top=2.8); k.lathe([(1.25,.56),(1.9,.64)],W,at=(.7,-.02,0),axis='z',seg=8,studs=False,mirror=True)
    k.box((2.5,1.6,2.3),W,bevel=.22,at=(0,0,3.95),only=A4); [k.box((2.62,1.7,.12),R,bevel=0,at=(0,0,z),studs=False) for z in (3.35,)]; k.box((2.7,1.8,.42),R,bevel=.08,at=(0,0,2.85),studs=False); k.slab([(-.3,0),(.3,0),(.45,-1.1),(.1,-.9),(-.1,-1.2),(-.4,-1.0)],.16,R,bevel=0,at=(.55,-1.0,2.75),studs=False); k.ball((.55,-.98,2.85),.27,R,nu=8,nv=5)
    for i in range(6):                                          # skirt plates
        a=60*i+30; p=pol(a,1.12); [k.box((1.15,.16,.4),(W,R)[j%2],bevel=.04,at=(p[0]*(1+.1*j),p[1]*(.85+.1*j),2.5-.38*j),rot=(-10,0,a),studs=False) for j in range(3)]
    # huge layered shoulder guards
    for j in range(3): k.box((1.35,1.9,.5),(R,W,R)[j],bevel=.1,at=(1.95+.17*j,0,5.05-.42*j),rot=(0,24,0),mirror=True,only=('+z','-y') if j==0 else ('-y',))
    k.limb([(1.7,0,4.6),(2.3,-.1,3.7),(2.2,-.6,3.0)],.42,.4,BK,n=3,seg=8,studs=False,mirror=True); k.box((.7,.75,.8),W,bevel=.1,at=(2.3,-.32,3.3),rot=(-25,0,0),studs=False,mirror=True); claws(k,(2.2,-.8,2.75),3,.75,.14,col=BK,spread=.26)
    # demon mask
    k.blob((2.0,1.9,1.9),BK,e=.6,nu=14,nv=7,at=(0,0,6.1),studs=False); k.slab([(-.95,.35),(.95,.35),(.85,-.5),(.35,-.95),(-.35,-.95),(-.85,-.5)],.45,R,bevel=.12,at=(0,-.85,5.85),studs=False); k.xeye((.46,-.98,6.42),.44,'#ffe14a',mirror=True); k.box((1.0,.35,.24),R,bevel=.05,at=(.5,-1.02,6.82),rot=(0,-24,0),studs=False,mirror=True)
    maw(k,(0,-1.02,5.55),1.25,.55,5,d=.3); k.cone((.5,-1.18,5.4),(.62,-1.35,6.15),.13,BONE,mirror=True); k.side([(0,.35),(-.3,-.15),(0,-.2)],.3,R,y=-1.0,z=6.05,bevel=.03,studs=False)
    # kabuto with crescent and horns
    k.lathe([(6.75,1.5),(6.85,1.55),(7.0,1.25),(7.6,.95),(7.9,.35)],BK,axis='z',seg=12,only=('+z','+y','+x','-x')); 
    for j in range(3): [k.box((1.4,.16,.5),(BK,R,BK)[j],bevel=.04,at=(pol(a,1.3+.16*j)[0],pol(a,1.3+.16*j)[1],6.6-.38*j),rot=(-28,0,a),studs=False) for a in (110,180,250)]
    k.slab([(z,x) for x,z in crescent(1.35,1.15,.45,55,305,10)][::-1],.2,GO,bevel=.05,at=(0,-1.15,8.05),rot=(0,180,0),studs=False) if 0 else k.slab([(b,-a) for a,b in crescent(1.4,1.2,.42,50,310,12)],.22,GO,bevel=.05,at=(0,-1.2,8.2),studs=False)
    k.ball((0,-1.25,7.25),.34,R,nu=8,nv=5); k.ring((0,0,6.85),1.5,.1,GO,axis='z',seg=14,ms=4)
    # crossed blades and torn banner on the back
    for m in (1,-1): k.slab([(-.13,-3.0),(.13,-3.0),(.13,-1.2),(.13,1.2),(-.13,1.2)],.2,BK,bevel=0,at=(0,1.1+.12*m,4.3),rot=(0,m*38,0),studs=False); c=math.cos(rd(38)); q=math.sin(rd(38)); k.tube([(m*q*1.2,1.1+.12*m,4.3+c*1.2),(m*q*2.5,1.1+.12*m,4.3+c*2.5)],[.16,.18],R,seg=6,studs=False); k.lathe([(-.06,.36),(.06,.36)],GO,at=(m*q*1.25,1.1+.12*m,4.3+c*1.25),axis='z',rot=(0,m*38,0),seg=8,studs=False)
    k.done('dummy',16)

def robot_dummy():
    k=new('Robot_Dummy',stud_seg=6); C,D,DK,CY,R='#8a9bb0','#5c6a7e','#262b36','#38e8ff','#ff3b2e'
    # tank treads
    k.side([(-1.7,0.05),(-2.1,.5),(-1.9,1.1),(-1.2,1.35),(1.2,1.35),(1.9,1.1),(2.1,.5),(1.7,.05)],.95,DK,x=1.5,bevel=.1,studs=False,mirror=True)
    for y in (-1.35,0,1.35): k.lathe([(-.08,.42),(.55,.42),(.6,.3)],D,at=(1.5,y,.68),axis='x',seg=8,studs=False,mirror=True)
    for y in (-1.5,-.9,-.3,.3,.9,1.5): k.box((1.05,.2,.16),D,bevel=0,at=(1.5,y,1.38),studs=False,mirror=True)
    k.box((2.1,2.2,.8),D,bevel=.12,at=(0,0,1.1),only=('-y',)); k.lathe([(1.4,.6),(2.3,.5)],DK,axis='z',seg=8,studs=False); [k.ring((0,0,z),.62,.12,D,axis='z',seg=9,ms=4) for z in (1.7,2.05)]
    # reactor chest
    k.box((3.0,2.0,2.5),C,bevel=.22,at=(0,0,3.5),only=A4); k.lathe([(0,.78),(-.2,.78),(-.26,.68)],DK,at=(0,-.95,3.6),seg=12,studs=False); k.lathe([(0,.52),(-.32,.46)],CY,at=(0,-.95,3.6),seg=10,studs=False); [k.box((.12,.16,1.3),DK,bevel=0,at=(0,-1.24,3.6),rot=(0,a,0),studs=False) for a in (30,90,150)]
    k.box((.5,.1,.2),'#ffb02e',bevel=0,at=(-1.05,-1.0,4.45),studs=False); k.box((.5,.1,.2),R,bevel=0,at=(1.05,-1.0,4.45),studs=False)
    for z in (4.0,3.4): k.lathe([(.9,.3),(1.9,.34),(1.95,.22)],DK,at=(.8,0,z+.6),seg=7,studs=False,mirror=True)
    # piston arms: crusher pincer and buzz saw
    k.box((1.1,1.4,1.1),D,bevel=.14,at=(2.05,0,4.45),mirror=True,only=A4); k.cone((2.1,0,4.9),(2.4,0,5.8),.36,DK,seg=4,smooth=False,mirror=True); k.lathe([(2.6,.3),(4.1,.3)],DK,at=(2.2,-.05,0),axis='z',seg=8,studs=False,mirror=True); k.box((.85,.95,.8),C,bevel=.1,at=(2.2,-.15,2.9),studs=False,mirror=True)
    k.horn([(1.95,-.4,2.7),(1.4,-1.2,2.5),(2.1,-2.2,2.3)],.34,DK,n=4,seg=5,pw=.5); k.horn([(2.45,-.4,2.7),(3.1,-1.2,2.5),(2.35,-2.2,2.2)],.34,DK,n=4,seg=5,pw=.5)
    k.side(star(9,.95,.68),.14,'#c9d2de',x=-2.2,y=-.75,z=2.5,bevel=0,studs=False); k.lathe([(-.16,.3),(.16,.3)],R,at=(-2.2,-.75,2.5),axis='x',seg=8,studs=False)
    # head: visor glare, jaw grille with steel teeth
    k.lathe([(4.6,.5),(5.0,.5)],DK,axis='z',seg=8,studs=False); k.box((2.3,1.9,1.5),C,bevel=.2,at=(0,0,5.95),only=('+x','-x','+y','+z')); k.slab([(-1.05,.2),(-.2,.0),(.2,0),(1.05,.2),(1.05,.72),(-1.05,.72)],.3,INK,bevel=0,at=(0,-.9,5.8),studs=False); k.xeye((.55,-1.1,6.2),.46,CY,mirror=True); k.box((1.2,.35,.24),D,bevel=.05,at=(.6,-1.0,6.62),rot=(0,-12,0),studs=False,mirror=True)
    k.box((2.0,1.6,.6),D,bevel=.12,at=(0,-.35,5.05),studs=False); k.teeth((-.8,-1.02,5.75),(.8,-1.02,5.75),6,.42,.17,col='#dfe6ee',jag=(1,1)); k.teeth((-.8,-1.05,5.25),(.8,-1.05,5.25),6,.34,.17,col='#dfe6ee',up=1,jag=(1,1))
    k.lathe([(1.1,.45),(1.45,.4),(1.5,.2)],DK,at=(0,0,5.95),axis='x',seg=8,studs=False,mirror=True); k.slab([(0,0),(.35,.1),(.95,1.5),(.3,.75)],.25,R,bevel=0,at=(1.25,0,5.9),studs=False,mirror=True)
    k.lathe([(6.6,.1),(7.6,.08)],DK,axis='z',seg=6,studs=False); k.ball((0,0,7.75),.34,R,nu=9,nv=6); [k.lathe([(1.0,.2),(2.6,.24),(2.75,.34)],D,at=(x,1.2,3.0),axis='z',seg=7,studs=False) for x in (-.8,.8)]
    k.done('dummy',17)

def crystal_dummy():
    k=new('Crystal_Dummy'); C,D,L,PK='#7fe0ff','#2c86c9','#d6f7ff','#ff6fe0'
    # floating guardian: held up by a crystal spike out of a geode
    k.lathe([(0,2.0),(.35,2.15),(.8,1.75),(.6,1.2)],'#5b5470',axis='z',seg=9,smooth=False,studs=False)
    for i in range(10): a=36*i; p=pol(a,1.0+.3*(i%2),.4); k.crystal(p,(p[0]*1.4,p[1]*1.4,1.25+.45*(i%3)),.36,(C,L,PK,D)[i%4],seg=5)
    k.crystal((0,0,3.2),(0,0,.4),.95,D,seg=6,sh=.12)
    # gem torso
    k.tube([(0,0,2.35),(0,0,3.5),(0,0,4.75),(0,0,5.15)],[.7,1.55,1.75,1.1],C,seg=8,smooth=False,only=A4); k.crystal((0,-1.15,2.9),(0,-1.55,4.6),.46,PK,seg=6)
    for a,z,l,c in ((60,4.4,1.6,L),(-60,4.4,1.6,L),(100,3.4,1.1,D),(-100,3.4,1.1,D),(150,4.6,2.0,C),(210,4.6,2.0,C),(180,3.7,1.5,L)): p=pol(a,1.1,z); q=pol(a,1.2+l,z+l*.8); k.crystal(p,q,.46,c)
    # crystal fists, orbiting shards joined by light
    k.crystal((1.5,0,4.6),(2.9,-.1,3.2),.45,D,seg=6,sh=.5,mirror=True); k.tube([(2.65,-.1,4.0),(2.75,-.35,3.1),(2.65,-.7,2.1),(2.55,-1.0,1.4)],[.45,.85,.7,.05],C,seg=6,smooth=False,studs=False,mirror=True)
    for d in (-.45,.0,.45): k.crystal((2.7+d,-.7,2.6),(2.6+d*1.5,-1.5,1.1),.24,L,seg=4,mirror=True)
    # faceted skull
    k.tube([(0,-.1,5.05),(0,-.2,5.5),(0,-.15,6.5),(0,-.1,7.0)],[.65,1.12,1.25,.7],C,seg=8,smooth=False,studs=False); k.xeye((.47,-1.18,6.2),.5,PK,back=INK,mirror=True); k.crystal((.15,-1.25,6.42),(1.15,-1.0,6.95),.2,D,seg=4,mirror=True,sh=.5); maw(k,(0,-1.18,5.6),1.2,.55,4,col=L,glow=PK)
    # crown cluster
    for a,b,r,c in (((0,0,6.7),(0,.1,9.4),.55,L),((.5,0,6.7),(1.1,.1,8.7),.45,C),((.85,0,6.5),(2.0,.1,7.8),.38,D),((.3,.5,6.6),(.6,1.4,8.2),.4,D)): k.crystal(a,b,r,c,seg=6,mirror=a[0]>0)
    k.crystal((1.25,0,4.7),(2.6,.2,6.9),.55,L,seg=6,mirror=True); k.crystal((1.6,.2,4.6),(3.3,.5,5.7),.42,C,seg=5,mirror=True)
    k.done('dummy',18)

def toxic_dummy():
    k=new('Toxic_Dummy',stud_seg=6); C,D,L,Y,BK='#6bff3a','#2f9a1c','#d2ff6a','#ffd21f','#22241f'
    k.lathe([(0,2.4),(.12,2.35),(.3,1.8)],C,axis='z',seg=14,studs=False); [k.blob((1.0,.8,.35),C,e=.9,nu=8,nv=4,at=pol(a,2.2,.12),rot=(0,0,a),studs=False) for a in (25,110,200,290)]
    # hazard barrel
    k.lathe([(.2,1.45),(.35,1.6),(3.9,1.6),(4.0,1.5)],Y,axis='z',seg=14); [k.lathe([(z-.16,1.6),(z-.1,1.75),(z+.1,1.75),(z+.16,1.6)],BK,axis='z',seg=14,studs=False) for z in (.5,2.0,3.75)]
    for i in range(3): a=rd(120*i+90); k.slab([(.18*math.cos(a+1.05),.18*math.sin(a+1.05)),(.62*math.cos(a+.5),.62*math.sin(a+.5)),(.68*math.cos(a),.68*math.sin(a)),(.62*math.cos(a-.5),.62*math.sin(a-.5)),(.18*math.cos(a-1.05),.18*math.sin(a-1.05))],.3,BK,bevel=0,at=(0,-1.55,1.28),studs=False)
    k.slab(disc(.14,8),.34,BK,bevel=0,at=(0,-1.55,1.28),studs=False); k.nostuds((0,-1.6,1.25),.75)
    # slime horror bursting out
    k.blob((3.2,2.6,3.6),C,e=.7,nu=18,nv=10,taper=.82,at=(0,-.05,5.3)); k.nostuds((0,-1.4,5.5),1.35); k.ring((0,0,3.95),1.5,.32,C,axis='z',seg=14)
    for a,l,r in ((15,1.3,.3),(-28,2.0,.34),(55,1.6,.3),(-75,1.0,.28),(105,1.9,.32),(160,1.4,.3),(215,2.2,.34),(260,1.2,.28)): p=pol(a,1.66); k.tube([(p[0],p[1],4.0),(p[0]*1.05,p[1]*1.05,3.6),(p[0]*1.05,p[1]*1.05,4.0-l),(p[0]*1.03,p[1]*1.03,3.75-l)],[r,r*.6,r,r*.2],C,seg=6,studs=False)
    k.xeye((.62,-1.3,6.2),.62,L,back=INK,mirror=True,yaw=18); k.eye((0,-1.28,6.85),.5,.42,'#ff3b5c',tilt=0); k.box((1.1,.4,.28),D,bevel=.08,at=(.68,-1.3,6.78),rot=(0,-24,18),studs=False,mirror=True)
    k.blob((2.3,.6,1.35),INK,e=.7,nu=16,nv=6,at=(0,-1.32,4.95),studs=False); k.blob((1.3,.4,.5),D,e=.9,nu=10,nv=4,at=(0,-1.5,4.6),studs=False); k.teeth((-.95,-1.55,5.5),(.95,-1.55,5.5),6,.7,.2); k.teeth((-.85,-1.55,4.4),(.85,-1.55,4.4),5,.6,.18,up=1,jag=(1,.6,.9,.7))
    for x,l in ((-.6,1.0),(.35,1.3)): k.tube([(x,-1.5,5.5),(x,-1.62,5.1),(x,-1.62,5.5-l)],[.07,.05,.11],C,seg=5,studs=False)
    # dripping arms with bone tips
    k.limb([(1.3,0,5.4),(2.9,.1,6.0),(2.7,-.5,3.7)],.6,.55,C,n=5,seg=9,mirror=True); [k.tube([(x,y,z),(x,y,z-l*.6),(x,y,z-l)],[.26,.15,.2],C,seg=5,studs=False,mirror=True) for x,y,z,l in ((2.2,.1,5.1,.9),(2.65,0,4.8,.7))]; k.blob((1.2,1.1,.9),C,e=.7,nu=12,nv=6,at=(2.7,-.6,3.5),studs=False,mirror=True); claws(k,(2.7,-.85,3.4),3,1.2,.2,spread=.38)
    for x,y,z,r in ((.7,.3,7.1,.42),(-.4,.2,7.25,.55),(-1.1,.3,6.7,.35),(1.5,-.5,5.0,.25)): k.ball((x,y,z),r,L,nu=8,nv=5)
    for x,b in ((.95,(1.5,.2,8.1)),): k.horn([(x,.1,6.9),(1.7,.1,7.2),b],.34,D,n=4,mirror=True)
    k.done('dummy',19)

def space_dummy():
    k=new('Space_Dummy',stud_seg=6); C,W,DK,GR,GL='#2b3a7a','#eef1f8','#151a33','#4dffa0','#bfe8ff'
    k.lathe([(0,2.2),(.3,2.35),(.55,1.9),(.6,1.4)],'#8b8f9c',axis='z',seg=12,only=('+z',)); [k.lathe([(0,r),(.1,r),(.1,r*.6),(.03,r*.55)],'#666a78',at=(*pol(a,1.75)[:2],.5),axis='z',seg=8,studs=False) for a,r in ((50,.32),(-35,.4),(170,.4))]
    legs(k,C,W,top=2.7); [k.ring((.72,0,z),.55,.1,W,axis='z',seg=9,ms=4,mirror=True) for z in (1.6,2.0)]
    k.blob((2.8,1.9,2.6),C,e=.5,ev=.55,nu=18,nv=8,at=(0,0,3.85),only=A4); k.box((2.7,2.0,.3),W,bevel=.08,at=(0,0,2.85),studs=False); k.box((1.3,.3,.8),W,bevel=.08,at=(0,-.95,3.95),studs=False); [k.ball((x,-1.12,4.0),.14,c,nu=6,nv=4) for x,c in ((-.38,'#ff3b4a'),(0,'#ffd23a'),(.38,GR))]; k.box((.9,.1,.12),GR,bevel=0,at=(0,-1.12,3.72),studs=False)
    k.limb([(1.25,0,4.7),(2.4,0,4.5),(2.4,-.5,3.2)],.58,.5,C,n=4,seg=9,mirror=True); k.lathe([(-.14,.56),(.14,.6)],W,at=(2.4,-.42,3.45),axis='z',seg=9,studs=False,mirror=True); k.ball((2.4,-.55,2.95),.5,W,nu=9,nv=6,mirror=True); 
    # the thing that got inside: claws through one glove, tentacles out of the pack
    claws(k,(2.4,-.75,2.8),3,.95,.16,col=GR,spread=.3)
    for Q in ([(.6,.9,4.4),(2.6,2.0,5.2),(3.4,.8,6.6),(2.4,.2,7.0)],[(.4,.9,3.6),(2.4,2.2,3.0),(3.3,1.4,1.6),(2.6,.8,1.0)]): k.horn(Q,.36,GR,n=7,seg=6,pw=.6,mirror=True)
    k.box((1.9,.9,2.1),W,bevel=.15,at=(0,1.2,4.1),only=('+y','+z')); [k.lathe([(2.3,.42),(2.6,.32),(3.1,.34)],DK,at=(x,1.2,0),axis='z',seg=8,studs=False) for x in (-.5,.5)]; [k.cone((x,1.2,2.4),(x,1.25,1.3),.3,'#ff8a1a',seg=5) for x in (-.5,.5)]
    # bubble helmet with a howling alien skull and a crack
    k.lathe([(4.95,1.0),(5.05,1.2),(5.35,1.2),(5.45,1.05)],W,axis='z',seg=14,studs=False); k.lathe([(5.3,1.05),(5.6,1.3),(6.5,1.42),(7.3,1.15),(7.75,.6),(7.85,.2)],GL,at=(0,.1,0),axis='z',seg=14,studs=False)
    k.blob((1.9,.9,2.0),INK,e=.85,nu=14,nv=7,at=(0,-.92,6.35),studs=False); k.blob((1.35,.7,1.6),GR,e=.9,nu=12,nv=7,taper=1.35,at=(0,-1.12,6.35),studs=False); k.blob((.62,.3,.72),INK,e=1,nu=10,nv=5,at=(.38,-1.42,6.55),rot=(0,-30,14),studs=False,mirror=True); k.xeye((.38,-1.58,6.55),.26,'#ff3b5c',t=.06,mirror=True); k.blob((.75,.3,.42),INK,e=.8,nu=8,nv=4,at=(0,-1.33,5.85),studs=False); k.teeth((-.3,-1.48,6.02),(.3,-1.48,6.02),4,.22,.08); k.teeth((-.25,-1.48,5.7),(.25,-1.48,5.7),3,.18,.08,up=1)
    k.line([(-.5,-.95,7.35),(-.8,-.85,7.0),(-.95,-.95,7.25),(-1.25,-.6,6.8),(-1.35,-.5,7.1)],.06,W)
    k.lathe([(5.8,.35),(6.6,.35)],W,at=(1.4,.1,0),axis='z',seg=7,studs=False,mirror=True); k.horn([(1.45,.1,6.5),(1.7,.1,7.7),(1.3,.1,8.6)],.1,DK,n=3,seg=5,pw=.2); k.ball((1.3,.1,8.7),.27,GR,nu=8,nv=5)
    k.done('dummy',20)

def dragon_dummy():
    k=new('Dragon_Dummy',stud_seg=6); C,D,BL,GO,HO='#c4223a','#75101f','#f3dfa0','#f2a72e','#f0e2bd'
    k.blob((1.2,1.8,1.2),C,e=.6,nu=12,nv=6,at=(1.05,0,1.5),mirror=True,only=('+x','-x','-y')); k.blob((1.25,1.7,.6),D,e=.5,nu=10,nv=4,at=(1.1,-.45,.32),studs=False,mirror=True); [k.cone((1.1+d,-1.15,.35),(1.1+d*1.3,-1.85,.05),.2,HO,seg=5,mirror=True) for d in (-.38,0,.38)]
    k.blob((3.0,2.3,3.3),C,e=.6,nu=18,nv=9,taper=.95,at=(0,.1,3.1),only=('+x','-x','+y','-y')); [k.blob((1.75-.12*abs(i-1.4),.5,.66),BL,e=.55,nu=12,nv=4,at=(0,-.95-.05*(1.5-abs(i-1.5)),1.85+.66*i),studs=False) for i in range(4)]; k.nostuds((0,-1.1,2.9),1.0)
    # tail around the side
    k.horn([(0,1.0,1.4),(.6,2.9,.5),(2.6,2.3,.5),(3.0,.6,.9)],.8,C,n=8,seg=8,pw=.7); k.slab([(0,.8),(.5,0),(0,-.45),(-.5,0)],.22,GO,bevel=0,at=(3.05,.4,1.0),rot=(40,0,0),studs=False)
    k.limb([(1.35,0,4.2),(2.2,-.1,3.6),(2.0,-1.1,3.0)],.55,.45,C,n=4,seg=8,mirror=True,studs=False); k.blob((.85,.85,.7),D,e=.55,nu=10,nv=5,at=(2.0,-1.15,2.95),studs=False,mirror=True); claws(k,(2.0,-1.45,2.9),3,.8,.17,col=HO,spread=.3,fwd=-.5)
    # spread wings
    W=[(0,-.6),(.3,.9),(1.9,2.9),(1.95,1.4),(2.35,1.1),(1.95,.4),(2.1,-.4),(1.35,-.2),(1.0,-1.1),(.4,-.7)]; k.slab(W,.25,D,bevel=.05,at=(.85,1.15,4.6),rot=(0,0,20),mirror=True,only=('+y','-y'))
    c,q=math.cos(rd(20)),math.sin(rd(20)); w=lambda x,z:(.85+x*c,1.15+x*q,4.6+z); [k.tube([w(.1,.1),w(e[0]*.5,e[1]*.62),w(e[0]*1.05,e[1]*1.06)],[.24,.18,.03],GO,seg=5,studs=False,mirror=True) for e in ((1.9,2.9),(2.35,1.1),(2.1,-.4))]
    # neck + roaring head
    k.limb([(0,.1,4.4),(0,-.1,5.6)],1.0,.85,C,n=1,seg=10,studs=False); k.blob((2.1,2.0,1.6),C,e=.55,nu=16,nv=7,at=(0,-.3,6.4),only=('+x','-x','+y','+z')); k.blob((1.65,1.6,.85),C,e=.5,nu=14,nv=5,at=(0,-1.45,6.15),only=('+z',)); k.blob((1.5,1.6,.5),D,e=.5,nu=12,nv=4,at=(0,-1.25,5.2),rot=(14,0,0),studs=False)
    k.box((1.25,1.3,.8),INK,bevel=0,at=(0,-1.1,5.6),studs=False); k.ball((0,-1.65,5.6),.34,'#ffb02e',nu=8,nv=5); k.teeth((-.62,-2.12,5.88),(.62,-2.12,5.88),4,.55,.17); k.teeth((.7,-2.0,5.85),(.75,-1.1,5.85),3,.45,.14,mirror=True); k.teeth((-.55,-1.95,5.25),(.55,-1.95,5.25),3,.5,.16,up=1); k.ball((.35,-2.2,6.4),.13,INK,nu=6,nv=4,mirror=True)
    k.xeye((.62,-1.3,6.82),.42,'#ffe14a',back=INK,yaw=24,mirror=True); k.box((.95,.4,.26),D,bevel=.06,at=(.66,-1.32,7.18),rot=(0,-24,24),studs=False,mirror=True)
    k.horn([(.65,0,6.9),(1.7,.5,7.4),(1.5,.6,8.6),(1.1,.1,9.0)],.36,HO,n=6,seg=7,mirror=True); k.horn([(.95,0,6.2),(1.7,.3,6.2),(2.0,.7,6.8)],.25,HO,n=3,seg=5,mirror=True); [k.cone((0,y,z),(0,y+.55,z+.75),.3,GO,seg=4) for y,z in ((-.1,7.05),(.55,6.6),(.75,5.6),(1.1,4.7),(1.3,3.7),(1.25,2.7))]
    k.done('dummy',21)

def galaxy_dummy():
    k=new('Galaxy_Dummy',stud_seg=6); C,D,PK,Y,L='#7a3cff','#2c1470','#ff5fd2','#ffd86b','#c9b0ff'
    # nebula vortex instead of legs
    k.lathe([(0,1.9),(.2,2.0),(.45,1.5)],D,axis='z',seg=14,studs=False); S=[]
    for i in range(17): t=i/16; a=t*4.4*math.pi; r=1.75*(1-t)**.8+.35; S.append((r*math.cos(a),r*math.sin(a),.35+2.3*t))
    k.tube(S,[.12+.26*math.sin(math.pi*min(1,.12+t/16)) for t in range(17)],PK,seg=6,studs=False); k.tube([(0,0,.3),(0,0,1.2),(0,0,2.8)],[.35,.55,1.1],D,seg=10,studs=False)
    k.blob((2.9,2.0,2.7),C,e=.55,nu=18,nv=8,taper=1.2,at=(0,0,4.0),only=A4)
    # swirl on the chest, stars
    Q=[(.8*(1-i/15)*math.cos(i*.75),-1.08-.012*i,4.1+.8*(1-i/15)*math.sin(i*.75)) for i in range(14)]; k.nostuds((0,-1.1,4.1),.85); k.tube(Q,[.05]+[.11]*12+[.06],PK,seg=4,studs=False); k.ball((0,-1.1,4.1),.2,'#ffffff',nu=6,nv=4)
    for x,z,r in ((1.12,3.4,.24),(-1.1,3.3,.18),(1.05,4.85,.2),(-1.05,4.95,.26)): k.slab(star(4,r*1.5,r*.45),.2,'#fff6c8',bevel=0,at=(x,-.92,z),studs=False)
    # planet ring around the waist (tilted), held by spikes
    k.ring((0,0,3.1),2.75,.3,L,axis='z',seg=24,ms=6,rot=(10,-9,0),sq=.45); k.ring((0,0,3.1),2.25,.16,PK,axis='z',seg=20,ms=4,rot=(10,-9,0),sq=.6); [k.crystal((*pol(a,.9)[:2],3.1),(pol(a,2.7)[0],pol(a,2.7)[1],3.1+math.sin(rd(a))*.42),.16,Y,seg=4) for a in (90,180,270)]
    # comet arms: claws of light
    k.limb([(1.35,0,4.9),(2.5,.1,5.4),(2.7,-.6,4.4)],.55,.45,C,n=4,seg=8,studs=False,mirror=True); k.ball((2.72,-.7,4.3),.5,D,nu=9,nv=6,mirror=True); claws(k,(2.72,-.95,4.25),4,1.1,.16,col=PK,spread=.26); k.horn([(1.7,.1,5.1),(2.4,.3,6.0),(3.2,.3,6.1)],.4,D,n=4,seg=5,mirror=True)
    # head: many eyes, star horns
    k.blob((2.1,1.9,1.9),C,e=.65,nu=16,nv=8,at=(0,-.1,6.3)); k.nostuds((0,-1.1,6.2),1.05); k.xeye((.48,-1.03,6.3),.5,Y,back=INK,mirror=True,yaw=14); k.eye((0,-1.02,6.85),.5,.42,PK,tilt=0); [k.eye((x,-.92,z),.3,.26,PK,yaw=20,tilt=-20,slit=False,mirror=True) for x,z in ((.62,6.8),)]
    maw(k,(0,-1.05,5.65),1.45,.6,6,glow=PK)
    k.horn([(.75,0,6.9),(2.0,.2,7.0),(2.1,.0,8.6),(1.3,-.2,8.9)],.4,D,n=7,seg=6,mirror=True); [k.crystal((x,0,z),(x*1.45,.0,z+.75),.16,Y,seg=4,mirror=True) for x,z in ((1.45,7.25),)]
    k.ball((0,.1,7.75),.55,Y,nu=12,nv=8); k.ring((0,.1,7.75),.88,.11,PK,axis='z',seg=14,ms=4,rot=(18,14,0)); k.lathe([(7.0,.3),(7.4,.16)],D,at=(0,.1,0),axis='z',seg=6,studs=False)
    k.done('dummy',22)

def void_dummy():
    k=new('Void_Dummy',stud_seg=6); C,D,MG,WI,ST='#2a1547','#1a0b2e','#ff2fd0','#5a2f96','#40306a'
    # cloak of shadow wisps
    k.lathe([(0,1.9),(.15,2.0),(.3,1.5)],MG,axis='z',seg=14,studs=False)
    for i in range(12): a=30*i+15; p=pol(a,.8,2.6); k.horn([p,(p[0]*1.8,p[1]*1.8,1.6),(p[0]*1.7,p[1]*1.7,.6),(p[0]*2.9,p[1]*2.9,.15)],.55,(D,WI)[i%2],n=5,seg=5,pw=.5)
    k.tube([(0,0,.2),(0,0,2.8)],[1.0,1.1],D,seg=9,studs=False)
    # demon armour with a maw of void in the chest
    k.blob((3.2,2.1,2.8),C,e=.45,ev=.5,nu=18,nv=8,taper=1.25,at=(0,0,4.0),only=A4); k.nostuds((0,-1.1,4.1),.95)
    k.lathe([(-.6,.95),(-1.08,1.0),(-1.16,.88),(-1.1,.7),(-.7,.6)],ST,at=(0,0,4.1),seg=14,studs=False); k.lathe([(-.7,.72),(-1.04,.7)],INK,at=(0,0,4.1),seg=12,studs=False); Q=[(.62*(1-i/13)*math.cos(i*.85),-1.1-.01*i,4.1+.62*(1-i/13)*math.sin(i*.85)) for i in range(12)]; k.tube(Q,[.05]+[.1]*10+[.06],MG,seg=4,studs=False)
    for i in range(8): a=rd(45*i+22); k.cone((.84*math.cos(a),-1.12,4.1+.84*math.sin(a)),(.42*math.cos(a),-1.35,4.1+.42*math.sin(a)),.15,BONE,seg=4)
    k.box((2.5,1.9,.35),ST,bevel=.08,at=(0,0,2.75),studs=False); k.slab([(0,.35),(.4,0),(0,-.6),(-.4,0)],.25,MG,bevel=0,at=(0,-.98,2.72),studs=False)
    # monstrous pauldrons
    k.blob((2.0,2.1,1.3),ST,e=.5,nu=14,nv=6,z0=-.5,at=(2.05,0,5.15),rot=(0,16,0),mirror=True); k.blob((1.8,1.95,.6),D,e=.5,nu=12,nv=3,at=(2.2,0,4.7),rot=(0,16,0),studs=False,mirror=True); k.eye((2.15,-1.02,5.25),.62,.42,MG,tilt=-20,yaw=6,mirror=True)
    for a,b,c,r in (((1.6,.1,5.6),(1.9,.2,6.8),(2.9,.1,7.2),.36),((2.4,.1,5.5),(3.0,.2,6.2),(3.8,.1,6.2),.34),((2.0,.7,5.4),(2.4,1.7,6.0),(3.0,2.0,6.9),.34)): k.horn([a,b,c],r,WI,n=4,seg=5,mirror=True)
    # four arms: two armoured with claws, two of shadow
    k.limb([(1.9,0,4.7),(2.9,.1,3.9),(2.75,-.7,3.0)],.5,.45,D,n=4,seg=8,studs=False,mirror=True); k.box((.95,1.0,1.0),ST,bevel=.16,at=(2.8,-.45,3.3),rot=(-25,0,0),studs=False,mirror=True); claws(k,(2.75,-.95,2.75),4,1.3,.18,spread=.28,fwd=-.5)
    k.horn([(1.2,-.3,3.6),(2.4,-.9,3.0),(1.9,-1.9,2.2),(1.3,-2.3,3.0)],.32,WI,n=6,seg=6,pw=.6,mirror=True)
    # crowned skull-helm, white X eyes
    k.blob((2.0,1.9,1.9),D,e=.55,nu=14,nv=8,at=(0,-.15,6.35),studs=False); k.slab([(-1.05,.9),(0,.5),(1.05,.9),(1.1,-.2),(.7,-1.15),(.45,-.5),(0,-.25),(-.45,-.5),(-.7,-1.15),(-1.1,-.2)],.4,ST,bevel=.1,at=(0,-.95,6.35),studs=False); k.xeye((.5,-1.2,6.45),.48,'#ffffff',back=INK,mirror=True); maw(k,(0,-1.05,5.65),1.05,.6,4,glow=MG,d=.3)
    k.horn([(.8,0,6.9),(2.1,.1,7.0),(2.2,.0,8.7),(1.1,-.3,9.6)],.48,BONE,n=8,seg=7,mirror=True); k.horn([(.85,-.1,6.4),(1.7,-.2,6.2),(1.6,-1.1,5.6)],.26,BONE,n=4,seg=5,mirror=True); k.crystal((0,-.6,7.0),(0,-.5,8.8),.36,MG,seg=4); [k.cone((x,-.4,7.1),(x*1.2,-.3,8.0),.24,ST,seg=4,mirror=True) for x in (.45,)]
    [k.cone((0,y,z),(0,y+1.0,z+.8),.36,WI,seg=5) for y,z in ((.8,6.4),(1.0,5.2),(1.05,4.2),(.95,3.3))]
    k.done('dummy',23)

L=[wood_dummy,straw_dummy,stone_dummy,cactus_dummy,knight_dummy,pirate_dummy,gold_dummy,candy_dummy,ice_dummy,coral_dummy,zappy_dummy,tiki_dummy,obsidian_dummy,pumpkin_dummy,fire_dummy,samurai_dummy,robot_dummy,crystal_dummy,toxic_dummy,space_dummy,dragon_dummy,galaxy_dummy,void_dummy]
DUMMIES={'_'.join(w.capitalize() for w in f.__name__.split('_')):f for f in L}
if __name__=='__main__': main(DUMMIES,__file__)
