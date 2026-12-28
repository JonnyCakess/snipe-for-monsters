import sys; sys.path.insert(0,'/tmp/thumb'); from kit import *
FINAL='final' in sys.argv; n=20 if FINAL else 16
x0,x1=860,640          # split line: x at the top, x at the bottom
# ---- left
scene(FINAL,samples=n); camera((0,-13,3.4),(0,0,3.2),lens=36,centre_px=345,focus=(0,0,3),fstop=.6)
a=avatar('noob',at=(-.55,0,0),yaw=20,face='scared',look=(.55,.5),scale=.82,pose=dict(rarm=(-.55,-1,-.15),larm=(.12,-.35,-1),head=(4,-5,0),lean=(6,0)))
w=water_pistol(a.hand('R')+V((0,-.1,.15)),(.14,-.05,1),1.05); e=egg((1.25,-.9,0),.36,'#e9e2d2','#8d8f96'); gr=ground('#4a545e',studs='#56616c',area=(-12,8,-8,18),rough=.12)
P=[prop('Z12_Tombstone',(-3.6,7,0),15,3.4),prop('Z13_CharStump',(2.6,9,0),0,4.4)]
key((-6,-9,10),(-1,0,3),'#f2f4f0',1300,5); key((3,6,7),(-1,0,3),'#a9c8ea',900,3); sky('#8496aa',.4)
L1=render([a,w,e]); L0=render([gr,P])
A1=backdrop('#1d2530','#5d6b7a','#8995a0',centre=(400,300),clouds=1,seed=4); A1=over(A1,L0); A1=smoke(A1,'#7c8a98',.55,430,6); A1=rain(A1,n=420,k=.55,x1=1000); A1=over(A1,L1); A1=over(A1,rim(L1,'#e8f2ff',3,1.0)); A1=rain(A1,n=70,k=.4,x1=1000,seed=8,length=95)
A1=finish(A1,1.0,sat=1.08,contrast=1.05,vignette=.3)
# ---- right
scene(FINAL,samples=n); camera((0,-15.5,3.6),(0,0,5.75),lens=30,centre_px=1235,focus=(0,-1,6),fstop=.7)
K=avatar('king',at=(0,-1.4,.95),yaw=-10,face='happy',look=(-.15,0),head=1.38,scale=1.12,pose=dict(rarm=(-.8,-.25,.75),larm=(.85,-.45,.35),rleg=(-.16,-.1,-1),lleg=(.3,-.2,-1),head=(-5,-5,0),lean=(-4,0)))
g=gun('Solar_Lance',K.hand('L'),aim=(.42,-.12,1),scale=.5); recolor(g.obj,'#ffb41a')
pile=cash_pile((0,-.6,-.2),5.6,3.4,2.3,190 if FINAL else 110,s=1.12); fly=[]; r=random.Random(5)
for X,Z in((-4.4,7.6),(-3.5,4.9),(3.1,3.6),(5.3,9.6),(6.3,5.6),(-5.2,10.2),(3.4,10.6)): fly+=cash((X,r.uniform(-2.5,0),Z),[r.uniform(0,360) for _ in range(3)],.9)
for k in range(26): u,t=r.uniform(-4.6,5.4),r.uniform(-3.8,-1); fly+=coin((u,t,.35+1.9*max(0,1-(u/5.6)**2)*(1+t/4.4)),(r.uniform(20,90),r.uniform(-40,40),r.uniform(0,180)),1)
E1=[egg((-2.9,-3.4,1.0),.62,'#ff4fd0','#ffe14a',(0,-14,0)),egg((4.3,-3.2,1.0),.66,'#28d7ff','#7a2cff',(0,12,0))]
ms=[monster('S102',(-5.6,8,-.5),16,12.5,dict(Jaw=(26,0,0),Head=(-6,0,0)),1.2,jaw_fill=True),monster('S024',(7.4,8.5,-.5),-20,12.5,dict(Head=(4,0,0)),.8,jaw_fill=True)]
gr=ground('#7a2ad0',studs='#8d3be6',area=(-20,20,-9,26))
key((-5,-13,11),(0,-1,5),'#fff4e0',1050,4); key((-8,4,9),(0,-1,5),'#ff2fd0',1700,3); key((8,4,9),(0,-1,5),'#ffb020',1700,3)
key((0,-6,16),(0,10,8),'#ffe0ff',2300,7); key((-14,18,14),(-5,9,8),'#ff7a10',4500,5); key((14,18,14),(6,9,8),'#25d0ff',4500,5); sky('#a060ff',.35)
Lm=render(ms); Lg=render(gr); Lp=render([pile,fly,E1]); Lk=render([K,g])
Lpk=render([pile,fly,E1,K,g])     # true overlap of king and cash
B=backdrop('#2a0cb0','#c0209a','#ff8a1a',centre=(1190,470),rays=.3,ray_color='#ffd24a',glow='#ffb030',glow_r=380,n=16)
B=over(B,Lg); B=halo(B,Lm,'#ff50d0',40,.6); B=over(B,Lm,1); B=over(B,rim(Lm,'#ffc0ff',3,1.0)); B=smoke(B,'#7a1a9a',.3,620,2)
x,y=grid(); B=B+(np.exp(-(((x-1190)/330)**2+((y-430)/330)**2))*.1)[...,None]*np.array(lin('#ffc23a'))
B=over(B,Lpk); B=over(B,rim(Lk,'#fff6d0',4,1.6)*(1-Lpk[...,3:]))
B=sparks(B,(1190,400),'#ffe680',70,1000,6,k=6)
B=finish(B,1.0,vignette=.15)
# ---- join
x,y=grid(); d=x-(x0+(x1-x0)*y/1080); m=((d*u_()+.5).clip(0,1))[...,None]; o=A1*(1-m)+B*m; sh=np.exp(-((d+14).clip(None,0)/26)**2)[...,None]*.45*(1-m); o=o*(1-sh); l=(((9-np.abs(d))*u_()+.5).clip(0,1))[...,None]; o=o*(1-l)+255*l; o=o.astype(np.uint8)
o=text(o,'DAY 1',(395,120),165,('#ffffff','#b9c6d4'),tilt=4); o=text(o,'DAY 100',(1290,104),185,('#fff36a','#ff9a00'),stroke='#3a0620',tilt=-4)
save(o,'/tmp/thumb/out/2_day1_day100.png' if FINAL else TMP+'/s2.png')
