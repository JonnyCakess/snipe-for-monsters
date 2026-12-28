# TikTok "they're awake": 9:16, 164 bpm, monsters with their real bones (joints from tools/titan, motion from the game's own scripts)
import cut; from cut import *
import subprocess,io,time
sys.path.insert(0,ROOT+'/tools/titan'); import skin
B=.3655; END=64*B; NF=300
LIGHTS['hdr']=dict(sun=(.42,.78,.46),top=(.02,.50,.98),hor=(.45,.90,1.0),sE=(1.12,1.02,.86),aE=(.52,.55,.62),fog=(200,.002,.62,.88,1.0,.5),cc=(1,1,1,0,.12,.2))
LIGHTS['night']=dict(sun=(-.5,.45,-.6),top=(.03,.03,.14),hor=(.22,.12,.38),sE=(.34,.36,.72),aE=(.15,.14,.30),fog=(40,.012,.16,.09,.30,.9),cc=(1,1,1,0,.1,.12))
def quiet(f):
    def g(*a):
        k=cut.title; p=cut.put; cut.title=lambda *a,**q:None; cut.put=lambda fr,*a,**q:fr
        try: return f(*a)
        finally: cut.title=k; cut.put=p
    return g
def hdr(fr,sat=1.17,con=1.13):
    f=fr.astype(np.float32); g=f@np.array([.3,.59,.11],np.float32); f=g[...,None]+(f-g[...,None])*sat; f=(f-118)*con+126
    s=cv2.GaussianBlur(cv2.resize(np.clip(f-188,0,90),(OW//4,OH//4)),(0,0),8); f+=cv2.resize(s,(OW,OH))*.8; return np.clip(f*VIG,0,255).astype(np.uint8)
# ---- monsters with bones
D={}
def sim(ids,mode):
    h=f'/tmp/film/h_{mode}.luau'; open(h,'w').write(f'LIST={{{",".join(map(str,ids))}}} NF={NF} MODE="{mode}" OLD=false SPEED=8\n')
    subprocess.check_call(['python3',ROOT+'/tests/titan/bundle.py',f'/tmp/film/{mode}.luau',h,ROOT+'/tests/titan/film.luau'])
    o=subprocess.run(['/tmp/luau/luau','-O2',f'/tmp/film/{mode}.luau'],capture_output=True,text=True,check=True).stdout.split('\n'); cur=None
    for l in o:
        if l.startswith('M '): a=l.split(); cur=D.setdefault((int(a[1]),mode),[float(a[2]),[]])[1]; cur.append([])
        elif l and l!='F': cur[-1].append([float(x) for x in l.split()])
MS={}; POOL={}; USED={}
def mdl(s):
    if s not in MS:
        S=skin.source('S%03d'%s); P=S['P'].astype(float); r=skin.rig('S%03d'%s,P,S['F']); lo,hi=P.min(0),P.max(0); c=np.array([(lo[0]+hi[0])/2,0,(lo[2]+hi[2])/2]); F=S['F'].reshape(-1,3).astype(int); uv=S['UV'].copy(); uv[:,1]=1-uv[:,1]
        t=np.zeros((len(F),20),np.float32); t[:,9:13]=1; t[:,14:20]=uv[F].reshape(-1,6); MS[s]=((P-c)*[-1,1,-1],F,t,r[3],r[4],add_tex(Image.open(io.BytesIO(S['img']))),(hi-lo)[1])
    return MS[s]
def new_frame(): USED.clear()
def H(s): return mdl(s)[6]*D[next(k for k in D if k[0]==s)][0]
def mon(s,pos,yaw,t,k=1,mode='walk',go=0,**kw): # go=1: walks on by itself (feet stay planted)
    f=int(t*30)%NF; key=(s,f,mode)
    if key not in USED:
        V,F,T,J,W,tex,_=mdl(s); sc,fr=D[(s,mode)]; M=np.array(fr[f],np.float64).reshape(-1,3,4); v=np.c_[V*sc,np.ones(len(V))]; q=np.zeros((len(V),3))
        for j in range(4):
            m=W[:,j]>0; q[m]+=W[m,j,None]*np.einsum('nij,nj->ni',M[J[m,j]],v[m])
        T=T.copy(); T[:,:9]=q[F].reshape(-1,9); n=sum(1 for u in USED if u[0]==s); pool=POOL.setdefault(s,[])
        if n<len(pool): a=np.ascontiguousarray(T,np.float32); L.set_mesh(pool[n],fp(a),len(a))
        else: pool.append(add_mesh(T,tex))
        USED[key]=pool[n]
    d=8*t*go*k; p=(pos[0]-math.sin(yaw)*d,pos[1],pos[2]-math.cos(yaw)*d); return inst(USED[key],p,rot(yaw),k,**kw)
ZC=lambda b:-b*110-58
# ---- shots: u 0..1 inside the shot, t seconds in the shot
HORDE=[(102,0,0),(24,-13,-5),(116,13,-6),(34,-24,-15),(71,25,-14),(98,0,-20),(13,-9,8),(5,9,7),(12,-15,-24),(58,15,-25)]
def horde(t,b,z,go,mode='walk',k=1.25): return [mon(s,(x*.92,0,z+dz),PI,t+i*.27 if mode=='walk' else 0,k,mode)  if not go else mon(s,(x*.92,0,z+dz+8*t*k),PI,t+i*.27,k) for i,(s,x,dz) in enumerate(HORDE)]
def s_sleep(u,t):
    z=ZC(8); e=(0,7-2*u,z+34-7*u); h=head(look(e,(0,7,z)),62,'night',60,40); sp=[(math.sin(i*7.1+t*.4)*22,2+(i*3.7+t*1.5)%22,z+18-(i*5.3)%40,.22,.75,.8,1,.7,2) for i in range(40)]
    fr=grade(shoot(h,[world('green')]+horde(t,8,z,0,'idle'),sp),.5); return fr
def s_wake(u,t):
    z=ZC(8); zz=z+8*t*1.25; sx,sy=shake(t,.25*math.exp(-(t/B%1)*5)); e=(3*math.sin(t*1.4)+sx,4.2+sy,zz+27); h=head(look(e,(0,6.5,zz-4),.05*math.sin(t*2)),74,'hdr',60,40)
    return hdr(zblur(flash(shoot(h,[world('green')]+horde(t,8,z,1)),max(0,.9-u*7)),.02*math.exp(-(t/B%1)*8)))
STAR=[(24,2,-1),(34,4,1),(55,6,-1),(71,8,1),(98,12,-1),(116,14,1),(58,7,-1),(102,17,1)]
def s_star(n):
    s,b,sd=STAR[n]
    def f(u,t):
        k=1.5; h_=H(s)*k; z=ZC(b); tt=t+.6+n*.31; yaw=PI-sd*.55; p=np.array([-sd*2.,0,z]); d=8*k*t; c=p+[-math.sin(yaw)*d,h_*.5,-math.cos(yaw)*d]; q=1-(1-u)**2
        e=c+np.array([sd*(h_*.85-2*q),-h_*.5+1.6,h_*1.55-h_*.35*q]); at=c+[0,h_*.06,0]; hh=head(look(e,at,sd*.08*(1-q)),68-7*q,'hdr',60,40)
        P=p-np.array([math.sin(yaw)*8*k*t,0,math.cos(yaw)*8*k*t]); fr=shoot(hh,[world('green'),mon(s,P,yaw,tt,k)]); fr=hdr(zblur(fr,.03*math.exp(-u*7)))
        return fr
    return f
def s_scope(u,t):
    z=ZC(17); s=144; k=1.3; e=(0,17,z+62); x=-9+8*k*t; h_=H(s)*k; tr=min(1,u*1.5); ax=x-(1-tr)**2*9+.25*math.sin(t*9); at=(ax+3.4,h_*.66+.3*math.sin(t*7),z); fire=t-3.45*B; fov=33-9*sm(0,.8,u)
    I=[world('green'),mon(s,(x,0,z),-PI/2,t+.4,k),mon(34,(x-20,0,z-14),-PI/2,t+.9,1.2),mon(13,(x+19,0,z-8),-PI/2,t+1.3,1.3)]
    fr=hdr(shoot(head(look(e,at),fov,'hdr',60,40),I)); fr=scope(fr,540,900,505,0 if fire<0 else -90*math.exp(-fire*9)); return flash(fr,.85*math.exp(-fire*20) if fire>=0 else 0,(255,240,200))
def s_bullet(u,t):
    z=ZC(10); s=116; k=1.3; h_=H(s)*k; hit=2.55*B; q=min(1,t/hit); q=q**1.6; tz=z+4; bz=z+74+(tz-z-74)*q; bp=np.array([0,h_*.55+1.2*(1-q),bz]); x0=0
    I=[world('green'),mon(13,(17,0,z-12),PI,t+.3,1.2),mon(34,(-18,0,z-16),PI,t+.8,1.2)]; sp=[]
    if t<hit:
        a=t*2.6; e=bp+[2.6*math.cos(a)*(1-.4*q),1.1+.5*q,5.6+1.2*q]; at=bp+[0,.1,-12]; I+=[mon(s,(0,0,z),PI,.5+t*.35,k),inst(cached('bul',bullet),bp,rot(0,0,t*26),.72)]
        sp=[(*(bp+[0,0,1.5+i*.6]),.55*(1-i/18),1,.62-.025*i,.18,.5*(1-i/16),1) for i in range(16)]
        fr=hdr(zblur(shoot(head(look(e,at,.12*math.sin(a)),72,'hdr',60,40),I,sp),.014+.02*q))
    else:
        v=t-hit; I+=[mon(s,(0,3+11*v-16*v*v,z-15*v),PI,.5+v*2.4,k)]; I[-1]=mon(s,(0,2+16*v-14*v*v,z-22*v),PI+v*5,.5+v*3,k); e=(4+3*v,5.5,z+27-2*v); sx,sy=shake(t,.5*math.exp(-v*5))
        sp=burst((0,h_*.55,z+3),v+.02,110,34,[(255,214,60),(255,255,255),(255,96,64),(90,220,255)],4,.8); fr=hdr(zblur(shoot(head(look((e[0]+sx,e[1]+sy,e[2]),(0,h_*.6+2,z)),70,'hdr',60,40),I,sp),.05*math.exp(-v*8))); fr=flash(fr,.95*math.exp(-v*13))
    return fr
EGG=None
def s_egg(u,t):
    global EGG
    if EGG is None: EGG=[cv2.VideoCapture('/tmp/team/hatch/egg6.mp4'),-1,None]
    def get(n): # one frame at a time (all of them would fill the memory)
        n=min(277,max(0,n))
        if n<EGG[1]: EGG[0].release(); EGG[0]=cv2.VideoCapture('/tmp/team/hatch/egg6.mp4'); EGG[1]=-1
        while EGG[1]<n:
            ok,f=EGG[0].read()
            if not ok: break
            EGG[1]+=1; EGG[2]=f
        return cv2.cvtColor(EGG[2],cv2.COLOR_BGR2RGB)
    # src 30 fps from 4.35 s of the hatch: growth, cracks, claws at real speed, a short hang, then out
    src=float(np.interp(24+t/B,(24,27.5,28,30.4,31.5,33),(8.25,9.45,10.55,11.45,11.95,12.75)))-8.2; f=get(round(src*60)); f=f if f.shape[0]==OH else cv2.resize(f,(OW,OH),interpolation=cv2.INTER_LANCZOS4); bb=24+t/B; return flash(hdr(f,1.17,1.1),sm(27.05,27.5,bb)*(1-sm(28.0,28.7,bb)))
EGGK=1.0
def s_boss(u,t):
    f=quiet(boss)(.25+t); k=1.42+.12*u; M=np.array([[k,0,OW/2*(1-k)],[0,k,OH*.46-k*OH*.505]],np.float32); return hdr(cv2.warpAffine(f,M,(OW,OH),flags=cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE),1.15,1.1)
GN=[os.path.basename(p)[:-4] for p in sorted(glob.glob(ROOT+'/models/guns/*.glb'))]
def s_gun(n):
    def f(u,t):
        z=ZC((3,15,17)[n%3]); g=GN[(-1,-4,-7)[n%3]]; e=(0,7.4,z+15.5-1.6*u); fr=shoot(head(look(e,(0,6.6,z),.1-.2*u),54,'hdr',40,30),[world('green'),inst(gun(g),(0,6.6,z),rot(.5+u*2.4+n,.18),1.9)],burst((0,6.6,z-3),u*.5+.1,46,16,[(255,214,60),(255,255,255)],n,.35)); return hdr(zblur(fr,.04*math.exp(-u*7)))
    return f
def s_end(u,t):
    z=ZC(0)-8; k=1.3; zz=z+8*t*k; e=(-7+14*u*.6,8.5-1.5*u,zz+38); L2=HORDE; h=head(look(e,(0,9.5,zz-6)),72,'hdr',70,50)
    I=[world('green')]+[mon(s,(x,0,z+dz+8*t*k),PI,t+i*.27,k) for i,(s,x,dz) in enumerate(L2)]; sp=burst((0,18,zz+8),t+.02,90,30,[(255,214,60),(255,86,140),(90,220,255),(120,255,120)],9,.7,life=2.4)
    fr=hdr(zblur(flash(shoot(h,I,sp),max(0,.9-t*4)),.02*math.exp(-(t/B%1)*8))); return fr
def s_fly(u,t): # one bullet down the whole lane: a zone on every beat
    b=t/B; Z0=-38; Z1=ZC(17)+4; q=min(1,b/18); bz=Z0+(Z1-Z0)*q; bp=np.array([5.5*math.sin(b*1.15)*min(1,b*.6)*min(1,(18-b)*.5),8.5+3.2*math.sin(b*.8+.4)*min(1,b*.5),bz]); I=[world('green')]; n=int((58-bz)/110)
    for i in range(max(0,n-1),min(18,n+3)):
        for j,sd in((4,1),(7,-1)):
            s=i*8+j; sd*=(-1)**i; h_=H(s); k=min(2.3,15/h_) if j==4 else min(1.9,12/h_)
            if s!=144: I.append(mon(s,(sd*(12.5 if j==4 else 13.5),0,ZC(i)+(6 if j==4 else -26)),PI-sd*.35,t+i*.4,k))
    I.append(mon(144,(0,0,ZC(17)),PI,t,1.3)); I.append(inst(cached('bul',bullet),bp,rot(0,0,t*26),.8))
    ph=b/18*2*PI*1.5; back=9.5-2.5*sm(15,18,b); e=bp+[2.1*math.sin(ph),1.9+.8*math.cos(ph*1.3),back]; at=bp+[0,.6,-26]; roll=.16*math.sin(ph+.6); fov=80
    if b<1.4: # the gun fires
        I.append(inst(gun('Blazewing'),(0,7.4,-27),rot(0,0),2.0)); w=sm(.2,1.0,b); e0=np.array([6.5,10.8,-14.]); e=e0*(1-w)+e*w; at=np.array([0,7.6,-34.])*(1-w)+at*w; roll*=w
    sp=[(*(bp+[0,0,1.6+i*.8]),.6*(1-i/20),1,.62-.022*i,.18,.5*(1-i/18),1) for i in range(18)]
    if b<.38: sp+=burst((0,7.6,-35),t+.02,60,24,[(255,214,60),(255,255,255),(255,120,40)],5,.5)
    p=b%1; fr=shoot(head(look(e,at,roll),fov+5*math.exp(-p*6),'hdr',90,60),I,sp); fr=hdr(zblur(fr,.012+.022*math.exp(-p*7)))
    return flash(fr,.9*math.exp(-t*16),(255,240,200))
def s_hit(u,t):
    z=ZC(17); s=144; k=1.3; h_=H(s)*k; v=t; I=[world('green'),mon(s,(0,2+16*v-14*v*v,z-22*v),PI+v*5,.5+v*3,k),mon(140,(-17,0,z-14),PI,t+.3,1.2),mon(143,(17,0,z-12),PI,t+.8,1.1)]; sx,sy=shake(t,.5*math.exp(-v*5))
    sp=burst((0,h_*.55,z+3),v+.02,140,36,[(255,214,60),(255,255,255),(255,96,64),(90,220,255)],4,.8); fr=hdr(zblur(shoot(head(look((4+3*v+sx,5.5+sy,z+29-2*v),(0,h_*.6+2,z)),70,'hdr',60,40),I,sp),.05*math.exp(-v*8))); return flash(fr,.95*math.exp(-v*13))
SH=[(0,4,s_sleep),(4,8,s_wake)]+[(8+i,9+i,s_star(i)) for i in range(8)]+[(16,20,s_scope),(20,38,s_fly),(38,40,s_hit),(40,49,s_egg),(49,53,s_boss)]+[(53+i,54+i,s_gun(i)) for i in range(3)]+[(56,64,s_end)]
RED=((255,96,72),(255,190,60)); W_=((255,255,255),None)
TI=[(58.2,64,'SNIPE FOR\nMONSTERS',230,((255,255,255),(255,214,60)),400)]
def frame(t):
    new_frame(); b=t/B+1e-6
    for a,z,f in SH:
        if a<=b<z or z==64 and b>=64: break
    fr=f(min(1,(b-a)/(z-a)),t-a*B).copy()
    for a,z,s,sz,(c1,c2),y in TI:
        if a<=b<z: title(fr,s,(b-a)*B+.03,y,sz,c1,c2,maxw=980)
    if b>=58.9: put(fr,_icon(),540,1080,1.05*pop((b-58.9)*B))
    return fr
from cut import _icon
if __name__=='__main__':
    ids=sorted({s for s,_,_ in HORDE}|{s for s,_,_ in STAR}|{i*8+j for i in range(18) for j in(4,7)}|{144}); sim(ids,'walk') if 0 else sim(ids,'walk'); sim(ids,'idle')
    if sys.argv[1]=='render':
        setss(1.25); tm=time.time(); o='/tmp/film/v5b.tmp.mp4'
        P=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','1080x1920','-r','30','-i','-','-c:v','libx264','-crf','18','-preset','veryfast','-pix_fmt','yuv420p','-vf','scale=out_color_matrix=bt709','-color_primaries','bt709','-color_trc','bt709','-colorspace','bt709',o],stdin=subprocess.PIPE)
        for i in range(int(sys.argv[2]) if len(sys.argv)>2 else 0,round(END*30)):
            P.stdin.write(frame(i/30).tobytes())
            if i%60==0: print(i,int(time.time()-tm),flush=True)
        P.stdin.close(); assert P.wait()==0; os.rename(o,'/tmp/film/v5.mp4'); print('done')
    else:
        setss(1); ims=[]
        for a in sys.argv[2:]: tm=time.time(); ims.append(cv2.resize(frame(float(a)*B),(270,480),interpolation=cv2.INTER_AREA)); print(a,round(time.time()-tm,2))
        while len(ims)%8: ims.append(ims[0]*0)
        cv2.imwrite('/tmp/film/t5.jpg',np.vstack([np.hstack(ims[i:i+8]) for i in range(0,len(ims),8)])[:,:,::-1],[1,88])
