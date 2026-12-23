import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z15 import *
k=zsetup('S115_Synth_Cat',pitch=.79)
A,A2,AMB,RED,MG,IV,IV2='#a8ef00','#5f8f10','#ffb52e','#ff2a4d','#ff2bd6','#f4efdc','#cfc4a2'
# an alley cat rebuilt from a broken synthesizer: keys for teeth and spine, speaker horns for ears, dial eyes, a jack plug tail
Bp=[(0,-2.6,3.7,1.25),(0,-1.0,3.9,1.05),(0,.8,4.1,.85),(0,2.6,4.3,1.0),(0,4.3,4.0,1.15)]
limb(k,Bp,10,TAR,seg=10,studs=False)
for i,(y,z,r) in enumerate(((-.7,3.9,1.18),(.15,4.0,1.06),(1.0,4.1,1.02),(1.85,4.2,1.08))): bolt(k,(0,y,z),(0,1,.1),r,.3,(IRON2,RUST)[i%2])
# mismatched shells: shoulders whole and green, the hip one patched with a rusty plate
k.blob((4.3,3.2,2.8),A,e=.45,nu=18,nv=7,at=(0,-2.7,4.05),rot=(-6,0,0)); sh=Surf(k.parts[-1])
k.blob((4.0,3.4,2.7),A,e=.45,nu=18,nv=7,at=(0,4.0,4.35),rot=(8,0,0)); hp=Surf(k.parts[-1])
chips(k,sh,(0,-2.7,4.0),[((1,-.1,.7),.6),((-1,.5,.3),.7),((-.4,.6,1),.6),((1,.8,-.1),.5)],RUST); chips(k,hp,(0,4,4.3),[((-1,.5,.6),.6),((.2,.9,.5),.8),((.7,.2,1),.6)],GRIME,seed=8)
# spine: a torn off strip of keys, standing up
for i in range(10):
    t=i/9; y=-3.3+8.2*t; z=5.15-.55*sin(pi*t)+.45*t; b=i in (1,3,6,8); l=(1.35,1.7,1.2,1.5)[i%4]*(1.25 if b else 1)
    if i==4: continue
    k.box((.5 if b else .62,.6,l+.6),INK if b else (IV,IV2)[i%3==2],bevel=.05,at=(0,y,z+l/2-.3),rot=(-20-8*(i%3),(-7,5,0)[i%3],0),studs=False)
# speaker haunches: one with a ripped cone
for s in (1,-1):
    i=len(k.parts); hb.lathe(k,[(0,-.5),(1.55,-.5),(1.6,.25),(1.3,.35),(1.1,.2),(.5,-.15),(0,-.15)],TAR,seg=14,studs=False,smooth=False); hb.lathe(k,[(1.25,.22),(1.62,.22),(1.62,.42),(1.3,.46)],(MG,STEEL)[s<0],seg=14,loop=True,studs=False,smooth=False); k.blob((.9,.9,.6),(AMB,DULL)[s<0],e=1,nu=8,nv=4,at=(0,0,-.05),studs=False)
    if s<0:
        for a in (20,150,260): shard(k,(1.1*cos(rad(a)),1.1*sin(rad(a)),.25),(.35*cos(rad(a+15)),.35*sin(rad(a+15)),.55),.32,.08,IRON2,n=(0,0,1))
    k.group(i,Matrix.Translation((s*1.9,4.1,3.7))@orient((s,-.1,.12)))
# legs
def leg(P,cols,foot,yaw,s,claw=STEEL):
    k.tube([P[0],P[1]],[.68,.52],cols[0],seg=8,smooth=False); piston(k,P[1],P[2],.45,cols[1]); bolt(k,P[1],(1,0,0),.55,.9,cols[2],INK)
    k.blob((1.5,1.8,.85),cols[0],e=.55,nu=10,nv=4,at=foot,rot=(0,0,yaw))
    for u in (-.5,0,.5):
        c=Matrix.Translation(foot)@Matrix.Rotation(rad(yaw),4,'Z'); k.tube([c@Vector((u,-.55,.12)),c@Vector((u*1.35,-1.25,.2)),c@Vector((u*1.5,-1.95,-foot[2]+.04))],[.2,.17,.015],claw,seg=4,studs=False,smooth=False)
