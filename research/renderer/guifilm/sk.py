#!/usr/bin/env python3
"""sk.py LOG OUTDIR|- [--vw 1280 --vh 720 --k 1 --bg PNG --mp4 FILE --fps 30 --from T --to T --cur 1]  renders the change log of film.luau with Skia"""
import sys, os, json, math, argparse, functools, subprocess
sys.path.insert(0,'/tmp/guifilm/py'); sys.path.insert(0,'/home/claude/sfm/research/renderer/gui')
os.environ.setdefault('SFM_GUI_FONT','/home/claude/sfm/research/renderer/gui/FredokaOne-Regular.ttf')
import skia, numpy as np
import gui_render as G
from PIL import Image
g,u2,ud,v2,c3=G.g,G.u2,G.ud,G.v2,G.c3
@functools.lru_cache(None)
def _tw(s,px): return G.font(px).getlength(s) if s else 0
G.text_w=lambda s,px:_tw(s,max(1,int(round(px))))
_fit=G.fit_text
@functools.lru_cache(200000)
def fit(s,w,h,mx,mn,wr): return _fit(s,w,h,mx,mn,wr)
_lay=G.layout
def lay(n,rect,S):
    if not n.p.get('Visible',True): n.rect=rect; n.S=S; return
    if n.cls=='ViewportFrame': n.rect=rect; n.S=S; return
    _lay(n,rect,S)
G.layout=lay
COMP={'UICorner','UIStroke','UIGradient','UIListLayout','UIGridLayout','UIPadding','UIScale','UITextSizeConstraint','UIAspectRatioConstraint','UISizeConstraint','UIShadow'}
class T:
    __slots__=('id','cls','p','all','kids','comp','parent','rect','S','canvas','contentRect','order','vp','vcam','scrollY','M','clip','textlines','vpv')
class Tree:
    def __init__(s): s.n={}; s.root=None; s.o=0
    def new(s,i,pid,cls,p):
        t=T(); t.id,t.cls,t.p,t.all,t.kids,t.comp,t.parent=i,cls,p,[],[],{},None; t.rect=(0,0,0,0); t.S=1; t.order=s.o; s.o+=1; t.canvas=None; t.vp=None; t.vcam=None; t.scrollY=0; t.vpv=0
        s.n[i]=t; q=s.n.get(pid)
        if q: t.parent=q; q.all.append(t); s.fix(q); s.touch(q)
        else: s.root=t
    def fix(s,q):
        q.comp={}; q.kids=[]
        for k in q.all:
            if k.cls in COMP:
                if k.cls in('UIStroke','UIShadow'): q.comp.setdefault(k.cls,[]).append(k)
                else: q.comp.setdefault(k.cls,k)
            else: q.kids.append(k)
    def touch(s,q):
        while q:
            if q.cls=='ViewportFrame': q.vp=None; q.vpv+=1; return
            q=q.parent
    def drop(s,i):
        t=s.n.pop(i,None)
        if not t: return
        if t.parent and t in t.parent.all: t.parent.all.remove(t); s.fix(t.parent); s.touch(t.parent)
        def r(x):
            for k in x.all: s.n.pop(k.id,None); r(k)
        r(t)
    def chg(s,i,p):
        t=s.n.get(i)
        if t: t.p.update(p)
def col(c,a=1): return skia.Color4f(float(c[0]),float(c[1]),float(c[2]),float(max(0,min(1,a))))
tf=skia.Typeface.MakeFromFile(os.environ['SFM_GUI_FONT'])
@functools.lru_cache(None)
def font(px): 
    f=skia.Font(tf,px); f.setEdging(skia.Font.Edging.kAntiAlias); f.setSubpixel(True); return f
def rrect(x0,y0,x1,y1,rs):
    r=skia.RRect(); m=min(x1-x0,y1-y0)/2
    r.setRectRadii(skia.Rect.MakeLTRB(x0,y0,x1,y1),[skia.Point(max(0,min(v,m)),max(0,min(v,m))) for v in rs]); return r
