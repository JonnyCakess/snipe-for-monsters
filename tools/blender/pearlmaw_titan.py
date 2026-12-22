import sys,math; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_a import *
k=setup('S064_Pearlmaw_Titan',pitch=.7,tol=.31)
N,N2,L,LL,INK,GL,PE,TH='#1a2a4a','#2b4575','#6fc3f2','#cfeeff','#050a16','#ffd83a','#ffffff','#5a2a6e'
def shell(rx,ry,h,col,ribs=11,nr=7,front=1.0,**q):
    """scalloped clam valve: dome over an outline that is zigzag in front; hinge towards +Y"""
    V=[];F=[];nu=ribs*4
    for j in range(nr+1):
        t=j/nr; zz=h*(1-(1-t)**2.4)**.62 if t else 0
        for i in range(nu):
            a=2*math.pi*i/nu; w=math.cos(ribs*a+math.pi*(ribs%4==3)); f=max(0,-math.sin(a)); s=(1-t)**.75 if t<1 else 0
            e=1+.055*w*(.35+f)*(1-t*.6); V.append((rx*math.cos(a)*s*e,ry*math.sin(a)*s*e+.55*ry*t*.6,zz*(1+.05*w*(1-t)) ))
    for j in range(nr):
        for i in range(nu):
            i2=(i+1)%nu
            if j<nr-1: F.append((j*nu+i,j*nu+i2,(j+1)*nu+i2,(j+1)*nu+i))
            else: F.append((j*nu+i,j*nu+i2,nr*nu))
    F.append(tuple(range(nu))[::-1]); V=V[:nr*nu+1]
    return k.mesh(V,F,col,**q)
RX,RY=3.75,3.6
# lower valve
n=len(k.parts)
shell(RX,RY,2.9,N,only=('+x','-x','-y','+y','-z'))
k.tube([(0,0,-.32),(0,0,.12)],[1,1],L,seg=22,studs=False); k.parts[-1].data.transform(Matrix.Diagonal((RX*1.085,RY*1.085,1,1)))
k.tube([(0,0,-.4),(0,0,-.3)],[1,1],INK,seg=22,studs=False); k.parts[-1].data.transform(Matrix.Diagonal((RX*.86,RY*.86,1,1)))
k.group(n,Matrix.Diagonal((1,1,-1,1)))
for o in k.parts[n:]: o.data.flip_normals()
FT=[]
for i in range(11):                                                              # shell-shard teeth of the lower lip
    a=math.radians(-172+16.4*i); c,s=math.cos(a),math.sin(a); l=1.35 if i%2 else .8
    k.cone((c*RX*.93,s*RY*.93,.1),(c*RX*.86,s*RY*.9,.25+l),.42,LL,seg=4,smooth=False)
k.group(n,T(0,.2,4.75,rx=10))
# upper valve, thrown wide open
n=len(k.parts)
shell(RX,RY,3.0,N)
k.tube([(0,0,-.15),(0,0,.3)],[1,1],L,seg=22,studs=False); k.parts[-1].data.transform(Matrix.Diagonal((RX*1.085,RY*1.085,1,1)))
k.tube([(0,0,-.26),(0,0,-.1)],[1,1],INK,seg=22,studs=False); k.parts[-1].data.transform(Matrix.Diagonal((RX*.86,RY*.86,1,1)))
for i in range(12):
    a=math.radians(-176+15.6*i); c,s=math.cos(a),math.sin(a); l=.75 if i%2 else 1.5
    k.cone((c*RX*.93,s*RY*.93,0),(c*RX*.88,s*RY*.92,-.15-l),.42,LL,seg=4,smooth=False)
