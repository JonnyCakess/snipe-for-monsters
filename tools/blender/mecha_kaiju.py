import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z15 import *
k=zsetup('S118_Mecha_Kaiju',pitch=.9)
V,V2,V3,MG,CY,AM,W='#7b2bff','#4c17ad','#2b1d52','#ff2bd6','#19f0ff','#ffb52e','#e6ebee'
# a tower block that got up: windows still lit, an excavator bucket for a jaw, wrecking shears for one arm, broken signs down its back
def tower(at,w,d,h,col,rot=(0,0,0),win=(3,3),seed=1,faces=('f','l','r'),top=True):
    i=len(k.parts); q=random.Random(seed); k.box((w,d,h),col,bevel=.16,at=(0,0,0),only=('+z','+x','-x','+y') if top else None)
    c,r=win
    for f in faces:
        L=w if f=='f' else d
        for a in range(c):
            for b in range(r):
                if q.random()<.22: continue
                x=(a-(c-1)/2)*L*.8/c; z=(b-(r-1)/2)*h*.82/r; g=q.choice((AM,AM,INK,INK,CY)); p=(x,-d/2-.0,z) if f=='f' else ((w/2 if f=='r' else -w/2),x,z); sz=(L*.5/c,.14,h*.5/r) if f=='f' else (.14,L*.5/c,h*.5/r); k.box(sz,g,bevel=0,at=p,studs=False)
    k.group(i,T(*at,*rot))
# hips, belly, chest: three storeys that no longer line up
k.box((4.2,3.4,2.2),IRON2,bevel=.3,at=(0,.7,4.2),studs=False)
tower((.1,.4,5.9),4.9,3.7,2.1,V2,(4,3,4),(4,2),3); tower((-.15,-.2,8.0),6.4,4.2,2.9,V,(9,-4,-3),(5,2),5)
for x,y,z,l in ((-1.7,-1.6,4.6,1.0),(-.6,-1.55,4.6,1.6),(.7,-1.5,4.7,1.2),(1.7,-1.4,4.6,.8)): neon(k,[(x,y,z),(x+.15,y-.15,z-l*.5),(x-.1,y-.35,z-l)],.1,RUST)
# legs: squat, one on a crane foot
for s in (1,-1):
    k.tube([(s*1.6,.7,4.6),(s*2.7,.1,3.2)],[1.15,1.0],TAR,seg=8,studs=False,smooth=False); bolt(k,(s*2.75,.05,3.1),(1,.1,0),.95,1.7,(RUST,DULL)[s>0],TAR)
    i=len(k.parts); k.box((2.3,2.4,2.3),(V,V2)[s<0],bevel=.25,at=(0,0,0),only=('+x','-x','-y','+y')); neon(k,[(-.7,-1.24,.6),(0,-1.24,-.2),(.7,-1.24,.6)],.1,CY); k.group(i,T(s*2.9,.2,1.65,rx=-6))
    k.box((2.9,3.1,.8),IRON2,bevel=.18,at=(s*2.95,-.1,.42),studs=False)
    for u in (-1.0,0,1.0): shard(k,(s*2.95+u,-1.4,.45),(s*2.95+u*1.15,-2.7,.06),.42,.6,W,n=(0,-.4,1))
