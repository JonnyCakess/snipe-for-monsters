import sys; sys.path.insert(0,__file__.rsplit("/",1)[0])
from helpers_z7 import *
k=zsetup('S050_Icicle_Imp',pitch=.62)
B,D,DD,L,INK,GL,W,CL='#9fd8ff','#4f9fdc','#1f4f86','#dff4ff','#071427','#ffd21f','#f6fcff','#131b30'
# one huge icicle that fell point first and woke up
P,Q=curve([(0,.7,.1,.22),(.1,1.1,1.6,.62),(0,1.2,3.2,1.12),(0,.8,4.7,1.5),(0,.1,5.8,1.25),(0,-.4,6.5,.9)],12); o=k.tube(P,Q,B,seg=9,smooth=False)
tone(k,o,D,lambda c,n:any(a<c.z<b for a,b in ((.6,1.15),(2.1,2.65),(3.4,3.95))))
bd=Surf(o)
for i,(z,n_,l) in enumerate(((5.5,9,1.5),(4.4,8,1.3),(3.1,7,1.1))):                        # skirts of icicles, like a frozen fall
    for j in range(n_):
        a=360*j/n_+i*20
        if i==0 and -130<(a+180)%360-180<-50: continue
        p,m=bd.out((0,1.0-.12*i if i else .4,z),pit(a,0)); icicle(k,p-m*.1,l*(.75+.45*((j*2+i)%3)/2),.32,(D,B,D if -140<(a+180)%360-180<-40 else L)[(j+i)%3],lean=(m.x*.45,m.y*.45),seg=4,up=.2)
for z,l in ((5.7,1.5),(4.8,1.8),(3.8,1.4)): p,m=bd.out((0,.9,z),(0,1,.1)); k.crystal(p-m*.2,p+Vector((0,l*.8,l*.65)),.36,L if z<5 else W,seg=4,neck=.4)
# crater
crust(k,2.7,.5,D,(0,.7,.22),seed=6,seg=13,j=.3,studs=True)
for i in range(9): a=rad(40*i+12); l=(1.5,.8,1.15)[i%3]; k.crystal((cos(a)*1.3,.7+sin(a)*1.3,.2),(cos(a)*(1.9+l*.5),.7+sin(a)*(1.9+l*.5),.35+l),.38,(L,B,W)[i%3],seg=4,neck=.35)
# head
n=len(k.parts)
k.blob((3.5,2.9,2.7),B,e=.75,ev=.72,nu=18,nv=8,taper=1.12,at=(0,0,.35)); hd=Surf(k.parts[-1])
k.blob((2.7,2.4,.9),INK,e=.8,nu=14,nv=5,at=(0,-.55,-.85),studs=False)
E_=[(-.8,-.12),(-.25,-.5),(.42,-.36),(.85,.5),(.1,.3)]
blade(k,hd,.86,.45,E_,GL,INK,s=1.0,rim=1.28,tilt=4,slit=(.13,.6))
# brow: a broken pane, notched over the nose
k.slab([(-2.1,1.5),(-1.5,.95),(-.8,.62),(-.12,.12),(.25,.5),(.9,.68),(1.55,.95),(2.3,1.75),(1.5,1.5),(.8,1.62),(.35,1.25),(-.1,1.75),(-.7,1.3),(-1.3,1.62)],.55,D,bevel=.06,at=(0,-1.42,.28),rot=(-10,0,0),studs=False)
for x,l in ((-1.05,1.3),(-.35,2.1),(.4,1.7),(1.05,1.0)): k.crystal((x,-.3,1.35),(x*1.5,.35,1.55+l),.34,W if l>1.5 else L,seg=4,neck=.4)
# ears: long split shards
for s in (1,-1):
    w=[(1.2,-.25),(2.6,-.05),(3.4,-.35),(3.3,.25),(4.9,1.15),(3.1,1.2),(2.9,1.75),(2.2,1.15),(1.2,.75)]; w=[(s*x,z) for x,z in w][::s]
    k.slab(w,.34,B,bevel=.08,at=(0,.35,.35),rot=(0,0,s*14),studs=False); k.slab([(s*(1.5+(abs(x)-1.2)*.72),.42+(z-.42)*.55) for x,z in w],.2,DD,bevel=.03,at=(0,.12,.35),rot=(0,0,s*14),studs=False)
# lance jaw: long icicle under a short face, saw edge
k.tube([(0,.5,-1.3),(0,-1.2,-1.5),(0,-3.0,-1.25),(0,-6.0,.1)],[.95,.98,.56,.02],L,seg=6,studs=False,smooth=False)
k.tube([(0,-.4,-.92),(0,-1.5,-.86),(0,-2.6,-1.0)],[.5,.5,.15],INK,seg=6,studs=False)
for y,l,w in ((-.9,.75,.88),(-1.45,1.05,.84),(-2.0,.7,.68),(-2.55,.85,.5),(-3.2,.6,.44),(-3.9,.45,.3)): k.cone((w,y,-1.3+.12*max(0,-y-2)*2),(w*1.12,y-.25,-1.05+l+.24*max(0,-y-2)),.2,W,seg=4,smooth=False,mirror=True)
for x,l in ((0,.5),(.36,.95),(.74,.6),(1.1,1.0),(1.4,.55)): p,m=hd.at(x,-.62); k.cone(tuple(p+Vector((0,.1,.12))),tuple(p+Vector((x*.08,-.12,-l))),.18,W,seg=4,smooth=False,mirror=x>0)
k.tube([(0,-1.25,.35),(0,-2.0,.12),(0,-2.75,-.5)],[.34,.24,.02],D,seg=5,studs=False,smooth=False)                                        # hooked nose
k.group(n,T(0,-1.05,7.45,rx=8,ry=-7,s=1.06))
# arms: one lifted, one stabbing down; fingers are icicles
for s,pts in ((1,[(1.0,.0,5.7,.55),(2.4,.5,5.0,.42),(3.0,-.6,4.3,.34),(2.9,-1.8,4.4,.36)]),(-1,[(-1.0,.0,5.7,.55),(-3.0,.5,4.9,.42),(-4.6,-.2,5.6,.34),(-5.0,-1.0,6.7,.36)])):
    limb(k,pts,6,B,seg=6,smooth=False); h=Vector(pts[-1][:3]); e=(h-Vector(pts[-2][:3])).normalized(); el=Vector(pts[1][:3])
    k.blob((.95,.95,.85),DD,e=.8,nu=8,nv=5,at=h,studs=False); k.crystal(el,el+Vector((s*.5,1.3,.5)),.32,L,seg=4,neck=.4)
    for u in (-.62,-.2,.22,.64):
        b=h+Vector((u*.9,-.15,.05 if s>0 else .25)); f=(Vector((u*1.2+s*.1,-1.0,-.9)) if s>0 else Vector((u*1.3,-1.0,.75))); l=2.0-abs(u)*.5
        k.tube([b,b+f*l*.45+Vector((0,0,.22)),b+f*l*.8+Vector((0,-.1,-.35 if s<0 else -.6))],[.24,.2,.012],L if s>0 else W,seg=4,studs=False,smooth=False)
k.nostuds((0,-2.5,7.7),1.9); k.glow(GL); zdone(k,spots=([L,W],.35))
