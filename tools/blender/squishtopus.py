import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z8 import *
k=zsetup('S059_Squishtopus',pitch=.77)
B,D,DD,L,INK,GL,BONE,WD,WL='#ff9de2','#d1469f','#6b1f63','#ffe0f6','#210b2a','#c6ff2e','#fff3d9','#4a3b3a','#7c6557'
# octopus wedged in a lobster pot: it bulges between the bars and wears the wreck of the trap as armour
Z=4.3
k.blob((6.0,5.2,3.9),B,e=.7,ev=.7,nu=22,nv=9,at=(0,.4,Z)); body=Surf(k.parts[-1]); O=(0,.4,Z)
# mantle squeezed out through the roof, flopped over backwards
limb(k,[(-.5,.7,5.4,1.35),(-.7,.9,6.5,1.1),(-.9,1.5,7.6,1.75),(-1.1,2.8,8.0,1.7),(-1.1,4.0,7.2,1.05),(-1.0,4.5,6.2,.3)],10,B,seg=12)
mn=Surf(k.parts[-1])
for a,e in ((-60,40),(10,55),(120,25),(180,10),(-110,5),(60,10)): patch(k,mn,(-1.0,2.0,7.8),pit(a,e),oval(0,0,.9,.7,9),D,lift=.06,bulge=.05)
# bars: hoops that cut into the flesh, long slats, two of them snapped
for y in (-1.75,.45,2.6):
    P=[]
    for a in range(-20,201,20): l,n=body.out((0,y,Z-.4),(cos(rad(a)),0,sin(rad(a)))); P.append(Vector((l.x*1.0,y,l.z))+Vector((n.x,0,n.z))*.02)
    if y<0: P=P[:5],P[6:]
    for q in (P if y<0 else [P]): k.tube(q,[.24]*len(q),WD,seg=6,studs=False)
for a,y0,y1 in ((-6,-2.7,3.4),(24,-2.4,3.6),(52,-3.0,3.2),(88,-1.0,3.7),(128,-2.3,3.4),(156,-2.9,3.1),(186,-2.5,3.5)):
    p,m=body.out((0,.4,Z-.2),(cos(rad(a)),0,sin(rad(a)))); q=math.degrees(math.atan2(m.x,m.z)); c=p+m*.1
    k.box((.72,y1-y0,.34),WL,bevel=0,at=(c.x,(y0+y1)/2,c.z),rot=(0,q,1.2),studs=False); u=Vector((m.z,0,-m.x))
    for v,l in ((-.17,.7),(.17,.35)): k.cone(tuple(c+u*v+Vector((0,y0-c.y+.1,0))),tuple(c+u*v+Vector((0,y0-c.y-l,0))),.2,WL,seg=4,smooth=False)
# floor boards and torn net
k.box((5.9,5.2,.34),WL,bevel=.05,at=(0,.45,2.45),studs=False)
# face: three eyes shoved against the gaps, hooked beak bursting out
E1=[(-.85,-.3),(-.1,-.48),(.75,-.2),(1.0,.5),(.2,.42),(-.5,.1)]
blade(k,body,1.55,4.85,E1,GL,INK,s=1.0,lift=.07,rim=1.35,slit=(.14,.65))
decal(k,body,poly(0,5.62,[(-.62,0),(0,-.42),(.62,0),(0,.42)],sub=2),INK,lift=.07); decal(k,body,poly(0,5.62,[(-.42,0),(0,-.28),(.42,0),(0,.28)],sub=2),GL,lift=.15,bulge=.06); decal(k,body,oval(0,5.62,.1,.45,7),INK,lift=.25)
# folds of flesh as brows
for s in (1,-1): 
    P=[body.at(s*x,z) for x,z in ((.25,4.75),(.95,5.2),(1.75,5.6),(2.6,5.95))]; k.tube([l+n*.1 for l,n in P],[.12,.3,.34,.1],D,seg=7,studs=False)
