import sys,math; sys.path.insert(0,__file__.rsplit('/',1)[0])
from legokit import Kit
k=Kit('S008_Clovergeist',pitch=.62)
B,D,W,INK,GL,BONE,CL='#2f9e5f','#125238','#1d7a4c','#07130e','#d4ff3a','#e8dfb8','#4fae35'
def cone(a,b,r,col,mid=None,seg=7,**kw):
    pts=[a]+([mid] if mid else [])+[b]; rad=[r]+([r*.62] if mid else [])+[.015]
    k.tube(pts,rad,col,seg=seg,studs=False,**kw)
# hunched torso, head pushed forward
k.blob((4.1,2.9,3.0),B,e=.45,ev=.5,nu=26,nv=12,taper=1.18,at=(0,.35,3.3))
k.blob((4.15,2.95,3.0),D,e=.45,ev=.5,nu=26,nv=3,taper=1.18,z0=-.55,z1=-.12,grow=.05,at=(0,.35,3.3))
k.blob((3.7,3.0,2.5),B,e=.42,ev=.45,nu=26,nv=12,at=(0,-.55,5.45))
# heavy angry brow + sunken glowing slit eyes
k.box((1.75,.75,.55),D,bevel=.14,at=(.92,-2.0,6.12),rot=(0,-24,0),mirror=True,only=('+z','-y'))
k.blob((1.35,.4,.95),INK,e=.9,nu=16,nv=8,at=(.88,-1.98,5.6),rot=(0,-20,0),studs=False,mirror=True)
k.blob((1.0,.24,.5),GL,e=.95,nu=14,nv=8,at=(.86,-2.13,5.55),rot=(0,-22,0),studs=False,mirror=True)
k.blob((.15,.12,.46),INK,e=1,nu=8,nv=6,at=(.8,-2.24,5.55),rot=(0,-10,0),studs=False,mirror=True)
# gaping maw, glowing throat, jutting jaw, jagged teeth
k.blob((3.0,.6,1.25),INK,e=.6,nu=22,nv=8,at=(0,-1.95,4.5),studs=False)
k.blob((1.5,.25,.42),'#6f9c12',e=.8,nu=14,nv=6,at=(0,-2.2,4.42),studs=False)
k.box((3.35,1.35,.62),D,bevel=.16,at=(0,-1.85,3.78),only=('-y','+x','-x'))
for i,(x,l) in enumerate(((-1.2,.62),(-.74,.8),(-.27,.5),(.2,.7),(.68,.55),(1.16,.78))): cone((x,-2.22,5.06),(x+.04,-2.4,5.06-l),.23,BONE)
for x,l in ((-1.3,.85),(-.86,.42),(-.4,.6),(.08,.4),(.52,.62),(.95,.45),(1.32,.9)): cone((x,-2.3,4.02),(x,-2.46,4.02+l),.21,BONE)
# horns
k.tube([(1.35,-.4,6.35),(2.05,-.35,6.95),(2.25,-.5,7.75),(1.85,-.8,8.55)],[.46,.36,.22,.02],BONE,seg=9,studs=False,mirror=True)
k.tube([(1.3,-.4,6.3),(1.55,-.38,6.52)],[.62,.56],D,seg=10,studs=False,mirror=True)
# withered clover with an eye in it
def heart(s):
    P=[]
    for i in range(24):
        t=2*math.pi*i/24; x=16*math.sin(t)**3; z=13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t)
        zz=(z+17)/17*s*.62; P.append((max(-zz*.93,min(zz*.93,x/17*s*.95)),zz+.06))
    return P
