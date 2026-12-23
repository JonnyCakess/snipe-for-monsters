import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z16 import *
# a shelf cloud that crawls: wide, low wedge, tiers of storm, lightning for teeth
k=zsetup('S121_Fluffling',pitch=.92)
Y,Y2='#ffc21a','#fff0a8'
k.blob((9.6,6.6,2.4),INK,e=.7,nu=16,nv=5,at=(0,.4,2.0),studs=False)
k.blob((11.2,6.8,3.1),STORM,e=.62,ev=.62,nu=20,nv=7,at=(0,-.1,3.75),rot=(6,0,0)); f=Surf(k.parts[-1])
# jaw: a flat scoop that sticks out further than the lip
hb.lathe(k,[(0,.15),(3.6,.15),(4.75,.7),(4.9,1.25),(4.2,1.3),(0,1.0)],SLATE,seg=20,sy=.78,mod=lambda a,i:1+(.05 if int(a/18)%2 else -.03)*(i>1),at=(0,-.45,0),smooth=False,only=('-y','-x','+x'))
for i,x in enumerate((-3.9,-2.9,-1.75,-.7,.5,1.5,2.7,3.8)):
    y=-.45-.78*math.sqrt(max(0,4.6**2-x*x)); k.cone((x,y+.12,1.1),(x*1.03,y-.3,1.2+(1.0,1.5,.8,1.2,.75,1.6,.9,1.15)[i]),.27,WHITE,seg=4,smooth=False)
for i,x in enumerate((-4.3,-3.4,-2.3,-1.2,0,1.05,2.1,3.3,4.25)):
    p,n=f.at(x,2.75-.02*x*x); L=(.8,1.25,1.0,1.75,.95,1.3,1.9,1.05,.85)[i]
    if i in (1,3,6): bolt(k,p+Vector((0,.1,.1)),p+Vector((.1*x,-.35,-L-.15)),.34,[Y,Y,Y2],amp=.2,steps=3)
    else: k.cone(tuple(p+Vector((0,.1,.1))),tuple(p+Vector((.03*x,-.25,-L))),.3,WHITE,seg=4,smooth=False)
E_=[(-1.15,-.42),(0,-.55),(1.05,.1),(1.2,.72),(.1,.4),(-.95,.12)]
blade(k,f,2.55,3.75,E_,Y,INK,s=1.12,tilt=4,slit=(.26,1.0),sx=.05)
# tiers above: ragged shelves, then boiling towers with a crooked anvil
cloud(k,[(0,-2.6,5.05,3.6,2.4,1.3),(2.9,-2.35,5.35,3.4,2.4,1.5),(-2.9,-2.35,5.35,3.4,2.4,1.5),(5.1,-.9,4.95,2.9,3.0,1.9),(-5.1,-.9,4.95,2.9,3.0,1.9)],cols=(WHITE,HAZE,SLATE),seed=3,nu=8,nv=4)
cloud(k,[(0,.4,5.6,6.6,4.8,2.2),(4.4,1.7,4.6,3.6,3.6,2.4),(-4.4,1.7,4.6,3.6,3.6,2.4),(0,2.9,4.1,7.0,3.0,3.0),(-1.9,.6,6.9,3.6,3.2,1.8)],seed=11,nu=10,nv=5)
crust(k,2.9,.75,WHITE,(-2.3,.7,7.95),rot=(-6,-9,0),seg=11,seed=4,j=.22,sy=.8)
crust(k,1.9,.6,WHITE,(2.9,.9,6.9),rot=(-4,12,20),seg=9,seed=7,j=.25,sy=.8); cloud(k,[(2.7,.9,6.2,2.2,2.0,1.5)],seed=5,nu=7,nv=4)
for a,b in (((-4.3,.4,7.9),(-6.7,-.2,9.0)),((4.2,.6,6.9),(6.6,.1,8.3)),((.6,.4,6.8),(1.0,-.3,9.0))): bolt(k,a,b,.3,[Y,Y,Y2],side=(0,.3,1),amp=.17)
# four hooked storm legs, elbows out
for s in (1,-1):
    for (a,b,c) in (((3.9,-1.4,2.6),(6.5,-2.0,3.3),(6.6,-3.1,.5)),((3.8,2.0,2.6),(6.4,2.7,3.0),(6.7,3.5,.5))):
        limb(k,[(s*a[0],*a[1:],1.0),(s*b[0],*b[1:],.72),(s*c[0],*c[1:],.55)],4,SLATE,seg=8)
        for w in (-38,0,38):
            d=Vector((s*.55+sin(rad(w))*.9,-cos(rad(w)),0)).normalized(); p=Vector((s*c[0],c[1],.5)); k.tube([p,p+d*.8+Vector((0,0,.3)),p+d*1.5-Vector((0,0,.47))],[.36,.28,.015],INK,seg=4,studs=False,smooth=False)
        k.cone((s*b[0],b[1],b[2]+.3),(s*(b[0]+1.0),b[1]+.3,b[2]+1.2),.35,INK,seg=4,smooth=False)
k.nostuds((2.6,-3.3,3.8),1.5); k.nostuds((-2.6,-3.3,3.8),1.5); zdone(k)
