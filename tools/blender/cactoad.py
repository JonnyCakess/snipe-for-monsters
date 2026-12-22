import sys; sys.path.insert(0,__file__.rsplit("/",1)[0])
from helpers_z6 import *
k=zsetup('S043_Cactoad',pitch=.9)
B,D,DD,L,INK,GL,NEED,FR,OB='#7fbf5a','#4d8a3c','#234d2a','#c4e08a','#12230f','#ff3fa4','#fff3cf','#e0304f','#33283f'
# wide, flat barrel-cactus toad; the whole front is a needle trap
m=lambda a,i:1+.045*cos(rad(8*a))
hb.lathe(k,[(0,.5),(3.2,.55),(4.2,1.3),(4.45,2.2),(4.1,3.1),(3.0,3.85),(1.4,4.25),(0,4.3)],B,seg=24,sy=.86,mod=m,at=(0,.6,0)); body=Surf(k.parts[-1]); O=(0,.6,2.2)
for a in [22.5+45*i for i in range(8)]:                                                                      # dark grooves
    if 200<a<340: 
        continue
    wrap(k,body,O,[pit(a,e) for e in (-20,10,35,58)],DD,r=.13,lift=.0,seg=4)
# maw: ear to ear, needles longer than the gap
M=[(-3.45,1.25),(-2.75,2.25),(-1.5,2.85),(0,2.95),(1.5,2.85),(2.75,2.25),(3.45,1.25),(2.85,1.2),(2.0,1.12),(1.0,1.02),(0,.98),(-1.0,1.02),(-2.0,1.12),(-2.85,1.2)]
decal(k,body,poly(0,0,M,sub=2),INK,lift=.09,rings=2,centre=(0,1.8)); decal(k,body,[(x*.6,1.55+(z-1.9)*.42) for x,z in M],'#8a1f4c',lift=.17,rings=2)
lp=[body.at(x,z) for x,z in poly(0,0,M[:7],sub=2)[:13]]; k.tube([p+q*.12 for p,q in lp],[.1]+[.24]*11+[.1],D,seg=6,studs=False)
lp=[body.at(x,z) for x,z in poly(0,0,M[6:]+M[:1],sub=2)[:17]]; k.tube([p+q*.12 for p,q in lp],[.1]+[.3]*15+[.1],L,seg=6,studs=False)
teeth(k,body,[(-2.65,2.25),(-1.95,2.7),(-1.2,2.88),(-.4,2.95),(.4,2.95),(1.2,2.88),(1.95,2.7),(2.65,2.25)],[1.15,1.8,1.2,2.0,1.35,1.95,1.25,1.7],NEED,r=.26,out=.42,seg=4)
teeth(k,body,[(x,1.05+.02*x*x) for x in (-2.3,-1.6,-.8,0,.8,1.6,2.3)],[.9,1.5,1.0,1.6,.95,1.45,.9],NEED,down=False,r=.25,out=.5,seg=4)
# eyes in cactus stumps at the corners, needle-fringed lids
for s in (1,-1):
    n=len(k.parts); q=1.0 if s>0 else .84
    hb.lathe(k,[(0,-1.1),(1.0,-1.0),(1.22,-.2),(1.15,.55),(.75,1.0),(0,1.15)],B,seg=14); e=Surf(k.parts[-1])
    E_=[(-.72*s,-.42),(0,-.55),(.62*s,-.3),(.85*s,.45),(.1*s,.2),(-.5*s,-.1)]; E_=E_ if s>0 else E_[::-1]
    blade(k,e,0,-.02,E_,GL,INK,s=1.0,mirror=False,slit=(.15,.66),lift=.07)
    lid=[e.at(s*x,z) for x,z in ((-.95,-.38),(-.45,.05),(.15,.4),(.8,.72),(1.1,.95))]; k.tube([p+m*.16 for p,m in lid],[.2,.34,.36,.32,.1],DD,seg=5,studs=False,smooth=False)
    for i,(p,m) in enumerate(lid): k.cone(tuple(p+m*.2),tuple(p+m*.7+Vector((s*.15,0,1.0+.12*i))),.14,NEED,seg=4)
    k.group(n,T(s*2.5,-1.7,4.3,rx=6,ry=s*10,rz=s*16,s=1.2*q))
# prickly pear pads instead of a back
def pad(at,w,h,rx,ry,rz,c,fr):
    i=len(k.parts); k.blob((w,.85,h),c,e=.95,ev=.95,nu=12,nv=6,at=(0,0,h*.46)); P=Surf(k.parts[-1])
    for a in range(20,180,46): x,z=cos(rad(a))*w*.48,h*.46+sin(rad(a))*h*.5; k.cone((x*.92,0,z*.96),(x*1.3,-.05,h*.46+(z-h*.46)*1.32),.13,NEED,seg=4)
    for x in fr: a=rad(x); p=Vector((cos(a)*w*.46,0,h*.46+sin(a)*h*.48)); d=Vector((cos(a),0,sin(a))); k.tube([p,p+d*.35,p+d*.75],[.22,.34,.2],FR,seg=6,studs=False)
    k.group(i,T(*at,rx=rx,ry=ry,rz=rz))
pad((0,1.0,3.9),3.2,3.6,-12,4,0,B,(50,)); pad((-1.9,1.9,3.5),2.6,2.9,-20,-34,-14,D,(100,)); pad((1.95,2.1,3.4),2.7,2.7,-22,36,16,D,(65,128)); pad((.9,3.0,3.2),2.3,2.3,-46,14,8,B,(90,))
pad((.7,.95,7.0),1.9,2.0,-12,28,0,L,(80,))
# crooked cactus legs, thorns for toes
for hx,hy,kx,ky,kz,fx,fy,r in ((3.3,-1.0,5.2,-1.9,2.9,5.1,-3.0,.85),(3.3,2.4,5.5,3.0,3.3,5.6,2.2,.95)):
    limb(k,[(hx,hy,2.0,r*1.1),(hx+(kx-hx)*.6,hy+(ky-hy)*.6,2.6,r*1.1),(kx,ky,kz-.4,r),(fx+.1,fy,1.3,r*.8),(fx,fy,.45,r*.9)],6,B,seg=9,mirror=True)
    k.tube([(kx-.1,ky,kz+.1),(kx+.15,ky+.1,kz+.6),(kx+.3,ky+.2,kz+1.5)],[.4,.36,.02],NEED,seg=5,studs=False,mirror=True)
    for u in (-50,-17,17,50): a=rad(-72+u); c=Vector((cos(a),sin(a),0)); f=Vector((fx,fy,.35)); k.cone(tuple(f+c*.4),tuple(f+c*1.9-Vector((0,0,.32))),.26,OB,seg=5,mirror=True)
    for z,a in ((1.4,0),(2.3,40),(1.7,-60)): k.cone((fx+cos(rad(a))*r*.6,fy+sin(rad(a))*r*.6,z),(fx+cos(rad(a))*r*1.7,fy+sin(rad(a))*r*1.7,z+.25),.12,NEED,seg=4,mirror=True)
for a,e in ((-45,28),(-20,5),(200,5),(225,28),(0,30),(180,30),(20,8),(160,8),(60,10),(120,10)): p,q=body.out(O,pit(a,e)); [k.cone(tuple(p-q*.05),tuple(p+q*.85+Vector((0,0,1)).cross(q)*t*.5+Vector((0,0,.2))),.11,NEED,seg=4) for t in (-1,1)]
k.nostuds((0,-3.2,2.0),2.6); k.glow(GL); zdone(k,spots=([L,D],.3))
