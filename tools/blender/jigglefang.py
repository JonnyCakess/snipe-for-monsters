import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z3 import *
k=zsetup('S023_Jigglefang',pitch=.89)
B,D,DD,L,INK,GL,BONE,G2='#ff4f8b','#b01558','#5c0a38','#ffb0cd','#25051a','#ffe92e','#fff3e2','#ff8f2a'
# a sabre-toothed ray of living jelly, wings raised over its prey, walking on stinging threads
k.blob((6.5,6.2,4.2),B,e=.85,ev=.72,nu=26,nv=10,rot=(-14,0,0)); hd=Surf(k.parts[-1]); O=(0,0,0)
hw=lambda t:1.0+2.9*sin(pi*min(1,.18+t*.82))**1.0*(1-t)**.35                           # half chord of the wing
def wing(u,v):                                                                                     # u: 0 body .. 1 tip, v: 0 front .. 1 back
    x=1.8+u*5.6; z=.3+3.3*sin(pi*.62*u)-2.2*u**4; y0=-1.3-1.1*sin(pi*.8*u)+3.6*u**2.6; y1=2.8+1.9*sin(pi*u)+.55*u; y1=y1+(y0-y1)*u**5
    y1+=.55*(abs(sin(pi*4*u))-.5)*(1-u**3); return Vector((x,y0+(y1-y0)*v,z-.55*sin(pi*v)*(1-u)+.55*v*sin(pi*u)))
for s in (1,-1):
    W=lambda u,v:(lambda p:Vector((p.x*s,p.y,p.z)))(wing(u,v))
    sh=hb.sheet(k,W,12,5,.42,B,edge=.5)
    k.tube([W(i/9,.02) for i in range(10)],[.5,.46,.42,.38,.35,.32,.28,.24,.2,.12],D,seg=6,studs=False)          # leading edge
    k.tube([W(i/14,1) for i in range(15)],[.14]+[.2]*13+[.05],L,seg=5,studs=False)                                  # pale rim
    for u,w in ((.22,.75),(.52,.92),(.8,.9)): k.tube([W(u*.45+.1,.12)+Vector((0,0,.24)),W(u*.8,.45)+Vector((0,0,.24)),W(u,w)+Vector((0,0,.2))],[.2,.14,.04],D,seg=4,studs=False)
    for i in range(1,4): u=.25*i-.0; p=W(u,1); drip(k,p+Vector((0,.05,.05)),(1.5,1.9,1.3)[i-1],.22,L,seg=5)
    ws=Surf(sh)
    for u,v,q in ((.3,.62,.62),(.52,.55,.5),(.72,.45,.38)):
        for c,f,l in ((INK,1.4,.06),(G2,1,.13)): patch(k,ws,W(u,v)-Vector((0,0,.6)),(0,-.35,1),oval(0,0,q*2*f,q*1.5*f,9),c,lift=l,bulge=.05)
    p=W(.52,0); k.cone(tuple(p),tuple(p+Vector((s*.5,-1.5,.5))),.32,INK,mid=tuple(p+Vector((s*.35,-.7,.6))),seg=5); p=W(1,.3); k.cone(tuple(p-Vector((s*.4,0,-.05))),tuple(p+Vector((s*.6,-.5,-1.3))),.27,INK,seg=5)
# maw under the front edge
def P_(x,z): return hd.at(x,z)
M=[(-2.2,.3),(-1.2,.12),(-.4,-.1),(.4,-.1),(1.2,.12),(2.2,.3),(2.0,-.65),(1.3,-1.25),(.4,-1.5),(-.4,-1.5),(-1.3,-1.25),(-2.0,-.65)]
decal(k,hd,poly(0,0,M,sub=2),INK,lift=.07,rings=4); decal(k,hd,[(x*.55,(z+.5)*.5-.85) for x,z in M],D,lift=.14,rings=2)
q=[P_(x,z) for x,z in M[:6]]; k.tube([a+b*.1 for a,b in q],[.12,.26,.3,.3,.26,.12],D,seg=6,studs=False)
teeth(k,hd,[(-.75,-.02),(-.28,-.12),(.28,-.12),(.75,-.02)],[.6,.85,.85,.6],BONE,r=.2,out=.3); teeth(k,hd,[(-1.0,-1.2),(-.5,-1.33),(0,-1.36),(.5,-1.33),(1.0,-1.2)],[.55,.4,.7,.4,.55],BONE,down=False,r=.18,out=.25)
for s in (1,-1):                                                                                  # the two sabres
    p,m=P_(s*1.38,.12); k.tube([p-m*.3,p+m*.45+Vector((s*.1,0,-.5)),p+m*.75+Vector((s*.12,-.1,-1.6)),p+m*.45+Vector((-s*.02,0,-2.75)),p+m*.0+Vector((-s*.2,.25,-3.55))],[.56,.52,.42,.26,.015],BONE,seg=8,studs=False)
    k.tube([p-m*.2,p+m*.42+Vector((s*.1,0,-.4))],[.68,.6],D,seg=8,studs=False)
