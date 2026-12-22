import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z9 import *
k=zsetup('S070_Gloomray',pitch=.8,tol=.45)
B,D,DD,L,INK,GL,BONE,LT='#4a6bff','#2a3cc0','#161d62','#c9d6ff','#070a26','#ffc21a','#f3f6ff','#45f0ff'
# a ray that stands up: the pale underside is the face, the wings a cloak it opens over its prey
Z0,Z1=2.3,11.4
def wd(v): return (1.15+5.6*(v/.58)**1.5) if v<.58 else (6.75-5.45*((v-.58)/.42)**.62)
def F(u,v,h=0,q=1):                                              # u -1..1 across, v 0..1 up; h = shift backwards at the middle
    w=wd(v)*q; x=u*w; a=abs(x)/6.75; y=-2.4*a**2.2+ -1.9*max(0,v-.45)**1.5*3*(1-.5*a)+h*(1-min(1,abs(u))**2.2)*sin(pi*(.12+.8*v)); return Vector((x,y,Z0+(Z1-Z0)*v+1.1*a**3-.35*a))
hb.sheet(k,lambda u,v:F(2*u-1,v,1.75),12,9,.42,B,edge=.5,only=('+y','+x','-x','+z')); bk=Surf(k.parts[-1])
hb.sheet(k,lambda u,v:F(2*u-1,.03+v*.93,-1.0,.93)+Vector((0,-.32,0)),12,9,.3,L,edge=.6,only=('-y',)); fr=Surf(k.parts[-1])
E_=[F(-1,v) for v in (0,.16,.32,.46,.58,.68,.8,.92,1)]; E_=E_+[Vector((-p.x,p.y,p.z)) for p in E_[::-1]]
k.tube(E_+E_[:1],[.27]*len(E_)+[.27],D,seg=6,studs=False)         # hem
def on(x,z,h=.0): p,m=fr.at(x,z); return p+m*h
# eyes: torn slashes
E=[(-1.05,-.5),(-.3,-.62),(.55,-.28),(1.25,.45),(1.7,1.15),(.75,.72),(.0,.32),(-.7,.0)]
blade(k,fr,1.3,8.75,E,GL,INK,s=1.0,rim=1.3,slit=(.17,.95),sx=.12,bulge=.1)
# zigzag mouth: a bolt from cheek to cheek, one fang at every corner
X=[-2.9,-2.1,-1.35,-.65,0,.65,1.35,2.1,2.9]; T_=[6.55,6.75,7.5,6.95,7.6,6.95,7.5,6.75,6.55]; B_=[6.15,5.65,6.55,5.6,6.4,5.6,6.55,5.65,6.15]
O_=list(zip(X,T_))+list(zip(X,B_))[::-1]
V=[on(x,z,.1) for x,z in O_]; m=len(V); V+=[on(x,z,-.2) for x,z in O_]; k.mesh(V,[(i,i+1,m-2-i,m-1-i) for i in range(8)]+[(m+i+1,m+i,2*m-1-i,2*m-2-i) for i in range(8)]+[((i+1)%m,i,i+m,(i+1)%m+m) for i in range(m)],INK,studs=False,smooth=False)
for S in (T_,B_): q=[on(x,z,.14) for x,z in zip(X,S)]; k.tube(q,[.06]+[.17]*7+[.06],DD,seg=5,studs=False)
for i in (1,3,5,7): p=on(X[i],T_[i],.16); needle(k,p,p+Vector((0,-.25,-(1.15,.95)[i in(3,5)])),.23,BONE,bow=(0,-.12,0),seg=5)
for i in (2,4,6): p=on(X[i],B_[i],.16); needle(k,p,p+Vector((0,-.25,.95)),.22,BONE,bow=(0,-.12,0),seg=5)
# gills: lit slits between ribs
for j in range(5):
    z=5.15-.52*j; w=2.25-.33*j; q=[on(x,zz,.07) for x,zz in ((.45,z-.28),(.45+w*.5,z+.02),(.45+w,z+.5))]
    for s in (1,-1): f=[Vector((s*p.x,p.y,p.z)) for p in q]; k.tube(f,[.05,.21,.04],LT,seg=5,studs=False); k.tube([p+Vector((0,-.02,-.26)) for p in f],[.05,.16,.04],DD,seg=5,studs=False)
