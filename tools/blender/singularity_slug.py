import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z18 import *
k=zsetup('S143_Singularity_Slug',pitch=1.19)
B,B2,LV,MG,CY,O,Y,W='#2b1a4a','#4a2f86','#a884ff','#ff3fd8','#4df3ff','#ff8a2a','#ffd45a','#fffbe8'
# foot with a lit, ruffled hem
hm=hb.lathe(k,[(0,0),(4.4,0),(4.65,.26),(4.2,.55),(4.45,.8),(3.95,1.15),(3.8,1.5),(0,1.7)],B,seg=27,sy=1.42,mod=lambda a,i:(1+.055*sin(rad(a*9)))*(1-.2*max(0,sin(rad(a)))**2),smooth=False,at=(0,.9,0),studs=False)
tone(k,hm,MG,lambda c,n:c.z<.45); tone(k,hm,CY,lambda c,n:1.15<c.z<1.45); k.toned.remove(hm)
o_=limb(k,[(0,-5.6,4.0,1.35),(0,-4.0,3.3,2.0),(0,-1.4,2.5,2.9),(0,1.6,2.4,3.1),(0,4.2,1.8,2.2),(.5,6.6,1.1,1.1),(1.4,8.3,.8,.12)],12,B,seg=16); S=Surf(o_)
# mantle: a bell whose mouth is the hole
n=len(k.parts); R_=3.95
rg=[(0,3.2,0,0),(1.9,2.9,0,0),(3.0,2.1,0,0),(3.7,.9,0,0),(R_,-.4,0,0),(R_+.05,-1.0,0,1),(R_-.35,-1.25,0,1),(3.15,-.75,0,2),(2.45,-.3,0,3),(1.8,.1,0,4),(1.35,.45,0,5),(1.25,.9,0,5)]
geode(k,rg,[B,MG,O,Y,W,'#000000'],seg=20,lobe=(.02,.03),ph=.6); MT=Surf(k.parts[-1])
for q in range(5):                                                                    # matter pouring in: spiral lanes on the funnel wall
    V=[]; 
    for i in range(8):
        t=i/7; a=rad(72*q+190*t+10); rr=3.75-2.35*t; y=-1.12+1.35*t; V.append((rr*cos(a),y-.12,rr*sin(a),.36*(1-t*.72)))
    p,r=curve(V,8); k.tube(p,r,(W,O,CY,Y,MG)[q],seg=4,studs=False,smooth=False)
for i,(a,rr,s) in enumerate(((20,3.75,1.0),(75,3.2,.75),(130,3.85,1.15),(172,2.7,.6),(215,3.6,.8),(330,2.5,.5))):  # rubble
    y=-1.25+(3.75-rr)*.62; meteor(k,(s*1.25,s,s),(rr*cos(rad(a)),y-.25*s,rr*sin(rad(a))),'#8d86a8','#544c72',seed=i+3,nu=7,nv=4,j=.15,studs=False)
