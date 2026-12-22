import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z5 import *
k=zsetup('S033_Gumdrop_Gob',pitch=.73)
B,D,DD,W,INK,GL,ICE='#ff6fb5','#c22a7c','#7a1450','#ffe9f4','#2a0618','#a8ff2e','#f4fbff'
# a string of gumdrops that walks like a scorpion: the last ones curl over its back with a hook
G=[(0,0),(.9,0),(1,.1),(.98,.32),(.88,.6),(.66,.84),(.36,.97),(0,1)]
def drop(r,h,col,M,seg=18,**kw): i=len(k.parts); hb.lathe(k,[(r*a,h*b) for a,b in G],col,seg=seg,**kw); k.group(i,M); return k.parts[-1]
# body
drop(1.95,3.1,D,T(0,1.35,1.45,rx=-6)); drop(1.6,2.5,B,T(0,4.0,1.6,rx=-14),seg=14)
for (y,z,rx,r,h,c) in ((5.6,2.0,-62,1.3,2.0,D),(6.85,2.9,-28,1.08,1.75,B),(7.55,4.5,6,.92,1.55,D),(7.35,5.95,38,.78,1.4,B)): drop(r,h,c,T(0,y,z,rx=rx),seg=12)
k.tube([(0,6.45,6.95),(0,5.6,7.75),(0,4.5,7.8),(0,3.6,6.9)],[.62,.62,.34,.02],INK,seg=7,studs=False)
# head
n=len(k.parts); o=drop(2.5,4.7,B,T(),seg=24); hd=Surf(o); O=(0,0,1.9)
def edge(a):
    d=abs((a+90+180)%360-180)                                    # 0 = front
    if d<8: return 19                                            # the drip between the eyes becomes a frown
    if d<75: return 27+24*(d-8)/50
    return 34-(30 if int(a/15)%3==0 else 6)
glaze(k,hd,O,edge,DD,n=24,rings=4,lift=.2)
E1=[(-1.35,.62),(-.65,.2),(0,-.02),(.65,.2),(1.35,.62),(1.2,-.1),(.7,-.62),(0,-.8),(-.7,-.62),(-1.2,-.1)]
decal(k,hd,poly(0,3.02,E1,s=1.14,sub=2),INK,lift=.06,rings=3); decal(k,hd,poly(0,3.0,E1,s=.88,sub=2),GL,lift=.13,bulge=.12,rings=3); decal(k,hd,oval(0,2.62,.24,.86,8),INK,lift=.34)
# maw: a cross-shaped rip, rock sugar for teeth
C=1.25; S=[]
for i in range(8): a=rad(45+45*i); r=(1.95 if i%2==0 else .62); S.append((r*cos(a)*1.12,C+r*sin(a)*.86))
decal(k,hd,poly(0,0,S,sub=3),INK,lift=.07,rings=3,centre=(0,C)); L=[]
for x,z in poly(0,0,S+S[:1],sub=2)[:17]: p,m=hd.at(x*1.05,C+(z-C)*1.05); L.append(p+m*.05)
k.tube(L,[.15]*len(L),DD,seg=5,studs=False)
for i in range(8):
    a,b=S[i],S[(i+1)%8]
    for t,l in ((.3,.34),(.66,.62)) if i%2==0 else ((.34,.62),(.7,.34)):
        x,z=a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t; nx,nz=b[1]-a[1],a[0]-b[0]; q=math.hypot(nx,nz); nx/=-q; nz/=-q
        p,m=hd.at(x,z); k.crystal(tuple(p-m*.05),(p.x+nx*l,p.y+m.y*.3,p.z+nz*l),.17,ICE,seg=4)
# feelers: candy canes with a lit drop
for s in (1,-1):
    cane(k,[(s*.5,-.2,4.4),(s*1.0,-.4,5.6),(s*1.9,-1.2,6.3+.4*(s>0)),(s*2.6,-2.1,5.8+.6*(s>0))],[.2,.17,.14,.11],(W,D),n=8,seg=6)
    k.crystal((s*2.55,-2.0,5.95+.6*(s>0)),(s*2.75,-2.4,4.9+.6*(s>0)),.28,GL,seg=5)
k.group(n,T(0,-1.9,1.35,rx=7))
# four liquorice legs with sharp knees
for x,y,kx,ky,fx,fy in ((1.75,-1.4,3.5,-2.2,4.1,-3.4),(1.5,2.9,3.5,3.6,4.3,4.6)):
    k.tube([(x*.8,y,2.3),(kx*.72,(y+ky)/2,3.6),(kx,ky,3.9),(kx+.35,(ky+fy)/2,2.2),(fx,fy,.75)],[.7,.62,.66,.5,.42],D,seg=9,mirror=True)
    k.cone((kx,ky,4.0),(kx+.45,ky+.35,5.1),.36,INK,seg=5,mirror=True)
    for u in (-.55,0,.55): k.cone((fx,fy,.9),(fx+.35+u*(.4 if fy<0 else .5),fy-1.0+abs(u)*.5,0),.26,INK,mid=(fx+.2+u*.7,fy-.5,.85),seg=5,mirror=True)
k.nostuds((0,-4.2,2.6),1.75); k.nostuds((0,-4,4.6),1.3); k.glow(GL); zdone(k,spots=([W,'#ffc4e2'],.42))