leg([(-1.7,-2.9,3.9),(-2.7,-1.9,2.5),(-2.8,-3.4,.7)],(A,TAR,RUST),(-2.8,-3.8,.45),-8,-1)
leg([(1.7,-2.9,3.9),(2.7,-3.6,2.9),(3.0,-5.4,1.5)],(A2,IRON2,STEEL),(3.05,-5.9,1.25),10,1)       # stalking forepaw, lifted
leg([(-1.9,4.4,3.6),(-2.6,3.0,2.0),(-2.7,4.9,.7)],(A2,TAR,STEEL),(-2.7,4.5,.45),-6,-1)
leg([(1.9,4.4,3.6),(2.6,3.4,2.0),(2.9,5.6,.8)],(A,TAR,RUST),(2.9,5.2,.45),6,1)
# tail: patch lead with a jack plug for a sting
cable(k,[(0,5.4,4.4),(.3,7.0,4.3),(1.2,8.0,5.4),(.8,7.8,7.0),(-.4,7.2,7.3)],.3,TAR,n=12,seg=6); i=len(k.parts)
for z0,z1,r,c in ((-.3,1.0,.48,A),(.95,1.75,.27,AMB),(1.7,1.85,.3,INK),(1.8,2.3,.27,AMB),(2.25,2.4,.3,INK)): k.tube([(0,0,z0),(0,0,z1)],[r,r],c,seg=7,studs=False,smooth=False)
k.tube([(0,0,2.38),(0,0,2.7),(0,0,3.2)],[.24,.32,.02],AMB,seg=7,studs=False,smooth=False); k.group(i,Matrix.Translation((-.4,7.2,7.3))@orient((-.7,-.7,.1)))
k.tube([(0,-3.4,4.0),(0,-4.8,4.3)],[1.0,.95],INK,seg=8,studs=False)
n=len(k.parts)
# head
k.blob((5.2,3.4,3.1),A,e=.5,ev=.5,nu=20,nv=9,at=(0,0,.35)); hd=Surf(k.parts[-1])
k.blob((2.5,1.7,1.15),A,e=.6,nu=12,nv=5,at=(0,-1.5,-.2),studs=False); k.crystal((0,-2.2,.18),(0,-2.62,-.12),.34,INK,seg=3)
k.blob((4.3,2.9,2.0),INK,e=.6,nu=12,nv=4,at=(0,-.35,-1.3),studs=False)
# upper teeth: piano keys in an arc, some snapped to a point
def arc(t,R1,R2): a=rad(-90+t); return Vector((R1*cos(a),.2+R2*sin(a),0))
for j,(t,l,b) in enumerate(((-78,1.0,0),(-58,1.75,0),(-37,1.25,0),(-17,2.0,0),(3,1.15,0),(23,1.8,0),(43,1.3,0),(63,1.7,0),(82,1.0,0),(-47,1.0,1),(-27,1.0,1),(13,.95,1),(33,1.05,1),(73,.9,1))):
    d=Vector((sin(rad(t)),-cos(rad(t)),0)); p=arc(t,2.15,2.45)+d*(.16 if b else 0); s_=Vector((cos(rad(t)),sin(rad(t)),0)); lath(k,p+Vector((0,0,-.45)),p+d*.12+Vector((0,0,-.6-l)),.74 if not b else .36,.3 if not b else .5,INK if b else (IV,IV2)[j%3==1],side=s_,neck=.6 if l>1.5 else .93,root=1,tip=(-.8,.7)[j%2])
i=len(k.parts); k.blob((4.0,3.4,.8),A2,e=.55,nu=16,nv=4,at=(0,-.7,0)); k.blob((3.3,2.8,.3),INK,e=.6,nu=10,nv=3,at=(0,-.75,.36),studs=False)
for j,(t,l) in enumerate(((-58,1.35),(-30,.7),(30,.65),(58,1.5))):
    p=arc(t,1.7,2.05); p.y-=.25; s_=Vector((cos(rad(t)),sin(rad(t)),0)); lath(k,p+Vector((0,0,.2)),p+Vector((0,-.05,.4+l)),.46,.32,(IV,IV2,IV)[j%3],side=s_,neck=.6,root=1,tip=(.7,-.5)[j%2])
