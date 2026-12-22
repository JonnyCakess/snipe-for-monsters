import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_b import *
k=Kit('S096_Banshee Baroness',pitch=.62,stud_seg=6)
L,L2,P,PD,INK,EYE,PALE='#d6c2ff','#a98be0','#5b2f96','#32165c','#0d0618','#b9ff3c','#f3ecff'
W=lambda n,amp: (lambda a,i: 1+amp[i]*math.cos(rad(a*n)))
# tattered gown: narrow waist, fluted bell, two layers of ragged hem
lathe(k,[(1.0,6.3),(1.3,5.7),(1.0,5.0),(1.3,4.2),(1.75,3.4),(2.05,2.7)],L,seg=32,sy=.85,mod=W(8,[0,0,0,.05,.09,.12]),at=(0,.25,0))
lathe(k,[(1.27,4.95),(1.2,4.62)],PD,seg=16,sy=.85,at=(0,.25,0),studs=False)
def strip(a,r0,z0,l,w,col,sway=.3,fl=.3,ph=0,**kw):
    def f(u,v):
        ww=w*(1-v)**.8*(1+.28*sin(v*17+ph)); ang=a+math.degrees((u-.5)*ww/r0)+9*sin(v*4+ph)
        r=r0*(1+fl*v-.3*fl*v*v)+.16*sin(v*8+ph); x,y,_=pol(r,ang); return (x+sway*v*v,y*.85+.25,z0-l*v)
    sheet(k,f,2,6,.17,col,**kw)
S=('-y','+y','+x','-x')
for i in range(8): strip(22+45*i,2.0,3.0,(2.9,1.7,3.3,2.2,2.6,3.4,1.6,3.0)[i],1.75,L,ph=i*2.1,only=S)
for i in range(8): strip(45*i,1.75,3.1,(2.3,3.6,2.7,3.4,2.4,3.0,3.8,2.6)[i],1.5,L2 if i%2 else P,ph=i*1.3,studs=False)
lathe(k,[(1.8,3.0),(.3,2.7)],INK,seg=12,sy=.85,at=(0,.25,0),studs=False)
k.tube([(0,.3,3.4),(0,.35,2.2),(.15,.4,1.2),(.45,.6,.3),(.6,1.1,-.5),(.4,1.6,-.9)],[1.2,1.05,.8,.5,.28,.02],L2,seg=10)
warp(k,lambda v: Vector((v.x,v.y+.06*max(0,5.2-v.z)**1.9,v.z)))
# corset ribs
for z,r in((5.55,1.24),(5.2,1.12)):
    for s in(1,-1): k.tube([pol(r+.03,-90+s*a,z+.14*(a/70)-.05,.25) if 0 else (s*(r+.02)*sin(rad(a)),.25-(r+.03)*.87*cos(rad(a)),z+.22*(a/75)) for a in(6,30,55,78)],[.1,.11,.1,.03],PALE,seg=6,studs=False)
# spiked ruff collar standing behind the head
def fan(a,l,w,col,y,off):
    c,s=cos(rad(a)),sin(rad(a))
    o=[(-w*.45,.7),(-w,l*.6),(-w*.35,l*.78),(0,l),(w*.35,l*.78),(w,l*.6),(w*.45,.7)]
    k.slab(o,.2,col,bevel=0,at=(0,y,6.75),rot=(-14,90-a,0),only=('-y','+y'))
for i in range(9): fan(-14+26*i,(2.5,2.9,3.3,3.6,3.7,3.6,3.3,2.9,2.5)[i],.72,'#7b45c4',.55+.02*(i%2)*6,0)
for i in range(8): fan(-1+26*i,(2.0,2.3,2.6,2.8,2.8,2.6,2.3,2.0)[i],.5,PD,.38,0)
k.blob((2.2,.5,1.8),PD,e=.8,nu=12,nv=6,at=(0,.72,6.9),studs=False)
k.tube([(-.95,.1,6.3),(-.6,-.5,6.35),(0,-.7,6.3),(.6,-.5,6.35),(.95,.1,6.3)],[.2,.28,.3,.28,.2],PD,seg=8,studs=False)
# long pale face frozen in a scream
k.blob((2.0,1.9,3.1),PALE,e=.75,ev=.8,nu=20,nv=12,taper=1.25,at=(0,-.55,7.75))
k.blob((1.5,1.2,1.5),PALE,e=.75,nu=16,nv=6,at=(0,-.75,6.35),studs=False)
k.blob((1.32,.6,2.5),INK,e=.85,nu=16,nv=8,taper=1.1,at=(0,-1.4,6.75),rot=(-3,0,0),studs=False)
k.blob((.7,.3,1.3),P,e=.9,nu=10,nv=6,at=(0,-1.6,6.65),studs=False)
for i in range(6):
    x=-.5+.2*i; cone(k,(x,-1.6,7.95-abs(x)*.5),(x*.92,-1.82,(7.15,7.4,6.75,7.3,6.9,7.35)[i]),.11,PALE,seg=5)
