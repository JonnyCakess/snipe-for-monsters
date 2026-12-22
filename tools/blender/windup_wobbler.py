import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z11 import *
k=zsetup('S081_Windup_Wobbler',pitch=.83)
Y,YD,BL,BD,RD,ST,SD,INK,GL,BR='#ffd23f','#c98a12','#1f8f9e','#125763','#d8342c','#aeb9c4','#59636f','#1b1420','#ff3a2a','#b3792a'
# lower half: weighted roly-poly bowl
O=(0,0,3.2)
low=hb.lathe(k,[(0,0),(1.5,.12),(2.6,.75),(3.3,1.75),(3.55,2.8),(3.45,3.75),(0,3.7)],Y,seg=26); lo=Surf(k.parts[-1])
tone(k,low,BL,lambda c,n: c.z<1.5+(1.15 if int((math.degrees(math.atan2(c.y,c.x))+720)//(360/13))%2 else 0))
def rim(z,r,jag,down,col=ST,n=17):                              # rolled tin edge with torn points
    k.tube([(r*cos(rad(a)),r*sin(rad(a)),z) for a in range(0,361,20)],[.2]*19,col,seg=5,studs=False,smooth=False)
    s=-1 if down else 1; L=[]
    for i in range(n):
        a=rad(-90+(i-(n-1)/2)*12.5); d=Vector((cos(a),sin(a),0)); h=jag[i%len(jag)]; L.append((d*(r-.08)+Vector((0,0,z)),d*(r+.12)+Vector((.12*(-1)**i,0,z+s*h)),.36,d))
    sharkteeth(k,L,ST)
rim(3.8,3.45,(.75,1.15,.55,.95),False)
hb.lathe(k,[(2.9,3.72),(2.9,3.86),(0,3.8)],INK,seg=16,studs=False)
# gears that never stop: they are the bite
gear(k,2.1,13,.4,ST,T(-.55,-1.5,3.6,ry=6),tooth=.62,hub=SD); gear(k,1.35,9,.4,BR,T(1.75,-1.75,4.5,ry=12),tooth=.5,hub=SD); gear(k,1.0,8,.35,BR,T(-2.0,-1.9,5.3),tooth=.4,hub=SD)
k.tube([(0,.6,3.4),(0,.6,7.5)],[1.5,1.7],INK,seg=10,studs=False)
spring(k,[(1.1,.4,3.6),(1.3,.3,7.6)],.5,4,.12,ST)
# upper half, thrown back on its hinge
n=len(k.parts)
up=hb.lathe(k,[(0,.1),(3.45,.1),(3.5,1.0),(3.2,2.15),(2.45,3.05),(1.2,3.6),(0,3.75)],Y,seg=26); hd=Surf(k.parts[-1])
tone(k,up,RD,lambda c,n: c.z>2.95 and n.z>.3)
rim(.06,3.47,(1.05,.6,1.35,.8,.55),True)
E=[(-1.15,.5),(-.95,-.25),(-.3,-.6),(.5,-.5),(1.1,.0)]
for s,q in ((-1,1.18),(1,1.0)):
    P=[(s*x*q,z*q) for x,z in E]; cx,cz=s*1.32,1.38
    decal(k,hd,poly(cx,cz,P,s*6,1.24,2),INK,lift=.06); decal(k,hd,poly(cx,cz,P,s*6,.95,2),GL,lift=.15,bulge=.09); decal(k,hd,oval(cx,cz-.08,.17,.85*q,7),INK,lift=.31)
# brow: two clock hands on one screw
def hand(tip,w,col):
    a=Vector((0,-3.4,1.45)); b,m=hd.at(*tip); b=b+m*.4; d=b-a; u=Vector((-d.z,0,d.x)).normalized(); P=[a-d*.12,a+d*.1-u*w*.5,a+d*.62-u*w*.35,a+d*.66-u*w,b,a+d*.66+u*w,a+d*.62+u*w*.35,a+d*.1+u*w*.5]
    P=[Vector((p.x,min(p.y,hd.at(p.x,p.z)[0].y)-.3,p.z)) for p in P]; V=P+[p+Vector((0,.3,0)) for p in P]; m=len(P)
    k.mesh(V,[tuple(range(m)),tuple(range(2*m-1,m-1,-1))]+[(i,(i+1)%m,m+(i+1)%m,m+i) for i in range(m)],col,studs=False,smooth=False)
hand((-3.0,3.0),.4,BD); hand((2.45,2.55),.5,BD); k.blob((.8,.5,.8),ST,e=1,nu=8,nv=4,at=(0,-3.72,1.45),studs=False)
drawn(k,hd,(0,0,1),[pit(-40,30),pit(-34,42),pit(-38,52),pit(-28,62)],INK,.07); drawn(k,hd,(0,0,1),[pit(-34,42),pit(-22,45),pit(-16,40)],INK,.06)
k.group(n,T(0,3.3,3.9)@T(rx=-25)@T(0,-3.3,0))
k.box((1.5,.5,1.1),SD,bevel=.08,at=(0,3.55,3.95),studs=False)
# key in the back
key(k,(1.2,2.3,6.6),(.42,.42,.9),1.9,.4,ST,SD,w=.42,s=1.6,up=(.25,-1,.2))
# spring arms with tin grabs
for s,P in ((-1,[(-3.2,-.3,3.0),(-4.4,-.8,3.3),(-5.2,-2.0,4.2)]),(1,[(3.2,-.3,3.0),(4.5,-1.0,2.4),(4.9,-2.6,2.2)])):
    k.blob((1.2,1.2,1.2),SD,e=1,nu=8,nv=5,at=P[0],studs=False); spring(k,P,.42,5,.12,ST,per=8); k.tube(P,[.14]*3,SD,seg=5,studs=False)
    h=Vector(P[-1]); f=Vector((-s*.1,-1,.5 if s<0 else -.1)).normalized(); sd=f.cross(Vector((0,0,1))).normalized(); k.blob((1.3,1.1,1.3),RD,e=.7,nu=10,nv=6,at=h,studs=False)
    for u in (1,-1): k.tube([h+sd*u*.35,h+sd*u*1.15+f*.7,h+sd*u*1.0+f*1.6,h+sd*u*.1+f*2.3],[.34,.36,.28,.02],BD,seg=5,studs=False,smooth=False)
chips(k,lo,O,[(pit(-60,-8),.42),(pit(-122,2),.34),(pit(-95,-22),.4),(pit(40,-5),.45),(pit(140,-15),.4),(pit(-20,4),.3)],ST)
k.group(0,T(0,0,0,ry=-9,rx=5)); 
k.nostuds((-.6,-3.2,6.0),2.6); k.glow(GL); zdone(k,spots=([YD],.15))
