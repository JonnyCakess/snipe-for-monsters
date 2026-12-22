import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z10 import *
# perched wyvern whose whole body is three-sided glass; its wings are prisms that split light into the spectrum
k=zsetup('S078_Prism_Drake',pitch=.63)
B,D,DD,L,ORE,INK,GL,W='#00ffd5','#00b8a8','#046b70','#b6fff0','#0f3340','#04161c','#ff2f6e','#f7fffd'
SP=['#ff3348','#ff8a1f','#ffd92e','#3ddc4f','#2f86ff','#8a3dff']
# spine: tail on the ground, haunch, keeled chest, swan neck
prism(k,[(0,1.9,3.2,1.0),(0,1.3,4.2,1.75),(0,.6,5.5,2.15),(0,.0,6.9,2.0),(0,-.4,8.0,1.4),(0,-1.0,9.2,1.05),(0,-1.9,10.4,1.0)],[B,B,B,B,D,D])
prism(k,[(0,1.7,3.6,1.35),(0,3.4,2.5,1.05),(0,5.0,1.4,.75),(0,6.6,.9,.5),(0,7.8,1.3,.3)],[B,D,D,DD])
gem(k,(0,7.5,1.2),(0,9.0,2.6),.5,[ORE,D,L],cut='tri'); 
for s in (1,-1): gem(k,(s*.1,7.3,1.1),(s*1.4,8.4,1.4),.36,[ORE,D,L],cut='tri')
# belly plates: stacked chevrons on the keel
for y,z,w in ((-.75,7.3,1.0),(-.98,6.6,1.15),(-1.05,5.85,1.2),(-.8,5.1,1.05),(-.3,4.4,.85)): k.slab([(-w,.42),(0,-.3),(w,.42),(w*.9,.72),(0,.12),(-w*.9,.72)],.5,L,bevel=0,at=(0,y-.42,z),rot=(8,0,0),studs=False)
# back ridge
for y,z,l in ((-.1,9.3,1.2),(.6,8.4,1.6),(1.3,7.2,1.9),(1.9,5.8,1.7),(2.4,4.5,1.4),(4.2,2.5,1.1),(5.8,1.6,.8)): gem(k,(0,y-.2,z-.2),(0,y+l*.8,z+l*.75),.42,[ORE,D,L],cut='tri')
# wings: dark arm, six prisms in the order of the rainbow
for s in (1,-1):
    limb(k,[(s*1.2,.9,7.2,.62),(s*2.3,1.3,8.6,.5),(s*3.0,.9,9.6,.42)],4,ORE,seg=6,studs=False,smooth=False)
    k.cone((s*2.9,.9,9.5),(s*2.5,-.5,10.5),.3,L,seg=4,smooth=False)
    for i,(a,l) in enumerate(((82,5.4),(62,5.9),(42,5.7),(22,5.1),(2,4.3),(-20,3.3))):
        b=Vector((s*(2.95-.16*i),.95+.12*i,9.5-.42*i)); d=Vector((s*cos(rad(a)),.3+.03*i,sin(rad(a)))); gem(k,b-d*.3,b+d*l,.62,[ORE,SP[i],SP[i]],cut='tri')
# head: a wedge, three jaws open in a Y round a beam of white light
n=len(k.parts)
prism(k,[(0,1.3,.75,1.0),(0,.3,.8,1.95),(0,-.9,.6,1.9),(0,-1.9,.35,1.35)],[B,B,B],cutoff=15,studs=False); hd=Surf(k.parts[-1])
# front plate with the eye
k.slab([(-1.72,1.55),(1.72,1.55),(1.95,1.1),(.38,-1.35),(-.38,-1.35),(-1.95,1.1)],1.0,D,bevel=.14,at=(0,-1.55,.35),rot=(-14,0,0),studs=False)
k.slab([(-1.15,.55),(0,.28),(1.15,.55),(0,-1.0)],.3,INK,bevel=0,at=(0,-2.15,.82),rot=(-14,0,0),studs=False); k.slab([(-.82,.38),(0,.16),(.82,.38),(0,-.72)],.3,GL,bevel=.05,at=(0,-2.28,.82),rot=(-14,0,0),studs=False); k.slab([(-.09,.3),(.09,.3),(0,-.62)],.2,INK,bevel=0,at=(0,-2.44,.82),rot=(-14,0,0),studs=False)
for s in (1,-1): k.slab([(s*x,z) for x,z in ((0,.1),(1.5,.62),(2.5,1.5),(1.3,1.15),(0,.62))][::s],.8,ORE,bevel=.06,at=(0,-2.0,1.12),rot=(-14,0,0),studs=False); gem(k,(s*1.35,-.6,1.5),(s*2.3,1.9,3.0),.55,[ORE,D,L],cut='tri'); gem(k,(s*1.5,.0,1.0),(s*2.7,2.0,1.4),.42,[ORE,D,L],cut='tri')
k.cone((0,-2.2,-.75),(0,-2.75,-2.0),.34,W,seg=3,smooth=False)                 # the pick of the upper jaw
k.mesh([(-1.5,-1.0,-.2),(1.5,-1.0,-.2),(1.5,.6,-.2),(-1.5,.6,-.2),(-.9,-1.2,-2.2),(.9,-1.2,-2.2),(.8,.4,-1.9),(-.8,.4,-1.9)],[(0,1,2,3),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],INK,studs=False,smooth=False)
gem(k,(0,-1.0,-1.3),(0,-3.0,-2.1),.34,W,cut='tri')
for s in (1,-1):                                                           # side jaws, swung out like shears
    J=[Vector((s*x,y,z)) for x,y,z in ((.9,.3,-.6),(2.0,-.7,-1.45),(2.1,-2.0,-2.4),(1.0,-3.0,-3.1))]; k.tube(J,[.7,.62,.48,.03],D,seg=5,studs=False,smooth=False)
    for t,l in ((1.0,.9),(1.45,1.1),(1.9,.95),(2.3,.6)): i=min(int(t),2); p=J[i].lerp(J[i+1],t-i); k.cone(p+Vector((-s*.25,-.1,.1)),p+Vector((-s*l,-.45,.25*l)),.24,W,seg=4,smooth=False)
    k.cone(J[1]+Vector((s*.3,0,.1)),J[1]+Vector((s*1.3,.7,.5)),.3,ORE,seg=4,smooth=False)
k.group(n,T(0,-2.7,11.0,rx=4))
# raptor legs
limb(k,[(1.0,1.5,4.3,1.35),(2.0,.2,3.4,1.05),(2.2,1.6,1.9,.55),(2.1,.5,.6,.45)],7,B,seg=6,smooth=False,mirror=True)
gem(k,(2.3,-.3,3.5),(2.8,-1.0,4.9),.4,[ORE,D,L],cut='tri',mirror=True)
for u,l in ((-.6,1.4),(.05,1.75),(.7,1.4)): k.tube([(2.1,.5,.55),(2.1+u*.8,-.5,.55),(2.1+u*1.4,-l-.3,.03)],[.42,.38,.02],ORE,seg=5,studs=False,smooth=False,mirror=True)
k.cone((2.1,.8,.5),(2.1,1.8,.04),.3,ORE,seg=4,mirror=True)
k.nostuds((0,-5,10.6),2.6); k.glow(GL,W); zdone(k,spots=([L,D],.3))
