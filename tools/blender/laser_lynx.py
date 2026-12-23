import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z15 import *
k=zsetup('S116_Laser_Lynx',pitch=.82)
Y,Y2,BL,HOT,CORE,W='#ffd000','#c98a00','#1a1720','#ff2438','#ffd6d0','#e9eef2'
# a lynx welded from a road digger: tall on hydraulic legs, saw blades for a ruff, one laser for an eye, chainsaw round the jaw
k.box((3.0,5.2,2.0),IRON2,bevel=.35,at=(0,.9,7.0),rot=(-7,0,0),studs=False)
k.box((3.9,2.9,2.9),Y,bevel=.45,at=(0,-.6,7.5),rot=(-10,0,0)); k.box((3.5,2.5,2.5),Y,bevel=.4,at=(0,3.0,6.9),rot=(6,0,0)); body=Surf(k.parts[-2:])
# hazard stripes, painted long ago
for s in (1,-1):
    for i,(y,z) in enumerate(((-1.5,7.35),(-.5,7.45),(.5,7.6))): panel(k,Matrix.Translation((s*1.97,y,z))@T(rz=90*s),[(-.5,-1.0),(-.1,-1.0),(.5,1.0),(.1,1.0)],.1,BL,bevel=0,studs=False)
chips(k,body,(0,3,6.9),[((1,.3,.2),.7),((-1,-.2,.4),.8),((.2,.9,.4),.7),((-.3,.1,1),.7)],RUST)
# engine in the waist, exhausts instead of a tail
for i in range(4): k.box((3.3-.1*i,.24,1.7),(DULL,RUST)[i%2],bevel=0,at=(0,.95+.38*i,7.35),studs=False)
exhaust(k,[(.7,3.8,7.6),(.9,5.0,7.8),(1.0,5.6,8.7),(1.0,5.7,9.7)],.42,DULL); exhaust(k,[(-.6,3.9,7.3),(-.8,5.0,7.3),(-.8,5.6,7.9),(-.9,5.8,8.6)],.36,RUST)
# legs: thigh girder, ram, bucket teeth
def leg(s,y,hip,knee,foot,sc,col,odd):
    H_,K_,F_=Vector((s*hip[0],hip[1],hip[2])),Vector((s*knee[0],knee[1],knee[2])),Vector((s*foot[0],foot[1],foot[2]))
    d=K_-H_; m=orient(d,(1,0,0)); i=len(k.parts); L=d.length; k.box((1.35*sc,1.15*sc,L+.5),col,bevel=.18,at=(0,0,L/2)); k.group(i,Matrix.Translation(H_)@m)
    bolt(k,H_,(1,0,0),.95*sc,1.7*sc,IRON2,DULL); bolt(k,K_,(1,0,0),.68*sc,1.5*sc,BL,RUST); piston(k,K_,F_,.5*sc,IRON2 if odd else Y2)
    a=H_.lerp(K_,.25)+Vector((0,-.9*sc if hip[1]<0 else .9*sc,0)); piston(k,a,K_.lerp(F_,.45)+Vector((0,-.35 if hip[1]<0 else .3,0)),.24*sc,DULL,W,seg=5)
    k.box((1.9*sc,1.7*sc,.8),col,bevel=.2,at=F_+Vector((0,-.25,-.1)))
    for u in (-.62,0,.62): k.tube([F_+Vector((u*sc,-.9*sc,.05)),F_+Vector((u*1.25*sc,-1.7*sc,.12)),F_+Vector((u*1.35*sc,-2.35*sc,.02-F_.z))],[.28,.24,.02],W,seg=4,studs=False,smooth=False)