k.tube([(0,-.2,6.5),(.15,-.1,7.0),(0,-.25,7.5)],[.24,.16,.16],D,seg=8,studs=False)
for a,s in ((40,1.0),(135,.88),(222,1.02),(318,.8)): k.slab(heart(s),.42,CL,at=(0,-.35,8.0),rot=(0,a,0),only=('-y','+y'),bevel=.12)
k.blob((.72,.75,.5),INK,e=1,nu=12,nv=8,at=(0,-.35,8.0),studs=False)
k.blob((.54,.2,.32),GL,e=1,nu=12,nv=6,at=(0,-.7,8.0),studs=False); k.blob((.1,.1,.3),INK,e=1,nu=8,nv=5,at=(0,-.79,8.0),studs=False)
# long arms, big claws
k.tube([(1.75,.2,4.35),(2.85,.15,4.0),(3.25,-.35,2.95),(3.1,-1.15,2.15)],[.72,.6,.48,.52],B,seg=12,mirror=True)
k.tube([(3.2,-.62,2.68),(3.14,-.95,2.35)],[.62,.66],D,seg=12,studs=False,mirror=True)
k.blob((1.25,1.15,.95),B,e=.5,nu=14,nv=8,at=(3.08,-1.5,1.85),mirror=True)
for dx,dz in ((-.45,-.05),(0,.08),(.45,-.05)): cone((3.08+dx,-1.95,1.8+dz),(3.0+dx*1.25,-2.75,.85+dz),.2,BONE,mid=(3.08+dx*1.2,-2.55,1.55+dz),mirror=True)
# torn wings with ribs
w=[(0,.3),(.9,1.7),(2.9,2.7),(2.45,1.75),(2.85,1.0),(2.05,.95),(2.05,.05),(1.35,.35),(1.0,-.55),(.3,-.5)]
k.slab(w,.3,W,bevel=.07,at=(1.35,1.45,3.9),rot=(0,0,22),mirror=True,only=('-y','+y'))
for e in ((2.9,2.7),(2.85,1.0),(2.05,.05)):
    c,s=math.cos(math.radians(22)),math.sin(math.radians(22)); q=lambda x,z:(1.35+x*c,1.45+x*s,3.9+z)
    k.tube([q(.1,.2),q(e[0]*.55,e[1]*.6+.12),q(e[0]*1.06,e[1]*1.06)],[.2,.15,.02],D,seg=7,studs=False,mirror=True)
# ragged ghost tail
k.tube([(0,.35,2.75),(0,.45,1.95),(.1,.8,1.2),(.35,1.5,.62),(.6,2.3,.62),(.45,2.95,1.15),(.2,2.9,1.6)],[1.75,1.3,.95,.68,.44,.24,.02],B,seg=16)
for i in range(11):
    a=2*math.pi*(i+.3)/11; x,y=math.cos(a),math.sin(a); l=.75+.45*((i*7)%3)/2
    cone((x*1.62,.4+y*1.12,2.5),(x*1.72,.4+y*1.22,2.0-l),.5,D,seg=6)
# thorns down the back, glowing cracks on the chest
for y,z,l in ((1.1,6.3,.8),(1.75,5.3,1.0),(2.05,4.2,1.0),(1.95,3.1,.8)): cone((0,y-.35,z-.1),(0,y+l*.8,z+l*.55),.34,BONE)
for P in ([(1.45,-1.12,3.35),(1.75,-1.12,2.95),(1.5,-1.1,2.65),(1.72,-1.02,2.25)],[(-1.7,-1.12,3.3),(-1.35,-1.12,3.0),(-1.62,-1.1,2.6)]): k.tube(P,[.03,.09,.09,.03][:len(P)] if len(P)==4 else [.03,.09,.03],GL,seg=6,studs=False)
k.nostuds((0,-2.1,4.4),1.0); [k.nostuds((x,-2.0,5.55),.7) for x in(-.88,.88)]
k.studs()
R=__file__.rsplit('/tools/',1)[0]
k.finish(R+'/models/monsters',light=.7); k.shots(R+'/research/renders/blender/S008_Clovergeist.png',views=((-28,8),(0,4),(148,12)),res=480,samples=24)
