from helpers_event import *
m=E('S150_Krampus',pitch=.7); k=m.k
B,D,F,SK,GL='#4a2b22','#2a1613','#6b4236','#8c1a22','#ffb52e'
# goat legs, hooves
for sx in (1,-1):
    k.tube([(sx*1.15,.3,4.2),(sx*1.75,-.35,2.9),(sx*1.6,.75,1.7),(sx*1.65,.1,.7)],[1.15,.95,.6,.5],B,seg=14); k.box((1.25,1.5,.85),INK,bevel=.16,at=(sx*1.65,-.15,.42),studs=False)
    for i in range(6): a=i*1.05; m.cone((sx*1.6+math.cos(a)*.55,.5+math.sin(a)*.5,1.9),(sx*1.62+math.cos(a)*.75,.45+math.sin(a)*.7,1.0),.26,D)
# huge hunched torso in a torn red coat with dirty fur trim
k.blob((5.0,3.6,3.9),SK,e=.45,ev=.5,nu=28,nv=12,taper=1.25,at=(0,.35,5.9)); k.blob((2.3,.9,3.4),F,e=.6,nu=18,nv=10,at=(0,-1.35,5.9))
for sx in (1,-1): k.tube([(sx*1.55,-1.5,7.7),(sx*1.2,-1.75,6.4),(sx*1.35,-1.55,4.4)],[.42,.4,.36],SNOW,seg=10,studs=False)
for i in range(16):
    a=2*math.pi*(i+.5)/16; x,y=math.cos(a),math.sin(a); l=.8+.6*((i*5)%3)/2; m.cone((x*2.1,.3+y*1.55,4.6),(x*2.35,.3+y*1.75,4.0-l),.52,SK if i%2 else '#6a1119',seg=6)
k.tube([(0,.2,4.75),(0,.2,5.2)],[2.3,2.32],INK,seg=22,studs=False); k.box((1.3,.35,1.0),GOLD,bevel=.1,at=(0,-2.0,5.0),studs=False)
# shoulders of fur
for i in range(15):
    a=math.pi*(i-2)/10.0; x,y=math.cos(a),math.sin(a); m.cone((x*2.3,.45+y*1.3,7.9),(x*3.3,.5+y*2.1,7.2+.35*(i%3)),.62,SNOW if i%2 else '#c9d3de',seg=6)
# head thrust forward, brow, eyes, snout maw, long tongue
k.blob((3.3,3.1,2.8),B,e=.48,nu=26,nv=12,at=(0,-1.45,8.9)); k.box((1.65,.8,.55),D,bevel=.14,at=(.86,-2.95,9.75),rot=(0,-24,0),mirror=True,studs=False); m.eye(.85,-2.88,9.25,1.05,.6,GL,tilt=24)
k.blob((2.1,1.5,1.1),F,e=.55,nu=18,nv=8,at=(0,-3.1,8.45),studs=False); k.blob((.75,.4,.45),INK,e=.9,nu=12,nv=6,at=(0,-3.85,8.75),studs=False)
k.blob((2.8,1.2,1.35),INK,e=.6,nu=22,nv=8,at=(0,-2.75,7.65),studs=False); k.box((2.7,1.6,.6),D,bevel=.15,at=(0,-2.6,6.95),only=('-y','+x','-x'))
m.teeth(2.5,-3.3,8.1,7.15,8,.75,.21,BONE,curve=.35)
for sx in (1,-1): m.cone((sx*1.25,-3.1,7.2),(sx*1.5,-3.5,8.75),.28,BONE)
k.tube([(0,-2.7,7.5),(.1,-3.7,7.35),(.35,-4.1,6.3),(.1,-4.0,5.1),(.5,-4.3,4.2),(.9,-4.7,4.0)],[.6,.58,.5,.42,.3,.03],'#ff2f5e',seg=12,studs=False)
for i in range(7): x=-.9+i*.3; m.cone((x,-3.0,6.75),(x*.8,-3.3-.1*(3-abs(i-3)),5.6-.4*(3-abs(i-3))),.34,'#d9dfe8',seg=6)
# giant curled ridged horns
for sx in (1,-1):
    P=[(1.0,-1.1,9.95),(2.0,-.7,11.1),(3.5,-.3,11.6),(4.7,-.5,10.9),(5.0,-1.1,9.7),(4.3,-1.7,9.0)]; Rr=[.78,.74,.62,.48,.32,.02]
    k.tube([(sx*x,y,z) for x,y,z in P],Rr,'#cbb890',seg=12,studs=False)
    for i in range(4):
        for t in (.25,.7):
            p=[P[i][q]+(P[i+1][q]-P[i][q])*t for q in range(3)]; n=[P[i][q]+(P[i+1][q]-P[i][q])*(t+.12) for q in range(3)]; r=(Rr[i]+(Rr[i+1]-Rr[i])*t)*1.13; k.tube([(sx*p[0],p[1],p[2]),(sx*n[0],n[1],n[2])],[r,r*.97],'#7d6a48',seg=12,studs=False)
    m.cone((sx*1.6,-1.3,9.4),(sx*3.0,-1.5,9.0),.5,F,mid=(sx*2.4,-1.4,9.5))
