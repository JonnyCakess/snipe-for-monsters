from helpers_event import *
m=E('S146_Gingerghoul'); k=m.k
B,D,IC,PK='#a8602a','#6e3a16','#fff3e4','#ff4f9a'
F=('-y','+y')
def arc(cx,cz,r,a0,a1,n): return [(cx+r*math.cos(math.radians(a0+(a1-a0)*i/n)),cz+r*math.sin(math.radians(a0+(a1-a0)*i/n))) for i in range(n+1)]
# flat cookie: legs, body, head
body=[(-1.5,2.6),(-1.75,4.2),(-1.35,5.6),(1.35,5.6),(1.75,4.2),(1.5,2.6)]
k.slab(body,1.5,B,bevel=.3,only=F); k.slab(arc(0,7.4,2.25,-62,242,22),1.6,B,bevel=.32,only=F)
for sx in (1,-1): k.slab([(sx*.25,3.0),(sx*1.55,3.0),(sx*2.15,1.2)]+[(sx*(1.45+.85*math.cos(t)),.85+.85*math.sin(t)) for t in (.2,-.5,-1.2,-1.9,-2.6)]+[(sx*.55,1.4)],1.5,B,bevel=.28,only=F)
# left arm with claw hand, right arm bitten off with a candy cane hook
k.slab([(-1.2,5.4),(-2.6,4.9),(-3.7,3.9),(-4.1,3.0),(-3.2,2.6),(-2.6,3.4),(-1.4,4.1)],1.35,B,bevel=.26,only=F)
for dx in (-.55,0,.55): m.cone((-3.65+dx,-.35,2.85),(-3.75+dx*1.6,-1.0,1.5),.24,D,mid=(-3.7+dx*1.4,-.9,2.2))
k.slab([(1.2,5.4),(2.4,5.2),(2.75,4.7),(2.45,4.55),(2.6,4.2),(2.2,4.05),(1.4,4.0)],1.35,B,bevel=.2,only=F)
m.candy([(2.2,0,4.65),(3.4,-.2,4.5),(4.2,-.5,3.6),(4.0,-1.1,2.5),(3.2,-1.4,2.2),(2.75,-1.5,2.9)],.33,n=2); m.cone((2.75,-1.5,2.85),(2.8,-1.6,3.7),.3,'#f7f3ee')
# bite out of the head: crumbs + dark inside
for x,z,r in ((1.75,8.95,.62),(2.25,8.2,.5),(1.15,9.4,.45)): k.blob((r*2,1.75,r*2),D,e=.9,nu=14,nv=8,at=(x,0,z),studs=False)
# icing: cracked zigzag seams, X eye
z=lambda pts,r=.13,c=IC: k.tube([(x,-.92 if abs(x)<9 else 0,q) for x,q in pts],[r]*len(pts),c,seg=7,studs=False)
z([(-1.9,.75),(-1.5,1.05),(-1.1,.7),(-.75,1.05)]); z([(1.9,.75),(1.5,1.05),(1.1,.7),(.75,1.05)]); z([(-3.7,3.3),(-3.3,3.7),(-3.05,3.3),(-2.6,3.9)])
m.eye(-.95,-.92,7.95,1.05,.62,'#ffd23a') if False else None
k.blob((1.5,.4,1.15),INK,e=.9,nu=16,nv=8,at=(-.95,-.8,7.95),rot=(0,20,0),studs=False); k.blob((1.05,.25,.65),'#ff3b2e',e=.95,nu=14,nv=8,at=(-.93,-.98,7.92),rot=(0,20,0),studs=False); k.blob((.16,.12,.6),INK,e=1,nu=8,nv=6,at=(-.88,-1.12,7.92),studs=False)
for a in ((.45,8.35,1.35,7.5),(1.35,8.35,.45,7.5)): z([(a[0],a[1]),(a[2],a[3])],.17)
for sx in (1,-1): k.tube([(sx*1.65,-.95,8.95 if sx<0 else 8.75),(sx*.35,-1.05,8.45)],[.2,.2],IC,seg=7,studs=False)
# jagged sewn grin
k.blob((3.2,.5,1.25),INK,e=.6,nu=22,nv=8,at=(0,-.72,6.35),studs=False); m.teeth(2.8,-.98,6.95,5.8,8,.6,.19,'#fff7ea'); k.nostuds((0,-.8,6.4),1.6); k.nostuds((-.95,-.8,7.9),.9); k.nostuds((.9,-.8,7.9),.8)
# gumdrops, cracks, bow
for q,c in ((5.0,PK),(4.15,'#39d06a'),(3.3,'#ffb02e')): k.blob((.75,.6,.75),c,e=.95,nu=12,nv=8,at=(0,-.9,q),studs=False)
for P in ([(1.35,4.9),(.9,4.5),(1.3,4.1),(.95,3.6)],[(-1.4,3.9),(-1.0,3.5),(-1.35,3.1)]): z(P,.09,D)
m.cone((-1.6,0,9.0),(-2.5,-.1,10.3),.42,'#f7f3ee',mid=(-2.3,-.05,9.5)); m.cone((.3,0,9.5),(.6,-.1,10.7),.4,RED)
m.done()
