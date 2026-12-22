import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z9 import *
k=zsetup('S071_Deepdweller',pitch=.9)
B,D,DD,L,INK,GL,BONE,LT='#ff4f6b','#b3203f','#4a1030','#ffc4c4','#1c0614','#e4ff3a','#ffd79a','#ff9a2e'
# king of the sea lice: an armoured wave that rears up, belly open like a lantern, scythes ready
p,r=curve([(0,8.0,1.5,.75),(0,6.2,1.5,1.35),(0,4.2,2.4,1.9),(0,2.7,4.4,2.3),(0,1.9,6.8,2.45),(0,.9,9.0,2.1),(0,-.5,10.6,1.5)],20)
k.tube(p,[q*.74 for q in r],INK,seg=9,studs=False); X=Vector((1,0,0))
def fr(i): t=(p[min(i+1,20)]-p[max(i-1,0)]).normalized(); return t,t.cross(X).normalized()          # tangent (tail to head), up = away from the belly
for i in range(1,20,2):                                          # ten overlapping back plates, side points swept back
    t,u=fr(i); u=u if u.dot(Vector((0,1,.6)))>0 else -u; R0=r[i]; l=1.55+.12*R0
    def fn(a,v): th=rad(-24+228*a); c,s=cos(th),sin(th); q=R0*(.98+.2*v); return p[i]+X*c*q*(1.0+.12*v)+u*s*q*.92-t*((v-.42)*l+.75*v*abs(c)**4)
    hb.sheet(k,fn,7,1,.34,(B,D)[i//2%2],edge=.7,smooth=False,studs=False)
    for j in ((1,2,4,5) if i in (7,11,15) else (2,4)):               # the grid finds no level spot on plates that lean: set these studs by hand
        q=[fn((j+a)/7,v) for a,v in ((0,.4),(1,.4),(1,.9),(0,.9))]; m=(q[1]-q[0]).cross(q[3]-q[0]).normalized(); c=sum(q,Vector())/4; m=m if m.dot(c-p[i])>0 else -m
        if 1<i: k.tube([c,c+m*.32],[.28,.265],(L if (i+j)%5==0 else (B,D)[i//2%2]),seg=8,studs=False,smooth=False)
    if 3<=i<=17: e=p[i]+u*R0*1.02-t*.55; k.crystal(e-u*.3,e+u*(1.0+.35*R0)-t*(.9),.42,DD,seg=4,neck=.42)
for i,q in ((5,.75),(7,.92),(9,1.02),(11,1.05),(13,1.02),(15,.9),(17,.72)):     # glass belly: ribs, and the light behind them
    t,u=fr(i); u=u if u.dot(Vector((0,1,.6)))>0 else -u; R0=r[i]
    for s in (1,-1): k.tube([p[i]+X*s*R0*.95-u*R0*.05,p[i]+X*s*R0*.72-u*R0*.62-t*.12,p[i]+X*s*R0*.12-u*R0*.95-t*.35],[.26,.27,.05],L,seg=5,studs=False)
for i,h in ((8,1.1),(11,1.5),(14,1.2)): t,u=fr(i); u=u if u.dot(Vector((0,1,.6)))>0 else -u; k.blob((1.5,1.0,h*1.2),LT,e=1,nu=8,nv=4,at=p[i]-u*r[i]*.56,rot=(-8,0,0),studs=False)
# head: one eye in a cracked shield
n=len(k.parts)
hb.lathe(k,[(0,-1.35),(1.2,-1.3),(1.95,-.7),(2.25,.15),(2.05,1.0),(1.4,1.65),(0,1.85)],B,seg=20,sy=.86); hd=Surf(k.parts[-1])
E=[(-1.5,.2),(-1.0,.72),(-.35,.52),(0,.28),(.35,.52),(1.0,.72),(1.5,.2),(.95,-.42),(0,-.72),(-.95,-.42)]
decal(k,hd,poly(0,.42,E,s=1.14,sub=2),INK,lift=.06,rings=3); decal(k,hd,poly(0,.42,E,s=.88,sub=2),GL,lift=.14,bulge=.16,rings=3); decal(k,hd,poly(0,.28,[(0,-.6),(.2,-.05),(0,.5),(-.2,-.05)]),INK,lift=.38)
for s in (1,-1): decal(k,hd,oval(s*.72,.4,.11,.4,6,tilt=-s*22),INK,lift=.33)              # side slits: it looks three ways at once
for a,l,w in ((90,2.3,.5),(62,2.0,.46),(118,2.0,.46),(34,1.9,.44),(146,1.9,.44),(8,1.5,.38),(172,1.5,.38)):       # crown grown out of the shield
    c,s=cos(rad(a)),sin(rad(a)); q=Vector((c*1.85,-.55,.55+s*1.1)); k.tube([q,q+Vector((c*l*.55,.0,s*l*.55)),q+Vector((c*l*.9,.75,s*l*1.05))],[w,w*.7,.02],DD,seg=4,studs=False,smooth=False)
k.tube([(-1.95,-1.0,.75),(-.95,-1.72,1.28),(0,-1.92,.98),(.95,-1.72,1.28),(1.95,-1.0,.75)],[.12,.3,.36,.3,.12],D,seg=5,studs=False,smooth=False)
# mouth: two saw-edged shears that cross in front of a lit throat
k.blob((2.7,1.6,1.9),INK,e=.9,nu=12,nv=5,at=(0,-.95,-1.35),studs=False); k.blob((1.3,.7,.9),LT,e=1,nu=8,nv=5,at=(0,-1.6,-1.45),studs=False)
S=[(1.95,.65),(2.3,-.2),(2.0,-1.3),(1.1,-2.1),(-.75,-2.5),(.0,-2.0),(-.1,-1.55),(.6,-1.65),(.5,-1.15),(1.1,-1.15),(1.0,-.6),(1.5,-.5),(1.45,.2)]
S=[(x*.9-.05,z*1.25 if z<0 else z) for x,z in S]; k.slab(S,.3,BONE,bevel=.0,at=(-.1,-2.3,-.75),rot=(6,0,-14),studs=False); k.slab([(-x,z) for x,z in S],.3,BONE,bevel=0,at=(.1,-1.9,-.65),rot=(6,0,14),studs=False)
k.blob((1.0,1.2,1.2),D,e=.8,nu=9,nv=5,at=(1.75,-1.45,-.2),studs=False,mirror=True)
for s in (1,-1):                                                    # whip feelers
    limb(k,[(s*.9,-1.35,1.35,.2),(s*1.8,-3.2,3.0,.17),(s*4.0,-4.0,3.4,.13),(s*5.6,-2.9,1.9,.1),(s*6.1,-2.2,.6,.02)],7,DD,seg=4,studs=False)
    for q in ((s*1.0,-1.5,-1.75),): limb(k,[(*q,.24),(q[0]*1.6,-2.4,-2.3,.17),(q[0]*1.5,-2.8,-3.2,.02)],3,D,seg=4,studs=False)
k.group(n,T(0,-1.75,10.9,rx=9,s=1.08))
# scythes
for s,h in ((1,0),(-1,2.0)):
    limb(k,[(s*1.7,.4,8.6,.85),(s*3.4,.5,9.7+h,.8),(s*4.6,-.4,9.4+h*1.4,.62),(s*4.9,-1.7,8.4+h*1.6,.55)],6,B,seg=8); k.crystal((s*4.3,.0,9.8+h*1.3),(s*5.1,1.0,11.2+h*1.3),.36,DD,seg=4)
    m=len(k.parts); k.slab([(-.55,.5),(.5,.75),(1.0,-.4),(1.05,-1.9),(.55,-3.4),(-.6,-4.9),(-.35,-3.6),(-.75,-3.3),(-.1,-2.7),(-.6,-2.3),(0,-1.8),(-.55,-1.4),(-.05,-.8)],.34,BONE,bevel=0,studs=False); k.tube([(.35,0,.6),(1.0,0,-.4),(1.05,0,-1.9),(.55,0,-3.4),(-.5,0,-4.85)],[.3,.32,.28,.22,.03],DD,seg=4,studs=False); k.blob((1.3,1.2,1.3),D,e=.75,nu=9,nv=5,studs=False)
    k.group(m,T(s*4.9,-1.9,8.3+h*1.6,rx=-s*(24+h*22),rz=90-s*40,s=1.3))
# six stalking legs, knees high
for i,y1,x2,y2,z2,x3,y3 in ((5,1.9,3.7,-.2,5.0,4.5,-2.1),(4,3.6,4.3,2.6,4.9,5.6,2.0),(2,5.6,3.9,6.3,4.3,4.9,7.6)):
    a=(1.0,p[i*1+2].y,p[i+2].z,.8); P=[a,((1.0+x2)/2+.2,(a[1]+y2)/2,(a[2]+z2)/2+.7,.66),(x2,y2,z2,.52),((x2+x3)/2+.35,(y2+y3)/2,z2*.5,.4),(x3,y3,.05,.05)]
    limb(k,P,6,B,seg=6,mirror=True); q,_=curve(P,6); k.crystal(q[3]-Vector((.1,0,.2)),q[3]+Vector((.55,.15,1.35)),.34,DD,seg=4,mirror=True)
    k.tube([q[4].lerp(q[5],.5),q[5],q[6]+Vector((0,-.05,-.05))],[.42,.34,.02],INK,seg=5,studs=False,mirror=True)
# tail fan
e=p[0]
for a,l in ((-50,2.6),(-18,3.2),(18,3.2),(50,2.6)): d=Vector((sin(rad(a)),cos(rad(a)),.18)); leaf(k,[e-d*.2,e+d*l*.5+Vector((0,0,.15)),e+d*l],1.3,(D,B)[abs(a)==18],side=(d.y,-d.x,0),nv=3,cup=-.15,studs=False)
for i in (5,9,13,17):
    t,u=fr(i); u=u if u.dot(Vector((0,1,.6)))>0 else -u; d=X*.8+u*.6; lamp(k,p[i]+Vector((d.x*r[i]*1.2,0,0))+u*.6*r[i]*1.1-t*.35,d,.26,GL,INK,mirror=True)
k.nostuds((0,-3.2,10.9),2.6); k.glow(GL,LT); zdone(k,spots=([L,D],.25))
