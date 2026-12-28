#!/usr/bin/env python3
"""film.py name --s --z --m --luck --t0 --t1 --fps 30 --w 480 [--before] [--sheet N step frames] -> name.mp4 + name.jpg"""
import sys, os, subprocess, argparse, math, ctypes, types, re, glob
D='/tmp/team/hatch'; ROOT='/home/claude/sfm'; RD=ROOT+'/research/renderer'
sys.path[:0]=[RD,RD+'/gui',ROOT+'/tests/egggrow']
import numpy as np, cv2
from PIL import Image
import harness, gui_render as G, render as R
a=argparse.ArgumentParser(); A=a.add_argument
A("name");A('--z',type=int,default=1);A('--s',type=int,default=1);A('--m',type=int,default=1);A('--luck',type=int,default=36);A('--t0',type=float,default=0);A('--t1',type=float,default=8)
A('--fps',type=float,default=30);A('--w',type=int,default=480);A('--vh',type=int,default=720);A('--before',action='store_true');A('--voxel',action='store_true');A('--cols',type=int,default=6);A('--cw',type=int,default=320)
A('--tier',default='');A('--calm',action='store_true');A('--tap',type=float);A('--egg',action='store_true');A('--pos',default='6,0,-110');A('--every',type=int,default=2);A('--aspect',type=float,default=16/9);A('--nosheet',action='store_true');A('--fast',action='store_true');A('--crop',default='');A('--nest',default='')
A('--bones',action='store_true')
a=a.parse_args()
if a.fast: a.w=400; a.vh=540; a.fps=15; a.every=1
P='/tmp/team/hatch/_%s_'%a.name
L=ctypes.CDLL(D+'/film.so'); FP=ctypes.POINTER(ctypes.c_float); fp=lambda x:x.ctypes.data_as(FP)
class Inst(ctypes.Structure): _fields_=[('mesh',ctypes.c_int),('m',ctypes.c_float*12),('tint',ctypes.c_float*4),('emis',ctypes.c_float)]
glbarg='nil'; MON=None
W=a.w; H=int(round(W/a.aspect/2)*2)
SS=1.1 if a.fast else 1.5
RW,RH=int(W*SS),int(H*SS); L.init(RW,RH)
def addm(t,tex=-1): t=np.ascontiguousarray(t,np.float32).reshape(-1,20); return L.add_mesh(fp(t),len(t),tex)
if not a.voxel:
    import trimesh
    VS=open(ROOT+'/src/ReplicatedStorage/Shared/VoxelSizes.luau').read()
    h=float(re.search(r'\[%d\] = \{ ([\d.]+)'%a.s,VS).group(1))
    sc=trimesh.load(glob.glob(ROOT+'/models/monsters/S%03d_*.glb'%a.s)[0]); g=list(sc.geometry.values())[0]
    v=np.array(sc.to_geometry().vertices if len(sc.geometry)>1 else g.vertices)*[-1,1,-1]; f=np.array(g.faces); uv=np.array(g.visual.uv)
    lo,hi=v.min(0),v.max(0); k=h/(hi-lo)[1]; v=(v-(lo+hi)/2)*k; dim=(hi-lo)*k
    t=np.zeros((len(f),20),np.float32); t[:,0:9]=v[f].reshape(-1,9); t[:,9:13]=1; t[:,14:20]=uv[f].reshape(-1,6)
    im=np.ascontiguousarray(np.array(g.visual.material.baseColorTexture.convert('RGB')),np.uint8)
    BA=''
    if a.bones:
        import io; sys.path.insert(0,ROOT+'/tools/titan'); import skin
        S=skin.source('S%03d'%a.s); P_=S['P'].astype(float); bn,bp,bx,BJ,BW,_l,_r=skin.rig('S%03d'%a.s,P_,S['F']); lo,hi=P_.min(0),P_.max(0); k=h/(hi-lo)[1]; ctr=(lo+hi)/2; dim=(hi-lo)*k
        BV=(P_-ctr)*[-1,1,-1]*k; bx=(np.array(bx)-ctr)*[-1,1,-1]*k; f=S['F'].reshape(-1,3).astype(int); uv=S['UV'].copy(); uv[:,1]=1-uv[:,1]; t=np.zeros((len(f),20),np.float32); t[:,0:9]=BV[f].reshape(-1,9); t[:,9:13]=1; t[:,14:20]=uv[f].reshape(-1,6)
        im=np.ascontiguousarray(np.array(Image.open(io.BytesIO(S['img'])).convert('RGB')),np.uint8); BA=',bones={'+','.join('{"%s",%d,%f,%f,%f}'%(n,p+1,*q) for n,p,q in zip(bn,bp,bx))+'}'; BT=t.copy(); BF=f
    MON=(addm(t,L.add_tex(im.ctypes.data_as(ctypes.c_void_p),im.shape[1],im.shape[0])),dim)
    glbarg='{%f,%f,%f}'%tuple(dim)
