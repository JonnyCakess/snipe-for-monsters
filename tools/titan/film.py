"""films monsters with their bones. usage: film.py OUT.mp4|OUT.jpg "S1 S2 .." walk|idle|old seconds [cols]   (jpg = a strip: rows monsters, columns moments of the walk, from the side)"""
import sys,os,subprocess,json,numpy as np
R=os.path.abspath(__file__).rsplit('/tools/',1)[0]; sys.path[:0]=[R+'/tools/titan',R+'/tools/anim/monsters']
out,ids,mode,sec=sys.argv[1],[int(x) for x in sys.argv[2].split()],sys.argv[3],float(sys.argv[4]); cols=int(sys.argv[5]) if len(sys.argv)>5 else 4
strip=out.endswith('.jpg'); N=len(ids); rows=-(-N//cols)
os.environ['SZ']='260x220' if strip else '1280x720'
import eng,skin,cv2,io,ctypes
from PIL import Image
nf=int(sec*30); hd='/tmp/titan/h.luau'; open(hd,'w').write(f'LIST={{{",".join(map(str,ids))}}} NF={nf} MODE="{mode if mode in("idle","act") else "walk"}" OLD={"true" if mode=="old" else "false"} SPEED=8.5\n')
subprocess.check_call(['python3',R+'/tests/titan/bundle.py','/tmp/titan/f.luau',hd,R+'/tests/titan/film.luau']); L=subprocess.run(['/tmp/luau/luau','-O2','/tmp/titan/f.luau'],capture_output=True,text=True,check=True).stdout.split('\n')
FR=[];
for l in L:
    if l=='F': FR.append([])
    elif l.startswith('M '): a=l.split(); FR[-1].append((int(a[1]),float(a[2]),float(a[3]),[]))
    elif l: FR[-1][-1][3].append([float(x) for x in l.split()])
eng.setss(1.5); L_=eng.L; L_.set_mesh.argtypes=[ctypes.c_int,eng.FP,ctypes.c_int] if hasattr(L_,'set_mesh') else None
C={}
for s in ids:
    if s in C: continue
    S=skin.source('S%03d'%s); P=S['P'].astype(float); n,pa,pos,J,W,lg,rep=skin.rig('S%03d'%s,P,S['F']); lo,hi=P.min(0),P.max(0); c=np.array([(lo[0]+hi[0])/2,0,(lo[2]+hi[2])/2]); F=S['F'].reshape(-1,3).astype(int)
    t=np.zeros((len(F),20),np.float32); uv=S['UV'].copy(); uv[:,1]=1-uv[:,1]; t[:,9:13]=1; t[:,14:20]=uv[F].reshape(-1,6); V=(P-c)*[-1,1,-1]; tex=eng.add_tex(Image.open(io.BytesIO(S['img'])))
    C[s]=(V,F,t,J,W,tex)
slot={}
def mesh(i,s,k,M,off):
    V,F,t,J,W,tex=C[s]; M=np.array(M).reshape(-1,3,4); v=np.c_[V*k,np.ones(len(V))]; q=np.einsum('nk,nkij,nj->ni',W,M[J],v)
    t=t.copy(); t[:,0:9]=q[F].reshape(-1,9)
    if i not in slot: slot[i]=eng.add_mesh(t,tex)
    else: a=np.ascontiguousarray(t,np.float32); L_.set_mesh(slot[i],eng.fp(a),len(a))
    return slot[i]
box=np.array([[0,0,0],[1,0,0],[1,0,1],[0,0,1]],float)
def tiles(walk,z0,x0,x1,z1):
    T=[]
    for i in range(int((x0+walk%8)//4)*1-2,int(x1//4)+3):
        for j in range(int(z0//4),int(z1//4)+1):
            q=(box*4+[i*4-walk%8,0,j*4]); col=(.30,.52,.26) if (i+j)%2 else (.25,.46,.22)
            for a in((0,2,1),(0,3,2)): T.append([*q[list(a)].ravel(),*col,1,0,0,0,0,0,0,0])
    return np.array(T,np.float32)
def fl(name,a):
    a=np.ascontiguousarray(a,np.float32)
    if name not in slot: slot[name]=eng.add_mesh(a)
    else: L_.set_mesh(slot[name],eng.fp(a),len(a))
    return slot[name]
light=dict(eng.LIGHTS['day'],hor=(.62,.80,.92)); I=eng.inst
if strip:
    rowsI=[]
    for i,s in enumerate(ids):
        ims=[]
        for c in range(cols):
            f=int(c*nf/cols); _,k,w,M=FR[f][i]; m=mesh(i,s,k,M,0); H=np.ptp(C[s][0][:,1])*k; Wd=max(np.ptp(C[s][0][:,2]),np.ptp(C[s][0][:,0]))*k; D=max(H*1.2,Wd)*2.2
            g=fl('g',tiles(w if mode not in('idle','act') else 0,-12,-24,24,12)); Rm=eng.rot(-np.pi/2+.0); h=eng.head(eng.look((D*.45,H*.62+1,D),(0,H*.45,0)),34,light,14,D); ims.append(eng.shoot(h,[I(g),I(m,(0,0,0),Rm)]))
        cv2.putText(ims[0],'S%03d'%s,(4,14),0,.45,(255,255,255),1); rowsI.append(np.hstack(ims))
    cv2.imwrite(out,cv2.cvtColor(np.vstack(rowsI),cv2.COLOR_RGB2BGR),[1,88])
else:
    ff=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','1280x720','-r','30','-i','-','-c:v','libx264','-crf','20','-preset','veryfast','-pix_fmt','yuv420p',out],stdin=subprocess.PIPE)
    dx,dz=(17,17) if rows>1 else (15,17)
    for f in range(nf):
        ins=[I(fl('g',tiles(FR[f][0][2] if mode not in('idle','act') else 0,-dz*rows-6,-60,60,14)))]
        for i,(s,k,w,M) in enumerate(FR[f]): ins.append(I(mesh(i,s,k,M,0),((i%cols-(cols-1)/2)*dx,0,-(i//cols)*dz),eng.rot(-np.pi/2+.0)))
        h=eng.head(eng.look((9,13+5*rows,24+cols*6),(0,3.5,-dz*(rows-1)/2)) if rows>1 else eng.look((14,9,40),(0,3.6,0)),40 if rows>1 else 13+cols*7,light,45,46); ff.stdin.write(eng.shoot(h,ins).tobytes())
    ff.stdin.close(); ff.wait()
