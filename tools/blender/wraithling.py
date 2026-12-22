import sys; sys.path.insert(0,__file__.rsplit("/",1)[0])
from helpers_z12 import *
k=zsetup('S091_Wraithling',pitch=.84)
CT='#54398c'; L,LD,LL,CO,CD,INK,GL,STR,SD,WD,WL,PA='#9b7bd6','#6f4fae','#c3abf0','#3d2a63','#271a42','#120a1e','#ffe23a','#f2c14e','#b8842a','#4a3426','#7a5a3e','#c85a8e'
# a wraith wearing a scarecrow: broken stake for a leg, smoke for a tail
# coat: boxy, torn, buttoned wrong
k.blob((3.2,2.5,4.3),CT,e=.6,ev=.55,nu=18,nv=8,taper=1.22,at=(0,.35,6.3)); bd=k.parts[-1]; B=Surf(bd); C=(0,.35,6.3)
for z in (5.3,6.5): wrap(k,B,(0,.35,z),[(cos(rad(a)),sin(rad(a)),0) for a in range(0,361,24)],CO,r=.2,seg=4,taper=False,smooth=False)
decal(k,B,[(-.35,8.0),(.5,7.9),(.3,6.9),(.55,6.0),(.15,5.2),(.5,4.5),(-.2,4.55),(-.45,5.4),(-.15,6.1),(-.55,7.0)],INK,lift=.07,rings=2)
for z,a in ((7.35,14),(6.6,-10),(5.85,16),(5.1,-12)): k.tube([(-.75,-1.2,z-a*.012),(0,-1.32,z),(.75,-1.2,z+a*.012)],[.07,.1,.07],STR,seg=4,studs=False,smooth=False)
for i,(a,b,l,c) in enumerate((((-1.75,-1.0,4.7),(-.2,-1.15,4.5),2.3,LD),((.1,-1.15,4.5),(1.8,-.95,4.7),1.7,L),((1.85,-.8,4.8),(1.9,1.5,4.8),2.6,LD),((1.6,1.6,4.7),(-.1,1.75,4.6),2.2,L),((.0,1.7,4.7),(-1.75,1.55,4.7),2.9,LD),((-1.9,1.4,4.8),(-1.9,-.9,4.8),1.9,L))): rag(k,a,b,l,c,m=5,rows=2,out=((a[0]+b[0])*.22,(a[1]+b[1]-.7)*.25,0),seed=i+2,jag=.55)
# crossbar and arms: one flung up, one reaching low
gnarl(k,[(-3.0,.6,8.35,.3),(-1,.5,7.95,.36),(1,.5,7.85,.36),(3.2,.6,8.2,.28)],7,WD,seg=6,studs=False)
def arm(P,sl,seed,hd):
    p,r=curve(P,8); k.tube(p,r,CT,seg=9); 
    for i in (2,4,6): t=(p[i+1]-p[i-1]).normalized(); k.tube([p[i]-t*.16,p[i]+t*.16],[r[i]*1.1]*2,CO,seg=9,studs=False,smooth=False)
    t=(p[-1]-p[-2]).normalized(); w=p[-1]; u=t.orthogonal().normalized(); v=t.cross(u)
    for j in range(7): a=2*pi*j/7; c=u*cos(a)+v*sin(a); k.cone(tuple(w-t*.3+c*.3),tuple(w+t*(.55+.25*(j%2))+c*.85),.2,STR if j%3 else SD,seg=4,smooth=False)
    k.tube([w-t*.2,w+t*.9],[.34,.36],WD,seg=6,studs=False,smooth=False); c=w+t*.9; hd=Vector(hd).normalized(); sd=hd.cross(t).normalized() if abs(hd.dot(t))<.95 else u
    if abs(sd.x)<.3: sd=(sd+Vector((.8,0,0))).normalized()
    for j,(a,l) in enumerate(((-1,2.0),(-.35,2.7),(.3,2.8),(.95,2.1))):
        d=(t+sd*a*.75).normalized(); m=c+d*l*.5; k.tube([c-d*.1,m,m+(d*.35+hd*.75)*l*.33,m+(d*.1+hd*1.05)*l*.75],[.22,.2,.17,.012],WD if j%2 else WL,seg=5,studs=False,smooth=False)
    return p
