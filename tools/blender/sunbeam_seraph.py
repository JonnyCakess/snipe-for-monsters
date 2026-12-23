import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z16 import *
# burning serpent of the temple sundial: six gilded blade wings, four of them walk; dial face broken off into marble teeth
k=zsetup('S127_Sunbeam_Seraph',pitch=.72)
Y,Y2,Y3,O,V,VD='#fff0a0','#eec04a','#b57a18','#ff8a1f','#b23cff','#2b1238'
S=[(-4.6,6.4,6.4,.05),(-3.6,6.2,5.2,.35),(-1.4,6.0,3.6,.7),(1.4,5.0,3.0,1.0),(1.9,3.2,3.2,1.25),(.2,1.7,3.6,1.45),(-.5,.0,4.0,1.55),(.1,-1.6,4.8,1.45),(.3,-2.4,6.3,1.2),(0,-2.9,7.4,1.1)]
p,r=curve(S,22); o=k.tube(p,r,Y,seg=10); tone(k,o,Y3,lambda c,n:n.z<-.5); bd=Surf(o)
for i in range(3,21,2):                                                               # bronze keel of dial ticks along the back
    t=(p[i+1]-p[i-1]).normalized(); u=Vector((0,.5 if i>16 else 0,1)); u=(u-t*u.dot(t)).normalized(); a=p[i]+u*r[i]*.8; lath(k,a,a+u*(1.3 if i%4==1 else .8)-t*.7,.9,.3,[BRONZE,GOLD],side=tuple(t),neck=.4,tip=0)
for i in (5,8,11,14,17): t=(p[i+1]-p[i-1]).normalized(); k.tube([p[i]-t*.2,p[i],p[i]+t*.2],[r[i]*1.02+.03,r[i]+.17,r[i]*1.02+.03],GOLD2,seg=10,studs=False,smooth=False)
bolt(k,p[1],(-6.0,6.6,8.6),.4,[Y2,Y2,Y],amp=.15) if 0 else k.cone(tuple(p[1]),(-6.0,6.6,8.4),.4,GOLD,seg=4,smooth=False)
# walking wings
def wing(root,knee,tip,w,fan):
    R0,K_,E_=Vector(root),Vector(knee),Vector(tip); s=1 if K_.x>0 else -1
    limb(k,[(*R0,.75),(*(R0.lerp(K_,.55)+Vector((0,0,.35))),.6),(*K_,.5)],4,Y2,seg=7); k.blob((1.1,1.1,1.1),BRONZE,e=.7,nu=7,nv=4,at=K_,studs=False)
    d=(E_-K_); lath(k,K_-d*.05,E_,w,.42,[GOLD2,GOLD,BRONZE],side=(d.z,0,-d.x),neck=.7,tip=-.6*s,root=.6)
    for j,(q,l) in enumerate(fan):                                                    # shorter blades fold behind the big one
        a=R0.lerp(K_,.35+.22*j)+Vector((0,.25,0)); e=a+Vector((s*(.9+.5*j),q,-l)); lath(k,a,e,1.15,.28,[Y,Y2,Y3],side=(0,1,.2) if 0 else (1,.3*s,.2),neck=.65,tip=0)
for s in (1,-1):
    wing((s*1.0,-1.0,4.7),(s*4.2,-2.6,6.6),(s*6.9,-4.6,.0),1.7,((-.2,2.2),(-.5,2.7),(-.8,3.0)))
    wing((s*.7+.3,1.6,4.0),(s*4.6,2.8,5.9),(s*7.4,4.4,.0),1.6,((.3,1.9),(.5,2.4),(.7,2.7)))
    # raised pair: sunrays
    b=Vector((s*1.0,-1.6,6.0)); e=Vector((s*3.6,-.3,8.1)); limb(k,[(*b,.7),(*e,.5)],3,Y2,seg=7)
    for i in range(6): a=rad(4+i*17); l=(3.4,4.4,4.9,4.6,3.8,2.9)[i]; r0=b.lerp(e,1-.13*i); d=Vector((s*cos(a),.28,sin(a))); lath(k,r0,r0+d*l,1.05,.26,[Y3,Y2,Y] if i%2 else [GOLD2,GOLD,Y],side=(-s*sin(a),0,cos(a)),neck=.7,tip=0,root=.5)
