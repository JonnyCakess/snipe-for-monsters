import sys,math; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_a import *
k=setup('S016_Mycelord',pitch=.6,tol=.31)
M,P,D,INK,BONE,GL,CAP,SPOT='#ff3df2','#a01fb4','#5a1273','#1a0420','#f1dfd0','#5dffe4','#7a1aa6','#ffc9fa'
# gaunt high-shouldered stag body
k.blob((2.9,4.3,2.5),M,e=.55,ev=.6,nu=18,nv=9,at=(0,1.1,4.1))
k.blob((3.3,2.5,3.1),M,e=.55,ev=.6,nu=18,nv=9,taper=1.25,at=(0,-.75,4.35))
k.blob((1.9,2.5,2.4),M,e=.8,nu=14,nv=8,at=(1.15,2.45,4.0),mirror=True)
k.blob((2.2,4.2,.9),P,e=.6,nu=16,nv=6,at=(0,.7,3.02),studs=False)
for y in (.75,1.35,1.95): k.tube([(1.2,y,5.0),(1.52,y-.1,4.2),(1.4,y-.25,3.4),(.8,y-.35,2.95)],[.06,.2,.2,.05],D,seg=6,studs=False,mirror=True)
# legs: thin, knobby, cloven black hooves
k.tube([(1.15,-1.0,4.1),(1.55,-1.4,2.8),(1.4,-.95,1.75),(1.42,-1.2,.6)],[.95,.6,.36,.38],M,seg=10,mirror=True)
k.tube([(1.1,2.4,4.2),(1.5,2.0,2.9),(1.45,3.1,1.8),(1.42,2.65,.6)],[1.05,.66,.36,.38],M,seg=10,mirror=True)
for y,o in ((-1.2,-.12),(2.65,-.12)):
    k.cone((1.42,y+.25,1.75),(1.42,y+.55,2.3),.34,D,mirror=True)
    k.tube([(1.42,y,.95),(1.42,y+.02,.55)],[.44,.62],P,seg=9,studs=False,mirror=True)
    for dx in (-.24,.24): k.tube([(1.42+dx,y+.05,.75),(1.42+dx*1.1,y-.12,.3),(1.42+dx*1.2,y-.35,0)],[.3,.33,.26],INK,seg=6,studs=False,smooth=False,mirror=True)
# dark rotting shins, elbow thorns, shoulder shag
k.tube([(1.41,-1.08,2.15),(1.4,-.97,1.75),(1.42,-1.2,.6)],[.52,.46,.46],P,seg=9,studs=False,mirror=True)
k.tube([(1.44,2.95,2.15),(1.45,3.1,1.8),(1.42,2.65,.6)],[.52,.48,.46],P,seg=9,studs=False,mirror=True)
for x,y,z,l in ((1.75,-1.7,4.9,1.3),(2.05,-1.0,5.1,1.5),(1.95,-.2,5.0,1.2)): k.cone((x-.25,y,z),(x+.35,y-.1,z-l),.45,D,seg=5,mirror=True)
# neck with a ragged gill mane
k.tube([(0,-.9,4.8),(0,-1.75,5.9),(0,-2.3,6.7)],[1.35,1.05,.85],M,seg=14)
for i,(z,y,w) in enumerate(((6.0,-2.35,.75),(5.35,-2.0,1.05),(4.7,-1.75,1.3))):
    for j in range(-2,3): k.cone((j*w*.45,y-.05+abs(j)*.16,z),(j*w*.6,y-.85+abs(j)*.12,z-1.05-.35*((i+j)%2)),.42,P if (i+j)%2 else D,seg=5)
# long skull-like head, jaw hanging open
n=len(k.parts)
k.blob((2.1,1.9,1.6),M,e=.55,nu=20,nv=10,at=(0,0,.1))
k.blob((1.4,2.7,1.0),BONE,e=.5,nu=18,nv=9,at=(0,-1.6,-.2),rot=(8,0,0),studs=False)
k.blob((1.0,1.5,.35),M,e=.55,nu=16,nv=7,at=(0,-1.2,.33),rot=(14,0,0),only=('+z',))
for s in (1,): k.blob((.3,.22,.42),INK,e=1,nu=8,nv=6,at=(.3,-2.86,-.22),rot=(0,25,0),studs=False,mirror=True)
k.blob((1.15,2.2,.6),INK,e=.6,nu=14,nv=6,at=(0,-1.25,-.72),rot=(12,0,0),studs=False)
k.blob((1.25,2.3,.46),P,e=.5,nu=16,nv=6,at=(0,-1.2,-1.28),rot=(24,0,0),studs=False)
for i in range(5):
    y=-.75-.42*i; z=-.62-.03*i
    k.cone((.56,y,z),(.6,y-.05,z-.48-.18*(i%2)),.15,BONE,seg=5,mirror=True)
    if i<4: k.cone((.48,y-.1,-1.12-.42*(i*.42+.0)),(.52,y-.15,-.62-.42*(i*.42)),.13,BONE,seg=5,mirror=True)
