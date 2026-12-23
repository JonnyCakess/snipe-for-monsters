import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z17 import *
k=zsetup('S130_Glyph_Golem',pitch=.96)
G,GL,GD,DK,INK,EY,EL,MO,TO='#8a8f7a','#aab093','#646a58','#3a3f38','#141612','#ff8a14','#ffd070','#4f8a2c','#e9e3c6'
# a broken rune gate on the prowl: ring of arch stones, a boulder skull wedged in the hollow, the lowest arch stones are its jaw
C=(0,0,6.0); A=[(48,84),(88,128),(132,166),(170,206),(-26,8),(12,44)]
stone(k,(6.4,2.0,6.4),DK,(0,1.15,6.0),(4,0,0),seed=2,cuts=4,cut=.9,studs=True); hub=len(k.parts)
F_=[]
for i,(a0,a1) in enumerate(A):
    r1=4.5+(.18*(-1)**i); arch(k,C,2.75,r1,a0,a1,2.3,(G,GL,GD,G,GL,GD)[i],n=2,bevel=.16); F_.append(k.parts[-1])
R_=Surf(F_)
for i,(a0,a1) in enumerate(A): a=rad((a0+a1)/2); rune(k,R_,(3.62*cos(a),0,6+3.62*sin(a)),(0,-1,0),i,.62,EY,r=.1,turn=math.degrees(a)-90)
# ears: two arch stones burst out of the ring as leaning stelae
for s,l in ((1,3.0),(-1,2.3)):
    n=len(k.parts); k.slab([(-.75,0),(.75,0),(.62,l*.8),(.2,l),(-.6,l*.72)][::1],1.3,(GL,G)[s<0],bevel=.12); e=Surf(k.parts[-1]); rune(k,e,(0,0,l*.42),(0,-1,0),3 if s>0 else 4,.45,EY,r=.085); k.group(n,T(s*2.5,.1,9.5,ry=s*24))
