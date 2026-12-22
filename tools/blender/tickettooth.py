import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z11 import *
k=zsetup('S085_Tickettooth',pitch=.86)
B,BD,BL,CR,Y,YD,INK,GL,ST,SD,RE,WD='#3aa0ff','#1c4f9c','#8fd0ff','#fff0cf','#ffc928','#b9790f','#0e1428','#fff02e','#b4bfca','#56616e','#e8372f','#5b3a22'
F=-2.3                                                          # front wall
# booth: crooked planked box, built upright, then twisted
k.box((5.6,4.4,5.9),B,bevel=.1,at=(0,0,6.3)); wall=Surf(k.parts[-1])
k.box((6.3,5.1,.9),BD,bevel=.1,at=(0,0,3.0)); k.box((6.5,5.3,.6),Y,bevel=.1,at=(0,0,9.5))
for x in (-2.75,2.75): 
    for y in (-2.15,2.15): k.box((.75,.75,6.0),CR,bevel=0,at=(x,y,6.35),studs=False)
for x,z0,z1 in ((-.95,3.6,9.1),(.95,3.6,9.1)): k.box((.12,.12,z1-z0),BD,bevel=0,at=(x,2.2,(z0+z1)/2),studs=False)
for s in (1,-1):
    for y in (-.75,.75): k.box((.12,.12,5.6),BD,bevel=0,at=(s*2.8,y,6.35),studs=False)
def pl(pts,col,y,th=.3,rot=0,at=(0,0),bev=.05,studs=False):      # flat board in front of the wall
    i=len(k.parts); k.slab(pts,th,col,bevel=bev,studs=studs); k.group(i,T(at[0],y,at[1],ry=rot))
# service window = mouth
pl([(-2.2,-1.2),(2.2,-1.2),(2.2,1.15),(-2.2,1.15)],INK,F-.02,.3,0,(0,5.0),0)
for z,a,h,c in ((6.1,3,.42,CR),(5.72,6,.42,BL),(5.32,10,.4,CR)): pl([(-2.25,-h/2),(2.25,-h/2),(2.25,h/2),(-2.25,h/2)],c,F-.28-.05*(z<6),.22,a,(0,z),.05)
def saw(L,down,y,base,ang=0):
    for i,(x,l,w) in enumerate(L): z=base-math.tan(rad(ang))*x; sharkteeth(k,[(Vector((x,y,z)),Vector((x+.08*(-1)**i,y-.28,z+(-l if down else l))),w,(0,-1,0))],ST,th=.2)
