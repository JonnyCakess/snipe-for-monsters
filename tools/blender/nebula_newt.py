import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z18 import *
k=zsetup('S138_Nebula_Newt',pitch=.74)
B,BL,BD,NV,MG,PK,EY='#6ae3ff','#d8fbff','#2f9fd6','#1b2358','#d13bd0','#ff9be8','#ffd23a'
# a low, sprawling salamander: TWO lower jaws stacked under one skull, gas clouds for gills, a tail that bleeds nebula
P=[(0,-2.4,1.9,1.35),(0,-.6,1.95,1.75),(.15,1.4,1.85,1.75),(.3,3.4,1.6,1.3),(.1,5.2,1.35,.95),(-.9,6.9,1.4,.72),(-2.3,8.0,2.0,.5),(-3.6,8.0,3.1,.28),(-4.3,7.2,4.0,.04)]
p,r=curve(P,20); k.tube(p,r,B,seg=14); o=k.parts[-1]; S=Surf(o)
tone(k,o,NV,lambda c,n:n.z<-.35)
# nebula on the back: patches in three colours with stars in them
for i,(a,y,w,h) in enumerate(((1,-.9,1.5,1.3),(-1,.3,1.6,1.4),(1,1.7,1.5,1.3),(-1,3.0,1.2,1.1))):
    q=random.Random(i+3); O=[(w*q.uniform(.75,1.05)*cos(2*pi*j/9),h*q.uniform(.75,1.05)*sin(2*pi*j/9)) for j in range(9)]; c=(0,y,1.8); d=(a*.62,0,.8)
    patch(k,S,c,d,O,NV,lift=.06,rings=2); patch(k,S,c,d,[(x*.62+.1,z*.6-.08) for x,z in O],MG,lift=.12,rings=1); l,n=S.out(c,d); twinkle(k,l+n*.18,.42,STAR,n=n,rot=20*i,th=.3)
# gas plumes along the spine: swept tongues, dark root to pink tip
for i,(j,h,rr) in enumerate(((2,1.7,.5),(4,2.1,.55),(6,2.2,.55),(8,1.9,.5),(10,1.7,.45),(12,1.5,.4),(14,1.3,.34),(16,1.1,.28))):
    fire(k,p[j]+Vector((0,0,r[j]*.75)),h+.4,rr,[NV,MG,PK,BL],d=((.22,-.22)[i%2],.95,1.0) if j<13 else (-.3,.5,1),wig=.16*(1,-1)[i%2])
# sprawling legs, elbows out
for s,yf,yb in ((1,-.5,.3),(-1,.45,-.3)):
    limb(k,[(s*1.2,-1.6,2.0,.85),(s*2.9,-1.7+yf*.6,2.5,.68),(s*3.7,-2.3+yf,1.3,.52),(s*3.9,-2.9+yf,.45,.48)],6,B,seg=8); k.blob((1.4,1.3,.6),BD,e=.8,nu=10,nv=4,at=(s*3.95,-3.0+yf,.36),studs=False); claws(k,(s*3.95,-3.1+yf,.36),[-90+s*x for x in (-32,2,36,72)],1.45,.24,INK,h=.35)
    limb(k,[(s*1.0,2.9,1.7,.8),(s*2.6,2.6+yb*.6,2.3,.64),(s*3.3,3.5+yb,1.2,.48),(s*3.5,3.2+yb,.42,.44)],6,B,seg=8); k.blob((1.3,1.2,.56),BD,e=.8,nu=10,nv=4,at=(s*3.55,3.1+yb,.34),studs=False); claws(k,(s*3.55,3.0+yb,.34),[-90+s*x for x in (-20,16,52)],1.25,.22,INK,h=.32)
