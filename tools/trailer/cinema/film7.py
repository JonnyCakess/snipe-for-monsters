# "Shoot A Monster" cinema trailer after the user's example: 118 bpm, calm story, drop on the shot, one light per zone
from base7 import *
BT=60/118; END=58*BT; Y0=12.2; GUN='Blazewing'
_w=cut.worlds()['green'] if hasattr(cut,'worlds') else eng.worlds()['green']
def _world(drop):
    a=_w; c=(a[:,0:3]+a[:,3:6]+a[:,6:9])/3; k=np.zeros(len(a),bool)
    for x0,x1,y0,z0,z1 in drop: k|=(c[:,0]>x0)&(c[:,0]<x1)&(c[:,1]>y0)&(c[:,1]<60)&(c[:,2]>z0)&(c[:,2]<z1)
    return a[~k]
W0=None
def wd():
    global W0
    if W0 is None: W0=add_mesh(_world([(-14,14,12.35,6.5,19),(57,65,12.5,32,40.5),(-40,60,12.6,17,33.5),(57,65,12.45,46.5,51.5)]))
    return inst(W0)
AIM=dict(aR=(1.5,-.12,0),aL=(1.42,-.62,0),gp=(-.25,-1.75,-.2),gr=(0,-PI/2,0),gk=.58)
CAR=dict(aR=(.95,-.2,0),aL=(.12,0,-.04),gp=(-.2,-1.35,-.35),gr=(.25,.55-PI/2+.9,.0),gk=.58)
def mixp(a,b,u): return {k:(tuple(x+(y-x)*u for x,y in zip(a[k],b[k])) if isinstance(a[k],tuple) else a[k]+(b[k]-a[k])*u) for k in a}
def dust(c,t,n,r,col=(1,.95,.8),s=.05,seed=3): # slow bits in the air
    q=random.Random(seed); return [(c[0]+q.uniform(-r,r)+math.sin(t*.7+i)*.4,c[1]+q.uniform(-r*.4,r*.4)+math.sin(t*.5+i*2)*.3,c[2]+q.uniform(-r,r),s*q.uniform(.5,1.6),*col,.55+.4*math.sin(t*3+i*1.7),1) for i in range(n)]
def lane(t,zs=(0,1,2,3),k=1.35): # monsters walking across the lane
    I=[]
    for i in zs:
        for j,(s,dz) in enumerate(((i*8+4,10),(i*8+7,-28))): x=((t*5*(1+.2*j)+i*13+j*17)%44)-22; sd=1 if (i+j)%2 else -1; I.append(mon(s,(x*sd,0,ZC(i)+dz),-PI/2*sd,t+i*.4+j,min(1.9,11/H(s))))
    return I
def s1(u,t): # the gun, close, then away from it
    q=sm(0,1,u)*.6+u*.4; p=np.array([0,16.6+.12*math.sin(t*2),3]); e=np.array([1.2-1.2*q,16.4+1.1*q,9.6+7.5*q]); d=np.linalg.norm(e-p); G=inst(gun(GUN),p,rot(1.05+t*.42,.10,0),.8)
    sp=dust(p,t,26,3.4,(1,.8,.35),.07); return look7(shoot7(head7(e,p+[.5*q,-.2,0],46,'day'),[wd(),G]+lane(t),sp,d,11))
def s2(u,t): # the player over the lane, camera rises over his head
    q=sm(0,1,u); I,_=hero((0,Y0,3.2),0,t,g=GUN,**CAR); e=np.array([1.6*(1-q),16.6+11*q,13.5-4*q]); at=np.array([0,16.2-9*q,-14-40*q]); return look7(shoot7(head7(e,at,58,'day'),[wd()]+I+lane(t+3),dust((0,18,0),t,20,9),11+30*q,9*(1-q)+2))
