import cut; from cut import *
X=[max(range(b*8+1,b*8+9),key=lambda s:RAR[s-1]) for b in range(18)]; X[17]=144
Z18=np.array([0,0,-1945.]); BIG=30
def boss18(t,pos=Z18,dark=1,k=1,yaw=0,emis=0,w=1):
    m=monster(144); s=BIG/m[1][1]*k; b=math.sin(t*5)*.02
    return inst(m,tuple(pos),rot(PI+yaw,0,b),(s*w,s*(2-w)*(1+b),s*w),tint=(.01,.01,.04,1) if dark else None,emis=emis)
def bar(fr,n,u=1): # 18 bricks: how far we are
    for i in range(18):
        x=70+i*53; c=(255,190,40) if i<n else (40,36,80); k=8*math.exp(-u*14) if i==n-1 else 0
        cv2.rectangle(fr,(int(x-4-k),int(150-4-k)),(int(x+44+4+k),int(150+34+4+k)),(16,12,44),-1); cv2.rectangle(fr,(int(x-k),int(150-k)),(int(x+44+k),int(150+34+k)),c,-1)
    return fr
def dark(fr,a=.35): return (fr*np.array([1-a*.8,1-a,1-a*.35])).astype(np.uint8)
def lair(t,fov,at,eye=(0,13,-1868),**kw): return dark(grade(shoot(head(look(eye,at),fov,'dusk',110,80),[world('green'),boss18(t,**kw)],[(p_[0],p_[1]+24.4*kw.get('k',1),p_[2]+5.5,3.4+.7*math.sin(t*9),1,.08,.25,.95,1) for p_ in [kw.get('pos',Z18)]])))
def hook2(t): # 2.4: the question. The first frame already shows it
    z=sm(0,1.7,t); j=t-1.95; e=np.array([math.sin(t*2)*.8,13,-1868.]); pos=Z18+[0,0,max(0,j)*70]
    fr=lair(t,50-20*z,(math.sin(t*2.3)*1.2,10+7*z,-1945+max(0,j)*70),e,pos=pos,k=1+.12*max(0,math.cos(t*2*PI/.8))**8)
    fr=scope(fr,recoil=math.sin(t*3)*6); title(fr,'WHAT IS HIDING IN',t+.5,190,104); title(fr,'ZONE 18?',t+.4,330,215,*RED,ink=(80,5,20)); title(fr,'WAIT FOR IT...',t-.8,1600,110,*GOLD,ink=(90,30,0))
    return flash(zblur(fr,.12*sm(2.1,2.4,t)),sm(2.28,2.4,t))
def zone(b,d):
    s=X[b]; m=monster(s); H_=m[1][1]; k=max(1.,11/max(H_,m[1][0]*.85)); H_*=k; z0=-b*110-66.; sd=1 if b%2 else -1; hit=d*.42; col=hx(CFGR[RAR[s-1]-1][1]); col=tuple(min(255,int(x*.55+115)) for x in col); g=tuple(min(255,int(x*.5+125)) for x in GROUND[b]) if b<17 else GOLD[0]
    def f(t):
        u=t-hit; q=t/d; p=np.array([0,0,z0+7*min(t,hit)/hit]); e=np.array([sd*(9-10*q),5+3*q,z0+30-3*q]); e[:2]+=shake(u,.9*math.exp(-u*9)) if u>0 else 0
        y=0;yaw=sd*.35*(1-q);w=1+.03*math.sin(t*16);em=0;sp=[]
        if u>0: y=26*u*(1-u*1.1); yaw+=5*u; w=1+.5*math.exp(-u*12)*math.cos(u*30); em=.9*math.exp(-u*11); p[2]-=14*u; sp=burst(p+[0,H_*.55,3],u,70,46,[(255,220,70),(255,120,40),(255,255,255),col],seed=b,size=.55)
        fr=shoot(head(look(e,(0,H_*.52+y*.5,z0),sd*(.07-.12*q)),66-8*q,'day' if b<12 else 'dusk',70,40),[world('green'),inst(m,(p[0],max(0,y),p[2]),rot(PI+yaw),(k*w,k*(2-w),k*w),emis=em)],sp); fr=grade(zblur(fr,.05*math.exp(-t*14)),.25)
        bar(fr,b+1,t); title(fr,'ZONE %d'%(b+1),t+.05,300,190,ink=(20,14,60)); title(fr,ZONES[b].upper(),t+.03,440,100,g)
        title(fr,SPN[s-1].upper(),t,1500,120,tilt=.02*sd); title(fr,CFGR[RAR[s-1]-1][0].upper(),t,1620,90,col,tilt=.02*sd)
        return flash(fr,.3*(1-sm(0,.09,u)) if u>0 else 0,(255,250,225))
    return f