# head: broad spade
n=len(k.parts)
def spade(h,z,c,yo=0,s=1,**kw):
    """flat jaw plate, round snout, wide cheeks"""
    pr=[]; 
    for t in range(22): a=2*pi*t/22; x=2.55*s*math.copysign(abs(cos(a))**.8,cos(a)); y=2.35*s*sin(a); pr.append((x*(1-.16*(y<0)*(-y/2.35)**2),y*(1.0 if y<0 else .7)))
    V=[];rows=((.86,-.5),(1,-.12),(.97,.2),(.74,.5)); 
    for f,w in rows: V+=[(x*f,y*f+yo,z+h*w) for x,y in pr]
    F=[(j*22+i,j*22+(i+1)%22,(j+1)*22+(i+1)%22,(j+1)*22+i) for j in range(3) for i in range(22)]+[tuple(range(22))[::-1],tuple(66+i for i in range(22))]; return k.mesh(V,F,c,**kw)
spade(1.7,.75,B); H=Surf(k.parts[-1]); rim=lambda a,s=1:(2.55*s*math.copysign(abs(cos(rad(a)))**.8,cos(rad(a)))*(1-.16*abs(sin(rad(a)))**2),-2.35*s*sin(rad(a)))
k.blob((4.2,3.6,2.6),NV,e=.8,nu=14,nv=5,at=(0,.25,-1.1),studs=False)
i1=len(k.parts); spade(.75,0,B,s=.95,studs=False); tone(k,k.parts[-1],NV,lambda c,n:n.z>.5 or n.z<-.6)
for a,l in ((14,.55),(34,1.0),(54,.6),(72,.8),(90,.55),(108,.8),(126,.6),(146,1.0),(166,.55)): x,y=rim(a,.9); k.cone((x,y,.2),(x*1.04,y-.06,.3+l),.23,STAR,seg=4,smooth=False); 
for a,l in ((44,.5),(64,.45),(82,.5),(98,.5),(116,.45),(136,.5)): x,y=rim(a,.9); k.cone((x,y,-.2),(x*1.02,y,-.3-l),.2,STAR,seg=4,smooth=False)
k.group(i1,T(0,.1,-.95,rx=13))
i1=len(k.parts); spade(.85,0,BD,s=.98,studs=False); tone(k,k.parts[-1],MG,lambda c,n:n.z>.5); 
for a,l in ((20,.9),(42,.6),(62,1.05),(82,.6),(98,.6),(118,1.05),(138,.6),(160,.9)): x,y=rim(a,.92); k.cone((x,y,.25),(x*1.04,y-.1,.35+l),.25,STAR,seg=4,smooth=False)
k.group(i1,T(0,.35,-1.95,rx=30))
for a,l in ((12,.6),(28,.9),(48,.6),(66,1.15),(84,.6),(96,.6),(114,1.15),(132,.6),(152,.9),(168,.6)): x,y=rim(a,.94); k.cone((x,y,.15),(x*1.03,y-.08,-.05-l),.25,STAR,seg=4,smooth=False)
# eyes: long slits on the cheeks, lids run out into gas horns
for s in (1,-1):
    k.eye((s*1.3,-1.38,1.32),(1.6,.9),EY,INK,yaw=s*20,tilt=-s*24,pit=10,mirror=False,rim=1.3,nu=12,slit=.17)
    k.tube([(s*.28,-2.0,1.22),(s*1.1,-1.62,1.78),(s*2.1,-.85,2.3),(s*2.9,.5,2.9)],[.12,.36,.34,.05],NV,seg=5,studs=False,smooth=False)
    k.blob((.24,.3,.2),INK,e=1,nu=6,nv=3,at=(s*.4,-2.2,1.05),studs=False)
    for j,(dz,h,ay) in enumerate(((.95,3.6,.9),(.35,3.1,.75),(-.35,2.5,.6))): fire(k,(s*1.9,.75,.6+dz*.8),h,.52,[NV,MG,PK,BL],d=(s*1.0,ay,.35+dz*.75),wig=.14*(-1)**j)
k.group(n,T(0,-3.6,2.55,rx=2,rz=-5,s=1.0))
k.nostuds((0,-6,3),1.6); k.glow(EY); zdone(k,spots=([BL,PK,BD],.4,lambda c,src:src==B))