# three blade eyes
for s in (1,-1):
    E=[(-.72,-.34),(-.1,-.42),(.5,-.1),(.95,.5),(.3,.38),(-.35,.08)]; E=[(a*s,b) for a,b in E]
    decal(k,hd,poly(s*1.12,.82,E,s=1.12,sub=2),INK,lift=.07); decal(k,hd,poly(s*1.12,.82,E,s=.84,sub=2),GL,lift=.15,bulge=.09); decal(k,hd,oval(s*1.18,.84,.14,.6,7),INK,lift=.29)
    p=[hd.at(s*x,z) for x,z in ((.25,.62),(.8,.95),(1.5,1.38),(2.15,1.75))]; k.tube([a+b*.12 for a,b in p]+[p[-1][0]+Vector((s*.9,-.1,.8))],[.08,.24,.28,.26,.02],DD,seg=5,studs=False)
E=[(0,-.62),(.3,-.1),(.26,.3),(0,.62),(-.26,.3),(-.3,-.1)]
decal(k,hd,poly(0,1.28,E,s=1.15,sub=2),INK,lift=.07); decal(k,hd,poly(0,1.28,E,s=.8,sub=2),GL,lift=.15,bulge=.06); decal(k,hd,oval(0,1.28,.1,.62,7),INK,lift=.25)
# feelers curl forward like horns
limb(k,[(.95,-1.0,1.6,.42),(1.5,-1.9,2.7,.34),(1.9,-3.1,3.1,.26),(1.75,-3.9,2.5,.2)],8,D,seg=6,studs=False,mirror=True); k.cone((1.8,-3.75,2.72),(1.35,-4.5,1.5),.3,INK,mid=(1.7,-4.35,2.3),seg=5,mirror=True)
# spine crest and a whip with a stinger
for y,l in ((.2,.9),(1.0,1.15),(1.8,.9)): p,m=hd.out(O,(0,y*.8,1.5)); k.crystal(p-m*.2,p+m*l+Vector((0,.6,0)),.34,L,seg=5)
T_=curve([(0,2.5,.3,.7),(0,4.4,.2,.5),(.5,5.9,1.6,.38),(.3,5.8,3.8,.3),(-.3,4.7,5.2,.24)],14); k.tube(*T_,D,seg=7)
k.crystal(T_[0][-1]+Vector((.05,.15,-.2)),T_[0][-1]+Vector((-.5,-2.2,.9)),.5,INK,seg=4,neck=.3); 
for s in (1,-1): k.cone(tuple(T_[0][-1]),tuple(T_[0][-1]+Vector((s*1.0,.1,.2))),.24,INK,seg=4)
# pale skirt of the bell
S=[]
for i in range(15): a=rad(-28+236*i/14); l,m=hd.out(O,(cos(a),sin(a),-.3)); S.append(l+m*.04)
k.tube(S,[.05]+[.2]*13+[.05],L,seg=5,studs=False)
for i in (2,5,7,9,12): drip(k,S[i],(1.0,1.5,.8)[i%3],.24,L,seg=5)
# six walking threads
for x,y,r,q in ((1.5,-1.0,3.0,-1.9),(1.9,.6,3.7,.5),(1.3,2.0,2.8,2.9)):
    limb(k,[(x*.8,y,-.9,.55),(x+.75,y+(q-y)*.4,-1.7,.42),(r,q*.95,-2.1,.33),(r*.98,q,-3.5,.26),(r+.35,q*1.1,-4.55,.2)],7,DD,seg=6,studs=False,mirror=True)
    for u in (-30,30): a=math.atan2(q*.6-1.2,r)+rad(u); k.cone((r+.3,q*1.08,-4.4),(r+.3+cos(a)*.95,q*1.08+sin(a)*.95,-4.75),.2,INK,seg=4,mirror=True)
k.group(0,T(0,0,5)); k.nostuds((0,-3,5.3),2.3); k.glow(GL,G2); zdone(k,spots=([L],.3))
