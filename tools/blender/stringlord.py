import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z11 import *
k=zsetup('S087_Stringlord',pitch=1.12)
P_,PD,PL,GO,GD,WD,WL,INK,GL,W,ST,RE='#a64dff','#5b1fa8','#cf9dff','#ffc83a','#a06a10','#6b3f22','#a56a38','#160820','#ff3b2a','#fff0d6','#ffe9b0','#d8283c'
rnd=random.Random(2)
# legs: turned wood, knocked at the knees
KN=[(2.0,-1.6,3.1),(-1.7,-.9,3.3)]; FT=[(1.7,-1.0,.6),(-2.5,-2.2,.6)]
for (a,b) in zip(KN,FT):
    s=1 if a[0]>0 else -1; jointed(k,[(s*.75,0,5.6),a,b],[.62,.62,.45],WL,GO,seg=7,nu=7,nv=4); b=Vector(b)
    k.blob((1.4,1.9,.8),WD,e=.7,nu=9,nv=4,at=b+Vector((0,-.35,-.2)),studs=False)
    for u in (-1,0,1): k.cone(tuple(b+Vector((u*.42,-1.0,-.2))),tuple(b+Vector((u*.75,-2.3,-.57))),.24,INK,mid=tuple(b+Vector((u*.6,-1.6,.1))),seg=5)
# spindle body with a worn waist
hb.lathe(k,[(0,4.9),(1.0,5.0),(1.35,5.6),(.8,6.2),(.7,6.6),(1.15,7.1),(1.75,8.2),(1.95,9.2),(1.5,10.0),(0,10.3)],P_,seg=14,sy=.85); tb=Surf(k.parts[-1])
for z,r in ((6.4,.86),(7.35,1.42)): k.tube([(r*cos(rad(a)),r*.85*sin(rad(a)),z) for a in range(0,361,30)],[.2]*13,GO,seg=4,studs=False,smooth=False)
for x,z in ((-.75,8.9),(-.3,8.2),(.35,8.9),(.7,8.1)): p,m=tb.at(x,z); q=p+m*.03; k.tube([q,p+m*.25+Vector((.1,0,-.5)),p+m*.1+Vector((.2,0,-1.0))],[.12,.1,.02],INK,seg=4,studs=False)
# stage curtain for a cloak, moth-eaten hem, gold fringe
N=24
def cl(u,v):
    a=rad(-38+256*u); r=1.75+3.15*v**.85+.34*sin(7*2*pi*u)*(.25+.75*v); return Vector((r*cos(a)*1.08,r*sin(a)*.95+.25,10.0-(8.9+.45*sin(23*u)+.3*sin(51*u))*v))
hb.sheet(k,cl,N,4,.34,P_); 
for i in range(N):
    u=(i+.5)/N; p=cl(u,.985); d=Vector((p.x,p.y-.25,0)).normalized()
    if i%2==0: k.cone(tuple(p+Vector((0,0,.2))),tuple(p+d*.15-Vector((0,0,.95+.4*(i%3)))),.34,GO,seg=4,smooth=False)
# collar: painted theatre pelmet that stands up behind the head
n=len(k.parts)
for i in range(9):
    a=-35+250*i/8; d=Vector((cos(rad(a)),sin(rad(a)),0)); t=Vector((-d.y,d.x,0)); h=(1.7,2.3)[i%2]*(1.0+.45*max(0,d.y)); leaf(k,[d*1.35+Vector((0,.2,9.5)),d*2.35+Vector((0,.2,10.1+.2*h)),d*2.95+Vector((0,.25,9.9+h))],1.65,(RE,GO)[i%2],side=t,nu=1,nv=2,th=.2,studs=False,shape=lambda v:1-.9*max(0,v-.45)/.55)
