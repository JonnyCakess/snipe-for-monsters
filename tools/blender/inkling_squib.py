import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z9 import *
k=zsetup('S067_Inkling_Squib',pitch=.78)
B,D,DD,L,INK,GL,BONE,LT='#8a5cff','#5530c4','#2c1670','#cdb6ff','#120a2c','#ff4a26','#efe6ff','#4ff2ff'
# vampire squid: a cloak on eight arms, the front half flung open to show the hooks in the lining
A=[-90+22.5+45*i for i in range(8)]                              # arms; the two at -67/-112 and -22/-157 are lifted
def arm(a,t):                                                    # t 0 root .. 1 tip
    c,s=cos(rad(a)),sin(rad(a)); f=max(0,-s); up=f**1.3          # front arms swing up and forward
    r=.9+3.7*t**.85+1.1*up*t; z=5.3-4.9*t**1.35*(1-up*.66)+.55*up*sin(pi*t)-(.25*sin(pi*t)); return Vector((c*r,s*r*(1+.12*up),z))
def web(a,t):                                                    # membrane sags between two arms
    i=(a+90-22.5)/45; f=i-math.floor(i); g=4*f*(1-f); p=arm(a,t*(1-.24*g)); q=Vector((p.x,p.y,0)); return p+Vector((0,0,.5*g*t))-q*.05*g*t
n=32
P=lambda t,h:[web(-90+360*i/n,t)+Vector((0,0,h)) for i in range(n)]
for h,c in ((0,B),(-.22,INK)):                                   # outer skin and dark lining: closed shells
    R_=[P(t,h) for t in (.06,.3,.55,.78)]; V=[p for r in R_ for p in r]+[Vector((0,0,5.3+h))]; m=len(V); th=Vector((0,0,-.12)); V+=[v+th for v in V]; F=[]
    for j in range(3): F+=[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for i in range(n)]
    F+=[(i,(i+1)%n,4*n) for i in range(n)]
    F=F+[tuple(x+m for x in f[::-1]) for f in F]+[(3*n+i,3*n+(i+1)%n,m+3*n+(i+1)%n,m+3*n+i) for i in range(n)]
    k.mesh(V,F,c,studs=c==B)
for a in A:
    p=[arm(a,t) for t in (.1,.3,.52,.74,.92)]; c,s=cos(rad(a)),sin(rad(a)); f=max(0,-s)**1.3; e=p[-1]
    tip=[e+Vector((c*.7,s*.7,.05+.8*f)),e+Vector((c*.9,s*.9,.65+1.3*f)),e+Vector((c*.4,s*.4,1.1+1.4*f))]
    k.tube(p+tip,[.5,.48,.42,.36,.3,.24,.15,.02],D,seg=7,studs=False)
    for t,l in ((.3,.55),(.47,.75),(.64,.85),(.8,.7)):            # paired hooks under each arm
        q=arm(a,t); w=Vector((-s,c,0)); b=Vector((c,s,0))
        for g in ((-1,1) if f>.1 else (1,)): k.cone(tuple(q+w*g*.12-Vector((0,0,.2))),tuple(q+w*g*.42+b*.1-Vector((0,0,.3+l))),.15,BONE,seg=4)
# beak in the middle of the lining, light behind it
k.blob((1.9,1.6,1.5),DD,e=.9,nu=12,nv=6,at=(0,-1.15,4.35),studs=False)
k.tube([(0,-1.5,4.95),(0,-2.5,4.8),(0,-2.95,4.2),(0,-2.75,3.55)],[.55,.5,.28,.02],INK,seg=7,studs=False,smooth=False); k.tube([(0,-1.5,3.95),(0,-2.25,3.75),(0,-2.55,4.0)],[.5,.36,.03],INK,seg=6,studs=False,smooth=False)
k.blob((1.2,.9,.8),LT,e=1,nu=8,nv=5,at=(0,-1.75,4.3),studs=False)
# mantle: head and body in one, leaning forward, tip hooked back
prof=[(0,4.7),(1.5,4.8),(2.15,5.4),(2.35,6.3),(2.2,7.3),(1.85,8.3),(1.4,9.3),(.95,10.2),(.5,11.0),(0,11.5)]
hb.lathe(k,prof,B,seg=22); bend=lambda v:Vector((v.x,v.y-.12+.05*max(0,v.z-7.5)**2,v.z-.02*max(0,v.z-7.5)**2))
for v in k.parts[-1].data.vertices: v.co=bend(v.co)
man=Surf(k.parts[-1]); O=Vector((0,-.1,6.4))
# huge cold eyes, one lid cut like torn cloth
E=[(-1.0,-.52),(-.25,-.82),(.55,-.55),(1.0,.12),(1.05,.72),(.3,.3),(-.55,-.02)]
blade(k,man,1.12,6.45,E,GL,INK,s=1.02,rim=1.28,slit=(.17,.95),sx=.1,bulge=.12)
for s in (1,-1):
    q=[man.at(s*x,z) for x,z in ((.12,5.98),(.65,6.5),(1.4,6.85),(2.05,7.4))]; k.tube([a+b*.14 for a,b in q]+[q[-1][0]+Vector((s*.75,.25,.75))],[.1,.27,.3,.25,.02],DD,seg=5,studs=False)
for x,z,r in ((0,7.35,.27),(.5,8.0,.23),(0,8.6,.23),(.42,9.2,.18)):
    p,m=man.at(x,z); lamp(k,p,m,r,LT,INK,mirror=x>0)
for a in (20,90,160): wrap(k,man,O,[(cos(rad(a+w))*.9,sin(rad(a+w)),z) for w,z in ((0,-.3),(6,.3),(-6,.9),(5,1.8),(0,2.6))],D,r=.22,lift=.1,seg=5)
# ear fins like torn bat ears
for s in (1,-1):
    c=Vector((s*1.35,.35,8.7)); fan(k,c,[c+Vector((s*x,y,z)) for x,y,z in ((1.2,.2,2.5),(2.5,.3,2.2),(3.2,.4,1.0),(2.7,.4,-.2),(1.6,.3,-.9))],D,DD,r=.24,notch=.7,th=.2)
k.nostuds((0,-2.3,6.5),1.9); k.glow(GL,LT); zdone(k,spots=([L,D],.3))
