import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_b import *
k=Kit('S112_Blossom Empress',pitch=.66,stud_seg=6)
H,HD,LP,BARK,INK,EYE,BONE='#ff4f9a','#b01860','#ffc4dc','#3d1a2c','#16040e','#ffe93a','#fff0dc'
# hanging skirt of torn petals (two layers)
def skirt(a,r0,z0,r1,z1,w,col,nu=4,nv=5,**kw):
    def f(u,v):
        ww=w*(.55+.75*sin(pi*(.08+.72*v)))*(1-.9*v**4); tip=0
        r=r0+(r1-r0)*v**.75; z=z0+(z1-z0)*v**1.7+.75*v**6; e=(u-.5)*ww; c=.35*(1-(2*u-1)**2)*sin(pi*v)
        r+=c-tip; x,y,_=pol(r,a); return (x-e*sin(rad(a)),y+e*cos(rad(a))+.2,z+tip*.6)
    sheet(k,f,nu,nv,.3,col,edge=.35,only=('+x','-x','+y','-y','+z'),**kw)
for i in range(8): skirt(-90+45*i,.7+.22*(i%2),4.3+.12*(i%2),4.5-.35*(i%2),1.0+.5*(i%2),2.3,H)
for i in range(8): skirt(-67.5+45*i,.45,3.85,3.7,.55,1.9,HD,nu=2,nv=4,studs=False)
lathe(k,[(.9,4.1),(1.9,3.0),(1.5,1.9),(.2,1.5)],INK,seg=12,at=(0,.2,0),studs=False)
# thorned root tentacles
for i,(a,l) in enumerate(((-120,1),(-60,1),(-10,.95),(190,.95),(40,1.05),(140,1.05),(90,1.2))):
    P=[pol(.8,a,2.3),pol(1.7,a+6,1.25),pol(2.9,a-5,.45),pol(3.9*l,a+4,.35),pol(4.5*l,a+10,1.0),pol(4.2*l,a+14,1.65)]
    k.tube(P,[.6,.52,.42,.32,.2,.02],BARK,seg=6,studs=False)
    for j in(2,3): p=Vector(P[j]); cone(k,tuple(p+Vector((0,0,.15))),tuple(p+Vector((.12,0,.85))),.18,HD,seg=4)
# wasp-waisted torso with pale belly plates, thorn spine
k.tube([(0,.2,3.7),(0,.25,4.6),(0,.45,5.6),(0,.35,6.5),(0,-.1,7.2)],[1.35,.95,1.15,1.05,.8],H,seg=14)
for z,w,y in((4.45,1.25,-.75),(5.0,1.35,-.72),(5.55,1.25,-.68)): k.blob((w,.7,.62),LP,e=.8,nu=10,nv=4,at=(0,y+.15,z),rot=(-8,0,0),studs=False)
for y,z in((1.45,5.0),(1.6,5.8),(1.4,6.6)): cone(k,(0,y-.5,z),(0,y+.65,z+.55),.3,BARK)
# head: an open blossom that is all mouth, the eye lurking in its throat
n=len(k.parts); HC=Vector((0,-.9,7.2))
for i in range(5):
    a=54+72*i
    def f(u,v,a=a,i=i):
        r=1.0+(2.5 if i in(0,1) else 1.2 if i==3 else 2.3)*v; w=2.5*(.6+.5*sin(pi*(.1+.75*v)))*(1-.93*v**3.2)*(1+.09*sin(v*22)); e=(u-.5)*w; r+=.25*v**4
        y=-.75*v+1.5*v**2.4-.45*(2*u-1)**2*sin(pi*v*.8); return (r*cos(rad(a))-e*sin(rad(a)),y,r*sin(rad(a))+e*cos(rad(a)))
    sheet(k,f,4,6,.34,H if i%2 else '#ff74b1',edge=.35,only=('-y','+y','+z'))
lathe(k,[(1.2,.75),(1.5,.35),(1.5,-.15),(1.2,-.3),(1.12,-.1)],HD,seg=16,loop=True,rot=(90,0,0),studs=False)
k.blob((2.6,.9,2.6),INK,e=1,nu=16,nv=6,at=(0,.05,0),studs=False)
k.blob((1.5,.8,1.05),EYE,e=1,nu=16,nv=8,at=(0,-.28,-.05),studs=False)
k.blob((.95,.5,.8),'#ff8a1e',e=1,nu=12,nv=4,at=(0,-.5,-.05),studs=False)
k.blob((.2,.3,.85),INK,e=1,nu=8,nv=4,at=(0,-.66,-.05),studs=False)
for s in(1,-1): k.box((1.25,.75,.5),HD,bevel=.12,at=(s*.6,-.5,.62),rot=(0,-26*s,0),studs=False)
for i in range(16):
    a=-90+22.5*i; l=.95 if i%2 else .62
    if 40<(a%360)<140: continue
    cone(k,pol2 if 0 else (1.28*cos(rad(a)),-.15,1.28*sin(rad(a))),((1.28-l*.75)*cos(rad(a)),-.95-.25*(i%2),(1.28-l*.75)*sin(rad(a))),.24,BONE,seg=5,mid=((1.2)*cos(rad(a)),-.65,(1.2)*sin(rad(a))))