# head: a carved wooden block, one eye, a jaw that drops on its own string
n=len(k.parts)
hb.lathe(k,[(0,-.9),(1.7,-.85),(2.25,-.55),(2.45,.6),(2.4,1.8),(2.0,2.8),(1.1,3.4),(0,3.6)],P_,seg=18,sy=.92); hd=Surf(k.parts[-1])
E=[(-1.6,.95),(-1.4,.0),(-.75,-.68),(0,-.88),(.75,-.68),(1.4,.0),(1.6,.95),(.8,.8),(0,.66),(-.8,.8)]
decal(k,hd,poly(0,1.05,E,0,1.3,2),INK,lift=.05,rings=2,centre=(0,.8)); decal(k,hd,poly(0,1.05,E,0,1.04,2),GL,lift=.14,bulge=.16,rings=2,centre=(0,.9)); decal(k,hd,poly(0,.95,[(0,.58),(-.17,.0),(0,-.58),(.17,.0)],0,1.0,2),INK,lift=.4,rings=1)
for A in ([(-1.6,2.6),(-1.2,2.2),(-1.35,1.9)],[(1.9,.1),(1.5,.0),(1.7,-.4)],[(.9,3.0),(1.1,2.5),(.8,2.3)]): line(k,hd,A,INK,.07)
for s in (1,-1):                                                # brows: carved scrolls that run on into horns
    p,r=curve([(s*.05,-2.3,1.92,.26),(s*1.0,-2.25,2.3,.36),(s*2.1,-1.5,2.75,.36),(s*3.1,-.9,3.3,.28),(s*3.7,-.9,4.4,.18),(s*3.3,-1.3,5.2,.015)],7); k.tube(p,r,GO,seg=5,studs=False,smooth=False)
