import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z14 import *
# charging bull folded from one sheet: cream outside, red print, black back side; its muzzle is a four-way paper trap
k=zsetup('S109_Origami_Ox',pitch=.74)
B,S_,RD,RK,INK,GL,GO,W='#fff4dc','#d9c39a','#d6303a','#7d1420','#171016','#ff5a1f','#e0a93a','#fffaf0'
# body: hump, sagging belly, narrow rump. sections right half top->bottom
SEC=[(-2.6,[(0,7.4),(1.5,6.9),(2.1,5.2),(1.3,3.4),(0,3.0)]),(-1.2,[(0,9.0),(2.0,8.2),(3.0,5.9),(2.1,3.2),(0,2.6)]),(1.0,[(0,8.6),(1.9,7.8),(2.7,5.6),(1.9,3.3),(0,2.7)]),(3.2,[(0,7.0),(1.5,6.6),(2.2,5.0),(1.5,3.6),(0,3.2)]),(4.7,[(0,6.3),(1.0,5.9),(1.4,4.9),(.9,4.0),(0,3.8)])]
loft(k,SEC,[B,S_,RD],pick=lambda r,i,q:2 if (i==0 and r in(0,2) and q) or (i==1 and r==1 and q==0) else 1 if i>=2 and (r+q)%2 else 0)
# pleated crest down the spine: fan of folds, red valleys
def pleat(a,b,h0,h1,n,lean,w=.55):
    a,b=Vector(a),Vector(b); V=[];F=[];mi=[]
    for i in range(2*n+1):
        t=i/(2*n); c=a.lerp(b,t); x=(w if i%2 else -w); h=h0+(h1-h0)*t; hh=h*(1 if i%2 else .72); V+=[c+Vector((x,0,-.3)),c+Vector((x*.55,lean*h,hh)),c+Vector((x+.12,.12,-.3)),c+Vector((x*.55+.12,lean*h+.12,hh))]
    for i in range(2*n): q=4*i; F+=[(q,q+4,q+5,q+1),(q+2,q+3,q+7,q+6),(q+1,q+5,q+7,q+3)]; mi+=[i%2]*3
    F+=[(0,1,3,2),(8*n,8*n+2,8*n+3,8*n+1)]; mi+=[0,0]
    o=k.mesh(V,F,RD,studs=False,smooth=False); o.data.materials.append(k.mat(B)); o.data.polygons.foreach_set('material_index',mi)
pleat((0,-2.3,7.5),(0,3.0,7.0),2.6,1.2,6,.35)
# head, low: folded wedge
n=len(k.parts)
H=[(.9,[(0,1.2),(.9,1.1),(1.25,0),(.8,-1.0),(0,-1.2)]),(-.5,[(0,1.75),(1.2,1.5),(1.85,.2),(1.1,-1.2),(0,-1.4)]),(-1.7,[(0,1.1),(.95,.85),(1.3,-.1),(.95,-1.1),(0,-1.25)]),(-2.5,[(0,.55),(.7,.45),(.95,-.25),(.7,-.95),(0,-1.05)])]
loft(k,H,[B,S_,RD],pick=lambda r,i,q:2 if r==1 and i==0 and q==1 else 1 if i>=2 else 0); hd=Surf(k.parts[-1])
E_=[(-.75,-.35),(.1,-.45),(.95,.25),(.8,.6),(-.05,.2)]
for s in (1,-1):
    o=[(s*x,z) for x,z in E_][::s]; decal(k,hd,poly(s*.98,.42,o,s*6,1.0,2),INK,lift=.07,rings=2); decal(k,hd,poly(s*.98,.42,o,s*6,.68,2),GL,lift=.15,rings=2); decal(k,hd,oval(s*.98,.42,.14,.5,6),INK,lift=.22)
    # brow: folded flap, ink underside, runs into the horn
    k.mesh([(s*.05,-1.9,.95),(s*1.75,-1.15,1.5),(s*1.5,-.4,2.1),(s*.1,-.8,1.75),(s*.1,-1.6,1.45)],[(0,1,4),(1,2,4),(2,3,4),(3,0,4),(0,3,2,1)],RD,studs=False,smooth=False)
    for a,b,w,t,c in (((s*1.0,-.3,1.35),(s*3.1,-.5,1.75),1.25,.6,INK),((s*2.8,-.45,1.55),(s*4.6,-1.5,4.0),1.0,.5,[INK,RK,RD])):
        lath(k,a,b,w,t,c,side=(0,.35,1) if c==INK else (1,.2,-.4),neck=.55,root=1,tip=.2 if c==INK else 0)
    k.mesh([(s*1.5,.1,.7),(s*3.1,.7,.5),(s*2.7,.4,-.55),(s*1.9,-.25,.35)],[(0,1,3),(1,2,3),(2,0,3),(0,2,1)],B,studs=False,smooth=False)  # ear