for a in(52,75,105,128): cone(k,(1.35*cos(rad(a)),-.2,1.35*sin(rad(a))),(1.0*cos(rad(a)),-1.15,1.0*sin(rad(a))-.1),.18,BONE,seg=5)
M=Matrix.Rotation(rad(-8),3,'X') if 0 else None
warp(k,lambda v: v+HC,n)
t=tree(k); q=lambda a,r:(r*cos(rad(a)),HC.z+r*sin(rad(a)))
glow(k,[L for a,l in((54,3.2),(126,3.2),(198,3.0),(342,3.0)) for L in ([q(a,1.75),q(a,l)],[q(a,2.0),q(a+13,2.55)],[q(a,2.0),q(a-13,2.55)])],HD,r=.09,step=.6,seg=4,t=t)
# crown: thorn-branch antlers with cherry blossoms
def flower(p,s,rz=0):
    o=[]
    for i in range(5):
        for d,r in((-22,.85),(0,1.05),(22,.85),(36,.35)): o.append((s*r*sin(rad(72*i+d)),s*r*cos(rad(72*i+d))))
    k.slab(o,.2,LP,bevel=0,at=p,rot=(-10,0,rz),studs=False); k.blob((s*.6,.42,s*.6),'#e01f6d',e=1,nu=8,nv=4,at=(p[0],p[1]-.08,p[2]),studs=False)
for s in(1,-1):
    k.tube([(s*.5,-.1,8.8),(s*1.1,0,9.7),(s*1.0,.1,10.2),(s*1.6,.1,10.9)],[.34,.27,.2,.02],BARK,seg=7,studs=False)
    k.tube([(s*1.08,0,9.7),(s*2.0,.05,10.1),(s*2.8,.1,10.7)],[.22,.18,.02],BARK,seg=6,studs=False)
    k.tube([(s*2.0,.05,10.1),(s*2.9,.0,9.95),(s*3.5,0,10.3)],[.16,.12,.02],BARK,seg=5,studs=False)
    flower((s*2.0,-.25,10.15),.62,8*s); flower((s*1.05,-.25,10.6),.5); 
flower((0,-.35,10.15),.72); k.tube([(0,-.1,8.7),(0,0,10.1),(.05,.05,11.1)],[.35,.24,.02],BARK,seg=7,studs=False)
# vine arms ending in snapping trap-jaws
for s in(1,-1):
    P=[(s*.8,.3,6.1),(s*2.2,.7,6.6),(s*3.8,.4,6.0),(s*4.7,-.6,5.1),(s*5.0,-1.5,5.3)]
    k.tube(P,[.5,.42,.36,.34,.42],BARK,seg=8,studs=False)
    for p in P[1:4]: cone(k,(p[0],p[1],p[2]+.2),(p[0]+s*.25,p[1]+.1,p[2]+1.0),.2,HD,seg=4)
    c=Vector((s*5.0,-1.4,5.3))
    for up in(1,-1):
        def f(u,v,up=up):
            w=1.75*sin(pi*(.16+.68*v)); e=(u-.5)*w; return tuple(c+Vector((e,-2.0*v,up*(.12+.95*sin(pi*v*.62)*(1-.55*(2*u-1)**2)+.02))))
        sheet(k,f,4,5,.3,H if up>0 else HD,only=('+z',) if up>0 else ('-y',))
        for t,v in((.12,.45),(.05,.8),(.38,.98),(.65,.98),(.95,.8),(.9,.45)):
            p=Vector(f(t,v)); q=Vector((p.x+(c.x-p.x)*.15,p.y-.12,p.z-up*.75)); cone(k,tuple(p),tuple(q),.13,BONE,seg=4)
    k.blob((1.1,1.2,.5),INK,e=1,nu=10,nv=4,at=(c.x,c.y-.55,c.z+.1),studs=False)
k.nostuds(HC+Vector((0,-.4,0)),1.4)
done(k)
