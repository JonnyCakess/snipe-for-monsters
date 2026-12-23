import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z14 import *
# koi doing a handstand on webbed arms: head low, tail high like a scorpion, shell on its back, bowl of water in its skull
k=zsetup('S107_Koi_Kappa',pitch=.95)
B,D,WH,INK,GL,SH,SD,SL,WA,LIP,W='#ff9a3a','#e0601c','#fff2e2','#1a1016','#c8ff2e','#4a6b3a','#2a3f2a','#7fa050','#4fd8ff','#ffc9a0','#fff0d4'
PP=[(0,-4.6,4.6,1.9),(0,-3.0,4.8,2.55),(0,-.8,5.0,2.75),(0,1.6,5.9,2.5),(0,3.2,7.9,1.75),(0,3.0,10.2,1.05),(0,1.9,11.9,.6)]
p,r=curve(PP,12); o=k.tube(p,r,B,seg=14); bd=Surf(o); tone(k,o,WH,lambda c,n:(c.y<1.5 and n.z<-.5) or (c.y>1.5 and n.y<-.55 and abs(n.x)<.7))
def out(i,a):                                                             # a: 0 = right, 90 = back of the fish
    t=(p[min(i+1,12)]-p[max(i-1,0)]).normalized(); u=Vector((1,0,0)); v=u.cross(t); v=-v if v.z<0 and i<7 else v
    return (u*cos(rad(a))+v*sin(rad(a)))
# koi patches
for i,a,s,c in ((2,35,1.2,INK),(3,150,1.35,WH),(9,20,1.0,INK),(8,165,1.1,WH),(5,8,1.0,WH),(4,178,.9,INK)): patch(k,bd,p[i],out(i,a),[(s*q*cos(t),s*q*sin(t)) for t,q in ((0,1),(.8,.7),(1.6,1.1),(2.5,.75),(3.3,1),(4.2,.7),(5.2,1.1))],c,lift=.06,rings=2)
# shell
i=len(k.parts); hb.lathe(k,[(0,-.3),(3.0,-.3),(3.25,.1),(2.8,1.0),(1.8,1.75),(0,2.0)],SH,seg=12,sy=1.15,smooth=False); sh=Surf(k.parts[-1]); hb.lathe(k,[(3.0,-.45),(3.6,-.1),(3.1,.3)],SL,seg=12,sy=1.15,loop=True,studs=False,smooth=False)
for y,l in ((-2.0,1.0),(0,1.5),(2.1,1.0)): l0,m=sh.out((0,0,0),(0,y,1.9)); k.cone(tuple(l0-m*.2),tuple(l0+m*l+Vector((0,.5,0))),.62,SD,seg=5,smooth=False)
for a in (20,62,118,160,-20,-62,-118,-160): c,s=cos(rad(a)),sin(rad(a)); k.cone((c*3.1,s*3.5,0),(c*4.15,s*4.6,.15),.42,SD,seg=4,smooth=False)
k.group(i,T(0,1.3,7.0,rx=30))
# head: eyes, bowl, maw
hd=Surf(k.parts[0])
for s in (1,-1): seye(k,hd,s*1.55,5.75,(1.15,.95),GL,INK,mirror=False,yaw=s*38,tilt=s*-24,slit=.2)
for s in (1,-1): k.blob((1.75,1.5,.62),D,e=.6,nu=10,nv=4,at=(s*1.6,-4.7,6.5),rot=(14,s*-26,s*30),studs=False,smooth=False)
i=len(k.parts); hb.lathe(k,[(0,-.5),(1.0,-.5),(1.75,.25),(1.9,.75),(1.55,.75),(1.35,.4),(0,.4)],SL,seg=12,studs=False,smooth=False); hb.lathe(k,[(0,.35),(1.45,.35),(1.5,.55),(0,.62)],WA,seg=12,studs=False)
for q in range(12): a=360*q/12+15; c,s=cos(rad(a)),sin(rad(a)); l=(1.5,1.0)[q%2]; k.tube([(c*1.6,s*1.6,.35),(c*2.2,s*2.2,.55),(c*(1.9+l*.45),s*(1.9+l*.45),.4-l)],[.42,.34,.015],INK,seg=4,studs=False,smooth=False)
k.group(i,T(0,-3.0,7.55,rx=10))
# mouth: stretched ring of lip, two rows of throat teeth
i=len(k.parts); M=16
lipf=lambda a,j:1
V=lambda a,q:(1.95*q*cos(rad(a)),1.35*q*sin(rad(a))-.38*cos(rad(a))**2*q)
k.tube([(V(a,1)[0],-.25*sin(rad(a)),V(a,1)[1]) for a in [360*q/M for q in range(M+1)]],[.42]*(M+1),LIP,seg=6,studs=False,smooth=False)
k.mesh([(V(360*q/M,1.02)[0],.15,V(360*q/M,1.02)[1]) for q in range(M)]+[(V(360*q/M,1.0)[0],1.4,V(360*q/M,1.0)[1]) for q in range(M)],[tuple(range(M)),tuple(range(M,2*M))]+[(q,(q+1)%M,M+(q+1)%M,M+q) for q in range(M)],INK,studs=False)
for q in range(14):
    a=360*(q+.5)/14; x,z=V(a,.98); s=1 if sin(rad(a))>0 else -1; l=(1.0,.62,.8)[q%3]; k.cone((x,-.15,z),(x*.72,-.4,z-s*l),.24,W,seg=4,smooth=False)
