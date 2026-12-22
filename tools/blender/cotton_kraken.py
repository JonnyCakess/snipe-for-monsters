import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z5 import *
k=zsetup('S039_Cotton_Kraken',pitch=.93)
B,D,DD,L,INK,GL,W,CR='#ff1f6b','#b80d4c','#5c0a34','#ff86b4','#22040f','#3df2ff','#fff2e0','#ffd1e2'
O=Vector((0,0,6.6))
# mantle: a storm of spun sugar, whorled, tip blown back
A=24; prof=[(0,4.7),(1.6,4.75),(2.7,5.3),(3.2,6.4),(3.25,7.5),(2.8,8.7),(2.1,9.8),(1.35,10.8),(.75,11.8),(.35,12.9),(.0,13.9)]
bend=lambda v:Vector((v.x+.05*max(0,v.z-8)**1.7,v.y+.085*max(0,v.z-7)**1.75,v.z-.035*max(0,v.z-9)**2))
hb.lathe(k,prof,B,seg=A,mod=lambda a,i:1+.075*sin(rad(4*a+48*i)),at=(0,.3,0)); 
for v in k.parts[-1].data.vertices: v.co=bend(v.co)
man=Surf(k.parts[-1])
for s0,c in ((0,L),(90,D),(180,L),(270,D)):                       # strands winding up into the point
    Q=[]
    for j in range(11):
        z=5.6+.6*j; a=s0+30-j*30; rr=next((p[0]+(q[0]-p[0])*(z-p[1])/(q[1]-p[1]) for p,q in zip(prof,prof[1:]) if p[1]<=z<=q[1]),.1)*1.03
        Q.append(bend(Vector((rr*cos(rad(a)),rr*sin(rad(a))+.3,z))))
    k.tube(Q,[.05,.2,.28,.3,.3,.3,.28,.24,.2,.15,.04],c,seg=6,studs=False)
# face in the shadow under the cloud
k.blob((4.7,3.6,3.7),DD,e=.75,ev=.75,nu=22,nv=9,at=(0,-.95,5.3),studs=False); fc=Surf(k.parts[-1])
E1=[(-1.75,.85),(-.9,.5),(0,.18),(.9,.5),(1.75,.85),(1.5,-.1),(.85,-.72),(0,-.95),(-.85,-.72),(-1.5,-.1)]
decal(k,fc,poly(0,5.85,E1,s=1.12,sub=2),INK,lift=.06,rings=3); decal(k,fc,poly(0,5.83,E1,s=.92,sub=2),GL,lift=.14,bulge=.16,rings=3); decal(k,fc,oval(0,5.5,.27,1.2,8),INK,lift=.38)
for s in (1,-1):                                                    # cloud rolls low over the eye
    k.tube([(s*.05,-2.95,6.45),(s*1.0,-2.95,7.0),(s*2.1,-2.4,7.5),(s*3.1,-1.2,7.5),(s*3.4,.3,7.0)],[.42,.62,.75,.7,.3],B,seg=8,studs=False)
    k.tube([(s*2.0,-2.6,7.5),(s*2.8,-2.5,8.2),(s*3.3,-2.0,9.2)],[.5,.34,.02],B,seg=6,studs=False)
# maw: three hooked mandibles close like a grab
k.blob((2.3,1.2,1.9),INK,e=.9,nu=14,nv=7,at=(0,-2.35,3.75),studs=False)
for a in (30,150,270):
    c,s=cos(rad(a)),sin(rad(a)); q=(1.25,1.0); k.tube([(c*1.15,-2.2,3.75+s*.95),(c*1.45,-3.0,3.75+s*1.2),(c*1.15,-3.8,3.75+s*.95),(c*.3,-4.35,3.75+s*.2)],[.44,.36,.24,.02],W,seg=6,studs=False,smooth=False)
    for u in (-32,32): cc,ss=cos(rad(a+u)),sin(rad(a+u)); k.cone((cc*1.05,-2.6,3.75+ss*.85),(cc*.45,-3.2,3.75+ss*.35),.17,W,seg=4)