for i in range(11): a=360*i/11+6; l=(1.5,.8,1.1)[i%3]; c,s=cos(rad(a)),sin(rad(a)); k.tube([(c*3.8,-.6,s*3.8),(c*(4.2+l*.35),-.5,s*(4.2+l*.35)),(c*(4.1+l),-1.5-l*.3,s*(4.1+l))],[.52,.38,.02],B2 if i%2 else MG,seg=4,studs=False,smooth=False)
k.tube([(0,3.0,-.6),(0,3.2,-4.6)],[2.3,2.5],B,seg=12); k.group(n,T(0,1.2,8.1,rx=-20))
MM=T(0,1.2,8.1,rx=-20)
# head
n=len(k.parts)
hb.lathe(k,[(0,-1.75),(1.5,-1.65),(2.25,-.9),(2.4,.0),(2.0,.9),(1.0,1.5),(0,1.6)],B2,seg=20,sy=.92); H=Surf(k.parts[-1])
HG=[(-1.7,.95),(-.6,1.05),(.6,1.05),(1.7,.95),(1.2,.25),(.32,-.3),(1.0,-.75),(1.45,-1.25),(.5,-1.5),(-.5,-1.5),(-1.45,-1.25),(-1.0,-.75),(-.32,-.3),(-1.2,.25)]                      # hourglass mouth
decal(k,H,poly(0,-.05,[(x*1.1+.12*(x>0)-.12*(x<0),z*1.12+(.12 if abs(z+.3)<.01 else 0)) for x,z in HG],sub=2),MG,lift=.05,rings=3); decal(k,H,poly(0,-.05,HG,sub=2),'#07030f',lift=.12,rings=3)
teeth(k,H,[(x,1.0) for x in (-1.4,-.95,-.5,0,.5,.95,1.4)],[.8,1.2,.85,1.05],W,r=.27,out=.2,seg=4,smooth=False); teeth(k,H,[(x,-1.5) for x in (-1.1,-.6,0,.6,1.1)],[.7,1.0,.75],W,down=False,r=.24,out=.14,seg=4,smooth=False)
for s in (1,-1): k.tube([(s*2.25,-.8,-.3),(s*1.55,-2.25,-.34),(s*.3,-2.6,-.38)],[.4,.24,.02],LV,seg=5,studs=False,smooth=False)                                   # the pinch: two hooks
k.group(n,T(0,-6.0,3.6,rx=-7,rz=5,s=1.32))
# eye stalks, bent back by the pull
for s,h in ((1,0),(-1,.5)):
    P=[(s*1.5,-5.8,4.6,.7),(s*3.0,-6.2,4.7+h*.5,.5),(s*4.3,-5.8,5.6+h,.46),(s*4.7,-5.9,6.3+h,.5)]; p,r=curve(P,7); k.tube(p,r,B2,seg=8,studs=False); bands(k,p,r,[2,4.4],CY,w=.13,lift=.08,seg=8)
    i=len(k.parts); k.blob((1.9,1.7,1.6),B2,e=.85,nu=12,nv=6,studs=False); cyc(k,(0,-.72,0),1.35,1.05,CY,INK,pit=0,core=W,rim=1.22,nu=10)
    limb(k,[(-s*.85,-.85,.2,.12),(-s*.2,-1.0,.62,.34),(s*.7,-.75,1.0,.36),(s*1.5,.1,1.7,.02)],5,MG,seg=5,studs=False,smooth=False); k.group(i,T(s*4.7,-6.05,6.8+h,rx=4,ry=0,rz=s*8,s=1.2))
# flesh drawn out in threads towards the hole
for s,x0,a in ((1,.55,-70),(-1,-.45,-112),(1,1.5,-42),(-1,-1.5,-140)):
    e=MM@Vector((2.0*cos(rad(a)),-.05,2.0*sin(rad(a)))); b=MM@Vector((3.7*cos(rad(a)),-1.7,3.7*sin(rad(a)))); limb(k,[(x0,-5.6,5.4,.5),tuple((Vector((x0*1.3,-4.6,6.2))+b)/2)+(.22,),tuple(b)+(.2,),tuple(e)+(.05,)],7,LV if abs(x0)<1 else B2,seg=5,studs=False)
# markings: lit rings along the flanks
for y,z,d in ((-3.6,2.3,1.0),(-1.7,2.4,1.2),(.4,2.2,1.3),(2.6,1.9,1.1),(4.6,1.5,.8))[:3]:
    for s in (1,-1): patch(k,S,(0,y,z),(s*1,-.1,.22),oval(0,0,d,d*.9,9),(CY,MG)[int(y*10)%2],lift=.06,rings=1); patch(k,S,(0,y,z),(s*1,-.1,.22),oval(0,0,d*.58,d*.52,7),INK,lift=.12)
k.nostuds((0,-7.8,3.4),2.6); k.nostuds(tuple(MM@Vector((0,.4,0))),2.4); k.glow(CY); zdone(k,spots=([B2,LV],.5,lambda c,src:src==B))
