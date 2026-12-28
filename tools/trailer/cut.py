from scenes import *
import eng
PI=math.pi
GOLD=((255,238,120),(255,170,20)); ICE=((255,255,255),(120,205,255)); RED=((255,150,130),(235,30,55))
KH=40; KP=np.array([0,21,-100.])
def kramp(t,x=0,k=1,emis=0,yaw=None):
    m=monster(150); s=KH/m[1][1]*k; b=math.sin(t*7.85)
    return inst(m,(KP[0]+x,KP[1],KP[2]),rot(PI+(math.sin(t*2)*.12 if yaw is None else yaw),0,b*.035),(s*(1+.015*b),s*(1-.02*b),s),emis=emis)
def rk(x=0): return inst(cached('rock',rock),(KP[0]+x,KP[1],KP[2]))
HERD=[(8,-14,-46),(6,12,-38),(3,4,-60),(7,-20,-70),(12,18,-74),(5,-6,-30)]
def herd(t,sp=5): return [walker(s,(x+math.sin(t*.7+i)*5,0,z+((t*sp)%30)*.4),PI+math.sin(t+i)*.5,t) for i,(s,x,z) in enumerate(HERD)]

def hook(t): # 3.2 s
    a=.42+.58*sm(.1,.7,t); z=sm(.95,1.2,t); shot=t-2.4
    ex=math.sin(t*2.3)*.6*(1-z*.5); at=np.array([ex,8+a*(KP[1]+27-8)+math.cos(t*1.9)*.5,-100.]); at[1]+=10*math.exp(-shot*7)*sm(0,.03,shot) if shot>0 else 0
    fov=52-24*z
    sp=burst(KP+[0,28,14],shot-.12,70,60,[(255,90,60),(255,220,90),(255,255,255)],size=.9) if shot>0 else []
    fr=grade(shoot(head(look((0,13,-3),at),fov,'day',90,80),[world('green'),rk(),kramp(t,emis=.7*math.exp(-(shot-.1)*9) if shot>.1 else 0)]+herd(t),sp))
    if t<2.95: fr=scope(fr,recoil=-40*math.exp(-shot*8) if shot>0 else 0)
    title(fr,'THIS ROBLOX GAME',t+.4,170,96); title(fr,'LETS YOU SNIPE',t-.35,1500,112,*GOLD); title(fr,'GIANT MONSTERS',t-.8,1630,120,*RED,tilt=.02)
    if shot>.1: put(fr,text('CRITICAL!',150,*RED),540,820-shot*120,slam(shot-.1),-.08,1-sm(.5,.8,shot))
    if 0<shot<.2: fr=flash(fr,1-shot*5,(255,240,190))
    return flash(zblur(fr,.09*sm(2.95,3.2,t)),sm(3.05,3.2,t))

CH=[(8,0,0),(16,-13,-9),(48,14,-11),(24,-24,-24),(56,25,-27),(96,3,-26),(88,-12,-40),(32,14,-44)]
def logo(t): # 1.6
    z0=-150+t*62; ins=[world('green')]+[walker(s,(x,0,z0+z),PI,t,1.0,1.4) for s,x,z in CH]
    e=(math.sin(t*2)*3,5.5,z0+27-t*4); fr=grade(zblur(shoot(head(look(e,(0,9,z0-10),math.sin(t*3)*.04),72,'day',70,40),ins),.012))
    put(fr,text('SNIPE FOR',150),540,300,slam(t)*min(1,960/text('SNIPE FOR',150).shape[1]),-.04); title(fr,'MONSTERS',t-.2,470,205,*GOLD,ink=(90,30,0),tilt=-.04,maxw=1010)
    return flash(fr,1-sm(0,.18,t))

