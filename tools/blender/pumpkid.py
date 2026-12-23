import sys; sys.path.insert(0,__file__.rsplit("/",1)[0])
from helpers_z12 import *
k=zsetup('S090_Pumpkid',pitch=.76)
O,OD,OL,ST,VN,VD,INK,GL,FIRE,RD='#ff8c1a','#c9560c','#ffb04a','#7a6a34','#4f7a2c','#2f4c22','#1c0f0a','#ffe83a','#ffd21f','#ffd9a0'
ribs=lambda n,d,seg:(lambda a,i:1-d*(round(a/360*seg)%(seg//n)==0))
# a goat grown out of the pumpkin patch: ribbed gourd body, ribs run head to tail
gourd(k,[(.5,-3.3),(1.7,-3.15),(2.6,-2.3),(3.0,-.8),(2.95,.9),(2.4,2.3),(1.5,3.0),(.5,3.1)],O,OD,lobes=9,rot=(97,0,0),sx=.98); k.group(0,T(0,1.6,5.3)); bd=k.parts[-1]; B=Surf(bd); C=(0,1.6,5.3)
# flank burst open: fire inside
for s in (1,-1):
    for q,c,l in ((1.3,INK,.05),(1.0,FIRE,.12)): patch(k,B,C,(s*1,.12,-.05),[(x*q*s,y*q) for x,y in ((-1.3,.5),(-.7,.25),(-.45,.85),(0,.3),(.5,.95),(.75,.3),(1.4,.55),(1.0,-.15),(.55,-.75),(.2,-.25),(-.3,-.95),(-.6,-.3),(-1.1,-.5))][::s],c,lift=l,rings=2)
# head: long gourd wedge with a hanging carved jaw
n=len(k.parts)
gourd(k,[(.3,-1.9),(1.25,-1.65),(1.85,-.6),(1.8,.5),(1.4,1.6),(1.15,2.5),(1.02,3.0),(.6,3.3)],O,OD,lobes=6,d=.09,w=7,sy=.9,rot=(106,0,0)); hd=k.parts[-1]; H=Surf(hd); hd.data.polygons[len(hd.data.polygons)-1].material_index=0
f=Vector((0,-sin(rad(74)),-cos(rad(74)))); up=Vector((0,-cos(rad(74)),sin(rad(74))))
at=lambda x,l,h:Vector((x,0,0))+f*l+up*h
jaw=len(k.parts)
hb.lathe(k,[(.2,-.6),(.95,-.4),(1.05,.8),(.9,2.0),(.7,2.75),(.2,2.95)],OD,seg=16,mod=ribs(8,.08,16),sy=.42,rot=(106,0,0),studs=False); k.group(jaw,T(0,.1,-1.2,rx=36))
k.blob((1.7,2.6,1.3),INK,e=.8,nu=8,nv=4,at=at(0,1.2,-1.35),rot=(16+16,0,0),studs=False)
for x,l,L in ((1.0,.5,.7),(1.02,1.15,1.0),(.98,1.8,.7),(.92,2.5,1.15),(.6,3.15,.8)):
    for s in (1,-1): a=at(s*x,l,-.55); b=a+Vector((s*.05,-.1,-L)); u=f*.34; k.mesh([a-u,a+u,b,a+Vector((-s*.32,0,.1))],[(0,1,2),(1,3,2),(3,0,2),(1,0,3)],RD,studs=False,smooth=False)
for x,y,z,L in ((.85,-.75,-2.0,.8),(.8,-1.35,-2.55,.75),(.5,-1.8,-3.1,1.1)): k.cone((x,y,z),(x*1.1,y-.45,z+L),.24,RD,seg=4,mirror=True,smooth=False)
i=len(k.parts); flame(k,(0,0,0),3.3,.8,[GL,GL,FIRE,O],seg=6); k.group(i,T(0,-.5,-1.55,rx=112))      # tongue of fire
# eyes carved, brow = the horn roots
for s in (1,-1):
    d=Vector((s*.6,-.92,.42)); p,nr=H.out((0,0,0),d); u=Vector((0,0,1)).cross(nr).normalized(); w=nr.cross(u); e=[(-.95,-.42),(-.2,-.62),(.5,-.45),(.95,-.05),(1.12,.48),(.35,.25),(-.35,.02)]
    e=[(s*x,y) for x,y in e][::s]; patch(k,H,(0,0,0),d,poly(0,0,e,s=1.32,sub=2),INK,lift=.1,rings=2); patch(k,H,(0,0,0),d,e,GL,lift=.2,bulge=.08); patch(k,H,(0,0,0),d,oval(s*.12,-.1,.2,.78,7),INK,lift=.34)
    k.tube([p+u*s*x+w*y+nr*h for x,y,h in ((-1.35,-.4,.1),(-.45,.3,.3),(.4,.66,.3),(1.4,.95,.05))],[.12,.3,.32,.1],ST,seg=5,studs=False,smooth=False)
    patch(k,H,at(s*.42,2.6,0),(s*.15,-1,.28),[(-.08,-.2),(.1,-.2),(.14,.14),(-.04,.24)],INK,lift=.05)
# horns: ridged stem wood, one whole curl, one snapped
for s,P in ((1,[(.55,-.35,1.45,.72),(1.6,.3,2.5,.66),(3.0,.9,2.7,.56),(4.1,.4,1.8,.44),(4.2,-.9,1.1,.3),(3.7,-1.9,1.5,.02)]),(-1,[(-.55,-.35,1.45,.72),(-1.6,.3,2.5,.66),(-2.9,.9,2.8,.56),(-3.7,.7,2.4,.5)])):
    p,r=curve(P,13 if s>0 else 8); r=[q*(1.12 if i%2 else .9) for i,q in enumerate(r)]; r[-1]=.02 if s>0 else r[-1]; k.tube(p,r,ST,seg=7,studs=False,smooth=False)
for a in range(4): k.cone((-3.65+.2*cos(a*1.6),.7,2.4+.25*sin(a*1.6)),(-4.4+.2*cos(a*2),.5-.1*a,2.2+.35*sin(a*1.6)),.2,RD,seg=4,smooth=False)
# torn leaf ears, root beard
for s in (1,-1): leaf(k,[(s*1.4,.1,.7),(s*2.5,-.2,.6),(s*3.3,-.6,-.5)],1.7,VN,side=(.1,.7,1),cup=.12,shape=lambda v:(1,.9,1.0,.55,.75,.05)[int(v*5+.01)])
for x,l in ((-.35,1.5),(0,2.2),(.35,1.7)): k.tube([(x,-1.7,-3.3),(x*1.5,-1.9,-3.5-l*.4),(x*1.2+.15,-1.5,-3.5-l*.8)],[.2,.14,.01],VD,seg=5,studs=False,smooth=False)
k.tube([(1.0,-.9,-1.9),(2.1,-1.5,-2.3),(2.5,-2.4,-1.5),(2.0,-3.2,-.6)],[.3,.27,.18,.01],INK,seg=5,studs=False,smooth=False,mirror=True)
k.group(n,T(0,-3.0,7.2,rx=2,ry=5,s=1.06))
# neck: twisted vines
Q=curve([(0,-.6,5.8),(0,-2.0,6.5),(0,-3.1,6.9)],6); k.tube(Q,[1.3]*7,VD,seg=8,studs=False,smooth=False)
for a in (0,120,240): k.tube(twist(Q,1.2,.5,a),[.34]*7,VN,seg=5,studs=False,smooth=False)
# legs: two vines wound round each other, cloven thorn hooves. Near front one stamps
for s,y,kz,P in ((1,1,0,[(1.5,-.4,4.6,.75),(2.5,-1.3,4.3,.7),(3.0,-3.6,4.0,.52),(3.0,-3.9,2.3,.5)]),(-1,1,0,[(-1.6,-.2,4.4,.8),(-2.5,-.7,3.2,.62),(-2.5,-.1,1.7,.5),(-2.6,-.5,.7,.55)]),(1,0,0,[(1.6,3.2,4.7,.95),(2.6,2.9,3.6,.75),(2.6,4.2,2.2,.48),(2.6,3.7,.7,.55)]),(-1,0,0,[(-1.6,3.2,4.7,.95),(-2.6,2.7,3.6,.75),(-2.6,4.0,2.2,.48),(-2.6,3.5,.7,.55)])):
    p,r=curve(P,8); k.tube(p,r,VN,seg=8,smooth=False); k.tube(twist(p,[q*.95 for q in r],1.3,40),[.16]+[.24]*7+[.18],VD,seg=4,studs=False,smooth=False)
    h=p[-1]
    for u in (.36,-.36): k.tube([h+Vector((u*.8,.1,.35)),h+Vector((u*1.1,-.05,-.2)),h+Vector((u*1.5,-.35,-.7)),h+Vector((u*1.9,-1.2,-.68))],[.4,.46,.42,.02],INK,seg=5,studs=False,smooth=False)
    j=p[4 if s>0 and y else 5]; k.cone(tuple(j),tuple(j+Vector((s*.5,1.3,.35))),.26,INK,seg=4,smooth=False)
# snapped stem for a tail, curling tendrils, leaves on the back
k.tube([(0,4.3,5.7),(0,5.2,6.2),(.2,5.7,7.3),(.7,5.9,8.2)],[.75,.5,.42,.5],ST,seg=6,studs=False,smooth=False)
for s in (1,-1): k.tube([Vector((s*(.8+.5*sin(rad(t))*(1-t/800)),4.6+t/500,7.6+t/420+.5*cos(rad(t))*(1-t/800))) for t in range(0,541,60)],[.16]*9+[.02],VN,seg=4,studs=False,smooth=False)
k.tube([(0,4.7,6.0),(.5,4.5,6.8),(.8,4.6,8.1)],[.15]*3,VN,seg=4,studs=False,smooth=False); k.tube([(0,4.7,6.0),(-.5,4.5,6.8),(-.8,4.6,8.1)],[.15]*3,VN,seg=4,studs=False,smooth=False)
for a,l in ((60,2.1),(140,1.8),(100,2.3)): p,m=B.out(C,(cos(rad(a)),.2+a/300,sin(rad(a)))); leaf(k,[p,p+m*.9+Vector((0,.7,0)),p+m*.8+Vector((cos(rad(a))*l*.6,l,-.1))],1.7,VN if a!=100 else VD,studs=False,shape=lambda v:(1,.9,1.0,.55,.75,.05)[int(v*5+.01)])
k.nostuds((0,-5.0,6.8),2.4); k.glow(GL,FIRE); zdone(k,spots=([OL,OD],.3))
