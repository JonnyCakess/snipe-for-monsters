from helpers_event import *
m=E('S145_Snowfang'); k=m.k
k.blob((5.0,4.6,3.4),SNOW,e=.62,nu=28,nv=12,at=(0,.2,1.65)); k.blob((3.9,3.5,2.9),SNOW,e=.6,nu=26,nv=12,at=(0,0,4.2)); k.blob((3.5,3.2,2.9),SNOW,e=.55,nu=26,nv=12,at=(0,-.25,6.6))
# dirty ice skirt + icicles at the bottom
for i in range(14):
    a=2*math.pi*i/14; m.cone((math.cos(a)*1.75,math.sin(a)*1.55,3.05),(math.cos(a)*2.0,math.sin(a)*1.8,2.0-.4*(i%3)),.27,'#9fe6ff')
# brow, eyes, carrot spike, split maw
k.box((1.6,.7,.45),'#b9d6ee',bevel=.12,at=(.82,-1.75,7.55),rot=(0,-22,0),mirror=True,studs=False)
m.eye(.8,-1.72,7.05,.95,.52,ICE)
m.cone((0,-1.7,6.6),(.25,-3.5,6.35),.36,'#ff7a1a',mid=(.05,-2.6,6.65),seg=9)
k.blob((3.05,.7,1.25),INK,e=.6,nu=22,nv=8,at=(0,-1.62,5.72),studs=False); k.blob((1.7,.3,.4),'#2aa8d8',e=.8,nu=14,nv=6,at=(0,-1.88,5.6),studs=False)
m.teeth(2.7,-1.9,6.3,5.15,8,.62,.19,'#dff6ff',curve=.35); k.nostuds((0,-1.8,5.7),1.55)
# crooked top hat
k.tube([(.1,-.2,7.85),(.17,-.18,8.1)],[2.15,2.15],INK,seg=20); k.tube([(.17,-.18,8.0),(.55,-.05,9.9)],[1.35,1.6],'#1d1d2b',seg=18); k.tube([(.2,-.17,8.15),(.3,-.14,8.65)],[1.45,1.49],RED,seg=18,studs=False)
m.cone((1.35,-.1,8.5),(2.5,-.3,9.5),.18,GREEN); k.blob((.45,.45,.45),RED,e=1,nu=10,nv=6,at=(1.3,-.8,8.45),studs=False)
# torn scarf
k.tube([(0,-.1,5.05),(0,-.1,5.4)],[1.85,1.8],RED,seg=20,studs=False); k.slab([(-.45,0),(.45,0),(.55,-2.1),(.25,-1.75),(0,-2.3),(-.25,-1.7),(-.5,-2.0)],.3,RED,at=(-1.05,-1.9,5.2),rot=(-8,8,0),only=('-y',))
k.slab([(-.4,0),(.4,0),(.35,-1.3),(.05,-.95),(-.3,-1.4)],.26,DRED,at=(-.45,-2.0,5.1),rot=(-8,-12,0),only=('-y',))
for z in (4.4,3.7): k.blob((.5,.4,.5),INK,e=.7,nu=10,nv=6,at=(.35,-1.75,z),studs=False)
# branch arms with claws
W='#5a3a22'
for sx in (1,-1):
    P=[(sx*1.6,-.1,4.6),(sx*2.9,-.3,5.5),(sx*3.7,-1.0,4.6),(sx*3.9,-1.7,3.6)]; k.tube(P,[.36,.3,.26,.24],W,seg=8,studs=False); m.cone((sx*2.8,-.3,5.4),(sx*3.3,.2,6.6),.16,W)
    for dx,dz in ((-.55,-1.1),(0,-1.35),(.55,-1.1)): m.cone((sx*3.9,-1.7,3.75),(sx*3.9+dx*1.5,-2.5,3.6+dz),.2,'#8fe9ff',mid=(sx*3.9+dx,-2.2,3.5+dz*.4))
# glowing cracks
for P in ([(1.5,-1.75,2.7),(1.1,-2.0,2.2),(1.5,-2.0,1.7),(1.2,-2.0,1.2)],[(-1.2,-1.98,2.4),(-1.6,-1.85,1.9),(-1.2,-2.05,1.4)]): k.tube(P,[.04]+[.1]*(len(P)-2)+[.04],ICE,seg=6,studs=False)
m.done()