k.box((3.2,2.6,1.6),INK,bevel=0,at=(0,-.1,-1.3),studs=False)
for x,l,c,w in ((-1.6,.9,1.0,.46),(-1.02,1.4,-1.25,.5),(-.38,.6,.9,.52),(.3,1.2,1.3,.54),(.98,.55,-.9,.5),(1.58,1.5,-1.3,.46)):    # chipped wooden pegs
    y=-1.9+.28*abs(x); V=[(x-w/2,y,-.6),(x+w/2,y,-.6),(x+w/2,y-.06,-.6-l-c*.5),(x-w/2,y-.06,-.6-l+c*.5)]; V+=[(a,b+.4,q) for a,b,q in V]; k.mesh(V,[(0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],W,studs=False,smooth=False)
j=len(k.parts); hb.lathe(k,[(0,-.95),(1.3,-.9),(1.95,-.35),(2.05,.35),(1.7,.45),(0,.1)],PL,seg=14,sy=.95,studs=False)
for a,l in ((-140,.7),(-120,1.25),(-100,.6),(-78,.9),(-58,1.3),(-40,.7)): d=Vector((cos(rad(a)),sin(rad(a))*.95,0)); k.cone(tuple(d*1.78+Vector((0,0,.2))),tuple(d*1.95+Vector((0,0,.45+l))),.28,W,seg=4,smooth=False)
k.group(j,T(.12,-.15,-2.75,rx=7,ry=-6))
for s in (1,-1): k.box((.34,.5,2.6),GD,bevel=0,at=(s*2.08,-.75,-1.6),rot=(5,s*4,0),studs=False)
HM=T(0,-1.6,12.6,rx=7); k.group(n,HM)
# the control bar grows out of its own skull: it pulls its own strings
top=Vector((0,-.4,18.2)); k.tube([(0,-1.2,15.9),(.1,-.9,17.0),tuple(top)],[.42,.3,.34],WD,seg=7,studs=False)
bars=[((-5.0,-1.8,17.7),(5.0,.6,18.9)),((-3.0,2.6,18.6),(3.2,-3.6,18.0))]
for a,b in bars:
    a,b=Vector(a),Vector(b); d=(b-a).normalized(); i=len(k.parts); L=(b-a).length; k.box((L,.75,.42),WL,bevel=.06); k.group(i,Matrix.Translation((a+b)/2)@Matrix((d,Vector((0,0,1)).cross(d).normalized(),d.cross(Vector((0,0,1)).cross(d).normalized()))).transposed().to_4x4())
    for e in (a,b): k.tube([e-Vector((0,0,.32)),e+Vector((0,0,.32))],[.42,.42],GO,seg=6,studs=False,smooth=False)
A1=[(-1.8,-.2,9.3),(-4.4,-.6,8.7),(-5.7,-2.6,10.9)]; A2=[(1.8,-.2,9.3),(4.5,-.4,8.2),(5.6,-3.0,8.0)]
for P in (A1,A2): jointed(k,P,[.7,.62,.46],WL,GO,seg=7,nu=7,nv=4)
def fingers(h,f,sd,L):
    k.blob((1.5,1.1,1.2),PD,e=.8,nu=9,nv=5,at=h,studs=False); tips=[]
    for u,l in zip((-1,-.35,.35,1),L): b=h+sd*u*.5; q=b+f*l*.55+sd*u*.45+Vector((0,-.1,.35)); t=b+f*l+sd*u*.75-Vector((0,0,.35)); k.tube([b,q,t],[.24,.2,.03],INK,seg=4,studs=False,smooth=False); tips.append(t)
    return tips
t1=fingers(Vector(A1[-1]),Vector((-.25,-.95,-.05)).normalized(),Vector((1,-.2,.1)),(2.3,2.7,2.7,2.2)); t2=fingers(Vector(A2[-1]),Vector((.05,-1,.15)).normalized(),Vector((.8,0,.6)),(2.2,2.7,2.6,2.0))
def st(a,b,r=.05): k.tube([a,b],[r,r],ST,seg=3,studs=False,smooth=False)
for a,b in ((bars[0][0],A1[1]),(bars[0][0],A1[2]),(bars[0][1],A2[1]),(bars[1][1],A2[2]),(bars[1][0],(-1.7,1.9,10.6))): st(Vector(a),Vector(b)+Vector((0,0,.4)))
# its newest toy: a little wooden soldier, half unpicked
c=Vector((-6.0,-4.6,5.6)); i=len(k.parts)
k.tube([(0,0,-.9),(0,0,.45)],[.62,.42],RE,seg=8,studs=False); k.blob((1.15,1.1,1.1),WL,e=.9,nu=9,nv=5,at=(.08,0,1.15),rot=(0,14,0),studs=False); k.tube([(.2,0,1.5),(.38,0,2.35)],[.5,.56],INK,seg=8,studs=False,smooth=False)
for x in (-.2,.3):
    for q in (1,-1): k.tube([(x-.14,-.56,1.2-.14*q),(x+.14,-.56,1.2+.14*q)],[.05,.05],INK,seg=3,studs=False)
jointed(k,[(-.45,0,.2),(-1.0,-.1,.75),(-1.25,-.1,1.5)],[.17,.17,.17],RE,GO,seg=5,nu=4,nv=2); jointed(k,[(.45,0,.2),(1.0,0,-.15),(1.1,-.1,-.9)],[.17,.17,.17],RE,GO,seg=5,nu=4,nv=2); jointed(k,[(.25,0,-.9),(.4,-.2,-1.6),(.35,.1,-2.3)],[.2,.18,.2],PD,GO,seg=5,nu=4,nv=2); k.tube([(-.25,0,-.8),(-.32,0,-1.25)],[.2,.16],PD,seg=5,studs=False)
k.group(i,Matrix.Translation(c)@T(ry=9,rz=12))
st(t1[1],c+Vector((-1.1,-.1,1.6))); st(t1[2],c+Vector((.4,0,2.4))); st(t1[3],c+Vector((1.1,0,.0)))
k.nostuds((0,-4,13.4),2.6); k.glow(GL); zdone(k,spots=([PL,PD],.25))
