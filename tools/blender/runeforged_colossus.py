import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_b import *
k=Kit('S136_Runeforged Colossus',pitch=.79,stud_seg=6)
G,SA,SD,DK,CY,CW,MO,INK='#ffc21a','#cfa566','#94713f','#54412c','#19e6e0','#d6fffb','#5d8a34','#140f0c'
A=('+x','-x','-y','+y','+z')
def st(size,col,at,rot=(0,0,0),bev=.14,**kw): kw.setdefault('only',A); k.box(size,col,bevel=bev,at=at,rot=rot,**kw)
# a walking ruin: glowing core, slabs stacked round it with gaps
k.box((2.6,4.6,2.6),CY,bevel=0,at=(0,.9,5.6),studs=False)
st((4.3,2.5,1.5),SA,(0,-.55,7.15),(-4,3,0)); st((4.9,2.6,1.75),SD,(0,-.5,5.3),(-4,-2,0))
st((3.6,2.0,1.35),SA,(0,2.3,6.35),(7,-3,0)); st((3.9,2.1,1.45),SD,(0,2.35,4.75),(5,2,0))
# broken temple gate on its back
for x,h,a in((1.45,2.5,6),(-1.45,1.5,-9)):
    k.tube([(x,1.2,7.4),(x+a*.03,1.25,7.7+h)],[.5,.44],G,seg=8,smooth=False,studs=False); st((1.25,1.25,.4),SD,(x,1.2,7.85),bev=.08,studs=False)
st((2.4,1.35,.62),SA,(1.0,1.3,10.45),(0,10,0)); st((1.2,1.2,.5),SD,(-1.65,1.25,9.45),(8,-16,0))
cone(k,(1.9,1.3,10.6),(2.3,1.3,11.4),.32,SD,seg=4)
# pillar legs. front pair: colossal fists; back pair: shorter columns
k.tube([(2.1,-.8,6.6),(3.5,-1.1,5.2),(3.7,-1.4,2.0)],[.7,.75,.7],CY,seg=6,studs=False,mirror=True)
st((2.3,2.4,2.0),G,(3.35,-.85,6.6),(0,16,0),mirror=True)
st((1.85,1.95,1.6),SA,(3.7,-1.15,4.55),(4,4,0),mirror=True)
st((2.1,2.2,1.35),SD,(3.75,-1.35,2.85),(-3,-3,0),mirror=True)
st((2.6,2.9,1.75),SA,(3.8,-1.75,.95),(0,0,-4),bev=.2,mirror=True)
for dx in(-.82,0,.82): st((.7,1.2,1.1),DK,(3.8+dx,-3.35,.56),(-16,0,-4),bev=0,studs=False,mirror=True)
for dx in(-.82,0,.82): cone(k,(3.8+dx,-3.75,.5),(3.8+dx*1.05,-4.55,.05),.32,G,seg=4,mirror=True)
k.tube([(1.5,2.6,4.6),(1.9,2.9,1.2)],[.6,.55],CY,seg=6,studs=False,mirror=True)
st((1.7,1.9,1.5),SA,(1.95,2.75,3.35),(-8,5,0),mirror=True); st((1.95,2.3,1.35),SD,(2.0,2.8,.9),mirror=True)
# totem mask slung low in front: carved brow, pit eyes, block jaw with square teeth
n=len(k.parts)
st((3.3,1.7,1.25),SA,(0,0,1.35),bev=.16); st((3.0,1.5,1.5),SD,(0,.1,.2),studs=False)
k.slab([(-1.95,.75),(-1.75,1.6),(-.75,1.05),(0,.72),(.75,1.05),(1.75,1.6),(1.95,.75),(.62,.25),(.45,-.55),(-.45,-.55),(-.62,.25)],.6,G,bevel=.1,at=(0,-1.0,0),studs=False)
for s in(1,-1):
    k.blob((1.02,.6,.95),INK,e=.8,nu=14,nv=6,at=(s*.98,-.72,.12),studs=False); k.blob((.62,.4,.56),CY,e=1,nu=12,nv=6,at=(s*.95,-.95,.1),studs=False); k.blob((.28,.24,.28),CW,e=1,nu=8,nv=4,at=(s*.93,-1.12,.1),studs=False)
