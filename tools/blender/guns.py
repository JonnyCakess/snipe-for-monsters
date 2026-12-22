"""The 21 blasters. python3 tools/blender/guns.py [names | numbers | a-b]   (FAST=1 for a quick look; pictures in $SHOTS or /tmp/gear)
Units: 1 = one stud. Grip at y=0 (bottom z=0), barrel axis z=4, muzzle towards -Y."""
import sys,math; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_gear import *
X=('+x','-x'); T=('+x','-x','+z')
def new(n,**k): k.setdefault('stud_seg',7); return G(n,**k)

def pip_popper():
    k=new('Pip_Popper'); C,W='#3aa0ff','#f4f7ff'
    k.blob((2.9,5.8,3.1),C,e=.4,ev=.42,nu=20,nv=8,at=(0,-1.9,4.1))
    k.blob((2.9,5.8,3.1),W,e=.4,ev=.42,nu=20,nv=2,z0=-.62,z1=-.3,grow=.07,at=(0,-1.9,4.1),studs=False)
    k.bore(-4.2,-6.3,1.15,.8,W,depth=.5,back=1.0,studs=False); k.lathe([(-5.6,.78),(-6.75,.62)],'#b98146',at=(0,0,4),seg=12,studs=False,smooth=False)
    k.ring((0,-4.75,4),1.12,.2,'#1d5fae',seg=14)
    # dome full of staring eyeballs
    k.lathe([(5.3,1.62),(5.72,1.5)],W,at=(0,-1.9,0),axis='z',seg=14,studs=False); k.ball((0,-1.9,5.8),1.35,'#a9dcff',nu=14,nv=8)
    for a,z,r in ((90,6.25,.52),(-90,6.2,.52),(0,6.35,.5),(180,6.35,.5),(40,6.85,.4)):
        c,s=math.sin(rd(a)),-math.cos(rd(a)); k.ball((c*1.05,-1.9+s*1.05,z),r,'#f5f0dc',nu=8,nv=6); k.ball((c*1.46,-1.9+s*1.46,z+.05),.2,'#c81e2c',nu=6,nv=4)
    k.eye((1.42,-3.1,4.35),1.0,.62,'#ffe14a',yaw=90,mirror=True); k.box((.35,1.5,.36),'#1d5fae',bevel=.08,at=(1.45,-3.1,5.0),rot=(-14,0,0),studs=False,mirror=True)
    k.grip('#22365c',w=1.35,style=1); k.done('gun',1)

def goo_slinger():
    k=new('Goo_Slinger'); C,GO='#8fdc3a','#c9ff5a'
    k.side([(-3.6,3.0),(-3.6,5.4),(-.6,5.7),(.3,6.5),(1.15,6.2),(1.1,2.8),(-.8,2.5)],1.9,C,only=T)
    k.lathe([(-3.1,1.7),(-2.9,2.0),(-.9,2.0),(-.7,1.7)],GO,at=(0,0,4),seg=14)
    for y in (-3.15,-.65): k.lathe([(y-.22,1.9),(y-.12,2.12),(y+.12,2.12),(y+.22,1.9)],'#3f7a1c',at=(0,0,4),seg=14,studs=False)
    k.bore(-3.2,-8,1.75,1.25,C,back=1.05,inner='#d8ff4a',depth=.7); k.ring((0,-4.3,4),1.27,.24,'#3f7a1c',seg=14)
    for x,l,r in ((-1.0,1.5,.34),(-.2,2.2,.42),(.75,1.2,.36)): k.tube([(x,-7.7,2.9),(x,-7.75,2.7-l*.4),(x,-7.75,2.7-l),(x,-7.75,2.5-l)],[r*1.1,r*.55,r,r*.2],GO,seg=6,studs=False)
    for y,l in ((-6.3,.7),(-5.2,1.0)): k.tube([(0,y,2.9),(0,y,2.6-l*.4),(0,y,2.4-l),(0,y,2.2-l)],[.4,.2,.34,.06],GO,seg=6,studs=False)
    k.teeth((-1.1,-7.95,5.15),(1.1,-7.95,5.15),4,.95,.26,lean=(0,-.1))
    k.eye((1.98,-1.9,4.3),1.25,.85,'#fff36a',yaw=90,mirror=True)
    k.grip(WOOD,w=1.4,style=1,guard='#3f7a1c'); k.done('gun',2)

def boomblob():
    k=new('Boomblob',stud_seg=6); C,CR='#ff8a3a','#ffe9c2'
    k.side([(-3.3,2.7),(-3.3,5.3),(-2.6,5.7),(.9,5.5),(2.1,4.7),(2.1,2.6)],3.2,C,only=T)
    for x in (-1.32,1.32):
        k.bore(-3.0,-9.2,1.32,1.0,C,x=x,back=.85,depth=.9,seg=12,only=('+z','+x','-x')); k.lathe([(-7.5,.93),(-7.4,1.12),(-7.0,1.12),(-6.9,.93)],CR,at=(x,0,4),seg=12,studs=False)
        k.teeth((x-.7,-9.15,4.75),(x+.7,-9.15,4.75),2,.75,.24,jag=(1,.8)); k.teeth((x-.6,-9.15,3.2),(x+.6,-9.15,3.2),2,.6,.22,up=1,jag=(.8,1))
    k.box((3.5,2.5,1.5),WOOD,bevel=.25,at=(0,-5.3,2.75),studs=False); 
    for y in (-6.0,-5.3,-4.6): k.box((3.6,.2,1.1),'#4c2c17',bevel=0,at=(0,y,2.75),studs=False)
    # the jelly blob: a sulking slime with a grin
    k.blob((3.5,4.0,2.6),'#ffb14a',e=.8,ev=.8,nu=18,nv=8,at=(0,-1.9,6.4)); k.nostuds((0,-4,6.5),1.7)
    k.eye((.75,-3.72,6.75),.9,.6,'#fff36a',mirror=True); k.blob((1.9,.4,.7),INK,e=.7,nu=14,nv=4,at=(0,-3.72,5.85),studs=False); k.teeth((-.8,-3.95,6.12),(.8,-3.95,6.12),5,.45,.15)
    for x,y in ((1.62,-1.2),(1.62,-2.6),(-1.62,-.8),(-1.62,-2.1)): k.tube([(x,y,5.7),(x*1.05,y,4.9),(x*1.05,y,4.3)],[.4,.3,.12],'#ffb14a',seg=6,studs=False)
    k.side([(1.7,2.9),(1.7,4.9),(3.2,4.5),(6.0,4.7),(6.2,1.2),(4.6,1.5),(3.0,2.6)],2.0,WOOD,only=T); k.side([(5.95,1.0),(5.95,4.95),(6.5,4.8),(6.5,1.1)],2.2,CR,studs=False)
    k.grip(WOOD,w=1.3); k.done('gun',3)

def hayloader():
    k=new('Hayloader'); C,R,ST='#d9a066','#a5291f','#f3cf5e'
    k.side([(-4.2,2.8),(-4.2,5.2),(1.3,5.3),(2.2,4.4),(2.0,2.6)],2.3,C,only=T)
    for y in (-3.6,-3.15,.35,.8): k.ring((0,y,4.0),1.62,.24,'#8a5a2b',seg=8,rot=(0,22.5,0))
    k.bore(-4.0,-8.3,1.95,1.55,C,back=.8,depth=.8,studs=True,seg=14); k.ring((0,-6.0,4),1.32,.2,'#8a5a2b',seg=12)
    for i in range(11):
        a=2*math.pi*i/11; c,s=math.cos(a),math.sin(a); k.cone((c*1.2,-7.7,4+s*1.2),(c*(1.5+.4*(i%3)),-9.3-.35*(i%2),4+s*(1.5+.4*(i%3))),.24,ST,seg=4)
    # hay bale + pitchfork bayonet
    k.box((2.9,3.0,2.0),ST,bevel=.22,at=(0,-1.4,6.35))
    for y in (-2.2,-.6): k.box((3.05,.26,2.15),'#8a5a2b',bevel=0,at=(0,y,6.35),studs=False)
    for x,y,dx,dy in ((-.9,.05,-.3,.8),(.6,.05,.3,.9),(1.4,-1.4,.8,.1),(-1.4,-1.7,-.8,0),(0,-2.85,.2,-.8)): k.cone((x,y,6.9),(x+dx,y+dy,7.6),.22,ST,seg=4)
    k.box((.5,4.6,.5),R,bevel=.1,at=(0,-5.1,2.2),studs=False); k.box((2.5,.4,.4),STEEL,bevel=0,at=(0,-7.3,2.1),studs=False)
    for x in (-1.1,0,1.1): k.horn([(x,-7.3,2.1),(x,-8.8,1.6),(x,-10.0,2.1)],.22,STEEL,n=4,seg=5)
    k.side([(1.7,2.7),(1.7,4.6),(5.9,4.9),(5.9,1.4),(4.8,1.4),(3.2,2.6)],1.9,R,only=T)
    for r in (38,-38): k.box((2.08 if r>0 else 2.16,3.3,.3),'#f4ead2',bevel=0,at=(0,4.25,3.35),rot=(r,0,0),studs=False)
    k.grip('#6d2018',w=1.25); k.done('gun',4)

