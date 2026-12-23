import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z17 import *
k=zsetup('S132_Sigil_Snake',pitch=.74)
G,GL,GD,DK,INK,EY,AU,ST,SD,BE,TH,TO='#3fd9a8','#9af0c8','#1c8f78','#0f4b48','#08191c','#ffc21a','#f0a818','#b8ad8a','#7d745a','#f2e6b0','#7a1f5c','#fff6da'
# viper wound round a broken rune pillar, striking from the top of it
stone(k,(5.0,5.0,1.1),SD,(0,.6,.55),(0,0,8),seed=3,cuts=3,cut=.35); stone(k,(3.9,3.9,.8),ST,(0,.6,1.4),(0,0,-4),seed=5,cuts=1)
n=len(k.parts); hb.lathe(k,[(0,0),(1.35,0),(1.3,3.4),(0,3.4)],ST,seg=10,smooth=False,studs=False); k.group(n,T(0,.6,1.7,rx=0)); n=len(k.parts); hb.lathe(k,[(0,0),(1.32,0),(1.27,4.0),(0,4.4)],ST,seg=10,smooth=False,mod=lambda a,i:1+(.1 if i==2 and int(a/36)%3==0 else 0),studs=False)
for v in k.parts[-1].data.vertices:
    if v.co.z>3.5: v.co.z+=.75*v.co.x
k.group(n,T(.1,.7,5.1,rx=0,ry=3,rz=14)); pl=Surf(k.parts[-2:])
for z,i,a in ((3.05,0,-90),(5.6,3,-78),(8.35,1,-120),(5.2,2,90),(8.0,4,70)): rune(k,pl,(.05,.65,z),pit(a,0),i,.62,EY,r=.1)
# body
Pc=[]; N=30; T0,T1=-20,-20+360*2.0
for i in range(N+1):
    t=i/N; a=rad(200+ (360*2.05)*t); r=1.32+.98; Pc.append((r*cos(a),.62+r*sin(a),2.75+5.4*t,(.55+.5*min(1,t*2.2))))
tail=[(-4.9,-1.5,1.9,.3),(-5.0,-.1,1.0,.42),(-4.4,1.5,.75,.5)]
P=tail+[Pc[0]]+Pc[1::2]
end=Pc[-1]
neck=[(.2,2.9,9.6,1.06),(-.55,1.7,11.0,1.02),(-.3,-.2,11.6,.98),(0,-1.7,10.9,.95)]
P=P+neck; p,r=curve(P,44); bd=k.tube(p,r,G,seg=10); B=Surf(bd)
ax=lambda i:Vector((.05,.65,p[i].z))
tone(k,bd,BE,lambda c,m:(m.z<-.55) or (c.z>9.6 and m.y<-.35 and m.z<.2 and c.y<.6))
# hexagonal sigil patches, lit marks
hx=[(.72*cos(rad(a)),.6*sin(rad(a))) for a in range(0,360,60)]
for j,i in enumerate((8,11,14,17,20,23,26,29,32)):
    d=(p[i]-ax(i)); d.z=.12*d.length; d.normalize(); patch(k,B,p[i],d,poly(0,0,hx,sub=1),DK,lift=.07,rings=1); rune(k,B,p[i],d,j,.36,EY,r=.075,lift=1.1)
for i in (35,37,39): 
    t=(p[i+1]-p[i-1]).normalized(); b=Vector((0,0,1)) if i>36 else Vector((0,1,.2)); d=(b-t*b.dot(t)).normalized(); s_=r[i]; k.crystal(p[i]+d*s_*.8,p[i]+d*(s_+1.0)-t*.6,.36,DK,seg=4,neck=.35)
# rattle of rune stones
t=(p[0]-p[1]).normalized(); q=p[0]
for i,(s_,c) in enumerate(((.72,AU),(.62,DK),(.55,AU),(.44,DK))): k.tube([q+t*(.45*i-.1),q+t*(.45*i+.12),q+t*(.45*i+.3)],[s_*.7,s_,s_*.65],c,seg=6,studs=False,smooth=False)
k.crystal(q+t*1.6,q+t*2.7,.32,EY,seg=4)
# head
n=len(k.parts)
hb.lathe(k,[(0,-1.9),(1.1,-1.8),(1.85,-1.05),(1.95,-.2),(1.5,1.0),(1.3,2.1),(.75,2.8),(0,2.95)],G,seg=16,sy=.62,rot=(90,0,0),at=(0,0,.5)); H=Surf(k.parts[-1])

for s in (1,-1): stone(k,(.72,2.5,.5),DK,(s*1.12,-1.5,1.7),(14,-s*26,s*26),seed=6+s,cuts=2,cut=.4,studs=False)
for s in (1,-1): k.eye((s*1.12,-1.75,1.02),(1.6,1.15),EY,INK,yaw=s*32,pit=14,tilt=-s*20,mirror=False,slit=.15,rim=1.3,nu=12)
stone(k,(.7,2.3,.5),DK,(0,-.5,1.66),(12,0,0),seed=4,cuts=2,studs=False)
for s in (1,-1): hook3(k,(s*.95,.1,1.15),(s*2.7,2.0,2.7),(s*.5,-.3,-.45),.36,AU,n=4,seg=5,cols=[AU,AU,INK,INK]); k.cone((s*.42,-2.75,.75),(s*.5,-3.15,1.25),.18,DK,seg=4)
# roof of the mouth and a rake of five fangs
k.blob((2.6,3.6,.8),TH,e=.75,nu=12,nv=4,at=(0,-1.0,-.32),studs=False)
for x,y,l,ry,rr in ((0,-2.75,.7,0,.24),(.6,-2.55,2.1,.22,.36),(-.6,-2.55,2.1,-.22,.36),(1.15,-1.85,1.1,.5,.27),(-1.15,-1.85,1.1,-.5,.27)): hook3(k,(x,y,-.35),(x+ry,y-.75,-.4-l),(ry*.4,-.4,0),rr,TO,n=3,seg=5)
# jaw dropped wide
m=len(k.parts); hb.lathe(k,[(0,-1.6),(1.0,-1.5),(1.6,-.8),(1.5,.3),(1.15,1.6),(.65,2.35),(0,2.5)],GD,seg=14,sy=.36,rot=(90,0,0),studs=False); k.blob((2.3,3.2,.5),TH,e=.75,nu=12,nv=4,at=(0,-.45,.42),studs=False)
for x,y,l in ((.55,-2.05,.95),(1.02,-1.45,.65),(1.25,-.7,.5)): 
    for s in (1,-1): hook3(k,(s*x,y,.35),(s*x*1.08,y-.12,.5+l),(0,-.18,0),.23,TO,n=2,seg=4)
k.tube([(0,.3,.6),(0,-1.4,1.0),(.05,-2.7,.7)],[.3,.24,.18],EY,seg=5,studs=False,smooth=False)
for s in (1,-1): k.tube([(.03,-2.6,.72),(s*.4,-3.3,.85),(s*.35,-3.9,1.4)],[.15,.12,.015],EY,seg=4,studs=False,smooth=False)
k.group(m,T(0,.45,-.75,rx=48))
for s in (1,-1): k.tube([(s*1.45,-.3,.1),(s*1.4,-.75,-.8),(s*1.25,-.7,-1.5)],[.22,.12,.22],TH,seg=4,studs=False,smooth=False)
k.group(n,T(0,-2.3,10.9,rx=4,rz=-8,s=1.22))
k.nostuds((0,-3.6,10.8),3.0); k.glow(EY); zdone(k,spots=([GL],.3))
