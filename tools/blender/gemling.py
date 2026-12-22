import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z10 import *
# star-nosed cave mole; stone: aquamarine and amber beryl, cut in flat-topped hexagon columns
k=zsetup('S073_Gemling',pitch=.68)
B,D,DD,ROCK,INK,GL,HOT,HD,W='#9fe8ff','#4aa6d0','#22547a','#2b3a58','#0b1626','#fbffd8','#ffac1f','#b8560e','#e6fbff'
P,Q=curve([(0,4.3,1.7,.6),(0,3.2,2.2,1.6),(0,1.3,2.9,2.15),(0,-.5,3.1,2.2),(0,-1.9,3.1,1.7)],9); k.tube(P,Q,B,seg=14); body=Surf(k.parts[-1])
# slate armour down the back with beryl columns like broken organ pipes
for a,y,l,r in ((90,-.6,2.5,.55),(62,-.3,1.7,.5),(118,-.2,2.0,.46),(76,.8,2.2,.52),(108,1.0,1.6,.55),(48,.9,1.1,.42),(132,1.1,1.3,.42),(88,2.2,1.5,.5),(66,2.3,.9,.4),(114,2.5,1.1,.42)):
    p,n=body.out((0,y,2.6),(cos(rad(a)),0,sin(rad(a)))); gem(k,p-n*.4,p+n*l+Vector((0,l*.55,l*.1)),r,[DD,D,W],cut='beryl')
# digging arms, planted wide: spade hands with five flat chisel claws
for x,yaw in ((1,0),):
    limb(k,[(1.3,-.7,3.3,1.15),(2.9,-.5,3.2,1.1),(3.6,-1.3,2.1,.85),(3.5,-2.0,1.3,.9)],6,B,seg=10,mirror=True)
    n=len(k.parts); k.blob((2.3,1.3,1.5),DD,e=.6,nu=12,nv=5,studs=False)
    for i in range(5): u=(i-2)/2; lath(k,(u*.85,-.3,.0),(u*1.5,-1.9+.3*u*u,-1.0),.52,.36,[ROCK,HD,HOT],side=(1,.0,0),tip=.0)
    k.group(n,T(3.55,-2.5,1.05,rz=20))
    for o in k.parts[n:]:
        me=o.data; k.mesh([(-v.co.x,v.co.y,v.co.z) for v in me.vertices],[tuple(f.vertices) for f in me.polygons],o.data.materials[0]['col'],studs=False,smooth=False)
        q=k.parts[-1]; [q.data.materials.append(m) for m in list(me.materials)[1:]]; q.data.polygons.foreach_set('material_index',[f.material_index for f in me.polygons])
        if len(k.parts)>400: break
limb(k,[(1.1,2.9,2.4,1.1),(2.2,2.7,2.0,.9),(2.3,2.9,.8,.6)],4,B,seg=9,mirror=True); clawfoot(k,(2.35,2.5,.4),(1.4,1.9,.8),DD,HOT,n=3,l=.7,r=.2,yaw=14,studs=False,nu=10,nv=4)
limb(k,[(0,4.1,1.8,.55),(0,5.3,1.7,.4),(.5,6.2,2.3,.3)],4,D,seg=7,studs=False)
for dx,dz,l in ((0,1,1.7),(.8,.4,1.2),(-.7,.5,1.1)): gem(k,(.45,6.1,2.1),(.45+dx*l,6.5+.3*l,2.1+dz*l),.34,[DD,D,W],cut='beryl')
# head: long skull, dark mask, three blind eyes, the star of amber fingers round the nose
n=len(k.parts)
k.blob((3.9,3.0,3.3),B,e=.75,ev=.75,nu=20,nv=9,at=(0,.3,.75)); hd=Surf(k.parts[-1])
hb.lathe(k,[(0,0),(1.5,.2),(1.25,1.2),(.95,2.1),(.7,2.6),(0,2.7)],B,seg=14,sy=.72,rot=(90,0,0),at=(0,0,-.25),studs=False)
MASK=[(-1.85,1.35),(-1.0,1.62),(-.45,1.55),(0,2.25),(.45,1.55),(1.0,1.62),(1.85,1.35),(1.5,.5),(.9,.3),(0,.35),(-.9,.3),(-1.5,.5)]
decal(k,hd,poly(0,0,MASK,sub=2),ROCK,lift=.08,rings=3)
E_=[(-.62,-.22),(0,-.42),(.62,.32),(.6,.5),(-.1,.26)]
for s in (1,-1):
    o=[(s*x,z) for x,z in E_][::s]; decal(k,hd,poly(s*1.0,.92,o,0,1.3,2),INK,lift=.13,rings=3); decal(k,hd,poly(s*1.0,.92,o,0,1.0,2),GL,lift=.2,bulge=.06,rings=3)
    crackline(k,hd,[(s*1.15,1.75),(s*1.0,1.2),(s*1.2,.9),(s*1.05,.3)],INK,r=.07,lift=4.2)
decal(k,hd,poly(0,1.62,[(-.3,0),(0,-.4),(.3,0),(0,.4)],0,1.35,2),INK,lift=.13); decal(k,hd,poly(0,1.62,[(-.3,0),(0,-.4),(.3,0),(0,.4)],0,1,2),GL,lift=.2,bulge=.06)
# star of amber beryl fingers round a six-sided maw
C=Vector((0,-2.6,-.3)); k.tube([C+Vector((0,.4,0)),C+Vector((0,-.3,0))],[1.2,1.05],HD,seg=12,studs=False,smooth=False); k.tube([C+Vector((0,-.1,0)),C+Vector((0,-.36,0))],[.86,.86],INK,seg=6,studs=False,smooth=False)
for x,z,l in ((-.45,.58,.62),(0,.72,.45),(.45,.58,.62)): k.cone(C+Vector((x,-.3,z)),C+Vector((x*.9,-.62,z-l)),.17,W,seg=4)
for x,z,l in ((-.24,-.7,.5),(.24,-.7,.5)): k.cone(C+Vector((x,-.3,z)),C+Vector((x,-.58,z+l)),.17,W,seg=4)
for s in (1,-1):                                                       # two gem hands: fingers curl forward, longest at the sides
    for a,l in ((42,.95),(14,1.55),(-14,1.75),(-42,1.45),(-68,.85)):
        u=Vector((s*cos(rad(a)),0,sin(rad(a)))); p=C+u*.85; m=C+u*(.9+l*.62)+Vector((0,-.25,0)); e=C+u*(.85+l*.95)+Vector((0,-1.05,-.12))
        i=len(k.parts); k.tube([p,m,m+(e-m)*.45,e],[.24,.3,.25,.02],HD,seg=5,studs=False,smooth=False); paint(k,i,[HD,HOT,'#ffe08a'],5)
# ears: split slate slabs
for s in (1,-1): gem(k,(s*1.5,.6,1.5),(s*2.9,1.5,3.1),.55,[DD,D,W],cut='beryl',seg=5); gem(k,(s*1.7,.8,1.0),(s*3.3,1.6,1.8),.38,[DD,D],cut='beryl',seg=5)
k.group(n,T(0,-2.8,3.7,rx=6))
k.nostuds((0,-4.6,3.9),1.5); k.glow(GL,HOT); zdone(k,spots=([W,D],.35))
