import sys,os,pickle; os.environ['SFM_THUMBS']='1'; os.environ['SFM_GUI_FONT']='/home/claude/sfm/research/renderer/gui/FredokaOne-Regular.ttf'
D='/home/claude/sfm/research/renderer'; sys.path[:0]=[D,D+'/gui']
import gui_render as G, render as R, numpy as np, inspect
print([ (n,str(inspect.signature(f))) for n,f in vars(G).items() if inspect.isfunction(f) and n in('bundle','run','parse','build_bundle','make_bundle')])
b=[f for n,f in vars(G).items() if inspect.isfunction(f) and 'bundle' in n][0]
out={}
for snap in('winter','rewards'):
    import inspect
    p=b(src='/home/claude/sfm/src',scene='scene_v23.luau',vw=1280,vh=720,snap=snap,rebuild=False) if 'src' in inspect.signature(b).parameters else b('/home/claude/sfm/src','scene_v23.luau',1280,720,snap,False)
    r=G.parse(G.run(p)); nodes=r[0] if isinstance(r,tuple) else r
    def walk(n):
        yield n
        for k in n.kids: yield from walk(k)
    seq=[]
    roots=nodes if isinstance(nodes,list) else [nodes]
    for q in roots:
        for n in walk(q):
            if n.cls=='ViewportFrame' and n.vp and n.p.get('Name','')=='Item3D' or (n.cls=='ViewportFrame' and n.vp and n.p.get('Name')!='Thumb'):
                R.TRIS=[]
                for k in n.vp:
                    if not k.p.get('Size') or not k.p.get('CFrame'): continue
                    q_=R.Part(); q_.cls,q_.shape,q_.mesh=k.cls,str(k.p.get('Shape','')),None; q_.cf,q_.size=np.array(k.p['CFrame']['v']),np.array(k.p['Size']['v']); q_.color=G.c3(k,'Color',(.64,.64,.65)); q_.tr=float(k.p.get('Transparency',0) or 0); q_.mat=str(k.p.get('Material','')); q_.surf={f:str(k.p.get(f+'Surface','')) for f in R.FACES}; R.add_part(q_)
                seq.append(np.array(R.TRIS,np.float32))
    print(snap,[len(s) for s in seq]); out[snap]=seq
pickle.dump(out,open('/tmp/film/items.pkl','wb'))
