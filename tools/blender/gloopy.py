import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z4 import *
k=zsetup('S025_Gloopy',pitch=.7)
B,D,Y,INK,GL,BONE='#8fdc3a','#4c9420','#dcf58c','#12240a','#ff2f5f','#f6f0d2'
# a breaking wave of slime: back column, overhanging crest = head, open curl = mouth
puddle(k,3.9,D,.5,at=(0,.3,0),ph=20)
limb(k,[(0,2.2,.0,2.9),(0,2.2,1.6,2.5),(0,2.5,3.6,2.0),(0,2.0,5.4,1.9),(0,.6,6.5,1.7)],9,B,seg=16)
k.blob((4.9,4.5,3.2),B,e=.85,ev=.82,nu=22,nv=10,at=(0,-.95,6.4),rot=(15,0,0)); hd=Surf(k.parts[-1]); O=(0,-.95,6.4)
k.blob((5.6,4.6,2.0),B,e=.8,ev=.75,nu=20,nv=7,at=(0,-.6,1.15),rot=(-6,0,0)); lip=Surf(k.parts[-1])
k.blob((3.9,2.2,3.9),INK,e=.75,nu=16,nv=8,at=(0,.45,3.6),studs=False)
# curtains of slime hold the curl open
for y,r,x in ((.1,.6,1.75),(-1.45,.3,1.8)): limb(k,[(x,y+.2,6.1,r*.9),(x+.12,y-.1,4.3,r*.85),(x+.05,y-.15,3.1,r*.7),(x+.1,y-.1,1.7,r*1.7)],6,B if r>.5 else D,seg=8,mirror=True,studs=False)
# fangs: two tusks up from the pool, a ragged row under the crest
for a,l,r in ((-90,.75,.24),(-108,1.15,.28),(-72,1.0,.27),(-126,.7,.24),(-54,.85,.24),(-145,1.2,.27),(-35,1.05,.27)):
    p,m=hd.out(O,pit(a,-33)); k.cone(tuple(p-m*.12+Vector((0,0,.12))),(p.x*1.02,p.y-.12,p.z-l),r,BONE,seg=5)
k.tube([(1.45,-1.9,1.7),(1.75,-2.5,2.4),(1.6,-2.65,3.3),(1.25,-2.6,4.0)],[.42,.38,.26,.02],BONE,seg=7,studs=False,mirror=True)
for x,l in ((-.75,.7),(-.1,.95),(.6,.6)): k.cone((x,-2.05,1.8),(x*1.05,-2.3,2.0+l),.24,BONE,seg=5)
fishbone(k,T(.1,-.95,3.05,ry=-62,rz=-14),.62,Y,INK)
# melting glare under heavy folds
E=[(-1,.42),(-.35,.2),(.45,-.12),(.95,-.4),(.62,-.72),(.0,-.66),(-.6,-.3)]
for s in (1,-1):
    o=[(-x*s,y) for x,y in E][::s]
    decal(k,hd,poly(1.15*s,6.4,o,s=1.0,sub=2),INK,lift=.05,rings=2); decal(k,hd,poly(1.13*s,6.4,o,s=.74,sub=2),GL,lift=.12,bulge=.06,rings=2); decal(k,hd,oval(.98*s,6.24,.16,.5,7),INK,lift=.24)
    P=[]
    for x,z in ((.18,6.05),(.65,6.55),(1.35,6.98),(2.05,7.2)): p,m=hd.at(x*s,z); P.append(p+m*.08)
    k.tube(P,[.3,.36,.34,.1],D,seg=7,studs=False)
# crest: foam spikes blown back, one flicked forward
for y,z,l,x in ((-1.1,7.7,1.5,0),(.2,7.85,1.9,.55),(.9,7.5,1.6,-.7),(2.2,6.8,1.7,.35),(3.2,5.2,1.5,-.3),(3.95,3.3,1.2,.3)): limb(k,[(x,y,z-.45,.62),(x*1.1,y+.15*l,z+.45*l,.36),(x*1.2,y+.75*l,z+.75*l,.02)],4,D if x>0 else B,seg=6,studs=False)
runs(k,hd,O,[(-28,30,-18,1),(-150,34,-26,1.15),(5,28,-30,.9),(176,22,-20,1)],D)
bk=Surf(k.parts[1]); runs(k,bk,(0,2.4,3.6),[(88,55,-30,1.3),(50,48,-5,1),(125,50,-12,1.1),(20,40,-25,.9),(162,40,0,1)],D,r=.3)
# grabbing tendrils out of the pool
limb(k,[(2.7,-.4,.5,.75),(3.9,-1.0,1.5,.5),(4.4,-1.7,2.7,.4),(3.8,-2.6,3.1,.26),(3.3,-2.9,2.6,.02)],8,B,seg=8,studs=False)
limb(k,[(-2.7,.2,.5,.8),(-4.1,.0,1.2,.55),(-4.9,-.7,2.6,.42),(-4.9,-1.8,3.8,.3),(-4.2,-2.6,3.7,.02)],8,B,seg=8,studs=False)
for a,x,y,s in ((0,3.3,2.0,.5),(0,-3.4,1.7,.62),(0,2.9,-2.5,.42)): k.blob((s*2,s*2,s*1.2),B,e=.95,nu=9,nv=5,at=(x,y,.18),studs=False)
# a rusty can the pool has not finished
k.tube([(-2.4,-2.9,.75),(-3.0,-3.3,1.55)],[.5,.5],'#c96a3a',seg=9,studs=False,smooth=False); k.tube([(-3.0,-3.3,1.5),(-3.02,-3.32,1.6)],[.4,.4],INK,seg=9,studs=False)
k.nostuds((0,-2.6,6.3),1.9); k.nostuds((0,-1.5,3.4),2.0); k.glow(GL); zdone(k)