def clawshot():
    k=new('Clawshot'); C,DK,CR='#5bd85b','#1f7a34','#efe0b4'
    k.side([(-3.8,2.5),(-4.2,4.4),(-3.2,5.6),(.4,5.6),(2.2,4.7),(2.2,2.7),(.9,2.5)],2.5,C,only=T)
    for y in (-2.9,-1.7,-.5): k.side([(y-.35,5.75),(y+.3,5.75),(y+.5,4.6),(y+.25,3.5),(y-.05,4.5)],2.7,DK,studs=False,bevel=0)
    k.limb([(0,-3.4,4),(0,-6.4,4)],1.2,1.35,C,n=2,seg=12)
    for i in range(9): a=2*math.pi*i/9; c,s=math.cos(a),math.sin(a); k.cone((c*1.05,-5.7,4+s*1.05),(c*1.95,-4.4,4+s*1.95),.45,DK,seg=4)
    # clenched monster paw around a glowing palm
    k.blob((3.9,2.6,3.6),C,e=.6,ev=.6,nu=18,nv=8,at=(0,-6.9,4)); k.nostuds((0,-8.3,4),1.5)
    k.lathe([(-7.9,1.1),(-8.32,.95)],INK,at=(0,0,4),seg=12,studs=False); k.lathe([(-8.2,.72),(-8.45,.5)],'#d8ff4a',at=(0,0,4),seg=10,studs=False)
    for a in (52,90,128,205,335):
        c,s=math.cos(rd(a)),math.sin(rd(a)); P=lambda r,y:(c*r,y,4+s*r)
        k.limb([P(1.45,-7.5),P(2.25,-8.5),P(1.9,-9.2)],.62,.55,C,n=2,seg=7,studs=False); k.lathe([(-.18,.62),(.18,.66)],DK,at=P(1.95,-9.05),seg=7,studs=False)
        k.horn([P(1.9,-9.0),P(2.0,-10.6),P(.75,-11.4)],.46,CR,n=4,seg=6)
    k.side([(1.8,2.9),(1.8,4.8),(3.3,4.6),(5.8,5.2),(6.6,4.5),(6.0,1.0),(4.9,1.2),(3.6,2.5)],1.9,CR,only=T)
    k.horn([(0,5.6,4.6),(0,6.9,5.2),(0,7.2,6.2)],.5,DK,n=3,seg=5); k.teeth((0,-3.4,5.6),(0,.4,5.6),4,1.0,.38,col=DK,up=1,lean=(0,.6),jag=(1,.9,.8,.7))
    k.grip(DK,w=1.3,style=2); k.done('gun',5)

def thornscope():
    k=new('Thornscope'); C,DK,PK,TH='#3f8f3a','#235c2a','#ff5c9c','#e6d59a'
    k.side([(-3.6,2.8),(-4.4,3.6),(-3.4,5.1),(-.5,5.4),(2.2,4.8),(2.5,3.2),(1.0,2.6)],2.2,C,only=T)
    for q,cl,r in ((0,C,.62),(120,DK,.5),(240,C,.55)):    # braided vines
        P=[]
        for i in range(11): t=i/10; a=rd(q+t*430); R=.62-.12*t; P.append((R*math.cos(a),-3.2-6.9*t,4+R*math.sin(a)))
        k.tube(P,[r*(1-.2*i/10) for i in range(11)],cl,seg=6,studs=False)
    for i,(y,a) in enumerate(((-4.3,80),(-5.2,200),(-5.9,-10),(-6.8,100),(-7.6,220),(-8.4,20),(-9.2,140))): c,s=math.cos(rd(a)),math.sin(rd(a)); k.horn([(c*.7,y,4+s*.7),(c*1.6,y+.1,4+s*1.6),(c*1.9,y-.7,4+s*1.9)],.4,TH,n=3,seg=5)
    # man-eating rose muzzle
    k.lathe([(-9.4,.8),(-10.2,1.3),(-10.9,1.35),(-10.6,.9)],DK,at=(0,0,4),seg=10,studs=False)
    for ro,R,n,l,col in ((0,1.25,6,1.5,PK),(30,.95,6,1.15,'#c22c68')):
        for i in range(n):
            a=360*i/n+ro; k.blob((1.5*R,.42,l*1.35),col,e=.8,nu=8,nv=5,at=(math.sin(rd(a))*R,-10.9-(.3 if ro else 0),4+math.cos(rd(a))*R),rot=(18,a,0),studs=False)
    k.lathe([(-10.9,.95),(-11.35,.85)],INK,at=(0,0,4),seg=10,studs=False); k.lathe([(-11.2,.42),(-11.5,.3)],'#ffe14a',at=(0,0,4),seg=8,studs=False)
    for i in range(7): a=2*math.pi*(i+.5)/7; c,s=math.cos(a),math.sin(a); k.cone((c*.95,-11.2,4+s*.95),(c*.5,-12.1,4+s*.5),.22,TH,seg=5)
    # flower scope with an eye
    k.tube([(0,-1.0,5.0),(0,-1.2,5.9),(0,-1.3,6.6)],[.45,.35,.4],DK,seg=6,studs=False)
    for i in range(6): a=60*i; k.blob((.95,.35,1.35),PK,e=.9,nu=8,nv=5,at=(math.sin(rd(a))*.95,-1.35,6.75+math.cos(rd(a))*.95),rot=(0,a,0),studs=False)
    k.lathe([(-2.0,.62),(-1.4,.85),(.4,.7),(.9,.85)],DK,at=(0,0,6.75),seg=10,studs=False); k.eye((0,-2.0,6.75),.95,.75,'#ffe14a',tilt=0)
    # leaf stock with thorns
    k.side([(1.9,3.1),(2.0,4.7),(3.8,5.0),(6.8,4.4),(6.9,3.6),(6.2,1.0),(5.3,1.4),(3.6,2.7)],1.5,DK,only=X); k.line([(0,2.0,5.0),(0,4.5,5.25),(0,7.3,4.6)],.35,C,seg=5)
    for y in (3.2,4.5,5.8): k.horn([(0,y,4.8),(0,y+.3,5.6),(0,y+1.0,6.0)],.32,TH,n=3,seg=5)
    k.grip(WOOD,w=1.2,style=1,guard=DK); k.done('gun',6)

def spinecracker():
    k=new('Spinecracker'); C,DK,CR='#c4e538','#3b4420','#f3ecce'
    k.side([(-3.4,2.7),(-3.9,4.4),(-2.8,5.5),(1.4,5.5),(2.4,4.6),(2.2,2.8)],2.2,C,only=T)
    # vertebra barrel
    k.lathe([(-3,.55),(-11.0,.5)],DK,at=(0,0,4),seg=8,studs=False)
    for i in range(8):
        y=-4.2-i*.92; r=1.18-.05*i; k.lathe([(y-.33,r*.72),(y-.18,r),(y+.18,r),(y+.33,r*.72)],CR if i%2 else C,at=(0,0,4),seg=10,studs=False)
        k.cone((0,y,4+r*.8),(0,y+.75,4+r+1.35-.08*i),.34,CR,seg=5)
        if i%2: k.cone((r*.8,y,3.9),(r+.95,y+.55,3.5),.27,CR,seg=5,mirror=True)
    # long-snouted skull muzzle
    k.side([(-10.6,3.7),(-10.6,5.4),(-11.6,5.6),(-13.3,4.9),(-13.4,4.0)],1.9,CR,studs=False,bevel=.25); k.side([(-10.4,2.3),(-10.6,3.3),(-13.0,2.9),(-13.1,2.3)],1.5,CR,studs=False,bevel=.2)
    k.eye((.93,-11.5,4.85),.8,.6,'#d8ff2a',yaw=78,mirror=True); k.teeth((.75,-13.2,4.05),(.8,-11.0,3.8),4,.8,.18,mirror=True); k.teeth((.55,-12.9,2.9),(.6,-11.4,3.1),3,.6,.16,up=1,mirror=True); k.lathe([(-10.7,.55),(-11.4,.45)],'#d8ff2a',at=(0,0,3.6),seg=8,studs=False)
    # ribs hugging the body
    for y in (-2.9,-2.0,-1.1): k.horn([(1.0,y,4.9),(1.9,y-.1,3.9),(1.5,y-.3,2.2),(.4,y-.5,1.9)],.3,CR,n=5,seg=5,pw=.5,mirror=True)
    k.scope(-2.6,1.3,6.95,.62,DK,'#d8ff2a')
    for a in (60,120): k.cone((math.cos(rd(a))*.6,-.6,6.95+math.sin(rd(a))*.6),(math.cos(rd(a))*1.6,-.1,6.95+math.sin(rd(a))*1.5),.25,CR,seg=5)
    k.side([(1.9,2.9),(1.9,4.9),(6.4,5.2),(7.0,4.4),(6.9,1.2),(5.6,1.2),(5.0,2.6),(3.4,3.0)],1.8,DK,only=T); k.teeth((0,3.0,5.0),(0,6.3,5.2),4,1.0,.3,up=1,lean=(0,.5),col=CR)
    k.grip(DK,w=1.2); k.done('gun',7)

