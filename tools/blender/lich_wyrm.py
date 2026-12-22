import sys; sys.path.insert(0,__file__.rsplit("/",1)[0])
from helpers_z12 import *
k=zsetup('S095_Lich_Wyrm',pitch=.94)
G,GD,GL2,F0,AR,AL,AD,AU,INK,EY,BO,SH,SD,WD='#7cff4f','#2fa03a','#c8ff9a','#f2ffd8','#3a2b52','#5e4a80','#1d1430','#d9a62e','#0c0a14','#ff3fd0','#e9e4c8','#7f6aa8','#4c3a6e','#4a3426'
# necromancer dragon: ghost-green body inside grave armour, soul lantern on a crooked staff
# coiled body and tail
P,Q=curve([(0,1.2,7.2,1.5),(.1,1.9,5.2,1.75),(0,2.2,3.2,1.85),(.6,3.6,1.7,1.5),(2.6,4.6,1.15,1.15),(4.4,3.2,.95,.95),(4.9,.6,.75,.75),(4.0,-1.6,.6,.55),(2.4,-2.5,.7,.36),(1.5,-2.2,1.5,.05)],22)
bd=k.tube(P,Q,G,seg=11); tone(k,bd,GD,lambda c,n:n.z<-.35 and c.z<4)
# coffin-lid plates down the back, each with a gold band
LID=[(-.45,1.1),(.45,1.1),(.95,.45),(.5,-1.5),(-.5,-1.5),(-.95,.45)]
def lid(p,n,down,s,c=AR):
    n=Vector(n).normalized(); d=Vector(down); d=(d-n*d.dot(n)).normalized(); u=n.cross(d); i=len(k.parts); M=Matrix((u,n,-d)).transposed().to_4x4(); M=Matrix.Translation(Vector(p))@M@Matrix.Scale(s,4)
    k.slab(LID,.42,c,bevel=0,studs=False); k.slab([(-.12,.8),(.12,.8),(.12,.35),(.4,.35),(.4,.12),(.12,.12),(.12,-1.0),(-.12,-1.0),(-.12,.12),(-.4,.12),(-.4,.35),(-.12,.35)][::-1] if 0 else [(-.62,.42),(.62,.42),(.55,.18),(-.55,.18)],.56,AU,bevel=0,studs=False); k.group(i,M)
for i,s in ((1,1.15),(4,1.25),(7,1.2),(9,1.05),(11,.95),(13,.8)):
    t=(P[i+1]-P[i-1]).normalized(); b=Vector((0,1,0)) if i<7 else Vector((0,.25,1)); n=(b-t*b.dot(t)).normalized(); lid(P[i]+n*(Q[i]+.02),n+t*-.22,t,s,(AR,AL)[i%2])
# belly scutes glow between dark bands
for i in (2,3,4,5,6):
    p=P[i]; r=Q[i]; k.tube([p+Vector((r*1.02*sin(rad(a)),-r*1.03*cos(rad(a)),.18-.35*cos(rad(a)))) for a in (-68,-35,0,35,68)],[.05,.17,.22,.17,.05],GL2 if i%2 else AR,seg=4,studs=False,smooth=False)
# hind legs
for s in (1,-1):
    p,r=curve([(s*1.0,1.9,3.7,1.25),(s*2.5,.5,3.3,1.05),(s*2.6,1.4,1.7,.6),(s*2.7,.6,.6,.62)],7); k.tube(p,r,G,seg=9); k.crystal(tuple(p[2]+Vector((0,-.6,.3))),tuple(p[2]+Vector((s*.6,-1.8,1.1))),.4,AR,seg=4)
    talons(k,(s*2.7,.2,.5),fanout(s*12,(-45,0,45)),1.9,.36,AD,h=.3); k.tube([p[-2]+Vector((0,0,-.3)),p[-2]+Vector((0,0,.25))],[.74,.74],AU,seg=8,studs=False,smooth=False)
# shoulders, chest armour, arms
SHO=len(k.parts); k.blob((4.4,3.0,3.2),G,e=.75,nu=16,nv=7,at=(0,.7,8.0),rot=(8,0,0)); B=Surf(k.parts[-1]); C=(0,.7,8.0)
for a,e,w,l,c in ((-90,5,2.3,2.0,AR),(-122,12,1.8,1.9,AL),(-58,12,1.8,1.9,AL)): plate(k,B,C,pit(a,e),w,l,c,th=.25,raise_=.35,down=(0,-.1,-1))
p,m=B.out(C,(0,-1,.12)); lamp_=p+m*.35; k.crystal(tuple(lamp_-Vector((0,0,.55))),tuple(lamp_+Vector((0,0,.55))),.36,EY,seg=6,neck=.5)
def claw(h,d,up,L=1.7,n=(-.8,-.27,.27,.8)):
    d=Vector(d).normalized(); up=Vector(up); s=d.cross(up).normalized(); k.blob((1.0,1.0,.9),AR,e=.7,nu=8,nv=5,at=h,studs=False,smooth=False)
    for u in n: b=Vector(h)+s*u*.5; k.tube([b,b+d*L*.55+s*u*.5+up*.35,b+d*L+s*u*.75-up*.35],[.26,.22,.015],AD,seg=5,studs=False,smooth=False)
