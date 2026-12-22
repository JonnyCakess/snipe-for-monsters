import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z10 import *
# hanging hawk moth; stone: near-black ore, crystals: amethyst druse that burns to citrine at the roots
k=zsetup('S076_Amethyst_Moth',pitch=.68)
B,D,DD,L,ORE,INK,GL,CIT,W='#7a5cff','#5233d6','#33208a','#c3a8ff','#2a1f4a','#0d0820','#5dff7a','#ffae2b','#efe4ff'
# body hangs upright, abdomen curls forward to a sting that touches the ground
P,Q=curve([(0,.6,8.6,1.35),(0,.8,7.0,1.75),(0,1.0,5.4,1.3),(0,1.1,3.8,1.15),(0,.6,2.2,.85),(0,-.7,1.2,.55),(0,-1.7,1.35,.35)],14); k.tube(P,Q,ORE,seg=13); body=Surf(k.parts[-1])
for i in (6,7,8,9,10,11): c=P[i]; k.tube([c+Vector((0,.0,.17)),c-Vector((0,0,.17))] if i<9 else [c-(P[i+1]-P[i-1]).normalized()*.17,c+(P[i+1]-P[i-1]).normalized()*.17],[Q[i]*1.1,Q[i]*1.14],B if i%2 else D,seg=13,smooth=False,only=('+x','-x','+y','-y'))
gem(k,P[-1]+Vector((0,.2,0)),P[-1]+Vector((0,-1.9,.75)),.42,[CIT,B,W],seg=6)
# collar of amethyst points
for r,z,l,rr,m,ph,y0 in ((1.25,8.7,1.25,.42,11,0,.3),(1.5,7.8,1.15,.42,11,16,.5)):
    for i in range(m):
        a=rad(360*i/m+ph-90); u=Vector((cos(a),sin(a)*.8,0)); b=Vector((0,y0,z))+u*r*.8; gem(k,b,b+u*l*.95+Vector((0,-.1,-.75)),rr,[D,B,L] if i%2 else [DD,D,B],cut='druse',seg=5)
# wings: ore frames set with thick panes, points grow from the outer edge
def wing(out,ribs,tips,M):
    for s in (1,-1):
        i=len(k.parts); w=[(s*x,z) for x,z in out][::s]; k.slab(w,.34,B,bevel=.0,only=('-y','+y'))
        c=(sum(x for x,_ in out)/len(out),sum(z for _,z in out)/len(out)); q=[(s*(x*.55+c[0]*.12),z*.55+c[1]*.12) for x,z in out][::s]
        k.slab(q,.46,'#a88bff',bevel=0,studs=False); q=[(x*.55,z*.55) for x,z in q]; k.slab(q,.58,CIT,bevel=0,studs=False)
        for x,z in ribs: k.tube([(0,0,0),(s*x*.5,-.12,z*.5),(s*x,0,z)],[.34,.24,.1],ORE,seg=5,studs=False,smooth=False)
        for x,z,dx,dz,r in tips: gem(k,(s*x,0,z),(s*(x+dx),-.15,z+dz),r,[D,L,W],seg=5,neck=.55)
        k.group(i,T(s*M[0],M[1],M[2],rx=M[3],rz=s*M[4]))
wing([(0,.5),(2.0,2.6),(4.6,4.3),(6.4,4.6),(6.9,3.6),(5.9,2.3),(4.6,1.6),(2.6,.2),(.2,-.7)],[(6.0,4.2),(5.7,2.8),(3.6,1.1)],[(6.3,4.3,1.7,1.0,.5),(6.6,3.6,1.6,.1,.42),(5.8,2.5,1.3,-.55,.42),(4.7,1.8,1.0,-.75,.34),(4.4,4.0,.7,1.0,.36),(2.9,3.1,.4,.9,.3)],(1.0,1.0,8.0,-6,16))
wing([(0,.4),(2.2,.2),(4.2,-.9),(4.9,-2.6),(4.1,-3.4),(3.2,-2.7),(2.3,-3.0),(1.4,-1.8),(.1,-.8)],[(4.4,-2.5),(2.4,-2.4)],[(4.7,-2.4,1.2,-.6,.42),(4.0,-3.1,.5,-1.4,.44),(2.4,-2.7,.1,-1.2,.36),(4.3,-1.2,1.1,.05,.36)],(.9,1.3,6.9,8,24))
# head: one tall eye in an ore mask, no jaw: two curtains of needles part over a lit throat
n=len(k.parts)
k.blob((2.9,2.5,3.0),B,e=.8,ev=.8,nu=18,nv=9,at=(0,0,.4)); hd=Surf(k.parts[-1])
decal(k,hd,poly(0,.1,[(-1.25,.45),(-.75,1.25),(0,1.45),(.75,1.25),(1.25,.45),(1.0,-.8),(.45,-1.35),(-.45,-1.35),(-1.0,-.8)],0,1,2),INK,lift=.07,rings=3)
decal(k,hd,poly(0,.68,[(-.78,.22),(0,-.6),(.78,.22),(.36,.36),(0,.62),(-.36,.36)],0,1.32,2),GL,lift=.16,bulge=.1,rings=3); decal(k,hd,oval(0,.64,.2,1.05,8),INK,lift=.3)
decal(k,hd,poly(0,-.72,[(-.28,.3),(.28,.3),(.42,-.5),(-.42,-.5)],0,1,2),CIT,lift=.15)
for s in (1,-1):
    for j in range(5): u=j/4; x=.2+u*1.0; p,m=hd.at(s*x,-.02-.1*u); k.cone(p+m*.05,p+m*.3+Vector((s*(.12+u*.3),-.1,-1.15-.75*u+(.35 if j%2 else 0))),.2,(L,W)[j%2],seg=4,smooth=False)
# feather antennae made of ore, combed with needles
for s in (1,-1):
    A=[Vector((s*x,y,z)) for x,y,z in ((.6,-.6,1.5),(1.3,-.9,2.7),(2.3,-1.0,3.5),(3.4,-.9,3.7))]; k.tube(A,[.2,.17,.13,.03],ORE,seg=5,studs=False,smooth=False)
    for j,(p,q) in enumerate(zip(A,A[1:])):
        for t in (.25,.75): b=p.lerp(q,t); k.cone(b,b+Vector((s*-.35,-.1,.95-.12*j)),.14,L,seg=3,smooth=False); k.cone(b,b+Vector((s*.6,-.1,-.6+.05*j)),.12,B,seg=3,smooth=False)
k.group(n,T(0,-.9,9.6,rx=10))
# hooked legs: two reach for you, two stand
for (P_,c) in (([(1.1,-.3,7.4,.42),(2.6,-1.9,7.3,.34),(2.9,-3.0,5.9,.26),(2.3,-3.9,5.0,.03)],1),([(1.1,.3,5.8,.46),(2.8,-.6,5.6,.38),(3.1,.2,2.6,.3),(3.0,-.1,.25,.24)],0)):
    limb(k,P_,6,ORE,seg=7,studs=False,mirror=True)
    if c==0:
        for u in (-.45,0,.45): k.cone((3.0+u*.3,-.1,.4),(3.0+u*2,-1.1+abs(u)*.4,.04),.2,L,seg=4,smooth=False,mirror=True)
        k.crystal((2.8,-.5,5.7),(3.3,-.2,6.9),.3,B,mirror=True)
k.nostuds((0,-3,9.6),1.4); k.glow(GL,CIT); zdone(k,spots=([L,D],.3))