def tuskhorn():
    k=new('Tuskhorn'); C,LE,BR,HO='#f2e6c9','#7a4a2a','#d8a43a','#cbb487'
    k.side([(-4.0,2.6),(-4.3,5.0),(-3.2,5.7),(1.2,5.5),(2.5,4.7),(2.3,2.7)],2.5,C,only=T)
    for y in (-3.5,.9): k.side([(y-.45,2.4),(y-.45,5.9),(y+.45,5.9),(y+.45,2.4)],2.75,LE,bevel=.1,studs=False)
    # war-horn barrel
    prof=[(-3.8,1.0),(-6,1.05),(-8,1.25),(-9.4,1.6),(-10.6,2.15)]
    k.lathe(prof+[(-10.75,2.05),(-10.4,1.6),(-9.0,.9)],C,at=(0,0,4),seg=14); k.lathe([(-9.1,1.0),(-9.5,.95)],'#ff8a2a',at=(0,0,4),seg=10,studs=False)
    for y,r in ((-5.1,1.04),(-7.2,1.14),(-9.3,1.55)): k.ring((0,y,4),r+.03,.2,BR,seg=14)
    # two great tusks and two small ones
    k.horn([(1.7,-6.6,3.2),(4.2,-9.0,1.2),(4.4,-13.0,1.8),(1.6,-14.2,5.4)],.8,C,n=8,seg=8,mirror=True); k.lathe([(-.45,.86),(.45,.92)],LE,at=(1.95,-6.95,3.0),rot=(0,0,35),seg=8,studs=False,mirror=True)
    k.horn([(1.2,-9.2,5.2),(2.4,-10.6,6.3),(1.8,-12.2,6.9)],.42,HO,n=4,seg=6,mirror=True)
    k.eye((1.27,-1.9,4.3),1.2,.7,'#ff8a2a',yaw=90,mirror=True); k.box((.4,1.9,.42),LE,bevel=.1,at=(1.32,-1.9,5.0),rot=(-15,0,0),studs=False,mirror=True)
    k.scope(-2.8,1.4,7.1,.68,BR,'#ff8a2a',rim=LE)
    k.side([(2.0,2.8),(2.0,5.0),(4.0,4.6),(7.0,5.3),(7.6,4.4),(7.2,.9),(5.8,1.0),(4.2,2.4)],2.0,LE,only=T); k.side([(6.7,.8),(7.0,5.5),(7.8,5.2),(7.7,.8)],2.25,C,studs=False)
    k.horn([(0,5.3,4.8),(0,6.0,6.2),(0,7.6,6.6)],.45,HO,n=4,seg=6)
    k.grip(LE,w=1.3,style=2); k.done('gun',8)

def tidal_bubbler():
    k=new('Tidal_Bubbler'); C,DK,CO,GLS='#5ee0ff','#1277a8','#ff6f61','#c8f7ff'
    k.side([(-4.4,2.9),(-4.6,4.6),(-2.4,5.5),(1.4,5.2),(2.8,4.3),(2.6,3.0),(-.5,2.5)],2.4,C,only=T)
    for y in (-3.6,-1.8,0): k.side([(y-.9,3.2),(y-.3,3.9),(y+.4,3.9),(y+.55,3.5),(y+.1,3.4),(y+.8,3.0)],2.62,'#f2fbff',bevel=0,studs=False)
    k.lathe([(-4.3,.95),(-9.6,.85)],C,at=(0,0,4),seg=12,studs=False)
    for y in (-5.2,-6.4,-7.6): k.ring((0,y,4),.98,.25,DK,seg=12)
    k.lathe([(-8.4,1.0),(-8.0,1.0)],DK,at=(0,0,1.9),seg=10,studs=False)                # water tank below
    k.lathe([(-8.2,.8),(-7.9,1.1),(-4.6,1.1),(-4.3,.8)],GLS,at=(0,0,1.95),seg=12,studs=False)
    for x,y,z,r in ((.8,-5.2,2.3,.4),(.95,-6.2,1.7,.32),(.8,-7.1,2.4,.42),(-.8,-5.6,1.8,.42),(-.9,-6.7,2.3,.36),(.6,-5.9,2.75,.25)): k.ball((x,y,z),r,'#ffffff',nu=8,nv=5)
    for y in (-4.3,-6.25): k.box((.5,.4,1.6),DK,bevel=0,at=(0,y,3),studs=False)
    # giant clam jaws
    def shell(z0,t): 
        for i in range(5):
            a=(-52+26*i); k.blob((.95,3.6,.7),CO if i%2 else '#ffb3a0',e=.8,nu=8,nv=5,at=(math.sin(rd(a))*1.35,-10.0-math.cos(rd(a))*1.2,z0),rot=(t,0,a),studs=False)
        k.blob((3.4,1.6,1.0),'#e8574c',e=.8,nu=12,nv=5,at=(0,-9.3,z0),rot=(t*.5,0,0),studs=False)
    shell(5.5,-26); shell(2.6,24); k.ball((0,-9.9,4),.85,'#fffbe0',nu=12,nv=8); k.eye((0,-10.55,4),.95,.8,'#ffe14a',tilt=0,socket=False)
    for i in range(6):
        a=rd(-50+20*i); q=(math.sin(a)*2.3,-9.6-math.cos(a)*2.7); k.cone((q[0],q[1],5.75),(q[0]*.96,q[1]+.1,4.75-.3*(i%2)),.24,BONE,seg=5); k.cone((q[0],q[1],2.35),(q[0]*.96,q[1]+.1,3.3+.25*(i%2)),.24,BONE,seg=5)
    # coral scope
    k.scope(-2.7,1.0,6.8,.6,CO,'#fff36a',rim=DK)
    for P in ([(0,-.4,7.3),(.4,-.3,8.1),(1.1,-.2,8.6)],[(0,-.4,7.3),(-.4,-.6,8.3),(-.2,-.7,9.0)],[(0,.4,7.3),(-.6,.5,8.0),(-1.1,.5,8.0)]): k.tube(P,[.34,.28,.24],CO,seg=6,studs=False)
    # fish-tail stock + side fins
    k.side([(2.2,3.1),(2.3,4.6),(4.0,4.5),(5.4,5.2),(7.9,6.9),(7.0,4.0),(7.7,.9),(5.2,2.4),(3.8,3.2)],1.5,DK,only=X)
    for z in (5.9,4.4,2.2): k.line([(0,4.2,4),(0,6.0,(z+4)/2+.1),(0,7.6 if z!=4.4 else 7.0,z if z!=4.4 else 4)],.95 if 0 else .28,C,seg=4,)
    for i in range(3): k.cone((1.1,-1.5+i*.9,3.2),(2.7,-.4+i*1.0,2.3-.3*i),.5,DK,seg=4,mirror=True)
    k.grip(DK,w=1.2,style=2); k.done('gun',9)

def frostbite_fang():
    k=new('Frostbite_Fang'); C,DK,IC,SN='#9fd8ff','#3a74b8','#d8f4ff','#ffffff'
    k.side([(-4.2,2.6),(-4.6,4.3),(-3.4,5.4),(1.3,5.4),(2.6,4.5),(2.4,2.8)],2.4,C,only=X)
    k.side([(-4.0,5.0),(-3.4,5.9),(1.2,5.95),(2.6,4.9),(1.9,4.6),(1.3,5.0),(.5,4.5),(-.4,5.0),(-1.3,4.4),(-2.1,5.0),(-3.0,4.5)],2.65,SN,bevel=.2,only=('+z',))
    k.lathe([(-4,1.15),(-8.6,1.05)],DK,at=(0,0,4),seg=8,smooth=False,studs=False)
    for y,a,l in ((-4.8,60,1.9),(-5.5,125,2.4),(-6.4,75,2.0),(-7.0,20,1.5),(-7.2,150,1.9),(-5.2,195,1.5),(-6.2,-20,1.6),(-7.9,95,1.7)): c,s=math.cos(rd(a)),math.sin(rd(a)); k.crystal((c*.6,y,4+s*.6),(c*(.9+l),y+.9,4+s*(.9+l)),.55,IC if int(y*10)%2 else '#7cc4ff')
    # wolf-like ice maw
    k.side([(-8.0,4.3),(-8.2,6.0),(-9.4,6.6),(-11.4,5.9),(-12.6,5.5),(-12.7,4.5),(-10,4.6)],2.7,C,bevel=.3,only=('+z',)); k.side([(-8.0,3.7),(-8.0,2.4),(-9.4,1.7),(-12.0,1.9),(-12.0,2.7),(-9.6,2.9)],2.3,C,bevel=.25,studs=False)
    k.lathe([(-8.0,1.2),(-8.8,.9)],'#e9ffff',at=(0,0,3.8),seg=8,studs=False); k.box((1.7,2.6,.9),INK,bevel=0,at=(0,-9.0,3.75),studs=False); k.lathe([(-10.2,.3),(-10.5,.5),(-10.32,.1)],'#6fe8ff',at=(0,0,3.8),seg=8,studs=False)
    k.eye((1.32,-9.9,5.6),1.1,.62,'#4ff0ff',yaw=82,mirror=True); k.crystal((.8,-8.6,6.0),(1.7,-6.9,7.9),.5,IC,mirror=True)
    k.cone((.95,-12.2,4.8),(.85,-12.5,2.2),.36,SN,mirror=True); k.teeth((1.0,-11.6,4.75),(1.05,-9.4,4.75),3,1.0,.24,col=SN,mirror=True); k.teeth((.85,-11.7,2.5),(.9,-9.6,2.7),3,.85,.22,col=SN,up=1,mirror=True)
    k.scope(-2.5,1.3,7.2,.62,DK,'#4ff0ff')
    k.side([(2.0,3.0),(2.0,4.8),(6.0,5.4),(7.6,4.8),(7.2,1.0),(6.0,1.3),(5.4,2.7),(3.6,3.0)],1.7,DK,only=T)
    for y,z,b in ((5.2,5.0,(5.9,7.0)),(6.4,4.8,(7.7,6.4)),(6.9,2.5,(8.4,2.4))): k.crystal((0,y,z),(0,b[0],b[1]),.5,IC)
    for y,l in ((-3.2,1.0),(-2.3,.7),(3.6,.9),(4.7,1.2)): k.cone((.5,y,2.9),(.5,y,2.6-l),.25,IC,seg=5,mirror=True)
    k.grip(DK,w=1.2,style=2); k.done('gun',10)

