import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z18 import *
k=zsetup('S139_Orbit_Eel',pitch=.74)
B,BL,BD,PL,EY,G,GL_,GD,VI='#ff8ad8','#ffd3f1','#e04fae','#4a1450','#c8ff3a','#ffc23d','#fff0bf','#b9761a','#7b4fd0'
# moray that has wound itself through the broken ring of a dead planet
RM=T(.1,1.2,5.25,rx=74,rz=20)@T(ry=0)
orbit(k,RM,[(2.95,3.4,.5,GL_),(3.48,4.75,.66,G),(4.83,5.3,.42,VI)],a0=78,a1=392,seg=22,seed=5,jag=16)
for a,rr,s_,c,t in ((48,4.2,1.0,G,(20,30,0)),(64,3.5,.62,GL_,(50,10,20)),(38,5.0,.55,VI,(10,40,0))):            # the broken piece: lumps on their way out, held by a spine of gold wire
    v=RM@Vector((rr*cos(rad(a)),rr*sin(rad(a)),.05)); hb.rock(k,(s_*1.3,s_,s_*1.1),c,tuple(v),rot=t,nu=7,nv=4,j=.14,seed=int(a),studs=False)
k.tube([RM@Vector((q*cos(rad(a)),q*sin(rad(a)),0)) for a,q in ((26,4.1),(38,4.6),(48,4.2),(64,3.6),(82,3.9))],[.14,.1,.1,.1,.14],GD,seg=4,studs=False,smooth=False)
P=[(4.9,-1.6,9.0,.05),(5.35,-.2,8.0,.4),(5.0,1.7,6.2,.68),(3.2,3.1,4.2,.88),(1.0,2.4,2.9,1.0),(-1.0,-.3,2.0,1.08),(-3.1,-1.8,1.3,1.12),(-5.0,-.9,1.9,1.12),(-5.3,1.5,3.8,1.12),(-3.4,3.2,5.8,1.14),(-1.0,2.0,6.7,1.18),(.2,-.6,7.3,1.2),(.1,-2.4,7.5,1.15)]
p,r=curve(P,34); k.tube(p,r,B,seg=12); o=k.parts[-1]; m=len(p)-1; C=Vector((0,1.2,5.0))
def up(i,t): d=(p[i]-C)*.55+Vector((0,0,1.6)); return d
def side(c):
    i=min(range(m+1),key=lambda j:(p[j]-c).length); return (c-p[i]).normalized().dot((lambda t,u:(u-t*u.dot(t)).normalized())((p[min(i+1,m)]-p[max(i-1,0)]).normalized(),up(i,None)))
tone(k,o,BL,lambda c,n:side(c)<-.55)
S=Surf(o); keel(k,p,r,up,lambda q:.5+.9*sin(pi*q)**.6,PL,BD,i0=1,i1=31)
for i in range(4,32,3):                                              # dark saddles with a light in each
    t=(p[i+1]-p[i-1]).normalized(); u=up(i,t); u=(u-t*u.dot(t)).normalized(); w=t.cross(u)
    for s in (1,-1): d=u*.35+w*s; l,n=S.out(p[i],d); patch(k,S,p[i],d,oval(0,0,.85*r[i],1.0*r[i],7),PL,lift=.05); patch(k,S,p[i],d,oval(0,0,.36*r[i],.42*r[i],5),EY if i%2 else BL,lift=.12)
# head: bowed jaws that touch only at the hooks
n=len(k.parts)
limb(k,[(0,1.6,.1,1.2),(0,.3,.45,1.55),(0,-1.2,.75,1.2),(0,-2.7,.85,.8),(0,-3.8,.35,.52),(0,-4.15,-.35,.03)],10,B,seg=12); U=Surf(k.parts[-1]); tone(k,k.parts[-1],PL,lambda c,n:n.z<-.55 and c.y<-.6)
i1=len(k.parts); limb(k,[(0,1.2,-.4,1.0),(0,-.1,-1.25,1.1),(0,-1.6,-2.2,.85),(0,-2.9,-2.3,.62),(0,-3.75,-1.6,.42),(0,-3.95,-.85,.03)],9,BL,seg=11,studs=False); L_=Surf(k.parts[-1]); tone(k,k.parts[-1],PL,lambda c,n:n.z>.5 and c.y<-.2)
k.blob((1.9,1.8,2.0),PL,e=.9,nu=9,nv=5,at=(0,-.35,-.45),studs=False)
for i,(y,l) in enumerate(((-.9,.75),(-1.5,1.1),(-2.1,.8),(-2.7,1.25),(-3.2,.8),(-3.6,.95))):
    for s in (1,-1): q,nn=U.out((0,y,.7),(s*.95,0,-.62)); needle(k,q-nn*.12,q+Vector((s*.12,-.25,-l)),.17,STAR,bow=(s*.12,-.05,0))
for i,(y,z,l) in enumerate(((-1.1,-1.85,.7),(-1.75,-2.2,1.05),(-2.35,-2.3,.75),(-2.9,-2.25,1.05),(-3.35,-1.95,.7))):
    for s in (1,-1): q,nn=L_.out((0,y,z),(s*.9,0,.5)); needle(k,q-nn*.12,q+Vector((s*.1,-.3,l)),.16,STAR,bow=(s*.12,0,0))
for s in (1,-1): k.blob((.5,.4,.36),PL,e=1,nu=6,nv=3,at=(s*.42,-3.35,1.12),rot=(20,0,s*20),studs=False)
geye(k,U,(0,-.45,.55),(.8,-.6,.36),[(-.75,-.36),(.0,-.5),(.72,-.05),(.95,.5),(.1,.4),(-.5,.05)],EY,INK,s=1.05,slit=(.08,-.05,.17,.72))
for s in (1,-1):                                                     # brows: splinters of the ring, grown into the skull
    limb(k,[(s*.3,-2.35,1.62,.12),(s*.95,-1.45,1.95,.36),(s*1.65,-.2,2.1,.42),(s*2.15,1.2,2.9,.3),(s*2.3,2.3,4.1,.02)],7,G,seg=4,studs=False,smooth=False); limb(k,[(s*1.5,.3,1.3,.15),(s*2.0,1.0,1.6,.3),(s*2.6,2.2,2.5,.02)],4,GL_,seg=4,studs=False,smooth=False)
keel(k,[Vector((0,y,z)) for y,z in ((1.6,1.2),(.9,1.7),(.2,1.95),(-.6,1.9),(-1.3,1.8))],[.1]*5,lambda i,t:Vector((0,0,1)),lambda q:.7+.8*sin(pi*q),PL,BD)
k.group(n,T(.1,-2.5,7.55,rx=10,ry=-4,rz=8))

k.group(0,Matrix.Diagonal((.92,1,1.03,1)))
k.nostuds((0,-6,7),1.8); k.glow(EY); zdone(k,spots=([BL,BD],.35,lambda c,src:src==B))
