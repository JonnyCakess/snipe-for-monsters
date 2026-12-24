from helpers_event import *
m=E('S147_Giftmaw'); k=m.k
B,D,RB='#7a2bd0','#4a1590',GOLD
k.box((5.0,4.4,3.3),B,bevel=.2,at=(0,.2,3.4)); k.box((5.1,1.0,3.36),RB,bevel=.1,at=(0,.2,3.4),studs=False); k.box((1.0,4.5,3.36),RB,bevel=.1,at=(0,.2,3.4),studs=False)
# dark throat, tongue, teeth round the rim
k.box((4.4,3.8,.7),INK,bevel=.1,at=(0,.2,5.0),studs=False); k.blob((2.4,2.4,.8),'#c01a48',e=.8,nu=16,nv=8,at=(0,-.6,5.2),studs=False)
k.tube([(0,-1.2,5.35),(.1,-2.5,5.3),(.35,-3.1,4.3),(.2,-3.0,3.2),(.6,-3.5,2.3)],[.85,.75,.62,.5,.08],'#ff3d6e',seg=12,studs=False)
for i in range(8):
    x=-2.15+i*4.3/7; l=.95 if i%2 else .62
    if abs(x)>.55: m.cone((x,-1.85,5.0),(x*1.02,-2.1,5.0+l),.25,BONE)
for sx in (1,-1):
    for i in range(4): m.cone((sx*2.3,-1.1+i*1.0,5.0),(sx*2.55,-1.1+i*1.0,5.7),.23,BONE)
# lid thrown back, hinge at the back; eyes in the dark under it
a=math.radians(38); L=lambda y,z:(2.3-math.cos(a)*(2.3-y)+math.sin(a)*z*-0,5.2+math.sin(a)*(2.3-y)+math.cos(a)*z)
c=L(-.05,.45); k.box((5.5,4.9,.95),B,bevel=.18,at=(0,c[0]+.28,c[1]),rot=(-38,0,0)); k.box((1.05,4.98,1.02),RB,bevel=.1,at=(0,c[0]+.28,c[1]),rot=(-38,0,0),studs=False)
q=L(-.05,-.05); k.box((4.7,4.1,.3),INK,bevel=.05,at=(0,q[0]-.02,q[1]-.02),rot=(-38,0,0),studs=False)
f=L(-2.3,.1)
for i in range(9): x=-2.4+i*.6; m.cone((x,f[0]+.0,f[1]),(x,f[0]-.35,f[1]-(1.0 if i%2 else .65)),.25,BONE)
for sx in (1,-1):
    k.blob((1.25,.5,.75),'#ffe23a',e=.95,nu=16,nv=8,at=(sx*1.15,-.05,6.45),rot=(0,-20*sx,0),studs=False); k.blob((.2,.2,.72),INK,e=1,nu=8,nv=6,at=(sx*1.08,-.3,6.45),studs=False)
# ragged bow like horns
t=L(-.05,1.0)
k.tube([(.25,t[0]+.3,t[1]),(1.2,t[0]+.4,t[1]+1.3),(2.5,t[0]+.2,t[1]+1.5),(3.4,t[0]-.2,t[1]+2.4)],[.4,.62,.5,.02],RED,seg=10,mirror=True); k.blob((1.2,1.1,1.0),DRED,e=.7,nu=14,nv=8,at=(0,t[0]+.25,t[1]+.25))
# spider legs
for sx in (1,-1):
    for i,(y,ang) in enumerate(((-1.4,-.55),(.2,0),(1.8,.55))):
        P=[(sx*2.2,y,2.7),(sx*3.6,y+ang*1.4-.1,4.0-.25*i),(sx*4.2,y+ang*2.2-.2,1.8),(sx*4.0,y+ang*2.5-.3,.05)]; k.tube(P,[.42,.36,.28,.03],D,seg=9,studs=False)
        k.blob((.8,.8,.8),RB,e=.8,nu=10,nv=6,at=P[1],studs=False)
k.slab([(-.6,0),(.6,0),(.6,-.9),(0,-1.25),(-.6,-.9)],.16,'#fff3e4',at=(1.7,-2.15,4.2),rot=(-4,14,0),studs=False,bevel=.05)
k.nostuds((0,-2.2,5.0),1.2)
m.done(views=((-28,10),(0,8),(148,12)))
