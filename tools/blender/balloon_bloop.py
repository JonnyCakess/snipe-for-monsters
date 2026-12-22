import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z11 import *
k=zsetup('S084_Balloon_Bloop',pitch=1.15)
R_,RD,RL,INK,GL,ST,TP,Y,W,BL='#ff3b3b','#b3141f','#ff8a7a','#22060d','#35f0ff','#c9d3de','#2a2230','#ffd23f','#fff3ea','#3a7bff'
def saus(P,r,col,n=6,seg=11,sag=0,studs=True,glint=True):       # one balloon segment, pinched at both ends
    p=curve(P,n); q=[r*x for x in ([.22]+[(.86,1.0,1.04,1.0,.86)[round(i*4/(n-2))] for i in range(n-1)]+[.22])]; p=[p[0]]+[p[0].lerp(p[1],.62)]+p[2:-2]+[p[-1].lerp(p[-2],.62)]+[p[-1]] if n>3 else p
    k.tube(p,q,col,seg=seg,studs=studs)
    if glint: 
        s=Surf(k.parts[-1]); c=(p[2]+p[3])/2; a=s.out(c,(-.7,-.55,.75)); k.blob((r*.22,r*.22,r*.75),W,e=1,nu=6,nv=3,at=a[0]-a[1]*.02,rot=(math.degrees(math.atan2(0,1)),0,0),studs=False) if abs((p[-1]-p[0]).normalized().z)>.6 else None
    return p