def thunderpuff():
    k=new('Thunderpuff',stud_seg=6); C,CL,ST,SP='#ffe14d','#eef1fa','#4b5473','#8ff6ff'
    k.side([(-3.2,2.6),(-4.0,4.8),(-1.5,5.5),(1.8,5.2),(3.0,4.2),(2.4,2.6)],2.2,C,only=T)
    # scowling storm cloud
    for x,y,z,r,cl in ((0,-3.4,5.4,1.75,CL),(1.15,-4.4,4.6,1.3,CL),(-1.15,-4.4,4.6,1.3,CL),(1.1,-2.3,4.5,1.3,CL),(-1.1,-2.3,4.5,1.3,CL),(0,-4.9,5.2,1.35,CL),(0,-3.4,3.2,1.5,ST),(.7,-4.6,3.4,1.1,ST),(-.7,-4.6,3.4,1.1,ST)): k.ball((x,y,z),r,cl,nu=12,nv=8,studs=cl==CL)
    k.eye((2.3,-4.7,4.85),1.15,.7,'#ffe14d',yaw=80,mirror=True)
    k.lathe([(-5.2,.8),(-11.2,.55)],ST,at=(0,0,4),seg=10,studs=False)
    for i in range(5): k.ring((0,-6.7-i*.85,4),1.35-.13*i,.27,C if i%2==0 else SP,seg=14)
    # spark ball gripped by three prongs
    k.ball((0,-12.5,4),1.0,SP,nu=12,nv=8); k.ball((0,-12.5,4),.6,'#ffffff',nu=6,nv=4,sq=(1.75,1.75,.4))
    for a in (90,210,330): c,s=math.cos(rd(a)),math.sin(rd(a)); k.horn([(c*.45,-10.9,4+s*.45),(c*2.2,-11.6,4+s*2.2),(c*1.3,-14.2,4+s*1.3)],.36,C,n=5,seg=6)
    # bolts on both sides, bolt stock
    k.side(sc(flip(BOLT),2.5,2.2,-.2,4.0),.45,'#ffb400',x=1.55,bevel=.08,studs=False,mirror=True,tilt=0)
    k.scope(-1.6,1.9,6.9,.6,ST,SP)
    k.side([(2.0,3.0),(2.2,4.9),(4.6,5.0),(4.3,4.2),(8.0,5.4),(6.4,3.4),(7.4,3.3),(5.6,.6),(5.6,2.4),(4.4,2.2),(4.6,3.0)],1.6,ST,only=X)
    for x,y,z in ((.6,4.2,3.6),(.6,5.9,4.2)): k.line([(.82,y-1,z-.3),(.85,y,z+.35),(.85,y+.2,z-.3),(.82,y+1.2,z+.3)],.13,SP,mirror=True)
    k.grip(ST,w=1.2,style=1); k.done('gun',11)

def toxic_stinger():
    k=new('Toxic_Stinger'); C,BL,GL,WG='#39ff6a','#141a18','#c6ff3a','#bff7d4'
    # striped wasp abdomen body, waist, thorax
    k.lathe([(3.2,.7),(2.6,1.5),(1.0,1.95),(-.6,1.9),(-2.0,1.35),(-2.6,.8)],C,at=(0,0,4.4),seg=14)
    for y,r in ((2.3,1.72),(.9,2.02),(-.5,1.96)): k.lathe([(y-.42,r-.12),(y-.3,r+.1),(y+.3,r+.1),(y+.42,r-.12)],BL,at=(0,0,4.4),seg=14,studs=False)
    k.side([(-5.6,3.2),(-6.0,4.8),(-4.6,5.6),(-2.6,5.2),(-2.4,3.4),(-3.4,2.9)],2.3,BL,only=T,bevel=.3)
    # wasp head muzzle with mandibles, long stinger
    k.blob((2.9,2.4,2.8),C,e=.65,nu=16,nv=8,at=(0,-6.9,4.3)); k.blob((1.0,2.0,1.7),'#ff2f4f',e=.9,nu=10,nv=6,at=(1.15,-7.1,4.9),rot=(0,20,0),studs=False,mirror=True); k.ball((1.72,-7.5,5.0),.24,INK,nu=6,nv=4,mirror=True)
    k.horn([(1.0,-7.6,3.4),(2.7,-9.0,2.9),(.9,-10.6,3.0)],.42,BL,n=5,seg=6,mirror=True)
    k.lathe([(-7.4,.95),(-8.6,.9),(-9.0,.62)],BL,at=(0,0,4.2),seg=10,studs=False); k.lathe([(-8.7,.6),(-9.4,.75),(-10.4,.62),(-13.8,.03)],GL,at=(0,0,4.2),seg=9,studs=False)
    for y in (-9.6,-10.5): k.ring((0,y,4.2),.74 if y>-10 else .62,.12,BL,seg=9,ms=4)
    k.horn([(.5,-7.2,5.5),(1.2,-8.0,7.0),(1.4,-9.6,7.3)],.2,BL,n=4,seg=5,pw=.4,mirror=True)
    # venom tank with bubbles
    k.lathe([(1.0,.7),(1.4,1.0),(2.9,1.0),(3.2,.6)],GL,at=(0,-4.0,0),axis='z',seg=12,studs=False); k.lathe([(.7,.4),(1.1,.78)],BL,at=(0,-4.0,0),axis='z',seg=10,studs=False); k.ball((.75,-4.4,2.2),.35,'#f3ffd0',nu=8,nv=5); k.ball((-.8,-3.7,1.8),.38,'#f3ffd0',nu=8,nv=5)
    # torn wings, bent legs
    W=[(-3.4,0),(-2.2,1.1),(1.2,2.9),(4.0,3.5),(3.2,2.4),(3.8,1.9),(2.4,1.3),(2.6,.7),(0,-.1)]
    k.side(W,.22,WG,x=.7,z=5.6,tilt=38,bevel=0,studs=False,mirror=True)
    for e in ((3.6,3.3),(3.4,1.85)): q=lambda t:(.75+e[1]*t*math.sin(rd(38)),-3.2+(e[0]+3.2)*t,5.72+e[1]*t*math.cos(rd(38))); k.line([q(0),q(.5),q(1)],.3,BL,mirror=True)
    for y in (-4.9,-3.2): k.tube([(1.0,y,3.5),(2.3,y-.3,3.9),(2.5,y-.7,2.2),(2.2,y-1.3,1.4)],[.26,.22,.16,.03],BL,seg=5,studs=False,mirror=True)
    # stock = sting tail
    k.side([(2.4,3.6),(2.5,5.1),(5.4,5.0),(6.9,4.2),(6.7,1.1),(5.6,1.4),(5.2,2.9),(3.8,3.2)],1.6,BL,only=T); k.side([(6.2,.9),(6.5,4.7),(7.3,4.5),(7.1,.9)],1.9,C,studs=False)
    k.scope(-1.9,1.2,7.35,.6,BL,'#ff2f4f'); k.grip(BL,w=1.2,style=2); k.done('gun',12)

