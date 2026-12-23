import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z15 import *
P_=.86; k=zsetup('S114_Pixel_Pup',pitch=P_,stud_r=.29,stud_seg=6)
M,M2,DP,CY,AC,W='#ff2bd6','#b3189a','#1b1626','#19f0ff','#c4ff2e','#eafcff'
PCB,PCB2,G='#14533f','#1d7a55','#ffc23d'
# a hound made of loose pixels: blocks have dropped out and the circuit board shows; long, flat, belly low, jaws in steps
q=random.Random(7); B={}; NV='#2b2444'
boxcells(B,(-2,2),(0,11),(3,6),M); boxcells(B,(-3,3),(0,3),(3,6),M); boxcells(B,(-3,3),(8,11),(3,6),M); boxcells(B,(-2,2),(0,3),(6,7),M2); boxcells(B,(-1,1),(3,10),(6,7),M2); boxcells(B,(-1,1),(1,3),(7,8),M)
def dirty(d,share=.2):
    for c in d:
        r=q.random()
        if d[c]==M and r<share: d[c]=M2 if r<share*.5 else DP if r<share*.85 else '#ff8cea'
for c in list(B):
    if c[2]==3 and c[0] in (-3,-2,1,2): B[c]=NV
dirty(B)
for x in (-2,1):                                                # the sides have fallen out
    for y in range(3,8):
        for z in (4,5):
            if (x,y,z) not in ((-2,7,5),(1,3,4),(1,7,4)): B.pop((x,y,z),None)
for c in ((2,0,5),(-3,2,5),(2,10,5),(2,10,4),(-3,10,5),(0,6,6),(-1,8,6),(1,2,6),(-2,0,6)): B.pop(c,None)
for c in list(B):
    if c[0] in (-1,0) and 3<=c[1]<8 and c[2] in (4,5): B[c]=PCB if (c[1]+c[2])%3 else PCB2
B[-3,2,4]=B[2,8,4]=CY
vox(k,B,P_,only=('+z','+x','-x','+y'))
# legs: columns of blocks, each shifted a step, dark claws
for (x0,x1),(y0,y1),st in (((3,5),(-1,1),((0,0),(0,-1))),((-5,-3),(1,3),((0,0),(0,1))),((3,5),(9,11),((0,0),(0,1))),((-5,-3),(8,10),((0,0),(0,-1)))):
    L={}; d=st[1][1]; boxcells(L,(x0,x1),(y0+d,y1+d),(1,3),NV); boxcells(L,(x0,x1),(y0,y1),(3,5),M); boxcells(L,(x0,x1),(y0+d-1,y1+d),(0,1),DP); dirty(L); vox(k,L,P_,only=('+z','+x') if x0>0 else ('+z','-x'))
    e=x1 if x0>0 else x0; X=e*P_; neon(k,[(X,(y0+.5)*P_,4.4*P_),(X,(y0+1.5)*P_,4.4*P_),(X,(y0+1.5)*P_,3*P_)],.1,CY)
    for i in range(2): X=(x0+i+.5)*P_; Y=(y0+d-1)*P_; shard(k,(X,Y+.1,.5),(X+.05,Y-1.3,.05),.3,.45,STEEL,n=(0,-.4,1))
