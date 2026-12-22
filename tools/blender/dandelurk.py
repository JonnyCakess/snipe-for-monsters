import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_zone import *
k=zsetup('S007_Dandelurk',pitch=.62)
B,W,G,GD,GL2,INK,GL,BONE='#ffe9a8','#fffbe6','#5c9a3a','#2c5a2a','#86c04a','#1a120c','#ff8a1a','#d9b45c'
# stooping stalk-body: ribbed, hollow-waisted
k.tube([(0,1.0,1.9),(0,1.15,2.9),(0,.75,4.1),(0,.1,5.2),(0,-.4,6.0)],[1.15,.95,.95,1.15,.6],G,seg=12); body=Surf(k.parts[-1])
for z,y,r in ((2.6,1.12,1.06),(3.35,1.02,1.0),(4.1,.75,1.02)): k.tube([(0,y,z-.16),(0,y-.03,z+.16)],[r+.05,r+.05],GD,seg=12,studs=False)
# skirt of hanging dead leaves = four crouched legs
for sx,sy,kx,ky,fx,fy in ((.7,.3,2.0,-.6,2.1,-1.5),(.7,1.5,2.1,2.3,2.3,3.3)):
    k.tube([(sx,sy,2.0),(kx,ky,2.6),(kx+.15,(ky+fy)/2,1.3),(fx,fy,.25)],[.6,.46,.34,.4],G,seg=8,mirror=True); k.cone((kx,ky,2.75),(kx+.35,ky+.15,3.7),.3,BONE,seg=5,mirror=True)
    for u in (-.45,0,.45): k.cone((fx+u*.4,fy-.1,.28),(fx+u*1.5,fy-1.15,.02),.21,GD,seg=5,mirror=True,mid=(fx+u*1.1,fy-.75,.32))
# the clock: a ball of seeds, hollow face in front
n=len(k.parts)
k.blob((3.5,3.3,3.5),B,e=1,nu=20,nv=12); hd=Surf(k.parts[-1])
random.seed(4); N=56
for i in range(N):
    z=1-2*(i+.5)/N; r=math.sqrt(1-z*z); a=i*2.39996; d=Vector((r*cos(a),r*sin(a),z))
    if d.y<-.62 or (d.y<-.45 and abs(d.x)<.55 and d.z<.1): continue
    p,_=hd.out((0,0,0),d); l=1.0+.28*(i%3); q=p+d*l; s=d.orthogonal().normalized(); t=d.cross(s)
    k.tube([tuple(p-d*.1),tuple(q)],[.07,.05],BONE,seg=3,studs=False)
    e=[q+(s*cos(2*pi*j/5)+t*sin(2*pi*j/5))*.56+d*.34 for j in range(5)]; V=[q-d*.12]+e+[q+d*.12]                   # tuft: five-point star cup
    m=[q+(s*cos(2*pi*(j+.5)/5)+t*sin(2*pi*(j+.5)/5))*.2+d*.02 for j in range(5)]; V+=m
    k.mesh(V,[(0,1+j,7+j) for j in range(5)]+[(0,7+j,1+(j+1)%5) for j in range(5)]+[(6,7+j,1+j) for j in range(5)]+[(6,1+(j+1)%5,7+j) for j in range(5)],W,studs=False,smooth=False)
# face mask: dark hollow with drooping glowing eyes and a mouth that splits downwards
face=[(-1.35,.75),(-.7,1.2),(0,.85),(.7,1.2),(1.35,.75),(1.3,-.1),(.85,-.65),(.62,-1.35),(0,-1.65),(-.62,-1.35),(-.85,-.65),(-1.3,-.1)]
decal(k,hd,poly(0,0,face,sub=2),INK,lift=.07,rings=3,centre=(0,-.1))
decal(k,hd,poly(-.66,.36,[(-.62,.42),(.05,.12),(.48,-.22),(.25,-.42),(-.28,-.36),(-.6,-.02)],sub=2),GL,lift=.13,bulge=.1,mirror=True)
decal(k,hd,oval(-.62,.26,.11,.42,8),INK,lift=.25,mirror=True)
decal(k,hd,oval(0,-.86,.95,1.0,12),'#6b2408',lift=.12)
for x,z,l in ((-.42,-.42,.6),(-.14,-.36,.42),(.14,-.36,.42),(.42,-.42,.6)): p,m=hd.at(x,z); k.cone(tuple(p+m*.03),tuple(p+m*.22+Vector((-.1*x,0,-l))),.15,W,seg=4)
for x,z,l in ((.5,-1.05,.42),(.24,-1.42,.5),(0,-1.52,.34)): p,m=hd.at(x,z); k.cone(tuple(p+m*.03),tuple(p+m*.2+Vector((-.25*x,0,l))),.14,W,seg=4,mirror=x>0)
# long feelers, sepals under the chin
k.tube([(.5,-.6,1.5),(.95,-1.0,2.9),(1.7,-1.9,3.4),(2.2,-2.7,3.0)],[.16,.12,.09,.05],GD,seg=5,studs=False,mirror=True); k.crystal((2.15,-2.6,3.05),(2.4,-3.1,2.55),.2,GL,seg=4,mirror=True)
k.group(n,T(0,-1.45,7.35,rx=-4,s=1.2))
for a in range(0,360,45): c,s=cos(rad(a)),sin(rad(a)); k.cone((c*.45,-.55+s*.45,5.7),(c*1.55,-.6+s*1.5,5.35+.25*(a%90>0)),.36,(GD,B)[a//45%2],seg=5,smooth=False)
# mantis arms: dandelion-leaf scythes with real teeth along the edge
k.tube([(.85,.1,5.0),(2.1,.35,5.4),(2.9,-.5,4.4)],[.5,.38,.34],G,seg=8,mirror=True)
bl=[(-.25,0),(.3,0),(.42,.6),(1.0,.55),(.5,1.2),(1.1,1.35),(.52,1.95),(1.0,2.25),(.42,2.7),(.7,3.1),(.1,3.9),(-.3,2.6),(-.42,1.2)]
k.slab(bl,.3,GL2,bevel=.08,at=(2.9,-.45,4.6),rot=(20,170,65),mirror=True)
k.nostuds((0,-3.2,7.3),1.9)
k.glow(GL,W,gain=1.3); zdone(k)
