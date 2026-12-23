import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z14 import *
# charging bull folded from one sheet: cream outside, red print, black back side; its muzzle is a four-way paper trap
k=zsetup('S109_Origami_Ox',pitch=.68)
B,S_,RD,RK,INK,GL,GO,W='#fff4dc','#d9c39a','#d6303a','#7d1420','#171016','#ff5a1f','#e0a93a','#fffaf0'
# body: hump, sagging belly, narrow rump. sections right half top->bottom
SEC=[(-2.6,[(0,7.4),(1.5,6.9),(2.1,5.2),(1.3,3.4),(0,3.0)]),(-1.2,[(0,9.0),(2.0,8.2),(3.0,5.9),(2.1,3.2),(0,2.6)]),(1.0,[(0,8.6),(1.9,7.8),(2.7,5.6),(1.9,3.3),(0,2.7)]),(3.2,[(0,7.0),(1.5,6.6),(2.2,5.0),(1.5,3.6),(0,3.2)]),(4.7,[(0,6.3),(1.0,5.9),(1.4,4.9),(.9,4.0),(0,3.8)])]
loft(k,SEC,[B,S_,RD],pick=lambda r,i,q:2 if (i==0 and r in(0,2) and q) or (i==1 and r==1 and q==0) else 1 if i>=2 and (r+q)%2 else 0)
# pleated crest down the spine: fan of folds, red valleys
def pleat(a,b,h0,h1,n,lean,w=.55):
    a,b=Vector(a),Vector(b); V=[];F=[];mi=[]
    for i in range(2*n+1):
        t=i/(2*n); c=a.lerp(b,t); x=(w if i%2 else -w); h=h0+(h1-h0)*t; hh=h*(1 if i%2 else .72); V+=[c+Vector((x,0,-.3)),c+Vector((x*.55,lean*h,hh)),c+Vector((x,.2,-.3)),c+Vector((x*.55,lean*h+.2,hh))]
    for i in range(2*n): q=4*i; F+=[(q,q+4,q+5,q+1),(q+2,q+3,q+7,q+6),(q+1,q+5,q+7,q+3),(q,q+2,q+6,q+4)]; mi+=[i%2]*4
    F+=[(0,1,3,2),(8*n,8*n+2,8*n+3,8*n+1)]; mi+=[0,0]
    o=k.mesh(V,F,RD,studs=False,smooth=False); o.data.materials.append(k.mat(B)); o.data.polygons.foreach_set('material_index',mi)
pleat((0,-2.3,7.5),(0,3.0,7.0),2.6,1.2,6,.35)
# head, low: folded wedge
k.group(0,T(0,1.6,5.6)@T(rx=-42)@T(0,-3.2,-5.4))
k.group(0,T(0,.4,.6))
n=len(k.parts)
H=[(1.1,[(0,2.0),(1.0,1.8),(1.4,.4),(.9,-1.2),(0,-1.4)]),(-.4,[(0,2.5),(1.35,2.2),(2.0,.7),(1.2,-1.4),(0,-1.6)]),(-1.5,[(0,1.9),(1.2,1.7),(1.75,.5),(1.15,-1.5),(0,-1.65)]),(-2.3,[(0,.35),(.85,.25),(1.15,-.5),(.8,-1.45),(0,-1.55)])]
loft(k,H,[B,S_,RD],pick=lambda r,i,q:2 if r==1 and i==0 and q==1 else 1 if i>=2 else 0); hd=Surf(k.parts[-1])
E_=[(-.75,-.35),(.1,-.45),(.95,.25),(.8,.6),(-.05,.2)]
for s in (1,-1):
    o=[(s*x,z) for x,z in E_][::s]; decal(k,hd,poly(s*.95,1.12,o,s*12,1.15,2),INK,lift=.07,rings=2); decal(k,hd,poly(s*.95,1.12,o,s*12,.8,2),GL,lift=.15,rings=2); decal(k,hd,oval(s*.95,1.12,.14,.5,6),INK,lift=.22)
    # brow: folded flap, ink underside, runs into the horn
    k.mesh([(s*.04,-2.15,1.2),(s*2.0,-1.55,2.15),(s*1.6,-.3,2.75),(s*.04,-.6,2.6),(s*.75,-1.6,2.55)],[(0,1,4),(1,2,4),(2,3,4),(3,0,4),(0,3,2,1)],RD,studs=False,smooth=False)
    for a,b,w,t,c in (((s*1.1,-.2,2.0),(s*3.6,-.4,2.3),1.45,.7,INK),((s*3.2,-.35,2.05),(s*5.0,-1.6,5.3),1.2,.6,[INK,RK,RD])):
        lath(k,a,b,w,t,c,side=(0,.35,1) if c==INK else (1,.2,-.4),neck=.55,root=1,tip=.2 if c==INK else 0)
    k.mesh([(s*1.6,.1,1.0),(s*3.3,.7,.8),(s*2.9,.4,-.35),(s*2.0,-.25,.6)],[(0,1,3),(1,2,3),(2,0,3),(0,2,1)],B,studs=False,smooth=False)  # ear