for x in (-1.0,0,1.0): k.box((.4,.3,.3),(RED,AMB,MG,AMB)[int(x*2+3)%4],bevel=0,at=(x,-2.36+.12*abs(x),-.02),rot=(0,0,x*12),studs=False)
k.group(i,T(0,.25,-2.0,rx=29))
# dial eyes: half moons, the needle is the slit
for s in (1,-1):
    O=[(-1.0,-.12),(-.55,-.52),(.1,-.62),(.7,-.42),(1.02,.05),(.95,.42)]; O=[(s*x,z) for x,z in O]; tl=s*14
    decal(k,hd,poly(s*1.28,.82,O,tl,1.4,2),INK,lift=.07); decal(k,hd,poly(s*1.28,.82,O,tl,1.1,2),AMB,lift=.15,bulge=.07)
    decal(k,hd,poly(s*1.28,.82,[(s*x,z) for x,z in ((.42,.1),(.55,-.42),(.8,-.3),(.98,.05),(.9,.34))],tl,1,1),RED,lift=.25); decal(k,hd,poly(s*1.28,.82,[(-.1,-.55),(.1,-.55),(s*.25+.05,.3),(s*.25-.05,.3)],tl,1,2),INK,lift=.33)
    # lid: a bent fader strip
    k.slab([(s*x,z) for x,z in ((-1.25,-.35),(1.35,.32),(1.75,.95),(.9,.62),(-1.1,.12))][::s],.8,(A2,IRON2)[s<0],bevel=.08,at=(s*1.35,-1.4,1.42),rot=(-12,0,s*10),studs=False)
    # cheek ruff: heat sink fins
    for j,(z,l) in enumerate(((.35,1.1),(-.2,1.4),(-.75,1.0))): shard(k,(s*2.1,.1,z),(s*(2.4+l),.5,z-.25+.25*(1-j)),.34,.2,(IRON2,DULL)[j%2],n=(0,-1,0))
# ears: speaker horns, the left one torn open
for s in (1,-1):
    i=len(k.parts); tear=s<0; hb.lathe(k,[(0,-.4),(.45,-.4),(.95,1.0),(1.25,1.9),(1.08,1.9),(.75,1.0),(.3,.1),(0,.1)],A if s>0 else RUST2,seg=10,mod=lambda a,j:1,studs=False,smooth=False); o=k.parts[-1]
    for v in o.data.vertices:
        a=math.degrees(math.atan2(v.co.y,v.co.x)); 
        if v.co.z>1.5: v.co.z+= (.35 if abs(a-90)<50 else -.35 if not tear else (-.75 if int(a/36)%2 else .1))
    tone(k,o,INK,lambda c,m: m.x*c.x+m.y*c.y<0 or c.z<.2 and c.z>0); k.group(i,T(s*1.6,.7,1.55,rx=20,ry=s*26,rz=-s*8,s=.92))
k.group(n,T(.0,-5.2,4.35,rx=6,ry=-6,rz=10))
neon(k,[(-1.75,-3.3,4.9),(-2.02,-2.7,4.4),(-2.02,-1.9,4.4)],.09,MG); neon(k,[(1.75,-3.3,4.9),(2.02,-2.7,4.4),(2.02,-1.9,4.4)],.09,MG)
cable(k,[(-.9,-1.6,3.0),(-1.0,.4,2.2),(-.8,2.8,3.2)],.17,RED,n=5); cable(k,[(.8,-1.6,3.1),(.7,.6,2.6),(.9,2.8,3.4)],.17,MG,n=5)
k.nostuds((0,-7.4,4.6),1.7); k.glow(AMB,RED,MG); zdone(k,spots=([A2,'#c9ff3d'],.25,lambda c,src:src==A))