# four-way trap: four folded flaps round a black gullet
k.blob((1.7,1.0,1.5),INK,e=.6,nu=8,nv=4,at=(0,-2.4,-.25),studs=False)
for q,(a,op) in enumerate(((90,34),(210,36),(330,36),(270,38))[:0] or ((90,38),(0,42),(180,42),(270,50))):
    i=len(k.parts); w,l=1.15,2.5
    k.mesh([(-w*.75,0,0),(w*.75,0,0),(w,-l*.5,.1),(0,-l,-.1),(-w,-l*.5,.1),(0,-l*.42,.55),(0,0,.35)],[(0,6,5,4),(6,1,2,5),(5,2,3),(4,5,3),(1,0,4,3,2)][:4]+[(1,6,0)],B if q in(0,) else [S_,S_,S_,B][q],studs=False,smooth=False)
    k.mesh([(-w*.72,0,.0),(w*.72,0,.0),(w*.95,-l*.5,.06),(0,-l*.97,-.12),(-w*.95,-l*.5,.06),(0,-l*.45,-.12)],[(0,1,5),(1,2,5),(2,3,5),(3,4,5),(4,0,5),(4,3,2,1,0)],RD,studs=False,smooth=False)
    for s in (1,-1):
        for t,L in ((.12,.6),(.52,.95),(.86,.6)): x=w*(1-t)*.93; y=-l*.5-l*.47*t; k.cone((s*x,y,.04),(s*x*.82,y-.05,-L),.2,W,seg=4,smooth=False)
    k.group(i,T(0,-2.35,-.25)@T(ry=90-a)@T(0,0,.62 if q in(0,3) else .72,rx=-op))
k.cone((0,-2.6,-.2),(0,-3.9,-.4),.28,GO,seg=4,smooth=False)
k.group(n,T(0,-3.1,5.6,rx=8,rz=7,s=1.08))
# neck collar flaps
for s in (1,-1):
    for z,l in ((6.6,1.6),(5.2,1.7),(4.0,1.3)): k.mesh([(s*1.2,-2.2,z+.7),(s*2.2,-1.7,z),(s*1.2,-2.2,z-.7),(s*(1.5+l*.8),-3.1,z-.1),(s*1.4,-1.9,z)],[(0,1,3),(1,2,3),(0,3,2),(0,4,1),(1,4,2),(0,2,4)],RD if z<6 else S_,studs=False,smooth=False)
# legs: zigzag prisms ending in points
def leg(P,w,c0,c1,**kw):
    for j,((a,b),t) in enumerate(zip(zip(P,P[1:]),w)): lath(k,a,b,t[0],t[1],[c0,c0 if j else c0,c1] if j==len(P)-2 else (c0 if j%2==0 else S_),side=(0,1,.1),neck=.72 if j==len(P)-2 else .8,root=1.15 if j else .9,tip=0,**kw)
def fold(P,R_,cols,**kw):                                                 # diamond-section leg, crease at every joint
    i=len(k.parts); V=[];F=[]
    for (x,y,z),(a,b) in zip(P,R_): V+=[(x,y-b,z),(x+a,y,z),(x,y+b,z),(x-a,y,z)]
    m=len(P)
    for r in range(m-1): F+=[(4*r+j,4*r+(j+1)%4,4*r+4+(j+1)%4,4*r+4+j) for j in range(4)]
    F+=[(3,2,1,0),tuple(4*m-4+j for j in range(4))]; k.mesh(V,F,cols[0],smooth=False,**kw)
    for o in k.parts[i:]:
        for c in cols[1:]: o.data.materials.append(k.mat(c))
        for f in o.data.polygons: f.material_index=min(len(cols)-1,f.index//4) if f.index<4*(m-1) else (0 if f.index==4*m-4 else len(cols)-1)
LEG=[(1.1,1.35),(1.0,1.0),(.62,.62),(.95,.95),(.06,.06)]
fold([(-2.1,-1.0,5.6),(-2.6,-1.6,3.7),(-2.5,-.9,2.3),(-2.5,-1.4,1.5),(-2.5,-1.8,0)],LEG,[B,S_,RD,INK])
fold([(2.1,-1.0,5.6),(2.7,-2.4,4.6),(2.7,-3.5,3.6),(2.7,-3.2,2.5),(2.7,-2.6,1.2)],LEG,[B,S_,RD,INK])     # raised, about to stamp
fold([(1.6,3.2,5.2),(2.0,2.9,3.6),(1.95,4.1,2.4),(1.95,3.8,1.4),(1.95,3.3,0)],[(1.0,1.5),(.95,1.15),(.55,.55),(.85,.85),(.06,.06)],[B,S_,RD,INK],mirror=True)
# tail: zigzag strip with a blade
Z=[(0,4.4,5.8),(.5,5.3,6.6),(-.5,5.6,7.4),(.45,5.8,8.2)]
for a,b in zip(Z,Z[1:]): lath(k,a,b,.7,.2,S_ if a[0]<0 else B,side=(0,1,0),neck=.9,tip=0 if 0 else .9)
lath(k,Z[-1],(-.6,6.3,10.0),1.2,.3,[RD,RD,INK],side=(0,1,0),neck=.5,tip=0)
k.nostuds((0,-6,5.4),2.2); k.glow(GL); zdone(k,spots=([RD,S_],.3))
