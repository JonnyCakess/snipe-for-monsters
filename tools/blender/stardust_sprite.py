import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z18 import *
k=zsetup('S137_Stardust_Sprite',pitch=.8)
B,BL,BD,DP,EY,GO,HOT='#c9a6ff','#eadcff','#9a6fe0','#5a34a0','#fff04a','#ffb23a','#ff7a2e'
# it was asleep inside a meteor: now the lower shell walks on its feet, one shard is still stuck on its skull
C=(0,.3,3.3); q=random.Random(4); E=[(34,8,40,14,30,2,-6,10,-2,14,36,12,44,20,38,10,30,16)[i] for i in range(18)]
sh=dome(k,C,3.0,lambda i:E[i%18],ROCK,HOT,n=18,rows=4,e0=-62,th=.45); S=Surf(sh)
tone(k,sh,ROCK2,lambda p,n:False); sh.data.materials.pop()
for a,e,r in ((-128,-22,.62),(-38,-30,.5),(-10,2,.55),(70,-5,.8),(150,-12,.7),(110,-35,.5)): crater(k,S,C,pit(a,e),r,'#6d5f8c',ROCK2,seed=int(a+200))
for L in ([(-90,-5),(-84,-18),(-97,-30),(-88,-44)],[(-84,-18),(-66,-22),(-58,-36)],[(-150,10),(-140,-4),(-152,-16),(-146,-30)],[(20,12),(30,-4),(22,-18),(34,-34)],[(100,12),(92,-4),(104,-18)],[(-20,-14),(-28,-2),(-18,10)]): drawn(k,S,C,[pit(*x) for x in L],GO,r=.13,lift=.35)
# legs punched through the shell
for s,dy in ((1,-.5),(-1,.35)):
    limb(k,[(s*1.3,-.6,1.9,.7),(s*1.75,-1.5+dy,1.35,.55),(s*1.8,-1.4+dy,.45,.5)],4,B,seg=8,studs=False); clawfoot(k,(s*1.85,-1.8+dy,.4),(1.5,1.7,.8),B,INK,l=.85,r=.22,mirror=False,nu=10,nv=5)
    for j in range(5): a=2*pi*j/5+.4; p=Vector((s*1.35+.85*cos(a),-1.15,1.75+.8*sin(a))); l,n=S.out(C,p-Vector(C)); k.crystal(l-n*.2,l+n*.5+Vector((cos(a)*.35,-.2,sin(a)*.35)),.32,ROCK,seg=4,neck=.3)
# lean torso, ribs of light
limb(k,[(0,.5,2.0,1.6),(0,.35,4.2,1.35),(0,.1,6.0,1.45),(0,-.15,7.4,.8)],8,B,seg=12); TO=Surf(k.parts[-1])
for z,w in ((6.3,1.1),(5.6,.95),(4.9,.75)):
    for s in (1,-1): line_=[TO.at(s*x,z+dz) for x,dz in ((.12,-.3),(w*.6,.0),(w,.28))]; k.tube([l+n*.05 for l,n in line_],[.05,.17,.05],DP,seg=4,studs=False,smooth=False)
# arms: one claw braces on the shell, one is thrown up with a fistful of stars
for s,P in ((1,[(1.1,.1,6.5,.62),(2.5,.4,6.3,.52),(3.35,-.5,5.2,.42),(3.0,-1.9,4.7,.42)]),(-1,[(-1.1,.1,6.5,.62),(-2.5,.3,6.7,.55),(-3.7,-.3,7.6,.45),(-4.0,-1.0,9.0,.42)])):
    limb(k,P,7,B,seg=8); h=Vector(P[-1][:3]); k.crystal(Vector(P[1][:3]) if s>0 else Vector(P[2][:3]),Vector(P[1 if s>0 else 2][:3])+Vector((s*1.0,.9,.5)),.34,DP,seg=4)
    k.blob((1.0,.9,1.0),BD,e=.8,nu=8,nv=5,at=h,studs=False)
    for t in (-.8,-.27,.27,.8):
        if s>0: d=Vector((t*1.0-.15,-1.2,.35)); e=h+Vector((t*1.3-.2,-1.35,-1.25))
        else: d=Vector((t*.95,-.35,.95)); e=h+Vector((t*1.25,-1.25,1.55))
        k.tube([h+d*.25,h+d,e],[.24,.2,.015],INK,seg=4,studs=False,smooth=False)