TG=16
def tpos(t): return np.array([-13+t*7.5,0,-66.])
def aim(t): # 1.6
    p=tpos(t); c=p+[0,7,0]; j=np.array([math.sin(t*9)*5*(1-sm(0,1.1,t))+6*(1-sm(0,.8,t)),math.cos(t*7)*3*(1-sm(0,1,t)),0]); fov=48-27*sm(.35,.8,t)
    fr=grade(shoot(head(look((0,13,-3),c+j),fov,'day',60,60),[world('green'),walker(TG,p,PI-.5,t)]+herd(t)[:3]))
    fr=scope(fr); title(fr,'AIM...',t,190,150)
    lock=t-1.05
    if lock>0: put(fr,text('LOCKED ON!',110,(130,255,120),(40,190,60)),540,1540,slam(lock),.03)
    return flash(fr,1-sm(0,.1,t)) if t<1.5 else flash(fr,sm(1.5,1.6,t),(255,240,190))
def bcam(t): # 3.2: flight 1.6, impact, reveal
    hit=1.6; q=t/hit; p=tpos(1.55+min(t,hit)*.25); goal=p+[0,8,2]; st_=np.array([1.5,12.5,-4.])
    f=.16*q+.84*q**3 if q<1 else 1; b=st_+(goal-st_)*min(1,f); d=goal-st_; yaw=math.atan2(-d[0],-d[2])+PI
    ins=[world('green')]; sp=[]
    if t<hit:
        back=9-3.5*q; e=b+[math.cos(t*2.6)*2.2+1.2,1.8-q*.6,back]; ins+=[walker(TG,p,PI-.3,t*.4,sp=.5),inst(cached('bul',bullet),b,rot(yaw+PI*0,0,t*26),.8)]
        for i in range(12): sp.append((*(b+[0,0,1.7+i*.36]),.42*(1-i/14),1,.62-.03*i,.18,.42*(1-i/12),1))
        cam=look(e,b+[0,.2,-14],math.sin(t*3)*.05); fov=70+22*q*q; fr=shoot(head(cam,fov,'day',60,40),ins,sp); fr=grade(zblur(fr,.03*q*q))
        title(fr,'BULLET CAM!',t-.1,300,140,*GOLD,ink=(90,30,0)); return flash(fr,1-sm(0,.1,t),(255,240,190))
    u=t-hit; an=-.75+u*.75; r_=25-3*sm(0,1.6,u); e=p+[math.sin(an)*r_,9,math.cos(an)*r_]; sx=shake(u,1.4*math.exp(-u*5))
    k=1+.35*math.exp(-u*9)*math.sin(u*30); ins.append(inst(monster(TG),(p[0],max(0,9*u*(1.0-u*1.6)) if u<.63 else 0,p[2]),rot(PI+an+(6.283*sm(.02,.6,u))),(k,2-k,k),emis=math.exp(-u*8)*.9))
    sp=burst(goal,u,150,58,[(255,220,70),(255,120,40),(255,255,255),(190,90,255)],size=.7)+[(*goal,16*sm(0,.12,u)+2,1,.8,.4,1.2*math.exp(-u*7),1)]
    fr=grade(shoot(head(look(e+np.array([sx[0],sx[1],0]),p+[0,8.5,0]),62,'day',60,30),ins,sp),.3)
    title(fr,'CAUGHT!',u-.15,290,190,(190,255,140),(50,200,60),ink=(10,60,20)); title(fr,SPN[TG-1],u-.45,1480,140); title(fr,CFGR[RAR[TG-1]-1][0].upper(),u-.65,1620,110,hx(CFGR[RAR[TG-1]-1][1]),tilt=.02)
    return flash(fr,1-sm(0,.16,u))

def rays(c,t,n=9,cy=.46):
    a=np.arctan2(YY-OH*cy,XX-OW/2); d=np.sqrt((XX-OW/2)**2+(YY-OH*cy)**2)/1100; s=np.clip((np.sin(a*n+t*2.5))*9,-1,1)*.09; l=np.clip(1.18-d*.62+s,0,1.5)[...,None]; w=np.clip(.5-d*1.1,0,1)[...,None]
    return np.clip(np.array(c,np.float32)*l+w*90,0,255)
def studio(ins,cam,fov,bg,sp=()):
    fr=shoot(head(cam,fov,'studio',26,20),ins,sp); m=np.empty((eng.RH,eng.RW),np.uint8); L.mask(m.ctypes.data_as(ctypes.c_void_p)); m=(cv2.resize(m,(OW,OH),interpolation=cv2.INTER_AREA)/255.)[...,None].astype(np.float32); q=cv2.erode(m,np.ones((3,3)))[...,None] if False else m
    return np.clip(fr*q+bg*(1-q)+(0 if len(sp)==0 else fr*(1-q)),0,255).astype(np.uint8)
