import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z5 import *
k=zsetup('S035_Taffy_Toad',pitch=.76)
B,D,P,PD,INK,GL,BONE,CR='#ffe066','#e0a21c','#ff6f9f','#c22a62','#2b1206','#8f3dff','#fffaf0','#fff3c4'
# rearing toad, everything on it is being pulled apart
hb.lathe(k,[(0,1.5),(1.2,1.55),(2.0,2.1),(2.3,3.0),(2.05,4.0),(1.75,4.8),(1.3,5.5),(0,5.8)],B,seg=20,sy=.88,at=(0,.5,0)); body=Surf(k.parts[-1])
for z,w in ((2.35,1.25),(2.95,1.4),(3.55,1.3)): L=[]; [L.append(body.at(w*t,z-.18*(1-t*t))) for t in (-1,-.5,0,.5,1)]; k.tube([p+m*.05 for p,m in L],[.05,.17,.2,.17,.05],P,seg=6,studs=False)
# hammer head: stretched sideways, an eye at each end
n=len(k.parts)
k.blob((4.3,3.0,2.0),B,e=.75,ev=.7,nu=20,nv=8,at=(0,0,.35)); up=Surf(k.parts[-1])
pt,rr=curve([(1.2,.1,.6,1.0),(2.3,.05,.85,.62),(3.2,0,1.15,.5),(4.3,-.05,1.35,.85)],7)
for s in (1,-1): rope(k,[Vector((s*p.x,p.y,p.z)) for p in pt],rr,(B,P),seg=12,lobes=4,twist_=s*17,depth=.12,studs=False)
for s in (1,-1):
    q=len(k.parts); k.blob((1.9,1.8,1.75),B,e=.8,ev=.75,nu=14,nv=7); es=Surf(k.parts[-1])
    E1=[(-.72,-.2),(-.2,.12),(.72,.62),(.62,-.12),(.15,-.5),(-.4,-.48)]; E1=[(s*x,z) for x,z in E1][::s]
    decal(k,es,poly(0,-.02,E1,s=1.16,sub=2),INK,lift=.05,rings=2); decal(k,es,poly(0,-.02,E1,s=.86,sub=2),GL,lift=.12,bulge=.1,rings=2); decal(k,es,oval(s*.08,.0,.15,.62,8),CR,lift=.27)
    k.tube([(-s*.85,-.72,.05),(-s*.1,-1.0,.42),(s*.6,-.72,.85),(s*1.35,-.1,1.35)],[.12,.26,.26,.03],PD,seg=6,studs=False,smooth=False)
    k.group(q,T(s*4.45,-.2,1.45,rz=s*6))
