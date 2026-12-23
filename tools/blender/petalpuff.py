import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z14 import *
# threat display of a blossom goose: petal-blade wings mantled, bark neck, hissing saw bill
k=zsetup('S105_Petalpuff',pitch=.82)
B,D,DD,L,INK,GL,W,TG='#ffb7d5','#f06aa6','#a3265f','#ffe6f0','#180d14','#2ff5d2','#fff0dc','#ff3d7f'
k.blob((4.6,6.0,4.4),B,e=.75,ev=.65,nu=20,nv=9,at=(0,1.3,4.6),rot=(-16,0,0)); body=Surf(k.parts[-1]); O=(0,1.3,4.6)
# neck of black bark, thorned
P,Q=bark(k,[(0,-.4,5.0,1.75),(0,-1.9,6.2,1.15),(0,-2.0,7.7,.85),(0,-2.7,8.8,.95)],7,BARK,seg=9,studs=False)
for i in (2,3,4,5): p=P[i]; k.cone(tuple(p+Vector((0,Q[i]*.6,.1))),tuple(p+Vector((0,Q[i]+1.0,.75))),.3,DD,seg=4,smooth=False)
# ruff of petals where bark meets body
for i,a in enumerate(range(-90,270,36)):
    c,s=cos(rad(a)),sin(rad(a)); b=Vector((c*1.25,-.75+.45*s,5.5+s*.95)); petal(k,b,b+Vector((c*1.9,-.75+.5*s,s*1.5-.35)),1.6,[DD,D,L],side=(-s,0,c),th=.12)
# head
n=len(k.parts)
k.blob((3.4,3.3,2.9),BARK,e=.8,ev=.7,nu=16,nv=8,at=(0,.3,.5)); hd=Surf(k.parts[-1])
blade(k,hd,.88,.75,MEAN,GL,INK,s=.68,tilt=12,slit=(.17,.62))
for s in (1,-1):                                                          # brows: petals swept back into horns
    petal(k,(s*.15,-1.5,1.15),(s*2.9,.1,2.7),1.15,[DD,D,B],side=(0,-.75,.65),bow=(0,-.35,.1),th=.22,root=.5)
    petal(k,(s*.9,-.4,1.6),(s*2.0,2.0,2.7),1.0,[DD,D,D],side=(s*.5,-.6,.6),th=.16)
def bill(up):
    s=1 if up else -1; R_=[(.2,1.25,.75),(-1.3,1.05,.62),(-2.6,1.0,.4),(-3.4,.6,.22)] if up else [(.2,1.05,.5),(-1.2,.9,.45),(-2.3,.85,.32),(-3.0,.5,.18)]
    loft(k,[(y,[(w*.35,s*h),(w,s*h*.35),(w*.9,0)]) for y,w,h in R_],['#ffcf5a','#e08a2a'],pick=lambda r,i,q:int(r==2),studs=False); 
    for j in range(6 if up else 5): y=-.35-.52*j; w=1.02*(1 if up else .88); l=(.8,.5)[j%2]; k.cone((w-.08,y,.06*s),(w*1.02,y-.1,-s*l),.2,W,seg=4,smooth=False,mirror=True)
    for x in (.3,): k.cone((x,-3.2 if up else -2.8,.05*s),(x*.9,-3.4 if up else -2.95,-s*.6),.18,W,seg=4,smooth=False,mirror=True)
i=len(k.parts); bill(True); k.blob((.26,.5,.12),INK,e=1,nu=6,nv=3,at=(.5,-1.6,.48),rot=(12,30,20),studs=False,mirror=True); k.group(i,T(0,-1.05,-.05,rx=-6))
i=len(k.parts); bill(False); k.tube([(0,.2,.15),(0,-1.4,.25),(0,-2.4,.75),(0,-3.1,1.0)],[.5,.42,.25,.015],TG,seg=5,studs=False,smooth=False)
for y in (-.7,-1.3,-1.9): k.cone((.28,y,.35),(.5,y+.35,.75),.12,W,seg=4,mirror=True)
k.group(i,T(0,-.95,-.75,rx=30))
k.blob((1.9,2.0,1.4),INK,e=.8,nu=10,nv=5,at=(0,-.8,-.4),studs=False)
k.group(n,T(0,-3.0,9.0,rx=5,rz=-9,s=1.12))
# wings: arm of bark, long notched blades from the wrist, coverts over them
for s in (1,-1):
    up=0 if s>0 else 5
    S,E,WR=Vector((s*1.6,.2,5.9)),Vector((s*3.3,.9,8.0)),Vector((s*4.7,.3,7.7+.1*up))
    limb(k,[(*S,.95),(*E,.6),(*WR,.5)],5,BARK,seg=7,studs=False,smooth=False)
    k.tube([WR+Vector((0,-.2,0)),WR+Vector((s*.5,-1.3,.5)),WR+Vector((s*.35,-2.0,-.4))],[.34,.28,.015],INK,seg=4,studs=False,smooth=False)
    for i,(a,l) in enumerate(((114,4.0),(82,5.4),(50,5.5),(18,4.9),(-14,4.6),(-48,4.2))):
        a+=up; d=Vector((s*cos(rad(a)),.12+.05*(i%2)*2,sin(rad(a)))); b=WR+d*.35+Vector((0,.14*(i%2),0)); d=Vector((s*cos(rad(a)),.22,sin(rad(a))))
        petal(k,b,WR+d*l*.92,1.6,[DD,D,DD] if i%2 else [DD,B,L],side=(-s*sin(rad(a)),0,cos(rad(a))),bow=(0,-.45,0),th=.17,notch=.2,root=.3,wide=.68,studs=True)
    for i in range(4):
        t=.12+.24*i; b=S.lerp(E,min(1,t*1.4)) if t<.7 else E.lerp(WR,(t-.7)*3); petal(k,b+Vector((0,.1,.2)),b+Vector((s*(1.0+.2*i),.9,-3.2+.1*i)),1.7,[DD,D,B],side=(1,.25,0),th=.14)
# tail
for i in range(5): u=i-2; petal(k,(u*.45,3.5,5.4),(u*1.3,6.3-.25*abs(u),7.9-.5*abs(u)),1.3,[DD,D,B],side=(1,0,0),bow=(0,.3,-.5),th=.15)
# legs
limb(k,[(1.3,1.6,3.4,1.2),(1.75,1.0,2.2,.7),(1.7,1.5,1.2,.42),(1.7,.6,.4,.45)],6,BARK,seg=7,studs=False,smooth=False,mirror=True)
claws(k,(1.7,.6,.45),(-125,-90,-55,90),(1.9,2.2,1.9,1.1),.4,BARK,mirror=True)
k.nostuds((0,-5,9.3),2.2); k.glow(GL); zdone(k,spots=([L,D],.3))