MT=[1,40,20,32,64,72,80,24,96,104,48,112,120,88,136,144]
NUM=[1,8,17,28,39,50,61,72,83,94,105,116,126,135,143,150]
def montage(t): # 3.2, a new monster every 0.2
    i=min(15,int(t/.2+1e-6)); u=t-i*.2; s=MT[i]; r=RAR[s-1]; m=monster(s); H_=max(m[1][1],m[1][0]*1.12); k=10/H_; pk=1+.5*math.exp(-u*22)
    c=hx(CFGR[r-1][1]); c=tuple(int(x*.95) for x in c)
    fr=studio([inst(m,(0,-.4,0),rot(PI+(.45 if i%2 else -.45)*(1-u*2.2)),k*pk)],look((0,6.3,20),(0,4.3,0),(-1)**i*.05*(1-u*4)),46,cached(('ray',c),lambda:rays(c,0)))
    title(fr,SPN[s-1],u+.25,1440,130,tilt=.03*(-1)**i); title(fr,CFGR[r-1][0].upper(),u+.25,1570,86,tuple(min(255,int(x*.4+150)) for x in c),tilt=.03*(-1)**i)
    n=text(str(NUM[i]),250,*GOLD,ink=(90,30,0)); put(fr,n,540,250,1+.15*math.exp(-u*20)); put(fr,text('MONSTERS',110),540,430,1)
    return flash(grade(fr,.12),.55*(1-sm(0,.07,u)))

def zones(t): # 3.2: the whole lane
    q=t/3.2; f=.10*q+.90*(q*q*(3-2*q)); z=20-f*(1980-70); b=min(17,max(0,int((-z+18)/110)))
    e=(math.sin(t*2.6)*13,21+5*math.sin(t*3.1),z); at=(math.sin(t*2.6+.6)*9,13,z-60); end=sm(2.7,3.1,t)
    ins=[world('green'),walker(144,(0,0,-1945),PI,t,1.7)]
    for i in range(18): ins.append(walker(i*8+4,(-16 if i%2 else 16,0,-i*110-70),PI,t))
    v=min(1,abs(math.sin(q*PI)))
    fr=shoot(head(look(e,at,-math.cos(t*2.6)*.10),96-16*end,'day' if b<17 else 'dusk',90,60),ins); fr=grade(zblur(fr,.013*v))
    title(fr,'18 ZONES',t,250,180,ink=(20,14,60)); c=GROUND[b] if b<17 else (150,90,255); c=tuple(min(255,int(x*.55+115)) for x in c)
    put(fr,text(ZONES[b].upper(),120,c),540,1500,min(1,960/text(ZONES[b].upper(),120,c).shape[1]),.02); put(fr,text('%d / 18'%(b+1),100),540,1630,1)
    return flash(fr,1-sm(0,.12,t))

GN=[('Blazewing','BLAZEWING',(255,120,40)),('Moonmaw','MOONMAW',(130,90,240)),('Saucer_Snatcher','SAUCER SNATCHER',(40,200,120)),('Void_Gobbler','VOID GOBBLER',(150,40,220))]
def guns(t):
    i=min(3,int(t/.4+1e-6)); u=t-i*.4; n,l,c=GN[i]
    fr=studio([inst(gun(n),(0,.2,0),rot(PI/2*(1 if i%2 else -1)+(.7-u*1.3)*(1 if i%2 else -1),.12,0),.98+.5*math.exp(-u*16))],look((0,1.5,17),(0,.4,0),(-1)**i*.10),46,cached(('ray',c),lambda:rays(c,0)))
    title(fr,'21 CRAZY GUNS',t,270,150,*GOLD,ink=(90,30,0)); title(fr,l,u+.1,1480,130,tilt=.04*(-1)**i)
    return flash(grade(fr,.12),.6*(1-sm(0,.08,u)))