for a,z,q in ((20,5.7,1),(160,5.7,1),(55,5.4,.9),(95,5.6,1.1),(130,5.3,.9),(75,9.6,.7),(200,8.6,.7),(-20,8.4,.7)):    # loose wisps
    c,s=cos(rad(a)),sin(rad(a)); r=3.0 if z<8 else 2.6; p=bend(Vector((c*r,s*r+.3,z))); k.tube([p,p+Vector((c*.8,s*.8,-.15))*q,p+Vector((c*1.3,s*1.3,.5))*q,p+Vector((c*.95,s*.95,1.1))*q],[.42*q,.36*q,.22*q,.02],L,seg=5,studs=False)
# fins like torn wings
for s in (1,-1):
    root=[Vector((s*2.3,.9,8.9)),Vector((s*2.8,.9,7.9)),Vector((s*2.9,.8,6.8))]; tips=[Vector((s*4.9,2.2,11.2)),Vector((s*6.1,2.4,9.4)),Vector((s*5.7,2.2,7.4)),Vector((s*4.5,1.8,6.0))]
    c=root[1]
    for a,b in zip(tips,tips[1:]):
        m=c.lerp((a+b)/2,.72); nn=Vector((0,.13,0)); V=[c,c.lerp(a,.95),m,c.lerp(b,.95)]; V=[v-nn for v in V]+[v+nn for v in V]; k.mesh(V,[(0,1,2,3),(7,6,5,4)]+[(i,i+4,(i+1)%4+4,(i+1)%4) for i in range(4)],D,smooth=False,only=('-y','+y'))
    for t in tips: k.tube([c,c.lerp(t,.55)+Vector((0,-.1,.15)),t],[.34,.22,.02],L,seg=5,studs=False)
# walking arms
def arm(P,n=9,seg=8,suck=0,**kw):
    p,r=curve(P,n); k.tube(p,r,B,seg=seg,**kw); return p,r
for a,q in ((-42,1.05),(-138,1.05),(10,1.08),(170,1.08),(62,1.05),(118,1.05)):
    c,s=cos(rad(a)),sin(rad(a)); t=Vector((-s,c,0))*(1 if q==1 or a<90 else -1); f=lambda d,z,u=0:(c*d*q+t.x*u,s*d*q*.95+t.y*u+.2,z)
    arm([f(1.2,4.6)+(1.0,),f(2.9,4.3)+(.85,),f(3.9,2.6)+(.68,),f(4.3,.95)+(.52,),f(5.3,.36,.2)+(.36,),f(6.1,.55,.9)+(.2,),f(5.7,1.25,1.4)+(.03,)],n=8,seg=7)
# two raised arms skewer paper cones: drill lances
for s,H in ((1,0),(-1,1.0)):
    p,r=arm([(s*1.8,-.4,4.9,1.0),(s*3.8,-1.2,4.4,.82),(s*5.2,-2.0,5.4,.66),(s*5.4,-2.6,7.0+H*.5,.5),(s*4.9,-3.3,8.0+H,.42)],n=9,seg=7)
    for j in range(2,9): t=(p[j+1]-p[j-1]).normalized(); d=(Vector((0,-1,0))-t*t.dot(Vector((0,-1,0)))).normalized(); m=p[j]+d*r[j]*.93; k.tube([m-d*.1,m+d*.14],[r[j]*.42,r[j]*.36],CR,seg=7,studs=False)
    n=len(k.parts); rope(k,[Vector((0,0,.75*j-.6)) for j in range(7)],[1.25,1.08,.88,.68,.47,.26,.02],(W,'#19b8cf'),seg=12,lobes=6,twist_=17,depth=0,smooth=False,only=('+x','-x','+y','-y'))
    mallow(k,1.4,.42,D,at=(0,0,-.6),seg=12,studs=False)
    k.group(n,T(s*4.8,-3.5,8.4+H,rx=58,ry=-s*14))
k.nostuds((0,-3.4,5.5),1.9); k.glow(GL); zdone(k,spots=([L,'#ff5a94'],.4))