def hexwisp():
    k=new('Hexwisp'); C,DK,GO,FL='#a64dff','#3a1763','#ffc93a','#d79bff'
    k.side([(-4.0,3.0),(-4.8,4.3),(-3.2,5.3),(-.8,5.1),(1.4,5.6),(2.8,4.6),(2.4,2.7),(0,2.5),(-2.4,3.2)],2.2,C,only=T)
    for a,b in (((-3.6,3.1),(-3.6,5.3)),((1.4,2.4),(1.4,5.7))): k.side([(a[0]-.25,a[1]-.2),(b[0]-.25,b[1]+.15),(b[0]+.25,b[1]+.15),(a[0]+.25,a[1]-.2)],2.42,GO,bevel=0,studs=False)
    k.tube(bez([(0,-3.8,4.2),(.1,-6,3.6),(-.1,-8.5,4.7),(0,-10.4,4.0)],8),[1.0,.9,.78,.72,.7,.68,.66,.7,.8],DK,seg=8,studs=False)
    P=[]                                                                                       # ghost flame spiral
    for i in range(19): t=i/18; a=rd(-60+t*900); R=1.35-.15*t; P.append((R*math.cos(a),-4.4-5.4*t,4.05+R*math.sin(a)))
    k.tube(P,[.12+.36*math.sin(math.pi*min(1,t*1.15+.05)) if t<.87 else .1 for t in [i/18 for i in range(19)]],FL,seg=6,studs=False)
    k.ball((P[-1][0],P[-1][1]-.1,P[-1][2]),.62,FL,nu=10,nv=6); k.eye((P[-1][0]*1.35,P[-1][1]-.15,P[-1][2]*1.0+.05),.5,.45,INK,yaw=-90 if P[-1][0]<0 else 90,socket=False,slit=False)
    # bone hand clutching the orb
    k.lathe([(-9.8,.9),(-10.3,1.15),(-10.8,.9)],GO,at=(0,0,4),seg=10,studs=False); k.ball((0,-12.1,4),1.35,'#8dff6a',nu=14,nv=8); k.eye((0,-13.3,4),1.0,.95,'#f4ffd0',tilt=0)
    for a in (35,90,145,215,325): c,s=math.cos(rd(a)),math.sin(rd(a)); k.tube([(c*.7,-10.5,4+s*.7),(c*1.75,-11.4,4+s*1.75),(c*1.72,-12.7,4+s*1.72),(c*1.0,-13.7,4+s*1.0)],[.34,.3,.26,.03],BONE,seg=6,studs=False)
    # crystal scope wearing the hat
    k.scope(-2.6,1.4,6.9,.66,DK,'#8dff6a',rim=GO)
    k.lathe([(-.1,2.0),(.06,2.05),(.2,1.1)],DK,at=(0,-.6,7.45),axis='z',seg=14,studs=False,rot=(8,0,0)); k.tube([(0,-.6,7.5),(0,-.5,8.3),(0,-.2,9.2),(0,.5,9.9),(0,1.3,9.8)],[1.1,.85,.55,.3,.04],DK,seg=9,studs=False); k.lathe([(0,1.13),(.38,1.0)],GO,at=(0,-.6,7.62),axis='z',seg=10,studs=False)
    # curled stock
    P=[(0,2.0,4.0),(0,4.0,4.5),(0,6.2,4.4),(0,7.4,3.0),(0,6.8,1.5),(0,5.4,1.2),(0,4.6,2.1),(0,5.1,2.95),(0,5.8,2.75)]
    k.tube(P,[1.05,.95,.9,.82,.7,.58,.46,.34,.12],C,seg=10,smooth=True); k.horn([(0,6.6,4.7),(0,7.6,5.6),(0,8.4,5.4)],.4,GO,n=3,seg=5)
    k.grip(DK,w=1.2,style=2,guard=GO); k.done('gun',13)

def turbo_zapper():
    k=new('Turbo_Zapper'); C,W,DK,PK='#00f0ff','#f2f6fb','#1c2233','#ff2f8a'
    k.side([(-6.8,3.1),(-6.4,3.9),(-3.4,4.9),(-1.6,6.1),(.8,6.2),(2.4,5.2),(4.6,5.0),(4.9,3.4),(3.0,2.5),(-3.2,2.4)],2.6,C,only=T)
    k.side([(-6.0,2.9),(-3.4,3.7),(4.6,3.9),(4.6,3.2),(2.8,2.9),(-3.2,2.7)],2.85,W,bevel=0,studs=False)
    k.side([(-2.9,5.0),(-1.5,5.9),(.2,5.9),(.2,5.0)],2.75,DK,bevel=0,studs=False)
    k.eye((1.35,-4.9,4.05),1.4,.5,PK,yaw=84,tilt=-16,mirror=True)
    k.side([(-7.6,2.3),(-7.4,2.9),(-3.0,2.9),(-3.0,2.2)],3.6,DK,studs=False)                         # front splitter with prongs
    for x in (.7,1.5): k.horn([(x,-7.2,2.6),(x,-9.0,2.2),(x*.9,-10.2,3.0)],.3,W,n=4,seg=5,mirror=True)
    k.lathe([(-5.8,.8),(-12.6,.7)],DK,at=(0,0,4.1),seg=10,studs=False)
    for i,y in enumerate((-8.0,-9.7,-11.4)): k.ring((0,y,4.1),1.75-.25*i,.36,C,seg=18,ms=6); k.ring((0,y,4.1),1.18-.2*i,.2,W,seg=12,ms=4); [k.box((3.2-.5*i,.24,.3),DK,bevel=0,at=(0,y,4.1),rot=(0,a,0),studs=False) for a in (30,150)]
    # split rail muzzle
    k.side([(-12.2,4.6),(-12.2,5.5),(-13.4,5.4),(-15.4,4.6),(-13.6,4.5)],.9,W,studs=False); k.side([(-12.2,3.6),(-13.6,3.7),(-15.4,3.6),(-13.4,2.8),(-12.2,2.7)],.9,W,studs=False); k.crystal((0,-12.4,4.1),(0,-15.0,4.1),.42,PK,seg=6)
    k.teeth((.36,-15.0,4.64),(.42,-12.6,4.55),3,.62,.18,mirror=True); k.teeth((.36,-14.6,3.56),(.42,-12.8,3.65),2,.5,.18,up=1,mirror=True)
    k.teeth((1.25,-7.3,2.85),(1.42,-4.6,2.85),4,-.85,.27,mirror=True); k.teeth((0,-1.2,6.0),(0,.6,6.1),2,1.3,.4,col=DK,up=1,lean=(0,.9))
    # lightning fin, exhausts, wheels
    k.side([(.4,6.0),(2.4,8.7),(2.5,7.4),(5.4,8.9),(4.2,6.6),(5.0,6.5),(2.8,4.9)],.6,'#ffe14d',bevel=.1,studs=False)
    for z in (4.6,3.2): k.lathe([(4.0,.55),(6.6,.62),(7.0,.8),(6.9,.55),(6.2,.45)],STEEL,at=(.95,0,z),seg=9,studs=False,mirror=True); k.cone((.95,6.5,z),(.95,8.4,z+.1),.44,PK if z>4 else '#ffb02e',seg=6,mirror=True)
    k.scope(-2.2,1.6,7.0,.55,DK,PK,mounts=False)
    k.grip(DK,w=1.3,style=2); k.done('gun',14)

