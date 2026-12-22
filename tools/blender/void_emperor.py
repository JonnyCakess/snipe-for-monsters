import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_b import *
k=Kit('S144_Void Emperor',pitch=.76,stud_seg=6)
W,WS,V,V2,PK,INK,CY,ST='#ffffff','#b9a6e6','#34125f','#6d28bd','#ff4fd0','#0a0316','#9ff6ff','#fff0ff'
FB=('-y','+y')
# nebula cape: huge, ragged, billowing behind
def cape(w0,w1,z0,y0,yb,Ls,fold,x0=0):
    n=len(Ls)-1
    def f(u,v):
        i=u*n; a=int(min(i,n-1)); L=Ls[a]+(Ls[a+1]-Ls[a])*(i-a); c=2*u-1
        return (x0+c*(w0+(w1-w0)*v**.8)/2, y0+yb*v**1.5+fold*sin(u*pi*5)*(.25+.75*v)-.9*c*c*(1-.3*v), z0-L*v+.5*c*c*(1-v))
    return f
sheet(k,cape(4.4,8.0,9.5,1.5,1.5,[6.2,4.9,7.6,6.0,8.4,6.6,9.1,6.4,8.2,5.8,7.7,5.0,6.4],.28),12,4,.26,V,only=FB)
sheet(k,cape(3.6,5.9,9.2,1.05,1.35,[5.0,6.6,5.2,7.4,5.6,7.0,5.0,6.8,4.9],.22),8,3,.2,PK,only=('-y',))
# body dissolving into a galaxy tail
k.tube([(0,.1,7.6),(0,.1,6.4),(0,.2,5.2),(0,.5,3.8),(.1,.9,2.4),(.5,.9,1.2),(1.2,.35,.45),(1.9,-.4,.6),(1.9,-.9,1.2)],[1.05,.82,1.2,1.12,.85,.56,.34,.18,.02],V2,seg=12)
def rib(a,l,w,col,ph,z=5.9,**kw):
    def f(u,v):
        ww=w*(1-v)**.7*(1+.15*sin(v*13+ph)); an=a+22*sin(v*3.4+ph)*v; r=1.0+.75*sin(pi*min(1,v*.75))+.1*sin(v*9); x,y,_=pol(r,an); e=(u-.5)*ww
        return (x-e*sin(rad(an)),y+e*cos(rad(an))+.1+.8*v*v,z-l*v)
    sheet(k,f,2,5,.18,col,**kw)
