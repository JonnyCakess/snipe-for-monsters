# New Year TikTok: 9:16, 164 bpm, 48 beats. Night, 3-2-1 in the scope, shot monsters become fireworks, all zones, 2027 in the sky
import cut5; from cut5 import *
from PIL import ImageFont,ImageDraw,Image
from cut import _icon
import random
END=48*B
COL=[(255,70,90),(255,205,60),(80,220,255),(120,255,110),(255,95,225),(255,150,50),(165,120,255)]
def nl(fl=0,c=(255,255,255)): # night, lit up by the fireworks
    c=np.array(c)/255; f=lambda a,k:tuple(float(x+k*fl*y) for x,y in zip(a,c))
    return dict(sun=(-.45,.6,.62),top=f((.015,.02,.11),.05),hor=f((.17,.09,.36),.16),sE=f((.42,.42,.80),.75),aE=f((.24,.23,.42),.42),fog=(70,.006,.13,.08,.28,.8),cc=(1,1,1,0,.1,.12))
_d={}
def dirs(n,seed):
    if (n,seed) not in _d: r=np.random.default_rng(seed); d=r.standard_normal((n,3)); d/=np.linalg.norm(d,axis=1)[:,None]; _d[n,seed]=(d*(.82+.18*r.random((n,1))),r.random(n))
    return _d[n,seed]
def fw(c,t,seed,R=16,n=130,life=1.7,sz=.62): # one firework, t seconds after the bang
    if t<0 or t>life: return []
    d,q=dirs(n,seed); col=COL[seed%7]; c2=COL[(seed*3+1)%7]; S=[]
    for j in range(5):
        u=max(0,t-j*.045); P=np.array(c)+d*R*(1-math.exp(-3.4*u))+[0,-5*u*u,0]; al=max(0,1-t/life)**.7*(1-j*.18)
        for i,p in enumerate(P):
            k=col if q[i]<.7 else c2; tw=1 if t<life*.55 else (.35 if (int(t*30)+i)%3 else 1.3); S.append((*p,sz*(1-j*.14)*(.55+.45*al)*tw,k[0]/255,k[1]/255,k[2]/255,al,1))
    if t<.1: S.append((*c,R*.28*(1-t/.1),col[0]/255*.5+.5,col[1]/255*.5+.5,col[2]/255*.5+.5,.7,1))
    return S
def rocket(a,b,u,sz=.5):
    a,b=np.array(a,float),np.array(b,float); S=[]
    for i in range(16):
        v=u-i*.022
        if v>0: p=a+(b-a)*(1-(1-v)**1.7); S.append((p[0]+.12*math.sin(i*5+u*60),p[1],p[2],sz*(1-i/17),1,.85-.03*i,.45-.02*i,1-i/16,1))
    return S