# arms, claws, chain, birch switch
for sx in (1,-1):
    k.tube([(sx*2.6,.1,7.3),(sx*4.0,-.2,6.4),(sx*4.5,-1.3,5.0)],[1.1,.95,.75],SK,seg=14); k.tube([(sx*4.4,-1.05,5.3),(sx*4.55,-1.5,4.75)],[1.0,1.0],SNOW,seg=14,studs=False); k.blob((1.6,1.6,1.4),B,e=.55,nu=16,nv=8,at=(sx*4.6,-1.95,4.2))
    for dx,dz in ((-.6,-1.5),(-.2,-1.8),(.25,-1.8),(.65,-1.45)): m.cone((sx*4.6+dx,-2.5,4.0),(sx*4.6+dx*1.5,-3.2,4.0+dz),.27,INK,mid=(sx*4.6+dx*1.4,-3.15,3.5+dz*.4))
Q=[(-4.6,-2.4,4.4),(-4.9,-2.7,3.3),(-4.6,-2.9,2.3),(-4.9,-2.8,1.3)]
for i in range(9):
    t=i/8*3; j=min(2,int(t)); u=t-j; p=[Q[j][q]+(Q[j+1][q]-Q[j][q])*u for q in range(3)]; k.blob((.62,.3,.62) if i%2 else (.3,.62,.62),'#aab4c4',e=1,nu=10,nv=6,at=p,studs=False)
k.blob((1.0,1.0,1.0),GOLD,e=.9,nu=14,nv=8,at=(-4.9,-2.8,.75),studs=False)
for i in range(7): a=i*.9; m.cone((4.6,-2.2,4.4),(4.9+math.cos(a)*.95,-2.7+math.sin(a)*.8,8.2+.3*(i%3)),.2,'#8a5a2c')
k.tube([(4.6,-2.2,3.2),(4.62,-2.25,5.0)],[.42,.42],RED,seg=10,studs=False)
# basket of presents on the back, tail
k.tube([(0,2.4,5.4),(0,2.75,7.0),(0,2.8,8.6)],[1.3,1.6,1.8],'#8a5a2c',seg=16)
for x,y,z,c in ((-.8,2.6,8.9,GREEN),(.7,2.9,9.1,'#2f7df0'),(0,2.2,9.5,RED)): k.box((1.2,1.2,1.2),c,bevel=.1,at=(x,y,z),rot=(12,8,20),studs=False); k.box((.3,1.24,1.24),GOLD,bevel=.03,at=(x,y,z),rot=(12,8,20),studs=False)
k.tube([(0,1.9,4.4),(.4,3.3,3.4),(1.2,4.2,3.7),(1.6,4.6,4.9)],[.5,.36,.26,.2],B,seg=10,studs=False); m.cone((1.6,4.6,4.8),(1.8,4.6,6.1),.55,INK)
k.nostuds((0,-3.0,7.7),1.6)
m.done(light=.7,views=((-28,8),(0,4),(148,14)))
