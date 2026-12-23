import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z8 import *
from helpers_z5 import rope
k=zsetup('S062_Tide_Serpent',pitch=.86); k.safe=1
B,D,DD,L,INK,GL,BONE,WA,FO='#3a5bff','#2036b8','#121c5c','#a9c4ff','#060a24','#ffe83a','#fdf6e0','#35b8ee','#f2fdff'
# sea serpent that brings its own piece of sea: neck, hump and tail break out of a churning pool
puddle(k,5.0,WA,h=.6,at=(0,.7,0),seg=20,ph=20,sx=1.16)
p,r=curve([(0,1.9,.2,1.75),(0,1.5,2.0,1.75),(0,.3,3.9,1.6),(0,.5,5.7,1.35),(0,.5,7.2,1.2),(0,-.5,8.5,1.1)],14); k.tube(p,r,B,seg=12); nk=Surf(k.parts[-1])
for z in (1.7,2.45,3.2,3.95,4.7,5.45,6.2,6.9):
    w=.98-.035*z; decal(k,nk,poly(0,z,[(-w,.3),(0,.34),(w,.3),(w*.85,-.12),(0,-.4),(-w*.85,-.12)]),L,lift=.2,bulge=.1)
def back(p,r,i): t=(p[i+1]-p[i-1]).normalized(); b=Vector((0,1,.1)); return t,(b-t*b.dot(t)).normalized()
# wave crest running down the neck: curling claws of foam
for i,l in ((3,1.3),(5,1.6),(7,1.9),(9,2.0),(11,1.8),(13,1.5)):
    t,b=back(p,r,i); a=p[i]+b*r[i]*.7
    k.tube([a-t*.1,a+b*l*.7+t*.25,a+b*l*1.25+t*.8,a+b*l*1.3+t*1.5],[.62,.5,.3,.02],D,seg=5,studs=False,smooth=False); k.tube([a+b*l*1.12+t*.62,a+b*l*1.3+t*.9,a+b*l*1.3+t*1.6],[.3,.31,.02],FO,seg=5,studs=False,smooth=False)
# armour scales on the flanks
for i in (2,4,6,8,10):
    for a in (18,): plate(k,nk,tuple(p[i]),(cos(rad(a)),.25,.1),1.5,1.35,D,down=(0,.5,-1),raise_=.5,mirror=True)
# hump and tail
h,hr=curve([(-2.0,2.6,.1,1.0),(-3.0,2.9,2.3,1.1),(-4.3,1.6,2.6,.98),(-4.5,.3,.1,.8)],8); k.tube(h,hr,B,seg=9)
for i in (2,4,6): c=h[i]; d=(c-Vector((-3.3,1.6,.2))).normalized(); k.cone(tuple(c+d*hr[i]*.7),tuple(c+d*(hr[i]+1.3)+Vector((.2,.5,0))),.4,D,seg=5,smooth=False)
q,qr=curve([(2.6,2.4,.1,.85),(4.0,2.3,1.6,.7),(4.7,1.4,3.2,.5),(4.2,.9,4.6,.34)],8); k.tube(q,qr,B,seg=8)
c=q[-1]-Vector((0,0,.15)); fan(k,c,[c+Vector(v) for v in ((-1.9,-.2,.7),(-1.2,-.1,1.9),(.1,0,2.4),(1.3,.1,1.9),(2.0,.2,.6))],WA,DD,r=.22,notch=.66)
# collars of torn water where the body breaks the surface
for x,y,R,N,l in ((0,1.6,2.05,6,1.35),(-2.0,2.6,1.2,4,.8),(-4.5,.3,1.05,4,.85),(2.6,2.4,1.1,4,.8)):
    for i in range(N):
        a=2*pi*(i+.3)/N; d=Vector((cos(a),sin(a),0)); a0=Vector((x,y,.35))+d*R; ll=l*(1 if i%2 else .65)
        k.tube([a0,a0+d*ll*.45+Vector((0,0,ll*.7)),a0+d*ll*.95+Vector((0,0,ll*.6))],[.42*ll**.5,.3*ll**.5,.02],WA if i%2 else FO,seg=5,studs=False,smooth=False)