# skull boulder
n=len(k.parts); hb.rock(k,(5.3,3.7,4.3),DK,(0,0,0),e=.62,seed=6,j=.035,nu=14,nv=7); H=Surf(k.parts[-1])
E_=[(-.95,-.4),(.1,-.55),(.85,-.1),(1.0,.5),(.1,.36),(-.6,.0)]
for s in (1,-1): lit(k,H,1.12,.25,E_,EY,INK,s=.95,flip=s,slit=(.1,-.04,.17,.8))
decal(k,H,oval(0,1.28,.95,1.1,10),INK,lift=.07); decal(k,H,poly(0,1.28,[(0,-.42),(.3,0),(0,.42),(-.3,0)],sub=2),EY,lift=.16,bulge=.06); decal(k,H,oval(0,1.28,.13,.55,7),INK,lift=.3)
for s in (1,-1): stone(k,(2.3,.95,.62),G,(s*1.35,-1.62,1.05),(6,-s*24,s*12),seed=8+s,cuts=2,cut=.3,studs=False)
stone(k,(.75,.7,1.3),G,(0,-1.95,-.35),(-14,0,0),taper=(.6,.8),seed=3,cuts=1,studs=False)
for x,l,r in ((-1.75,.8,.34),(-1.05,1.25,.4),(-.35,.75,.32),(.4,.95,.36),(1.1,.7,.32),(1.75,1.35,.4)): y=-1.55+abs(x)*.28; k.crystal((x,y,-1.1),(x*1.03,y-.28,-1.5-l),r,TO,seg=4,neck=.35)
k.group(n,T(0,-1.35,6.25,rx=5))
# lit gullet and jaw of arch stones
k.blob((4.4,2.2,2.6),INK,e=.7,nu=10,nv=5,at=(0,-.5,3.9),studs=False)
for i,(x,h) in enumerate(((-1.2,1.5),(0,1.9),(1.2,1.4))): fire(k,(x,-1.55,3.0),h,.6,[EL,EY,'#c93c06'],lean=(.05*(-1)**i,0),seg=5)
n=len(k.parts)
for a0,a1,c in ((206,247,GL),(250,290,G),(293,334,GD)): arch(k,(0,0,0),2.75,4.35,a0,a1,2.5,c,n=2,bevel=.16)
J=Surf(k.parts[n:])
for a,i in ((227,2),(270,1),(313,0)): rune(k,J,(3.55*cos(rad(a)),0,3.55*sin(rad(a))),(0,-1,0),i,.55,EY,r=.095,turn=a-270)
for a,l,r in ((212,1.5,.42),(226,.75,.34),(241,1.1,.38),(256,.65,.32),(271,.95,.36),(287,.6,.32),(301,1.15,.38),(316,.7,.34),(329,1.3,.42)): p=Vector((2.95*cos(rad(a)),-1.0,2.95*sin(rad(a)))); k.crystal(p,p+Vector((-cos(rad(a))*l*.22,-.3,l)),r,TO,seg=4,neck=.35)
k.group(n,T(0,-1.35,5.75,rx=-7))
# arms: knuckle walker
for s in (1,-1):
    y=-.6 if s>0 else .3
    hb.rock(k,(2.9,2.9,2.7),GL if s>0 else G,(s*5.0,.3,6.5),rot=(0,s*18,0),e=.5,seed=4+s,nu=10,nv=6); k.tube([(s*5.1,.2,6.2),(s*5.9,-.5+y*.3,4.2)],[.95,.85],DK,seg=7,smooth=False,studs=False)
    stone(k,(2.5,2.5,2.9),G if s>0 else GL,(s*5.9,-1.0+y,3.3),(6,s*4,s*8),taper=(.82,.82),seed=20+s,cuts=3,cut=.3); f=Surf(k.parts[-1]); rune(k,f,(s*5.9,-1.0+y,3.4),(0,-1,.0),(4,5)[s<0],.72,EY,r=.11); rune(k,f,(s*5.9,-1.0+y,3.4),(s,0,0),(1,3)[s<0],.72,EY,r=.11)
    stone(k,(2.9,2.6,1.6),GD,(s*6.0,-1.6+y,1.05),(0,0,s*6),seed=30+s,cuts=3)
    for u in (-.95,0,.95): stone(k,(.85,1.2,1.05),DK,(s*6.0+u,-3.1+y,.62),(-14,0,u*6),seed=int(40+u*2),cuts=1,studs=False); hook3(k,(s*6.0+u,-3.5+y,.75),(s*6.0+u*1.15,-4.7+y,.03),(0,0,.3),.32,TO,n=3,seg=4)
    k.tube([(s*2.0,1.2,3.6),(s*2.7,1.8,1.9)],[1.0,.85],DK,seg=7,smooth=False,studs=False); stone(k,(2.2,2.7,1.7),G,(s*2.8,1.6,.95),(0,0,s*10),seed=50+s,cuts=3)
    for u in (-.6,.1,.75): hook3(k,(s*2.8+u,.35,.55),(s*2.9+u*1.2,-.75,.03),(0,0,.25),.27,TO,n=3,seg=4)
# back plate: the fallen keystone, moss
stone(k,(4.6,1.5,4.4),G,(0,2.6,6.4),(8,0,0),seed=61,cuts=4,cut=.7); bp=Surf(k.parts[-1]); rune(k,bp,(0,2.6,6.4),(0,1,0),2,1.35,EY,r=.15)
for a,sz in (((-2.6,-.2,9.55),1.7),((5.2,.2,7.85),1.9),((-5.9,-.6,4.85),1.7),((1.0,2.5,8.65),2.0),((3.9,-.6,8.35),1.2)): k.blob((sz,sz*.85,.55),MO,e=.8,nu=8,nv=4,at=a,studs=False)
for a,l in (((-3.0,-1.05,9.4),1.2),((-2.3,-1.1,9.5),.8),((5.6,-1.0,7.6),1.3),((4.9,-1.15,7.7),.8),((-6.3,-1.95,4.7),.9)): k.cone(a,(a[0],a[1]-.12,a[2]-l),.26,MO,seg=4,smooth=False)
k.nostuds((0,-3.2,6.4),2.3); k.glow(EY); zdone(k,spots=([GL,MO],.22))
