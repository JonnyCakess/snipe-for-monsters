"""film.py <shot|train|drop> <out> --src before|now --arg '{...}' [--sheet a,b] ; SIZE=480x270 env"""
import sys,os,argparse,subprocess,re,glob
a=argparse.ArgumentParser(); a.add_argument('scene'); a.add_argument('out'); a.add_argument('--src',default='now'); a.add_argument('--arg',default=''); a.add_argument('--sheet',default=''); a.add_argument('--every',type=int,default=2); a.add_argument('--cols',type=int,default=6); a.add_argument('--tier',default='Full'); a.add_argument('--world',default='green'); a.add_argument('--fps',type=int,default=30); a.add_argument('--norender',action='store_true'); a=a.parse_args()
sys.path.insert(0,'/tmp/team/guns/film')
from eng import *
import eng, render as R
from PIL import Image,ImageDraw,ImageFont
SRC='/tmp/team/guns/before_src' if a.src=='before' else ROOT+'/src'
C=SRC+'/StarterPlayer/StarterPlayerScripts/Client/'; SH=SRC+'/ReplicatedStorage/Shared/'
rd=lambda p:open(p,encoding='utf-8').read()
def lstr(s):
    l=1
    while ']'+'='*l+']' in s: l+=1
    return '['+'='*l+'[\n'+s+']'+'='*l+']'
DN=re.findall(r'\{ name = "(\w+)",\s+gain',CF); GN=re.findall(r'\{ name = "([^"]+)",\s+cost = [^}]*rarity',CF)
arg=dict(shot='s=14,gun=3',train='gun=3,dummy=1,dh=8,scene="train"',drop='gun=8')[a.scene]
if a.arg: arg+=','+a.arg
SIZES=dict(re.findall(r'\[(\d+)\] = \{ ([\d.]+)',VS))
out=['SOURCES = {}']
names=['Config','WildPath','ModelKit','GearMeshes'];cl=['FxTier','Vfx','Effects','BulletCam','GunDrop','ModeController','Cinematic','BossShow']
for n in names: out.append('SOURCES["%s"] = %s'%(n,lstr(rd(SH+n+'.luau'))))
for n in cl: out.append('SOURCES["%s"] = %s'%(n,lstr(rd(C+n+'.luau'))))
B=ROOT+'/research/renderer/bullet/'
out+=[rd(B+'mock_client.luau'),'ARG={%s}'%arg,'SIZES={%s}'%','.join('[%s]=%s'%x for x in SIZES.items())]
FX='STUB(Client, "Audio", setmetatable({ SoundBank = {} }, { __index = function() return function() end end }))\nMODULE(Client, "FxTier", "FxTier") MODULE(Client, "Vfx", "Vfx") MODULE(Client, "Effects", "Effects")\n'
D='/tmp/team/guns/film/'
if a.scene=='shot':
    b=rd(B+'test_bulletcam.luau'); b=b[:b.index('-- fires a shot, steps')]
    b=b.replace('STUB(Client, "Effects", Effects)',FX+'Effects = require(Client.Effects)\nSTUB(SHARED, "MonsterBuilder", { Build = function(s) local m = Instance.new("Model") m.Name = "MON" local p = Instance.new("Part") p.Size = Vector3.new(4,SIZES[s],4) p:SetAttribute("glb", "M"..s) p.Parent = m m.PrimaryPart = p return m end })')
    out+=[b,rd(D+'dump.luau'),'require(Client.FxTier).Set("%s")'%a.tier,rd(D+'shot.luau')]
else:
    G=ROOT+'/tests/gundrop/'; s=rd(G+'setup.luau')
    i=s.index('STUB(Client, "Effects"'); j=s.index('STUB(Client, "WildRenderer"')
    s=s[:i]+FX+s[j:].replace('MODULE(Client, "FxTier", "FxTier")\n','')
    out+=[rd(G+'rt.luau'),s,rd(D+'rigweld.luau'),rd(D+'dump.luau'),'FxTier.Set("%s")'%a.tier,rd(D+'rig.luau')]
