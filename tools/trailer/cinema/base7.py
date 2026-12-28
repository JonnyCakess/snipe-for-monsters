# the engine of /tmp/film in 1920x804 (cinema picture), with the camera look, the player and per zone light
import sys,math,random,ctypes,json,glob,os,io,subprocess,time
sys.path.insert(0,'/tmp/film'); import eng; eng.OW,eng.OH=1920,804
_L=ctypes.CDLL('/tmp/film7/film7.so'); eng.L=_L
import cut5; from cut5 import *
import cut,scenes
from PIL import Image,ImageDraw,ImageFont,ImageFilter
L=_L; OW,OH=1920,804
L.post.argtypes=[ctypes.c_void_p]+[ctypes.c_float]*5
def shoot7(h,I,sp=(),focus=None,ap=0,mx=16,ao=.9):
    a=(Inst*len(I))(*I); s=np.ascontiguousarray(np.array(sp,np.float32).reshape(-1,9)); o=np.empty((eng.RH,eng.RW,3),np.uint8)
    L.render(fp(h),a,len(I),fp(s),len(s),o.ctypes.data_as(ctypes.c_void_p)); L.post(o.ctypes.data_as(ctypes.c_void_p),float(h[12]),ao,float(focus or 10),float(ap if focus else 0),float(mx))
    return o if o.shape[:2]==(OH,OW) else cv2.resize(o,(OW,OH),interpolation=cv2.INTER_AREA)