for i,(a,l,c) in enumerate(((-90,4.3,W),(-140,4.9,PK),(-40,5.0,V),(0,4.0,W),(180,4.2,W),(-65,3.0,V),(-115,3.2,V2))): rib(a,l,1.35,c,i*1.7,only=('-y','+x','-x'))
# waist plates
for z,r in((6.75,1.12),(6.15,1.0)): lathe(k,[(r*.9,z-.3),(r*1.05,z-.12),(r*1.12,z+.2),(r*.9,z+.3)],W,seg=12,loop=False,at=(0,.1,0),studs=False,smooth=False)
# ribcage torn open round a captive black hole
k.blob((3.5,2.2,2.7),W,e=.5,ev=.55,nu=16,nv=7,taper=1.25,at=(0,.35,8.45))
CZ=8.05
k.blob((2.5,1.0,2.3),INK,e=.9,nu=16,nv=6,at=(0,-.62,CZ),studs=False)
def ring(r0,r1,h,col,at,rot,seg=20,**kw): lathe(k,[(r0,0),((r0+r1)/2,h),(r1,0),((r0+r1)/2,-h)],col,seg=seg,loop=True,at=at,rot=rot,studs=False,**kw)
ring(.5,1.08,.1,PK,(0,-1.3,CZ),(62,16,0),16); ring(.55,.76,.18,ST,(0,-1.31,CZ),(62,16,0),12)
k.blob((.98,.98,.98),INK,e=1,nu=10,nv=6,at=(0,-1.3,CZ),studs=False)
for z,l,dz in((8.95,.6,-.15),(8.1,.5,.0),(7.25,.6,.2)): k.tube([(1.6,-.3,z),(1.5,-1.2,z+.02),(1.35-l,-1.85,z+dz)],[.36,.27,.02],W,seg=6,studs=False,mirror=True)
# crescent pauldrons
k.blob((2.3,2.4,1.5),W,e=.55,nu=14,nv=6,at=(2.45,.15,9.35),rot=(0,14,0),mirror=True)
k.blob((2.35,2.45,.6),V2,e=.55,nu=16,nv=4,at=(2.42,.15,8.85),rot=(0,14,0),studs=False,mirror=True)
k.tube([(2.5,.2,9.8),(3.5,.25,10.4),(4.05,.2,11.4),(3.85,.05,12.4),(3.3,-.1,13.0)],[.62,.55,.42,.24,.02],W,seg=7,studs=False,mirror=True)
k.tube([(3.0,.5,9.8),(4.1,.7,9.95),(4.6,.7,10.6)],[.42,.3,.02],V2,seg=6,studs=False,mirror=True)
# four arms. big pair:
k.tube([(2.7,.1,9.0),(3.45,.1,7.9),(3.7,-.5,7.0),(3.75,-1.3,6.5)],[.55,.42,.36,.36],V,seg=8,studs=False,mirror=True)
k.blob((1.35,1.5,1.9),W,e=.45,nu=12,nv=6,taper=1.3,at=(3.62,-.45,7.15),rot=(-32,0,0),mirror=True)
cone(k,(3.95,.0,7.6),(4.6,.8,8.7),.3,W,mirror=True)
k.blob((1.15,1.1,.7),V2,e=.6,nu=12,nv=5,at=(3.75,-1.55,6.3),studs=False,mirror=True)
for dx,l in((-.45,.85),(-.13,1.1),(.2,1.1),(.5,.85)): # left hand reaches down and forward
    cone(k,(3.75+dx,-1.9,6.25),(3.75+dx*1.7,-2.75,6.2-1.75*l),.2,W,mid=(3.75+dx*1.6,-2.75,6.1-.35*l))
for a in(20,80,140,200,260,320): # right hand cradles a dying star
    c=(-3.75,-2.0,7.35); x,y,_=pol(.62,a); cone(k,(c[0]+x*.6,c[1]+y*.6+.2,6.4),(c[0]+x*.75,c[1]+y*.75,8.35),.17,W,mid=(c[0]+x*1.5,c[1]+y*1.5,7.1),seg=5)
k.blob((.85,.85,.85),PK,e=1,nu=10,nv=6,at=(-3.75,-2.0,7.4),studs=False)
for a in range(0,360,90): cone(k,(-3.75,-2.0,7.4),(-3.75+.82*cos(rad(a+30)),-2.25,7.4+.82*sin(rad(a+30))),.22,ST,seg=4)
# the mask: one star-pupilled eye, and a face that unzips down the middle
n=len(k.parts)
k.blob((2.5,2.1,2.5),W,e=.62,ev=.7,nu=16,nv=8,taper=1.12,at=(0,.1,.35))
k.blob((1.6,1.2,2.1),INK,e=.8,nu=12,nv=6,at=(0,-.2,-.95),studs=False)
k.slab([(-.5,.1),(.5,.1),(.55,-.8),(0,-1.7),(-.55,-.8)],.2,PK,bevel=0,at=(0,-.78,0),studs=False)
JR=[(.06,.15),(.62,-.12),(.0,-.38),(.6,-.62),(.03,-.9),(.52,-1.12),(.08,-1.4),(.2,-2.05),(.85,-1.55),(1.25,-.7),(1.2,.15)]
JL=[(-.06,.15),(-.1,.02),(-.62,-.38),(.04,-.64),(-.56,-.88),(.0,-1.14),(-.4,-1.4),(-.2,-2.05),(-.85,-1.55),(-1.25,-.7),(-1.2,.15)]
for J,s in((JR,1),(JL,-1)): k.slab(J,.42,W,bevel=.05,at=(s*.1,-1.02,0),rot=(5,s*-5,s*9),studs=False)
k.blob((2.4,.6,1.7),INK,e=.9,nu=18,nv=6,at=(0,-.88,.78),studs=False)
k.blob((2.05,.55,1.38),PK,e=1,nu=16,nv=6,at=(0,-1.06,.76),studs=False)
k.blob((1.5,.42,1.1),CY,e=1,nu=14,nv=4,at=(0,-1.25,.76),studs=False)
k.slab(star(4,.56,.15),.2,INK,bevel=0,at=(0,-1.46,.76),studs=False)
k.slab([(0,.98),(.6,1.28),(1.22,1.62),(1.42,.3),(1.9,1.4),(2.35,3.4),(1.5,2.25),(.7,1.95),(0,2.3)],.6,V2,bevel=.07,at=(0,-1.2,0),studs=False,mirror=True)
# star crown standing in a shattered halo
for i,(a,l,w) in enumerate(((0,3.9,.62),(25,2.5,.42),(-25,2.5,.42),(50,3.3,.55),(-50,3.3,.55),(76,2.2,.42),(-76,2.2,.42),(102,2.8,.48),(-102,2.8,.48))):
    o=[(0,.6),(w,1.35),(.0,l),(-w,1.35)]; k.slab(o,.34,W,bevel=0,at=(0,.2+.035*i,.9),rot=(0,a,0),studs=False)
    k.slab([(0,1.0),(w*.42,1.4),(0,l*.8),(-w*.42,1.4)],.44,PK,bevel=0,at=(0,.2+.035*i,.9),rot=(0,a,0),studs=False)