decal(k,body,oval(0,3.75,3.0,2.2,16),DD,lift=.08,bulge=.12,rings=3); decal(k,body,oval(0,3.68,2.4,1.8,14),INK,lift=.24,bulge=.05)
for i in range(11):
    a=rad(-160+32*i+5); x,z=1.42*cos(a),3.75+1.02*sin(a); p,m=body.at(x,z); k.cone(tuple(p),tuple(p+m*.65+Vector((x*.12,0,(z-3.75)*.2))),.22,BONE,seg=5)          # hooks round the beak
k.tube([(0,-1.9,4.25),(0,-2.9,4.5),(0,-3.8,4.25),(0,-4.2,3.55),(0,-4.1,2.95)],[.72,.72,.52,.28,.02],DD,seg=8,smooth=False)
k.tube([(0,-1.9,3.1),(0,-2.8,2.55),(0,-3.5,2.4),(0,-3.85,2.75)],[.62,.52,.3,.02],DD,seg=7,studs=False,smooth=False)
k.tube([(0,-2.0,3.5),(0,-2.9,3.35),(.1,-3.5,3.3)],[.3,.25,.03],'#ff5a8a',seg=6,studs=False)
# tentacles: two up front carry clubs of razor shells, the rest crawl
def arm(P,n,c=B,sk=1):
    p,r=curve(P,n); k.tube(p,r,c,seg=8)
    for i in range(3,n-1,2 if sk else 3): t=(p[i+1]-p[i-1]).normalized(); d=Vector((0,-1,-.35)); d=(d-t*d.dot(t)).normalized(); k.tube([p[i]+d*r[i]*.75,p[i]+d*(r[i]+.14)],[r[i]*.62,r[i]*.5],L,seg=6,studs=False)
    return p,r
for s,P in ((1,[(2.0,-.8,2.6,.85),(3.6,-1.5,1.6,.8),(5.0,-1.9,2.4,.68),(5.3,-2.2,4.2,.58),(4.6,-2.6,5.5,.45),(3.9,-2.9,5.2,.3),(4.1,-3.0,4.7,.12)]),(-1,[(-2.0,-.8,2.6,.85),(-3.5,-1.7,1.3,.8),(-5.0,-2.4,1.3,.68),(-5.7,-3.3,2.2,.52),(-5.2,-4.0,3.1,.38),(-4.5,-4.1,2.8,.22),(-4.6,-4.0,2.4,.08)])):
    p,r=arm(P,14)
    for i in (8,9,10,11): 
        t=(p[i+1]-p[i-1]).normalized(); o=(p[i]-(p[11]+p[8])/2); d=Vector((s*.9,-.35,.5)) if i<10 else Vector((s*.1,-.4,1)); d=(d-t*d.dot(t)).normalized(); k.cone(tuple(p[i]+d*r[i]*.6),tuple(p[i]+d*(r[i]+.95)),.26,BONE,seg=4,smooth=False)
for P in ([(1.0,-1.4,2.4,.75),(1.6,-3.2,1.2,.62),(2.4,-4.3,.45,.45),(3.3,-4.6,.35,.3),(3.7,-4.1,.6,.1)],[(-1.0,-1.4,2.4,.75),(-1.4,-3.1,1.1,.62),(-1.0,-4.4,.45,.45),(-1.9,-5.1,.35,.3),(-2.5,-4.8,.7,.1)]): arm(P,8,sk=0)
for s in (1,-1): limb(k,[(s*2.0,1.4,2.4,.85),(s*3.7,2.3,1.6,.7),(s*4.6,3.6,.5,.5),(s*5.4,3.7,.4,.3),(s*5.7,3.0,.8,.08)],8,B,seg=8); limb(k,[(s*1.0,2.2,2.3,.8),(s*1.6,3.8,1.2,.62),(s*1.4,5.3,.45,.42),(s*2.3,5.8,.4,.1)],7,D,seg=7)
k.nostuds((0,-2,4.4),2.0); k.glow(GL); zdone(k,spots=([L,D],.3))