for i in range(5):
    x=-.42+.21*i; cone(k,(x,-1.55,5.62+abs(x)*.5),(x*.92,-1.82,(6.45,6.1,6.6,6.15,6.4)[i]),.11,PALE,seg=5)
# one huge slit eye under a knife-edged widow's peak
k.blob((1.75,.6,1.05),INK,e=.9,nu=16,nv=6,at=(0,-1.45,8.5),studs=False)
k.blob((1.45,.5,.78),EYE,e=1,nu=14,nv=6,at=(0,-1.58,8.46),studs=False)
k.blob((.15,.24,.72),INK,e=1,nu=8,nv=4,at=(0,-1.8,8.46),studs=False)
k.slab([(0,8.74),(.55,8.86),(1.15,9.0),(1.2,8.0),(1.5,9.0),(1.2,9.8),(.5,9.55),(0,9.75),(-.5,9.55),(-1.2,9.8),(-1.5,9.0),(-1.2,8.0),(-1.15,9.0),(-.55,8.8)],.55,PD,bevel=.06,at=(0,-1.55,0),studs=False)
for s in(1,-1): k.tube([(s*.72,-1.5,8.0),(s*.86,-1.42,7.4),(s*.74,-1.42,6.7)],[.05,.1,.02],P,seg=5,studs=False)
# hair whipping up like smoke
for i,(x,y,tx,ty,tz,r) in enumerate(((0,-.3,.5,.9,12.7,.55),(.6,-.3,2.0,.4,12.1,.5),(-.6,-.3,-1.7,.5,12.4,.5),(.85,.1,3.0,.9,10.9,.46),(-.85,.1,-2.9,1.0,11.1,.46),(.3,.4,1.3,2.6,11.6,.5),(-.4,.4,-1.0,2.7,11.3,.5))):
    n=7; pts=[]; ra=[]
    for j in range(n):
        t=j/(n-1); w=.5*sin(t*6.3+i*1.9)*t**.6; pts.append((x+(tx-x)*t**1.3+w,y+(ty-y)*t,8.7+(tz-8.7)*t**.9+.18*sin(t*9+i))); ra.append(max(.02,r*(1-t**1.6)))
    k.tube(pts,ra,'#7b45c4' if i%2 else PD,seg=7,studs=False)
# crooked antennae carrying witch lanterns
for s in(1,-1):
    k.tube([(s*.6,-1.0,9.2),(s*1.7,-1.2,10.0),(s*2.8,-1.35,9.9),(s*3.1,-1.45,9.2),(s*2.85,-1.45,8.95)],[.2,.15,.12,.1,.04],INK,seg=6,studs=False)
    x=s*3.0
    k.tube([(x,-1.45,9.15),(x,-1.45,8.75)],[.05,.05],INK,seg=5,studs=False)
    lathe(k,[(.05,.4),(.42,.05),(.42,-.02)],INK,seg=6,at=(x,-1.45,8.45),smooth=False,studs=False)
    lathe(k,[(.3,.05),(.36,-.35),(.26,-.7)],EYE,seg=6,at=(x,-1.45,8.45),smooth=False,studs=False)
    lathe(k,[(.34,-.66),(.34,-.78),(.02,-1.05)],INK,seg=6,at=(x,-1.45,8.45),smooth=False,studs=False)
# arms raised, enormous hanging sleeves, needle fingers
k.tube([(.9,.1,6.05),(1.9,-.1,6.1),(2.9,-.7,5.75),(3.5,-1.5,6.2)],[.5,.42,.4,.28],L,seg=10,mirror=True)
def sleeve(u,v):
    a=2.2+1.5*u; top=(6.15-.45*u+.35*max(0,u-.6)); dp=(1.0+2.3*u)*(1+.2*sin(u*22)); return (a,-.15-1.25*u**1.6+.1*v*sin(u*9),top-dp*v)
sheet(k,sleeve,8,4,.3,L,mirror=True,only=('-y','+y'))
k.tube([(3.35,-1.3,6.1),(3.55,-1.6,6.3)],[.42,.42],P,seg=10,studs=False,mirror=True)
k.blob((.7,.5,.75),PALE,e=.8,nu=10,nv=6,at=(3.62,-1.75,6.55),studs=False,mirror=True)
for dx,dz,l in((-.3,.1,1.5),(-.06,.28,1.9),(.24,.15,1.6)):
    cone(k,(3.62+dx,-1.8,6.6+dz),(3.62+dx*2.6,-2.95,6.6+dz+l*.5),.19,PD,mid=(3.62+dx*2.2,-1.95,6.65+dz+l*.62),mirror=True)
cone(k,(3.38,-1.8,6.4),(2.9,-2.8,6.4),.17,PD,mid=(3.05,-2.1,6.6),mirror=True)
k.nostuds((0,-1.4,7.6),1.5)
done(k,flat=.62)