def shader(gr,base,alpha,x,y,w,h):
    """UIGradient -> skia shader. base colour x gradient colour, alpha x (1-transparency)"""
    rot=math.radians(g(gr,'Rotation',0) or 0); off=v2(gr,'Offset',(0,0)); c,s=math.cos(rot),math.sin(rot)
    L=max(1e-6,min(w/max(abs(c),1e-6),h/max(abs(s),1e-6)))
    cx,cy=x+w*(.5+off[0]),y+h*(.5+off[1])
    cs=gr.p.get('Color'); ns=gr.p.get('Transparency')
    cs=cs['v'] if cs else [[0,1,1,1],[1,1,1,1]]; ns=ns['v'] if ns else [[0,0],[1,0]]
    ts=sorted({k[0] for k in cs}|{k[0] for k in ns})
    ct=[k[0] for k in cs]; nt=[k[0] for k in ns]
    C=[]
    for t in ts:
        C.append(skia.Color4f(*[float(np.interp(t,ct,[k[j+1] for k in cs])*base[j]) for j in range(3)],float(alpha*(1-np.interp(t,nt,[k[1] for k in ns])))))
    P=[skia.Point(cx-c*L/2,cy-s*L/2),skia.Point(cx+c*L/2,cy+s*L/2)]
    return skia.GradientShader.MakeLinear(P,[q.toColor() for q in C],ts)
_vp={}
def vpimg(n,w,h):
    if n.vp is None:
        n.vp=[]; n.vcam=None; st=list(n.kids)
        while st:
            k=st.pop()
            if k.cls in('Part','WedgePart'): n.vp.append(k)
            if k.cls=='Camera': n.vcam=k
            st+=k.all
        n.vp.sort(key=lambda k:k.id)
    if not n.vp or n.vcam is None: return None
    cam=n.vcam.p.get('CFrame'); 
    cf=tuple(round(q,1) for q in cam['v'][:3]) if cam else 0
    big=max(w,h); key=(n.id,n.vpv); old=_vp.get(key)
    if old and old[1]>=big*.8 and (old[2]==cf or big<90): return old[0]
    # same picture somewhere else? key on content
    sz=int(math.ceil(max(48,big*1.15))); W,H=max(8,int(sz*w/big)),max(8,int(sz*h/big))
    sig=(len(n.vp),tuple(round(q,2) for q in n.vp[0].p['Size']['v']),str(n.vp[0].p.get('Color')),str(n.vp[-1].p.get('CFrame')),cf,W,H,str(n.p.get('ImageColor3')),str(n.p.get('Ambient')))
    im=_vp.get(sig); fn='/tmp/guifilm/vpc/'+__import__('hashlib').md5((repr(sig)+repr([(k.p.get('CFrame'),k.p.get('Color')) for k in n.vp[::9]])).encode()).hexdigest()+'.npy'
    if im is None and os.path.exists(fn): im=skia.Image.fromarray(np.load(fn),colorType=skia.kRGBA_8888_ColorType); _vp[sig]=im
    if im is None:
        G._vpcache.clear()
        rgb,a=G.viewport_layer(n,W*2,H*2)
        arr=np.dstack([rgb*a[...,None],a]); arr=arr[:H*2,:W*2].reshape(H,2,W,2,4).mean((1,3)); arr=(np.clip(arr,0,1)*255).astype(np.uint8).copy()
        np.save(fn,arr); im=skia.Image.fromarray(arr,colorType=skia.kRGBA_8888_ColorType); _vp[sig]=im
    _vp[key]=(im,sz,cf); return im