# jaw pulled down on strings
k.blob((3.5,2.0,2.3),INK,e=.75,nu=16,nv=7,at=(0,-.3,-1.1),studs=False)
k.blob((4.0,2.9,1.15),B,e=.7,ev=.7,nu=18,nv=6,at=(0,-.25,-2.55),rot=(8,0,0)); lo=Surf(k.parts[-1])
k.blob((2.7,1.9,.5),PD,e=.8,nu=14,nv=5,at=(0,-.4,-2.0),rot=(8,0,0),studs=False)
for x,r,c in ((-1.5,.26,B),(-.95,.13,P),(-.3,.2,B),(.55,.16,P),(1.15,.12,B),(1.6,.24,B)): y=-1.25+.22*x*x; k.tube([(x,y,-.25),(x*.93,y-.02,-.8),(x*.9+.05,y,-1.3),(x*.95,y-.05,-1.8),(x*1.03,y-.12,-2.25)],[r*1.5,r*.75,r*.5,r*.75,r*1.6],c,seg=6,studs=False)
for x,l in ((.75,1.15),(1.3,.65),(.15,.55)): k.cone((x,-1.4+.2*x*x,-.35),(x*1.05,-1.62+.2*x*x,-.4-l),.23,BONE,seg=5,mirror=True)
for x,l in ((.42,.65),(1.05,.95)): k.cone((x,-1.55+.2*x*x,-2.15),(x*1.05,-1.75+.2*x*x,-2.1+l),.22,BONE,seg=5,mirror=True)
L=[up.at(1.95*t,-.28-.35*t*t) for t in (-1,-.6,-.2,.2,.6,1)]; k.tube([p+m*.04 for p,m in L],[.06,.2,.22,.22,.2,.06],P,seg=6,studs=False)
for s in (.28,-.28): decal(k,up,poly(s,.62,[(-.12,-.1),(.14,-.04),(.1,.12),(-.06,.08)]),INK,lift=.05,rings=1)
# crest: a twisted wrapper end, pleated
for i in range(7): a=rad(150-20*i); d=Vector((cos(a),.25,sin(a))); c=Vector((0,.35,1.0)); q=1+.18*(i%2); leaf(k,[c,c+d*1.2*q,c+d*(2.35*q)+Vector((0,.35,0))],1.0,P if i%2 else BONE,side=(-sin(a),.5*(-1)**i,cos(a)),nv=3,cup=0,studs=False,shape=lambda v:.22+.78*v if v<.95 else .55)
k.tube([(-.75,.3,1.3),(0,.05,1.5),(.75,.3,1.3)],[.1,.26,.1],PD,seg=6,studs=False)
k.blob((3.3,1.5,3.4),B,e=.7,ev=.65,nu=14,nv=6,at=(0,.85,-1.1))
k.group(n,T(0,-1.35,6.6,rx=5))
# arms flung wide, claws out; torn taffy webs down to the hips
for s in (1,-1):
    A,ra=curve([(s*1.3,.4,4.9,1.0),(s*2.7,.2,4.6,.66),(s*4.0,-.4,4.9,.42),(s*4.9,-1.1,5.1-.9*(s<0),.6)],7); k.tube(A,ra,B,seg=9)
    h=A[-1]
    for j,u in enumerate((-50,-12,26,62)): c=Vector((s*cos(rad(u)),-.75,sin(rad(u)))).normalized(); k.tube([h,h+c*.75,h+c*1.05],[.34,.22,.27],P,seg=6,studs=False); k.cone(tuple(h+c*.95),tuple(h+c*1.9+Vector((0,0,-.25))),.19,INK,seg=5)
    top=[A[1],A[3],A[5],A[6]]; bot=[Vector(p) for p in ((s*1.8,.75,2.6),(s*2.4,.6,1.9),(s*3.5,.3,2.3),(s*4.3,-.3,3.6-.9*(s<0)))]
    fn=lambda u,v:(lambda f:(lambda i,g:(top[i].lerp(top[i+1],g)).lerp(bot[i].lerp(bot[i+1],g),v*(1-.32*sin(pi*g)*v))+Vector((0,.35*sin(pi*v),0)))(min(int(f),2),f-min(int(f),2)))(u*3)
    hb.sheet(k,fn,6,2,.2,P)
    k.tube([tuple(A[3]),tuple(A[3].lerp(bot[2],.5)+Vector((0,.3,0))),tuple(bot[2]),tuple(bot[2]+Vector((0,0,-.6)))],[.25,.13,.15,.03],PD,seg=6,studs=False)
# frog legs
k.tube([(1.0,.8,2.3),(2.4,.0,3.0),(3.1,-.5,2.5),(2.75,.6,1.4),(2.6,.5,.5)],[1.0,1.0,.75,.5,.5],B,seg=10,mirror=True)
for u in (-.8,-.1,.65): k.tube([(2.6,.4,.42),(2.7+u*.9,-.7,.4),(2.8+u*1.7,-1.6+abs(u)*.3,.28)],[.46,.3,.32],D,seg=7,studs=False,mirror=True); k.cone((2.78+u*1.65,-1.5+abs(u)*.3,.32),(2.85+u*2.1,-2.3+abs(u)*.4,0),.2,INK,seg=5,mirror=True)
k.nostuds((0,-3,5.0),1.9); k.nostuds((0,-3,6.8),.9); k.glow(GL); zdone(k,spots=(['#ffb52e',P],.35))
