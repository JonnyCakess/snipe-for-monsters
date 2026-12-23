import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z9 import *
k=zsetup('S069_Trenchtooth',pitch=.83); k.safe=1
B,D,DD,L,INK,GL,BONE,GUM='#2fffb0','#12a07e','#0e4a52','#c2ffe6','#04181e','#ff3a6e','#f2fff8','#a3246e'
# all jaw: the mouth shoots out of the skull on stretched gums; behind it a starved body whose lit heart shows between the ribs
limb(k,[(0,1.9,3.2,1.2),(0,1.75,4.4,1.5),(0,1.5,5.9,1.75),(0,.6,7.2,1.5),(0,-.6,7.9,1.15)],8,B,seg=14); back=Surf(k.parts[-1])
k.blob((2.9,2.6,4.3),INK,e=.9,nu=12,nv=6,at=(0,.75,5.1),rot=(12,0,0),studs=False); ch=Surf(k.parts[-1])
k.blob((1.3,.9,1.7),GL,e=1,nu=10,nv=6,at=(.1,-.45,5.6),rot=(12,0,14),studs=False)
for z,w,y,q in ((3.55,1.15,-.35,.8),(4.35,1.55,-.7,.95),(5.2,1.85,-.95,1.05),(6.05,1.95,-1.0,1.05),(6.85,1.8,-.95,.95)):      # ribs do not meet: a gap with hooked ends
    for s in (1,-1): k.tube([(s*1.0,2.3,z+.75),(s*w*1.08,1.3,z+.5),(s*w,.1,z+.12),(s*w*.62,y,z-.12),(s*.22,y-.1,z-.42)],[.26,.27,.25,.21,.03],L,seg=5,studs=False)
# skull
n=len(k.parts)
k.blob((3.9,4.5,3.4),B,e=.8,ev=.8,nu=18,nv=8,at=(0,.2,1.0),taper=.85); hd=Surf(k.parts[-1])
blade(k,hd,.98,1.0,[(-.9,-.15),(-.5,-.72),(.25,-.85),(.9,-.4),(1.0,.5),(.35,.45),(-.4,.12)],GL,INK,s=1.0,rim=1.24,slit=(.16,.95),sx=.06,bulge=.16)
for s in (1,-1):                                                    # heavy lids that end in a comb of spines
    q=[hd.at(s*x,z) for x,z in ((.12,1.02),(.75,1.45),(1.45,2.0))]; e=q[-1][0]+Vector((s*.55,.35,.45)); k.tube([a+b*.2 for a,b in q]+[e],[.2,.42,.48,.3],D,seg=7,studs=False)
    for (x,y,z),l in (((1.0,-1.75,2.0),1.0),((1.55,-1.2,2.35),1.6),((2.05,-.6,2.55),2.2)): k.cone((s*x,y,z-.35),(s*(x+l*.45),y+l*.5,z+l*.8),.27,DD,seg=4)
for y,z,l in ((-1.45,2.25,.9),(-.5,2.7,1.5)): k.cone((0,y,z-.3),(0,y+l*.45,z+l),.32,DD,seg=5)
# sling: gum tube and tendons, then the two jaw hoops far in front
k.tube([(0,-.9,-.35),(0,-2.0,-.75),(0,-3.0,-1.05)],[1.25,.95,1.15],GUM,seg=10,studs=False); k.tube([(0,-2.9,-1.02),(0,-3.12,-1.1)],[1.0,.85],INK,seg=12,studs=False)
def U(w,y0,y1,z0,z1,b=0): return lambda t:Vector((w*sin(rad(t))*(1+.0*b),y0+(y1-y0)*cos(rad(t))**.8 if abs(t)<90 else y0,z0+(z1-z0)*max(0,cos(rad(t)))))
up=U(1.95,-1.7,-4.7,.15,-.15); lo=U(1.95,-1.5,-4.5,-2.0,-3.15)
for f,r,c in ((up,.36,B),(lo,.4,B)): k.tube([f(t) for t in (-90,-62,-38,-14,14,38,62,90)],[r*.8]+[r]*6+[r*.8],c,seg=6,studs=False)
for f,z,c in ((up,.1,'#5f1550'),(lo,-.12,GUM)):                         # webbed roof and floor
    p=[f(t)+Vector((0,.1,z)) for t in (-88,-60,-36,-12,12,36,60,88)]; e=Vector((0,-1.2,-.1 if f is up else -1.75)); V=p+[e]+[q+Vector((0,0,.16)) for q in p+[e]]; m=9
    k.mesh(V,[(i,i+1,8) for i in range(7)]+[(i+1+m,i+m,8+m) for i in range(7)]+[(i+1,i,i+m,i+1+m) for i in range(7)]+[(0,8,17,9),(8,7,16,17)],c,studs=False,smooth=False)