st((1.0,1.6,1.5),SA,(1.55,.0,-.55),(0,8,0),bev=.12,mirror=True)
k.box((2.5,1.2,1.3),INK,bevel=0,at=(0,-.05,-1.0),studs=False); k.box((1.9,.3,.5),CY,bevel=0,at=(0,-.62,-1.05),studs=False)
for i,(x,h) in enumerate(((-1.0,.62),(-.5,.85),(.02,.5),(.52,.8),(1.02,.6))): st((.42,.5,h),'#efe0b4',(x,-.8,-.5-h/2),(0,(i*37%9)-4,0),bev=0,studs=False)
st((3.1,1.9,.85),SD,(0,-.2,-2.0),(4,0,0),bev=.16)
for i,(x,h) in enumerate(((-1.2,.95),(-.72,.5),(-.24,.72),(.26,.45),(.74,.7),(1.22,1.0))): st((.42,.5,h),'#efe0b4',(x,-.95,-1.65+h/2),(0,(i*53%9)-4,0),bev=0,studs=False)
# rune obelisks for horns
for s in(1,-1):
    lathe(k,[(.55,0),(.42,2.3),(.02,3.0)],DK,seg=4,at=(s*1.15,.2,1.75),rot=(8,s*17,45),smooth=False,studs=False)
warp(k,lambda v: Matrix.Rotation(rad(7),3,'X')@v+Vector((0,-2.75,6.1)),n)
k.tube([(0,-.9,6.2),(0,-2.4,6.1)],[1.0,.95],CY,seg=6,studs=False)
# carved runes
t=tree(k); X=lambda L,cx,cz,s=1,m=1:[[(cx+m*a*s,cz+b*s) for a,b in l] for l in L]
R1=[[(.4,-.5),(-.4,-.5),(-.4,.5),(.4,.5),(.4,-.12),(-.05,-.12),(-.05,.15)]]; R2=[[(0,.6),(.42,0),(0,-.6),(-.42,0),(0,.6)],[(0,.18),(0,-.18)]]; R3=[[(-.4,.5),(0,.1),(.4,.5)],[(-.4,.1),(0,-.3),(.4,.1)],[(-.1,-.6),(.1,-.6)]]; R4=[[(-.4,-.5),(-.4,.35),(.4,.35),(.4,-.5)],[(0,.02),(0,-.55)]]   # invented glyphs, not a real alphabet
RO=[[(0,.8),(0,.25)],[(0,.25),(.2,0),(0,-.25),(-.2,0),(0,.25)],[(0,-.25),(0,-.8)]]
g=dict(r=.085,t=t,seg=4,step=.5,maxjump=.35)
glow(k,X(R1,3.4,6.6,1.1)+X(R2,-3.4,6.6,1.1)+X(R3,3.7,4.55)+X(R4,-3.7,4.55)+X(R4,3.8,2.9,.8)+X(R1,-3.8,2.9,.8)+X(R3,0,7.75,.55),CY,**g)
glow(k,X(R3,-.85,6.6,1.1)+X(R4,-1.15,4.55)+X(R2,2.75,3.3)+X(R1,2.3,6.3),CY,side='+x',**g)
glow(k,X(R3,-.85,6.6,1.1)+X(R4,-1.15,4.55)+X(R2,2.75,3.3)+X(R1,2.3,6.3),CY,side='-x',**g)
glow(k,X(R2,-1.0,6.4)+X(R4,0,6.4)+X(R1,1.0,6.4)+X(R3,0,4.8,1.1),CY,side='+y',**g)
glow(k,X(RO,1.75,9.55,.9)+X(RO,-1.75,9.55,.9),CY,**g)
# moss creeping over the ledges
def moss(at,s,rot=(0,0,0)): k.blob((s,s*.9,.5),MO,e=.8,nu=9,nv=4,at=at,rot=rot,studs=False)
for a,s in(((-3.2,-.6,7.62),2.0),((1.3,-.9,7.95),1.9),((-1.2,2.5,7.05),1.8),((3.9,-1.3,5.42),1.1),((-3.9,-2.2,1.85),1.8),((2.2,2.6,4.12),1.1)): moss(a,s)
for a in((-3.9,-2.0,7.2),(1.75,-1.75,7.6),(-1.6,3.35,6.6)): k.tube([a,(a[0],a[1]-.05 if a[1]<0 else a[1]+.1,a[2]-1.0)],[.26,.03],MO,seg=5,studs=False)
k.nostuds((0,-3.8,6.2),1.5)
done(k)