foam(k,((2.9,-3.0,.55,.4),(3.4,-2.5,.5,.26),(-2.2,-3.2,.5,.33),(-1.7,-3.5,.45,.2),(4.6,.6,.45,.3)),FO,nu=6,nv=4)
# two flippers with hooks, braced on the water
limb(k,[(1.3,.4,3.3,.85),(2.6,-.5,3.0,.72),(3.1,-1.7,1.8,.6),(3.0,-2.5,.95,.5)],6,B,seg=9,mirror=True)
c=Vector((3.0,-2.5,1.0)); fan(k,c,[c+Vector(v) for v in ((-1.3,-1.9,-.45),(-.3,-2.5,-.45),(.9,-2.4,-.45),(1.9,-1.6,-.45))],WA,DD,r=.27,notch=.7,mirror=True)
# head: an arched whale mouth with a curtain of baleen blades
n=len(k.parts)
hb.lathe(k,[(0,-1.7),(1.5,-1.5),(2.05,-.3),(1.95,.9),(1.55,2.2),(1.05,3.2),(0,3.6)],B,seg=18,sy=.72,rot=(90,0,0),at=(0,0,.35)); hd=Surf(k.parts[-1])
k.blob((3.3,3.9,1.5),INK,e=.8,nu=14,nv=6,at=(0,-1.0,-.55),studs=False)
def arch(a): return Vector((1.92*sin(rad(a)),-.55-2.6*cos(rad(a)),-.1-.75*abs(sin(rad(a)))**2))
k.tube([arch(a) for a in range(-100,101,25)],[.16]+[.34]*7+[.16],D,seg=6,studs=False)
rows=[]
for i in range(15):
    a=-91+13*i; b=arch(a); m=Vector((sin(rad(a))*.6,-cos(rad(a)),0)).normalized(); l=(1.75,1.35,1.95)[i%3]*(.75+.35*abs(sin(rad(a)))); rows.append((b-Vector((0,0,.05)),b+Vector((0,0,-l))+m*.05,.27,m))
sharkteeth(k,rows,FO,th=.12)
for s in (1,-1): b=arch(s*28)+Vector((0,-.12,0)); k.tube([b,b+Vector((s*.25,-.45,-1.0)),b+Vector((s*.1,-.2,-2.5))],[.36,.29,.02],BONE,seg=6,studs=False)       # sabres
i=len(k.parts); hb.lathe(k,[(0,-1.0),(1.75,-.9),(1.95,.4),(1.6,1.8),(1.0,2.6),(0,2.9)],D,seg=16,sy=.36,rot=(90,0,0)); k.blob((3.0,3.6,.5),INK,e=.8,nu=12,nv=4,at=(0,-.8,.55),studs=False)
for x,y,l in ((1.7,-.9,1.1),(1.45,-1.7,.8),(.95,-2.4,1.0),(.35,-2.65,.65)): k.cone((x,y,.35),(x*1.08,y-.2,.6+l),.24,BONE,seg=5,mirror=True)
k.group(i,T(0,-.35,-1.45,rx=30))
for x,l in ((.9,1.5),(-.5,1.9),(-1.2,1.1)): drip(k,(x,-3.0-.0*x,-2.9),l,.17,WA)
E_=[(-.8,-.34),(-.1,-.46),(.65,-.12),(.95,.5),(.2,.36),(-.45,.02)]
blade(k,hd,1.0,.95,E_,GL,INK,s=.95,lift=.07,rim=1.36,slit=(.13,.6))
decal(k,hd,poly(0,1.5,[(0,.62),(.3,0),(0,-.5),(-.3,0)],0,1.38,2),INK,lift=.09); decal(k,hd,poly(0,1.5,[(0,.62),(.3,0),(0,-.5),(-.3,0)],0,1,2),GL,lift=.18,bulge=.06); decal(k,hd,oval(0,1.52,.1,.6,7),INK,lift=.3)
# brows: breaking waves with foam claws
for s in (1,-1):
    k.tube([(s*.28,-1.95,1.0),(s*.95,-1.6,1.62),(s*1.75,-.8,2.1),(s*2.4,-.2,2.0)],[.1,.34,.42,.3],D,seg=5,studs=False,smooth=False)
    for x,y,z,d in ((2.4,-.2,2.0,(.75,.1,-.5)),(2.1,-.45,2.15,(1.0,.2,.15)),(1.6,-.9,2.15,(.75,.2,.65))): k.cone((s*x,y,z),(s*(x+d[0]),y+d[1],z+d[2]),.27,FO,seg=4,smooth=False)
# twisted narwhal horns sweep up and forward
for s,l in ((1,1),(-1,.82)):
    hp,hr_=curve([(s*1.1,.5,1.6,.42),(s*1.9,1.0,2.8,.4),(s*2.3,.4,4.0*l+.2,.3),(s*2.0,-.7,5.0*l+.1,.03)],6); rope(k,hp,hr_,(BONE,L),seg=8,lobes=4,twist_=42,depth=.16,studs=False,smooth=False)
k.group(n,T(0,-.9,9.3,rx=9))
k.nostuds((0,-3,9.4),2.0); k.glow(GL); zdone(k,spots=([L,D],.25))
