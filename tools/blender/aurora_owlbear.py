import sys; sys.path.insert(0,__file__.rsplit("/",1)[0])
from helpers_z7 import *
k=zsetup('S055_Aurora_Owlbear',pitch=1.06)
B,D,DD,NV,L,INK,GL,V,PK,W,CL='#7dffd8','#2fbf9f','#12665f','#101b3d','#d9fff3','#080d20','#ffd12e','#8a5cff','#ff5fc8','#f3fbff','#0d1230'
# bear body, owl face hung crooked, northern lights for wings
P,Q=curve([(0,4.2,4.0,1.7),(0,2.6,4.5,2.35),(0,.6,5.0,2.6),(0,-1.2,5.8,2.45),(0,-2.4,6.8,1.7)],9); o=k.tube(P,Q,B,seg=14); bd=Surf(o)
tone(k,o,DD,lambda c,n:n.z<-.35)
# feather mail: rows that run from violet at the neck to mint
for j,(i,m_,w,c) in enumerate(((8,5,1.5,V),(7,5,1.9,'#5f8cff'),(6,5,1.8,D),(4,4,2.1,B),(3,3,2.1,'#5f8cff'),(1,3,2.0,D))):
    for q in range(m_): a=90+(q-(m_-1)/2)*(150/max(3,m_-1)); plate(k,bd,P[i],(cos(rad(a)),.15,sin(rad(a))),w,2.0,c,raise_=.6,down=(0,1,-.35))
for z,y,n_ in ((5.6,-2.2,5),(4.6,-1.9,4),(3.7,-1.2,3)):                                               # chest ruff
    for q in range(n_): x=(q-(n_-1)/2)*.85; p,m=bd.at(x,z); k.tube([p-m*.2+Vector((0,0,.5)),p+m*.4-Vector((0,0,.6)),p+m*.25-Vector((-x*.1,0,1.6))],[.55,.48,.015],(NV,V,DD)[(q+n_)%3],seg=4,studs=False,smooth=False)
# legs
for hx,hy,hz,kx,ky,kz,fx,fy,r in ((1.9,-1.2,5.0,3.1,-1.7,3.6,3.0,-2.6,1.35),(1.6,3.4,4.0,2.8,3.5,3.0,2.8,4.0,1.45)):
    limb(k,[(hx,hy,hz,r*1.15),(kx,ky,kz,r),((kx+fx)/2,(ky+fy)/2+.2,2.0,r*.75),(fx,fy,.7,r*.78)],6,B,seg=9,mirror=True)
    for i in range(5): a=rad(72*i+18); d=Vector((cos(a),sin(a),0)); c=Vector((fx,fy+.15,0)); k.tube([c+d*.75+Vector((0,0,2.5)),c+d*1.3+Vector((0,0,1.7)),c+d*1.4+Vector((0,0,.95))],[.5,.42,.015],(DD,NV)[i%2],seg=4,studs=False,smooth=False,mirror=True)
    k.blob((2.3,2.4,1.1),NV,e=.7,nu=10,nv=4,at=(fx,fy-.3,.55),studs=False,mirror=True)
    for u in (-.8,-.27,.27,.8): k.tube([(fx+u,fy-1.1,.6)]+([(fx+u*1.3,fy-1.9,.75)] if hy<0 else [])+[(fx+u*1.5,fy-2.7,.03)],[.32,.27,.015] if hy<0 else [.34,.015],W if hy<0 else CL,seg=4,studs=False,smooth=False,mirror=True)
# aurora wings: two ruffled curtains per side, green at the root to magenta at the hem
for s in (1,-1):
    curtain(k,[(s*1.5,-.6,6.6),(s*3.4,.5,7.2),(s*5.4,2.1,7.0),(s*7.0,4.4,6.0)],lambda t:2.2+3.6*sin(pi*(.25+.6*t)),[B,D,'#4a7dff',V,PK],lean=(s*1.6,.6,0),amp=.42,waves=3,n=10,jag=.22,seed=3 if s>0 else 5)
    curtain(k,[(s*1.0,.9,6.9),(s*2.2,2.6,7.0),(s*3.1,4.6,6.0),(s*3.6,6.6,4.6)],lambda t:2.0+2.4*sin(pi*(.3+.6*t)),['#4a7dff',V,PK],lean=(s*.8,.9,0),amp=.36,waves=2.5,n=9,jag=.25,seed=8 if s>0 else 4)
    limb(k,[(s*1.4,-.7,6.2,.75),(s*3.4,.4,7.1,.5),(s*5.4,2.0,7.0,.34),(s*7.2,4.6,5.9,.03)],7,DD,seg=6,studs=False,smooth=False)
    k.tube([(s*3.3,.3,7.1),(s*3.7,-.8,7.5),(s*3.3,-1.6,6.8)],[.34,.26,.015],W,seg=5,studs=False,smooth=False)