p1,r1=curve([(-1.8,.6,8.6,.95),(-3.5,.2,8.3,.75),(-4.4,-1.4,8.0,.5),(-4.3,-2.7,8.7,.5)],7); k.tube(p1,r1,G,seg=9)
p2,r2=curve([(1.8,.6,8.6,.95),(3.4,.3,7.7,.75),(3.9,-1.2,6.9,.5),(3.4,-2.9,6.9,.5)],7); k.tube(p2,r2,G,seg=9); claw(p2[-1],(-.25,-1,.1),(0,0,1))
for p in (p1,p2): t=(p[-1]-p[-2]).normalized(); k.tube([p[-2]-t*.1,p[-1]-t*.1],[.64,.72],AU,seg=8,studs=False,smooth=False)
for s in (1,-1):                                             # pauldrons with spikes
    k.blob((2.3,2.4,1.5),AR,e=.7,ev=.8,nu=10,nv=5,at=(s*2.15,.6,9.1),rot=(0,s*28,0),studs=False,smooth=False)
    for x,y,z,L in ((2.4,-.1,9.7,1.6),(2.9,.6,9.4,1.9),(2.2,1.2,9.8,1.5)): k.crystal((s*x,y,z-.2),(s*(x+L*.55),y+(y-.5)*.5,z+L*.8),.36,AU if y==.6 else AL,seg=4,neck=.35)
# staff: dead wood that grips a soul
h=p1[-1]; hx,hy,hz=h; claw(h,(.6,-.8,0),(0,0,1),L=1.25)
k.tube(*curve([(hx+.3,hy+.2,.6,.16),(hx-.1,hy,4.0,.24),(hx,hy-.15,hz,.26),(hx+.2,hy-.2,11.2,.28),(hx-.2,hy-.2,13.0,.32)],7),WD,seg=6,studs=False,smooth=False)
sx,sy,sz=hx-.2,hy-.2,13.9
for a in (0,120,240): d=Vector((cos(rad(a+30)),sin(rad(a+30)),0)); k.tube([Vector((sx,sy,12.6)),Vector((sx,sy,13.2))+d*1.35,Vector((sx,sy,14.7))+d*1.45,Vector((sx,sy,15.9))+d*.35],[.28,.24,.18,.015],WD,seg=5,studs=False,smooth=False)
flame(k,(sx,sy,12.95),3.3,.85,[F0,GL2,G,G],lean=(.15,.7),seg=6); 
rag(k,(hx-.55,hy-.3,11.9),(hx+.75,hy-.2,11.7),2.4,SD,m=3,rows=2,out=(-.3,.6,0),seed=3)
# wings: torn burial cloth on long finger bones
def wing(s,tips,el,seed):
    q=random.Random(seed); R_=Vector((s*1.3,1.7,8.8)); W_=R_+Vector(el); T_=[R_+Vector(t) for t in tips]; k.tube([R_,R_.lerp(W_,.55)+Vector((0,.25,.3)),W_],[.42,.34,.36],AR,seg=6,studs=False,smooth=False); k.crystal(tuple(W_),tuple(W_+Vector((s*.1,-.9,1.4))),.28,AU,seg=4)
    for t in T_[:-1]: m=W_.lerp(t,.5)+Vector((0,.2,.35)); k.tube([W_,m,t],[.24,.18,.02],AL,seg=5,studs=False,smooth=False)
    for i,(a,b) in enumerate(zip(T_,T_[1:])):                # cloth between two fingers, notched and holed
        n=(a-W_).cross(b-W_).normalized()*.07; m=lambda u,v,z=0:W_.lerp(a.lerp(b,u),v)+Vector((0,.2*(1-abs(2*v-1)),.3*(1-abs(2*v-1))))*.8
        E=[W_,m(0,.5),m(0,.94),m(.2,.72),m(.38,.9),m(.52,.62),m(.68,.86),m(.84,.7),m(1,.94 if i<len(T_)-2 else .99),m(1,.5)]; c=m(.5,.45); V=[v+n for v in E+[c]]+[v-n for v in E+[c]]; N=len(E)
        k.mesh(V,[(j,(j+1)%N,N) for j in range(N)]+[(N+1+(j+1)%N,N+1+j,2*N+1) for j in range(N)]+[(j,j+N+1,(j+1)%N+N+1,(j+1)%N) for j in range(N)],(SH,SD)[i%2],smooth=False,studs=False)
