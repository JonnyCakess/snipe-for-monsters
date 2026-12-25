from eng import *
from PIL import Image,ImageDraw,ImageFont
import random
FPS=30
FONT='/home/claude/sfm/research/renderer/gui/FredokaOne-Regular.ttf'
CFGR=[('Common','9db4e6'),('Uncommon','52d95a'),('Rare','2fa8ff'),('Epic','b05cff'),('Legendary','ffbe1e'),('Mythic','ff4668'),('Secret','6a4cb0'),('Ancient','e0a24e'),('Divine','ffe27a'),('Ethereal','4fe6f2'),('Cosmic','7a45ff'),('Eternal','ff86dc')]
def hx(h): return tuple(int(h[i:i+2],16) for i in(0,2,4))
SPN=[];RAR=[]
for m in re.finditer(r'rarities = \{([^}]*)\}.*?species = \{([^}]*)\}',CF,re.S):
    RAR+=[int(x) for x in m[1].replace(' ','').strip(',').split(',')]; SPN+=re.findall(r'"([^"]*)"',m[2])
SPN+=['Snowfang','Gingerghoul','Giftmaw','Deadnose','Crackjaw','Krampus']; RAR+=[3,4,4,5,6,7]
ZONES=re.findall(r'name = "([^"]*)", *range =',CF)[:18]; GROUND=[hx(x) for x in re.findall(r'ground = "([0-9a-f]{6})"',CF)[:18]]
assert len(SPN)==150 and len(ZONES)==18,(len(SPN),len(ZONES))
_t={}
def text(s,size,fill=(255,255,255),grad=None,ink=(20,14,60),stroke=.13,shadow=.09):
    k=(s,size,fill,ink,stroke,grad)
    if k in _t: return _t[k]
    f=ImageFont.truetype(FONT,size); w=int(size*stroke); lines=s.split('\n'); bb=[f.getbbox(l,stroke_width=w) for l in lines]; lh=int(size*1.08)
    WW=max(b[2]-b[0] for b in bb)+w*2+20; HH=lh*len(lines)+w*3+int(size*.35); im=Image.new('RGBA',(WW,HH)); 
    base=Image.new('L',(WW,HH)); d=ImageDraw.Draw(base); body=Image.new('L',(WW,HH)); d2=ImageDraw.Draw(body); sh=int(size*shadow)
    for i,l in enumerate(lines):
        x=(WW-(bb[i][2]-bb[i][0]))//2-bb[i][0]; y=w+i*lh
        for q in range(0,sh+1,2): d.text((x,y+q),l,font=f,fill=255,stroke_width=w,stroke_fill=255)
        d2.text((x,y),l,font=f,fill=255)
    a=np.zeros((HH,WW,4),np.float32); a[...,:3]=ink; a[...,3]=np.asarray(base)
    m=(np.asarray(body)/255.)[...,None]; ys=np.linspace(0,1,HH)[:,None,None]
    c=np.array(fill,np.float32)*(1-ys)+np.array(grad or fill,np.float32)*ys if grad else np.broadcast_to(np.array(fill,np.float32),(HH,WW,3))
    a[...,:3]=a[...,:3]*(1-m)+c*m; _t[k]=a.astype(np.uint8); return _t[k]
def put(fr,im,cx,cy,k=1,rot_=0,al=1):
    if al<=0 or k<=.02: return fr
    h,w=im.shape[:2]; c,s=math.cos(rot_)*k,math.sin(rot_)*k; r=math.hypot(w,h)*k/2+2; x0,y0,x1,y1=[int(v) for v in(max(0,cx-r),max(0,cy-r),min(OW,cx+r),min(OH,cy+r))]
    if x1<=x0 or y1<=y0: return fr
    M=np.array([[c,-s,cx-x0-(c*w-s*h)/2],[s,c,cy-y0-(s*w+c*h)/2]],np.float32)
    pm=im.astype(np.float32); pm[...,:3]*=pm[...,3:]/255
    q=cv2.warpAffine(pm,M,(x1-x0,y1-y0),flags=cv2.INTER_AREA if k<.7 else cv2.INTER_LINEAR); a=q[...,3:]/255*al
    fr[y0:y1,x0:x1]=np.clip(fr[y0:y1,x0:x1]*(1-a)+q[...,:3]*al,0,255).astype(np.uint8); return fr
