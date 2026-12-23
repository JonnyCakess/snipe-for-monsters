import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z18 import *
k=zsetup('S142_Galaxy_Leviathan',pitch=.96)
B,BL,BD,NV,PK,HP,W,EY,MO,MD='#8a2be2','#c79bff','#5a17a8','#1d0f45','#ff5fc4','#ffc2ec','#ffffff','#4dffc8','#f5dfa0','#c79a4c'
# the thing that swims between galaxies and wears one; its lower jaw is a crescent moon
p,r=curve([(0,-3.4,4.0,2.05),(0,-1.2,3.6,2.55),(0,1.4,3.1,2.4),(.2,3.8,2.4,1.8),(.9,5.6,1.8,1.2),(2.5,7.0,2.2,.8),(4.0,7.0,3.7,.5)],18); k.tube(p,r,B,seg=12); bo=k.parts[-1]; S=Surf(bo)
tone(k,bo,NV,lambda c,n:n.z<-.5)
for i,(y,z,w) in enumerate(((-3.0,2.35,1.55),(-1.9,1.6,1.85),(-.8,1.2,1.95),(.4,1.0,1.85),(1.6,.85,1.6))):                             # throat pleats
    for s in (1,-1): L=[S.out((0,y+j*.35,3.4),(s*x,0,-zz)) for j,(x,zz) in enumerate(((.15,1),(.7,1),(1.1,.55),(1.2,.05)))]; k.tube([l+n*.04 for l,n in L],[.08,.24,.2,.04],BL,seg=4,studs=False,smooth=False)
for i,(y,l) in enumerate(((3.2,1.6),(4.4,1.5),(5.5,1.2))):                                                                 # dorsal blades behind the galaxy
    c=min(p,key=lambda q:abs(q.y-y)); a,n=S.out(tuple(c),(0,.1,1)); k.slab([(-.8,-.3),(.7,-.3),(1.3,l*1.1),(.35,l*.7)],.4,NV,bevel=0,at=tuple(a),rot=(0,0,90),studs=False)
    for s in (1,-1): plate(k,S,tuple(c),(s*.9,0,.55),1.7,1.5,BD,down=(0,1,-.15),raise_=.4,th=.25)
# flippers: moon blades that carry it
for s,dy in ((1,-.7),(-1,.7)):
    limb(k,[(s*1.8,-1.6,2.9,1.15),(s*3.6,-2.0+dy*.5,2.7,.85),(s*4.7,-2.6+dy,1.4,.62)],4,B,seg=8)
    for j,(a,l) in enumerate(((-128,3.2),(-104,3.8),(-80,3.5),(-52,2.8))): d=Vector((s*cos(rad(a+38)),sin(rad(a)),0)); d.z=-.28; h=Vector((s*4.7,-2.6+dy,1.35)); lath(k,h-d*.4,(h+d*l).xy.to_3d()+Vector((0,0,.05)),1.5,.6,[BD,B,HP],side=(d.y,-d.x,0),neck=.68,tip=.0)
    limb(k,[(s*1.2,3.7,2.2,.8),(s*2.7,4.2,1.7,.6),(s*3.3,4.9,.8,.4)],3,B,seg=7,studs=False)
    for a in (-10,22,54): d=Vector((s*cos(rad(a)),sin(rad(a)),-.3)); h=Vector((s*3.2,4.8,.85)); lath(k,h-d*.3,h+d*2.1,.9,.4,[BD,B,HP],side=(d.y,-d.x,0),neck=.65,tip=0)