# tail: chain of drums with an iron hook
Tp=[(0,2.4,4.2),(.5,3.9,3.2),(1.7,5.0,2.5),(3.0,5.2,2.9)]
k.tube(curve(Tp,6),[.6,.55,.5,.45,.4,.35,.3],TAR,seg=6,studs=False)
for p,r,c in zip(Tp[1:],(.95,.8,.62),(V2,RUST,V)): k.box((2*r,1.5*r,2*r),c,bevel=.15,at=p,rot=(20,10,35),only=('+z','+x','-x','+y'))
k.tube([(3.2,5.2,3.0),(4.0,5.0,3.4),(4.5,4.7,4.2),(4.1,4.6,5.1),(3.4,4.7,5.0)],[.35,.36,.34,.26,.02],W,seg=5,studs=False,smooth=False)
# signs down its back: arrow, zigzag, ring segment: neon on dark boards, no letters
def sign(O,at,rot,col,line_,s=1): i=len(k.parts); k.slab([(x*s,z*s) for x,z in O],.34,col,bevel=0,studs=False); neon(k,[(x*s,-.24,z*s) for x,z in line_],.12*s,(MG,CY,AM)[len(k.parts)%3]); neon(k,[(x*s,.24,z*s) for x,z in line_],.12*s,(MG,CY,AM)[len(k.parts)%3]); [neon(k,[(x*s,y,z*s) for x,z in AS],.12*s,k.parts[-1].data.materials[0]['col']) for y in (-.22,.22) if O is AR]; k.group(i,T(*at,*rot))
AR=[(-.6,-.2),(.6,-.2),(.6,1.6),(1.3,1.5),(0,3.2),(-1.3,1.7),(-.6,1.6)]; AL=[(-.8,1.8),(0,2.6),(.8,1.8)]; AS=[(0,.1),(0,2.5)]
ZZ=[(-.8,0),(.5,-.1),(1.1,1.5),(.35,1.5),(1.0,3.0),(-1.0,1.2),(-.2,1.2)]; ZL=[(-.2,.1),(.5,1.25),(-.35,1.3),(.55,2.45)]
CR=[(-.9,-.1),(.9,-.1),(1.2,1.6),(.5,2.3),(.2,1.7),(-.4,2.5),(-1.2,1.5)]; CL=[(-.6,.3),(-.75,1.4),(-.4,1.9)]
sign(AR,(-2.3,1.6,9.2),(-14,-36,-8),TAR,AL,1.55); sign(ZZ,(1.5,1.7,9.2),(-14,16,10),V3,ZL,1.75); sign(CR,(-.4,2.4,8.2),(-52,4,0),TAR,CL,1.35)
exhaust(k,[(-.2,1.7,8.8),(-.2,2.5,10.2),(-.2,2.7,12.2)],.46,RUST,n=3,seg=7)
# left arm (viewer's right): demolition shears
S=Vector((3.8,-.1,8.8)); E_=Vector((6.3,.1,7.4)); H_=Vector((6.9,-1.3,9.4))
i=len(k.parts); k.box((2.5,2.6,2.3),V,bevel=.3,at=(0,0,0)); k.group(i,T(3.7,-.1,8.9,ry=14,rx=6)); piston(k,S,E_,.6,TAR); bolt(k,E_,(1,.2,.4),.72,1.2,RUST,TAR); k.tube([E_,H_],[.7,.85],V2,seg=8,studs=False,smooth=False); piston(k,E_+Vector((-.2,-.8,-.1)),H_+Vector((-.5,-.7,-.2)),.26,DULL,W,seg=5)
i=len(k.parts); bolt(k,(0,0,.3),(1,0,0),.75,1.1,STEEL,RUST)
for q,a in ((1,24),(-1,-20)): k.slab([(q*.55,-.3),(q*1.0,.7),(q*.95,2.0),(q*.1,3.3),(q*.2,2.3),(q*-.15,1.9),(q*.15,1.4),(q*-.2,1.0),(q*-.3,.2)][::q],.5,(W,DULL)[q<0],bevel=0,at=(q*.1,0,.2),rot=(0,0,0),studs=False); k.parts[-1].data.transform(T(ry=a*.75))
k.group(i,Matrix.Translation(H_)@T(rx=16,ry=-6,s=1.45))
# right arm: a girder with a fist of pipes
S=Vector((-3.7,-.2,8.3)); E_=Vector((-5.0,.2,6.2)); H_=Vector((-4.7,-1.9,4.2))
hb.rock(k,(2.6,2.5,2.2),RUST2,(-3.8,-.1,8.7),nu=9,nv=5,seed=4); k.tube([S,E_],[.7,.6],TAR,seg=7,studs=False,smooth=False); bolt(k,E_,(1,0,.3),.75,1.3,DULL,TAR); i=len(k.parts); L=(H_-E_).length; k.box((1.5,1.5,L+.4),V,bevel=.2,at=(0,0,L/2)); k.group(i,Matrix.Translation(E_)@orient(H_-E_,(1,0,0)))
k.box((2.0,1.7,1.3),IRON2,bevel=.25,at=H_,studs=False)
for u,l in ((-.75,1.6),(-.1,2.0),(.6,1.7)): k.tube([H_+Vector((u,-.6,.1)),H_+Vector((u*1.3,-1.5,-.2)),H_+Vector((u*1.35,-1.4,-1.0)),H_+Vector((u*1.2,-.9,-l-.2))],[.33,.32,.28,.03],W,seg=5,studs=False,smooth=False)
# neck and head
k.tube([(0,-1.0,9.2),(0,-2.3,10.0)],[1.35,1.2],TAR,seg=8,studs=False,smooth=False)
n=len(k.parts)
k.box((4.3,3.6,2.1),V,bevel=.35,at=(0,0,.75)); hd=Surf(k.parts[-1]); k.box((3.6,1.5,.9),V2,bevel=.2,at=(0,-1.9,.15),only=('+z',))
k.box((3.6,3.4,1.6),INK,bevel=0,at=(0,-.3,-.9),studs=False)
# good eye, and a rack of site lamps where the other one was
k.box((4.0,.5,1.2),INK,bevel=0,at=(0,-1.7,1.1),studs=False)
O_=[(-2.0,1.7),(-.35,1.05),(-.5,.62),(-1.7,.85)]; k.slab(O_,.3,MG,bevel=0,at=(0,-1.92,0),studs=False); k.slab([(-1.2,1.36),(-.95,1.27),(-1.0,.76),(-1.15,.79)],.2,INK,bevel=0,at=(0,-2.04,0),studs=False)
for x,z,r in ((.65,.95,.34),(1.35,1.2,.44),(1.95,.85,.26)): k.tube([(x,-1.7,z),(x,-2.15,z)],[r*1.35,r*1.35],DULL,seg=8,studs=False,smooth=False); k.tube([(x,-2.1,z),(x,-2.2,z)],[r,r],MG if r>.3 else INK,seg=8,studs=False,smooth=False)
k.slab([(-2.5,1.8),(-2.8,3.0),(-1.5,2.1),(-.2,1.55),(1.4,2.05),(2.5,1.8),(2.3,1.35),(.9,1.55),(-.2,.95)],1.1,V3,bevel=.1,at=(0,-1.75,0),studs=False)
# upper teeth: grille bars broken off
for x,l in ((-1.55,1.35),(-1.0,.7),(-.5,1.0),(.05,.6),(.55,1.1),(1.05,.65),(1.55,1.5)): shard(k,(x,-2.5,-.2),(x*1.03,-2.6,-.3-l),.28,.35,W)
# bucket jaw on two arms
i=len(k.parts); bw=2.35
prof=[(1.0,.55),(1.1,-.5),(.3,-1.35),(-1.2,-1.45),(-2.5,-.9),(-3.0,.1)]; V_=[];F=[]; m=len(prof)
for x in (bw,-bw):
    for d in (0,.28):
        for y,z in prof: r=Vector((y+.9,z-.3)); V_.append((x-(.28 if d else 0)*(1 if x>0 else -1),y+(0 if not d else -r.x*.13),z+(0 if not d else .24)))