# light organs along the wing hem
for v in (.3,.42,.53): p=F(1,v,0,.86); q,m=fr.at(p.x,p.z); lamp(k,q,m,.27,LT,INK,mirror=True)
for v in (.66,.75): p=F(1,v,0,.84); q,m=fr.at(p.x,p.z); lamp(k,q,m,.24,LT,INK,mirror=True)
# feeding fins turned to horns, crest of blades between them
for s in (1,-1):
    limb(k,[(s*.9,-1.0,11.0,.55),(s*1.9,-1.6,12.2,.5),(s*2.2,-2.9,12.9,.36),(s*1.6,-3.9,12.5,.03)],7,DD,seg=7,studs=False)
for z,l in ((11.0,1.5),(9.9,1.9),(8.6,2.0),(7.2,1.7),(5.8,1.3)): p,m=bk.at(0,z,(0,-1,0)); k.crystal(p-m*.25,p+m*l+Vector((0,0,.7)),.42,DD,seg=4,neck=.4)
# wing tips: long hooked fingers
tip=F(1,.58)
for d in ((.9,-1.6,-1.2),(1.5,-.7,.1),(.3,-1.5,-2.2)): k.cone(tuple(tip+Vector((-.25,0,0))),tuple(tip+Vector(d)*1.25),.3,INK,mid=tuple(tip+Vector(d)*.55+Vector((.35,0,.35))),seg=5,mirror=True)
for x,z in ((3.0,7.4),(1.9,5.6)):
    p,m=bk.at(x,z,(0,-1,0)); patch(k,bk,p+m*-1.5,m,oval(0,0,1.0,.8,8),D,lift=.07,bulge=.04,mirror=True)
# squat legs
limb(k,[(.9,.5,3.0,.95),(2.0,.2,2.7,.85),(2.2,.9,1.4,.55),(2.2,.1,.5,.55)],7,B,seg=9,mirror=True); clawfoot(k,(2.25,-.35,.4),(1.7,1.9,.8),D,INK,n=3,l=.95,r=.25,nu=12,nv=5,studs=False)
k.blob((3.0,2.4,2.2),B,e=.85,nu=14,nv=7,at=(0,.5,2.9))
# tail: a whip that comes round with a sawn blade
p,r=curve([(0,1.3,2.6,.7),(-.5,3.6,1.5,.5),(-2.4,5.0,1.0,.4),(-5.0,4.2,1.6,.33),(-6.6,2.0,3.2,.27),(-6.9,.3,4.6,.22)],15); k.tube(p,r,B,seg=7,studs=False)
for i in (3,6,9,12): k.tube([p[i-1].lerp(p[i],.5),p[i],p[i].lerp(p[i+1],.5)],[r[i]*1.15,r[i]*1.3,r[i]*1.1],DD,seg=7,studs=False)
n=len(k.parts); k.slab([(0,-.3),(.75,.5),(.45,.75),(.85,1.4),(.5,1.6),(.8,2.3),(.4,2.5),(0,4.0),(-.4,2.5),(-.8,2.3),(-.5,1.6),(-.85,1.4),(-.45,.75),(-.75,.5)],.26,BONE,bevel=.08,studs=False); d=(p[-1]-p[-2]).normalized(); k.group(n,Matrix.Translation(p[-1])@Vector((0,0,1)).rotation_difference(d).to_matrix().to_4x4())
k.nostuds((0,-2.6,7.9),3.3); k.nostuds((0,-1.6,4.0),2.4); k.glow(GL,LT); zdone(k,spots=([D,'#9fb4ff'],.3))