def dummy(): return glb(ROOT+'/models/dummies/Dragon_Dummy.glb',7.2)
def s3(u,t): # training
    b=t/BT; k=b%1; sh=math.exp(-k*7) if b>.0 else 0; P=dict(AIM); P['aR']=(1.5+.16*sh,-.12,0); I,G=hero((61,Y0,52.4),0,t,g=GUN,lean=-.05*sh,**P); D=np.array([61,Y0,38.]); mz=(G@np.array([0,.1,-4.6*1,1]))[:3] if G is not None else D
    mz=np.array([62.25,15.75,47.7]); I.append(inst(dummy(),D,rot(PI+.12*sh*math.sin(k*40),-.22*sh,0),(1+.05*sh,1-.06*sh,1+.05*sh),emis=.45*math.exp(-k*16)))
    S=burst((61.2,16.4,39.2),k*BT+.02,46,17,[(255,214,60),(255,255,255),(255,110,50)],int(b)+2,.24,life=.5)
    if k<.22: S+=[(*mz,1.5*(1-k/.22),1,.8,.35,.95,1),(*mz,.7*(1-k/.22),1,1,1,1,1)]; f=k/.22; S+=[(*(mz+(np.array([61.2,16.4,39.6])-mz)*min(1,f+i*.03)),.32-.01*i,1,.75,.25,.8,1) for i in range(14)]
    e=np.array([73.5-2.4*u,14.6+.5*u,48.6-2.2*u]); return look7(shoot7(head7(e,(61,15.5,45.4),54,'lobby'),[wd()]+I,S+dust((62,17,46),t,16,7),12,8),1.14)
ROW=['Blazewing','Moonmaw','Saucer_Snatcher','Void_Gobbler','Tidal_Bubbler','Frostbite_Fang','Thunderpuff']
def s4(u,t): # all the guns in a row
    q=u*.75+.25*sm(0,1,u); x=-20+31*q; e=np.array([x-3.2,17.3,12.6]); I=[]; best=9
    for i,g in enumerate(ROW): p=np.array([-19+i*7.4,16.6+.18*math.sin(t*2.2+i),2.8]); I.append(inst(gun(g),p,rot(1.15+.35*math.sin(t*1.2+i),.08,0),.66))
    return look7(shoot7(head7(e,(x+4.2,16.4,2),48,'day',.03),[wd()]+I,dust((x+3,17,3),t,34,8,(1,.85,.5),.06),11.4,12))
def s5(u,t): # gun shop
    p=np.array([-62.2,16.5+.1*math.sin(t*2.4),51.5]); e=np.array([-67.5+5*u,16.0,42.6+1.8*u]); I=[inst(gun('Void_Gobbler'),p,rot(.9+t*1.1,.1,0),.62)]; d=np.linalg.norm(p-e); return look7(shoot7(head7(e,p+[.2,.5,0],46,'lobby',-.03+.06*u),[wd()]+I,dust(p,t,30,3,(.75,.5,1),.07),d,9),1.16)
def s6(u,t): # he walks up to the lane
    z=33-7.2*t; I,_=hero((0,Y0,z),0,t,1,g=GUN,mood='smirk',hd=(.05*math.sin(t),-.04),**CAR); e=np.array([-3.2+2.2*u,14.0+.5*u,z-6.6]); at=(0.2,16.1,z); return look7(shoot7(head7(e,at,50,'lobby'),[wd()]+I,dust((0,17,z-1),t,18,5),6.9,13))
def s7(u,t): # around him, he lifts the gun
    T=4*BT; z=16-12.4*sm(0,.62,u); w=1-sm(.5,.66,u); a=PI*(1-sm(.0,.72,u))*.92; r=8.2-1.2*u; q=sm(.55,.78,u); I,_=hero((0,Y0,z),0,t,w,g=GUN,**mixp(CAR,AIM,q)); e=np.array([r*math.sin(a)*1.0+1.9*q,15.2+1.5*q,z+r*math.cos(a)]); at=np.array([.2,16.2-.5*q,z-7*q]); f=.0
    return look7(shoot7(head7(e,at,54-8*sm(.7,1,u),'day'),[wd()]+I+lane(t+7),dust((0,17,z),t,18,6),r,9*(1-.6*q)))