# tail: blocks coming apart, held by a wire
Tp=[(0,11,5),(0,12,6),(1,13,7),(1,14,9),(0,15,10)]; cable(k,[(p[0]*P_+.3,p[1]*P_+.4,p[2]*P_+.4) for p in Tp],.13,CY,n=8,seg=4)
for i,p in enumerate(Tp): s=(1.35,1.15,1.0,.8,.6)[i]; k.box((s,s,s),(M2,M,DP,M,CY)[i],bevel=0,at=tuple(a*P_+.4 for a in p),rot=(12*i,9*i,14*i),studs=i<3)
n=len(k.parts)
# head: upper jaw and lower jaw as two stairs
H={}
boxcells(H,(-3,3),(-3,1),(1,5),M); boxcells(H,(-2,2),(-7,-3),(1,2),M); boxcells(H,(-2,2),(-5,-3),(2,3),M); boxcells(H,(-1,0),(-7,-6),(2,3),DP)
boxcells(H,(2,3),(-1,1),(5,6),M2); boxcells(H,(2,3),(0,1),(6,8),M2); boxcells(H,(-3,-2),(-1,1),(5,6),DP); boxcells(H,(2,3),(1,2),(7,8),CY)
for c in ((2,-3,3),(2,-3,1),(-3,0,3),(1,-6,1)): H.pop(c,None)
dirty(H,.12)
for c in ((1,-3,3),(1,-3,1),(-2,0,3)): H[c]=PCB2
vox(k,H,P_,only=('+z','+x','-x'))
J={}; boxcells(J,(-3,3),(-3,1),(-1,0),M2); boxcells(J,(-2,2),(-6,-3),(-1,0),M2); boxcells(J,(-1,1),(-7,-6),(-1,0),DP); dirty(J); i=len(k.parts); vox(k,J,P_,only=('+x','-x'))
k.box((3.2,4.6,.4),INK,bevel=0,at=(0,-1.7,.1),studs=False)
for x,y,h in ((-1.72,-4.9,3),(1.72,-4.7,2),(-1.72,-3.3,2),(1.72,-3.2,3),(-.6,-5.75,2),(.62,-5.75,3),(2.2,-2.3,2),(-2.2,-2.2,3)):    # stair-step fangs
    for j in range(h): w=(.62,.42,.22)[j+3-h] if h==3 else (.52,.26)[j]; k.box((w,w,.42),W,bevel=0,at=(x*.92,y,.15+.4*j),studs=False)
k.group(i,T(0,-.2,-.45,rx=24))
k.box((4.2,2.6,2.6),INK,bevel=0,at=(0,-.6,.2),studs=False)
for x,y,h in ((-1.35,-5.75,4),(1.35,-5.7,3),(-.45,-5.85,2),(.5,-5.85,2),(-1.5,-4.5,2),(1.5,-4.4,3),(-1.5,-3.4,3),(1.5,-3.3,2),(-2.25,-2.4,2),(2.25,-2.4,3)):
    for j in range(h): w=(.7,.56,.38,.2)[j+4-h]; k.box((w,w,.44),W,bevel=0,at=(x,y,.72-.42*j),studs=False)
# eyes: big slanted pixel stairs, acid green
def pix(rows,col,y,s): 
    for z,a,b in rows: k.box((b-a,.3,.44),col,bevel=0,at=(s*(a+b)/2,y,z),studs=False)
for s in (1,-1):
    y=-3*P_; pix(((2.35,.15,1.7),(2.8,.15,2.75),(3.24,.35,2.95),(3.68,1.0,2.95),(4.1,1.8,2.95)),INK,y-.02,s); pix(((2.72,.4,1.9),(3.16,.6,2.6),(3.6,1.35,2.75)),AC,y-.16,s); pix(((2.72,1.2,1.55),(3.16,1.35,1.7),(3.6,1.5,1.85)),INK,y-.24,s)
    k.box((2.6,.7,.5),DP,bevel=0,at=(s*1.8,y-.1,4.1),rot=(0,-s*22,0),studs=False)
k.group(n,T(0,-.6,3.0,rx=3,rz=-9))
k.tube([(0,.6,3.6),(0,-1.2,4.0)],[1.5,1.4],INK,seg=6,studs=False)
# gold traces and torn leads on the board
for s in (1,-1):
    x=s*(P_+.03)
    for z,y0,y1 in ((4.35,3.1,6.8),(4.75,3.4,5.9),(5.2,3.1,7.4)): k.box((.12,(y1-y0)*P_,.12),G,bevel=0,at=(x,(y0+y1)/2*P_,z*P_),studs=False)
    for y,z in ((4.5,5.6),(6.4,4.6)): k.box((.3,.8,.5),INK,bevel=0,at=(x,y*P_,z*P_),studs=False)
for P in ([(-.9,3.4,4.3),(-2.0,4.4,3.4),(-1.5,5.0,2.0)],[(.9,4.4,4.2),(2.1,4.9,3.2),(1.4,5.4,2.2)]): cable(k,P,.13,(AC,CY)[P[0][0]>0],n=6,seg=4)
k.nostuds((0,-3.6,6.2),1.2); k.glow(AC,CY); zdone(k)
