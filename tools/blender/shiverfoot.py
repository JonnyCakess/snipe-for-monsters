import sys; sys.path.insert(0,__file__.rsplit("/",1)[0])
from helpers_z7 import *
k=zsetup('S052_Shiverfoot',pitch=.78)
B,D,DD,L,INK,GL,ICE,W,FR='#5aa9e6','#2f73b8','#1c3f77','#a7d8f7','#081426','#ff8c1a','#d3f1ff','#ffffff','#171a33'
# all stomp: a one-eyed mat of frozen fur slung between two colossal feet
C=(0,.6,4.1); k.blob((5.8,5.0,3.9),B,e=.8,ev=.75,nu=20,nv=9,at=C); bd=Surf(k.parts[-1])
for s in (1,-1):
    limb(k,[(s*1.8,.8,4.1,1.5),(s*3.7,.7,4.0,1.35),(s*4.0,.5,2.4,1.15),(s*3.9,.4,1.2,1.3)],7,B,seg=11)
    for i in range(9):                                                                    # shaggy leg warmers
        a=rad(360*i/9+10); c=Vector((s*4.0,.5,0)); d=Vector((cos(a),sin(a),0)); l=1.5+.5*(i%2); k.tube([c+d*1.0+Vector((0,0,3.2)),c+d*1.5+Vector((0,0,3.2-l*.5)),c+d*1.65+Vector((0,0,3.1-l))],[.46,.38,.015],(D,B,L)[i%3],seg=4,studs=False,smooth=False)
    n=len(k.parts); k.blob((3.5,5.2,1.9),D,e=.7,ev=.7,nu=16,nv=7,at=(0,-.6,.95))
    for j,(x,y,r,l) in enumerate(((-1.35,-2.7,.62,1.5),(-.5,-3.15,.7,1.8),(.45,-3.1,.68,1.6),(1.3,-2.6,.58,1.35))):   # black toes, ice nails
        k.blob((r*1.75,r*2.6,r*1.8),FR if (j+s)%3 else DD,e=.8,nu=9,nv=5,at=(x,y,.62),studs=False); k.tube([(x,y-.75,.85),(x*1.1,y-1.45,1.0),(x*1.18,y-1.0-l,.04)],[.36,.34,.015],ICE,seg=5,studs=False,smooth=False)
    k.crystal((0,1.6,.8),(0,3.4,.35),.5,ICE,seg=5,neck=.4)                               # spur
    crust(k,1.35,.5,W,(0,-.9,1.85),rot=(7,0,0),seed=5+s,seg=11,studs=True)
    k.group(n,T(s*4.1,-.2,0,rz=s*13,s=1.12))
# face
E_=[(-1.65,.35),(-1.0,-.3),(0,-.62),(1.0,-.3),(1.65,.35),(.8,.3),(0,.02),(-.8,.3)]
E_=[(-1.5,.55),(-1.15,-.1),(-.5,-.48),(0,-.56),(.5,-.48),(1.15,-.1),(1.5,.55),(.75,.4),(0,.18),(-.75,.4)]
blade(k,bd,0,4.75,E_,GL,INK,s=1.12,rim=1.22,mirror=False,slit=(.2,.72),bulge=.1,sub=2)
# ear-to-ear clenched ice slabs
m=lambda x:3.25+.0*x-.075*x*x
decal(k,bd,[(x,m(x)+.62-.0*abs(x)) for x in (-2.5,-1.9,-1.2,-.4,.4,1.2,1.9,2.5)]+[(x,m(x)-.72) for x in (2.45,1.8,1.1,.35,-.35,-1.1,-1.8,-2.45)],INK,lift=.06,rings=3,centre=(0,3.2))
for up in (1,0):
    xs=[-2.3,-1.72,-1.02,-.38,.32,.98,1.6,2.22] if up else [-2.05,-1.4,-.72,-.02,.62,1.3,1.95]
    for i,x in enumerate(xs):
        p,q=bd.at(x,m(x)); y=math.degrees(math.atan2(q.x,-q.y)); w=.33 if i%3 else .27; h=(.62,.8,.5,.72)[i%4]
        o=[(-w,.62),(w,.62),(w*.9,.62-h),(w*.2,.4-h),(-w*.95,.7-h)] if up else [(-w,-.72),(w,-.72),(w*.95,-.72+h),(-w*.1,-.5+h),(-w*.9,-.82+h)]
        k.slab(o if up else o,.34,(ICE,W)[i%2] if up else (W,'#9fd4ee')[i%2],bevel=.06,at=(p.x+q.x*.12,p.y+q.y*.12,p.z),rot=(0,0,y),studs=False)
for z,r,c in ((.78,.3,D),(-.9,.36,D)):
    P=[bd.at(x,m(x)+z) for x in (-2.55,-1.8,-.9,0,.9,1.8,2.55)]; k.tube([p+q*.08 for p,q in P],[.12]+[r]*5+[.12],c,seg=5,studs=False,smooth=False)
# frozen fringe: matted locks thrown up and over the brow, frost on the tips
for i,(x,z,l) in enumerate(((-2.35,5.2,1.5),(-1.75,5.6,1.9),(-1.05,5.75,2.0),(-.35,5.55,1.6),(.35,5.6,1.8),(1.0,5.75,2.2),(1.7,5.6,1.7),(2.3,5.2,1.6))):
    p,q=bd.at(x,z-.15); a=p+q*.0+Vector((0,.35,.1)); b=a+Vector((x*.22,-.85,.35)); e=b+Vector((x*.12+(-.25 if x<0 else .25),-.55,-.45*l*.55)); k.tube([a,b,e],[.52,.42,.015],(D,DD)[i%2],seg=4,studs=False,smooth=False)
for i,(x,y,z,l) in enumerate(((0,-.9,5.8,1.9),(-1.0,-.2,5.8,1.5),(1.0,-.1,5.8,1.7),(0,.7,5.9,2.1),(-1.1,1.4,5.6,1.5),(1.1,1.5,5.6,1.4),(0,2.1,5.4,1.6))): k.tube([(x,y,z-.3),(x*1.25,y+.5,z+l*.5),(x*1.5,y+1.3,z+l)],[.55,.42,.015],(DD,D,L)[i%3],seg=4,studs=False,smooth=False)
# belly curtain
for i in range(13):
    a=360*i/13-84; p,q=bd.out(C,pit(a,-28)); l=1.2+.55*(i%3); 
    if abs(p.x)>2.35: continue
    k.tube([p-q*.2+Vector((0,0,.3)),p+q*.25-Vector((0,0,l*.45)),p+q*.2-Vector((0,0,l))],[.5,.4,.015],(D,L,B)[i%3],seg=4,studs=False,smooth=False)
# tail: matted club bristling with ice
A,r=curve([(0,2.6,4.0,1.2),(0,4.2,3.6,.85),(.5,5.7,3.9,.65),(.9,6.6,5.0,.8)],8); k.tube(A,r,B,seg=9)
for a,e,l in ((90,60,2.0),(40,40,1.6),(140,42,1.7),(0,5,1.5),(180,8,1.5),(90,5,1.7),(-90,40,1.4)): d=Vector(pit(a,e)); k.crystal(A[-1]+d*.3,A[-1]+d*(.6+l),.42,(ICE,W,L)[int(a/40)%3],seg=4,neck=.4)
k.nostuds((0,-2.2,4.2),1.7); k.glow(GL); zdone(k,spots=([L,D],.35))