def egg(t): # 1.6, pops at 1.0
    c=(255,120,200); bg=rays(c,t*1.4)
    if t<1.0:
        a=t*t; ins=[inst(item('rainbow'),(math.sin(t*60)*.25*a,0,0),rot(t*1.5,0,math.sin(t*47)*.22*a),(7.2*(1+.16*a),7.2*(1+.16*a)*(1+.05*math.sin(t*50)*a),7.2*(1+.16*a)))]; sp=[]
    else:
        u=t-1.0; m=monster(143); k=10.5/max(m[1][0]*1.1,m[1][1]); w=1+.7*math.exp(-u*12)*math.cos(u*24); ins=[inst(m,(0,-1.2,0),rot(PI+.4-u),(k*w,k*(2-w),k*w),emis=math.exp(-u*9))]; sp=burst((0,3.5,2),u,130,26,[(255,90,160),(255,220,70),(90,220,255),(255,255,255),(140,255,120)],size=.32,g=16)
    fr=grade(studio(ins,look((0,5.6,19),(0,3.7,0)),48,bg,sp),.2)
    title(fr,'HATCH' if t<1 else 'WHOA!',t if t<1 else t-1.0,260,190); 
    if t<1: title(fr,'RAINBOW EGGS',t-.2,440,140,(255,235,120),(255,90,190),ink=(90,10,70))
    return flash(fr,max(1-sm(0,.1,t),(1-sm(1.0,1.2,t)) if t>=1 else sm(.93,1.0,t)))

PN=[(8,-52,93),(48,-37,104),(24,-23,93),(96,-49,108),(72,-24,108),(56,-37,87),(145,-60,101),(32,-13,101)]
def plot(t): # 3.2
    a=-.35+t*.22; e=(-37+math.sin(a)*34,31-t*1.5,104-math.cos(a)*40); ins=[world('green')]
    for i,(s,x,z) in enumerate(PN):
        u=t-.12*i; k=1 if s!=48 else 1; h_=max(0,1-u*4)
        if u>0: ins.append(walker(s,(x+math.sin(t*1.4+i)*1.6,12+h_*h_*25,z),math.sin(t+i)*.6,t,.92*(1+.3*math.exp(-u*7)*math.sin(u*25))))
    r=random.Random(3); sp=[]
    fr=grade(shoot(head(look(e,(-37,17,107)),66,'day',50,40),ins,sp)); h=head(look(e,(-37,17,107)),66,'day')
    for i in range(16):
        t0=.5+i*.165; u=t-t0
        if 0<u<.9:
            s,x,z=PN[i%8]; q=proj(h,[(x,12+9.5+u*7,z)])[0]; put(fr,text(['+$1.2M','+$840K','+$5.1M','+$22M','+$310K'][i%5],84,(170,255,120),(50,205,70),ink=(8,60,20)),min(900,max(180,q[0])),q[1],pop(u),r.uniform(-.12,.12),1-sm(.6,.9,u))
    title(fr,'THEY MAKE YOU',t,200,125); title(fr,'RICH',t-.25,395,220,(200,255,130),(40,200,60),ink=(8,60,20))
    v=int(1e6*math.exp(t*4.4)); s='$'+('%.1fT'%(v/1e12) if v>=1e12 else '%.1fB'%(v/1e9) if v>=1e9 else '%.0fM'%(v/1e6)); put(fr,text(s,190,*GOLD,ink=(90,30,0)),540,1560,1+.04*math.sin(t*40),-.03)
    return flash(fr,1-sm(0,.12,t))

def winter(t): # 1.6
    e=np.array([-28-t*13,21-t*1.5,50-t*3]); h=head(look(e,(-77,21,26),.03),66,'winter',80,50); fr=grade(shoot(h,[world('snow'),walker(145,(-62,12,31),-2.2,t,1.1),walker(146,(-67,12,42),-2.2,t,1.0),walker(147,(-66,12,18),-2.2,t,1.0)],snow(e,t)),.3)
    title(fr,'NEW',t,250,230,*RED,ink=(80,5,20)); title(fr,'WINTER EVENT',t-.25,450,150,*ICE,ink=(10,40,110)); return flash(fr,1-sm(0,.14,t))
