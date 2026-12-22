import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z3 import *
k=zsetup('S020_Cocoboing',pitch=.7)
B,D,DD,F,INK,GL,WH,PALM,PD,J='#c98b4f','#8a5a2e','#5a3618','#e6bd82','#1c0d05','#ff3b1f','#fff8e8','#58b83c','#2f7a2c','#ffb52e'
# a cracked coconut: the broken shell edge IS the teeth. Upper shell gapes on a hinge at the back
r0=2.75; H=26
def shell(top,r,e0,amp,col,th,nv,cut=0,studs=True):
    def fn(u,v):
        i=round(u*H); a=2*pi*u+pi/2; fr=max(0,-sin(a)); z=1 if i%2 else -1
        e=e0+z*(amp*(.35+.65*fr))*(1+.35*sin(i*2.3))                     # broken edge, uneven, sharpest in front
        q=(pi/2-.02)*(1 if top else -1); f=e+(q-e)*(cut+(1-cut)*v if not cut else v*cut)
        return (r*cos(f)*cos(a),r*cos(f)*sin(a),r*sin(f)*(1.02 if top else .95))
    o=hb.sheet(k,fn,H,nv,th,col,edge=.8,studs=studs)
    if studs:                                                     # nobody sees the inside of the bowl
        import bmesh
        b=bmesh.new(); b.from_mesh(o.data); bmesh.ops.delete(b,geom=[f for f in b.faces if f.normal.dot(f.calc_center_median())<0 and abs(f.calc_center_median().z)>1.0],context='FACES'); b.to_mesh(o.data); b.free()
    return o
n=len(k.parts)
shell(True,r0,.12,.13,B,.3,5); up=Surf(k.parts[-1]); shell(True,r0-.24,-.1,.2,WH,.22,1,cut=.4,studs=False)
# three pores: two eyes burn deep inside, the third is a dead hole
for x,z,r in ((-.98,1.18,.64),(.98,1.18,.64),(0,1.98,.36)):
    decal(k,up,oval(x,z,2*r,1.8*r,14),DD,lift=.13,rings=2); decal(k,up,oval(x,z,1.62*r,1.44*r,14),INK,lift=.2,rings=2)
    if x: s=1 if x>0 else -1; decal(k,up,poly(x,z-.04,[(a*s,b) for a,b in ((-.44,-.12),(-.05,-.32),(.32,-.2),(.46,.3),(.05,.12))],s=1.02,sub=2),GL,lift=.28,bulge=.1); decal(k,up,oval(x+.02*s,z-.06,.11,.4,7),INK,lift=.42)
# husk: brow splinters and a mohawk of fibre
for x,z,t,l in ((.35,1.62,.9,.85),(.75,1.85,1.15,1.05),(1.2,2.0,1.25,.8)):
    for s in (1,-1): p,m=up.at(s*x*.8,z-.06); k.cone(tuple(p+m*.08),tuple(p+m*.35+Vector((s*l,0,l*.62))),.24,D,seg=4,smooth=False)
for i,a in enumerate((62,78,94,110,126,142)):
    d=Vector((0,-cos(rad(a)),sin(rad(a)))); p=d*r0*.98; l=(1.1,1.7,2.1,2.2,1.9,1.5,1.0)[i]
    for s in (-1,0,1): k.cone(tuple(p+Vector((s*.28,0,0))),tuple(p+d*l*(1-.2*abs(s))+Vector((s*.55,.75,0))),.3,(F,D)[(i+s)%2],seg=4,smooth=False)
k.group(n,T(0,2.4,0)@T(0,0,0,rx=-17)@T(0,-2.4,.1))
shell(False,r0,-.2,.13,B,.3,5); shell(False,r0-.24,-.0,.22,WH,.22,1,cut=.4,studs=False); lo=Surf(k.parts[-2])
k.blob((4.5,4.5,3.9),INK,e=1,nu=14,nv=6,at=(0,.25,.1),studs=False)
k.blob((4.1,3.9,1.5),J,e=.9,nu=12,nv=4,at=(0,-.45,-.75),studs=False)
for x,l in ((-1.05,1.0),(.75,1.45)): drip(k,(x,-2.62,-.28),l,.3,J,out=(x*.06,-.22,0),seg=6)
for x,z in ((-1.35,.95),(.35,1.15),(1.5,.9)): k.tube([(x,-1.55,-.5),(x*.97,-1.75,.3),(x,-1.5,z+.3)],[.3,.1,.26],J,seg=5,studs=False)
# palm frond wings
for s in (1,-1):
    W=curve([(s*1.9,.9,.6),(s*3.2,1.2,2.5),(s*4.9,1.3,2.9),(s*6.5,1.2,1.5)],10); k.tube(W,[.34-.027*i for i in range(11)],PD,seg=5,studs=False)
    for i in range(3,11):
        p=W[i]; t=(W[min(10,i+1)]-W[i-1]).normalized(); l=(0,0,1.6,2.1,2.5,2.6,2.5,2.3,1.9,1.5,1.2)[i]
        q=p+t*l*.45-Vector((0,0,l*.55)); e=p+t*l*.6-Vector((0,0,l*1.05))+Vector((0,-.25,0))
        leaf(k,[p,q+Vector((0,-.12,0)),e],.95,(PALM,PD)[i%2],side=tuple(t+Vector((0,0,.25))),nv=3,nu=1,cup=.12,studs=i%2==0,th=.14)
        if i in (4,6,8): leaf(k,[p,p+t*.55+Vector((0,.1,.55)),p+t*1.3+Vector((0,.1,.95))],.6,PALM,side=tuple(t-Vector((0,0,.8))),nv=2,nu=1,cup=0,studs=False,th=.12)
    k.cone(tuple(W[4]+Vector((0,0,.1))),tuple(W[4]+Vector((s*.3,-.7,1.2))),.24,INK,seg=5)
# jelly coil springs, one leg stretched for the next bounce
for x,y,h,z0 in ((1.45,-1.35,2.3,0),(-1.45,-1.35,2.3,0),(1.5,1.45,2.3,0),(-1.5,1.45,2.3,0)):
    s=1 if x>0 else -1; t=1 if y>0 else -1; P=curve([(x*.85,y*.85,-1.3),(x*1.25,y*1.2,-2.2),(x*1.6,y*1.5,-3.35)],20)
    k.tube(twist(P,[.5]*21,2.9,40*s),[.24]*21,J,seg=4,studs=False)
    c=Vector((x*1.65,y*1.55,-3.65)); k.blob((1.5,1.6,.75),D,e=.65,nu=10,nv=5,at=c)
    for u in (-.42,0,.42): k.cone((c.x+u,c.y-.55,c.z),(c.x+u*1.4,c.y-1.5,c.z-.34),.21,INK,mid=(c.x+u*1.2,c.y-1.1,c.z+.12),seg=5)
k.group(0,T(0,0,4.1)); k.nostuds((0,-3,5.3),1.75); k.nostuds((0,-2.8,3.9),1.0); k.glow(GL); zdone(k,spots=([F],.25))