def knot(p,r,col=RD): k.blob((2*r,2*r,1.5*r),col,e=1,nu=7,nv=3,at=p,studs=False)
# trunk: two fat links, over-inflated
saus([(0,-1.0,6.0),(0,.4,6.5),(0,1.9,5.7)],1.75,R_,n=5,seg=12); saus([(0,1.8,5.7),(0,3.2,6.3),(0,4.6,6.0)],1.55,R_,n=5,seg=12); knot((0,1.85,5.7),.62)
# legs: two links each, needles for claws
for x,y,s,kn,ft in ((.75,-.9,1,(2.6,-1.6,4.1),(2.5,-2.6,.75)),(-.75,-.9,-1,(-2.7,-.9,4.0),(-3.0,-.6,.75)),(.7,4.2,1,(2.3,4.9,3.9),(2.2,3.9,.75)),(-.7,4.2,-1,(-2.3,5.2,4.0),(-2.1,5.4,.75))):
    a=Vector((x,y,5.7)); b=Vector(kn); c=Vector(ft); saus([a,(a+b)/2+Vector((s*.45,0,.5)),b],1.02,R_,n=4,seg=8,studs=True); knot(b,.42); saus([b,(b+c)/2+Vector((s*.2,.15,0)),c],.78,R_,n=4,seg=8,glint=False)
    k.blob((1.7,1.8,1.2),RD,e=.9,nu=8,nv=4,at=c-Vector((0,.1,.15)),studs=False)
    for u in (-42,0,42): d=Vector((sin(rad(u)),-cos(rad(u)),0)); q=c-Vector((0,.1,.1)); k.tube([q+d*.6,q+d*1.35+Vector((0,0,.12)),q+d*2.1-Vector((0,0,.5))],[.24,.2,.012],ST,seg=4,studs=False); k.blob((.5,.5,.5),(Y,BL,W)[(u//42)%3],e=1,nu=6,nv=3,at=q+d*.85+Vector((0,0,.12)),studs=False)
# neck
knot((0,-1.05,6.6),.6); saus([(0,-.8,6.5),(0,-1.7,7.7),(0,-1.2,9.2)],1.15,R_,n=5,seg=10); knot((0,-1.2,9.25),.5)
# tail, ends in the open nozzle that whistles
saus([(0,4.6,6.1),(.3,5.9,7.0),(.1,6.2,8.5)],.72,R_,n=4,seg=8); knot((.1,6.2,8.5),.35); saus([(.1,6.2,8.5),(-.2,5.8,9.8),(-1.0,4.8,10.3)],.58,R_,n=4,seg=8); knot((-1.0,4.8,10.3),.32)
k.tube([(-1.0,4.8,10.3),(-1.3,4.4,10.4),(-1.7,3.9,10.5)],[.2,.35,.72],RD,seg=9,studs=False); k.blob((.9,.9,.9),INK,e=1,nu=7,nv=4,at=(-1.62,4.0,10.48),studs=False)
# head
n=len(k.parts)
PS=[(0,-4.1),(.75,-4.1),(.42,-3.65),(.6,-3.3),(1.5,-2.55),(2.35,-1.5),(2.85,-.2),(2.95,.9),(2.65,2.0),(1.9,2.85),(.9,3.25),(0,3.35)]; hb.lathe(k,PS,R_,seg=20,sy=.96); hd=Surf(k.parts[-1])
FACE=1
# it burst, and the hole became a mouth
M_=[(-1.75,-.35),(-1.0,-.62),(-.45,-.3),(.1,-.7),(.75,-.35),(1.25,-.65),(1.85,-.1),(1.7,-1.1),(1.3,-1.9),(.5,-2.2),(-.45,-2.2),(-1.2,-1.85),(-1.65,-1.15)]
decal(k,hd,poly(0,0,M_,sub=1),INK,lift=.05,rings=3,centre=(0,-1.25))
m=len(M_)
for i in range(m):                                              # torn rubber curls away from the hole
    a,b=M_[i],M_[(i+1)%m]; mx,mz=(a[0]+b[0])/2,(a[1]+b[1])/2; p,nr=hd.at(mx,mz); o=Vector((mx,0,mz+1.25)).normalized(); w=math.hypot(a[0]-b[0],a[1]-b[1])*1.25; t=Vector((-o.z,0,o.x)); L=(.75,.5,.9)[i%3]
    leaf(k,[p-nr*.1-o*.05,p+nr*.38+o*L*.35,p+nr*.42+o*L],w,(RL,RD)[i%2],side=t,nu=1,nv=2,th=.12,studs=False,shape=lambda v:1-.93*v)
for x,l,hc in ((-1.35,1.0,Y),(-.62,1.5,BL),(.1,1.1,W),(.8,1.65,Y),(1.45,1.1,BL)): p,nr=hd.at(x,-.5); pin(k,p+nr*.62+Vector((0,0,.3)),p+nr*.42+Vector((-x*.08,0,-l-.25)),.12,hc,hr=.27)
for x,l,hc in ((-1.0,1.0,W),(-.25,1.25,Y),(.45,.9,BL),(1.1,1.2,W)): p,nr=hd.at(x,-2.0); pin(k,p+nr*.55-Vector((0,0,.35)),p+nr*.6+Vector((x*.05,0,l-.1)),.11,hc,hr=.25)
# one eye between strips of tape
E=[(-1.45,.55),(-1.15,-.15),(-.5,-.62),(.35,-.66),(1.1,-.25),(1.45,.4),(.65,.42),(-.1,.3),(-.75,.5)]
decal(k,hd,poly(0,.85,E,0,1.45,2),INK,lift=.05,rings=2); decal(k,hd,poly(0,.85,E,0,1.16,2),GL,lift=.15,bulge=.12,rings=2); decal(k,hd,oval(0,.82,.27,1.2,8),INK,lift=.36)
def tape(L,w,h):
    P=[hd.at(x,z) for x,z in L]; V=[]
    for i,(p,nr) in enumerate(P): t=(P[min(i+1,len(P)-1)][0]-P[max(i-1,0)][0]).normalized(); u=nr.cross(t).normalized()*w/2; q=(.12*(-1)**i)*t*(i in(0,len(P)-1)); V+=[p+nr*h+u+q,p+nr*h-u-q,p-nr*.1-u,p-nr*.1+u]
    m=len(P); F=[(4*i+j,4*i+(j+1)%4,4*i+4+(j+1)%4,4*i+4+j) for i in range(m-1) for j in range(4)]+[(3,2,1,0),(4*m-4,4*m-3,4*m-2,4*m-1)]; k.mesh(V,F,TP,studs=False,smooth=False)
tape([(-2.3,2.15),(-1.4,1.85),(-.5,1.5),(.5,1.2)],.62,.34); tape([(2.35,2.3),(1.5,1.9),(.6,1.5),(-.45,1.2)],.62,.45)
tape([(2.0,-.1),(2.45,.5)],.42,.2); tape([(-2.45,.5),(-2.05,-.15)],.42,.2)
# long ears twisted back like horns
p,nr=hd.out((0,0,0),(-.62,-.5,.95)); k.blob((.95,.3,1.7),W,e=1,nu=8,nv=4,at=p-nr*.06,rot=(-38,-34,-20),studs=False)
for a,e,l,c in ((-90,72,1.7,W),(-20,62,1.9,Y),(200,62,1.9,BL),(20,40,2.1,W),(160,40,2.1,Y),(90,70,1.8,BL),(75,35,1.9,Y),(115,25,1.9,W),(12,8,1.6,BL),(172,5,1.7,W)): p,nr=hd.out((0,0,0),pit(a,e)); pin(k,p+nr*l+Vector((0,.5,0)),p-nr*.7,.14,c,hr=.4)
k.group(n,T(0,0,0,s=1.12))
k.group(n,T(0,-1.9,13.2,rx=9,rz=-4))
# pins stuck in its back; it should have popped long ago
for a,b,c in (((-.9,.4,9.2),(-.2,-1.0,7.9),Y),((-.8,2.9,8.9),(-.2,2.8,7.2),BL),((.9,3.9,8.7),(.2,3.4,7.2),W),((-1.3,4.3,8.4),(-.4,3.9,6.9),Y)): pin(k,a,b,.11,c,hr=.36)
k.nostuds((0,-4.4,12.9),3.4); k.glow(GL); zdone(k,spots=([RL,RD],.25))