for x in (-.66,0,.66): k.box((.6,.4,.5),'#e8cfa0',bevel=.08,at=(x,-.05,-.55),rot=(0,x*14,0),studs=False)
k.group(i,T(0,-6.55,4.15,rx=-6))
for s in (1,-1):                                                          # whips
    limb(k,[(s*1.75,-6.4,4.6,.36),(s*3.0,-7.0,5.3,.3),(s*3.7,-7.5,4.0,.26),(s*3.0,-7.7,2.4,.2),(s*3.9,-7.9,1.3,.015)],6,LIP,seg=4,studs=False)
    limb(k,[(s*1.2,-6.5,2.9,.26),(s*1.7,-7.2,2.3,.2),(s*1.2,-7.4,1.1,.015)],4,LIP,seg=4,studs=False)
# arms
for s in (1,-1):
    limb(k,[(s*1.7,-2.0,3.9,1.35),(s*4.2,-1.5,4.3,1.05),(s*4.6,-3.0,2.2,.8),(s*4.2,-3.9,.6,.75)],7,B,seg=9)
    ar=Surf(k.parts[-1]); patch(k,ar,(s*4.5,-2.2,3.2),(s*.3,-1,.3),oval(0,0,1.0,1.5,9),WH if s>0 else INK,lift=.06,rings=2); patch(k,ar,(s*3.4,-1.7,4.4),(s*-.1,-.5,1),oval(0,0,1.2,.9,9),INK if s>0 else WH,lift=.06,rings=2)
    k.cone((s*4.6,-1.2,4.5),(s*5.6,.1,5.5),.5,SD,seg=4,smooth=False); fan(k,(s*4.2,-3.7,.6),[(s*4.2+2.6*cos(rad(a)),-3.7+2.6*sin(rad(a)),.05) for a in ((-160,-125,-90,-55,-20))],D,INK,r=.36,notch=.75)
    fan(k,(s*2.3,.3,3.9),[(s*4.6,1.6,4.7),(s*5.0,2.0,3.5),(s*4.4,2.2,2.3)],WH,D,r=.26,notch=.8)
# hind legs held up, claws forward; tail veil on top
limb(k,[(1.0,2.6,8.6,.8),(2.6,3.2,9.6,.6),(2.7,1.4,9.8,.42),(2.6,.7,9.0,.36)],6,B,seg=7,studs=False,mirror=True)
for u in (-.45,0,.45): k.cone((2.6+u*.5,.8,9.1),(2.6+u*1.5,-.5,8.1),.24,INK,seg=4,smooth=False,mirror=True)
fan(k,(0,1.9,11.7),[(s*x,y,z) for s,x,y,z in ((-1,3.0,.4,10.9),(-1,4.0,.6,12.8),(-1,2.9,1.2,14.9),(1,.6,1.5,14.2),(1,3.2,1.2,15.0),(1,4.0,.6,12.8),(1,2.9,.4,10.9))],D,WH,r=.36,notch=.66,th=.2)
k.nostuds((0,-6,5.5),2.4); k.glow(GL,WA); zdone(k,spots=([D,WH],.25))