def six(t): # 1.6
    ids=[145,146,147,148,149]; i=min(3,int(t/.4+1e-6)); u=t-i*.4; s=[145,146,147,149][i]; m=monster(s); k=9.2/max(m[1][1],m[1][0]*1.05)
    bg=cached('ice',lambda:rays((70,150,235),0)); e=(0,6,20); fr=grade(studio([inst(m,(0,-.2,0),rot(PI+(.5 if i%2 else -.5)*(1-u*1.4)),k*(1+.5*math.exp(-u*18)))],look(e,(0,4.2,0),(-1)**i*.05),46,bg,snow(e,t,160,16)),.2)
    title(fr,'LIMITED TIME',t,250,150,*ICE,ink=(10,40,110)); title(fr,SPN[s-1].upper(),u+.1,1530,140,tilt=.04*(-1)**i); return flash(fr,.6*(1-sm(0,.08,u)))
def boss(t): # 1.6
    x=math.sin(t*1.5)*7; sp=snow((0,14,-20),t); em=0; e=np.array([math.sin(t)*6,9,-34+t*4]); hs=[.25,.5,.75,.95,1.1,1.2]
    for i,q in enumerate(hs):
        u=t-q; pt=KP+[x+(-6 if i%2 else 6),18+(i%3)*5,13]
        if 0<u: sp+=burst(pt,u,34,34,[(255,210,80),(255,90,50),(255,255,255)],seed=i,size=.7); em=max(em,.28*math.exp(-u*14))
        if -.12<u<0: 
            a=1+u/.12; o=np.array([0,5,-34.]); 
            for j in range(12): sp.append((*(o+(pt-o)*max(0,a-j*.02)),.7,1,.8,.3,.8*(1-j/12),1))
    sk=shake(t,.5*em); h=head(look(e+[sk[0],sk[1],0],KP+[x*.6,19,0]),68,'winter',90,70); fr=grade(shoot(h,[world('snow'),rk(x),kramp(t,x,1+.02*em,em)],sp),.3)
    for i,q in enumerate(hs):
        u=t-q
        if 0<u<.5: pt=proj(h,[KP+[x+(-6 if i%2 else 6),18+(i%3)*5,13]])[0]; put(fr,text('CRIT -212' if i%3==2 else '-104',105,*(RED if i%3!=2 else GOLD),ink=(70,5,15)),pt[0]+(-150 if i%2 else 150),pt[1]-u*170,pop(u),(-1)**i*.1,1-sm(.3,.5,u))
    title(fr,'BEAT KRAMPUS',t,240,150,*RED,ink=(80,5,20)); title(fr,'KEEP KRAMPUS',t-.75,1560,150,*GOLD,ink=(90,30,0),tilt=.03); return flash(fr,max(1-sm(0,.1,t),sm(1.5,1.6,t)))
def end(t): # 4.8
    ic=cached('icon',lambda:None) if False else _icon(); e=np.array([math.sin(t*.5)*10,26,-40-t*30]); bg=shoot(head(look(e,(0,14,e[2]-60),math.sin(t*.7)*.04),85,'winter',90,60),[world('snow')],snow(e,t)); s=cv2.GaussianBlur(cv2.resize(bg,(270,480),interpolation=cv2.INTER_AREA),(0,0),3); fr=cv2.resize(s,(OW,OH)); fr=(fr*.62+np.array([18,10,50])*.38).astype(np.uint8); fr=np.clip(fr*VIG,0,255).astype(np.uint8)
    b=1+.03*max(0,math.cos(t*2*PI/.8))**6
    put(fr,ic,540,470,slam(t)*b*.95,.02*math.sin(t*2)); title(fr,'SNIPE FOR',t-.2,900,150); title(fr,'MONSTERS',t-.35,1065,215,*GOLD,ink=(90,30,0),maxw=1000)
    title(fr,'PLAY FREE ON ROBLOX',t-.8,1240,100,tilt=0)
    u=t-1.2
    if u>0: put(fr,_pill(),540,1460,slam(u)*b,-.02)
    return flash(fr,1-sm(0,.15,t))
