"""PROJECT TITAN: puts bones into the monsters that are already in the game (same triangles, same texture, one mesh each).
usage: python3 tools/titan/skin.py OUT.glb S001 S005 ... | A-B    -> pack for File > Import 3D, + OUT.json (joints, report)
Joints come from tools/titan/rig.py (/tmp/titan/rig), meshes from models/packs. Bone rest poses have no rotation.
Bones: Body > Head > Jaw | Leg<i>A > Leg<i>B > Leg<i>C (thigh, shin, foot) | Arm<i>A > Arm<i>B | Tail1 > 2 > 3 | Wing<i>; without legs also Spine1 > 2 > 3."""
import sys,json,glob,os
import numpy as np, pygltflib as G
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
R=os.path.abspath(__file__).rsplit('/tools/',1)[0]; RIG='/tmp/titan/rig'
PACKS=['SFM_winter_monsters','SFM_monsters_v19_new','SFM_monsters_zones1to6','SFM_monsters_zones7to12','SFM_monsters_zones13to18','SFM_monsters']
_o={}
def load(p):
    if p not in _o: _o[p]=(G.GLTF2().load(f'{R}/models/packs/{p}.glb'),)
    return _o[p][0]
D={5126:np.float32,5123:np.uint16,5125:np.uint32,5121:np.uint8}; W={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def acc(g,i):
    a=g.accessors[i]; b=g.bufferViews[a.bufferView]; n=W[a.type]; t=D[a.componentType]
    return np.frombuffer(g.binary_blob(),t,a.count*n,(b.byteOffset or 0)+(a.byteOffset or 0)).reshape(-1,n)
def source(sid):
    for p in PACKS:
        g=load(p)
        for m in g.meshes:
            if m.name.startswith('SFM_M_'+sid+'_') and m.name[-3:] not in('_LO','_MO','_MF','_MU'):
                pr=m.primitives; assert len(pr)==1; pr=pr[0]; mat=g.materials[pr.material]
                tx=g.images[g.textures[mat.pbrMetallicRoughness.baseColorTexture.index].source]; bv=g.bufferViews[tx.bufferView]
                img=g.binary_blob()[bv.byteOffset or 0:(bv.byteOffset or 0)+bv.byteLength]
                return dict(name=m.name,pack=p,P=acc(g,pr.attributes.POSITION),N=acc(g,pr.attributes.NORMAL),UV=acc(g,pr.attributes.TEXCOORD_0),F=acc(g,pr.indices).ravel(),img=img,mime=tx.mimeType,mat=mat)
    raise KeyError(sid)
gl=lambda v:np.array([v[0],v[2],-v[1]],float)
def smooth(t): t=np.clip(t,0,1); return t*t*(3-2*t)
def held(labels,Q,own,H):
    """what a hand holds (club, lantern) or a leg wears must move with it: 'body' pieces that touch the rest of the body only through a limb go to that limb"""
    L=list(labels); t=cKDTree(Q); n=len(L); pr=t.query_pairs(.013*H,output_type='ndarray'); a,b=own[pr[:,0]],own[pr[:,1]]; k=a!=b
    C=coo_matrix((np.ones(k.sum()),(a[k],b[k])),(n,n)).tocsr(); C=C+C.T; size=np.bincount(own,minlength=n); body=np.array([x=='body' for x in L]); moved=[]
    if not body.any(): return L,moved
    ids=np.where(body)[0]; nc,c=connected_components(C[ids][:,ids]); w=np.bincount(c,size[ids]); main=w.argmax()
    for q in range(nc):
        if q==main or w[q]>.35*w[main]: continue
        g=ids[c==q]; row=np.asarray(C[g].sum(0)).ravel(); touch={}
        for i in np.where(row>0)[0]:
            if L[i]!='body': touch[labels[i]]=touch.get(labels[i],0)+row[i]
        if touch:
            to=max(touch,key=touch.get)
            for i in g: L[i]=to
            moved.append((to,len(g),int(w[q])))
    return L,moved
def rig(sid,P,F):
    f=glob.glob(f'{RIG}/{sid}_*.json')[0]; j=json.load(open(f)); l=np.load(f[:-5]+'.lab.npz')
    raw=np.load(f'/tmp/titan/parts/{os.path.basename(f)[:-5]}.npz'); V=l['V']; own=l['own']; T=raw['tri']; A=V[T]; ar=np.linalg.norm(np.cross(A[:,1]-A[:,0],A[:,2]-A[:,0]),axis=1)/2
    rng=np.random.default_rng(1); n=np.minimum(400,np.ceil(ar/(V[:,2].max()*.012)**2).astype(int)); k=np.repeat(np.arange(len(T)),n); u,v=rng.random((2,len(k))); w=u+v>1; u[w],v[w]=1-u[w],1-v[w]   # points on every surface
    Q=np.r_[V,A[k,0]+u[:,None]*(A[k,1]-A[k,0])+v[:,None]*(A[k,2]-A[k,0])]; o_=np.r_[own,own[T[k,0]]]; Q=np.c_[Q[:,0],Q[:,2],-Q[:,1]]
    j['labels'],moved=held(j['labels'],Q,o_,P[:,1].max())
    d,ix=cKDTree(Q).query(P,k=1,workers=-1); ls,li=np.unique(np.array(j['labels']),return_inverse=True); vl=li[o_[ix]]
    # a separate piece (a claw, a stud, a tooth) goes with ONE part of the body
    _,inv=np.unique(P.round(4),axis=0,return_inverse=True); inv=inv.ravel(); E=inv[F.reshape(-1,3).astype(int)]; m_=inv.max()+1
    nc,cl=connected_components(coo_matrix((np.ones(len(E)*2),(np.r_[E[:,0],E[:,1]],np.r_[E[:,1],E[:,2]])),(m_,m_))); cl=cl[inv]; vote=np.zeros((nc,len(ls))); np.add.at(vote,(cl,vl),1/(d+.01*P[:,1].max()))
    top=vote.argmax(1); sure=vote.max(1)>.6*vote.sum(1); vl=np.where(sure[cl],top[cl],vl); lab=ls[vl].astype(object); mixed=int((~sure).sum())
    H=P[:,1].max(); names=[];par=[];pos=[]
    def bone(n,p,at): names.append(n); par.append(names.index(p) if p else -1); pos.append(np.array(at,float)); return len(names)-1
    lo,hi=P.min(0),P.max(0); body=lab=='body'; bp=P[body] if body.any() else P; blo,bhi=bp.min(0),bp.max(0); c=(blo+bhi)/2
    hips=[gl(x['hip']) for x in j['legs']]
    bone('Body',None,[0,float(np.mean([h[1] for h in hips])) if hips else float(c[1]),float(np.mean([h[2] for h in hips])) if hips else float(c[2])])
    Wt=np.zeros((len(P),4)); Jt=np.zeros((len(P),4),int); Wt[:,0]=1
    def put(m,a,b=None,w=None):
        Jt[m]=0; Wt[m]=0
        Jt[m,0]=a
        if b is None: Wt[m,0]=1
        else: Jt[m,1]=b; Wt[m,1]=w; Wt[m,0]=1-w
    def chain(m,pts,ids,soft):   # smooth weights along a polyline; pts[k] = joint of ids[k], last = tip
        if not m.any(): return
        q=P[m]; s=np.zeros(len(q)); best=np.full(len(q),1e9); L=0; at=[0]
        for a,b in zip(pts[:-1],pts[1:]):
            ab=b-a; n=np.linalg.norm(ab)+1e-9; t=np.clip((q-a)@ab/n/n,0,1); dd=np.linalg.norm(q-(a+t[:,None]*ab),axis=1); k=dd<best; s[k]=L+t[k]*n; best[k]=dd[k]; L+=n; at.append(L)
        jt=np.full((len(q),4),0); wt=np.zeros((len(q),4)); jt[:,0]=ids[0]; wt[:,0]=1
        for k in range(1,len(ids)):
            w=smooth((s-(at[k]-soft))/(2*soft)); u=w>0; jt[u,0]=ids[k-1]; jt[u,1]=ids[k]; wt[u,0]=1-w[u]; wt[u,1]=w[u]
        Jt[m]=jt; Wt[m]=wt
    legless=not j['legs']; root='Body'
    if legless:                   # snakes, blobs, ghosts: a soft spine along the longer of height and length
        ax=2 if (bhi-blo)[2]>1.15*(bhi-blo)[1] else 1; e=(bhi-blo)[ax]; pts=[c.copy() for _ in range(4)]
        for k in range(4): pts[k][ax]=blo[ax]+e*(.12+.26*k) if ax==1 else bhi[ax]-e*(.12+.26*k)  # upright: from the floor up; lying: from the head (front +Z) back
        ids=[bone(f'Spine{k+1}','Body' if k==0 else f'Spine{k}',pts[k]) for k in range(3)]; chain(body,pts,ids,e*.13)
        root=(lambda y,z:f'Spine{1+int(np.argmin([abs((y if ax==1 else z)-pts[k][ax]) for k in range(3)]))}')
    pr=lambda at: root(at[1],at[2]) if legless else 'Body'
    if j['head']:
        h=gl(j['head']); hb=bone('Head',pr(h),h); put((lab=='head')|(lab=='jaw'),hb)
        if j['jaw'] and (lab=='jaw').any(): put(lab=='jaw',bone('Jaw','Head',gl(j['jaw'])))
    legs=[]
    for i,x in enumerate(j['legs']):
        h,k,a,f0=[gl(x[q]) for q in('hip','knee','ankle','foot')]
        if a[1]>.34*H: a,k=np.array([f0[0],.07*H,f0[2]]),a       # a spider leg measured too high: its top is the knee
        if k[1]>h[1]+.02*H and a[1]>k[1]: k=(h+a)/2
        if x['kind']=='limb' and (np.linalg.norm(h-k)+np.linalg.norm(k-a)<.13*H or min(np.linalg.norm(h-k),np.linalg.norm(k-a))<.025*H): x['kind']='stub'
        ia=bone(f'Leg{i}A','Body',h); ib=bone(f'Leg{i}B',f'Leg{i}A',k); ic=bone(f'Leg{i}C',f'Leg{i}B',a)
        m=lab==f'leg{i}'; L=np.linalg.norm(h-k)+np.linalg.norm(k-a)
        stub=x['kind']=='stub'; chain(m,[h,k,a,np.array([a[0],0,a[2]])],[ia,ib,ic],max(.09*L,1e-3) if not stub else max(.22*L,1e-3))
        q=P[m]; fl=m.copy(); fl[m]=(q[:,1]<a[1]) ; put(fl&(P[:,1]<a[1]*.8),ic)
        fq=q[q[:,1]<max(.12*H,a[1])] if len(q) else q; r=np.linalg.norm(fq[:,[0,2]]-f0[[0,2]],axis=1).max() if len(fq) else .1
        legs.append(dict(kind=x['kind'],hip=h.tolist(),knee=k.tolist(),ankle=a.tolist(),foot=f0.tolist(),n=int(m.sum()),r=float(r)))
    for i,x in enumerate(j['arms']):
        p=[gl(q) for q in x['pts']]; ia=bone(f'Arm{i}A',pr(p[0]),p[0]); mid=p[len(p)//2] if len(p)>2 else (p[0]+p[-1])/2; ib=bone(f'Arm{i}B',f'Arm{i}A',mid); chain(lab==f'arm{i}',[p[0],mid,p[-1]],[ia,ib],.1*np.linalg.norm(p[-1]-p[0])+1e-3)
    if j['tail'] and (lab=='tail').any():
        p=np.array([gl(q) for q in j['tail']]); s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]; at=[np.array([np.interp(u*s[-1],s,p[:,k]) for k in range(3)]) for u in(0,.33,.66,1)]
        ids=[bone(f'Tail{k+1}',pr(at[0]) if k==0 else f'Tail{k}',at[k]) for k in range(3)]; chain(lab=='tail',at,ids,.12*s[-1]+1e-3)
    for i,x in enumerate(j['wings']):
        r=gl(x['root']); put(lab==f'wing{i}',bone(f'Wing{i}',pr(r),r))
    Wt/=Wt.sum(1,keepdims=True); used=np.unique(Jt[Wt>0])
    return names,par,np.array(pos),Jt,Wt,legs,dict(moved=moved,clear=float(np.quantile(P[(lab=='body')|(lab=='jaw')|(lab=='head')][:,1],.004)) if (lab=='body').any() else 0.,lo=P.min(0).tolist(),hi=P.max(0).tolist(),H=float(H),mixed=mixed,pieces=int(nc),far=float(np.quantile(d,.99)),head=bool(j['head']),jaw='Jaw' in names,arms=len(j['arms']),wings=len(j['wings']),tail='Tail1' in names,legless=legless,unused=[names[i] for i in range(len(names)) if i not in used and i])
def main(out,ids):
    g=G.GLTF2(); g.asset=G.Asset(version='2.0',generator='SFM titan'); g.samplers=[G.Sampler()]; blob=bytearray(); info={}; tops=[]
    def view(b,target=None):
        while len(blob)%4: blob.append(0)
        g.bufferViews.append(G.BufferView(buffer=0,byteOffset=len(blob),byteLength=len(b),target=target)); blob.extend(b); return len(g.bufferViews)-1
    def ac(a,typ,target=None,mm=False):
        a=np.ascontiguousarray(a); ct={np.dtype(np.float32):5126,np.dtype(np.uint16):5123,np.dtype(np.uint32):5125}[a.dtype]; v=view(a.tobytes(),target)
        g.accessors.append(G.Accessor(bufferView=v,componentType=ct,count=len(a),type=typ,min=a.min(0).tolist() if mm else None,max=a.max(0).tolist() if mm else None)); return len(g.accessors)-1
    def node(**k): g.nodes.append(G.Node(**k)); return len(g.nodes)-1
    g.materials.append(G.Material(name='marker')); s=.025
    tp=np.array([(0,0,0),(1,0,0),(0,0,-1),(0,1,0)],np.float32)*.05; tp-=(tp.max(0)+tp.min(0))/2; tf=np.array([0,2,1,0,1,3,0,3,2,1,2,3],np.uint16)
    ta,ti=ac(tp,'VEC3',34962,True),ac(tf,'SCALAR',34963)
    for i,sid in enumerate(ids):
        S=source(sid); P=S['P'].astype(float); off=np.array([(i%6)*14,0,-(i//6)*14.]); names,par,pos,J,Wg,legs,rep=rig(sid,P,S['F']); info[sid]=dict(rep,name=S['name'],bones=names,parent=par,pos=pos.round(4).tolist(),legs=legs,tris=len(S['F'])//3,verts=len(P))
        g.images.append(G.Image(bufferView=view(S['img']),mimeType=S['mime'],name=S['name'])); g.textures.append(G.Texture(source=len(g.images)-1,sampler=0))
        g.materials.append(G.Material(name=S['name'],doubleSided=S['mat'].doubleSided,pbrMetallicRoughness=G.PbrMetallicRoughness(baseColorTexture=G.TextureInfo(index=len(g.textures)-1),metallicFactor=0,roughnessFactor=S['mat'].pbrMetallicRoughness.roughnessFactor)))
        q=P+off
        pr=G.Primitive(attributes=G.Attributes(POSITION=ac(q.astype(np.float32),'VEC3',34962,True),NORMAL=ac(S['N'].astype(np.float32),'VEC3',34962),TEXCOORD_0=ac(S['UV'].astype(np.float32),'VEC2',34962),JOINTS_0=ac(J.astype(np.uint16),'VEC4',34962),WEIGHTS_0=ac(Wg.astype(np.float32),'VEC4',34962)),indices=ac(S['F'].astype(np.uint16 if len(P)<65535 else np.uint32),'SCALAR',34963),material=len(g.materials)-1)
        g.meshes.append(G.Mesh(name=S['name'],primitives=[pr])); mi=len(g.meshes)-1
        js=[node(name=n if len(ids)==1 else f'{sid}_{n}',translation=(pos[k]+off if par[k]<0 else pos[k]-pos[par[k]]).tolist(),children=[]) for k,n in enumerate(names)]
        for k,p in enumerate(par):
            if p>=0: g.nodes[js[p]].children.append(js[k])
        ib=np.tile(np.eye(4,dtype=np.float32),(len(names),1,1)); ib[:,3,:3]=-(pos+off)
        g.skins.append(G.Skin(name=S['name'],joints=js,skeleton=js[0],inverseBindMatrices=ac(ib.reshape(-1,16),'MAT4')))
        tops+=[js[0],node(name=S['name'],mesh=mi,skin=len(g.skins)-1)]
        for m,o in(('MO',(0,0,0)),('MF',(0,0,1)),('MU',(0,1,0))):
            g.meshes.append(G.Mesh(name=f"{S['name']}_{m}",primitives=[G.Primitive(attributes=G.Attributes(POSITION=ta),indices=ti,material=0)])); tops.append(node(name=f"{S['name']}_{m}",mesh=len(g.meshes)-1,translation=(off+o).tolist()))
    g.scenes=[G.Scene(nodes=tops)]; g.scene=0; g.buffers=[G.Buffer(byteLength=len(blob))]; g.set_binary_blob(bytes(blob)); g.save_binary(out); json.dump(info,open(out[:-4]+'.json','w')); return info
if __name__=='__main__':
    ids=[]
    for a in sys.argv[2:]:
        if '-' in a: x,y=map(int,a.split('-')); ids+=[f'S{k:03d}' for k in range(x,y+1)]
        else: ids.append(a)
    inf=main(sys.argv[1],ids); print(len(inf),'monsters',os.path.getsize(sys.argv[1])/1e6,'MB; most bones',max(len(v['bones']) for v in inf.values()))
    if len(inf)==150:
        L=['-- made by tools/titan/skin.py: h = height the rig was made at, clear = free height under the belly, legs = one letter each (l bends at the knee, s stub)','return {']
        for k,v in inf.items(): L.append(f"\t[{int(k[1:])}] = {{ h = {v['H']:.2f}, clear = {max(0,v['clear']):.2f}, legs = \"{''.join(l['kind'][0] for l in v['legs'])}\" }},")
        open(R+'/src/ReplicatedStorage/Shared/CreatureProfiles.luau','w').write('\n'.join(L)+'\n}\n')
    print('held pieces:',{v['name'][6:]:[(a,b) for a,b,c in v['moved'] if c>250] for v in inf.values() if any(c>250 for a,b,c in v['moved'])})
    for k,v in inf.items():
        w=[f"leg{i} {l['n']} verts" for i,l in enumerate(v['legs']) if l['n']<25]
        if v['far']>.03*v['H'] or v['mixed']>.04*v['pieces'] or w or v['unused']: print('CHECK',v['name'],v['mixed'],'of',v['pieces'],f"far {v['far']/v['H']:.3f}",w,v['unused'])