wing(1,[(5.9,1.2,6.6),(7.4,1.5,3.4),(6.6,1.6,.2),(4.2,1.4,-2.0),(.2,.3,-1.8)],(3.0,.7,3.6),1); wing(-1,[(-5.0,1.9,7.0),(-7.0,2.4,4.2),(-6.8,2.3,.9),(-4.4,1.8,-1.6),(-.2,.3,-1.8)],(-2.8,1.0,3.8),2)
# neck, head: long mask of armour, no lower jaw, only a beard of fire
k.tube(*curve([(0,.5,9.0,1.35),(0,-.1,10.4,1.0),(0,-.9,11.6,1.05)],4),AR,seg=9,studs=False,smooth=False)
for z,y,r in ((10.5,-.1,1.12),): k.tube([(0,y,z-.14),(0,y-.06,z+.14)],[r+.1,r+.06],AU,seg=9,studs=False,smooth=False)
n=len(k.parts)
k.blob((2.7,2.7,2.5),G,e=.8,nu=14,nv=7,at=(0,.3,.1))
hb.lathe(k,[(0,-1.5),(1.2,-1.35),(1.62,-.5),(1.5,.5),(1.12,1.6),(.95,2.5),(.6,3.1),(0,3.2)],AR,seg=16,sy=.82,rot=(116,0,0),at=(0,-.3,.55),smooth=False,studs=False); hd=Surf(k.parts[-1]); f=Vector((0,-sin(rad(64)),-cos(rad(64))))
decal(k,hd,poly(0,.75,[(-1.2,.42),(-.85,-.3),(-.3,-.62),(.3,-.62),(.85,-.3),(1.2,.42),(.5,.34),(0,.2),(-.5,.34)],sub=2),INK,lift=.1,rings=2); decal(k,hd,poly(0,.73,[(-.98,.3),(-.65,-.22),(-.2,-.46),(.2,-.46),(.65,-.22),(.98,.3),(.42,.26),(0,.14),(-.42,.26)]),EY,lift=.19,bulge=.1); decal(k,hd,oval(0,.6,.2,.62,7),INK,lift=.34)
for s in (1,-1):
    k.tube([(s*.05,-1.75,1.0),(s*.8,-1.6,1.45),(s*1.6,-.7,1.95),(s*2.3,.6,2.3),(s*2.6,1.9,3.2)],[.2,.3,.38,.34,.02],AU,seg=5,studs=False,smooth=False)
    k.tube([(s*.5,.1,.4),(s*1.75,-.1,.1),(s*2.1,.6,-.6),(s*2.2,1.7,-.6)],[.5,.5,.32,.02],AL,seg=5,studs=False,smooth=False)
    patch(k,hd,Vector((s*.3,-.3,.55))+f*2.65,(s*.35,-.7,.6),[(-.08,-.2),(.08,-.2),(.14,.1),(-.02,.26)],G,lift=.05)
    for l,L,x in ((.6,.9,1.05),(1.15,1.5,.98),(1.7,.9,.88),(2.2,1.7,.76),(2.75,1.0,.4)): a=Vector((s*x,-.3,.05))+f*l; k.cone(tuple(a),tuple(a+Vector((s*.12,-.12,-L))),.21,BO,seg=4,smooth=False)
for i,(x,y,z,h_,r) in enumerate(((0,-1.75,-1.0,4.2,.74),(.6,-1.2,-.8,3.1,.6),(-.6,-1.2,-.8,3.4,.6),(0,-.5,-.7,2.7,.6))):
    m=len(k.parts); flame(k,(0,0,0),h_,r,[F0,GL2,G,GD],lean=(.25*(-1)**i,.2),seg=5); k.group(m,T(x,y,z,rx=180+22,ry=0))
k.blob((1.5,2.4,.9),F0,e=.9,nu=8,nv=5,at=(0,-1.1,-.55),rot=(20,0,0),studs=False)
# crown of grave iron
for i in range(9):
    a=rad(-90+(i-4)*36); c=Vector((1.25*cos(a),.2+1.2*sin(a),1.35)); L=(2.6 if i==4 else 1.9 if i%2==0 else 1.2); k.crystal(tuple(c),tuple(c+Vector((cos(a)*L*.28,sin(a)*L*.28+.15,L))),.3,AU,seg=4,neck=.45,flare=1.25)
k.tube([(1.3*cos(rad(a)),.2+1.25*sin(rad(a)),1.45) for a in range(0,361,36)],[.24]*11,AU,seg=4,studs=False,smooth=False)
k.group(n,T(0,-1.3,12.4,rx=6,ry=-3,s=1.12))
k.nostuds((0,-3.5,12.3),2.4); k.glow(EY,GL2,F0); zdone(k,spots=([GL2,GD],.35))
