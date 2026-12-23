import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z17 import *
k=zsetup('S133_Oracle_Orb',pitch=.84)
C,CL,CD,ST,SL,SD,DK,INK,EY,EH,RU,TO='#7df9ff','#c9fdff','#2fa8cf','#6a6f86','#8d93a8','#474b61','#2b2d40','#0b0d18','#ff5a1f','#ffc23a','#7df9ff','#f1ead2'
# a crystal ball that is one great eye, held in the teeth of a stone crescent that is its jaw
O=Vector((0,0,9.3)); RR=3.15
k.blob((2*RR,)*3,C,e=1,nu=24,nv=14,at=O); S=Surf(k.parts[-1]); o=k.parts[-1]
tone(k,o,CD,lambda c,n:n.z<-.35 or n.y>.62); tone(k,o,CL,lambda c,n:n.z>.72)
# the eye: iris in cracked rings, slit
D=(0,-1,.02)
patch(k,S,O,D,oval(0,0,4.7,4.0,20),INK,lift=.06,rings=2); patch(k,S,O,D,oval(0,0,3.7,3.45,18),EY,lift=.15,rings=2)
patch(k,S,O,D,[(q*cos(rad(a)),q*.95*sin(rad(a))) for a,q in ((20*i,(1.42 if i%2 else .98)) for i in range(18))],EH,lift=.24,rings=1)
patch(k,S,O,D,[(0,-1.42),(.3,-.55),(.36,0),(.3,.55),(0,1.42),(-.3,.55),(-.36,0),(-.3,-.55)],INK,lift=.34); patch(k,S,O,(-.27,-1,.33),[(-.28,-.1),(.05,-.22),(.3,.12),(-.05,.24)],'#ffffff',lift=.3)
# crescent: thick jaw below, the ends run up into horns
def cres(a): return O+Vector((3.75*cos(rad(a)),.15-.75*sin(rad(-a))*(1 if -180<a<0 else 0),3.75*sin(rad(a))-.25))
A=[-218+i*(256/18) for i in range(19)]; P=[cres(a) for a in A]; Rj=[max(.02,1.3*sin(pi*min(1,max(0,(i/18))))**.62) for i in range(19)]
for q,v in ((0,(-1.0,0,2.9)),(1,(-.95,.1,1.75)),(2,(-.55,.1,.8)),(-1,(1.5,0,2.3)),(-2,(1.1,.1,1.25)),(-3,(.6,.1,.5))): P[q]+=Vector(v)
Rj=[q*(1.07 if i%2 else .95) for i,q in enumerate(Rj)]
jw=k.tube(P,Rj,ST,seg=8,smooth=False); tone(k,jw,SL,lambda c,n:n.z>.45 or (c.x*n.x>0 and abs(n.x)>.8)); tone(k,jw,SD,lambda c,n:n.z<-.5); J=Surf(jw)
for i,j in ((4,0),(6,3),(12,1),(14,4)): rune(k,J,P[i],(P[i]-O)*.35+Vector((0,-3.4,0)),j,.56,RU,r=.095)
rune(k,J,P[9],(0,-1,-.45),5,.66,RU,r=.105)
crackline(k,J,[(2.05,5.0),(1.75,5.6),(2.2,5.95),(1.95,6.6)],INK,r=.1); crackline(k,J,[(-3.55,7.2),(-4.0,7.5),(-3.9,8.0),(-4.6,8.3)],INK,r=.09)
# teeth bite into the ball from below
for i,a in enumerate((-160,-145,-130,-116,-103,-90,-77,-64,-50,-35,-20)):
    l=(1.0,1.6,1.0,1.35,.85,1.15,.85,1.45,1.0,1.7,1.1)[i]; u=Vector((cos(rad(a)),0,sin(rad(a)))); b=O+u*3.15+Vector((0,-1.35-.35*abs(sin(rad(a))),-.12)); hook3(k,b,b-u*l+Vector((0,-.95+.35*(l>1.3),0)),(0,-.38,0),.36 if l>1.3 else .29,TO,n=3,seg=5)
# broken stone lid: two slabs that meet in a V, studs on top, shards behind
n=len(k.parts); V=[]
for s in (1,-1):
    stone(k,(3.9,2.5,1.15),SL if s>0 else ST,(s*1.72,-1.95,2.15),(-14,-s*24,s*15),seed=14+s,cuts=3,cut=.35); q=Surf(k.parts[-1])
    rune(k,q,(s*1.75,-1.95,2.15),(0,-1,-.1),2 if s>0 else 0,.36,RU,r=.075)
    for j,(x,l) in enumerate(((.55,.7),(1.45,1.0),(2.4,.65))): hook3(k,(s*x,-3.05+.12*x,1.25+.42*x),(s*x*1.02,-3.35+.1*x,1.15+.42*x-l),(0,-.12,0),.24,TO,n=2,seg=4)
