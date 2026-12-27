"""colour sheet of the regions: python3 sheet.py OUT.jpg S001 S002 ... (front-left and side view each)"""
import sys,json,glob,os,numpy as np,cv2,trimesh
from scipy.spatial import cKDTree
R=os.path.abspath(__file__).rsplit('/tools/',1)[0]
def colour(l):
    if l=='body': return (170,170,175)
    if l=='head': return (70,190,255)
    if l=='jaw': return (40,80,255)
    if l=='tail': return (60,200,60)
    if l.startswith('leg'): return [(60,60,230),(230,120,40),(40,200,230),(220,60,200),(90,230,120),(140,90,30),(80,30,160),(200,200,60)][int(l[3:])%8]
    if l.startswith('arm'): return [(0,140,255),(255,80,160)][int(l[3:])%2]
    return [(255,220,0),(180,255,90)][int(l[4:])%2]
def view(v,f,c,yaw,S=250,H=None):
    y=np.radians(yaw); X=v[:,0]*np.cos(y)-v[:,1]*np.sin(y); D=v[:,0]*np.sin(y)+v[:,1]*np.cos(y); Z=v[:,2]; k=S*.9/H
    q=np.stack([S/2+X*k,S*.96-(Z-.12*D)*k],1); im=np.full((S,S,3),255,np.uint8); t=q[f]; d=D[f].mean(1); n=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); n/=np.linalg.norm(n,axis=1)[:,None]+1e-9
    sh=.55+.45*np.clip(n@np.array([.3,-.4,.85]),0,1)
    for i in np.argsort(-d): cv2.fillConvexPoly(im,np.round(t[i]*8).astype(np.int32),[int(x*sh[i]) for x in c[i]],shift=3)
    return im,q,k
def one(n):
    I=json.load(open(f'/tmp/titan/rig/{n}.json')); L=np.load(f'/tmp/titan/rig/{n}.lab.npz'); s=trimesh.load(glob.glob(f'{R}/models/monsters/{n}.glb')[0]); g=list(s.geometry.values())[0]; v=np.array(g.vertices); v=np.stack([v[:,0],-v[:,2],v[:,1]],1); f=np.array(g.faces)
    own=L['own'][cKDTree(L['V']).query(v)[1]]; lab=np.array(I['labels'])[own]; c=[colour(l) for l in lab[f[:,0]]]; H=max(np.ptp(v,axis=0)); out=[]
    for yaw in(32,90):
        im,q,k=view(v,f,c,yaw,H=H); y=np.radians(yaw)
        def pt(p): X=p[0]*np.cos(y)-p[1]*np.sin(y); D=p[0]*np.sin(y)+p[1]*np.cos(y); return (int(125+X*k),int(240-(p[2]-.12*D)*k))
        for l in I['legs']:
            a=[pt(l[j]) for j in('hip','knee','ankle')]; cv2.putText(im,str(I['legs'].index(l)),(a[2][0]+4,a[2][1]+4),0,.5,(0,0,255),2)
            cv2.polylines(im,[np.array(a)],False,(0,0,0),2); [cv2.circle(im,x,3,(255,255,255),-1) for x in a]
        for j in('head','jaw'):
            if I[j]: cv2.circle(im,pt(I[j]),5,(0,0,0),-1)
        out.append(im)
    im=np.hstack(out); cv2.putText(im,n[:22],(4,14),0,.45,(0,0,0),1,cv2.LINE_AA); return im
if __name__=='__main__':
    from multiprocessing import Pool
    N=[os.path.basename(f)[:-5] for f in sorted(glob.glob('/tmp/titan/rig/*.json'))]; A=sys.argv[2:]
    if '-' in A[0]: a,b=map(int,A[0].split('-')); N=[n for n in N if a<=int(n[1:4])<=b]
    else: N=[n for n in N if n[:4] in A]
    with Pool(2) as p: T=p.map(one,N)
    c=5
    while len(T)%c: T.append(np.full_like(T[0],255))
    cv2.imwrite(sys.argv[1],np.vstack([np.hstack(T[i:i+c]) for i in range(0,len(T),c)]),[1,85])