side=lambda b:list(range(b,b+m)); R0,R1,L0,L1=side(0),side(m),side(2*m),side(3*m)
for a in range(m-1): F+=[(R0[a],R0[a+1],L0[a+1],L0[a]),(R1[a],L1[a],L1[a+1],R1[a+1])]
F+=[tuple(R0),tuple(L0[::-1]),tuple(R1[::-1]),tuple(L1)]
F+=[(R0[0],L0[0],L1[0],R1[0]),(R0[-1],R1[-1],L1[-1],L0[-1]),(R0[0],R1[0],R1[-1],R0[-1]),(L0[0],L0[-1],L1[-1],L1[0])]
k.mesh(V_,F,AM,studs=True,smooth=False); tone(k,k.parts[-1],RUST,lambda c,nn: c.z<-1.35 or abs(c.x)<.2 and c.y>.9)
for x,l in ((-1.95,1.6),(-1.0,1.15),(0,1.3),(1.0,1.1),(1.95,1.75)): lath(k,(x,-2.75,-.25),(x*1.05,-3.35,.1+l),.62,.42,[DULL,W,W],neck=.5,root=1.1,tip=0)
for a,b in ((-2.36,-2.2),(2.2,2.36)): 
    for j in range(4): panel(k,Matrix.Translation(((a if a<0 else b)*1.005,-1.9+.8*j,-.35))@T(rz=90 if a>0 else -90),[(-.35,-.5),(-.05,-.5),(.35,.45),(.05,.45)],.08,INK,bevel=0,studs=False)
k.group(i,T(0,.2,-1.35,rx=17))
for s in (1,-1): bolt(k,(s*2.45,.95,-.75),(1,0,0),.7,.5,RUST,STEEL); piston(k,(s*2.5,.9,.9),(s*2.55,-1.3,-1.9),.26,DULL,W,seg=5)
# horns: a bent crane jib and a snapped aerial mast
k.tube([(1.5,.5,1.6),(2.4,.7,2.7),(2.5,.2,4.1)],[.42,.34,.03],W,seg=5,studs=False,smooth=False); k.tube([(-1.5,.5,1.6),(-2.6,.7,2.4),(-3.4,.2,3.5),(-3.3,-.4,4.5)],[.45,.4,.3,.03],W,seg=5,studs=False,smooth=False); k.tube([(1.42,.45,1.5),(1.95,.6,2.15)],[.56,.5],RUST,seg=6,studs=False,smooth=False)
k.group(n,T(0,-2.5,10.3,rx=6,ry=-4,rz=6))
cable(k,[(1.0,-1.9,8.8),(1.6,-3.2,8.0),(1.2,-2.6,9.4)],.18,MG,n=6); cable(k,[(-1.2,-2.0,8.6),(-1.8,-3.1,7.6),(-1.4,-2.7,9.3)],.18,TAR,n=6)
k.nostuds((0,-4.6,11.0),1.7); k.glow(MG,CY); zdone(k,spots=([V2,'#9a5cff'],.25,lambda c,src:src==V))