def _beam():
    a=rbox(.045,.045,1,'ffc84a',.01); a[:,12]=.6; a[:,13]=2; return add_mesh(a)
def bul(b,li,e0,e1,seed=1,x=0,y=5.5,fov=66,sp=74,mons=True): # the bullet through zone b, camera beside it
    def f(u,t):
        L_=t*sp; z=ZC(b)+44-L_; p=np.array([x+1.2*math.sin(t*3+seed),y+.5*math.sin(t*4+seed),z]); q=u; e=p+np.array(e0)*(1-q)+np.array(e1)*q; sx,sy=shake(t+seed,.10); e=e+[sx,sy,0]; e[1]=max(1.2,e[1])
        I=[wd(),inst(cached('bul',bullet),p,rot(0,0,t*24),.72)]; r=random.Random(seed); S=[]
        for i in range(7): a=r.uniform(0,6.28); rr=r.uniform(.45,1.0); l=r.uniform(9,26); I.append(inst(cached('beam',_beam),p+[rr*math.cos(a+t*3),rr*math.sin(a+t*3),1.2+l/2],None,(1,1,l)))
        S+=[(*(p+[0,0,1.3+i*.75]),.78*(1-i/34),1,.62-.012*i,.18,.42*(1-i/30),1) for i in range(28)]
        S+=[(*(p+[0,0,-1.4]),1.5,1,.8,.4,.35,1)]
        if mons:
            for j,(s,dz) in enumerate(((b*8+4,-6),(b*8+7,24),(b*8+8,-60))): sd=(-1)**(j+seed); s=min(s,144); I.append(mon(s,(sd*(10.5+2*j),0,ZC(b)+dz),PI-sd*.5,t+j,min(1.8,11/H(s))))
        return look7(zb(shoot7(head7(e,p+[0,.2,-2.5-4*q],fov,li,.05*math.sin(t*2+seed)),I,S+dust((p[0],p[1]+2,z-14),t,40,16,(1,1,1),.09),np.linalg.norm(p-e),7,12),.018),1.2)
    return f
BOSS=144
def s_boom(u,t): # it hits
    z=ZC(17); S=burst((0,7,z+5),t+.01,150,44,[(255,170,50),(255,230,120),(255,90,30),(255,255,255)],7,.75,g=18,life=1.3); fr=shoot7(head7((1.5,4.2,z+30),(0,8,z),62,'void'),[wd(),mon(BOSS,(0,0,z),PI,t+.3,1.5,'idle')],S+[(0,8,z+6,24*(t*4+.15),1,.55,.18,.85*math.exp(-t*4),1),(0,8,z+7,9*(1+t*5),1,.95,.8,math.exp(-t*7),1)],30,4); return fl7(look7(zb(fr,.06*math.exp(-t*7)),1.2),.85*math.exp(-t*9),(255,190,90))
def rev(s,b,li,k,a0,a1,h=.35,d=1.42,fov=48,foc=8,mode='walk',go=.5): # a monster shown like a star
    def f(u,t):
        h_=H(s)*k; q=u*.7+.3*sm(0,1,u); z=ZC(b); a=a0+(a1-a0)*q; zz=z+8*k*t*go; c=np.array([0,h_*.52,zz]); r=max(h_,8.5)*d*(1.08-.14*q); e=c+[r*math.sin(a),-h_*(.52-h),r*math.cos(a)]; e[1]=max(1.4,e[1]); sx,sy=shake(t,.10*math.exp(-(t/BT%2)*3))
        fr=shoot7(head7(e+[sx,sy,0],c+[0,h_*.05,0],fov,li),[wd(),mon(s,(0,0,z),PI,t+.8,k,mode,go=0) if mode=='idle' else mon(s,(0,0,zz),PI,t+.8,k)],dust(c+[0,0,4],t,46,13,(1,.9,.8),.10,5),r,foc); return fl7(look7(fr,1.2),.62*math.exp(-t*15))
    return f