def pop(t,over=.35):
    if t<0: return 0
    return 1+(-math.cos(t*22))*math.exp(-t*11)*1.0 if t<.6 else 1
def slam(t): return 0 if t<0 else 1+2.2*math.exp(-t*17)*math.cos(t*9)
def sm(a,b,x): x=min(1,max(0,(x-a)/(b-a))); return x*x*(3-2*x)
def title(fr,s,t,cy=300,size=120,fill=(255,255,255),grad=None,ink=(20,14,60),tilt=-.03,maxw=960,al=1):
    im=text(s,size,fill,grad,ink); k=min(1,maxw/im.shape[1])*slam(t); return put(fr,im,OW/2,cy,k,tilt*(1 if t>.3 else 1+3*(.3-t)),al*min(1,t*12) if t>=0 else 0)
YY,XX=np.mgrid[0:OH,0:OW].astype(np.float32); VIG=(1-.17*np.clip(((XX/OW-.5)**2*1.7+(YY/OH-.5)**2*1.5),0,1)**1.1*1.6)[...,None]
def grade(fr,bloom=.22,vig=True):
    s=cv2.resize(fr,(OW//4,OH//4),interpolation=cv2.INTER_AREA).astype(np.float32); s=np.clip(s-165,0,255)*1.6; s=cv2.GaussianBlur(s,(0,0),9); s=cv2.resize(s,(OW,OH)); o=fr.astype(np.float32)+s*bloom
    if vig: o*=VIG
    return np.clip(o,0,255).astype(np.uint8)
def flash(fr,a,c=(255,255,255)): return fr if a<=.01 else np.clip(fr*(1-a)+np.array(c,np.float32)*a,0,255).astype(np.uint8)
def zblur(fr,amt):
    if amt<.004: return fr
    o=fr.astype(np.float32)
    for i in range(1,5):
        k=1+amt*i; M=np.array([[k,0,OW/2*(1-k)],[0,k,OH*.45*(1-k)]],np.float32); o+=cv2.warpAffine(fr,M,(OW,OH),borderMode=cv2.BORDER_REPLICATE)
    return (o/5).astype(np.uint8)
def shake(t,a): return (math.sin(t*71)*a,math.sin(t*97+1)*a)
_w={}
def world(k):
    if k not in _w: _w[k]=add_mesh(worlds()[k])
    return inst(_w[k])
def boxmesh(parts): # (size, center, color, flags)
    import render as R; R.TRIS=[]
    for s,c,col,fl in parts:
        p=R.Part(); p.cls='Part'; p.shape='';p.mesh=None; p.cf=np.array([*c,1,0,0,0,1,0,0,0,1],float); p.size=np.array(s,float); p.color=[x/255 for x in col]; p.tr=0; p.mat='Enum.Material.Neon' if fl&2 else ''; p.surf={f:'Studs' if fl&1 else '' for f in R.FACES}; R.add_part(p)
    a=np.array(R.TRIS,np.float32); a[:,9:12]=np.clip(a[:,9:12],0,1); return add_mesh(a)
_c={}
def cached(k,f):
    if k not in _c:_c[k]=f()
    return _c[k]
def rock():
    src=open(ROOT+'/src/StarterPlayer/StarterPlayerScripts/Client/BossShow.luau').read(); P=[]
    for m in re.findall(r'\tadd\(([-\d., ]+), (\w+)\)',src):
        c=[float(x) for x in m[0].split(',')]; P.append((c[:3],c[3:6],{'top':(226,239,250),'STONE':(74,78,104),'STONE2':(52,54,78)}[m[1]],1))
    return boxmesh(P)
def bullet():
    P=[]
    for i,(w,l,z,c) in enumerate([(1.0,2.6,1.3,(222,150,40)),(1.14,.4,2.5,(170,100,20)),(.86,1.5,-.7,(240,120,60)),(.6,.7,-1.75,(250,150,80)),(.32,.4,-2.25,(255,190,120))]):
        for a in(1,.72): P.append(((w*a,w*(1.72-a),l),(0,0,z),c,0))
    return boxmesh(P)
def noob():
    sk,bl,gr=(245,205,48),(13,105,172),(75,151,75); return boxmesh([((.98,2,.98),(-.5,1,0),gr,0),((.98,2,.98),(.5,1,0),gr,0),((2,2,1),(0,3,0),bl,0),((1,1,2),(-1.5,3.4,-.6),sk,0),((1,1,2),(1.3,3.4,-.6),sk,0),((1.25,1.25,1.25),(0,4.65,0),sk,0)])
def item(i): 
    def f():
        a=pickle.load(open('/tmp/film/items.pkl','rb')); a={'scaled':a['winter'][3],'rainbow':a['rewards'][6],'gift':a['winter'][2]}[i].copy(); v=a[:,:9].reshape(-1,3); lo,hi=v.min(0),v.max(0); a[:,:9]=((v-[(lo[0]+hi[0])/2,lo[1],(lo[2]+hi[2])/2])/(hi[1]-lo[1])).reshape(-1,9); return add_mesh(a)
    return cached('item'+i,f)
def walker(s,pos,yaw,t,k=1,sp=1,**kw): # the game's hop
    ph=t*9*sp+s; return inst(monster(s),(pos[0],pos[1]+abs(math.sin(ph))*.9*k,pos[2]),rot(yaw,0,math.sin(ph)*.09),(k*(1+.03*math.sin(ph*2)),k*(1-.04*math.sin(ph*2)),k),**kw)
def burst(o,t,n,sp,cols,seed=1,size=.5,g=26,mode=2,life=1.2):
    r=random.Random(seed); S=[]
    if t<0: return S
    for i in range(n):
        a,b=r.uniform(0,6.283),r.uniform(-.5,1.2); v=sp*r.uniform(.35,1); d=np.array([math.cos(a)*math.cos(b),math.sin(b),math.sin(a)*math.cos(b)])*v; p=np.array(o)+d*(1-math.exp(-t*2.2))/2.2*1.6+[0,-g*t*t/2*.5,0]; c=r.choice(cols); al=max(0,1-t/life/r.uniform(.6,1))
        S.append((*p,size*r.uniform(.5,1.3)*(.4+.6*al),c[0]/255,c[1]/255,c[2]/255,min(1,al*2),mode))
    return S
def snow(e,t,n=420,box=70):
    r=random.Random(5); S=[]
    for i in range(n):
        x,y,z=r.random(),r.random(),r.random(); p=[(x*box*2+math.sin(t+i)*.8-e[0])%(2*box)-box+e[0],((y*50-t*9*(.7+y*.6))%50)-14+e[1],(z*box*2+t*2-e[2])%(2*box)-box+e[2]]; S.append((*p,.13+.12*z,1,1,1,.9,0))
    return S
def scope(fr,cx=540,cy=900,r=505,recoil=0):
    d=np.sqrt((XX-cx)**2+(YY-cy-recoil)**2); o=fr.astype(np.float32); o*=np.clip((r-d)/3,0,1)[...,None]*(1-.55*np.clip((d-r*.72)/(r*.28),0,1)**2)[...,None]; ring=np.clip(1-abs(d-r-7)/9,0,1)[...,None]; o=o*(1-ring)+np.array([54,120,140])*ring
    o=np.clip(o,0,255).astype(np.uint8); y=int(cy+recoil)
    for g in((-r,-70),(70,r)):
        cv2.line(o,(int(cx+g[0]),y),(int(cx+g[1]),y),(8,8,14),7,cv2.LINE_AA); cv2.line(o,(cx,int(y+g[0])),(cx,int(y+g[1])),(8,8,14),7,cv2.LINE_AA)
    cv2.circle(o,(cx,y),7,(255,50,60),-1,cv2.LINE_AA); return o
FACE=math.pi # monsters' glb faces +z after our flip? set by test