twinkle(k,(-4.0,-1.75,9.75),.95,GO,rot=12); 
# head
n=len(k.parts)
hb.lathe(k,[(0,-1.75),(.75,-1.6),(1.35,-.9),(1.72,.1),(1.65,.9),(1.1,1.6),(0,1.8)],B,seg=20,sy=.88); H=Surf(k.parts[-1])
ZM=-.62; M_=[(0,1.0),(.42,.4),(1.3,.06),(.5,-.38),(0,-1.08),(-.5,-.38),(-1.3,.06),(-.42,.4)]                      # mouth: a four-pointed star
decal(k,H,poly(0,ZM,M_,s=1.16,sub=2),DP,lift=.055,rings=2); decal(k,H,poly(0,ZM,M_,sub=2),INK,lift=.13,rings=2)
for x,z,l,w in ((.42,.42,.62,.2),(.17,.72,.5,.16),(.88,.27,.3,.13),(.5,-.4,-.55,.19),(.2,-.8,-.5,.17),(.9,-.16,-.26,.12)):      # fangs: upper edges down, lower edges up
    for s in (1,-1): p,m=H.at(s*x,ZM+z*1.06); g,_=H.at(s*x*.86,ZM+z-l); k.cone(tuple(p+m*.04),(g.x,g.y-.2,g.z),w,STAR,seg=4,smooth=False)
for s in (1,-1): blade(k,H,s*.8,.56,[(s*x,z) for x,z in [(-.62,-.32),(.0,-.42),(.5,-.02),(.62,.42),(.08,.28),(-.45,.02)]][::s],EY,INK,mirror=False,slit=(.13,.62),tilt=0)
# the shard: helmet of rock over one half, lit edge
V=[]; hl=dome(k,(0,.05,.15),2.06,lambda i:(12,30,24,36,30,22,34,20,10,-8,-20,-4,-24,-6,4,-4,8,16)[(i+9)%18] ,ROCK,HOT,n=18,rows=3,e0=89,th=.3)
k.group(len(k.parts)-1,T(0,.05,.05,rx=-4,ry=-7)); HS=Surf(k.parts[-1])
crater(k,HS,(0,0,.1),(-.55,-.45,1),.42,'#6d5f8c',ROCK2); drawn(k,HS,(0,0,.1),[(.15,-.9,.75),(.35,-.6,.9),(.1,-.2,1),(.4,.3,1)],GO,r=.09,lift=.35)
# hair of stardust crystals streaming up and back
for x,y,z,dx,dy,dz,r in ((0,.9,1.4,0,1.5,2.7,.46),(.8,.9,1.2,1.1,1.5,2.1,.4),(-.8,.9,1.2,-1.2,1.5,2.4,.42),(1.3,.9,.5,2.0,1.3,1.1,.36),(-1.3,.9,.5,-2.0,1.4,1.0,.36),(.4,1.3,.7,.5,2.5,1.3,.4),(-.5,1.3,.3,-.7,2.3,.5,.36)): gem(k,(x,y,z),(x+dx,y+dy,z+dz),r,[DP,BD,BL],seg=5,neck=.55)
k.group(n,T(0,-.75,8.5,rx=9,ry=5,rz=5,s=1.12))
k.nostuds((0,-3.0,8.4),1.9); k.glow(EY,GO,HOT); zdone(k,spots=([BL,BD],.35,lambda c,src:src==B))