Y7,X7=np.mgrid[0:OH,0:OW].astype(np.float32); VG=(1-.42*np.clip(((X7/OW-.5)**2*1.5+(Y7/OH-.5)**2*1.1),0,1)**1.0*1.5)[...,None]
def look7(fr,sat=1.16,con=1.16,tint=(1,1,1),bloom=.9,lift=0): # film look: contrast, glow, dark corners
    f=fr.astype(np.float32); g=f@np.array([.3,.59,.11],np.float32); f=g[...,None]+(f-g[...,None])*sat; f=(f-112)*con+112+lift; f*=np.array(tint,np.float32)
    s=cv2.GaussianBlur(cv2.resize(np.clip(f-175,0,120),(OW//4,OH//4),interpolation=cv2.INTER_AREA),(0,0),13); f+=cv2.resize(s,(OW,OH))*bloom; return np.clip(f*VG,0,255).astype(np.uint8)
def zb(fr,k): # speed blur from the middle
    if k<.002: return fr
    a=fr.astype(np.float32); 
    for i in(1,2,3): M=cv2.getRotationMatrix2D((OW/2,OH*.46),0,1+k*i/3*2); a+=cv2.warpAffine(fr,M,(OW,OH),borderMode=cv2.BORDER_REPLICATE).astype(np.float32)
    return (a/4).astype(np.uint8)
def fl7(fr,a,c=(255,255,255)): return fr if a<=0 else np.clip(fr*(1-a)+np.array(c)*a,0,255).astype(np.uint8)
def hx3(h): return tuple(int(h[i:i+2],16)/255 for i in(0,2,4))
# ---- the player: classic blocks with soft edges, santa hat, orange hair, black jacket (as on the icon)
def rbox(w,h,d,c,b=.07,o=(0,0,0),R=None,seg=1):
    T=[]; H_=np.array([w,h,d])/2; b=min(b,min(H_)*.95); n=seg+1
    ang=[k/seg*math.pi/2 for k in range(n)] if seg>1 else [0,math.pi/2]
    # a sphere of radius b pushed into the 8 corners
    th=[0]+[]; u=[]; 
    K=8 if seg==1 else 16; J=4 if seg==1 else 8
    def P(i,j):
        a=2*math.pi*(i+.5)/K; e=-math.pi/2+math.pi*j/J
        v=np.array([math.cos(e)*math.cos(a),math.sin(e),math.cos(e)*math.sin(a)]); return v
    def Q(v,s): return v*b+s*(H_-b)
    G=[[P(i,j) for i in range(K)] for j in range(J+1)]
    sg=lambda v:np.array([1 if v[0]>0 else -1,1 if v[1]>0 else -1,1 if v[2]>0 else -1])
    rows=[]
    for j in list(range(J//2+1))+list(range(J//2,J+1)): rows.append((j,-1 if len(rows)<=J//2 else 1))
    g=[]
    for j,sy in rows:
        r=[]
        for i in range(K):
            v=G[j][i]; a=2*math.pi*(i+.5)/K; s=np.array([1 if math.cos(a)>0 else -1,sy,1 if math.sin(a)>0 else -1]); r.append(Q(v,s))
        g.append(r)
    for j in range(len(g)-1):
        for i in range(K):
            p,q,r_,s=g[j][i],g[j][(i+1)%K],g[j+1][(i+1)%K],g[j+1][i]; T+=[(p,r_,q),(p,s,r_)]
    top,bot=g[-1],g[0]
    for i in range(1,K-1): T+=[(top[0],top[i+1],top[i]),(bot[0],bot[i],bot[i+1])]
    return tri(T,c,o,R)
def tri(T,c,o=(0,0,0),R=None):
    T=[t for t in T if np.linalg.norm(np.cross(t[1]-t[0],t[2]-t[0]))>1e-9]; a=np.zeros((len(T),20),np.float32); P=np.array(T,float)
    if R is not None: P=P@np.array(R).T
    a[:,:9]=(P+np.array(o)).reshape(-1,9); a[:,9:12]=hx3(c) if isinstance(c,str) else c; a[:,12]=1; return a
def lathe(pr,c,o=(0,0,0),K=20,bend=None): # profile (r,y)
    T=[]; g=[[np.array([r*math.cos(2*math.pi*i/K),y,r*math.sin(2*math.pi*i/K)])+(np.array(bend(y)) if bend else 0) for i in range(K)] for r,y in pr]
    for j in range(len(g)-1):
        for i in range(K): p,q,r_,s=g[j][i],g[j][(i+1)%K],g[j+1][(i+1)%K],g[j+1][i]; T+=[(p,r_,q),(p,s,r_)]
    return tri(T,c,o)
SKIN,JK,JK2,BL,PT,HA='f4d2b0','1b1d26','2c303d','2f7bff','242a38','e8641a'
def face(mood='smirk'):
    im=Image.new('RGB',(512,512),tuple(int(x*255) for x in hx3(SKIN))); d=ImageDraw.Draw(im); K=(22,20,26)
    for sx in(-1,1):
        cx=256+sx*92; d.ellipse((cx-34,176,cx+34,284),fill=K); d.ellipse((cx-20+4,190,cx+6,224),fill=(255,255,255)); d.polygon([(cx-58*1,150+ (26 if sx<0 else -4)-14),(cx+58,150+(-4 if sx<0 else 26)-14),(cx+58,150+(26 if sx<0 else 52)-14),(cx-58,150+(52 if sx<0 else 26)-14)] if 0 else [(cx-sx*-60,132),(cx-sx*60,168),(cx-sx*60,192),(cx-sx*-60,156)],fill=(168,70,18))
    if mood=='smirk': d.line([(196,366),(236,382),(290,376),(340,340)],fill=K,width=17,joint='curve'); d.ellipse((331,331,349,349),fill=K)
    else: d.pieslice((170,290,342,440),0,180,fill=K); d.rectangle((190,366,322,384),fill=(255,255,255))
    return im.filter(ImageFilter.GaussianBlur(1))
def _parts():
    P={}
    def mk(n,*a): P[n]=add_mesh(np.vstack(a))
    mk('torso',rbox(2,2,1,JK,.09),rbox(2.04,.26,1.05,BL,.05,(0,-.84,0)),rbox(.5,1.5,.06,'e9eef7',.02,(0,.14,-.5)),rbox(.34,.34,.1,'ffd34d',.04,(0,-.84,-.53)),rbox(.62,1.62,.09,JK2,.03,(-.56,.12,-.5)),rbox(.62,1.62,.09,JK2,.03,(.56,.12,-.5)),rbox(1.3,1.3,.14,JK2,.05,(0,.15,.52)))
    for n in('armL','armR'): mk(n,rbox(1,1.45,1,JK,.09,(0,-.22,0)),rbox(1.06,.26,1.06,JK2,.06,(0,.28,0)),rbox(1.04,.2,1.04,BL,.05,(0,-.86,0)),rbox(.94,.62,.94,SKIN,.1,(0,-1.2,0)))
    for n in('legL','legR'): mk(n,rbox(1,1.6,1,PT,.08,(0,-.7,0)),rbox(1.06,.5,1.12,'0f1118',.1,(0,-1.75,-.03)),rbox(1.08,.12,1.14,'e9eef7',.03,(0,-1.96,-.03)))
    mk('head',rbox(1.22,1.2,1.22,SKIN,.3,(0,.6,0),seg=2))
    H=[]; r=random.Random(4)
    for i in range(26): # hair
        a=2*math.pi*i/26; 
        if -math.pi/2-.62<((a+math.pi)%(2*math.pi)-math.pi)<-math.pi/2+.62: l=.26
        else: l=r.uniform(.62,.92)
        c=['e8641a','f47a24','cf5212'][i%3]; H.append(rbox(.25,l,.2,c,.05,(.66*math.cos(a),1.02-l/2,.66*math.sin(a)),rot(-a+math.pi/2+r.uniform(-.1,.1),0,r.uniform(-.12,.12))))
    H.append(rbox(1.32,.3,1.32,'e8641a',.12,(0,1.06,0))); mk('hair',*H)
    be=lambda y:(.0+.55*max(0,y-.5)**1.6,-.35*max(0,y-.75)**2,.62*max(0,y-.35)**1.5)
    mk('hat',lathe([(.0,.0),(.8,.0),(.88,.06),(.9,.16),(.88,.28),(.8,.34),(.7,.34)],'f5f7fb',(0,1.02,0),24),lathe([(.72,.25),(.7,.5),(.6,.8),(.45,1.1),(.28,1.4),(.12,1.62),(0,1.66)],'e0202c',(0,1.02,0),22,be),lathe([(0,-.27),(.16,-.22),(.26,-.08),(.26,.08),(.16,.22),(0,.27)],'ffffff',tuple(np.array((0,1.02+1.5,0))+be(1.62)),16))
    t=np.zeros((2,20),np.float32); q=[np.array(v,float) for v in((.46,.16,-.622),(-.46,.16,-.622),(-.46,1.08,-.622),(.46,1.08,-.622))]; uv=[(0,0),(1,0),(1,1),(0,1)]
    for n,ix in enumerate(((0,1,2),(0,2,3))): t[n,:9]=np.array([q[i] for i in ix]).ravel(); t[n,9:13]=1; t[n,13]=8; t[n,14:20]=np.array([uv[i] for i in ix]).ravel()
    for m in('smirk','happy'): P['face_'+m]=add_mesh(t.copy(),add_tex(face(m)))
    return P
def cfm(p,R): m=np.eye(4); m[:3,:3]=R; m[:3,3]=p; return m
def minst(mesh,M,k=1,**kw): return inst(mesh,M[:3,3],M[:3,:3],k,**kw)
def hero(pos,yaw=0,t=0,walk=0,aR=(0,0,0),aL=(0,0,0),lean=0,twist=0,hd=(0,0),g=None,gk=1,gp=(0,-1.25,0),gr=(0,0,0),mood='smirk',bob=1,legs=None): # stands on pos, looks to -z at yaw 0. arms: pitch, yaw, roll
    P=cached('hero',_parts); s=math.sin(t*8.2)*walk; y=3+abs(math.cos(t*8.2))*.12*walk+.03*math.sin(t*2)*bob*(1-min(1,walk))
    B_=cfm(np.array(pos,float)+[0,y-(.0),0],rot(yaw)@rot(twist*0,lean,.04*s)); T_=B_@cfm((0,0,0),rot(twist)); I=[minst(P['torso'],T_@cfm((0,0,0),np.eye(3)))]
    l0,l1=legs or (.75*s,-.75*s)
    I+=[minst(P['legL'],B_@cfm((-.5,-1,0),rot(0,-lean+l0))),minst(P['legR'],B_@cfm((.5,-1,0),rot(0,-lean+l1)))]
    AR=T_@cfm((1.5,.55,0),rot(aR[1],aR[0]-(.6*s if aR==(0,0,0) else .05*s),aR[2])); AL=T_@cfm((-1.5,.55,0),rot(aL[1],aL[0]+(.6*s if aL==(0,0,0) else .05*s),aL[2])); I+=[minst(P['armR'],AR),minst(P['armL'],AL)]
    HD=T_@cfm((0,1,0),rot(hd[0]-twist*.9,hd[1])); I+=[minst(P[k],HD) for k in('head','hair','hat','face_'+mood)]; G=None
    if g: G=AR@cfm(gp,rot(*gr)); I.append(minst(gun(g)[0],G,gk))
    return I,G
ZL={ # light per zone: like another film set each time
 'day':dict(sun=(.5,.62,.5),top=(.09,.40,.80),hor=(.62,.88,1.0),sE=(1.25,1.12,.90),aE=(.40,.46,.58),fog=(120,.004,.45,.75,.98,.55),cc=(1,1,1,0,.1,.16)),
 'lobby':dict(sun=(.5,.6,-.45),top=(.10,.40,.78),hor=(.66,.88,1.0),sE=(1.28,1.12,.88),aE=(.36,.42,.56),fog=(140,.004,.45,.72,.95,.5),cc=(1,1,1,0,.1,.14)),
 'candy':dict(sun=(.4,.6,.6),top=(.35,.12,.55),hor=(1,.62,.80),sE=(1.25,.92,.95),aE=(.50,.36,.50),fog=(60,.008,1,.55,.75,.6),cc=(1,1,1,0,.1,.12)),
 'frost':dict(sun=(.4,.55,.6),top=(.10,.24,.55),hor=(.72,.86,1),sE=(.88,.98,1.15),aE=(.38,.46,.64),fog=(50,.010,.74,.87,1,.7),cc=(1,1,1,0,.1,.06)),
 'crystal':dict(sun=(-.4,.6,.6),top=(.05,.02,.22),hor=(.42,.20,.80),sE=(.86,.72,1.35),aE=(.44,.36,.80),fog=(50,.010,.32,.16,.66,.7),cc=(1,1,1,0,.12,.2)),
 'lava':dict(sun=(-.5,.5,.6),top=(.20,.04,.07),hor=(.95,.36,.12),sE=(1.5,.86,.52),aE=(.50,.26,.26),fog=(45,.010,.42,.09,.04,.7),cc=(1,1,1,0,.14,.2)),
 'neon':dict(sun=(-.5,.6,.5),top=(.05,.02,.16),hor=(.62,.12,.70),sE=(1.05,.72,1.35),aE=(.40,.28,.66),fog=(45,.010,.24,.04,.38,.7),cc=(1,1,1,0,.14,.25)),
 'void':dict(sun=(.5,.6,.6),top=(.05,.03,.16),hor=(.44,.22,.72),sE=(1.15,1.0,1.3),aE=(.38,.34,.60),fog=(60,.008,.14,.07,.30,.65),cc=(1,1,1,0,.12,.14))}
def head7(e,at,fov,li,roll=0,shH=45,shD=30): return head(look(e,at,roll),fov,ZL[li] if isinstance(li,str) else li,shH,shD)