saw([(-1.85,.75,.32),(-1.2,1.25,.34),(-.55,.7,.3),(.05,1.05,.32),(.65,.65,.3),(1.25,1.15,.34),(1.85,.7,.3)],True,F-.42,5.18,10)
# counter = lower jaw, bitten and splintered
n=len(k.parts); k.box((6.0,1.7,.55),WD,bevel=.08,at=(0,F-.75,3.62),studs=False); k.box((6.15,.3,.75),Y,bevel=.05,at=(0,F-1.6,3.62),studs=False)
saw([(-2.4,1.0,.36),(-1.65,.65,.32),(-.95,1.0,.34),(.95,.8,.32),(1.65,1.35,.36),(2.4,.75,.34)],False,F-1.35,3.8)
# tongue: a strip of tickets that never ends
P=curve([(0,F+.1,4.05),(.05,F-1.2,4.3),(.1,F-2.35,4.0),(.0,F-2.55,2.6),(-.25,F-2.3,1.3),(-.35,F-3.0,.35),(-.3,F-4.3,.3),(-.2,F-5.2,1.0),(-.2,F-4.7,1.9),(-.2,F-4.0,1.6)],20)
V=[];Q=[];mi=[]
for i,p in enumerate(P):
    t=(P[min(i+1,20)]-P[max(i-1,0)]).normalized(); s=Vector((1,.12,.05)); nr=s.cross(t).normalized(); w=.78 if i%4 else .52
    V+=[p+s*w+nr*.07,p-s*w+nr*.07,p-s*w-nr*.07,p+s*w-nr*.07]
    if i: a=4*(i-1); Q+=[(a+j,a+(j+1)%4,a+4+(j+1)%4,a+4+j) for j in range(4)]; mi+=[(i-1)//4%2]*4
Q+=[(3,2,1,0),(80,81,82,83)]; mi+=[0,0]; o=k.mesh(V,Q,Y,studs=False,smooth=False); o.data.materials.append(k.mat('#ff8f1f')); o.data.polygons.foreach_set('material_index',mi)
# eyes in the panel over the window
E=[(1.2,.72),(.25,.34),(-1.0,-.2),(-.45,-.62),(.5,-.55),(1.12,-.05)]
for s in (1,-1):
    pts=[(s*x,z) for x,z in E]; q=1.12 if s>0 else 1.0
    decal(k,wall,poly(s*1.2,7.28,pts,0,1.3*q,1),INK,lift=.05,rings=1); decal(k,wall,poly(s*1.22,7.28,pts,0,1.0*q,1),GL,lift=.14,bulge=.1,rings=1); decal(k,wall,oval(s*1.28,7.16,.2,.9*q,7),INK,lift=.3)
# brows: two arrow boards that point at you
A=[(-1.5,-.36),(.55,-.36),(.55,-.72),(1.6,0),(.55,.72),(.55,.36),(-1.5,.36),(-1.2,0)]
for s,a,x,z in ((-1,20,-1.4,8.6),(1,-27,1.35,8.72)):
    i=len(k.parts); k.slab([(p*-s*.95,q*.8) for p,q in A],.34,RE,bevel=.06,studs=False); 
    for u in (-.95,-.2,.5,1.1): k.blob((.3,.3,.3),CR,e=1,nu=6,nv=3,at=(-s*u*.95,-.2,0),studs=False)
    k.group(i,T(x,F-.5,z,ry=a))
# marquee: third eye in a ring of broken bulbs
n=len(k.parts); S_=[(2.9*cos(rad(a)),.2+2.3*sin(rad(a))) for a in range(0,181,18)]; k.slab(S_[:7]+[(-1.6,1.9),(-1.75,1.35),(-2.3,1.5)]+S_[9:],.7,BD,bevel=.08); mq=Surf(k.parts[-1])
decal(k,mq,oval(0,1.15,2.9,1.75,14),CR,lift=.06,rings=1); decal(k,mq,poly(0,1.15,[(-1.25,.12),(-.6,-.42),(0,-.58),(.6,-.42),(1.25,.12),(.6,.55),(0,.68),(-.6,.55)]),INK,lift=.13,rings=1); decal(k,mq,poly(0,1.15,[(-.95,.08),(-.45,-.3),(0,-.42),(.45,-.3),(.95,.08),(.45,.4),(0,.5),(-.45,.4)]),GL,lift=.21,bulge=.1,rings=1); decal(k,mq,oval(0,1.18,.2,.85,7),INK,lift=.38)
for i,a in enumerate(range(8,180,20)):
    p=Vector((2.55*cos(rad(a)),-.36,.25+1.95*sin(rad(a))))
    if i in (6,): continue
    if i in (2,5): k.blob((.36,.3,.36),INK,e=1,nu=6,nv=3,at=p,studs=False)
    else: k.blob((.46,.5,.46),Y if i%2 else CR,e=1,nu=7,nv=4,at=p,studs=False)
k.group(n,T(.15,-.9,9.75,rx=6,ry=-5))
k.tube([(2.2,.8,9.6),(2.3,.9,11.4),(2.9,1.0,13.2)],[.14,.13,.1],WD,seg=5,studs=False); n=len(k.parts); k.slab([(0,0),(0,1.3),(-1.1,1.0),(-.8,.75),(-2.1,.6),(-1.2,.3)],.14,RE,bevel=0,studs=False); k.group(n,T(2.75,1.0,11.75,ry=14,rz=-10))
import bmesh
for o in k.parts:                                               # rows of vertices, so that long boards bend with the twist
    if max(v.co.z for v in o.data.vertices)-min(v.co.z for v in o.data.vertices)<5: continue
    b=bmesh.new(); b.from_mesh(o.data)
    for z in (4.6,5.9,7.2,8.4): bmesh.ops.bisect_plane(b,geom=b.verts[:]+b.edges[:]+b.faces[:],plane_co=(0,0,z),plane_no=(0,0,1))
    b.to_mesh(o.data); b.free()
hb.warp(k,lambda v: Matrix.Rotation(rad((v.z-3)*1.6),3,'Z')@v+Vector((.045*(v.z-3)**1.0,-.05*max(0,v.z-3),0)) if v.z>2.6 else v)
# legs: splintered posts on iron claws
for s,y in ((1,-.5),(-1,.4)):
    k.tube([(s*1.6,y,2.9),(s*1.95,y-.5,1.9),(s*1.9,y,.8)],[.85,.7,.62],CR,seg=8,smooth=False); k.tube([(s*1.93,y-.4,1.75),(s*1.92,y-.2,1.35)],[.8,.78],BD,seg=8,studs=False,smooth=False)
    clawfoot(k,(s*2.0,y-.4,.5),(1.9,2.2,1.0),SD,INK,n=3,l=1.0,r=.3,nu=10,nv=5,mirror=False,studs=False)
# arms end in ticket punches
for s,P,f in ((-1,[(-2.9,.2,7.0),(-4.9,.4,6.6),(-5.4,-1.6,5.0)],(-.05,-1,-.35)),(1,[(3.0,.2,7.2),(5.0,.0,7.9),(5.5,-1.8,8.6)],(-.1,-1,.35))):
    jointed(k,P,[.75,.6,.5],BD,SD,seg=8,nu=8,nv=5); h=Vector(P[-1]); f=Vector(f).normalized(); x=Vector((1,0,0)); up=x.cross(f)*-1; up=up if up.z>0 else -up
    i=len(k.parts)                                              # local: +y tip, z up
    for u,op in ((1,17),(-1,-13)):
        j=len(k.parts); k.slab([(-.2,.0),(1.0,.1),(2.7,.12),(3.1,.55),(2.8,.95),(1.4,.9),(-.2,.55)],1.0,ST,bevel=.08,studs=False)
        sharkteeth(k,[(Vector((q,0,.16)),Vector((q+.12,0,-.5)),.24,(0,1,0)) for q in (1.1,1.65,2.2,2.7)],CR,th=.26)
        k.group(j,(T(ry=-op) if u>0 else T(ry=-op)@Matrix.Scale(-1,4,(0,0,1))))
    k.blob((1.0,1.35,1.0),RE,e=.9,nu=9,nv=5,studs=False)
    M=Matrix((f,f.cross(up)*-1,up)).transposed().to_4x4(); k.group(i,Matrix.Translation(h)@M)
k.nostuds((0,-2.4,7.4),1.9); k.nostuds((0,-2.4,5),2.2); k.glow(GL); zdone(k,spots=([BL,BD],.22))
