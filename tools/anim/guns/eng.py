import os,sys,ctypes,glob,re,math,struct,colorsys,pickle
import numpy as np,cv2,trimesh
sys.path[:0]=['/home/claude/sfm/research/renderer']
ROOT='/home/claude/sfm'
L=ctypes.CDLL('/tmp/team/guns/film/film.so'); FP=ctypes.POINTER(ctypes.c_float)
OW,OH=[int(x) for x in os.environ.get('SIZE','480x270').split('x')]
class Inst(ctypes.Structure): _fields_=[('mesh',ctypes.c_int),('m',ctypes.c_float*12),('tint',ctypes.c_float*4),('emis',ctypes.c_float)]
def setss(ss):
    global RW,RH; RW,RH=int(OW*ss),int(OH*ss); L.init(RW,RH)
def fp(a): return a.ctypes.data_as(FP)
def add_mesh(t,tex=-1): t=np.ascontiguousarray(t,np.float32); return L.add_mesh(fp(t),len(t),tex)
def add_tex(im): im=np.ascontiguousarray(np.array(im.convert('RGB')),np.uint8); return L.add_tex(im.ctypes.data_as(ctypes.c_void_p),im.shape[1],im.shape[0])
CF=open(ROOT+'/src/ReplicatedStorage/Shared/Config.luau').read()
VS=open(ROOT+'/src/ReplicatedStorage/Shared/VoxelSizes.luau').read()
_m={}
def glb(path,h=None,center=True):
    if path in _m: return _m[path]
    s=trimesh.load(path); parts=list(s.geometry.values()); g=parts[0]
    v=np.array(s.to_geometry().vertices if len(parts)>1 else g.vertices)*[-1,1,-1]; f=np.array(g.faces); uv=np.array(g.visual.uv)
    lo,hi=v.min(0),v.max(0); k=(h/(hi-lo)[1]) if h else 1; v=(v-[(lo[0]+hi[0])/2,lo[1] if not center=='mid' else (lo[1]+hi[1])/2,(lo[2]+hi[2])/2])*k
    t=np.zeros((len(f),20),np.float32); t[:,0:9]=v[f].reshape(-1,9); t[:,9:13]=1; t[:,14:20]=uv[f].reshape(-1,6)
    _m[path]=add_mesh(t,add_tex(g.visual.material.baseColorTexture)),((hi-lo)*k); return _m[path]
def monster(s): # height as in the game
    h=float(re.search(r'\[%d\] = \{ ([\d.]+)'%s,VS).group(1)); return glb(glob.glob(ROOT+'/models/monsters/S%03d_*.glb'%s)[0],h)
def gun(name): return glb(ROOT+'/models/guns/%s.glb'%name,None,'mid')
def rot(yaw=0,pitch=0,roll=0):
    cy,sy,cx,sx,cz,sz=math.cos(yaw),math.sin(yaw),math.cos(pitch),math.sin(pitch),math.cos(roll),math.sin(roll)
    return np.array([[cy,0,sy],[0,1,0],[-sy,0,cy]])@np.array([[1,0,0],[0,cx,-sx],[0,sx,cx]])@np.array([[cz,-sz,0],[sz,cz,0],[0,0,1]])
def inst(mesh,pos=(0,0,0),R=None,k=1,tint=None,emis=0):
    if isinstance(mesh,tuple): mesh=mesh[0]
    R=np.eye(3) if R is None else R; k=np.array([k,k,k] if np.isscalar(k) else k); m=np.zeros((3,4)); m[:,:3]=R*k; m[:,3]=pos
    i=Inst(); i.mesh=mesh; i.m[:]=[float(x) for x in m.ravel()]; i.tint[:]=[float(x) for x in (tint or (0,0,0,0))]; i.emis=float(emis); return i
