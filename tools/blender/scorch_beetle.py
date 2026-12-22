import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z13 import *
k=zsetup('S100_Scorch_Beetle',pitch=.88)
Y,YD,BK,DK,INK,O,HOT,RD,GL='#ffc12e','#e08a12','#2a2226','#443a40','#120c0e','#ff7a1f','#fff08a','#e8371a','#ff4a2a'
# bombardier beetle as a gun carriage: gold wing cases thrown open over a molten back, abdomen bent over them as a cannon
k.blob((6.2,8.6,2.7),BK,e=.8,ev=.75,nu=20,nv=7,at=(0,1.0,2.7)); bd=Surf(k.parts[-1]); C=(0,1.0,2.7)
k.blob((4.6,6.6,1.6),O,e=.85,nu=16,nv=6,at=(0,1.3,3.65),studs=False); mb=Surf(k.parts[-1])
crustplates(k,mb,(0,1.3,3.3),cells(26,5),[BK,DK],gap=.26,lift=.2,scale=(1,1.4,.55),keep=lambda d:d.z>.1)
# wing cases
def elytron(s):
    O_=Vector((s*.8,-1.9,4.0)); X=Vector((s*.74,-.1,.66)).normalized(); Yv=Vector((s*.5,.84,.2)).normalized(); N=X.cross(Yv).normalized()*s
    def fn(u,v):
        w=5.6*sin(pi*min(1,v*.86+.10))**.62; q=u*w; return O_+Yv*(v*7.2)+X*q+N*(1.15*sin(pi*(.12+.8*u))*sin(pi*(.1+.8*v))+.1)
    o=hb.sheet(k,fn,6,8,.34,Y,edge=.7,smooth=False,studs=True); tone(k,o,'#d9431a',lambda c,m:m.dot(N)<0); return fn,N
for s in (1,-1):
    fn,N=elytron(s)
    for u,v,r in ((.45,.22,.5),(.7,.45,.62),(.35,.62,.5),(.62,.8,.4)):                                       # scorch marks
        p=fn(u,v); a=(fn(u+.05,v)-fn(u-.05,v)).normalized(); b=(fn(u,v+.05)-fn(u,v-.05)).normalized(); m=a.cross(b).normalized(); m=m if m.z>0 else -m
        V=[p+m*.3]+[p+m*.24+(a*cos(t*pi/4)+b*sin(t*pi/4))*r*(1.3 if t%2 else .75) for t in range(8)]; V+=[q-m*.2 for q in V]; F=[(0,1+t,1+(t+1)%8) for t in range(8)]+[(9,10+(t+1)%8,10+t) for t in range(8)]+[(1+t,10+t,10+(t+1)%8,1+(t+1)%8) for t in range(8)]
        k.mesh(V,F,BK,studs=False,smooth=False)
    k.tube([fn(0,v) +N*.05 for v in (0,.25,.5,.75,1)],[.26,.3,.3,.26,.1],YD,seg=5,studs=False)
# cannon abdomen
P,R_=curve([(0,3.6,2.9,1.7),(0,5.4,3.3,1.6),(0,6.1,5.1,1.4),(0,5.0,6.6,1.2),(0,3.2,7.0,1.05)],9); i=len(k.parts); k.tube(P,R_,BK,seg=10)
for j in (1,3,5,7):
    a,b=P[j],P[j+1]; m=(a+b)/2; d=(b-a).normalized()*.17; k.tube([m-d,m+d],[R_[j]*1.12,R_[j]*1.09],(YD,IRON)[j==7],seg=10,studs=False,smooth=False)
