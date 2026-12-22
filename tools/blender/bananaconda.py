import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z3 import *
k=zsetup('S021_Bananaconda',pitch=.72)
B,D,CR,BR,INK,GL,BONE,M,TG='#ffe14d','#d9a81f','#fff4b8','#6b4318','#231206','#c86bff','#fffbe8','#3d1238','#ff5f8f'
# ridged banana body, coiled on the ground and rearing up
A=[]
for i in range(19): a=rad(70+i*35); r=3.1-.05*i; A.append((r*cos(a),r*sin(a)+.3,.88+(0 if i<7 else .2*(i-7)),.9))
A=[(1.5,4.7,.35,.25)]+A[1:]+[(-.2,1.8,4.2,1.1),(.2,1.3,5.1,1.06),(.15,.6,5.8,1.0),(0,.1,7.1,.85),(0,-.3,8.2,.7)]
P,Q=curve(A,54); k.tube(P,Q,B,seg=6,smooth=False)
k.cone(tuple(P[2]),tuple(P[0]+(P[0]-P[2])*.7+Vector((0,.3,.8))),.42,BR,seg=6,smooth=False)
# bruises along the ridges
# peel hood: four strips torn open, pale inside
def strip(pts,w,side,n=6):
    p=[Vector(q) for q in pts]; sh=lambda v:(.55+.75*sin(pi*min(1,v*1.1)))*(1-v**3.5)+.03
    leaf(k,p,w,B,th=.3,nu=2,nv=n,side=side,cup=-.18,shape=sh)
    leaf(k,[q+Vector(off) for q,off in zip(p,[(0,-.2,.12)]*len(p))],w*.8,CR,th=.16,nu=2,nv=n,side=side,cup=-.18,shape=sh,studs=False)
for s in (1,-1):
    strip([(s*.3,.55,5.6),(s*1.7,.5,6.9),(s*2.9,.6,8.6),(s*3.3,.1,10.2),(s*3.0,-.7,11.0)],2.7,(.75*s,-.1,-.62*1))
    strip([(s*.4,-.35,5.4),(s*1.9,-.9,5.7),(s*3.1,-1.5,4.9),(s*3.5,-1.9,3.7)],1.9,(.25*s,-.75,.35))
    for t,z in ((s*3.0,11.0),): k.cone((t*.99,-.6,z-.25),(t*.86,-1.35,z+.45),.24,BR,seg=5)
    k.cone((s*3.48,-1.86,3.85),(s*3.5,-2.1,2.95),.24,BR,seg=5)
# head, level
n=len(k.parts)
hb.lathe(k,[(0,0),(1.0,.0),(1.42,.8),(1.45,1.7),(1.15,2.8),(.75,3.7),(.45,4.0),(0,4.05)],B,seg=14,sy=.62,rot=(90,0,0),at=(0,1.3,.35)); hd=k.parts[-1]; hs=Surf(hd)
k.blob((.13,.3,.34),INK,e=1,nu=6,nv=4,at=(.24,-2.52,.72),rot=(-40,30,0),studs=False,mirror=True)
i=len(k.parts); hb.lathe(k,[(0,0),(.9,.0),(1.25,.9),(1.15,1.9),(.7,3.1),(.35,3.5),(0,3.55)],B,seg=14,sy=.4,rot=(90,0,0),at=(0,.8,0),studs=False)
k.blob((1.9,3.4,.4),M,e=.75,nu=14,nv=4,at=(0,-.9,.35),studs=False)
for x,y,l in ((.3,-2.45,.5),(.62,-1.95,.85),(.85,-1.3,.5),(.95,-.7,.4)): k.cone((x,y,.38),(x*1.08,y-.12,.45+l),.17,BONE,seg=5,mirror=True)
k.tube([(0,-.4,.6),(0,-1.6,.95),(0,-2.7,.75),(0,-3.4,1.05)],[.3,.3,.24,.16],TG,seg=6,studs=False)
k.cone((0,-3.3,1.03),(.5,-4.4,1.35),.15,TG,seg=5,mirror=True)
k.group(i,T(0,.55,-.75,rx=34))
k.blob((2.1,3.0,.8),M,e=.7,nu=14,nv=5,at=(0,-.75,-.1),studs=False)
# curved fangs
for x,y,l,r in ((.72,-2.0,2.0,.3),(.98,-1.1,.7,.19),(1.05,-.5,.55,.17),(.36,-2.4,.5,.17)): k.cone((x,y,0),(x*.95,y+l*.22,-.1-l),r,BONE,mid=(x*1.06,y-l*.17,-.05-l*.55),seg=6,mirror=True)
# slanted eyes under ridge brows running into the horns
p,m=hs.out((0,-.35,.35),(.8,-.85,.42)); k.eye(tuple(p),(1.25,.74),GL,INK,yaw=30,tilt=-24,pit=16,slit=.17,rim=1.3)
k.tube([(.3,-1.95,1.08),(.75,-1.3,1.4),(1.2,-.4,1.72),(1.5,.7,2.15),(1.8,1.6,3.0)],[.05,.19,.25,.24,.03],BR,seg=5,studs=False,smooth=False,mirror=True)
k.tube([(0,1.0,.9),(0,1.9,1.5),(0,2.3,2.4),(-.12,2.2,3.0)],[.5,.36,.28,.36],BR,seg=6,studs=False,smooth=False)
k.group(n,T(0,-1.0,8.6,rx=12,s=1.2))
k.nostuds((0,-3,9),1.6); k.glow(GL); 
body=Surf(k.parts[0])
for j,(i,w,h) in enumerate(((10,1.3,.5),(13,.8,.35),(17,1.5,.45),(20,.9,.35),(24,1.2,.42),(27,.8,.4),(5,1.0,.4),(8,.7,.3),(31,1.1,.4),(35,.8,.35),(47,.9,.5))):
    p=P[i]; d=Vector((p.x,p.y-.3,0)).normalized() if i<42 else Vector((.35*(-1)**j,-1,0)); patch(k,body,p,(d.x,d.y,.55 if i<42 else .1),oval(0,0,w,h,8,p=.8),BR,lift=.07)
zdone(k)