def magma_muncher():
    k=new('Magma_Muncher'); C,RK,GL,GY='#ff5a1f','#2d2226','#ffc21a','#4a3a3e'
    k.side([(-5.0,2.3),(-5.2,5.4),(-2.6,5.9),(1.6,5.6),(3.0,4.6),(2.6,2.5),(-1,2.3)],2.9,RK,only=T,bevel=.3)
    for P in ([(-4.6,3.4),(-3.4,4.5),(-2.4,3.6),(-1.0,4.7),(.4,3.8),(1.9,4.6)],[(-2.4,3.6),(-1.8,2.7)],[(.4,3.8),(1.0,2.9)]): k.line([(1.47,y,z) for y,z in P],.2,GL,mirror=True)
    # huge head: heavy brow, hinged jaw, furnace throat
    k.blob((4.8,4.6,3.0),C,e=.45,ev=.5,nu=22,nv=8,at=(0,-7.4,5.4)); k.side([(-4.6,3.8),(-4.6,1.9),(-6.0,1.3),(-10.9,1.7),(-11.2,2.7),(-6.8,2.7)],4.3,C,bevel=.35,only=('+x','-x','-y'))
    k.box((3.6,4.0,1.9),INK,bevel=0,at=(0,-6.9,3.6),studs=False); k.lathe([(-8.7,1.0),(-9.1,.8)],'#ff8a1a',at=(0,0,3.6),seg=10,studs=False); k.lathe([(-9.0,.55),(-9.25,.4)],'#fff0a0',at=(0,0,3.6),seg=8,studs=False)
    k.teeth((-1.8,-9.6,4.35),(1.8,-9.6,4.35),5,1.4,.4,lean=(0,-.35)); k.teeth((-1.7,-10.7,2.6),(1.7,-10.7,2.6),4,1.3,.38,up=1,jag=(1.25,.7,.7,1.25)); k.teeth((2.0,-9.3,4.3),(2.15,-6.2,4.3),3,1.1,.32,mirror=True); k.teeth((1.8,-10.0,2.6),(1.8,-7.2,2.6),3,.9,.3,up=1,mirror=True)
    k.eye((1.35,-9.35,5.85),1.3,.72,GL,yaw=28,tilt=-26,mirror=True); k.box((2.2,.9,.6),RK,bevel=.15,at=(1.3,-9.3,6.6),rot=(0,-20,28),studs=False,mirror=True)
    k.horn([(1.7,-7.2,6.4),(3.4,-7.4,7.4),(3.2,-9.4,8.6)],.65,GY,n=5,seg=6,mirror=True); k.horn([(2.2,-5.8,5.4),(3.6,-5.4,5.6),(4.0,-6.8,6.4)],.45,GY,n=4,seg=5,mirror=True)
    # volcano
    k.lathe([(5.4,2.0),(6.2,1.6),(7.5,.9),(7.6,.62),(7.2,.5)],RK,at=(0,-3.0,0),axis='z',seg=9,smooth=False,studs=False); k.ball((0,-3.0,7.45),.62,GL,nu=8,nv=5)
    for a in (20,140,250): c,s=math.cos(rd(a)),math.sin(rd(a)); k.tube([(c*.6,-3+s*.6,7.55),(c*1.05,-3+s*1.05,7.3),(c*1.5,-3+s*1.5,6.4),(c*1.85,-3+s*1.85,5.9)],[.24,.26,.24,.1],C,seg=5,studs=False)
    for x,l in ((0,1.7),(.4,1.0),(-.4,1.2)): k.cone((x,-3+x*.4,7.5),(x*1.8,-2.7,7.6+l),.36,GL if x else '#ff8a1a',seg=5)
    k.scope(-.9,2.0,7.0,.6,GY,GL,rim=RK)
    k.side([(2.2,2.8),(2.4,5.0),(5.0,4.7),(7.8,5.3),(8.2,3.6),(7.6,.8),(6.0,1.2),(4.6,2.5)],2.1,RK,only=T,bevel=.3); k.line([(1.07,3.4,3.9),(1.07,4.8,3.4),(1.07,5.8,4.2),(1.07,7.2,3.2)],.18,GL,mirror=True)
    k.grip(GY,w=1.3); k.done('gun',15)

def solar_lance():
    k=new('Solar_Lance'); C,W,OR,GL='#ffc21a','#fbf6e6','#ff7a1a','#fff3a0'
    k.side([(-4.6,2.9),(-5.2,4.0),(-4.4,5.2),(1.6,5.5),(3.2,4.5),(2.6,2.6),(-2,2.6)],2.4,W,only=T); k.side([(-4.8,3.5),(-4.8,4.4),(2.6,4.8),(2.6,3.7)],2.62,C,studs=False,bevel=0)
    # sun disc with a wrathful face, facing the target
    k.lathe([(-6.2,2.6),(-6.5,2.95),(-7.0,2.95),(-7.3,2.6)],C,at=(0,0,4.2),seg=18,only=('-y','+y'))
    for i in range(12):
        a=rd(30*i); c,s=math.cos(a),math.sin(a); L=(1.0 if i==9 else 1.75 if i in(8,10) else 2.4) if i%2==0 else 1.3-.5*(i in(7,11)); k.tube([(c*2.7,-6.7,4.2+s*2.7),(c*(2.8+L*.35),-6.8,4.2+s*(2.8+L*.35)),(c*(2.9+L),-7.3 if i%2 else -7.8,4.2+s*(2.9+L))],[.62,.5,.03],OR if i%2 else C,seg=5,smooth=False,studs=False)
    k.eye((1.55,-7.3,5.1),1.35,.75,'#ff3b1a',tilt=-28,mirror=True); 
    k.teeth((1.0,-7.35,3.2),(2.2,-7.35,3.7),3,.6,.2,mirror=True); k.teeth((1.0,-7.35,2.35),(2.0,-7.35,2.75),3,.55,.18,up=1,mirror=True)
    # lance
    k.lathe([(-4.8,.95),(-9.6,.95),(-9.9,1.35),(-10.4,1.35),(-10.7,1.0)],W,at=(0,0,4.2),seg=10,studs=False); k.lathe([(-10.5,.95),(-11.4,1.25),(-17.2,.03)],GL,at=(0,0,4.2),seg=8,smooth=False,studs=False)
    P=[(r*math.cos(a),y,4.2+r*math.sin(a)) for i in range(15) for t in [i/14] for a in [t*4*math.pi] for r in [1.32*(1-t)+.1] for y in [-11.2-5.4*t]]; k.tube(P,[.24-.012*i for i in range(15)],OR,seg=5,studs=False)
    for a in (45,135,225,315): c,s=math.cos(rd(a)),math.sin(rd(a)); k.horn([(c*1.0,-9.8,4.2+s*1.0),(c*2.3,-10.6,4.2+s*2.3),(c*1.7,-12.6,4.2+s*1.7)],.4,C,n=4,seg=5)
    # gem scope
    k.scope(-2.8,1.4,7.0,.62,C,OR,rim=W); k.crystal((0,-.6,7.5),(0,-.4,9.0),.5,OR,seg=4); k.crystal((.35,-.4,7.4),(1.1,-.1,8.3),.3,OR,seg=4,mirror=True)
    k.side([(2.4,2.9),(2.8,5.0),(5.2,4.7),(9.0,6.0),(8.0,4.0),(8.4,1.0),(6.4,1.4),(4.8,2.8)],1.9,W,only=T); k.side([(6.2,5.0),(9.8,6.9),(8.6,4.0),(9.3,.4),(7.2,1.2),(7.9,3.6),(7.7,4.7)],1.1,C,bevel=.12,studs=False)
    k.grip('#8a4a12',w=1.25,style=2,guard=C); k.done('gun',16)

def feathers(k,root,lst,w,x,tilt,mirror=True,**kw):   # fan of pointed feathers: (dy,dz,width,colour)
    for i,(dy,dz,b,col) in enumerate(lst):
        L=math.hypot(dy,dz); u,v=dy/L,dz/L; n=(-v*b,u*b); P=[(n[0]*.6,n[1]*.6),(dy*.62+n[0],dz*.62+n[1]),(dy,dz),(dy*.62-n[0],dz*.62-n[1]),(-n[0]*.6,-n[1]*.6)]
        k.side(P,w,col,x=x+.09*i,y=root[0],z=root[1],tilt=tilt,bevel=0,studs=False,mirror=mirror,**kw)

def blazewing():
    k=new('Blazewing'); C,OR,YE,DK,GO='#ff3d2e','#ff8a1a','#ffd23a','#7a1218','#ffc93a'
    k.side([(-5.0,3.0),(-5.6,4.6),(-3.6,5.7),(1.2,5.5),(3.0,4.6),(2.6,2.8),(-1,2.4),(-3.4,2.4)],2.4,C,only=T)
    k.lathe([(-5.0,1.15),(-8.6,1.0)],C,at=(0,0,4.2),seg=12,studs=False)
    for i in range(3):
        for j in range(6): a=2*math.pi*(j+.5*(i%2))/6; c,s=math.cos(a),math.sin(a); y=-8.2+i*1.15; k.cone((c*.8,y,4.2+s*.8),(c*1.65,y+1.7,4.2+s*1.65),.5,(OR,DK,YE)[i],seg=4)
    # raptor head: hooked beak around the bore
    k.blob((2.9,3.0,3.0),C,e=.6,nu=16,nv=8,at=(0,-9.4,4.8)); k.nostuds((0,-10.9,4.6),1.6)
    k.side([(-10.2,4.7),(-10.2,6.1),(-11.6,6.2),(-13.6,5.2),(-14.5,3.2),(-13.3,3.9),(-12.2,4.5)],1.6,GO,bevel=.28,studs=False); k.side([(-10.0,3.0),(-10.2,3.9),(-12.4,3.6),(-13.2,3.0),(-12,2.5)],1.25,GO,bevel=.22,studs=False)
    k.box((1.2,2.4,1.2),INK,bevel=0,at=(0,-10.6,4.15),studs=False); k.lathe([(-11.6,.42),(-12.0,.3)],'#fff0a0',at=(0,0,4.1),seg=8,studs=False)
    k.eye((1.2,-10.2,5.5),1.15,.66,YE,yaw=62,tilt=-26,mirror=True); k.box((1.5,.6,.42),DK,bevel=.1,at=(1.25,-10.2,6.1),rot=(0,-24,62),studs=False,mirror=True)
    for x,l,cl in ((0,2.8,YE),(.5,2.2,OR),(-.5,2.2,OR)): k.horn([(x,-9.6,6.0),(x*1.6,-9.2,6.4+l*.6),(x*2.4,-7.4,6.2+l)],.55,cl,n=4,seg=5)
    # blazing wings
    feathers(k,(-2.6,4.9),((7.6,2.6,.62,C),(7.0,3.7,.62,OR),(6.0,4.6,.6,C),(4.6,5.1,.56,OR),(3.0,5.0,.5,YE)),.34,1.15,42)
    k.tube([(1.0,-4.2,4.6),(1.9,-3.2,5.3),(3.6,-1.4,7.3),(4.6,.4,8.6)],[.6,.5,.34,.05],DK,seg=6,studs=False,mirror=True)
    k.scope(-2.6,1.0,7.0,.6,GO,'#ff3d2e',rim=DK)
    # tail feathers, talon grip
    k.side([(2.2,3.0),(2.5,5.0),(5.0,4.8),(6.4,4.0),(6.0,2.2),(4.6,2.6)],1.9,C,only=T); feathers(k,(5.2,3.7),((4.4,2.0,.62,OR),(4.9,.4,.66,YE),(4.2,-1.4,.62,OR),(3.0,-2.6,.55,C)),.5,.0,0,mirror=False)
    for y in (-3.6,-2.6): k.horn([(.5,y,2.6),(.6,y-.8,1.4),(.5,y-1.9,1.5)],.32,GO,n=4,seg=5,mirror=True)
    k.grip(DK,w=1.25,style=2,guard=GO); k.done('gun',17)