a1=arm([(-1.3,.4,7.9,.95),(-3.2,.3,8.1,.8),(-5.1,-.1,8.8,.66),(-6.0,-.9,10.0,.72)],0,1,(.3,-1,-.25))
a2=arm([(1.3,.4,7.9,.95),(3.1,.2,7.9,.82),(4.6,-.8,6.9,.68),(5.0,-2.4,5.9,.74)],0,2,(-.1,-.6,-1))
rag(k,[tuple(a1[1]-Vector((0,0,.4))),tuple(a1[3]-Vector((0,0,.4))),tuple(a1[5]-Vector((-.3,0,.4)))],None,3.0,L,m=6,rows=2,seed=8,jag=.6); rag(k,[tuple(a2[1]-Vector((0,0,.4))),tuple(a2[3]-Vector((0,0,.4))),tuple(a2[5]-Vector((0,0,.4)))],None,2.8,L,m=6,rows=2,seed=11,jag=.6)
# head: a burlap sack, corners twisted into ears, hanging crooked
n=len(k.parts)
hb.lathe(k,[(.75,-2.8),(1.45,-2.4),(1.95,-1.3),(2.1,.3),(1.95,1.2),(1.75,1.75),(.9,2.05),(0,2.0)],LL,seg=22,sy=.84,mod=lambda a,i:1+.035*sin(rad(a*5+i*60))); hd=k.parts[-1]; H=Surf(hd)
for s,P in ((1,[(1.2,.1,1.5,.75),(1.9,.1,2.1,.45),(2.15,.1,2.4,.26),(2.7,.0,3.0,.5),(3.4,-.3,3.0,.35),(3.7,-.5,2.5,.02)]),(-1,[(-1.2,.1,1.5,.75),(-1.8,.1,2.2,.45),(-2.0,.1,2.6,.26),(-2.3,.2,3.4,.5),(-2.1,.3,4.3,.3),(-1.6,.2,4.8,.02)])):
    p,r=curve(P,9); k.tube(p,r,LL,seg=7,studs=False,smooth=False); i=4 if s>0 else 4; t=(p[i+1]-p[i-1]).normalized(); k.tube([p[i]-t*.2,p[i]+t*.2],[.44,.44],STR,seg=7,studs=False,smooth=False)
# mouth ripped open from ear to chin, held by the last stitches, splinters for teeth
top=[(-1.95,-1.45),(-1.3,-.65),(-.6,-.35),(0,-.55),(.6,-.3),(1.25,-.6),(1.95,-1.2)]; bot=[(1.6,-1.75),(1.1,-2.0),(.6,-1.85),(0,-2.25),(-.6,-1.9),(-1.15,-2.15),(-1.65,-1.8)]
decal(k,H,(top+bot)[::-1],INK,lift=.06,rings=3,centre=(0,-1.2))
for (x,z),(x2,z2),t in (((-1.4,-.8),(-1.2,-1.55),.3),((-.75,-.4),(-.6,-1.6),.35),((.3,-.42),(.2,-1.35),.35),((.95,-.42),(.8,-1.7),.35),((1.5,-.75),(1.35,-1.35),.3),((-.95,-2.1),(-.95,-1.3),.3),((-.15,-2.2),(-.15,-1.15),.35),((.5,-1.95),(.5,-1.2),.3),((1.15,-2.0),(1.15,-1.25),.3)):
    p,m=H.at(x,z); q,u=H.at(x2,z2); a=p-m*.1; b=q+u*t; k.tube([a,a.lerp(b,.6),b],[.2,.14,.01],STR,seg=4,studs=False,smooth=False)