# head
n=len(k.parts)
k.blob((3.4,3.4,3.4),VD,e=.8,nu=14,nv=6,at=(0,.7,-.2),studs=False)
def disc(R_,a0,a1,m): return [(R_*cos(rad(a0+(a1-a0)*i/m)),R_*sin(rad(a0+(a1-a0)*i/m))) for i in range(m+1)]
D_=disc(2.75,-28,208,16)+[(-1.9,-.75),(-1.35,-1.95),(-.85,-.8),(-.3,-2.2),(.35,-.95),(.95,-2.5),(1.4,-1.0),(1.95,-1.9)]
k.slab(D_,.8,MARB,bevel=.12,at=(0,-1.2,0),only=('+y',)); 
hb.lathe(k,[(2.45,-.2),(3.1,-.2),(3.1,.25),(2.45,.25)],GOLD,seg=22,a0=-30,a1=210,loop=True,at=(0,-1.45,0),rot=(90,0,0),studs=False,smooth=False)
for i in range(9): a=rad(-12+i*25.5); k.box((.16,.14,.5 if i%2 else .3),BRONZE,bevel=0,at=(2.05*cos(a),-1.62,2.05*sin(a)),rot=(0,90-math.degrees(a),0),studs=False)
# gnomon nose
k.mesh([(-.3,-1.5,2.2),(.3,-1.5,2.2),(-.42,-1.5,-.95),(.42,-1.5,-.95),(0,-3.5,-.75)],[(0,1,4),(1,3,4),(3,2,4),(2,0,4),(0,2,3,1)],GOLD,studs=False,smooth=False)
for s in (1,-1):
    flat(k,[(-.75,-.5),(.25,-.62),(1.15,.05),(1.35,.85),(.2,.42),(-.7,.02)],-1.72,VD,flip=s,at=(s*1.2,.25)); flat(k,[(-.5,-.32),(.2,-.4),(.9,.08),(1.02,.52),(.15,.2),(-.45,-.08)],-1.84,V,flip=s,at=(s*1.2,.25)); flat(k,[(-.1,-.42),(.1,-.42),(.13,.3),(-.05,.24)],-1.94,VD,flip=s,at=(s*1.35,.22))
    k.slab([(s*x,z) for x,z in [(.35,-.1),(1.5,.35),(2.7,1.3),(1.5,1.0),(.35,.4)]][::s],.45,GOLD2,bevel=.08,at=(0,-1.85,.72),studs=False)
for a in [rad(-16+i*21.2) for i in range(11)]:
    q=int(round((math.degrees(a)+16)/21.2)); l=(1.0,1.5,2.0,3.6,1.4,2.2,1.4,3.6,2.0,1.5,1.0)[q]; c,s_=cos(a),sin(a); lath(k,(c*2.9,-1.35,s_*2.9),(c*(3+l),-1.0,s_*(3+l)),.85,.4,[GOLD2,GOLD,Y],side=(-s_,0,c),neck=.35,tip=0,root=.9)
cr=[(-2.4,1.0),(-1.7,.75),(-1.45,.2),(-.8,.1)]; k.tube([(x,-1.62,z+.9) for x,z in cr],[.03,.09,.09,.03],BRONZE,seg=4,studs=False,smooth=False)
# lower jaw: black bronze, throat on fire
i=len(k.parts); k.tube([(0,.6,0),(0,-1.2,-.15),(0,-2.6,.05),(0,-3.4,.6)],[1.35,1.45,.95,.1],BRONZE,seg=8,studs=False,smooth=False)
for x,y,l in ((1.15,-1.3,1.0),(1.0,-2.0,1.5),(.65,-2.75,1.0),(.2,-3.1,.7)):
    for s in (1,-1): k.cone((s*x,y,.35),(s*x*1.08,y-.15,.7+l),.24,WHITE,seg=4,smooth=False)
fire(k,(0,-.5,.75),3.0,1.0,['#c22b10',O,O,'#ffe9a0'],d=(0,-1,.12),wig=.08)
k.group(i,T(0,-.3,-2.5,rx=16))
k.group(n,T(0,-3.3,8.0,rx=4,rz=-8,s=.95))
k.nostuds((0,-5,8),2.5); k.glow(V,O); zdone(k)
