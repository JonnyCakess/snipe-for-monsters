from helpers_event import *
m=E('S149_Crackjaw'); k=m.k
WD,DW,CO,CD='#e2a873','#9a6236','#1d3fa8','#122668'
# boots, legs, coat
for sx in (1,-1): k.box((1.35,1.9,1.0),INK,bevel=.16,at=(sx*.95,-.25,.5)); k.tube([(sx*.95,0,.9),(sx*.9,0,2.6)],[.62,.66],'#f4f1ea',seg=14); k.tube([(sx*.95,0,.9),(sx*.95,0,1.35)],[.74,.74],INK,seg=14,studs=False)
k.blob((3.9,2.7,3.6),CO,e=.4,ev=.4,nu=26,nv=12,taper=1.12,at=(0,.05,4.0)); k.box((3.95,2.8,.5),INK,bevel=.1,at=(0,.05,3.1),studs=False); k.box((.9,.3,.75),GOLD,bevel=.08,at=(0,-1.42,3.1),studs=False)
for z in (4.0,4.6,5.2): k.tube([(-1.1,-1.42,z),(0,-1.55,z-.12),(1.1,-1.42,z)],[.12]*3,GOLD,seg=7,studs=False)
for sx in (1,-1): k.blob((1.6,1.7,.6),GOLD,e=.7,nu=16,nv=8,at=(sx*2.35,0,5.75),studs=False); [m.cone((sx*2.35+math.cos(a)*.65,math.sin(a)*.7,5.6),(sx*2.4+math.cos(a)*.75,math.sin(a)*.8,4.95),.17,GOLD) for a in (0,.8,1.6,2.4,3.2,4,4.8,5.6)]
# head; the whole lower half is a dropped nutcracker jaw
k.blob((3.4,3.0,2.5),WD,e=.42,ev=.45,nu=26,nv=12,at=(0,-.1,8.2)); k.box((2.7,1.0,1.7),INK,bevel=.05,at=(0,-1.15,6.55),studs=False)
k.box((2.85,1.5,.9),WD,bevel=.14,at=(0,-1.45,5.75)); k.box((2.3,.9,.25),DRED,bevel=.05,at=(0,-1.5,6.22),studs=False)
for sx in (1,-1): k.box((.32,.9,2.2),DW,bevel=.08,at=(sx*1.42,-1.1,6.6),studs=False)
for i in range(6): x=-1.1+i*.44; k.box((.38,.3,.62 if i%2 else .85),BONE,bevel=.05,at=(x,-1.62,7.0-(.0 if i%2 else .08)),studs=False); m.cone((x,-2.0,6.2),(x,-2.1,6.95 if i%2 else 6.7),.18,BONE)
k.nostuds((0,-1.6,6.5),1.5)
m.eye(.8,-1.55,8.35,.85,.6,'#8dff3a',tilt=20); k.box((1.35,.55,.4),'#f4f1ea',bevel=.1,at=(.82,-1.62,8.95),rot=(0,-24,0),mirror=True,studs=False)
m.cone((0,-1.5,8.0),(0,-2.7,7.55),.38,DW,seg=8)
for sx in (1,-1): m.cone((sx*.2,-1.75,7.42),(sx*2.2,-1.9,8.05),.34,'#f4f1ea',mid=(sx*1.2,-2.0,7.2))
for i in range(5): x=-1.0+i*.5; m.cone((x,-2.05,5.45),(x*1.15,-2.35,4.3-.35*(2-abs(i-2))),.4,'#f4f1ea')
for P in ([(1.35,-1.35,9.2),(1.0,-1.5,8.95),(1.45,-1.3,8.6)],[(-1.2,-1.45,7.7),(-1.5,-1.25,7.95),(-1.25,-1.45,8.0)]): k.tube(P,[.04,.09,.04],INK,seg=6,studs=False)
# tall fur hat
k.tube([(0,0,9.1),(0,0,9.5)],[1.8,1.8],GOLD,seg=20,studs=False); k.tube([(0,0,9.3),(.05,.05,10.9),(.1,.1,11.9)],[1.7,1.9,1.35],INK,seg=20); k.blob((.9,.4,.9),RED,e=.8,nu=12,nv=8,at=(0,-1.75,10.3),studs=False); m.cone((1.2,0,11.0),(2.3,.2,13.0),.4,RED,mid=(2.0,.1,12.0))
# arms: sword, clawed glove
k.tube([(2.1,0,5.5),(3.1,-.3,4.6),(3.4,-1.3,4.1)],[.68,.6,.52],CO,seg=12); k.tube([(3.35,-1.1,4.2),(3.42,-1.5,4.0)],[.66,.66],RED,seg=12,studs=False); k.blob((1.05,1.05,1.0),'#f4f1ea',e=.6,nu=14,nv=8,at=(3.45,-1.8,3.85),studs=False)
k.box((1.6,.4,.3),GOLD,bevel=.06,at=(3.45,-1.95,4.5),rot=(18,0,0),studs=False); k.slab([(-.38,0),(.38,0),(.46,3.6),(.75,4.5),(-.1,5.4),(-.42,3.8)],.2,'#c9d6e6',at=(3.45,-2.0,4.6),rot=(18,0,0),studs=False,bevel=.05)
k.tube([(-2.1,0,5.5),(-3.2,-.1,4.7),(-3.5,-.7,3.6)],[.68,.6,.52],CO,seg=12); k.tube([(-3.46,-.55,3.8),(-3.52,-.8,3.45)],[.66,.66],RED,seg=12,studs=False); k.blob((1.1,1.1,.95),WD,e=.6,nu=14,nv=8,at=(-3.55,-1.0,3.0))
for dx in (-.42,0,.42): m.cone((-3.55+dx,-1.35,2.8),(-3.6+dx*1.4,-1.9,1.6),.22,DW,mid=(-3.57+dx*1.4,-1.85,2.3))
m.done()