for x,z,x2,z2 in ((-1.7,-.7,-1.5,-2.0),(-.15,-.25,-.4,-2.35),(1.72,-.5,1.45,-2.0)): P=[H.at(x+(x2-x)*i/4,z+(z2-z)*i/4) for i in range(5)]; k.tube([l+m*(.22 if 0<i<4 else .03) for i,(l,m) in enumerate(P)],[.08]*5,CO,seg=4,studs=False,smooth=False)
# eyes: torn holes, one wide, one a slash; seam for a brow
for pts,x,z,s,sl in (([(-.95,.55),(-.3,.6),(.35,.2),(.82,-.35),(.2,-.55),(-.45,-.5),(-.9,-.05)],-.98,.72,1.0,(.2,.85)),([(.95,.75),(.3,.35),(-.55,-.2),(-.75,-.5),(.0,-.5),(.7,-.2)],1.0,.62,.95,(.15,.5))):
    decal(k,H,poly(x,z,pts,s=s*1.3,sub=2),INK,lift=.09); decal(k,H,poly(x,z,pts,s=s*.92,sub=1),GL,lift=.16,bulge=.08); decal(k,H,oval(x+.0,z+(.02 if x<0 else -.04),*sl,7),INK,lift=.3)
for pts in ([(-1.9,1.5),(-1.1,1.55),(-.35,1.05),(-.05,.7)],[(1.95,1.65),(1.2,1.35),(.5,.75),(.1,.35)]):
    P=[H.at(x,z) for x,z in pts]; k.tube([l+m*.16 for l,m in P],[.12,.3,.3,.1],CO,seg=5,studs=False,smooth=False)
patch(k,H,(0,0,0),(-.75,-.35,1.0),[(-.7,-.6),(.7,-.65),(.6,.6),(-.65,.55)],PA,lift=.06); 
for t in (0,.35,.7): p,m=H.out((0,0,0),(.35-.12*t,-.55,1.0-t*.3)); k.tube([p+Vector((-.35,0,.1)),p+m*.12,p+Vector((.35,0,.1))],[.05,.08,.05],CO,seg=4,studs=False,smooth=False)
# noose-free rope collar, straw bursting out
k.tube([(1.0*cos(rad(a)),.85*sin(rad(a)),-2.55) for a in range(0,361,36)],[.22]*11,STR,seg=5,studs=False,smooth=False)
for i in range(11): a=rad(i*360/11+8); k.cone((.8*cos(a),.7*sin(a),-2.6),(2.1*cos(a),1.8*sin(a),-3.1-.5*(i%3)),.26,(STR,SD,STR)[i%3],seg=4,smooth=False)
k.group(n,T(.1,-1.15,10.6,rx=10,ry=-11,rz=-4,s=1.12))
U=2.3; k.group(0,T(0,0,U))
gnarl(k,[(.7,-.1,-.15,.08),(.45,.1,1.4,.42),(.0,.5,3.6,.46),(.1,.6,6.0,.42),(0,.6,8.3,.4)],8,WD,seg=6,studs=False)
for x,z,l in ((.6,1.7,1.1),(.1,3.1,-1.3)): k.cone((x*.6,.3,z),(x*.6+l,.0,z+.65),.2,WD,seg=4,smooth=False)
p=curve([(0,.6,7.0),(0,.6,5.4),(.2,.4,3.6),(.4,.2,2.0),(.5,.0,.9)],14); q=twist(p,[1.35+.02*i+.0022*i*i for i in range(15)],2.0,20); k.tube(q,[.95,1.0,.95,.9,.82,.75,.68,.6,.54,.47,.4,.33,.25,.14,.02],L,seg=8)
q=twist(p,[1.2+.03*i for i in range(15)],1.6,205); k.tube(q,[.7,.74,.7,.66,.6,.55,.5,.44,.4,.33,.28,.22,.15,.08,.02],LL,seg=6,studs=False)
k.nostuds((0,-3.4,12.1),2.3); k.glow(GL); zdone(k,spots=([LL,LD],.3))