def sboss(u,t):
    f=rev(BOSS,17,'void',1.7,-.38,.12,.16,1.04,50,8,'idle')(u,t); return f
def _logo():
    W_=1000; f1=FNT(250); im=Image.new('RGBA',(1300,760)); out=[]
    def line(s,sz,g0,g1,x,y):
        f=FNT(sz); m=Image.new('L',im.size); ImageDraw.Draw(m).text((x,y),s,font=f,fill=255); m=m.transform(im.size,Image.AFFINE,(1,.20,-.20*(y+sz),-.0,1,0),Image.BICUBIC); return m
    A=line('SNIPE FOR',182,0,0,105,84); B_=line('MONSTERS',208,0,0,40,276); base=np.zeros((760,1300,4),np.float32)
    def lay(m,c,dx=0,dy=0,gr=0):
        nonlocal base
        a=np.asarray(m).astype(np.float32); 
        if gr: a=cv2.dilate(a,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(gr*2+1,gr*2+1)))
        a=np.roll(np.roll(a,dy,0),dx,1)/255.; a=a[...,None]; c=np.array(c,np.float32); c=c if c.ndim==3 else np.broadcast_to(c,(760,1300,3)); al=base[...,3:]; na=a+al*(1-a); base=np.concatenate([(c*a+base[...,:3]*al*(1-a))/np.maximum(na,1e-4),na],2)
    def grad(y0,y1,c0,c1): t=np.clip((np.arange(760)-y0)/(y1-y0),0,1)[:,None,None]; return np.array(c0)*(1-t)+np.array(c1)*t*np.ones((760,1300,1))
    for m in(A,B_): lay(m,(10,14,34),0,14,15)
    for i in range(16,0,-2):
        lay(A,(38,84,150),0,i,2); lay(B_,(168,74,18),0,i,2)
    lay(A,(255,255,255),0,0,3); lay(B_,(255,240,190),0,0,3); lay(A,grad(100,280,(244,251,255),(120,190,245))); lay(B_,grad(300,500,(255,226,110),(246,134,24)))
    o=base.copy(); o[...,3]*=255; return np.clip(o,0,255).astype(np.uint8)
def FNT(s):
    f=ImageFont.truetype(FP_,s)
    try: f.set_variation_by_axes([900])
    except Exception: pass
    return f
import cut as _c
FP_=ROOT+'/research/renderer/gui/FredokaOne-Regular.ttf'
def s_end(u,t):
    T=8*BT; z=ZC(0)+4; q=1-(1-min(1,t/(3.4*BT)))**3; q=q*.94+.06*u; I,_=hero((0,0.05,z+6),PI,t,0,g=GUN,mood='smirk',**{**CAR}); e=np.array([.4+7.0*q,3.6+.9*q,z+16.+9.5*q]); at=np.array([.2+7.4*q,5.0+.2*q,z])
    I+=[mon(102,(-7.4,0,z-1.5),PI-.30,t*.8,1.1,'idle'),mon(24,(6.7,0,z-2.5),PI+.30,t*.8+1,1.1,'idle')]
    fr=look7(shoot7(head7(e,at,47,'day'),[wd()]+I+lane(t+2,(1,2,3)),dust((0,6,z+6),t,40,14,(1,1,.85),.09),np.linalg.norm(e-np.array([0,4,z+5])),6),1.16); fr=fl7(fr,.6*math.exp(-t*14)).copy(); b=t/BT
    if b>2:
        v=(b-2)*BT; k=.62*(1+.5*math.exp(-v*11)); scenes.OW,scenes.OH=OW,OH; dx=170*math.exp(-v*9); im=cached('logo7',_logo).copy(); p=(v-.75)/.55
        if 0<p<1: X=np.arange(1300)[None,:]+np.arange(760)[:,None]*.5; g=np.exp(-((X-p*1900+100)/60)**2)[...,None]*200; im[...,:3]=np.clip(im[...,:3]+g,0,255)
        fr=put(fr,im,1450+dx,330,k,0,min(1,v*9))
        if b>4: fr=put(fr,cached('onr',lambda:text('ON  ROBLOX',44,(255,255,255),stroke=.06)),1430,580,1,0,min(1,(b-4)*1.5))
    f=sm(6.9*BT,7.9*BT,t); return np.clip(fr*(1-f),0,255).astype(np.uint8)