def wyrmspitter():
    k=new('Wyrmspitter',stud_seg=6); C,DK,GO,BL,FI='#d11f1f','#7d0f1a','#f2b632','#f0d9a0','#ffae2a'
    k.side([(-5.0,2.8),(-5.4,4.4),(-4.0,5.6),(1.4,5.6),(3.2,4.6),(2.8,2.8),(-1,2.3)],2.5,C,only=T); k.side([(-4.8,2.5),(-4.8,3.2),(2.6,3.2),(2.4,2.4),(-1,2.05)],2.1,BL,bevel=.1,studs=False)
    k.limb([(0,-4.6,4.3),(0,-7.0,3.7),(0,-9.4,4.8)],1.35,1.25,C,n=4,seg=12)
    # dragon head
    k.side([(-8.6,4.7),(-8.4,6.8),(-10.2,7.2),(-11.6,6.5),(-13.8,6.2),(-14.6,5.4),(-14.4,4.7),(-11.0,4.7)],2.9,C,bevel=.35,only=('+z',)); k.side([(-8.4,4.2),(-8.6,2.7),(-10.0,2.0),(-13.4,2.2),(-13.8,3.0),(-10.6,3.3)],2.3,DK,bevel=.3,studs=False)
    k.box((2.0,3.4,1.5),INK,bevel=0,at=(0,-9.9,4.1),studs=False); k.ball((0,-11.3,4.05),.72,FI,nu=10,nv=6); k.cone((0,-11.6,4.05),(0,-14.9,4.1),.55,'#fff0a0',mid=(0,-13.0,4.2),seg=6)
    k.eye((1.42,-10.8,6.0),1.2,.66,'#ffe14a',yaw=76,tilt=-22,mirror=True); k.side([(-12.2,6.3),(-9.0,7.5),(-9.0,6.9),(-11.8,5.95)],.7,DK,x=1.3,bevel=.08,studs=False,mirror=True); k.ball((.7,-14.2,6.0),.24,INK,nu=6,nv=4,mirror=True)
    k.teeth((1.15,-14.2,4.9),(1.2,-11.2,4.9),4,1.05,.26,mirror=True); k.teeth((.9,-13.4,2.95),(.95,-10.9,3.15),3,.85,.24,up=1,mirror=True)
    k.horn([(.95,-9.2,6.7),(2.0,-7.6,7.9),(2.0,-5.0,8.0),(1.6,-4.0,9.3)],.55,BL,n=6,seg=6,mirror=True); k.horn([(1.3,-8.9,4.4),(2.4,-7.8,4.4),(2.8,-6.4,5.0)],.42,BL,n=4,seg=5,mirror=True)
    # folded wings
    W=[(-1.8,-.2),(-1.0,2.0),(.6,4.4),(2.0,2.9),(3.2,3.6),(3.7,2.0),(5.0,2.2),(4.9,.6),(2.0,-.6)]
    k.side(W,.32,DK,x=1.35,z=4.6,tilt=30,bevel=.06,only=X,mirror=True); q=lambda a,b:(1.4+b*math.sin(rd(30))+.05,a,4.65+b*math.cos(rd(30)))
    for e in ((.6,4.4),(3.2,3.6),(5.0,2.2)): k.tube([q(-1.4,.1),q((e[0]-1.4)*.5,e[1]*.55),q(e[0],e[1]*1.06)],[.3,.24,.03],GO,seg=5,studs=False,mirror=True)
    k.teeth((0,-3.8,5.5),(0,.9,5.5),4,1.15,.42,col=GO,up=1,lean=(0,.7),jag=(1,1,.9,.8)); k.scope(-1.6,1.5,7.6,.55,GO,'#ffe14a',rim=DK)
    # tail curls into the stock
    P=[(0,2.6,3.8),(0,4.8,4.3),(0,7.0,4.0),(0,8.2,2.6),(0,7.5,1.2),(0,6.0,1.1),(0,5.3,1.9)]; k.tube(P,[1.15,1.05,.92,.78,.62,.45,.3],C,seg=9,only=X); k.side(sc([(0,1),(.9,.2),(.5,-.6),(-.5,-.6),(-.9,.2)],.75,.75,5.2,2.4),.5,GO,bevel=.08,studs=False)
    for p,b in (((3.6,5.0),(4.3,6.1)),((5.4,5.2),(6.3,6.2)),((7.2,4.6),(8.5,5.3)),((8.6,3.2),(9.9,3.3))): k.cone((0,p[0],p[1]-.25),(0,b[0],b[1]),.4,GO,seg=4)
    k.grip(DK,w=1.3,style=2,guard=GO); k.done('gun',18)

def void_gobbler():
    k=new('Void_Gobbler',stud_seg=6); C,DK,MG,LI='#5a2bd6','#1b0d3d','#ff4fe0','#b79bff'
    k.side([(-5.0,2.7),(-5.8,4.2),(-4.6,5.6),(1.2,5.8),(3.2,4.8),(2.8,2.6),(-1,2.3)],2.6,C,only=T,bevel=.3)
    for y,z,r in ((-3.9,4.8,.3),(-2.4,3.4,.22),(-.4,4.9,.26),(1.6,3.6,.3),(.6,3.0,.18)): k.side(star(4,r*1.6,r*.5),2.78,'#fff6c8',y=y,z=z,bevel=0,studs=False)
    k.limb([(0,-5,4.2),(0,-9.4,4.2)],1.1,1.3,DK,n=2,seg=12,studs=False)
    for y,R,t in ((-6.6,2.2,14),(-8.6,2.6,-12)):
        k.ring((0,y,4.2),R,.3,LI,seg=20,ms=5,rot=(t,0,0)); 
        for a in (90,210,330): c,s=math.cos(rd(a)),math.sin(rd(a)); k.crystal((c*.9,y,4.2+s*.9),(c*(R+.9),y,4.2+s*(R+.9)),.34,C,seg=4)
    # lamprey maw: rings of teeth around the vortex
    k.lathe([(-9.0,1.3),(-10.2,2.4),(-11.8,2.75),(-12.5,2.4),(-12.2,1.95),(-10.6,1.0)],C,at=(0,0,4.2),seg=16); k.lathe([(-10.7,1.2),(-10.9,1.15)],INK,at=(0,0,4.2),seg=14,studs=False)
    P=[]
    for i in range(20): t=i/19; a=t*4.4*math.pi; r=1.9*(1-t)+.12; P.append((r*math.cos(a),-12.0+1.0*t,4.2+r*math.sin(a)))
    k.tube(P,[.12+.2*math.sin(math.pi*min(1,.15+i/19)) for i in range(20)],MG,seg=5,studs=False); k.ball((0,-11.2,4.2),.42,'#ffffff',nu=8,nv=6)
    for i in range(12): a=2*math.pi*i/12; c,s=math.cos(a),math.sin(a); L=1.0 if i%2 else .55; k.cone((c*2.2,-12.3,4.2+s*2.2),(c*(2.2-L),-13.2,4.2+s*(2.2-L)),.36,BONE,seg=5)
    for a in (40,140,215,325):                      # tentacles
        c,s=math.cos(rd(a)),math.sin(rd(a)); p=lambda r,y,d=0:(c*r-s*d,y,4.2+s*r+c*d); k.horn([p(2.2,-10.6),p(4.0,-11.6,.4),p(3.4,-13.8,1.0),p(1.9,-15.4,-.2)],.55,DK,n=6,seg=6)
    # the eye scope
    k.lathe([(-1.6,.7),(-.6,1.15),(.8,1.0),(1.8,.5)],DK,at=(0,0,7.3),seg=12,studs=False); k.ball((0,-1.4,7.3),1.12,'#f5efff',nu=14,nv=8); k.eye((0,-2.35,7.3),1.25,1.05,MG,tilt=0); k.box((.9,1.4,1.4),DK,bevel=0,at=(0,.2,6.1),studs=False)
    for a in (50,90,130): c,s=math.cos(rd(a)),math.sin(rd(a)); k.cone((c*.8,-.7,7.3+s*.8),(c*2.0,.3,7.3+s*1.9),.32,C,seg=5)
    k.side([(2.6,2.9),(2.8,5.1),(5.4,4.8),(9.0,6.6),(8.2,4.4),(9.4,3.4),(8.0,2.8),(8.4,.4),(5.4,2.0),(4.6,2.8)],1.8,DK,only=X); k.line([(.92,3.2,4.0),(.95,5.0,3.6),(.95,6.4,4.4),(.92,8.0,4.6)],.2,MG,mirror=True); k.ball((.95,1.7,4.4),.6,MG,nu=10,nv=5,sq=(.6,1,1),mirror=True)
    k.grip(DK,w=1.25,style=2,guard=LI); k.done('gun',19,muz=4.2)

