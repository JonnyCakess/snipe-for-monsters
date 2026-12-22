import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_zone import *
k=zsetup('S006_Mossmaw',pitch=.66)
B,D,M,MD,ML,INK,GL,BONE,TG='#b47cff','#5b2f9c','#5f9e36','#33601f','#9ccf4a','#160a24','#c8ff3a','#efe6c8','#e2568f'
# upper skull: a rounded boulder; lower jaw: a deep scoop that juts out past it
def bowl(w,d,h,z0=0): k.blob((w,d,h),B,e=.7,ev=.75,nu=24,nv=7,z0=z0,at=(0,0,0))
n=len(k.parts); bowl(5.0,4.4,4.0); k.blob((4.6,4.0,.35),INK,e=.7,nu=20,nv=4,studs=False); up=Surf(k.parts[n])
k.tube([(2.42*math.copysign(abs(cos(rad(a)))**.7,cos(rad(a))),2.13*math.copysign(abs(sin(rad(a)))**.7,sin(rad(a))),-.02) for a in range(170,371,20)],[.12]+[.24]*9+[.12],D,seg=6,studs=False)
for x,y,l in ((.35,-2.12,.75),(.95,-2.08,1.1),(1.65,-1.9,.65),(2.12,-1.4,1.0),(2.3,-.75,.6)): k.cone((x,y,.05),(x*.98,y-.02,-l),.25,BONE,seg=4,mirror=True,smooth=False)
# the one eye glaring out from under the moss
k.blob((2.1,1.0,1.35),D,e=.85,nu=16,nv=7,at=(0,-1.85,.95),studs=False)
k.eye((0,-2.3,.92),(1.25,.88),GL,INK,mirror=False,slit=.16,nu=16,pit=0,rim=1.25)
# moss cap: thick mat with hanging shaggy locks, parted over the eye
k.blob((5.15,4.6,3.9),M,e=.72,ev=.75,nu=24,nv=5,z0=.42,grow=.12,at=(0,.05,.18)); cap=Surf(k.parts[-1])
for i in range(20):
    a=rad(-90+18*i+9); c,s=cos(a),sin(a); f=lambda w:math.copysign(abs(w)**.7,w); x,y=f(c)*2.38,f(s)*2.1
    fr=s<-.5; l=(.55 if abs(x)<.9 else 1.15) if fr else (1.0+.5*((i*7)%3)/2)
    k.cone((x*.93,y*.93+.05,1.6),(x*1.12+.1*(i%3-1),y*1.12+(-.12 if fr else 0),1.25-l),.46,(M,MD,M,ML)[i%4],seg=5,smooth=False,mid=(x*1.12,y*1.12,1.3-l*.35))
for x,y,l,r in ((-1.2,.2,1.3,.4),(.1,.5,1.7,.46),(1.25,.1,1.2,.4),(0,1.6,1.2,.4),(-1.3,-.9,.6,.3)): z=1.9-.18*(abs(x)+abs(y)); k.crystal((x,y,z-.2),(x*1.3,y+.35,z+l),r,MD if x else ML,seg=5)
k.group(n,T(0,.35,4.6,rx=-14))
n=len(k.parts); k.blob((5.3,4.9,3.1),B,e=.7,ev=.5,nu=24,nv=7,z1=0,at=(0,-.35,0)); k.blob((4.8,4.4,.3),INK,e=.7,nu=20,nv=4,at=(0,-.35,.0),studs=False)
k.tube([(2.58*math.copysign(abs(cos(rad(a)))**.7,cos(rad(a))),-.35+2.38*math.copysign(abs(sin(rad(a)))**.7,sin(rad(a))),0) for a in range(170,371,20)],[.12]+[.27]*9+[.12],D,seg=6,studs=False)
for x,y,l,r in ((.42,-2.7,.75,.27),(1.35,-2.55,1.75,.42),(2.15,-1.85,.9,.3),(2.45,-1.05,1.15,.3),(2.45,-.3,.7,.26)): k.cone((x,y,-.1),(x*1.03,y-.12,l),r,BONE,mid=(x*1.06,y-.28,l*.5),seg=5,mirror=True)
k.tube([(0,1.0,.25),(0,-.9,.45),(.15,-2.3,.55),(.35,-3.35,.05),(.4,-3.7,-.9)],[.85,.8,.68,.5,.05],TG,seg=9,studs=False); 
for o in k.parts[-1:]:
    for v in o.data.vertices: v.co.z=v.co.z*.75+.08
for a,l in ((-125,.7),(-100,1.0),(-78,.75),(-55,.95)): k.cone((cos(rad(a))*2.2,-.35+sin(rad(a))*1.95,-.7),(cos(rad(a))*2.4,-.35+sin(rad(a))*2.15,-.95-l),.38,M,seg=5,smooth=False)
k.group(n,T(0,.0,3.75,rx=12))
k.blob((3.6,2.4,2.4),INK,e=.8,nu=16,nv=7,at=(0,1.2,4.1),studs=False); k.blob((3.4,1.6,2.6),B,e=.8,nu=14,nv=7,at=(0,1.85,3.9))
# four stilted spider legs, knees higher than the jaw
for (sx,sy,kx,ky,fx,fy) in ((1.7,-.6,3.5,-1.3,3.4,-2.3),(1.6,1.2,3.5,1.9,3.5,2.9)):
    k.tube([(sx,sy,2.6),(kx,ky,3.35),(kx+.1,(ky+fy)/2,1.8),(fx,fy,.35)],[.7,.52,.42,.5],B,seg=8,mirror=True)
    k.cone((kx-.05,ky,3.5),(kx+.45,ky,4.5),.4,M,seg=5,mirror=True,smooth=False)
    c0=(kx+.1,(ky+fy)/2,1.95); tufts(k,[(c0[0]+cos(rad(a))*.42,c0[1]+sin(rad(a))*.42,c0[2]) for a in range(0,360,60)],c0,(.7,1.0,.55),.3,(M,MD,ML),mirror=True)
    clawfoot(k,(fx,fy-.1,.32),(1.15,1.2,.64),D,INK,l=.6,r=.18,studs=False,nu=12,nv=5)
k.glow(GL); k.nostuds((0,-2.3,5.4),1.2); zdone(k)