k.cone((.3,-2.72,-.6),(.3,-2.85,-1.25),.17,BONE,seg=6,mirror=True)
k.eye((.68,-.92,.3),(.86,.5),GL,INK,yaw=20,tilt=-30,slit=.13)
k.cone((.12,-1.22,.5),(1.75,-.75,1.25),.36,D,seg=6,mirror=True)                       # brow spikes
for a in ((1.0,.1,-.25,1.9,-.1,-.75),(.95,.35,-.4,1.65,.45,-1.1)): k.cone(a[:3],a[3:],.32,D,seg=6,mirror=True)
k.tube([(.95,.35,.35),(1.7,.45,.5),(2.15,.3,.15)],[.3,.34,.02],M,seg=8,studs=False,mirror=True)   # torn ears
k.group(n,T(0,-2.7,6.8,rx=6,s=1.22))
# fungus antlers, each tine ends in a glowing cap
A=[(.55,-2.5,7.5),(1.25,-2.3,8.25),(2.35,-2.2,8.75),(3.0,-2.6,9.5),(2.9,-3.0,10.2)]
k.tube(A,[.36,.32,.27,.2,.14],BONE,seg=8,studs=False,mirror=True)
for a,b in ((A[1],(.85,-2.9,9.35)),(A[2],(2.0,-2.6,9.9)),(A[2],(3.45,-1.9,8.95)),(A[3],(3.75,-2.9,10.05))):
    k.tube([a,b],[.22,.1],BONE,seg=6,studs=False,mirror=True)
for (x,y,z),s in ((A[4],.95),((.85,-2.9,9.35),.85),((2.0,-2.6,9.9),.8),((3.45,-1.9,8.95),.8),((3.75,-2.9,10.05),.65)):
    k.blob((s,s,s*.95),GL,e=1,nu=8,nv=3,z0=0,at=(x,y,z-.08),studs=False,mirror=True)
# huge rotting cap growing out of the back
k.tube([(0,1.7,4.9),(0,1.75,6.1)],[1.2,1.5],BONE,seg=14,studs=False)
k.blob((5.5,5.4,4.3),CAP,e=.95,ev=.85,nu=26,nv=9,z0=0,at=(0,1.75,6.0),rot=(-8,0,0))
k.blob((5.0,4.9,.5),D,e=1,nu=22,nv=4,at=(0,1.75,5.98),rot=(-8,0,0),studs=False)
for i in range(16):
    a=2*math.pi*(i+.5)/16; c,s=math.cos(a),math.sin(a); l=.55+.5*((i*5)%3)/2
    k.cone((c*2.5,1.75+s*2.45,6.12-s*.34),(c*2.62,1.75+s*2.6,5.75-l-s*.34),.5,CAP,seg=5)
cap=k.parts[-18:]
for a,e,r in ((-90,38,.75),(-35,30,.55),(-148,28,.6),(20,48,.6),(95,30,.7),(165,42,.55),(60,75,.5),(-60,68,.42)):
    a,e=math.radians(a),math.radians(e); h=k.surface([p for p in k.parts if p.data.materials[0]['col']==CAP],(0,1.75,6),(math.cos(a)*math.cos(e),math.sin(a)*math.cos(e),math.sin(e)))
    p,q=h; k.tube([p-q*.12,p+q*.09,p+q*.16],[r,r,r*.8],SPOT,seg=10,studs=False)
# spore vents: small glowing caps on shoulders and rump, stubby ragged tail
for x,y,z,s in ((1.35,-1.35,5.7,.8),(1.75,-.75,5.1,.55),(1.2,3.0,4.9,.6)): k.blob((s,s,s),GL,e=1,nu=8,nv=3,z0=0,at=(x,y,z),studs=False,mirror=True)
k.cone((0,3.0,4.6),(0,4.2,3.7),.5,P,mid=(0,3.7,4.6))
k.nostuds((0,-3.6,6.9),.9)
k.glow(GL); k.studs(); k.done()