for s in (1,-1):
    for a,b in (((1.5,-.6,.1),up(80)),((1.5,-.5,-.5),lo(84)),((1.2,-1.5,.1),up(48))): string(k,(s*a[0],a[1],a[2]),(s*b.x,b.y,b.z),.24,GUM)
    k.tube([(s*1.55,.5,.1),(s*1.95,-.4,-1.2),(s*1.95,-1.5,-2.0)],[.5,.42,.36],B,seg=7,studs=False)     # jaw hinge
# teeth like glass needles, far too long for the mouth
for t,l,o in ((-78,1.3,.2),(-56,2.5,.35),(-34,1.4,.2),(-11,2.0,.25),(13,2.2,.25),(33,1.2,.2),(55,2.6,.35),(77,1.4,.2)): p=up(t); d=Vector((sin(rad(t)),-cos(rad(t)),0)); needle(k,p-Vector((0,0,.1)),p+d*o*.5+Vector((0,0,-l)),.21,BONE,bow=d*o)
for t,l,o in ((-68,1.7,.35),(-46,3.3,.6),(-24,1.5,.3),(0,2.1,.35),(23,1.4,.3),(45,3.5,.6),(67,1.9,.35)): p=lo(t); d=Vector((sin(rad(t)),-cos(rad(t)),0)); needle(k,p+Vector((0,0,.1)),p+d*o*.55+Vector((0,0,l)),.21,BONE,bow=d*o)
for s,l in ((1,1.4),(-1,.9)): x=.5*s; limb(k,[(x,-4.3,-3.4,.14),(x*1.6,-4.7,-3.9,.1),(x*1.7,-4.6,-3.8-l,.09)],4,DD,seg=4,studs=False); k.blob((.55,.55,.7),GL,e=1,nu=6,nv=4,at=(x*1.7,-4.6,-3.95-l),studs=False)
k.group(n,T(0,-1.5,8.15,rx=9))
# spines and torn sail down the back
for y,z,l,b in ((.9,8.7,1.7,.9),(2.3,8.2,2.2,1.2),(3.1,7.0,2.3,1.3),(3.35,5.6,1.9,1.2),(3.3,4.3,1.4,1.0)): p,m=back.out((0,1.2,min(7,z-1)),(0,y-1.2,z-min(7,z-1))); k.cone(tuple(p-m*.2),tuple(p+m*l+Vector((0,.3,.35))),.34,DD,seg=5)
# fin arms: hooked wing blades, held wide
for s in (1,-1):
    limb(k,[(s*1.3,.7,7.0,.75),(s*2.8,1.0,7.3,.6),(s*4.0,.2,6.5,.42),(s*4.6,-.9,6.7,.34)],6,B,seg=8)
    c=Vector((s*4.1,.1,6.6)); fan(k,c,[c+Vector((s*x,y,z)) for x,y,z in ((2.1,.4,2.2),(2.7,.9,.8),(2.3,1.3,-.8),(1.0,1.5,-2.2),(-.6,1.4,-2.5))],D,DD,r=.24,notch=.68,th=.18)
    for a,b in ((-.5,.5),(.05,.1),(.6,-.4)): e=Vector((s*4.6,-.85,6.65)); k.cone(tuple(e+Vector((s*a*.4,0,b*.5))),tuple(e+Vector((s*a*1.2,-1.5,b*1.6-.35))),.2,INK,mid=tuple(e+Vector((s*a,-.8,b*1.3+.1))),seg=5)
# running legs
limb(k,[(.9,1.9,3.5,1.25),(2.0,.9,3.4,1.15),(2.15,.9,2.3,.7),(2.15,2.3,1.5,.48),(2.2,1.0,.5,.52)],8,B,seg=8,mirror=True); k.crystal((2.2,2.1,1.6),(2.5,3.2,2.2),.28,DD,seg=4,mirror=True)
c=Vector((2.2,.7,.5)); fan(k,c,[c+Vector((x,y,-.42)) for x,y in ((-1.4,-1.8),(-.1,-2.5),(1.3,-1.9))],D,INK,r=.36,notch=.62,th=.2,mirror=True)
# tail
P=[(0,2.3,3.3,1.05),(.2,4.0,2.4,.8),(.8,5.7,2.0,.55),(1.8,6.9,2.7,.32)]; limb(k,P,7,B,seg=9); c=Vector((1.75,6.8,2.65)); fan(k,c,[c+Vector(v) for v in ((-.1,.4,2.5),(1.3,1.1,1.6),(1.7,1.3,.2),(1.0,.9,-1.2))],D,DD,r=.22,th=.18)
for y,z in ((1.7,6.3),(2.0,5.0),(2.1,3.9)):
    p,m=back.out((0,y-.2,z),(1,.25,0)); lamp(k,p,m,.24,GL,INK,mirror=True)
k.nostuds((0,-3.3,9.0),2.2); k.glow(GL); zdone(k,spots=([L,D],.3))