def look(eye,at,roll=0):
    e=np.array(eye,float); f=np.array(at,float)-e; f/=np.linalg.norm(f); r=np.cross(f,[0,1,0]); r/=np.linalg.norm(r); u=np.cross(r,f); c,s=math.cos(roll),math.sin(roll); return e,r*c+u*s,u*c-r*s,f
LIGHTS={'day':dict(sun=(.42,.78,.46),top=(.16,.47,.93),hor=(.56,.82,.99),sE=(1.0,.94,.80),aE=(.44,.48,.56),fog=(120,.0035,.62,.84,.98,.75),cc=(1,1,1,0,.08,.16)),
 'dusk':dict(sun=(.5,.55,.5),top=(.10,.12,.38),hor=(.62,.45,.72),sE=(1.05,.78,.62),aE=(.40,.42,.62),fog=(90,.005,.58,.48,.74,.8),cc=(1,1,1,0,.1,.12)),
 'winter':dict(sun=(.42,.6,.5),top=(.10,.26,.62),hor=(.62,.78,.95),sE=(.82,.84,.92),aE=(.42,.50,.66),fog=(70,.006,.66,.80,.96,.85),cc=(.98,1,1.03,0,.08,.12)),
 'studio':dict(sun=(-.45,.65,.75),top=(0,0,0),hor=(0,0,0),sE=(1.1,1.05,1.0),aE=(.42,.44,.55),fog=(1e6,0,0,0,0,0),cc=(1,1,1,0,.06,.14))}
def head(cam,fov,light,shH=80,shD=50):
    l=LIGHTS[light] if isinstance(light,str) else light; e,r,u,f=cam; tv=math.tan(math.radians(fov)/2)
    return np.array([*e,*r,*u,*f,tv,*l['sun'],*l['top'],*l['hor'],*l['sE'],*l['aE'],*l['fog'],*l['cc'],shH,shD],np.float32)
def shoot(h,insts,sprites=()):
    a=(Inst*len(insts))(*insts); sp=np.ascontiguousarray(np.array(sprites,np.float32).reshape(-1,9)); out=np.empty((RH,RW,3),np.uint8)
    L.render(fp(h),a,len(insts),fp(sp),len(sp),out.ctypes.data_as(ctypes.c_void_p)); return out if (RW,RH)==(OW,OH) else cv2.resize(out,(OW,OH),interpolation=cv2.INTER_AREA)
def proj(h,pts): p=np.ascontiguousarray(np.array(pts,np.float32).reshape(-1,3)); o=np.empty_like(p); L.project(fp(h),fp(p),len(p),fp(o)); return o*[OW,OH,1]
def worlds():
    c='/tmp/film/world.pkl'
    if os.path.exists(c): return pickle.load(open(c,'rb'))
    import render as R
    out={}
    parts,guis,bbs,els,grads,children,parent,cls=R.parse('/tmp/dw.txt')
    for kind in('green','snow'):
        R.TRIS=[]
        for p in parts.values():
            ev='SFMEvent' in p.path
            if kind=='green' and ev: continue
            col=p.color
            if kind=='snow' and not ev and p.cf[2]>=.5 and p.size[0]*p.size[2]>=30 and p.tr<.5:
                hh,sa,v=colorsys.rgb_to_hsv(*col[:3])
                if .2<=hh<=.45 and sa>=.35:
                    if p.size[0]<=16 and p.size[2]<=16 and p.size[1]>=1.5: n=(236,245,252) if math.floor(p.cf[0]*1.7+p.cf[2]*2.3)%5<3 else (38,104,72)
                    else: n=tuple(a+(b-a)*v*.6 for a,b in zip((200,219,238),(232,242,251)))
                    p.color=[q/255 for q in n]
            R.add_part(p); p.color=col
        for g in guis: R.add_surface_gui(g,parts,els,grads,children)
        a=np.array(R.TRIS,np.float32); a[(a[:,13].astype(int)&2)>0,9:12]=np.minimum(a[(a[:,13].astype(int)&2)>0,9:12],1); out[kind]=a
    pickle.dump(out,open(c,'wb')); return out
