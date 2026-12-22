import sys,math; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_a import *
k=setup('S040_Sprinkle_Sphinx',pitch=.7,tol=.3)
B,H,D,W,INK,GL,RED,CH='#ffb3e6','#ff6fbf','#c23f8f','#fff6ee','#2a0c1c','#ff2348','#e8203f','#5b2a1e'
def stripes(pts,rad,cols,seg=8,sub=2):
    P=[];Q=[]
    for i in range(len(pts)-1):
        for j in range(sub): t=j/sub; P.append(Vector(pts[i]).lerp(Vector(pts[i+1]),t)); Q.append(rad[i]*(1-t)+rad[i+1]*t)
    P.append(Vector(pts[-1])); Q.append(rad[-1])
    o=k.tube(P,Q,cols[0],seg=seg,studs=False); o.data.materials.append(k.mat(cols[1]))
    for f in o.data.polygons:
        if f.index<(len(P)-1)*seg: f.material_index=(f.index//seg)%2
# prowling cat body: high shoulders, sagging back, big haunches
k.blob((3.7,4.0,3.2),B,e=.6,ev=.65,nu=22,nv=11,at=(0,-.5,4.0))
k.blob((2.8,5.2,2.4),B,e=.6,ev=.65,nu=20,nv=10,at=(0,2.5,3.6))
k.blob((2.4,4.6,.8),W,e=.7,nu=14,nv=5,at=(0,1.7,2.55),studs=False)
k.blob((1.9,3.2,3.2),B,e=.8,nu=16,nv=9,at=(1.35,4.2,3.2),rot=(-14,0,0),mirror=True)
for y in (.9,1.7,2.5): k.tube([(0,y,4.95),(1.1,y+.1,4.6),(1.5,y,3.7),(1.2,y-.1,2.9)],[.16,.2,.18,.04],H,seg=6,studs=False,mirror=True)
k.tube([(1.45,-1.2,4.5),(2.0,-1.35,2.5),(1.85,-2.1,.7)],[1.15,.75,.65],B,seg=12,mirror=True)
k.tube([(1.75,4.9,2.6),(1.8,5.4,1.55),(1.8,4.5,.6)],[.85,.5,.55],B,seg=11,mirror=True)
for y in (-2.5,4.1):
    k.blob((1.65,1.9,.95),H,e=.6,nu=14,nv=7,at=(1.85,y,.47),mirror=True,only=('+z',))
    for dx in (-.52,0,.52): k.cone((1.85+dx,y-.75,.5),(1.88+dx*1.25,y-1.75,.02),.24,CH,mid=(1.87+dx*1.15,y-1.4,.55),seg=6,mirror=True)
# pharaoh headdress of striped candy, spread like a cobra hood
n=len(k.parts)
rows=((2.0,1.05),(1.5,1.75),(1.0,2.2),(.5,2.5),(0,2.62),(-.5,2.6),(-1.0,2.45),(-1.5,2.2),(-2.0,1.95))
for i,(z,w) in enumerate(rows): k.box((2*w,.9+.05*(i%2),.5),H if i%2 else W,bevel=.09,at=(0,.55+.0*i,z),only=('-y','+y'),studs=bool(i%2))
for i in range(4): k.box((.95-.06*i,.62,.5),W if i%2 else H,bevel=.08,at=(1.55+.02*i,.1-.05*i,-2.3-.48*i),mirror=True,studs=False)
# whipped-cream mane: whorled spikes all round the hood
for i in range(13):
    a=math.radians(-62+304*i/12); c,s=math.cos(a),math.sin(a); l=1.0 if i%2 else .55
    x,z=c*2.15,.0+s*1.75; k.tube([(x,.95,z),(x+c*.65,.95,z+s*.6),(x+c*(.9+l*.4)-s*.2,.9,z+s*(.8+l*.4)+c*.2),(x+c*(1+l)-s*.1,.8,z+s*(.95+l*.75)+c*.42)],[.7,.6,.34,.03],W,seg=8,studs=False)
# face: flat, cruel, painted eyes
k.blob((3.2,2.5,3.0),B,e=.5,ev=.55,nu=22,nv=11,taper=1.1,at=(0,-.4,.15))
k.eye((.8,-1.62,.62),(1.05,.46),GL,INK,yaw=14,tilt=-22,slit=.12)
k.tube([(.12,-1.78,.3),(.5,-1.82,.98),(1.2,-1.6,1.32),(1.9,-.95,1.85)],[.05,.14,.16,.02],CH,seg=6,studs=False,mirror=True)
k.tube([(.75,-1.7,.18),(.98,-1.62,-.3),(1.35,-1.4,-.55)],[.12,.11,.02],CH,seg=6,studs=False,mirror=True)
k.slab([(-.38,.12),(.38,.12),(.12,-.25),(-.12,-.25)],.4,CH,bevel=.07,at=(0,-1.72,.05),studs=False)
# ear-to-ear crescent grin with clenched needle teeth
N=12; up=[(1.45*math.cos(math.pi*i/N),-.62*math.sin(math.pi*i/N)) for i in range(N+1)]; lo=[(1.45*math.cos(math.pi*i/N),-1.28*math.sin(math.pi*i/N)) for i in range(1,N)][::-1]
k.slab([(x,z) for x,z in up+lo],.5,INK,bevel=.05,at=(0,-1.56,-.1),studs=False)
for i in range(11):
    t=math.pi*(i+1)/12; x=math.cos(t)*1.42; m=math.sin(t); y=-1.8
    k.cone((x,y+.06,-.1-.6*m),(x*.98,y-.06,-.1-1.22*m+.02),.17,W,seg=5)
    if i<10:
        t=math.pi*(i+1.5)/12; x=math.cos(t)*1.42; m=math.sin(t); k.cone((x,y+.08,-.14-1.27*m),(x*.98,y-.04,-.1-.74*m),.15,W,seg=5)
for s in (-1,1): stripes([(s*1.3,-1.6,-.15),(s*1.4,-2.0,-.85),(s*1.32,-2.0,-1.55),(s*1.15,-1.8,-2.2)],[.3,.27,.18,.02],(W,RED),seg=8)
k.cone((0,-1.2,-1.2),(0,-1.55,-2.35),.42,H,seg=7)                                     # false beard
# candy-cane ram horns
for s in (-1,1): stripes([(s*.95,-.3,1.45),(s*1.5,-.2,2.35),(s*2.3,-.25,2.55),(s*2.8,-.75,2.05),(s*2.7,-1.35,1.6)],[.46,.42,.34,.22,.03],(RED,W),seg=9)
k.group(n,T(0,-3.0,5.25,rx=4,s=1.12))
# lollipop mace tail
k.tube([(0,5.2,4.0),(0,6.6,4.0),(0,7.5,4.9),(0,7.4,5.9)],[.55,.36,.28,.22],B,seg=9,studs=False)
m=len(k.parts)
for r,t,c in ((1.15,.5,RED),(.88,.6,W),(.6,.7,RED),(.32,.8,W)): k.tube([(0,-t/2,0),(0,t/2,0)],[r,r],c,seg=16,studs=False)
for i in range(7): a=math.radians(-60+300*i/6); k.cone((math.cos(a)*1.0,0,math.sin(a)*1.0),(math.cos(a)*1.85,0,math.sin(a)*1.85),.3,CH,seg=5)
k.group(m,T(0,7.35,6.75,rz=35,rx=10))
# spine of cream barbs
for y,z,l in ((.6,5.45,.9),(1.7,4.75,.8),(2.8,4.7,.8),(3.9,4.65,.7)): k.cone((0,y-.2,z-.3),(0,y+.65,z+l),.4,W,seg=7)
k.nostuds((0,-4.8,5.2),1.75)
k.glow(GL); k.studs(); k.recolor(['#ff3b5c','#3ec7ff','#ffe03a','#7ee04a','#a04bff','#ff8a2a'],.6,lambda c,s:s==B)
k.done()