def final(t): # 4.0
    if t<.8:
        fr=scope(lair(t,40-14*t,(0,17,-1945)),recoil=0); bar(fr,18,t); title(fr,'ZONE 18',t,330,215,*RED,ink=(80,5,20)); return flash(fr,1-sm(0,.1,t))
    if t<1.8:
        u=(t-.8); f=.5*u+.5*u**4; b=np.array([3,13,-1862.])*(1-f)+np.array([0,17,-1934.])*f; e=b+[2.6-2*u,1.8,10-4*u]; sp=[(*(b+[0,0,1.7+i*.36]),.42*(1-i/14),1,.62-.03*i,.18,.42*(1-i/12),1) for i in range(12)]
        fr=shoot(head(look(e,b*.7+np.array([0,16,-1945.])*.3,.12*math.sin(u*4)),74-14*u,'dusk',110,80),[world('green'),boss18(t),inst(cached('bul',bullet),b,rot(.03,0,t*22),.9)],sp)
        return flash(dark(grade(zblur(fr,.02+.03*u))),max(1-sm(0,.1,u),sm(.93,1,u)),(255,250,225))
    u=t-1.8; an=-.6+u*.45; r=58-16*sm(0,.35,u)+9*sm(.5,1.8,u); sk=shake(u,2.2*math.exp(-u*4)); w=1+.35*math.exp(-u*6)*math.cos(u*22); lunge=7*math.exp(-((u-.75)/.18)**2); c=hx(CFGR[RAR[143]-1][1]); c=tuple(min(255,int(x*.5+125)) for x in c)
    e=Z18+[math.sin(an)*r+sk[0],9+sk[1],math.cos(an)*r]; pos=Z18+np.array([math.sin(an),0,math.cos(an)])*lunge
    sp=burst(Z18+[0,16,6],u,220,60,[(255,220,70),(255,120,40),(255,255,255),c],size=.9)+[(*(Z18+[0,16,-8]),34,1,.8,.5,.8*math.exp(-u*3),1)]
    fr=grade(shoot(head(look(e,Z18+[0,15,0],.05*math.sin(u*3)),62,'day',110,60),[world('green'),boss18(t,pos,0,1+.02*lunge,an,math.exp(-u*7)*.9,w)],sp),.3)
    bar(fr,18); title(fr,SPN[143].upper(),u-.2,350,170,*GOLD,ink=(90,30,0)); title(fr,CFGR[RAR[143]-1][0].upper(),u-.45,500,120,c); title(fr,'CAN YOU CATCH IT?',u-.9,1560,110)
    return flash(fr,1-sm(0,.22,u))
G=[(0,(.8,.4,.4,.4,.8)),(5,(.8,.4,.4,.4,.8)),(10,(.8,.4,.4,.8)),(14,(.8,.4,.8))]
CUT2=[('hook2',hook2,2.4),('final',final,4.0)]
def grp(b0,ds):
    fs=[(zone(b0+i,d),d) for i,d in enumerate(ds)]
    def f(t):
        for g,d in fs:
            if t<d-1e-6: return g(max(0,t))
            t-=d
        return fs[-1][0](fs[-1][1]-.01)
    return f,sum(ds)
for i,(b0,ds) in enumerate(G): f,d=grp(b0,ds); CUT2.append(('z%d'%i,f,d))
cut.CUT=CUT2
if __name__=='__main__':
    src=open('/tmp/film/cut.py').read(); i=src.index("if __name__"); g=dict(globals()); g['CUT']=CUT2; exec(src[i:],g)