LIN=skia.SamplingOptions(skia.FilterMode.kLinear,skia.MipmapMode.kLinear)
def draw(cv,n,al):
    x,y,w,h=n.rect; S=n.S
    if w<.3 or h<.3: return
    r=G.corner_r(n,w,h,S); rs=G.corner_rs(n,w,h,S) or (r,)*4
    p=skia.Paint(AntiAlias=True); gr=n.comp.get('UIGradient')
    if gr is not None and g(gr,'Enabled',True) is False: gr=None
    for s in n.comp.get('UIShadow',[]):
        bl=ud(s,'BlurRadius'); so=u2(s,'Offset'); q=skia.Paint(AntiAlias=True,Color4f=col(c3(s,'Color',(0,0,0)),al*(1-(g(s,'Transparency',0) or 0))))
        sig=(bl[0]*min(w,h)+bl[1]*S)/2
        if sig>.3: q.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle,sig))
        dx,dy=so[0]*w+so[1]*S,so[2]*h+so[3]*S
        cv.drawRRect(rrect(x+dx,y+dy,x+w+dx,y+h+dy,rs),q)
    ist=n.cls in G.TEXT; border=[]; ts=None
    for s in n.comp.get('UIStroke',[]):
        if g(s,'Enabled',True) is False: continue
        if g(s,'ApplyStrokeMode','Contextual')=='Border' or not ist: border.append(s)
        else: ts=ts or s
    border.sort(key=lambda s:g(s,'ZIndex',1) or 0)
    def stroke(s):
        a0,a1=G.stroke_span(s,w,h,S); a=al*(1-(g(s,'Transparency',0) or 0))
        if a1-a0<=0 or a<=0: return
        q=skia.Paint(AntiAlias=True); sg=s.comp.get('UIGradient'); bc=c3(s,'Color',(0,0,0))
        if sg is not None: q.setShader(shader(sg,bc,a,x-a1,y-a1,w+2*a1,h+2*a1))
        else: q.setColor4f(col(bc,a))
        f=lambda e:rrect(x-e,y-e,x+w+e,y+h+e,[max(0,v+e) if v>0 else 0 for v in rs])
        if min(w,h)+2*a0<=0: cv.drawRRect(f(a1),q)
        else: cv.drawDRRect(f(a1),f(a0),q)
    late=[]
    for s in border:
        if g(s,'BorderStrokePosition','Outer')!='Outer' or any(ud(s,'BorderOffset')): late.append(s)
        else: stroke(s)
    bt=g(n,'BackgroundTransparency',0)
    if bt<1 and n.cls!='ViewportFrame':
        bc=c3(n,'BackgroundColor3',(.64,.64,.65)); a=al*(1-bt)
        if gr is not None: p.setShader(shader(gr,bc,a,x,y,w,h))
        else: p.setColor4f(col(bc,a))
        cv.drawRRect(rrect(x,y,x+w,y+h,rs),p)
    for s in late: stroke(s)
    if n.cls=='ViewportFrame':
        im=vpimg(n,w,h)
        if im: cv.drawImageRect(im,skia.Rect.MakeXYWH(x,y,w,h),LIN,skia.Paint(Alphaf=al*(1-(g(n,'ImageTransparency',0) or 0))))
    if ist: text(cv,n,al,S,ts,gr)