if a.before: harness.SH=D+'/before/src/ReplicatedStorage/Shared/'; harness.CL=D+'/before/src/StarterPlayer/StarterPlayerScripts/Client/'
vh=a.vh; vw=round(vh*a.aspect)
arg='{ s=%d, z=%d, m=%d, luck=%d, t0=%f, t1=%f, fps=%f, tap=%s, egg=%s, glb=%s, nest=%s '%(a.s,a.z,a.m,a.luck,a.t0,a.t1,a.fps,a.tap or 'nil',str(a.egg or bool(a.nest)).lower(),glbarg,'"%s"'%a.nest if a.nest else 'nil')+(BA if not a.voxel else '')+'}'
harness.bundle(D+'/rec.luau',P+'rec.luau','VW, VH, TIER, CALM, ARG = %d, %d, %s, %s, %s'%(vw,vh,'"%s"'%a.tier if a.tier else 'nil',str(a.calm).lower(),arg))
s=open(P+'rec.luau').read().replace('HITPOS = Vector3.new(4, 0, -300)','HITPOS = Vector3.new(%s)'%a.pos); open(P+'rec.luau','w').write(s)
r=subprocess.run(['/tmp/luau/luau',P+'rec.luau'],capture_output=True,text=True)
bad=[l for l in r.stdout.splitlines() if l.startswith('ERR') or 'WARN' in l or 'TASK ERROR' in l]
if r.returncode or bad: print(bad[:6],r.stderr[-1500:])
fl=lambda s:[float(x) for x in s.split(',')]
frames=[];cur=None;snd=[]
for l in r.stdout.splitlines():
    if l.startswith('{"id"'): cur['G'].append(l); continue
    t=l.split('|')
    if t[0]=='F': cur=dict(t=float(t[1]),cf=np.array(fl(t[2])),fov=float(t[3]),X=[],B=[],G=[],Hi=[]); frames.append(cur)
    elif t[0]=='X': cur['X'].append(t[1:])
    elif t[0]=='K': cur['K']=np.array([fl(q) for q in t[1].split(';')]).reshape(-1,4,3)
    elif t[0]=='B': cur['B'].append(t[1:])
    elif t[0]=='H': cur['Hi'].append(t[1:])
    elif t[0]=='S': snd.append(l)
print(len(frames),'frames; sounds:',' '.join(x[2:].replace('|',':') for x in snd))
def box_tris(x):
    p=R.Part(); p.cls=x[0]; p.shape=x[1].replace('Enum.PartType.',''); p.cf=np.array(fl(x[2])); p.size=np.array(fl(x[3])); p.color=fl(x[4]); p.tr=float(x[5]); p.mat=x[6]; p.mesh=None; p.path='x'
    p.surf={k:x[7] for k in('Top','Front','Bottom','Back','Left','Right')}
    if 'Cylinder' in x[1] and 'Neon' in x[6]: R.cylinder(p,p.color,1-p.tr,6,seg=28)
    else: R.add_part(p)
def beam(t,eye):
    A_,B_,C_,E_=[np.array(fl(x)) for x in t[:4]]; w0,w1=float(t[4]),float(t[5]); col=fl(t[6]); ks=[tuple(map(float,q.split(','))) for q in t[7].split(';')]; le=float(t[8])
    if w0<1e-3 and w1<1e-3: return
    n=12 if len(ks)>2 else 6; pts=[]
    for i in range(n+1):
        u=i/n; v=1-u; p=A_*v**3+B_*3*v*v*u+C_*3*v*u*u+E_*u**3
        d=E_-A_ if np.allclose(A_,B_) else (B_-A_)*3*v*v+(C_-B_)*6*v*u+(E_-C_)*3*u*u
        q=eye-p; s=np.array([d[1]*q[2]-d[2]*q[1],d[2]*q[0]-d[0]*q[2],d[0]*q[1]-d[1]*q[0]]); m=np.linalg.norm(s); s=s/m if m>1e-9 else np.array([0,1,0]); w=w0+(w1-w0)*u; pts.append((p+s*w/2,p-s*w/2))
    for i in range(n):
        al=1-np.interp((i+.5)/n,[q[0] for q in ks],[q[1] for q in ks])
        if al<.006: continue
        (a0,a1),(b0,b1)=pts[i],pts[i+1]
        al=min(al,.998)
        for (x,y,z) in((a0,b0,b1),(a0,b1,a1)):
            e1=y-x; e2=z-x; o=eye-x
            if (e1[1]*e2[2]-e1[2]*e2[1])*o[0]+(e1[2]*e2[0]-e1[0]*e2[2])*o[1]+(e1[0]*e2[1]-e1[1]*e2[0])*o[2]>0: x,z=z,x
            R.TRIS.append((*x,*y,*z,*col,al,6,0,0,0,0,0,0))
if not os.path.exists(D+'/world.npy'):
    parts,*_=R.parse('/tmp/gd_dump.txt'); R.TRIS=[]
    for p in parts.values(): R.add_part(p)
    w=np.array(R.TRIS,np.float32); np.save(D+'/world.npy',w)
