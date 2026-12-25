# "it's coming" style: 16:9, bars open, one zone per beat, inverted title, lobby cuts on the beat
import eng; eng.OW,eng.OH=1920,1080
import cut; from cut import *
import subprocess,time
B=.3655; T0=0; END=11.7
LIGHTS['hdr']=dict(sun=(.42,.78,.46),top=(.02,.50,.98),hor=(.45,.90,1.0),sE=(1.12,1.02,.86),aE=(.52,.55,.62),fog=(260,.0016,.62,.88,1.0,.5),cc=(1,1,1,0,.12,.2))
rg=np.random.default_rng(5)
def _clouds():
    o=np.zeros((OH,OW*2),np.float32)
    for i in range(16):
        cx,cy,s=rg.uniform(0,OW*2),rg.uniform(40,560),rg.uniform(.6,1.5)
        for j in range(26): cv2.circle(o,(int(cx+rg.normal(0,105)*s),int(cy-abs(rg.normal(0,38))*s)),int(rg.uniform(18,62)*s),1,-1)
    n=sum(cv2.resize(rg.random((OH//k,OW*2//k)).astype(np.float32),(OW*2,OH),interpolation=cv2.INTER_CUBIC)*w for k,w in((90,.5),(40,.3),(16,.2)))
    o=cv2.GaussianBlur(o,(0,0),15); return cv2.GaussianBlur(np.clip((o-.3+(n-.5)*.75)*2.4,0,1),(0,0),3)*np.clip(.72+n*.4,0,1)
CL=_clouds()
def sky(fr,off=0):
    x=int(off)%OW; f=fr.astype(np.float32); m=np.clip((f[...,2]-150)/60,0,1)*np.clip((f[...,2]-f[...,0]-38)/50,0,1); m=cv2.erode(m,np.ones((3,3))); m[700:]=0
    a=(CL[:,x:x+OW]*m)[...,None]*.92; return (f*(1-a)+np.array([250,252,255])*a).astype(np.uint8)
def hdr(fr,sat=1.38,con=1.16):
    f=fr.astype(np.float32); g=f@np.array([.3,.59,.11],np.float32); f=g[...,None]+(f-g[...,None])*sat; f=(f-118)*con+128
    s=cv2.GaussianBlur(cv2.resize(np.clip(f-190,0,90),(OW//4,OH//4)),(0,0),8); f+=cv2.resize(s,(OW,OH))*.7; b=cv2.GaussianBlur(f,(0,0),2); f+=(f-b)*.35
    return np.clip(f,0,255).astype(np.uint8)
def titlemask(s):
    def f():
        ft=ImageFont.truetype(ROOT+'/research/renderer/gui/FredokaOne-Regular.ttf',400); w=int(ft.getlength(s))+60; im=Image.new('L',(w,520)); ImageDraw.Draw(im).text((w/2,260),s,font=ft,fill=255,anchor='mm',stroke_width=9,stroke_fill=255); im=im.crop(im.getbbox()); k=min(1410/im.width,190/im.height); im=im.resize((int(im.width*k),int(im.height*k)),Image.LANCZOS)
        o=np.zeros((OH,OW),np.float32); a=np.array(im)/255.; y=int(OH*.49-a.shape[0]/2); x=(OW-a.shape[1])//2; o[y:y+a.shape[0],x:x+a.shape[1]]=a; return o[...,None]
    return cached(('tm',s),f)
def over(fr,s,t): # flipped colours inside the letters, then the opening bars
    if s: m=titlemask(s); f=fr.astype(np.float32); inv=255-cv2.GaussianBlur(f,(0,0),7)*.7-f*.3; inv=np.clip((inv-128)*1.3+132,0,255); fr=(f*(1-m)+inv*m).astype(np.uint8)
    k=sm(0,1,min(1,max(0,t-.12)/1.75)); h=int(OH/2*(k**.8)); fr=fr.copy(); fr[:OH//2-h]=0; fr[OH//2+h:]=0; return fr
def zoneshot(b,u):
    q=1-(1-u)**2.2; z0=-b*110+2; z=z0-34*q; ins=[world('green')]
    for k,s in enumerate((b*8+3,b*8+6,b*8+8,b*8+1)):
        ins.append(walker(s,((-1)**k*(5+3.5*k),0,z0-62-k*13+u*5),PI+(-.3 if k%2 else .3),u*.6+k*.3,1.3,1.5))
    fr=shoot(head(look((0,25,z),(0,21.5,z-60)),74-4*q,'hdr',150,90),ins); return hdr(sky(fr,b*130))
GN4=[os.path.basename(p)[:-4] for p in sorted(glob.glob(ROOT+'/models/guns/*.glb'))]
def cam(e0,e1,a0,a1,fov,w='green',ins=None,dx=0):
    def f(u,t):
        q=1-(1-u)**2.4; e=np.array(e0,float)*(1-q)+np.array(e1,float)*q; a=np.array(a0,float)*(1-q)+np.array(a1,float)*q
        x,sp=(ins(u,t,e) if ins else ([],[])); return hdr(sky(shoot(head(look(e,a),fov,'hdr' if w=='green' else 'winter',150,90),[world(w)]+x,sp),dx))
    return f
def pens(u,t,e): return [walker(s,(x,12,z),math.sin(t*2+i)*.5,t,1.) for i,(s,x,z) in enumerate(PN)],[]
def pens2(u,t,e): return [walker(q,(x+89,12,z),math.sin(t*2+i)*.5,t,1.) for i,((_,x,z),q) in enumerate(zip(PN,(136,120,80,128,40,112,64,16)))],[]
def lane(ss,z=30,k=1.5): return lambda u,t,e:([walker(s,((i-(len(ss)-1)/2)*11,12,z-6*abs(i-(len(ss)-1)/2)),PI+.25*math.sin(i*2),t,k) for i,s in enumerate(ss)],[])
def hero(n,p): return lambda u,t,e:([inst(gun(n),(p[0],p[1]+math.sin(t*5)*.25,p[2]),rot(1.2+t*2.2,.12),2.6)],[])
def bossS(u,t):
    k=cut.title; cut.title=lambda *a,**q:None
    try: return hdr(cut.boss(.3+u*.5),1.25,1.1)
    finally: cut.title=k
LOB=[cam((0,34,150),(0,28,112),(0,14,40),(0,16,30),72,dx=200),
 cam((-14,20,40),(10,18,44),(-2,10,90),(6,10,90),66),
 cam((-16,14,52),(8,18,40),(0,34,2),(0,36,-2),70,ins=lane((40,72,104)),dx=600),
 cam((-62,26,70),(-30,24,74),(-40,13,104),(-36,13,106),62,ins=pens),
 cam((0,21,56),(-6,18.5,51),(-10,16.5,34),(-10,16.5,34),58,dx=900),
 cam((3,23,34),(-3,21.5,37),(0,20.5,60),(0,20.5,60),56,ins=hero(GN4[-1],(0,20.5,52))),
 cam((24,18,60),(12,20,48),(50,22,4),(40,22,0),70,dx=300),
 cam((0,32,22),(6,24,40),(4,8,90),(4,8,92),70,'snow'),
 bossS,
 cam((40,26,72),(62,24,76),(50,13,104),(52,13,106),62,ins=pens2)]
FIN=cam((0,26,58),(0,21,49),(0,25,10),(0,24,10),70,ins=lane((32,56,96,144,112,88,24),14,1.6),dx=700)
def frame(t):
    n=int(t/B+1e-6); u=t/B-n
    if n<18: return zoneshot(n,u),"IT'S COMING..."
    if n<28: return LOB[n-18](u,t),"IT'S COMING..."
    return FIN(min(1,(t-28*B)/(END-28*B)),t),'SNIPE FOR MONSTERS'
def punch(fr,t): # a small zoom hit on every beat
    u=t/B-int(t/B+1e-6); return zblur(fr,.018*math.exp(-u*9))
if __name__=='__main__':
    if sys.argv[1]=='render':
        setss(1.3); O=[subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','1920x1080','-r','30','-i','-','-i','/tmp/film/a4.wav','-c:v','libx264','-crf','18','-preset','veryfast','-pix_fmt','yuv420p','-color_primaries','bt709','-color_trc','bt709','-colorspace','bt709','-vf','scale=out_color_matrix=bt709','-c:a','aac','-b:a','192k','-shortest','-movflags','+faststart',o],stdin=subprocess.PIPE) for o in('/tmp/ship/Its_Coming.mp4','/tmp/ship/Its_Here.mp4')]
        for i in range(round(END*30)):
            t=i/30; fr,s=frame(t); fr=punch(fr,t)
            for p,h in zip(O,(0,1)): p.stdin.write(over(fr,s.replace('COMING','HERE') if h else s,t).tobytes())
            if i%60==0: print(i,flush=True)
        for p in O: p.stdin.close(); assert p.wait()==0
        print('done'); sys.exit()
    setss(1); ims=[]
    for a in sys.argv[2:]:
        if a[0]=='t': t=float(a[1:]); fr,s=frame(t); fr=over(punch(fr,t),s,t)
        elif a[0]=='z': fr=over(zoneshot(int(a[1:]),.5),"IT'S COMING...",9)
        else:
            v=eval(a); w=world(v[8] if len(v)>8 else 'green'); fr=hdr(sky(shoot(head(look(v[:3],v[3:6]),v[6],'hdr',150,90),[w])))
        ims.append(cv2.resize(fr,(640,360),interpolation=cv2.INTER_AREA))
    while len(ims)%3: ims.append(ims[0]*0)
    cv2.imwrite('/tmp/film/t.jpg',np.vstack([np.hstack(ims[i:i+3]) for i in range(0,len(ims),3)])[:,:,::-1],[1,88])