P='/tmp/team/guns/work_%s'%a.out
open(P+'.luau','w').write('\n'.join(out).replace('TICK, FPS = 1 / 60, 30','TICK, FPS = 1 / 60, %d'%a.fps))
r=subprocess.run(['/tmp/luau/luau',P+'.luau'],capture_output=True,text=True)
bad=[l for l in r.stdout.splitlines() if 'WARN' in l or 'ERROR' in l or 'FAIL' in l]
print(bad[:6],r.stderr[-1500:])
fl=lambda s:[float(x) for x in s.split(',')]
fr=[]
for l in r.stdout.splitlines():
    t=l.split('|')
    if t[0]=='F': fr.append(dict(label=t[1],cf=fl(t[2]),fov=float(t[3]),t=float(t[4]),X=[],B=[],T=[],O=(0,'false')))
    elif t[0] in('X','B','T') and fr: fr[-1][t[0]].append(t[1:])
    elif t[0]=='O' and fr: fr[-1]['O']=(float(t[1]),t[2])
print(len(fr),'frames')
if a.norender: sys.exit()
setss(1.0)
WT=worlds()[a.world]; ey=np.array([f['cf'][:3] for f in fr])[::10]; c=WT[:,:9].reshape(-1,3,3).mean(1); ex=np.abs(WT[:,:9].reshape(-1,3,3)-c[:,None]).max((1,2)); dm=np.min([np.linalg.norm(c-e,axis=1) for e in ey],0); WT=WT[dm-ex<np.maximum(110,ex*25)]; WT=WT[WT[:,12]>.5].copy(); WT[:,12]=1; print('world',len(WT))
W=add_mesh(WT); DYN=add_mesh(np.zeros((1,20),np.float32))
L.set_mesh.argtypes=[ctypes.c_int,FP,ctypes.c_int,ctypes.c_int]
def mk(t):
    p=R.Part(); p.id=1;p.pid=0; p.cls=t[0]; p.shape=t[1].replace('Enum.PartType.',''); p.cf=np.array(fl(t[2])); p.size=np.array(fl(t[3])); p.color=fl(t[4]); p.tr=float(t[5]); p.mat=t[6]; p.path=t[11]; p.mesh=None
    st='Studs' if 'Studs' in t[7] else ''; fs='Studs' if 'Studs' in t[8] else ''
    p.top=st;p.front=fs; p.surf={'Top':st,'Front':fs,'Bottom':fs,'Back':fs,'Left':fs,'Right':fs}; return p
def beam(t,eye):
    Q=[np.array(fl(x)) for x in t[:4]]; w0,w1=float(t[4]),float(t[5]); col=fl(t[6]); al=1-float(t[7]); n=int(float(t[8])); pts=[]
    for i in range(n+1):
        u=i/n; v=1-u; p=Q[0]*v**3+Q[1]*3*v*v*u+Q[2]*3*v*u*u+Q[3]*u**3; d=(Q[1]-Q[0])*3*v*v+(Q[2]-Q[1])*6*v*u+(Q[3]-Q[2])*3*u*u
        if np.linalg.norm(d)<1e-9: d=Q[3]-Q[0]
        s=np.cross(d,eye-p); m=np.linalg.norm(s); s=s/m if m>1e-9 else np.array([0,1,0]); w=w0+(w1-w0)*u; pts.append((p+s*w/2,p-s*w/2))
    for i in range(n):
        (a0,a1),(b0,b1)=pts[i],pts[i+1]
        for tri in((a0,b0,b1),(a0,b1,a1)):
            if np.dot(np.cross(tri[1]-tri[0],tri[2]-tri[0]),eye-tri[0])<0: tri=tri[::-1]
            R.addtri(*tri,col,min(al,1),6)