def text(cv,n,al,S,st,gr):
    txt=g(n,'Text','') or ''; c=c3(n,'TextColor3',(0,0,0)); tt=g(n,'TextTransparency',0) or 0
    if not txt or tt>=1: return
    rich=bool(g(n,'RichText',False)); plain=G.strip_rich(txt) if rich else txt
    x,y,w,h=n.rect; pl,pt,pr,pb=G.pad_of(n,w,h,S); x+=pl;y+=pt;w-=pl+pr;h-=pt+pb
    # measured at 4x so that growing text is smooth
    K=4
    if g(n,'TextScaled',False):
        tc=n.comp.get('UITextSizeConstraint'); q=S*K
        dw,dh=round(w/S,1),round(h/S,1); mx=(g(tc,'MaxTextSize',100) if tc else 100)
        px,lines=fit(plain,dw*K,dh*K,mx*K,1,True); px=px/K*S
    else:
        px=(g(n,'TextSize',14) or 14)*S; lines=G.wrap(plain,px,w) if g(n,'TextWrapped',False) else plain.split('\n')
    if px<.5: return
    f=font(round(px,2)); lh=px*G.LINE_H; asc,desc=G.font(100).getmetrics(); asc,desc=asc*px/100,desc*px/100
    xa=g(n,'TextXAlignment','Center'); ya=g(n,'TextYAlignment','Center'); tot=lh*len(lines)
    ty=y+(0 if ya=='Top' else (h-tot)/2 if ya=='Center' else h-tot)
    pos=[]
    for i,ln in enumerate(lines):
        lw=f.measureText(ln); lx=x+(0 if xa=='Left' else (w-lw)/2 if xa=='Center' else w-lw)
        pos.append((ln,lx,ty+i*lh+(lh-asc-desc)/2+asc,lw))
    if st is not None and g(st,'Enabled',True) is not False:
        a=al*(1-(g(st,'Transparency',0) or 0))*(1-tt)
        q=skia.Paint(AntiAlias=True,Style=skia.Paint.kStrokeAndFill_Style,StrokeWidth=2*g(st,'Thickness',1)*S,StrokeJoin=skia.Paint.kRound_Join,Color4f=col(c3(st,'Color',(0,0,0)),a))
        for ln,lx,ly,_ in pos: cv.drawString(ln,lx,ly,f,q)
    if rich:
        runs=G.rich_runs(txt,c); i=0; pl_=''.join(t for t,_ in runs); k=0
        for ln,lx,ly,_ in pos:
            k=pl_.find(ln,k); e=k+len(ln); o=0; cx=lx
            for t,cc in runs:
                a,b=max(k,o),min(e,o+len(t)); o+=len(t)
                if b>a:
                    s=pl_[a:b]; cv.drawString(s,cx,ly,f,skia.Paint(AntiAlias=True,Color4f=col(cc or c,al*(1-tt)))); cx+=f.measureText(s)
            k=e
        return
    q=skia.Paint(AntiAlias=True)
    if gr is not None: q.setShader(shader(gr,c,al*(1-tt),*n.rect))
    else: q.setColor4f(col(c,al*(1-tt)))
    for ln,lx,ly,_ in pos: cv.drawString(ln,lx,ly,f,q)
def visit(cv,n,al):
    if n.cls not in G.GUI and n.cls!='ScreenGui': return
    if not g(n,'Visible',True): return
    x,y,w,h=n.rect
    if n.cls in G.GUI and (g(n,'ClipsDescendants',False) or n.cls=='ScrollingFrame') and cv.quickReject(skia.Rect.MakeXYWH(x-30,y-30,w+60,h+60)): return
    rot=g(n,'Rotation',0) or 0; cnt=cv.getSaveCount()
    if rot: cv.save(); cv.rotate(rot,x+w/2,y+h/2)
    if n.cls=='CanvasGroup':
        t=g(n,'GroupTransparency',0) or 0
        if t>=1: cv.restoreToCount(cnt); return
        cv.saveLayer(None,skia.Paint(Alphaf=1-t))
    if n.cls in G.GUI:
        if not cv.quickReject(skia.Rect.MakeXYWH(x-60,y-60,w+120,h+120)): draw(cv,n,al)
    if n.cls!='ViewportFrame':
        if g(n,'ClipsDescendants',False) or n.cls=='ScrollingFrame':
            cv.save(); cv.clipRect(skia.Rect.MakeXYWH(x,y,w,h),True)
        if n.cls=='ScrollingFrame':
            cp=v2(n,'CanvasPosition'); cv.save(); cv.translate(-cp[0],-cp[1])
        for k in sorted(n.kids,key=lambda k:(g(k,'ZIndex',1),k.order)): visit(cv,k,al)
        if n.cls=='ScrollingFrame':
            cv.restore(); th=(g(n,'ScrollBarThickness',12) or 0)*n.S
            if n.canvas and n.canvas[1]>h+1 and th:
                f=h/n.canvas[1]; bh=max(th*2,h*f); by=y+(h-bh)*(cp[1]/max(1,n.canvas[1]-h))
                cv.drawRoundRect(skia.Rect.MakeXYWH(x+w-th,by,th,bh),th/2,th/2,skia.Paint(AntiAlias=True,Color4f=col(c3(n,'ScrollBarImageColor3',(0,0,0)))))
    cv.restoreToCount(cnt)
