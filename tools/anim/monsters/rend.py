# usage: rend.py <name> <scene.luau> <fov> [every] ; env SZ, SRC (dir with WildRenderer.luau etc to swap in), SHEET
import os,sys,subprocess
from eng import *
import cv2,numpy as np
name,scene,fov=sys.argv[1],sys.argv[2],float(sys.argv[3]); every=int(sys.argv[4]) if len(sys.argv)>4 else 1
R0='/home/claude/sfm'
def run():
    b='/tmp/team/monsters/film/%s_b.luau'%name; t='/tmp/team/monsters/film/%s_t.luau'%name
    src=''.join(open(f).read()+'\n' for f in ['ext.luau','common.luau']+scene.split(','))
    open(t,'w').write(src); subprocess.check_call([sys.executable,os.environ.get('BUNDLE',R0+'/tests/mesh/bundle.py'),t,b])
    if os.environ.get('SRC'):
        x=open(b).read()
        for m in ('WildRenderer','PenLod'):
            new=open(R0+'/src/StarterPlayer/StarterPlayerScripts/Client/%s.luau'%m).read(); 
            if new in x: x=x.replace(new,open(os.environ['SRC']+'/%s.luau'%m).read())
        open(b,'w').write(x)
    r=subprocess.run(['/tmp/luau/luau',b],capture_output=True,text=True)
    for l in r.stdout.splitlines():
        if not l[:2] in('F ','M ','B ','P '): print('|',l)
    if r.returncode: sys.exit(r.stdout[-1500:]+r.stderr[-3000:])
    fr=[]
    for l in r.stdout.splitlines():
        v=l.split()
        if l.startswith('F '): fr.append((list(map(float,v[1:])),[],[]))
        elif l.startswith('M '): fr[-1][1].append(list(map(float,v[1:])))
        elif l.startswith('B '): fr[-1][2].append(list(map(float,v[1:])))
    return fr
_u={}
def unit(s):
    if s in _u: return _u[s]
    p=glob.glob(ROOT+'/models/monsters/S%03d_*.glb'%s)[0]; sc=trimesh.load(p); parts=list(sc.geometry.values()); g=parts[0]
    v=np.array(sc.to_geometry().vertices if len(parts)>1 else g.vertices)*[-1,1,-1]; f=np.array(g.faces); uv=np.array(g.visual.uv); lo,hi=v.min(0),v.max(0); v=(v-(lo+hi)/2)/(hi-lo)
    t=np.zeros((len(f),20),np.float32); t[:,0:9]=v[f].reshape(-1,9); t[:,9:13]=1; t[:,14:20]=uv[f].reshape(-1,6); _u[s]=add_mesh(t,add_tex(g.visual.material.baseColorTexture)); return _u[s]
def cube():
    if 'c' in _u: return _u['c']
    q=[]
    for ax in range(3):
        for sg in(-1,1):
            a=[0,0,0];a[ax]=sg*.5;u=[0,0,0];u[(ax+1)%3]=.5;w=[0,0,0];w[(ax+2)%3]=.5*sg;a,u,w=map(np.array,(a,u,w)); p=[a-u-w,a+u-w,a+u+w,a-u+w]
            for tr in((0,1,2),(0,2,3)):
                r=np.zeros(20,np.float32); r[0:9]=np.concatenate([p[i] for i in tr]); r[9:13]=1; r[13]=1; q.append(r)
    _u['c']=add_mesh(np.array(q)); return _u['c']
def I(mesh,v,k,tint=None,emis=0):
    i=Inst(); i.mesh=mesh; m=np.zeros((3,4)); m[:,:3]=np.array(v[3:12]).reshape(3,3)*np.array(k); m[:,3]=v[:3]; i.m[:]=[float(x) for x in m.ravel()]; i.tint[:]=[*(tint or (0,0,0,0))]; i.emis=emis; return i