SH=[(0,4,s1),(4,8,s2),(8,12,s3),(12,16,s4),(16,20,s5),(20,24,s6),(24,28,s7),
 (28,30,bul(0,'day',(2.6,1.2,5.2),(-3.4,.6,6.4),1)),(30,31.5,bul(4,'candy',(7.5,.4,1.5),(7.2,.8,-.6),2)),(31.5,33,bul(6,'frost',(-1.5,5.6,7.5),(1.2,3.0,8.0),3)),(33,34,bul(13,'candy',(-4.6,-2.6,-6.2),(-3.6,-2.8,-7.2),4,y=6)),(34,36,bul(9,'crystal',(-3.6,-.8,5.0),(3.8,.6,5.4),5)),(36,38,bul(12,'lava',(4.2,-1.2,-7.0),(-1.8,-.6,-9.5),6)),(38,40,bul(17,'void',(1.6,1.5,6.2),(-.6,2.6,9.5),7,sp=56,mons=False)),
 (40,41,s_boom),(41,44,sboss),(44,46,rev(80,9,'crystal',1.5,.5,.1)),(46,48,rev(102,12,'lava',1.6,-.55,-.15)),(48,50,rev(116,14,'neon',1.6,.75,.25)),(50,58,s_end)]
IDS=sorted({i*8+j for i in range(18) for j in(4,7,8)}|{144,80,102,116,24}); 
def frame(t):
    new_frame(); b=t/BT+1e-6
    for a,z,f in SH:
        if a<=b<z or z==58 and b>=58: break
    fr=f(min(1,(b-a)/(z-a)),t-a*BT)
    if b<1.2: fr=(fr*sm(0,1.2,b)).astype(np.uint8)
    if 28<=b<28.8: fr=fl7(fr,.95*math.exp(-(b-28)*7),(255,235,190))
    return fr
if __name__=='__main__':
    sim(IDS,'walk'); sim([144,102,24,80,116],'idle'); tm=time.time()
    if sys.argv[1]=='render':
        a,b=int(sys.argv[2]),int(sys.argv[3]); o=f'p{a}.tmp.mp4'; setss(1.25)
        P=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','1920x804','-r','30','-i','-','-c:v','libx264','-crf','16','-preset','veryfast','-pix_fmt','yuv420p','-vf','scale=out_color_matrix=bt709,pad=1920:1080:0:138:black','-color_primaries','bt709','-color_trc','bt709','-colorspace','bt709',o],stdin=subprocess.PIPE)
        for i in range(a,min(b,round(END*30))):
            P.stdin.write(frame(i/30).tobytes())
            if i%60==0: print(i,int(time.time()-tm),flush=True)
        P.stdin.close(); assert P.wait()==0; os.rename(o,f'p{a}.mp4'); print('done',a)
    else:
        setss(1); ims=[]
        for a in sys.argv[2:]: tm=time.time(); ims.append(cv2.resize(frame(float(a)*BT),(640,268),interpolation=cv2.INTER_AREA)); print(a,round(time.time()-tm,2))
        while len(ims)%3: ims.append(ims[0]*0)
        cv2.imwrite('/tmp/titan/t7.jpg',np.vstack([np.hstack(ims[i:i+3]) for i in range(0,len(ims),3)])[:,:,::-1],[1,88])