FONT=ROOT+'/research/renderer/gui/FredokaOne-Regular.ttf'
yy,xx=np.mgrid[0:OH,0:OW].astype(np.float32)
def scope(im):
    r=min(OW,OH)*.46; d=np.hypot(xx-OW/2,yy-OH/2); o=im.astype(np.float32)*np.clip(r-d,0,1)[...,None]; k=np.clip(1-abs(d-r-OH*.008)/(OH*.01),0,1)[...,None]; o=o*(1-k)+np.array([31,106,128])*k; o=o.astype(np.uint8); w=max(2,OH//90); g=OH//14
    cx,cy=OW//2,OH//2; r=int(r)
    for p,q in(((cx-r,cy),(cx-g,cy)),((cx+g,cy),(cx+r,cy)),((cx,cy-r),(cx,cy-g)),((cx,cy+g),(cx,cy+r))): cv2.line(o,p,q,(0,0,0),w)
    return o
FL=None; imgs=[]
FR='/tmp/team/guns/fr_%s'%a.out; os.makedirs(FR,exist_ok=True); [os.remove(x) for x in glob.glob(FR+'/*')]
for n,f in enumerate(fr):
    R.TRIS=[]; ins=[inst(W)]; eye=np.array(f['cf'][:3])
    for x in f['X']:
        g=x[9]; tint=fl(x[10]) if x[10] else None
        if g:
            m=monster(int(g[1:])) if g[0]=='M' else glb(ROOT+'/models/dummies/%s_Dummy.glb'%DN[int(g[1:])-1],8)
            c=fl(x[2]); M=np.array([c[3:6],c[6:9],c[9:12]]).T; s=1; pos=np.array(c[:3])
            if g[0]=='D': pos=pos+M@np.array([0,-float(x[3].split(',')[1])/2,0])
            i=inst(m,pos,M,s)
            if tint: i.tint[:]=[*tint[:3],tint[3]*.4]; i.emis=tint[3]*.75 if min(tint[:3])>.5 else 0
            ins.append(i); continue
        p=mk(x)
        if tint: p.color=[p.color[k]*(1-tint[3])+tint[k]*tint[3] for k in range(3)]
        if 'Cylinder' in x[1] and 'Neon' in x[6]: R.cylinder(p,p.color,1-p.tr,6,seg=24)
        else: R.add_part(p)
    for b in f['B']: beam(b,eye)
    if R.TRIS:
        d=np.ascontiguousarray(np.array(R.TRIS,np.float32).reshape(-1,20)); L.set_mesh(DYN,fp(d),len(d),-1); ins.append(inst(DYN))
    cam=(eye,np.array(f['cf'][3:6]),np.array(f['cf'][6:9]),-np.array(f['cf'][9:12]))
    h=head(cam,f['fov'],'day',70,40); im=shoot(h,ins).copy()
    if f['O'][1]=='true': im=scope(im)
    q=int(f['O'][0]*OH)
    if q: im[:q]=0; im[-q:]=0
    pi=Image.fromarray(im); dr=ImageDraw.Draw(pi)
    for p,s,c,t in f['T']:
        z=proj(h,[fl(p)])[0]; t=float(t)
        if z[2]>0:
            y=z[1]-OH*(.03+.12*(1-(1-min(t/.9,1))**2)); sz=int(OH*.055*(1 if t>.12 else .6+t*3.4)); dr.text((z[0],y),s,font=ImageFont.truetype(FONT,max(8,sz)),fill=tuple(int(v*255) for v in fl(c)),anchor='mm',stroke_width=max(1,sz//9),stroke_fill=(25,10,20))
    pi.save(FR+'/%04d.png'%n); imgs.append((f['t'],pi))
subprocess.run(['ffmpeg','-y','-loglevel','error','-framerate',str(a.fps),'-i',FR+'/%04d.png','-c:v','libx264','-crf','18','-pix_fmt','yuv420p','/tmp/team/guns/%s.mp4'%a.out])
def sheet(lo,hi,ev,name):
    s=imgs[lo:hi:ev]; w=320; hh=int(w*OH/OW); rows=-(-len(s)//a.cols); o=Image.new('RGB',(w*a.cols,hh*rows))
    for i,(t,m) in enumerate(s):
        m=m.resize((w,hh)); ImageDraw.Draw(m).text((4,2),'%.2f'%(t-imgs[0][0]),fill=(255,255,0)); o.paste(m,(i%a.cols*w,i//a.cols*hh))
    o.save(name)
if a.sheet:
    for k,s in enumerate(a.sheet.split(';')):
        lo,hi=[int(float(v)*a.fps) for v in s.split('-')]; sheet(lo,hi,a.every,'/tmp/team/guns/%s_%d.png'%(a.out,k))