def _yp():
    f=ImageFont.truetype(ROOT+'/research/renderer/gui/FredokaOne-Regular.ttf',200); im=Image.new('L',(640,240)); ImageDraw.Draw(im).text((320,120),'2027',font=f,fill=255,anchor='mm',stroke_width=2); a=np.array(im)>128; e=a&~cv2.erode(a.astype(np.uint8),np.ones((15,15))).astype(bool); y,x=np.nonzero(e); r=np.random.default_rng(3); i=r.permutation(len(x)); P=[]
    G=set()
    for k in i:
        g=(x[k]//8,y[k]//8)
        if g not in G: G.add(g); P.append((x[k],y[k]))
    P=np.array(P,float); return (P-[P[:,0].mean(),P[:,1].mean()])/(np.ptp(P[:,0]))*[1,-1]
def year(c,t,W,hold=9,sz=.62):
    if t<0: return []
    P=cached('yp',_yp); e=1-math.exp(-6*t); al=min(1,max(0,(hold-t)/.6)); S=[]
    for i,(x,y) in enumerate(P):
        k=COL[1] if i%5 else (255,255,255); tw=.8+.35*math.sin(t*16+i*2.4); S.append((c[0]+x*W*e,c[1]+y*W*e+.12*math.sin(t*3+i),c[2],sz*tw*(1+.8*math.exp(-t*7)),k[0]/255,k[1]/255,k[2]/255,al,1))
    return S
def show(z,t,n0,every=.33,x=26,y0=24,y1=44,dz=-34,R=15): # an endless show behind z
    S=[]; g=0; col=(255,255,255); k=int(t/every)
    for i in range(max(-5,k-5),k+1):
        r=random.Random(i*13+n0); u=t-i*every; c=(r.uniform(-x,x),r.uniform(y0,y1),z+dz+r.uniform(-14,8)); s=(i*5+n0)%97; S+=fw(c,u,s,R*r.uniform(.75,1.15),95)
        f=math.exp(-u*5.5)
        if f>g: g=f; col=COL[s%7]
    return S,g,col
def night(fr,con=1.08): return hdr(fr,1.2,con)
HS=lambda t,z,go,k=1.25:[mon(s,(x*.92,0,z+dz+(8*t*k if go else 0)),PI,t+i*.27 if go else 0,k,'walk' if go else 'idle') for i,(s,x,dz) in enumerate(HORDE)]
def a_quiet(u,t): # quiet: they wait, one rocket goes up
    z=ZC(8); e=(0,3.2,z+30-3*u); up=sm(.35,1,u); S=[(math.sin(i*7.1)*60,30+(i*7.7)%50,z-70,.16+.1*(i%3),1,1,1,.5+.4*math.sin(t*3+i),1) for i in range(60)]
    if u>.3: S+=rocket((3,0,z-10),(0,46,z-20),(u-.3)/.7,.7)
    fr=shoot(head(look(e,(0,7+15*up,z-4)),66,nl(.12),60,40),[world('green')]+HS(t,z,0),S); return night(fr)
SC=[(24,5,1.3),(116,10,1.35),(102,14,1.35)]
def a_count(n):
    s,b,k=SC[n]
    def f(u,t):
        z=ZC(b); h_=H(s)*k; tt=t+n*.5; x=-3+6*u; e=(0,h_*.7+2,z+52); at=(x+.3*math.sin(t*9),h_*.56,z)
        S,g,c=show(z,t+.2,n*9+3,.3,20,20,30,-30,11); fr=night(shoot(head(look(e,at),31-3*u,nl(.35+.5*g,c),60,40),[world('green'),mon(s,(x,0,z),PI+.75,tt+.4,k)],S)); fr=scope(fr,540,820,505,-14*math.exp(-t*14)).copy()
        put(fr,text(str(3-n),430,(255,255,255),(255,205,60)),540,1610,1+.55*math.exp(-t*15),.05*(-1)**n); return flash(fr,.35*math.exp(-t*22))
    return f
def a_shot(u,t): # 7-8: the shot
    z=ZC(14); s=102; k=1.35; h_=H(s)*k; bz=z+60-56*u**1.2; bp=np.array([0,h_*.5,bz]); e=bp+[2.2,1.4,7]
    S=[(*(bp+[0,0,1.5+i*.7]),.6*(1-i/20),1,.65-.022*i,.2,.6*(1-i/18),1) for i in range(18)]
    fr=shoot(head(look(e,(0,h_*.52,z),.12),76,nl(.3),60,40),[world('green'),mon(s,(0,0,z),PI,.5+t*.3,k),inst(cached('bul',bullet),bp,rot(0,0,t*26),.75)],S); return flash(night(zblur(fr,.03)),.9*math.exp(-t*18),(255,240,200))
def launch(s,z,t,T,top,k,x=0,spin=6): # the hit monster goes up like a rocket and bangs at T
    h_=H(s)*k; I=[]; S=[]
    if t<T:
        q=t/T; y=top*(1-(1-q)**1.8); I=[mon(s,(x,y,z),PI+t*spin,.4+t*2,k)]
        for i in range(26): r=random.Random(i+int(t*30)*31); v=y-i*1.1; S.append((x+r.uniform(-1,1)*(.4+i*.07),v,z+r.uniform(-1,1)*(.4+i*.05),1.0*(1-i/30),1,.8-.02*i,.3,.9*(1-i/27),1)) if v>-2 else None
        S+=burst((x,h_*.4,z+2),t+.02,60,26,[(255,214,60),(255,255,255),(255,96,64)],4,.6)
    return I,S
def a_up(u,t): # 8-12: up it goes, bang, 2027
    z=ZC(14); T=2*B; top=44; I,S=launch(102,z,t,T,top,1.35); q=min(1,t/T); g=.25*q; c=(255,190,90); y=top*(1-(1-q)**1.8)
    if t>=T: v=t-T; S+=fw((0,top+6,z),v,1,26,260,2.2,.8)+fw((0,top+6,z),v,4,15,120,1.5,.7)+year((0,top+4,z+2),v-.06,38,9,.95); g=.35+1.1*math.exp(-v*4); c=COL[1]
    ey=3+10*q; sx,sy=shake(t,.5*math.exp(-t*6)+(.6*math.exp(-(t-T)*7) if t>=T else 0)); e=(3*(1-q)+sx,ey+sy,z+34+24*sm(.2,1,q)); at=(0,7+(y-2)*min(1,q*1.1),z)
    fr=night(zblur(shoot(head(look(e,at,.05*math.sin(t*3)),74,nl(g,c),60,40),[world('green')]+I,S),.02*math.exp(-(t%(2*B))*7))); return flash(fr,.9*math.exp(-t*14) if t<T else .8*math.exp(-(t-T)*11),(255,240,210))
def a_party(u,t): # 12-16: they walk at you, the sky explodes
    z=ZC(8); k=1.25; zz=z+8*t*k; S,g,c=show(zz,t+.7,21,.2,24,24,56,-40,22); sx,sy=shake(t,.22*math.exp(-(t/B%1)*5)); e=(3*math.sin(t*1.4)+sx,3.6+sy,zz+27)
    return night(zblur(flash(shoot(head(look(e,(0,11,zz-4),.05*math.sin(t*2)),84,nl(.35+.8*g,c),60,40),[world('green')]+HS(t,z,1),S),max(0,.6-u*7)),.02*math.exp(-(t/B%1)*8)))
LS=[(34,4,1.5,-1),(71,8,1.4,1),(98,12,1.6,-1),(24,17,1.5,1)]
def a_star(n): # 2 beats each: walks - bang - firework
    s,b,k,sd=LS[n]
    def f(u,t):
        z=ZC(b); T0=.75*B; h_=H(s)*k; S=[]; I=[]; g=.25; c=COL[(n*2)%7]; p=np.array([0,0,z+8*k*min(t,T0)])
        if t<T0: I=[mon(s,p,PI-sd*.45,t+.6+n,k)]; pr=t/T0; e=np.array([sd*(h_*.8),h_*.28,p[2]+h_*1.75]); at=(0,h_*.52,p[2]); fov=66-5*pr; fl=.5*math.exp(-t*18)
        else:
            v=t-T0; T=.5*B; I,S=launch(s,p[2],v,T,34,k,0,9*sd); y=34*(1-(1-min(1,v/T))**1.8); e=np.array([sd*5,3,p[2]+36.]); at=(0,h_*.5+(y)*.85,p[2]); fov=78; fl=.8*math.exp(-v*20)
            if v>=T: w=v-T; S=fw((0,40,p[2]),w,n*2+1,30,300,1.6,.9)+fw((-13,30,p[2]-8),w-.08,n+3,13,90,1.4)+fw((13,33,p[2]-8),w-.14,n+5,13,90,1.4); g=.3+1.2*math.exp(-w*5); fl=.55*math.exp(-w*16)
        S2,g2,_=show(p[2],t+n,n*7,.3,28,26,62,-60,17); fr=shoot(head(look(e,at,sd*.05),fov,nl(max(g,.2+.4*g2),c),60,40),[world('green')]+I,S+S2); return flash(night(zblur(fr,.02*math.exp(-t*9))),fl,(255,245,215))
    return f
def a_fly(u,t): # 24-36: over all 18 zones by night, a firework over every zone
    b=t/B; q=u*u*(3-2*u)*.35+u*.65; Z0=-20; Z1=ZC(17)+44; ez=Z0+(Z1-Z0)*q; I=[world('green')]; n=int((50-ez)/110); S=[]; g=0; c=COL[0]
    for i in range(max(0,n-1),min(18,n+4)):
        for j,sd in((4,1),(7,-1)):
            s=i*8+j; sd*=(-1)**i; h_=H(s); k=min(2.3,15/h_) if j==4 else min(1.9,12/h_); I.append(mon(s,(sd*(11.5 if j==4 else 12.5),0,ZC(i)+(6 if j==4 else -26)),PI-sd*.3,t+i*.4,k))
        for j,xx in enumerate((-19,17,0)):
            zz=ZC(i)-22*j; d=ez-zz; w=(118-d)/ (abs(Z1-Z0)/(18*1.5*B)*1.5) # bangs when it is 118 studs ahead
            if 0<=w<1.6:
                S+=fw((xx,(21,25,33)[j],zz),w,i*3+j,16 if j<2 else 21,95,1.5,.75); f=math.exp(-w*5)
                if f>g: g=f; c=COL[(i*3+j)%7]
    x=4.5*math.sin(b*.9); y=9+2.5*math.sin(b*.7+1); e=np.array([x,y,ez]); at=np.array([4.5*math.sin(b*.9+.7),y+7,ez-40]); p=b%1
    return night(zblur(shoot(head(look(e,at,.14*math.cos(b*.9)),84+4*math.exp(-p*6),nl(.4+.8*g,c),90,60),I,S),.012+.018*math.exp(-p*7)))
def a_end(u,t): # 36-48: everybody, 2027, then the name
    z=ZC(1)-20; k=1.3; zz=z+8*t*k; S,g,c=show(zz,t+.3,40,.17 if t<6*B else .26,27,28,66,-46,20); late=sm(5.4*B,6.4*B,t); e=(-5+7*u,7,zz+40); S+=year((0,40,zz-14),t-.05,37,6*B,.95); sx,sy=shake(t,.18*math.exp(-(t/B%1)*5))
    fr=shoot(head(look((e[0]+sx,e[1]+sy,e[2]),(0,19-6*late,zz-6)),82,nl(.4+.7*g,c),70,50),[world('green')]+[mon(s,(x,0,z+dz+8*t*k),PI,t+i*.27,k) for i,(s,x,dz) in enumerate(HORDE)],S); return night(zblur(flash(fr,max(0,.9-t*4)),.02*math.exp(-(t/B%1)*8)))
SH=[(0,4,a_quiet)]+[(4+i,5+i,a_count(i)) for i in range(3)]+[(7,8,a_shot),(8,12,a_up),(12,16,a_party)]+[(16+2*i,18+2*i,a_star(i)) for i in range(4)]+[(24,36,a_fly),(36,48,a_end)]
def frame(t):
    new_frame(); b=t/B+1e-6
    for a,z,f in SH:
        if a<=b<z or z==48 and b>=48: break
    fr=f(min(1,(b-a)/(z-a)),t-a*B).copy()
    if b>=42.2: title(fr,'SNIPE FOR\nMONSTERS',(b-42.2)*B+.03,400,230,(255,255,255),(255,214,60),maxw=980)
    if b>=42.9: put(fr,_icon(),540,1080,1.05*pop((b-42.9)*B))
    return fr
if __name__=='__main__':
    ids=sorted({s for s,_,_ in HORDE}|{34,71,98,24,116,102}|{i*8+j for i in range(18) for j in(4,7)}); sim(ids,'walk'); sim([s for s,_,_ in HORDE],'idle')
    if sys.argv[1]=='render':
        setss(1.25); tm=time.time(); o='/tmp/film/n6.tmp.mp4'; st=int(sys.argv[2]) if len(sys.argv)>2 else 0
        P=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','1080x1920','-r','30','-i','-','-c:v','libx264','-crf','18','-preset','veryfast','-pix_fmt','yuv420p','-vf','scale=out_color_matrix=bt709','-color_primaries','bt709','-color_trc','bt709','-colorspace','bt709',o],stdin=subprocess.PIPE)
        for i in range(st,round(END*30)):
            P.stdin.write(frame(i/30).tobytes())
            if i%60==0: print(i,int(time.time()-tm),flush=True)
        P.stdin.close(); assert P.wait()==0; os.rename(o,'/tmp/film/n6.mp4'); print('done')
    else:
        setss(1); ims=[]
        for a in sys.argv[2:]: tm=time.time(); ims.append(cv2.resize(frame(float(a)*B),(270,480),interpolation=cv2.INTER_AREA)); print(a,round(time.time()-tm,2))
        while len(ims)%8: ims.append(ims[0]*0)
        cv2.imwrite('/tmp/film/t6.jpg',np.vstack([np.hstack(ims[i:i+8]) for i in range(0,len(ims),8)])[:,:,::-1],[1,88])