warp(k,lambda v: v*1.1+Vector((0,-1.0,11.05)),n)
k.tube([(0,.1,9.4),(0,-.6,10.7)],[.7,.65],V,seg=8,studs=False)
# a stolen planet's ring round the waist
for a,b,h,c in((2.25,2.6,.07,ST),(2.75,3.4,.1,PK)): lathe(k,[(a,0),((a+b)/2,h),(b,0),((a+b)/2,-h)],c,seg=20,a0=-208,a1=28,loop=True,at=(0,.3,5.2),rot=(16,13,0),studs=False)
# starfield, cracks, and a spiral galaxy on the back
t=tree(k)
def sp(a0,cx,cz,R,turn): return [(cx+R*(j/13)**.8*cos(rad(a0+turn*j/13)),cz+R*(j/13)**.8*sin(rad(a0+turn*j/13))) for j in range(1,14)]
glow(k,[sp(0,0,5.6,2.5,330),sp(180,0,5.6,2.5,330)],PK,r=.13,side='+y',t=t,step=9,maxjump=2,seg=5)
l,_=hit(t,'+y',0,5.6); k.blob((1.0,.35,1.0),CY,e=1,nu=10,nv=4,at=l,studs=False)
def stars(L,side):
    for x,z,s in L:
        l,nr=hit(t,side,x,z)
        if l: k.slab(star(4,s,s*.3),.16,ST,bevel=0,at=l+nr*.03,rot=(0,x*40,0),studs=False)
stars([(1.9,8.4,.4),(-2.1,8.0,.3),(2.8,3.6,.4),(-1.0,2.3,.32)],'+y')
stars([(3.0,4.3,.4),(-3.1,3.7,.42),(2.9,6.0,.28),(-3.0,5.9,.28)],'-y')
glow(k,[[(1.5,8.9),(1.75,9.6),(2.3,9.2),(2.8,9.7)],[(-1.4,9.0),(-2.0,9.5),(-2.4,9.1),(-3.0,9.5)],[(3.4,7.7),(3.75,7.2),(3.45,6.8)],[(-3.4,7.7),(-3.75,7.2),(-3.45,6.8)]],V2,r=.075,t=t,seg=4,step=.5)
warp(k,lambda v: Vector((v.x*.94,v.y,v.z)))
k.nostuds((0,-2.1,11.8),1.6); k.nostuds((0,-1.2,CZ),1.4)
done(k,flat=.6,views=((-28,8),(0,4),(152,12)))
