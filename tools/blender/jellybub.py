import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z3 import *
k=zsetup('S017_Jellybub',pitch=.8)
B,D,L,INK,GL,T_,TG='#ff7ad9','#c2399b','#ffc4ef','#33062a','#38f3ff','#fff0fa','#8e1467'
# a fluted jelly from the mould that got up: three tiers, sagging to one side
def fl(a,i):
    f=abs((a+90+180)%360-180); g=max(0,min(1,(f-62)/18)); return 1+.1*g*cos(rad(9*(a+90)))-.02*g
def lean(p): z=p.z; return Vector((p.x+.05*max(0,z-2)**1.5,p.y-.055*max(0,z-1.2)**1.55,z-.05*p.x*max(0,z-2)*.6))
hb.lathe(k,[(0,3.0),(2.75,2.55),(2.72,3.3),(2.5,4.6),(2.3,5.7),(2.0,6.25),(1.3,6.5),(0,6.5)],B,seg=36,mod=fl)
hb.warp(k,lean); face=Surf(k.parts[-1])
n=len(k.parts); hb.lathe(k,[(0,.7),(2.6,.7),(3.35,1.0),(3.5,1.9),(3.2,2.6),(2.6,2.85),(0,2.85)],D,seg=40,mod=lambda a,i:1+.085*cos(rad(10*(a+90))))
hb.lathe(k,[(0,6.3),(1.35,6.3),(1.65,6.75),(1.45,7.3),(.8,7.5),(0,7.4)],D,seg=15,mod=lambda a,i:1+.13*cos(rad(5*a)),studs=False); hb.warp(k,lean,n)
# bubbles boil out of the crown
for x,y,z,r in ((0,0,7.55,.78),(.85,.15,7.75,.5),(-.75,.1,7.6,.52),(.25,.5,8.35,.45),(-.3,-.35,8.25,.36),(.6,.35,8.85,.3)):
    p=lean(Vector((x,y,z))); k.blob((2*r,2*r,2*r),L if r<.5 else B,e=1,nu=10,nv=6,at=p,studs=False)
# mouth: a slanting melted gash with jelly strings
M=[(-2.0,4.5),(-1.3,4.75),(-.5,4.5),(.3,4.15),(1.1,3.95),(1.9,3.55),(2.0,3.1),(1.55,2.85),(.95,2.95),(.55,2.8),(0,3.05),(-.45,3.2),(-.9,3.15),(-1.3,3.55),(-1.85,3.95)]
decal(k,face,poly(0,0,M,sub=2),INK,lift=.06,rings=4); decal(k,face,[(x*.5+.3,(z-3.75)*.5+3.42) for x,z in M],TG,lift=.13,rings=2)
teeth(k,face,[(-1.6,4.62),(-.95,4.68),(-.4,4.47),(.2,4.2),(.85,4.05),(1.5,3.75)],[.7,1.4,.65,1.05,.6,.85],T_,r=.27,out=.32,seg=6)
teeth(k,face,[(-1.4,3.65),(-.65,3.2),(-.1,3.08),(.52,2.85),(1.2,2.95)],[.45,.75,.45,.8,.5],T_,down=False,r=.23,out=.3,seg=6)
lp=[face.at(x,z) for x,z in M+M[:1]]; k.tube([p+q*.05 for p,q in lp],[.16]*len(lp),D,seg=5,studs=False)
# eyes: one swollen, one squinting, lids melting over them
E1=[(-1,.05),(-.55,.3),(0,.52),(.55,.78),(1.0,.98),(1.08,.3),(.85,-.4),(.4,-.82),(-.15,-.88),(-.65,-.55)]
def ey(x,z,s,f,t):
    P=[(a*f,b) for a,b in E1]; decal(k,face,poly(x,z,P,s=s,tilt=t),INK,lift=.07,rings=3); decal(k,face,poly(x,z-.02,P,s=s*.76,tilt=t),GL,lift=.15,bulge=.14,rings=3)
    p,m=face.at(x+.03*f,z-.05); k.blob((.2*s,.14,1.2*s),INK,e=1,nu=8,nv=5,at=p+m*.3,rot=(12,0,0),studs=False)
    q=[face.at(x+a*f*s*1.12,z+b*s*1.1+.14) for a,b in ((-1.05,.1),(-.5,.38),(.05,.62),(.6,.88),(1.15,1.12))]; k.tube([a+b*.12 for a,b in q],[.1,.26,.3,.3,.07],D,seg=6,studs=False)
ey(.95,5.08,.92,1,-4); ey(-1.0,5.38,.64,-1,2)
# mould ledge drips
for a,l,r in ((-150,.9,.3),(-172,.6,.26),(165,1.0,.32),(120,.7,.3),(88,1.05,.34),(52,.65,.28),(15,.95,.32),(-10,.6,.27),(-34,1.1,.33)):
    c,s=cos(rad(a)),sin(rad(a)); drip(k,(c*2.72,s*2.72,2.95),l*1.2,r,B,out=(c*.85,s*.85,0))
# four stubby melted legs with hooked claws
for x,y,w in ((2.45,-2.35,14),(2.5,2.0,30)):
    limb(k,[(x*.72,y*.7,1.7,1.1),(x*1.02,y*1.02,1.35,.95),(x*1.13,y*1.12,.5,.95)],4,B,seg=10,mirror=True); clawfoot(k,(x*1.15,y*1.18,.42),(2.0,2.0,.84),B,INK,n=3,l=.75,r=.25,yaw=w,studs=False,nu=12,nv=5)
k.nostuds((0,-3,4.6),2.0); k.glow(GL); zdone(k,spots=([L],.3))