d=(P[-1]-P[-2]).normalized(); q=P[-1]; k.tube([q-d*.2,q+d*.35,q+d*.8],[1.15,1.3,1.6],IRON,seg=10,studs=False,smooth=False); k.tube([q+d*.5,q+d*.9],[1.25,1.27],INK,seg=10,studs=False)
fire(k,q+d*.6,2.9,.9,[RD,O,HOT,Y],d=d+Vector((0,0,.45)),seg=7); fire(k,q+d*.6+Vector((.45,0,0)),1.5,.42,[RD,O,Y,O],d=d+Vector((.5,0,.3))); fire(k,q+d*.6+Vector((-.45,0,0)),1.7,.42,[RD,O,Y,O],d=d+Vector((-.5,0,.5)))
# neck shield and head
hb.lathe(k,[(0,-.9),(3.0,-.9),(3.5,0),(2.9,.9),(0,1.2)],Y,seg=16,sy=.62,rot=(74,0,0),at=(0,-3.0,3.5))
for x,z,l in ((1.0,4.6,1.0),(2.3,4.0,1.2)): k.cone((x*1.1,-3.1,z+.55),(x*1.5,-3.9,z+.9+l),.4,BK,seg=5,smooth=False,mirror=True)
n=len(k.parts); k.blob((4.4,3.0,2.7),BK,e=.75,ev=.75,nu=18,nv=7); hd=Surf(k.parts[-1])
cyc(k,(0,-1.42,.52),2.1,1.35,GL,INK,pit=14,core=HOT)
for s in (1,-1): k.slab([(s*x,z) for x,z in [(-.12,-.3),(1.0,.05),(2.5,.9),(2.0,1.15),(.9,.8),(-.1,.4)]][::s],.8,YD,bevel=.12,at=(s*.12,-1.3,1.3),rot=(-18,0,s*16),studs=False)
decal(k,hd,poly(0,-.72,[(-1.1,.16),(-.5,.0),(0,.18),(.5,.0),(1.1,.16),(.8,-.42),(0,-.55),(-.8,-.42)],sub=2),RD,lift=.06)
teeth(k,hd,[(-.95,-.55),(-.5,-.68),(0,-.62),(.5,-.68),(.95,-.55)],[.35,.6,.4],HOT,r=.18,out=.2,seg=4,smooth=False)
# mandibles: jagged shears, inner edge still red from the forge
for s in (1,-1):
    ou=[(1.3,-.4),(3.1,-.7),(4.2,-1.9),(4.1,-3.4),(2.7,-4.8)]; inn=[(2.2,-3.9),(2.9,-3.7),(2.0,-3.1),(2.9,-2.7),(1.8,-2.2),(2.4,-1.8),(1.0,-1.4)]
    def sl(P,th,c,z): k.mesh([(s*x,y,z-.14*y+th/2*(1-.12*abs(y))) for x,y in P]+[(s*x,y,z-.14*y-th/2*(1-.12*abs(y))) for x,y in P],[tuple(range(len(P))),tuple(range(len(P),2*len(P)))[::-1]]+[(a,(a+1)%len(P),(a+1)%len(P)+len(P),a+len(P)) for a in range(len(P))],c,studs=False,smooth=False)
    sl(ou+inn,.85,BK,-.45); sl([(2.75,-4.5)]+[(x-.22,y) for x,y in inn]+[(1.5,-1.0),(2.75,-1.3),(3.4,-2.2),(3.3,-3.3)],.5,O,-.45)
    k.tube([(s*.7,-1.0,1.1),(s*1.7,-2.0,2.5),(s*3.2,-2.4,2.9),(s*4.2,-2.9,2.3)],[.17,.14,.13,.12],BK,seg=5,studs=False); k.blob((.75,.75,.75),O,e=1,nu=7,nv=4,at=(s*4.25,-2.95,2.25),studs=False)
k.group(n,T(0,-4.3,3.0,rx=10,s=1.3))
# legs
for a,b,c,e in (((2.2,-2.0,2.4),(4.3,-3.0,3.5),(5.4,-3.7,1.2),(5.9,-4.4,0)),((2.6,.6,2.3),(4.9,.6,3.3),(6.1,.6,1.2),(6.8,.5,0)),((2.3,3.2,2.3),(4.3,4.4,3.3),(5.3,5.6,1.2),(5.9,6.5,0))):
    limb(k,[(*a,.62),(*b,.6)],2,BK,seg=7,mirror=True); limb(k,[(*b,.6),(*c,.44)],2,YD,seg=7,mirror=True); k.cone(c,e,.42,INK,seg=5,smooth=False,mirror=True)
    k.crystal(b,(b[0]*1.1,b[1]*1.05,b[2]+1.0),.32,INK,seg=4,neck=.3,mirror=True)
k.nostuds((0,-6,2.6),1.8); k.glow(GL,HOT); zdone(k)