def _icon():
    def f():
        im=Image.open(ROOT+'/research/art/ICON_santa_sniper.png').convert('RGB').resize((600,600),Image.LANCZOS); o=Image.new('RGBA',(660,660)); m=Image.new('L',(2640,2640)); ImageDraw.Draw(m).rounded_rectangle((0,0,2639,2639),440,fill=255); m=m.resize((660,660),Image.LANCZOS); o.paste((255,255,255,255),(0,0),m); m2=Image.new('L',(2400,2400)); ImageDraw.Draw(m2).rounded_rectangle((0,0,2399,2399),370,fill=255); o.paste(im,(30,30),m2.resize((600,600),Image.LANCZOS)); return np.array(o)
    return cached('icon',f)
def _pill():
    def f():
        w,h=880,300; m=Image.new('L',(w*3,h*3)); ImageDraw.Draw(m).rounded_rectangle((0,0,w*3-1,h*3-1),210,fill=255); m=m.resize((w,h),Image.LANCZOS); o=Image.new('RGBA',(w,h)); o.paste((90,6,24,255),(0,0),m); m=Image.new('L',(w*3,h*3)); ImageDraw.Draw(m).rounded_rectangle((30,30,w*3-31,h*3-66),185,fill=255); m=np.asarray(m.resize((w,h),Image.LANCZOS))/255.; a=np.array(o).astype(np.float32); y=np.linspace(0,1,h)[:,None,None]; c=np.array([255,96,96])*(1-y)+np.array([205,24,52])*y; a[...,:3]=a[...,:3]*(1-m[...,None])+c*m[...,None]; a=a.astype(np.uint8)
        full=np.zeros((h+40,w+40,4),np.uint8); full[20:20+h,20:20+w]=a
        for s,z,y,g in(('CODE: KRAMPUS',98,118,((255,255,255),None)),('100 FREE CANDY CANES',58,222,((255,236,130),None))):
            t=text(s,z,g[0],None,(90,6,24)); hh,ww=t.shape[:2]; x0=(w+40-ww)//2; y0=20+y-hh//2; al=t[...,3:]/255.; full[y0:y0+hh,x0:x0+ww,:3]=full[y0:y0+hh,x0:x0+ww,:3]*(1-al)+t[...,:3]*al
        return full
    return cached('pill',f)
CUT=[('hook',hook,3.2),('logo',logo,1.6),('aim',aim,1.6),('bcam',bcam,3.2),('montage',montage,3.2),('zones',zones,3.2),('guns',guns,1.6),('egg',egg,1.6),('plot',plot,3.2),('winter',winter,1.6),('six',six,1.6),('boss',boss,1.6),('end',end,4.8)]
if __name__=='__main__':
    import subprocess,time
    if sys.argv[1]=='still':
        setss(1); ims=[]
        for a in sys.argv[2:]:
            n,t=a.split('@'); f={c[0]:c[1] for c in CUT}[n]; ims.append(cv2.resize(f(float(t)),(360,640),interpolation=cv2.INTER_AREA))
        while len(ims)%6: ims.append(ims[0]*0)
        cv2.imwrite('/tmp/film/t.jpg',np.vstack([np.hstack(ims[i:i+6]) for i in range(0,len(ims),6)])[:,:,::-1],[1,90])
    else:
        setss(1.35)
        for n,f,d in CUT:
            if len(sys.argv)>2 and n not in sys.argv[2:]: continue
            o='/tmp/film/s_%s.mp4'%n
            if os.path.exists(o) and len(sys.argv)<=2: continue
            t0=time.time(); p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','1080x1920','-r','30','-i','-','-c:v','libx264','-crf','17','-preset','veryfast','-pix_fmt','yuv420p','-color_primaries','bt709','-color_trc','bt709','-colorspace','bt709','-vf','scale=out_color_matrix=bt709','/tmp/film/tmp_%s.mp4'%n],stdin=subprocess.PIPE)
            for i in range(round(d*30)): p.stdin.write(f(i/30).tobytes())
            p.stdin.close(); assert p.wait()==0; os.rename('/tmp/film/tmp_%s.mp4'%n,o); print(n,round(time.time()-t0),'s',flush=True)