w=np.load(D+'/world.npy'); c0=np.array(fl(a.pos)); mid=(w[:,0:3]+w[:,3:6]+w[:,6:9])/3
w=w[np.linalg.norm(mid-c0,axis=1)<(110 if a.fast else 190)]; WM=addm(w); DM=addm(np.zeros((1,20)))
LI=dict(sun=(.42,.78,.46),top=(.16,.47,.93),hor=(.56,.82,.99),sE=(1.0,.94,.80),aE=(.44,.48,.56),fog=(120,.0035,.62,.84,.98,.75),cc=(1,1,1,0,.08,.16))
def inst(mesh,m,tint=(0,0,0,0)): i=Inst(); i.mesh=mesh; i.m[:]=[float(x) for x in np.ravel(m)]; i.tint[:]=tint; i.emis=0; return i
ID=np.eye(3,4)
G.SS=1
out=P+'v.mp4' if False else D+'/'+a.name+'.mp4'
ff=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','%dx%d'%(W,H),'-r',str(a.fps),'-i','-','-c:v','libx264','-crf','17','-pix_fmt','yuv420p',out],stdin=subprocess.PIPE)
sheet=[]
for n,fr in enumerate(frames):
    eye=fr['cf'][:3]; R.TRIS=[]; ins=[inst(WM,ID)]
    hi=(0,0,0,0)
    for q in fr['Hi']:
        al=1-float(q[1]); hi=(*fl(q[0]),1+al) if al>.01 else hi
    for x in fr['X']:
        if x[8]=='GLB' and MON:
            if a.bones and 'K' in fr:
                K=fr['K']; q=np.zeros_like(BV)
                for j_ in range(4):
                    m_=BW[:,j_]>0; b_=BJ[m_,j_]; k_=np.array(fl(x[3]))/MON[1]; d_=(BV[m_]-bx[b_])*k_; Kb=K[b_]; q[m_]+=BW[m_,j_,None]*(Kb[:,0]+Kb[:,1]*d_[:,:1]+Kb[:,2]*d_[:,1:2]+Kb[:,3]*d_[:,2:])
                BT[:,0:9]=q[BF].reshape(-1,9); tt=np.ascontiguousarray(BT); L.set_mesh(MON[0],fp(tt),len(tt)); ins.append(inst(MON[0],ID,hi)); continue
            c=np.array(fl(x[2])); k=np.array(fl(x[3]))/MON[1]; m=np.zeros((3,4)); m[:,0]=c[3:6]*k[0]; m[:,1]=c[6:9]*k[1]; m[:,2]=c[9:12]*k[2]; m[:,3]=c[:3]; ins.append(inst(MON[0],m,hi))
        else: box_tris(x)
    for b in fr['B']: beam(b,eye)
    t=np.ascontiguousarray(np.array(R.TRIS or np.zeros((1,20)),np.float32).reshape(-1,20)); L.set_mesh(DM,fp(t),len(t)); ins.append(inst(DM,ID))
    hd=np.array([*eye,*fr['cf'][3:9],*(-fr['cf'][9:12]),math.tan(math.radians(fr['fov'])/2),*LI['sun'],*LI['top'],*LI['hor'],*LI['sE'],*LI['aE'],*LI['fog'],*LI['cc'],45,25],np.float32)
    ar=(Inst*len(ins))(*ins); o=np.empty((RH,RW,3),np.uint8); L.render(fp(hd),ar,len(ins),fp(np.zeros((1,9),np.float32)),0,o.ctypes.data_as(ctypes.c_void_p))
    im=Image.fromarray(cv2.resize(o,(vw,vh) if W>=vw and not os.environ.get('NOGUI') else (W,H),interpolation=cv2.INTER_AREA))
    if os.environ.get('NOGUI'): ff.stdin.write((im.resize((W,H),Image.LANCZOS) if im.size!=(W,H) else im).tobytes()); continue
    root,nodes,_e=G.parse('\n'.join(fr['G'])); root.p['Size']={'t':'UDim2','v':[0,vw,0,vh]}; G.layout(root,(0,0,vw,vh),1)
    im=im.resize((vw,vh),Image.BILINEAR); im=G.render(root,nodes,0,0,vw,vh,im).convert('RGB')
    im=im.resize((W,H),Image.LANCZOS) if im.size!=(W,H) else im
    ff.stdin.write(im.tobytes())
    if n%a.every==0 and not a.nosheet:
        q=np.array(im.resize((a.cw,round(a.cw*H/W)),Image.LANCZOS)); cv2.putText(q,'%.2f'%fr['t'],(5,q.shape[0]-6),cv2.FONT_HERSHEY_SIMPLEX,.42,(0,0,0),3); cv2.putText(q,'%.2f'%fr['t'],(5,q.shape[0]-6),cv2.FONT_HERSHEY_SIMPLEX,.42,(255,255,90),1); sheet.append(q)
ff.stdin.close(); ff.wait()
if sheet:
    while len(sheet)%a.cols: sheet.append(np.zeros_like(sheet[0]))
    rows=[np.hstack(sheet[i:i+a.cols]) for i in range(0,len(sheet),a.cols)]
    per=8
    for j in range(0,len(rows),per): Image.fromarray(np.vstack(rows[j:j+per])).save(D+'/%s_%d.jpg'%(a.name,j//per),quality=88)
    print('sheets',-(-len(rows)//per))
os.remove(P+'rec.luau')
