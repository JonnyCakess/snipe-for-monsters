import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_zone import *
k=zsetup('S014_Morelbeast',pitch=.72)
PIT='#14686c'; B,D,DD,L,INK,GL,BONE,N='#4fd1c5','#1f8a86','#0f4a50','#a4f2e2','#062024','#ff4b3a','#f4ecd2','#0b3036'
# charging boar body: huge shoulders, falling back
k.blob((3.4,5.4,3.3),B,e=.7,ev=.65,nu=16,nv=7,at=(0,1.7,3.4)); k.blob((4.3,3.2,4.0),B,e=.7,ev=.65,nu=18,nv=8,at=(0,-.1,3.8)); body=Surf(k.parts[:])
for y in (1.9,2.75,3.6): wrap(k,body,(0,y,3.3),[(cos(rad(a)),.0,sin(rad(a))) for a in (-10,15,40,65)],DD,r=.2,lift=.1,mirror=True)
# head, level: the skull is a morel, swept back like a horned helm
n=len(k.parts); SW=lambda p:Vector((p.x,p.y+.16*max(0,p.z)**1.55,p.z))
hb.lathe(k,[(0,-.9),(1.5,-.8),(2.05,-.1),(2.15,.8),(1.95,1.8),(1.6,2.9),(1.15,3.9),(.6,4.75),(0,5.1)],PIT,seg=20)
for v in k.parts[-1].data.vertices: v.co=SW(v.co)
sk=Surf(k.parts[-1]); 
M=9
def ray(a,z):                                                   # surface point of the swept cone at height z, angle a
    c=Vector((0,.16*max(0,z)**1.55,z)); d=Vector((cos(rad(a)),sin(rad(a)),0)); l,m,_,_=sk.t.ray_cast(c+d*9,-d); return l,(m if m.dot(d)>0 else -m)
def edge(a,z,b,y,r=.17):
    (p,m),(q,o)=ray(a,z),ray(b,y); p=p+m*.12; q=q+o*.12; e=(q-p).normalized()*.06; k.tube([p-e,q+e],[r,r],B,seg=4,studs=False,smooth=False)
S=360/M; zz=[-.25,.45,1.15,1.85,2.5,3.15,3.7,4.2,4.72]                 # honeycomb: vertical ridges in every other row, zigzags between
for r in range(0,7,2):
    o=(0 if r%4==0 else S/2)-90
    for i in range(M):
        a=o+S*(i+.5); rr=.18-.012*r
        edge(a,zz[r],a,zz[r+1],rr)
        if r+2<9: edge(a,zz[r+1],a+S/2,zz[r+2],rr); edge(a,zz[r+1],a-S/2,zz[r+2],rr)
# three eyes burn in the front pits
SL=[(-1,-.12),(-.72,-.62),(0,-.95),(.7,-.75),(1,.1),(1,.95),(.45,.62),(-.3,.25)]          # slanted: outer corner up
SY=[(0,-1),(.6,-.55),(.95,.1),(.6,.65),(0,1),(-.6,.65),(-.95,.1),(-.6,-.55)]
def pit(a,z,w,h,t,sd):
    o=SY if t==0 else [(x*sd,y) for x,y in SL][::sd]; n=8
    p,m=ray(a,z); u=Vector((0,0,1)).cross(m).normalized(); v=m.cross(u)
    for s,c,l in ((1.12,INK,.05),(.8,GL,.12)): V=[p+m*(l+.05)]+[p+u*(x*w*s)+v*(y*h*s)+m*l for x,y in o]; k.mesh(V+[p-m*.3],[(0,1+i,1+(i+1)%n) for i in range(n)]+[(n+1,1+(i+1)%n,1+i) for i in range(n)],c,studs=False)
    k.blob((.13,.12,h*1.35),INK,e=1,nu=6,nv=4,at=p+m*.17,rot=(0,t,math.degrees(math.atan2(m.x,-m.y))),studs=False)