def cursor(cv,x,y,down):
    k=.86 if down else 1
    p=skia.Path(); pts=[(0,0),(0,26),(6,20.5),(10.5,30),(15,28),(10.7,18.8),(18.6,18)]
    p.moveTo(x,y); [p.lineTo(x+a*k,y+b*k) for a,b in pts[1:]]; p.close()
    cv.drawPath(p,skia.Paint(AntiAlias=True,Style=skia.Paint.kStroke_Style,StrokeWidth=3.4,StrokeJoin=skia.Paint.kRound_Join,Color4f=col((.05,.06,.18))))
    cv.drawPath(p,skia.Paint(AntiAlias=True,Color4f=col((1,1,1))))
def main():
    a=argparse.ArgumentParser(); a.add_argument('log'); a.add_argument('out'); a.add_argument('--vw',type=int,default=1280); a.add_argument('--vh',type=int,default=720)
    a.add_argument('--k',type=float,default=1); a.add_argument('--bg',default='/tmp/guifilm/bg.png'); a.add_argument('--mp4'); a.add_argument('--fps',type=int,default=30)
    a.add_argument('--from',dest='t0',type=float,default=0); a.add_argument('--to',dest='t1',type=float,default=1e9); a.add_argument('--cur',type=int,default=1); a.add_argument('--every',type=int,default=1); o=a.parse_args()
    W,H=int(o.vw*o.k),int(o.vh*o.k); tr=Tree(); bg=None
    if os.path.isfile(o.bg): bg=skia.Image.fromarray(np.array(Image.open(o.bg).convert('RGBA').resize((o.vw,o.vh),Image.LANCZOS)),colorType=skia.kRGBA_8888_ColorType)
    if o.out!='-': os.makedirs(o.out,exist_ok=True)
    ff=None
    if o.mp4: ff=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgba','-s','%dx%d'%(W,H),'-r',str(o.fps),'-i','-','-c:v','libx264','-crf','16','-preset','fast','-pix_fmt','yuv420p',o.mp4],stdin=subprocess.PIPE)
    start=None; i=0; fi=0
    for l in open(o.log,encoding='utf-8',errors='replace'):
        t=l.rstrip('\n').split('\t')
        if t[0]=='N' and len(t)>=5: tr.new(int(t[1]),int(t[2]),t[3],json.loads('\t'.join(t[4:])))
        elif t[0]=='C' and len(t)>=3: tr.chg(int(t[1]),json.loads(t[2]))
        elif t[0]=='D' and len(t)==2: tr.drop(int(t[1]))
        elif t[0]=='F' and len(t)>=6:
            now=float(t[2]); start=now if start is None else start
            if now-start<o.t0-1e-6: continue
            if now-start>o.t1: break
            fi+=1
            if (fi-1)%o.every: continue
            su=skia.Surface(W,H); cv=su.getCanvas(); cv.scale(o.k,o.k)
            if os.path.isdir(o.bg):
                fl_=sorted(os.listdir(o.bg)); cv.drawImage(skia.Image.fromarray(np.array(Image.open(o.bg+'/'+fl_[i%len(fl_)]).convert('RGBA').resize((o.vw,o.vh),Image.LANCZOS)),colorType=skia.kRGBA_8888_ColorType),0,0)
            elif bg: cv.drawImage(bg,0,0)
            else: cv.clear(skia.Color4f(.35,.6,.4,1).toColor())
            sg=[k for k in tr.root.kids if k.cls=='ScreenGui']; sg.sort(key=lambda k:g(k,'DisplayOrder',0))
            for s in sg:
                G.layout(s,(0,0,o.vw,o.vh),1); visit(cv,s,1)
            if o.cur: cursor(cv,float(t[3]),float(t[4]),t[5]=='1')
            arr=su.toarray(colorType=skia.kRGBA_8888_ColorType)
            if ff: ff.stdin.write(arr.tobytes())
            if o.out!='-': Image.fromarray(arr[...,:3]).save('%s/%04d.png'%(o.out,i))
            i+=1
        elif t[0] not in('N','C','D'): 
            if l.startswith(('WARN','TASK','#','ERR')): print(l.rstrip()[:300])
    if ff: ff.stdin.close(); ff.wait()
    print(i,'frames')
main()
