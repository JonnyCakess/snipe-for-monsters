import sys,math; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_a import *
k=setup('S048_Sultan_Sandwyrm',pitch=.72,tol=.3)
G,O,D,INK,GL,PUR,PD,BONE='#ffd700','#e8902e','#a35f12','#2a1206','#35f0ff','#7a22c9','#4c1285','#fff0c4'
# one long body: raised tail spike, a full coil, then a striking arch
path=[]
for i in range(3): path.append((4.3-.25*i*i*.3,.2-.55*(2-i)*.8,3.7-1.05*i))
for i in range(12):
    a=math.radians(5+27*i); path.append((3.05*math.cos(a),1.4+2.7*math.sin(a),1.15+.05*i))
path=[(4.6,-.6,4.4),(4.5,-.3,3.2),(4.0,.4,2.0)]+[p for p in path[3:]]
path=path[:-1]+[(.9,-.2,2.6),(0,1.2,3.6),(0,2.3,5.0),(0,2.1,6.4),(0,.9,7.3),(0,-.6,7.4)]
rad=[.04,.42,.7]+[.95+.04*i for i in range(11)]+[1.4,1.45,1.45,1.5,1.55,1.6]
k.tube(path,rad,G,seg=16)
# dark armour rings biting into the body
P=[Vector(p) for p in path]
for i in range(3,len(P)-1):
    if i in (13,14): continue
    d=(P[i+1]-P[i-1]).normalized(); k.tube([P[i]-d*.17,P[i]+d*.17],[rad[i]+.13,rad[i]+.13],O,seg=14,studs=False)
# belly scutes up the raised throat
for i,(y,z,rx) in enumerate(((.15,4.6,-20),(.45,5.35,0),(.35,6.0,30))): k.box((1.9,.5,.62),O,bevel=.13,at=(0,y+.35,z),rot=(rx,0,0),only=('-y',))
# hooked back spines
for (x,y,z),(dx,dy,dz) in (((0,1.6,8.7),(0,1.1,1.0)),((0,3.0,7.8),(0,1.5,.7)),((0,3.7,6.4),(0,1.5,.3)),((0,3.6,5.0),(0,1.3,.1))): k.cone((x,y-.3,z-.25),(x+dx,y+dy,z+dz),.5,D,mid=(x+dx*.6,y+dy*.7,z+dz*.35),seg=6)
for i in (4,6,8,10,12):
    p=P[i]; c=Vector((0,1.4,p.z)); o=(p-c).normalized(); q=p+o*rad[i]*.85; k.cone(q,q+o*.95+Vector((0,0,.75)),.38,D,seg=6)
# head: a ring-shaped grinder mouth
n=len(k.parts)
k.tube([(0,1.0,0),(0,0,.05),(0,-1.0,0),(0,-1.45,0)],[1.6,2.0,2.2,2.0],G,seg=20)
k.tube([(0,-1.2,0),(0,-1.62,0)],[2.05,1.82],O,seg=20,studs=False)
k.tube([(0,-1.5,0),(0,-1.68,0)],[1.62,1.55],INK,seg=20,studs=False)
k.tube([(0,-1.6,0),(0,-1.73,0)],[.95,.85],PD,seg=14,studs=False); k.tube([(0,-1.6,0),(0,-1.79,0)],[.5,.42],GL,seg=12,studs=False)
for i in range(14):
    a=2*math.pi*(i+.5)/14; c,s=math.cos(a),math.sin(a); l=.78 if i%2 else 1.05; k.cone((c*1.72,-1.55,s*1.72),(c*(1.72-l),-2.15,s*(1.72-l)),.27,BONE,seg=6)
for i in range(9):
    a=2*math.pi*i/9; c,s=math.cos(a),math.sin(a); k.cone((c*1.02,-1.65,s*1.02),(c*.5,-1.95,s*.5),.16,BONE,seg=5)
# scything mandibles
for a in (-28,208): 
    c,s=math.cos(math.radians(a)),math.sin(math.radians(a)); k.tube([(c*1.7,-.4,s*1.7),(c*2.65,-1.5,s*2.65),(c*2.45,-2.8,s*2.5),(c*1.2,-3.4,s*1.6)],[.55,.45,.3,.02],D,seg=8,studs=False)
# four eyes on an armoured ledge above the mouth
k.blob((3.5,2.0,1.6),G,e=.55,nu=20,nv=9,at=(0,-.35,2.05))
k.eye((.7,-1.42,2.2),(1.15,.5),GL,INK,yaw=8,tilt=-24,slit=.15)
k.eye((1.68,-1.0,2.55),(.72,.36),GL,INK,yaw=34,tilt=-34,slit=.16,nu=10)
k.slab([(-.05,-.28),(.5,-.02),(1.9,.62),(2.35,1.25),(1.6,.95),(.3,.42),(-.05,.35)],.8,D,bevel=.1,at=(0,-1.3,2.62),studs=False,mirror=True)
# ragged war-turban, jewel, torn trailing cloth
for i,(r,z,rt,tx) in enumerate(((1.75,3.3,.52,-8),(1.5,3.8,.5,10),(.95,4.15,.45,-6))):
    m=len(k.parts); pts=[(r*math.cos(2*math.pi*j/16),r*.95*math.sin(2*math.pi*j/16),0) for j in range(17)]; k.tube(pts,[rt]*17,PUR if i%2==0 else PD,seg=9,only=('-y','+y','+x','-x')); k.group(m,T(0,.35,z,rx=-10+tx*.5,ry=tx))
k.blob((2.0,1.9,1.5),PUR,e=.9,nu=16,nv=8,at=(0,.35,4.1))
k.tube([(0,-1.72,3.75),(0,-1.98,3.75)],[.62,.55],'#ffe98a',seg=8,smooth=False,studs=False); k.blob((.72,.5,.78),'#ff3d6e',e=1,nu=8,nv=5,at=(0,-2.0,3.75),smooth=False,studs=False)
k.crystal((0,-1.45,4.2),(0,-.7,5.7),.3,'#ffe98a',seg=5)
k.slab([(-.6,0),(.6,0),(.75,-1.3),(1.1,-2.6),(.45,-2.1),(.2,-3.0),(-.2,-2.0),(-.75,-2.7),(-.6,-1.2)],.2,PD,bevel=.05,at=(0,2.0,3.4),rot=(42,0,0),only=('+y',))
k.group(n,T(0,-1.3,7.2,rx=6))
# tattered leathery wings
w=[(0,-.3),(0,.6),(1.2,2.0),(3.3,2.9),(2.75,1.9),(3.4,1.35),(2.4,.95),(2.7,.1),(1.7,.3),(1.3,-.6),(.7,-.25)]
k.slab(w,.28,O,bevel=.06,at=(1.0,2.4,5.6),rot=(0,0,26),mirror=True,only=('-y','+y'))
c,s=math.cos(math.radians(26)),math.sin(math.radians(26)); q=lambda x,z:(1.0+x*c,2.4+x*s,5.6+z)
for ex,ez in ((3.3,2.9),(3.4,1.35),(2.7,.1)): k.tube([q(0,.2),q(ex*.5,ez*.6+.15),q(ex*1.07,ez*1.07)],[.26,.18,.02],D,seg=6,studs=False,mirror=True)
k.glow(GL); k.studs(); k.done(views=((-28,10),(0,4),(142,16)))