leg(1,0,(2.0,-1.0,7.5),(2.9,-.2,4.6),(3.0,-1.6,.6),1.05,Y,0); leg(-1,0,(2.0,-1.0,7.5),(3.0,-1.7,4.7),(3.2,-3.0,.6),1.05,Y2,1)
leg(1,0,(1.8,3.0,6.6),(2.5,1.9,4.0),(2.5,3.7,.6),.95,Y2,1); leg(-1,0,(1.8,3.0,6.6),(2.5,2.4,3.9),(2.5,4.4,.6),.95,Y,0)
k.tube([(0,-1.2,7.8),(0,-3.4,8.1)],[1.25,1.1],BL,seg=8,studs=False,smooth=False); cable(k,[(.9,-1.8,6.9),(1.0,-2.9,6.0),(.8,-3.7,7.2)],.17,HOT,n=6); cable(k,[(-.8,-1.8,6.8),(-1.1,-2.9,6.3),(-.9,-3.7,7.2)],.17,DULL,n=6)
n=len(k.parts)
# head: a wedge of plate
k.box((4.2,3.0,2.9),Y,bevel=.5,at=(0,0,.5)); sk=Surf(k.parts[-1])
k.slab([(-1.35,-.5),(-1.15,.55),(-.5,.95),(.5,.95),(1.15,.55),(1.35,-.5)],1.5,Y2,bevel=.12,at=(0,-1.9,-.45),studs=False); k.slab([(-.55,.3),(.55,.3),(.18,-.3),(-.18,-.3)],.4,BL,bevel=0,at=(0,-2.62,.22),studs=False)
# the laser: a turret lens pushed through the face, off to one side; the other eye is a welded slit
k.box((3.9,.5,1.5),BL,bevel=.1,at=(0,-1.35,1.05),studs=False)
for z0,z1,r,c in ((-.3,.75,1.12,IRON2),(.6,.9,.98,STEEL),(.88,.94,.82,BL),(.92,1.02,.66,HOT)): k.tube([(.85,-1.4-z0,1.05),(.85,-1.4-z1,1.05)],[r,r],c,seg=12,studs=False,smooth=False)
k.blob((.8,.35,.8),CORE,e=1,nu=8,nv=4,at=(.85,-2.45,1.05),studs=False); k.box((.16,.3,1.1),BL,bevel=0,at=(.85,-2.55,1.05),studs=False)
k.slab([(-1.8,1.45),(-.45,.95),(-.6,.7),(-1.7,.95)],.3,HOT,bevel=0,at=(0,-1.6,0),studs=False)
k.slab([(-2.3,1.75),(-2.0,2.35),(-.2,1.55),(.7,2.1),(2.2,2.65),(2.35,2.0),(1.0,1.75),(-.1,1.0)],1.0,BL,bevel=.08,at=(0,-1.45,0),studs=False)
# jaw: guide bar with a running chain; every cutter rakes the same way
i=len(k.parts); JP=[(-1.75,.6),(-1.8,-.9),(-1.35,-2.1),(-.5,-2.75),(.5,-2.75),(1.35,-2.1),(1.8,-.9),(1.75,.6)]
k.slab(JP,.55,DULL,bevel=.05,at=(0,0,0),rot=(90,0,0),studs=False); k.slab([(x*.62,z*.62-.2) for x,z in JP],.6,BL,bevel=0,at=(0,0,.05),rot=(90,0,0),studs=False)
k.group(i,Matrix.Identity(4)); 
C_=curve([(x*1.03,z*1.03-.02,.22) for x,z in JP],15)
for j,p in enumerate(C_):
    t=(C_[min(j+1,15)]-C_[max(j-1,0)]).normalized(); l=(.8,1.25,.65)[j%3]; k.box((.42,.42,.34),(BL,IRON2)[j%2],bevel=0,at=p+Vector((0,0,.05)),rot=(0,0,math.degrees(math.atan2(t.y,t.x))),studs=False)
    lath(k,p+Vector((0,0,.12)),p+t*.42+Vector((0,0,.2+l)),.6,.24,W,side=t,neck=.45,root=1.1,tip=.6)
k.group(i,T(0,-.6,-1.25,rx=30)); k.box((3.0,2.2,1.6),BL,bevel=0,at=(0,-.3,-1.0),studs=False)
for x,l in ((-1.1,1.5),(-.5,.8),(.0,1.0),(.55,.75),(1.1,1.7)): shard(k,(x,-2.4,-.8),(x*1.05,-2.55,-.85-l),.26,.3,W)
# ruff of saw blades, ear tips that burn
for s in (1,-1):
    sawblade(k,T(s*2.15,-.35,-.55,rx=0,ry=0,rz=s*28),1.75,12,th=.18,col=(STEEL,DULL)[s<0],hub=RUST); sawblade(k,T(s*2.0,.55,.9,rz=s*32,ry=20),1.45,10,th=.18,col=(DULL,'#9a6a4a')[s<0],hub=IRON2)
    e=[(-.75,0),(.75,0),(.35,1.9),(.1,2.3)] if s>0 else [(-.75,0),(.75,0),(.6,1.0),(.25,.9),(.2,1.6)]
    i=len(k.parts); k.slab(e,.5,Y if s>0 else RUST2,bevel=.1,studs=False); k.slab([(x*.55,z*.7+.15) for x,z in e],.2,BL,bevel=0,at=(0,-.22,0),studs=False)
    tp=(.15,2.1) if s>0 else (.15,1.4); k.tube([(tp[0],0,tp[1]-.3),(tp[0],0,tp[1]+.35)],[.24,.2],IRON2,seg=6,studs=False,smooth=False); k.tube([(tp[0],0,tp[1]+.3),(tp[0]+.05,0,tp[1]+(1.5 if s>0 else .7))],[.12,.09],HOT,seg=5,studs=False); k.group(i,T(s*1.45,.2,1.75,ry=s*16,rz=s*-10))
k.group(n,T(0,-3.9,8.3,rx=8,ry=5,rz=8))
k.nostuds((0,-6,8.6),1.6); k.glow(HOT); zdone(k,spots=([Y2,'#ffe14d'],.25,lambda c,src:src==Y))