# four-way trap: four folded flaps round a black gullet
k.blob((1.7,1.0,1.5),INK,e=.6,nu=8,nv=4,at=(0,-2.0,-.65),studs=False)
for q,(a,op) in enumerate(((90,34),(210,36),(330,36),(270,38))[:0] or ((90,12),(0,42),(180,42),(270,58))):
    i=len(k.parts); w,l=1.1,2.2
    Z=[(-w*.75,0),(w*.75,0),(w,-l*.5),(0,-l),(-w,-l*.5)]                   # closed shells: cream outside, red lining as a flat plate under it
    k.mesh([(x,y,0) for x,y in Z]+[(0,-l*.42,.55),(0,0,.35)],[(0,6,5,4),(6,1,2,5),(5,2,3),(4,5,3),(1,6,0),(4,3,2,1,0)],B if q in (0,3) else S_,studs=False,smooth=False)
    k.mesh([(x*.95,y*.97,.03) for x,y in Z]+[(x*.95,y*.97,-.12) for x,y in Z],[(0,1,2,3,4),(9,8,7,6,5)]+[(m,(m+1)%5,5+(m+1)%5,5+m) for m in range(5)],RD,studs=False,smooth=False)
    for s in (1,-1):
        for t,L in ((.12,.6),(.52,.95),(.86,.6)): x=w*(1-t)*.93; y=-l*.5-l*.47*t; k.cone((s*x,y,-.02),(s*x*.82,y-.05,-L),.2,W,seg=4,smooth=False)
    k.group(i,T(0,-2.0,-.65)@T(ry=90-a)@T(0,0,.62 if q in(0,3) else .72,rx=-op))
k.cone((0,-2.3,-.6),(0,-3.8,-.9),.28,GO,seg=4,smooth=False)
k.group(n,T(0,-2.7,10.6,rx=10,rz=8,s=1.08))
# neck collar flaps
for s in (1,-1):
    for x,y,z,l in ((1.5,-1.2,10.2,1.6),(1.9,-1.9,8.8,1.8),(1.6,-2.4,7.3,1.5)): k.mesh([(s*(x-.6),y-.1,z+.7),(s*(x+.3),y+.5,z),(s*(x-.6),y-.1,z-.7),(s*(x+l*.7),y-.9,z+.35),(s*(x-.4),y+.3,z)],[(0,1,3),(1,2,3),(0,3,2),(0,4,1),(1,4,2),(0,2,4)],RD if z>10 or z<8 else S_,studs=False,smooth=False)
# legs: zigzag prisms ending in points
def leg(P,w,c0,c1,**kw):
    for j,((a,b),t) in enumerate(zip(zip(P,P[1:]),w)): lath(k,a,b,t[0],t[1],[c0,c0 if j else c0,c1] if j==len(P)-2 else (c0 if j%2==0 else S_),side=(0,1,.1),neck=.72 if j==len(P)-2 else .8,root=1.15 if j else .9,tip=0,**kw)
def fold(P,R_,cols,**kw):                                                 # diamond-section leg, crease at every joint
    i=len(k.parts); V=[];F=[]
    m=len(P); Q=[Vector(p) for p in P]; X=Vector((1,0,0))
    for j,(a,b) in enumerate(R_):                                         # section square to the leg, or level stretches turn inside out
        t=(Q[min(j+1,m-1)]-Q[max(j-1,0)]).normalized(); u=(X-t*t.x).normalized(); v=t.cross(u); V+=[Q[j]+v*b,Q[j]+u*a,Q[j]-v*b,Q[j]-u*a]
    for r in range(m-1): F+=[(4*r+j,4*r+(j+1)%4,4*r+4+(j+1)%4,4*r+4+j) for j in range(4)]
    F+=[(3,2,1,0),tuple(4*m-4+j for j in range(4))]; k.mesh(V,F,cols[0],smooth=False,**kw)
    k.nostuds(P[-1],2.0); k.toned+=k.parts[i:]
    if kw.get('mirror'): k.nostuds((-P[-1][0],*P[-1][1:]),2.0)
    for o in k.parts[i:]:
        for c in cols[1:]: o.data.materials.append(k.mat(c))
        for f in o.data.polygons: f.material_index=min(len(cols)-1,f.index//4) if f.index<4*(m-1) else (0 if f.index==4*m-4 else len(cols)-1)
LEG=[(1.1,1.35),(1.0,1.0),(.62,.62),(.95,.95),(.06,.06)]
fold([(-2.0,-1.4,8.2),(-3.3,-2.6,8.0),(-3.7,-3.9,8.6),(-3.8,-4.4,7.7),(-3.8,-4.6,5.8)],LEG,[B,S_,RD,INK])     # forelegs strike
fold([(2.0,-1.5,7.6),(3.0,-2.6,6.4),(3.2,-3.9,6.2),(3.2,-4.0,5.2),(3.1,-3.6,3.4)],LEG,[B,S_,RD,INK])
fold([(1.5,1.7,5.4),(2.4,.5,3.9),(2.5,2.0,2.3),(2.5,1.7,1.4),(2.5,.9,0)],[(1.25,1.8),(1.15,1.35),(.7,.7),(1.05,1.05),(.06,.06)],[B,S_,RD,INK],mirror=True)
# tail: zigzag strip with a blade
Z=[(0,3.0,4.2),(.6,3.9,3.4),(-.6,4.6,4.0),(.5,5.0,5.2)]
for a,b in zip(Z,Z[1:]): lath(k,a,b,.8,.25,S_ if a[0]<0 else B,side=(0,1,0),neck=.9,tip=.9)
lath(k,Z[-1],(-.4,5.2,7.6),1.4,.35,[RD,RD,INK],side=(0,1,0),neck=.5,tip=0)
k.nostuds((0,-5,10.4),2.0); k.glow(GL); zdone(k,spots=([RD,S_],.3))