# tail: short fan of night feathers
for i in range(5): u=i-2; k.slab([(-.45,0),(.45,0),(.62,1.6),(0,2.7),(-.62,1.6)],.24,(V,PK,D)[abs(u)],bevel=.05,at=(u*.38,5.3,4.6),rot=(-62,0,-u*20),studs=False)
# head
n=len(k.parts)
k.blob((4.5,3.6,4.1),B,e=.85,ev=.8,nu=16,nv=8,at=(0,.4,0)); hd=Surf(k.parts[-1])
for s in (1,-1):                                                                                  # facial discs: two rings of ragged feathers
    i=len(k.parts); N=11
    hb.lathe(k,[(0,-.3),(1.7,-.25),(1.5,.12),(.95,-.02),(0,-.1)],NV,seg=N,smooth=False,studs=False)
    for q in range(N):
        a=360*q/N; c,z=cos(rad(a)),sin(rad(a)); 
        if s*c<-.35 and z<.75: continue
        k.tube([(c*.95,z*.95,.0),(c*1.45,z*1.45,.3),(c*2.05,z*2.05,.1)],[.12,.3,.015],(L,V,B)[q%3] if q%3 else L,seg=4,studs=False,smooth=False)
    k.group(i,T(s*1.13,-1.28,.42,rx=90)@T(ry=s*20)); ds=Surf(k.parts[i])
    E_=[(-.85,-.32),(-.1,-.62),(.62,-.4),(1.02,.42),(.35,.4),(-.45,.12)]
    decal(k,ds,poly(s*1.1,.42,[(s*x,z) for x,z in E_][::s],tilt=s*6,s=1.12,sub=1),GL,lift=.1,bulge=.12,rings=2); decal(k,ds,oval(s*1.12,.42,.2,.82,7,tilt=s*4),INK,lift=.3)
# brows sweep into horned tufts
for s in (1,-1):
    k.tube([(s*.12,-2.15,.55),(s*.75,-2.15,1.25),(s*1.6,-1.7,1.75),(s*2.4,-.9,2.5),(s*2.8,-.2,4.0)],[.16,.36,.42,.4,.015],DD,seg=5,studs=False,smooth=False)
    k.tube([(s*1.5,-1.0,1.7),(s*2.0,-.3,2.6),(s*1.9,.3,3.7)],[.4,.34,.015],V,seg=4,studs=False,smooth=False)
for x,l in ((-.55,1.0),(0,1.6),(.55,1.0)): k.cone((x,-.9,1.7),(x*1.8,-.2,2.0+l),.34,(PK if x==0 else V),seg=4,smooth=False)
# beak over a bear's maw
k.blob((2.9,2.3,1.9),NV,e=.8,nu=12,nv=5,at=(0,-1.05,-1.15),studs=False)
k.tube([(0,-1.5,.5),(0,-2.35,.35),(0,-3.05,-.25),(0,-3.15,-1.0),(0,-2.85,-1.75)],[.5,.62,.52,.32,.015],'#ffb238',seg=6,studs=False,smooth=False)
for s in (1,-1): k.tube([(s*.3,-2.1,-.3),(s*.95,-1.95,-.42),(s*1.6,-1.35,-.75),(s*1.75,-.8,-1.25)],[.3,.36,.34,.1],D,seg=5,studs=False,smooth=False)   # lip
for x,y,l in ((.62,-2.12,.75),(1.05,-1.9,1.15),(1.42,-1.5,.7),(1.62,-1.1,.85)): k.cone((x,y,-.5-.25*(x>1.3)),(x*1.04,y-.12,-.55-l-.2*(x>1.3)),.22,W,seg=4,smooth=False,mirror=True)
i=len(k.parts); k.blob((2.9,2.6,.8),D,e=.75,nu=14,nv=5,at=(0,-1.2,-.3),studs=False); k.blob((2.2,2.0,.3),V,e=.8,nu=10,nv=4,at=(0,-1.2,.05),studs=False)
for x,y,l in ((.35,-2.4,.6),(.85,-2.2,1.1),(1.2,-1.7,.65),(1.35,-1.1,.8)): k.cone((x,y,-.1),(x*1.08,y-.12,.1+l),.21,W,seg=4,smooth=False,mirror=True)
for x,l in ((-.7,1.1),(0,1.7),(.7,1.2)): k.tube([(x,-1.5,-.4),(x,-1.75,-.9),(x*.9,-1.6,-.5-l)],[.42,.34,.015],(NV,DD)[x==0],seg=4,studs=False,smooth=False)
k.group(i,T(0,.1,-1.55,rx=24))
k.group(n,T(0,-3.9,7.9,rx=6,ry=-13,rz=0,s=1.18))
k.nostuds((0,-5.6,7.9),2.6); k.glow(GL); zdone(k,spots=([L,D],.3))