if __name__=='__main__':
    ss=float(os.environ.get('SS','1.5')); setss(ss); fr=run()[::every]; print(len(fr),'frames')
    W=None
    if not os.environ.get('NOWORLD'):
        w0=worlds()['green']; zb=[float(q) for q in os.environ.get('ZR','-420,20').split(',')]; xb=[float(q) for q in os.environ.get('XR','-130,130').split(',')]
        cz=w0[:,[2,5,8]]; cx=w0[:,[0,3,6]]; keep=(cz.max(1)>=zb[0])&(cz.min(1)<=zb[1])&(cx.max(1)>=xb[0])&(cx.min(1)<=xb[1]); print('tris',len(w0),keep.sum()); W=add_mesh(w0[keep])
    light=os.environ.get('LIGHT','day'); out='/tmp/team/monsters/%s.mp4'%name
    ff=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','%dx%d'%(OW,OH),'-r',str(30/every),'-i','-','-c:v','libx264','-crf','19','-pix_fmt','yuv420p',out],stdin=subprocess.PIPE)
    ims=[]; wi=Inst(); ms_pos=[[((i%4)-1.5)*15,4.6-(15 if i>=4 else 0),0] for i in range(8)]
    if W is not None: wi=inst(W)
    for c,ms,bs in fr:
        e=np.array(c[:3]); M=np.array(c[3:]).reshape(3,3); ins=[wi] if W is not None else []
        ins+=[I(unit(int(m[0])),m[1:13],m[13:16],emis=m[16] if len(m)>16 else 0) for m in ms]
        ins+=[I(cube(),b[0:12],b[12:15],(b[15],b[16],b[17],1)) for b in bs]
        im=shoot(head((e,M[:,0],M[:,1],-M[:,2]),fov,light,float(os.environ.get('SHH','70')),float(os.environ.get('SHD','50'))),ins); im=np.ascontiguousarray(im); ff.stdin.write(im.tobytes()); ims.append(im)
    ff.stdin.close(); ff.wait()
    st=int(os.environ.get('SHEET','2')); a=int(os.environ.get('FROM','0')); x=ims[a::st][:int(os.environ.get('NS','24'))]; w=int(os.environ.get('CW','400')); hh=w*OH//OW; cols=1600//w
    if os.environ.get('STRIP'): # one row for each monster (they stay in place)
        n=len(fr[0][1]); rows=[]; w=int(os.environ.get('CW','130'))
        for q in range(n):
            row=[]
            for (c,ms,bs),im in list(zip(fr,ims))[a::st][:1600//w]:
                e=np.array(c[:3]); M=np.array(c[3:]).reshape(3,3); h=head((e,M[:,0],M[:,1],-M[:,2]),fov,light); p0=ms_pos[q]; pr=proj(h,[p0]); x0=pr[0]; r=int(float(os.environ.get('RAD','8'))/x0[2]/math.tan(math.radians(fov)/2)*OH/2); X,Y=int(x0[0]),int(x0[1]); t=np.zeros((2*r,2*r,3),np.uint8); y0,y1,x1,x2=max(0,Y-r),min(OH,Y+r),max(0,X-r),min(OW,X+r); t[y0-(Y-r):y1-(Y-r),x1-(X-r):x2-(X-r)]=im[y0:y1,x1:x2]; row.append(cv2.resize(t,(w,w),interpolation=cv2.INTER_AREA))
            rows.append(np.hstack(row))
        cv2.imwrite('/tmp/team/monsters/%s.png'%name,np.vstack(rows)[...,::-1]); sys.exit()
    crop=os.environ.get('CROP')
    if crop: x0,y0,x1,y1=map(int,crop.split(',')); x=[i[y0:y1,x0:x1] for i in x]; hh=w*(y1-y0)//(x1-x0)
    sh=np.zeros(((len(x)+cols-1)//cols*hh,cols*w,3),np.uint8)
    for i,q in enumerate(x): sh[i//cols*hh:i//cols*hh+hh,i%cols*w:i%cols*w+w]=cv2.resize(q,(w,hh),interpolation=cv2.INTER_AREA)
    cv2.imwrite('/tmp/team/monsters/%s.png'%name,sh[...,::-1]); print(out)