pit(-90,2.82,.4,.5,0,1); pit(-90-S/2,1.5,.62,.5,12,-1); pit(-90+S/2,1.5,.62,.5,-12,1)
# short crushing snout, mouth hanging open, four tusks
k.blob((2.2,2.0,1.35),B,e=.65,nu=18,nv=8,at=(0,-2.1,-.05),rot=(8,0,0)); k.blob((1.75,.5,1.05),D,e=.8,nu=14,nv=5,at=(0,-3.05,.1),rot=(-6,0,0),studs=False)
for z,w in ((.52,1.0),(.7,.8)): k.tube([(-w,-2.05-(z-.5),z),(0,-2.3-(z-.5),z+.13),(w,-2.05-(z-.5),z)],[.05,.15,.05],D,seg=5,studs=False)
k.blob((.3,.3,.72),INK,e=1,nu=8,nv=5,at=(.46,-3.22,.16),rot=(0,42,0),studs=False,mirror=True)
k.blob((1.8,1.8,1.0),INK,e=.7,nu=14,nv=6,at=(0,-1.75,-.85),studs=False)
i=len(k.parts); k.blob((2.0,2.2,.75),D,e=.6,nu=16,nv=6,at=(0,-1.75,0),studs=False)
for x,y,l in ((.35,-2.7,.5),(.8,-1.9,.45)): k.cone((x,y,.25),(x*1.05,y-.05,.3+l),.19,BONE,seg=5,mirror=True)
k.tube([(.78,-2.45,.1),(1.35,-3.0,.45),(1.6,-3.1,1.35),(1.3,-2.95,2.2)],[.33,.33,.25,.02],BONE,seg=7,studs=False,mirror=True); k.group(i,T(0,.0,-1.35,rx=13))
k.tube([(1.0,-1.7,-.2),(2.0,-2.1,-.15),(2.7,-2.2,.8),(2.55,-2.2,1.9)],[.4,.4,.3,.02],BONE,seg=7,studs=False,mirror=True)
for x,y,l in ((.3,-2.95,.42),(.72,-2.75,.6),(.95,-2.2,.45)): k.cone((x,y,-.5),(x,y-.06,-.55-l),.19,BONE,seg=5,mirror=True)
# torn ears
leaf(k,[(1.8,.1,.7),(2.7,.2,1.3),(3.6,.5,1.2)],1.1,D,side=(0,.5,.85),nv=4,cup=.2,mirror=True,studs=False)
k.group(n,T(0,-2.35,4.35,rx=8))
# shaggy ruff
c0=(0,-.6,4.2); 
for r,z,l in ((2.2,3.4,1.2),): 
    for a in range(-75,256,30): c,s=cos(rad(a)),sin(rad(a)); k.cone((c*1.75,-1.35+s*.3,3.9+s*1.9),(c*2.75,-.7+s*.2,3.7+s*2.7),.55,DD if a%60 else D,seg=5,smooth=False)
# morel sprouts along the spine
for x,y,z,s in ((0,1.7,5.0,1),(.75,2.7,4.75,.75),(-.65,3.2,4.65,.85)):
    k.tube([(x,y,z-.3),(x,y+.1*s,z+.5*s)],[.35*s,.3*s],L,seg=7,studs=False); k.tube([(x,y+.1*s,z+.4*s),(x,y+.15*s,z+.75*s),(x,y+.35*s,z+1.5*s),(x,y+.65*s,z+2.1*s)],[.35*s,.62*s,.45*s,.04],D,seg=6,studs=False,smooth=False)
# legs
k.tube([(1.5,-.4,3.6),(2.15,-.7,2.3),(2.0,-.7,.8)],[1.2,.85,.7],B,seg=9,mirror=True)
k.tube([(.8,3.2,4.0),(1.35,3.2,3.3),(1.85,3.0,2.0),(1.7,3.4,1.2),(1.7,3.15,.5)],[.6,1.15,.8,.52,.55],B,seg=9,mirror=True)
for x,y in ((2.0,-.8),(1.7,3.05)):
    k.tube([(x,y,1.05),(x,y,.7)],[.74,.86],DD,seg=9,studs=False,mirror=True)
    for u in (-.42,.42): k.tube([(x+u*.7,y,.8),(x+u,y-.25,.35),(x+u*1.1,y-.7,0)],[.5,.52,.28],INK,seg=6,studs=False,smooth=False,mirror=True)
k.tube([(0,4.2,3.9),(0,5.0,3.9),(0,5.6,3.2)],[.35,.22,.2],B,seg=6,studs=False); k.crystal((0,5.45,3.4),(0,6.3,2.2),.42,DD)
k.nostuds((0,-5,4.4),1.5); k.glow(GL); zdone(k)
