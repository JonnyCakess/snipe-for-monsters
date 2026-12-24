from helpers_event import *
m=E('S148_Deadnose'); k=m.k
B,D,F,BL='#6b4a33','#3f2919','#a78a6a','#39e08a'
# body with the ribs showing, neck, head
k.blob((3.0,5.0,2.9),B,e=.55,nu=26,nv=12,at=(0,1.2,4.3)); k.blob((2.6,2.0,2.3),INK,e=.7,nu=18,nv=10,at=(.35,.9,3.95),studs=False)
for i in range(5):
    y=-.35+i*.62
    for sx in (1,): k.tube([(sx*.7,y,5.55),(sx*1.75,y-.05,4.7),(sx*1.7,y-.1,3.6),(sx*.8,y-.15,2.95)],[.17,.2,.18,.1],BONE,seg=8,studs=False)
k.tube([(0,-.9,4.8),(0,-1.9,5.9),(0,-2.5,6.9)],[1.25,1.0,1.0],B,seg=16); k.tube([(0,-1.05,4.4),(0,-2.1,5.35)],[1.1,.85],F,seg=12,studs=False)
k.blob((2.3,2.5,2.1),B,e=.5,nu=24,nv=12,at=(0,-2.9,7.5)); k.blob((1.65,2.1,1.2),F,e=.55,nu=20,nv=10,at=(0,-4.2,7.15),studs=False)
# open rotten jaw
k.box((1.4,2.0,.42),D,bevel=.12,at=(0,-3.95,6.05),rot=(12,0,0),studs=False); k.blob((1.3,1.7,.7),INK,e=.7,nu=14,nv=8,at=(0,-3.95,6.45),studs=False)
for sx in (1,-1):
    for i in range(4): y=-3.3-i*.5; m.cone((sx*.66,y,6.75),(sx*.7,y-.05,6.15),.15,BONE); m.cone((sx*.62,y-.2,6.2),(sx*.66,y-.25,6.75),.14,BONE)
for x in (-.35,0,.35): m.cone((x,-5.05,6.8),(x,-5.2,6.1),.15,BONE)
# glowing nose, eyes
k.blob((1.05,.95,1.0),'#ff1f2a',e=.95,nu=16,nv=10,at=(0,-5.2,7.45),studs=False); k.blob((.32,.2,.3),'#ffb3a8',e=1,nu=8,nv=6,at=(-.22,-5.6,7.68),studs=False)
m.eye(.72,-3.98,8.05,.8,.5,BL,tilt=26); k.box((1.1,.6,.35),D,bevel=.1,at=(.72,-3.95,8.5),rot=(0,-26,0),mirror=True,studs=False)
# antlers with torn lights
for sx in (1,-1):
    k.tube([(sx*.7,-2.6,8.4),(sx*1.5,-2.3,9.5),(sx*2.7,-2.2,10.1),(sx*3.1,-2.5,11.3)],[.36,.32,.26,.03],BONE,seg=9,studs=False)
    for a,b in (((1.5,-2.3,9.5),(1.1,-2.7,10.9)),((2.1,-2.25,9.85),(2.0,-2.6,11.5)),((2.7,-2.2,10.1),(3.9,-2.5,10.4))): m.cone((sx*a[0],a[1],a[2]),(sx*b[0],b[1],b[2]),.23,BONE)
    k.slab([(0,0),(1.3,.35),(1.7,0),(1.1,-.35)] if sx>0 else [(0,0),(-1.1,-.35),(-1.7,0),(-1.3,.35)],.3,B,at=(sx*1.0,-2.5,7.9),rot=(0,0,0),bevel=.08,studs=False)
W=[(-3.0,-2.5,10.6),(-2.2,-2.9,9.7),(-1.2,-2.95,9.9),(0,-2.9,9.0),(1.2,-2.95,9.9),(2.2,-2.9,9.7),(3.0,-2.5,10.6)]; k.tube(W,[.07]*7,'#14361f',seg=6,studs=False)
for p,c in zip(W[1:-1],('#ff4a3d','#ffd23a','#3db8ff','#5be26a','#ff4fd0')): k.blob((.42,.42,.6),c,e=1,nu=10,nv=6,at=(p[0],p[1]-.05,p[2]-.38),studs=False)
# legs: one front leg is only bone, hooves
for x,y,c in ((1.0,-.6,B),(-1.0,-.6,BONE),(1.0,3.0,B),(-1.0,3.0,B)):
    r=.5 if c==B else .24; k.tube([(x,y,3.6),(x*1.15,y+(.35 if y>0 else -.15),2.0),(x*1.15,y-.05,.7)],[r*1.35,r,r*.85],c,seg=10,studs=c==B); k.box((1.0,1.15,.75),INK,bevel=.14,at=(x*1.15,y-.15,.38),studs=False)
    if c==BONE: k.blob((.7,.7,.6),BONE,e=.9,nu=10,nv=6,at=(x*1.15,y-.15,2.0),studs=False)
# broken harness with bells, stump tail, patches
k.tube([(0,-.55,4.4),(0,-.95,4.5)],[1.75,1.7],RED,seg=18,studs=False)
for x,z in ((-1.3,3.4),(0,2.85),(1.3,3.4)): k.blob((.62,.62,.62),GOLD,e=1,nu=12,nv=8,at=(x,-1.25,z),studs=False)
m.cone((0,3.5,5.2),(0,4.7,6.1),.55,F)
for x,y,z in ((-1.5,1.6,4.8),(-1.48,.4,3.9),(-1.4,2.6,4.0)): k.blob((.25,.7,.6),BL,e=1,nu=10,nv=6,at=(x,y,z),studs=False)
m.done(views=((-38,10),(-8,6),(140,12)))