# cyclops eye under a cracked shell hood
k.blob((2.9,1.6,2.3),N2,e=.75,nu=20,nv=9,at=(0,-2.75,1.35),studs=False)
k.eye((0,-3.42,1.45),(1.75,1.2),GL,INK,mirror=False,slit=.15,nu=18,pit=8)
k.slab([(-.02,-.32),(.6,-.1),(1.5,.42),(2.35,1.35),(1.5,1.12),(.7,.85),(-.02,.6)],1.5,N,bevel=.13,at=(0,-3.0,2.02),studs=False,mirror=True)
k.tube([(-.95,-3.5,.72),(0,-3.72,.5),(.95,-3.5,.72)],[.08,.24,.08],N2,seg=7,studs=False)
# sail crest
for i,(y,z,l,t) in enumerate(((-1.9,2.3,1.5,-10),(-.7,2.8,2.1,0),(.6,2.95,2.0,12),(1.8,2.6,1.5,25))): k.cone((0,y,z-.4),(0,y+.55+i*.15,z+l),.3,LL,seg=6)
k.slab([(-2.1,1.7),(-1.75,3.3),(-1.35,2.9),(-.5,4.7),(-.1,3.9),(.85,5.0),(1.1,4.0),(2.1,4.2),(2.2,1.9),(0,2.2)],.22,L,bevel=.05,rot=(0,0,90),studs=False)
dome=[k.parts[n]]
for a in range(-150,-29,20):                                                     # raised shell ribs fanning out of the hinge
    if a==-90: continue
    pts=[]
    for e in (14,32,52,72,88):
        A,E_=math.radians(a),math.radians(e); h=k.surface(dome,(0,.4,.35),(math.cos(A)*math.cos(E_),math.sin(A)*math.cos(E_),math.sin(E_))); pts.append(h[0])
    k.tube(pts,[.2,.24,.2,.15,.05],N2,seg=6,studs=False)
k.group(n,T(0,.75,6.75,rx=-19))
# hinge muscle and dark gullet, pearl clenched on a tongue
k.blob((4.6,2.6,3.2),TH,e=.7,nu=18,nv=8,at=(0,1.6,5.9),studs=False)
k.blob((2.9,3.2,.9),TH,e=.8,nu=16,nv=6,at=(0,-1.1,5.05),studs=False)
k.blob((1.85,1.85,1.85),PE,e=1,nu=18,nv=11,at=(0,-1.75,6.0),studs=False)
for a in (200,235,270,305,340): c,s=math.cos(math.radians(a)),math.sin(math.radians(a)); k.tube([(c*1.25,-1.7+s*1.25,4.95),(c*1.35,-1.75+s*1.35,5.6),(c*.9,-1.75+s*.95,6.15)],[.28,.2,.02],TH,seg=6,studs=False)
# thick plated legs with splayed claws
k.tube([(1.5,.3,3.0),(2.1,.0,1.9),(1.95,.15,.7)],[1.15,.95,.9],N2,seg=12,mirror=True)
k.tube([(2.06,.03,1.95),(1.98,.12,1.35)],[1.15,1.2],N,seg=12,mirror=True,studs=False)
k.blob((2.0,2.5,1.0),N,e=.6,nu=16,nv=7,at=(2.0,-.3,.5),mirror=True)
for dx in (-.62,0,.62): k.cone((2.0+dx,-1.15,.5),(2.05+dx*1.3,-2.2,.03),.32,LL,mid=(2.0+dx*1.2,-1.85,.55),seg=6,mirror=True)
# arms: armoured, ending in crushing pincers
AX=len(k.parts)
k.tube([(3.2,.9,4.5),(4.3,.4,4.0),(4.45,-.7,3.1)],[.75,.62,.6],N2,seg=11,mirror=True)
k.blob((1.5,1.7,1.4),N,e=.65,nu=14,nv=8,at=(4.4,-1.1,2.8),mirror=True)
k.tube([(4.75,-1.5,2.9),(5.1,-2.5,2.7),(4.75,-3.3,2.0),(4.35,-3.5,1.5)],[.55,.48,.3,.02],L,seg=8,studs=False,mirror=True)
k.tube([(4.05,-1.5,2.7),(3.65,-2.4,2.4),(3.85,-3.0,1.75)],[.45,.36,.02],L,seg=8,studs=False,mirror=True)
for o in k.parts[AX:]: o.data.transform(Matrix.Translation((-.62 if sum(v.co.x for v in o.data.vertices)>0 else .62,-.15,0)))
# fish tail
k.tube([(0,2.3,3.6),(0,3.6,2.6),(0,4.4,2.7)],[1.3,.7,.42],N2,seg=12)
k.slab([(-.2,-.3),(.6,-.9),(1.7,-1.5),(1.3,-.5),(1.6,.1),(1.25,.6),(1.8,1.9),(.6,1.0),(-.2,.35)],.28,L,bevel=.06,at=(0,4.3,2.8),rot=(0,0,90),studs=False)
k.glow(GL,PE); k.studs(); k.done()