# flukes
n=len(k.parts)
for s in (1,-1): k.slab([(0,-.7),(s*1.0,-.1),(s*2.3,1.0),(s*3.3,2.7),(s*2.0,2.0),(s*1.0,1.6),(0,1.25)][::s],.5,BD,bevel=.0,at=(0,.0,0),rot=(0,0,s*12),studs=True); k.slab([(s*.3,-.2),(s*1.3,.55),(s*2.5,1.75),(s*1.5,1.35),(s*.4,.8)][::s],.68,PK,bevel=0,rot=(0,0,s*12),studs=False)
k.group(n,T(4.15,6.9,3.9,rx=-8,ry=16,rz=24,s=1.25))
# the galaxy: lies tipped on its back so that it shows over the head
G=T(0,1.3,7.6,rx=46,ry=-12)@Matrix.Scale(1.22,4); hb.lathe(k,[(0,-.5),(2.3,-.4),(2.75,-.1),(2.6,.12),(0,.2)],NV,seg=16,studs=True,smooth=False); k.group(len(k.parts)-1,G)
for q in range(4): arm(k,G,.7,3.75 if q%2 else 4.3,(205,190)[q%2],1.25,[W,HP,PK,PK,BL],a=90*q+20,n=8,th=.75,lift=.25)
i=len(k.parts); k.blob((2.0,2.0,1.5),W,e=1,nu=10,nv=4,at=(0,0,.35),studs=False); hb.lathe(k,[(1.02,.15),(1.45,.3),(1.02,.5)],HP,seg=14,loop=True,studs=False,smooth=False)
for a,rr in ((30,2.2),(118,2.6),(200,2.1),(290,2.55),(255,1.7)): twinkle(k,(rr*cos(rad(a)),rr*sin(rad(a)),.42),.5,W,n=(0,0,1),rot=a,th=.4)
k.group(i,G); k.tube([(0,.9,4.6),(0,1.5,7.3)],[1.7,1.4],BD,seg=8,studs=False)
# head
n=len(k.parts)
hb.lathe(k,[(0,-2.2),(1.4,-2.0),(2.35,-1.1),(2.55,.0),(2.1,1.1),(1.1,1.75),(0,1.9)],B,seg=18,sy=1.15); H=Surf(k.parts[-1])
limb(k,[(0,-.9,.3,1.9),(0,-2.6,.35,1.5),(0,-4.0,.2,1.0),(0,-4.9,-.45,.5),(0,-5.05,-1.2,.03)],8,B,seg=12); SN=Surf(k.parts[-1]); tone(k,k.parts[-1],NV,lambda c,n_:n_.z<-.5)
k.blob((4.2,4.4,2.0),INK,e=.8,nu=12,nv=5,at=(0,-1.5,-1.15),studs=False)
# armour comb down the snout, brows that sweep off like comets
for y,z,l in ((-3.9,1.15,.8),(-3.0,1.7,1.1),(-2.0,2.0,1.4)): k.crystal((0,y,z-.4),(0,y+.9,z+l*.75),.48,NV,seg=4,neck=.3)
for s in (1,-1):
    p0,m0=H.out((0,0,0),(s*.8,-1.0,.5)); k.eye(tuple(p0+Vector((0,-.12,.05))),(2.0,1.12),EY,INK,yaw=s*32,tilt=-s*26,pit=12,mirror=False,rim=1.26,nu=10,slit=.14)
    for d,sz in (((1.1,-.42,.12),.62),((1.0,.1,.16),.45)):                                                                        # two small ones behind
        d=(s*d[0],d[1],d[2]); E_=[(s*x*sz,z*sz) for x,z in [(-.95,-.42),(.0,-.6),(.95,.0),(1.1,.6),(.0,.5),(-.6,.05)]][::s]; patch(k,H,(0,0,0),d,poly(0,0,E_,s=1.35),INK,lift=.08,rings=1); patch(k,H,(0,0,0),d,E_,EY,lift=.17); patch(k,H,(0,0,0),d,oval(0,0,.22*sz,.95*sz,6),INK,lift=.26)
    for P_ in ([(s*.45,-2.95,1.2,.15),(s*1.4,-2.7,1.95,.45),(s*2.5,-1.7,2.4,.5),(s*3.5,.4,2.7,.34),(s*4.2,2.0,3.9,.03)],[(s*2.3,.3,.9,.2),(s*3.0,.9,.9,.36),(s*3.9,1.8,1.3,.2),(s*4.4,2.6,2.1,.03)]): limb(k,P_,6,NV,seg=5,studs=False,smooth=False)
    k.blob((.5,.6,.34),INK,e=1,nu=6,nv=3,at=(s*.5,-4.0,1.05),rot=(25,0,s*18),studs=False)
for i,(y,l) in enumerate(((-1.9,.8),(-2.5,1.3),(-3.1,.85),(-3.7,1.2),(-4.25,.8))):
    for s in (1,-1): q,nn=SN.out((0,y,.2),(s*.95,0,-.6)); k.cone(tuple(q-nn*.15),(q.x+s*.12,q.y-.2,q.z-l),.27,W,seg=4,smooth=False)
# crescent jaw
j0=len(k.parts); J=[(-4.0,-4.0,1.7,.03),(-4.25,-3.8,.4,.5),(-3.7,-3.9,-1.1,.95),(-2.2,-4.6,-2.4,1.2),(0,-5.0,-2.9,1.3),(2.2,-4.6,-2.4,1.2),(3.7,-3.9,-1.1,.95),(4.25,-3.8,.4,.5),(4.0,-4.0,1.7,.03)]; pj,rj=curve(J,18); k.tube(pj,rj,MO,seg=10,studs=True,smooth=False); mo=k.parts[-1]; JS=Surf(mo); tone(k,mo,MD,lambda c,n_:n_.z<-.6 or n_.y>.75)
for i,rr in ((6,.42),(8,.6),(11,.5),(13,.4),(9.7,.3)): c=pj[int(i)].lerp(pj[int(i)+1],i%1); crater(k,JS,tuple(c),(.25*(-1)**int(i),-1,-.12 if i!=8 else .2),rr,'#fff1c9',MD,seed=int(i*3),n=7)
for i,l in ((4,.7),(5,1.2),(6,.85),(7,1.45),(8,.8),(9,1.0),(10,.8),(11,1.45),(12,.85),(13,1.2),(14,.7)): c=pj[i]; u=(Vector((0,-4.0,.6))-c); u.y=0; u.normalize(); q,nn=JS.out(tuple(c),u); k.cone(tuple(q-u*.2),tuple(q+u*l+Vector((0,-.15,0))),.3,W,seg=4,smooth=False)
for s in (1,-1): limb(k,[(s*2.0,-.3,-1.0,.95),(s*2.7,-2.0,-1.4,.8),(s*2.9,-3.6,-1.2,.7)],3,BD,seg=7,studs=False)
k.blob((4.4,3.6,1.1),PK,e=.8,nu=10,nv=4,at=(0,-2.4,-1.9),rot=(8,0,0),studs=False)
k.group(n,T(0,-5.0,5.35,rx=4,ry=-4,rz=6,s=.94))
k.nostuds((0,-9,5.2),2.0); k.glow(EY); zdone(k,spots=([BL,BD],.3,lambda c,src:src==B))