k.group(n,Matrix.Translation(O))
for a,l,q in ((90,3.2,.72),(62,2.4,.6),(118,2.6,.6),(38,1.6,.5),(142,1.5,.5)): u=Vector((cos(rad(a)),.42,sin(rad(a)))); b=O+u*2.75; n=len(k.parts); gem(k,b,b+u*l+Vector((0,.35,0)),q,[SD,ST,RU],cut='quartz',seg=5,neck=.62)
# back plate: cracked round shield
n=len(k.parts); hb.lathe(k,[(0,0),(2.75,0),(2.95,.3),(2.7,.75),(0,.95)],ST,seg=11,smooth=False); q=Surf(k.parts[-1]); k.group(n,T(0,2.55,9.2,rx=-90)); q=Surf(k.parts[-1]); rune(k,q,(0,2.5,9.2),(0,1,0),2,1.4,RU,r=.17)
# spine of stacked stones down to a three-clawed foot
Q=[(0,.55,5.0,2.3,1.35),(.18,.75,3.85,1.85,1.0),(-.12,.75,2.85,1.6,.95),(.1,.6,1.95,1.5,.8)]
for i,(x,y,z,w,h) in enumerate(Q): stone(k,(w,w*.95,h),(ST,SL,ST,SL)[i],(x,y,z),(0,(-1)**i*7,20*i),seed=70+i,cuts=2,studs=i==0); 
k.tube([(0,.6,5.4),(.1,.75,3.8),(0,.6,1.6)],[.5,.45,.5],RU,seg=6,studs=False,smooth=False)
for a in (-90,28,152):
    d=Vector((cos(rad(a)),sin(rad(a)),0)); c=Vector((0,.5,1.5)); k.tube([c,c+d*1.55+Vector((0,0,.45)),c+d*2.6-Vector((0,0,.75))],[.7,.62,.42],ST,seg=6,smooth=False); hook3(k,c+d*2.35-Vector((0,0,.45)),c+d*3.7-Vector((0,0,1.47)),(0,0,.45),.42,TO,n=3,seg=5)
# clawed hands: one raised like a caster's, one low
def hand(p,d,up,L,s,th):
    d=Vector(d).normalized(); up=Vector(up); up=(up-d*up.dot(d)).normalized(); x=d.cross(up)*s; p=Vector(p); i=len(k.parts); M=Matrix((x,-up,d)).transposed().to_4x4()
    stone(k,(1.75,1.0,1.6),SL,(0,0,.2),seed=80+s,cuts=2,cut=.25,studs=False); h=Surf(k.parts[-1]); rune(k,h,(0,0,.2),(0,1,0),3,.42,RU,r=.08,up=(0,0,1))
    for u,l in ((-.72,.82),(-.24,1.05),(.24,1.0),(.72,.85)): k.tube([(u,0,.8),(u*1.35,.18,1.1+L*.42*l)],[.27,.24],ST,seg=5,studs=False,smooth=False); hook3(k,(u*1.33,.18,1.0+L*.42*l),(u*1.75,-1.35,.95+L*.86*l),(0,.5,.25),.29,TO,n=3,seg=4)
    k.tube([(.8,-.1,0),(1.45,-.2,.55)],[.3,.26],ST,seg=5,studs=False,smooth=False); hook3(k,(1.4,-.2,.45),(1.35,-.95,1.55),(.35,0,0),.25,TO,n=3,seg=4); k.group(i,Matrix.Translation(p)@M)
for s,el,w,h in ((1,(3.6,.3,4.3),(5.0,-2.2,6.2),(.2,-.95,.4)),(-1,(-3.1,.6,3.9),(-4.4,-2.2,4.6),(-.35,-1,.25))):
    stone(k,(1.5,1.5,1.5),SD,(s*1.35,.6,5.0),(0,s*30,0),seed=90+s,cuts=2,studs=False); k.tube([(s*1.4,.6,5.0),el],[.55,.5],ST,seg=6,smooth=False,studs=False); k.tube([el,w],[.55,.42],SL,seg=6,smooth=False,studs=False); stone(k,(1.15,1.15,1.15),SD,el,(20,20,20),seed=95+s,cuts=1,studs=False)
    hand(w,h,(-.5,-.8,-.5) if s>0 else (.55,.1,-1),2.2,s,0)
k.nostuds((0,-3.2,9.3),2.6); k.glow(EY); zdone(k,spots=([CL,SL],.15))