def moonmaw():
    k=new('Moonmaw',stud_seg=6); C,DK,PE,NV='#c9a6ff','#6a4fb8','#fff8d6','#2a2154'
    k.side([(-5.2,2.8),(-5.6,4.8),(-3.6,5.7),(1.4,5.5),(3.2,4.6),(2.8,2.6),(-2,2.3)],2.5,C,only=T)
    for y,z,r in ((-3.9,4.4,.6),(-1.6,3.5,.45),(.6,4.3,.7)): k.lathe([(1.2,r),(1.36,r),(1.36,r*.65),(1.27,r*.6)],DK,at=(0,y,z),axis='x',seg=9,studs=False,mirror=True)
    k.lathe([(-5.2,1.1),(-9.0,.95)],NV,at=(0,0,4.4),seg=10,studs=False); k.ring((0,-6.4,4.4),1.25,.28,PE,seg=14); k.ring((0,-7.6,4.4),1.2,.28,C,seg=14)
    # crescent jaw, open to the front, lined with fangs
    R,r,off,cy,cz=4.1,3.1,-1.75,-11.4,4.4
    o=[(cy+a,cz+b) for a,b in ((lambda q:(-q[0]*-1,q[1]))(p) for p in [(R*math.cos(rd(t)),R*math.sin(rd(t))) for t in range(-128,129,16)]+[(off+r*math.cos(rd(t)),r*math.sin(rd(t))) for t in range(104,-105,-16)])]
    k.side(o,2.2,C,bevel=.3,only=X)
    for t in range(-80,81,20):
        if abs(t)<15: continue
        c,s=math.cos(rd(t)),math.sin(rd(t)); q=(cy+off+(r+.15)*c,cz+(r+.15)*s); L=1.25 if (t//20)%2 else .8
        k.cone((.62,q[0],q[1]),(.5,q[0]-L*c-.2,q[1]-L*s),.32,BONE,seg=5,mirror=True)
    k.ball((0,-14.2,4.4),1.15,PE,nu=14,nv=8); k.eye((1.02,-14.4,4.4),1.0,.85,'#8a5bff',yaw=80,tilt=0,socket=False,mirror=True)
    k.crystal((0,-9.6,4.4),(0,-13.3,4.4),.5,DK,seg=6)
    k.eye((1.12,-8.9,6.6),1.3,.7,'#ffe98a',yaw=90,tilt=-34,mirror=True); 
    for y,z,rr in ((-8.3,3.2,.5),(-9.4,1.9,.36)): k.lathe([(1.0,rr),(1.2,rr),(1.2,rr*.6),(1.12,rr*.55)],DK,at=(0,y,z),axis='x',seg=8,studs=False,mirror=True)
    for a,b in (((-7.7,6.4),(-5.9,8.0)),((-7.4,4.9+.9),(-5.4,6.6)),((-8.4,1.6),(-7.0,.2))): k.cone((0,a[0],a[1]),(0,b[0],b[1]),.5,DK,seg=5)
    k.scope(-2.5,1.5,7.1,.62,NV,PE,rim=DK)
    # bat-wing stock with stars
    k.side([(2.4,2.9),(2.8,5.0),(5.4,5.0),(9.2,7.4),(8.5,5.0),(9.8,4.2),(8.2,3.1),(8.8,.6),(6.4,1.8),(4.4,2.7)],1.7,NV,studs=False); 
    for y,z,q in ((4.2,4.0,.55),(6.3,3.3,.7),(7.6,5.2,.5)): k.side(star(5,q,q*.45),1.95,PE,y=y,z=z,bevel=0,studs=False)
    k.grip(NV,w=1.25,style=2,guard=PE); k.done('gun',20,muz=4.4)

def saucer_snatcher():
    k=new('Saucer_Snatcher',stud_seg=6); C,SI,DK,GL='#6bff8f','#c7d0dc','#1d2b33','#d6ffb0'; RB=('#ff4d5e','#ff9b2f','#ffe14a','#4dff7a','#3fc8ff','#a86bff')
    k.side([(-5.4,3.2),(-5.8,4.4),(-4.0,5.5),(1.6,5.5),(3.4,4.5),(2.6,2.6),(-1,2.4),(-3.6,2.7)],2.5,SI,only=T); k.side([(-5.0,3.0),(-4.6,3.5),(2.6,3.5),(2.4,2.4),(-1,2.2),(-3.4,2.5)],2.72,C,studs=False,bevel=.08)
    for i,cl in enumerate(RB): k.ball((1.27,-4.2+i*1.15,4.35),.36,cl,nu=6,nv=4,sq=(.6,1,1),mirror=True)
    k.lathe([(-5.4,1.0),(-9.0,.9)],DK,at=(0,0,4.4),seg=10,studs=False)
    for i in range(3): k.ring((0,-6.1-i*.8,4.4),1.12,.22,(C,SI,C)[i],seg=12,ms=4)
    # saucer: a disc across the barrel, alien overlord in the dome
    k.lathe([(3.5,1.0),(3.9,2.6),(4.35,3.9),(4.65,3.9),(5.1,2.6),(5.5,1.7)],SI,at=(0,-11.2,0),axis='z',seg=18,only=('+z',)); k.lathe([(4.3,3.96),(4.4,4.08),(4.6,4.08),(4.7,3.96)],C,at=(0,-11.2,0),axis='z',seg=18,studs=False)
    for i in range(10): a=2*math.pi*(i+.5)/10; k.ball((math.cos(a)*3.95,-11.2+math.sin(a)*3.95,4.5),.34,RB[i%6],nu=6,nv=4)
    k.ball((0,-11.2,5.5),1.75,'#a9ffd0',nu=12,nv=6,sq=(1,1,1.05)); k.ring((0,-11.2,5.6),1.75,.2,DK,axis='z',seg=14,ms=4)
    for a in (0,): k.eye((0+.72,-11.2-1.5 if a==0 else -11.2+1.5,6.45),1.0,.95,'#ff2f5e',yaw=20 if a==0 else 160,tilt=-34 if a==0 else 34,mirror=True)
    k.teeth((-.8,-12.9,5.95),(.8,-12.9,5.95),4,.5,.17)
    # tractor beam cone between three abductor claws
    k.lathe([(-13.6,.95),(-14.4,.85)],DK,at=(0,0,4.0),seg=10,studs=False); k.lathe([(-14.3,.5),(-17.4,1.5),(-17.3,1.2),(-16.6,.3)],GL,at=(0,0,4.0),seg=12,studs=False)
    for i,y in enumerate((-15.2,-16.1,-17.0)): k.ring((0,y,4.0),.95+.32*i,.16,C,seg=12,ms=4)
    for a in (90,215,325): c,s=math.cos(rd(a)),math.sin(rd(a)); k.tube([(c*.7,-13.6,4+s*.7),(c*2.3,-14.6,4+s*2.3),(c*2.7,-16.4,4+s*2.7),(c*1.7,-18.2,4+s*1.7)],[.42,.36,.3,.03],DK,seg=5,studs=False)
    k.scope(-2.6,1.4,7.0,.62,DK,C); k.horn([(0,1.8,5.4),(0,2.4,7.4),(0,3.8,8.6)],.2,SI,n=4,seg=5,pw=.3); k.ball((0,3.85,8.75),.5,'#ff4d5e',nu=8,nv=6)
    k.side([(2.8,2.9),(3.0,4.9),(5.6,4.8),(9.4,5.8),(8.8,4.6),(5.8,3.9),(5.8,3.2),(8.8,2.2),(9.0,.9),(5.4,1.9),(4.2,2.6)],1.8,SI,only=T); k.lathe([(6.2,.62),(9.6,.5)],C,at=(0,0,3.45),seg=8,studs=False); k.ball((0,9.6,3.45),.62,GL,nu=8,nv=6)
    k.grip(DK,w=1.25,style=2,guard=C); k.done('gun',21,muz=4.2)

L=[pip_popper,goo_slinger,boomblob,hayloader,clawshot,thornscope,spinecracker,tuskhorn,tidal_bubbler,frostbite_fang,thunderpuff,toxic_stinger,hexwisp,turbo_zapper,magma_muncher,solar_lance,blazewing,wyrmspitter,void_gobbler,moonmaw,saucer_snatcher]
GUNS={'_'.join(w.capitalize() for w in f.__name__.split('_')):f for f in L}
if __name__=='__main__': main(GUNS,__file__)
