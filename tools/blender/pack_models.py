"""Pack models/<kind>/*.glb into one GLB per kind (models/packs/*.glb) for a single File > Import 3D in Studio.
Each mesh becomes SFM_<K>_<name> plus 3 tiny markers (_MO origin, _MF front, _MU up) read by Shared/ModelImport.luau.
usage: python3 pack_models.py [monsters guns dummies eggs props]
options (environment variables, see README "Performance"):
  TEX=512     largest texture (px)            BOSSTEX=1024  the same for zone bosses (every 8th monster; default TEX)
  MAXT=10000  most triangles per model (more = simplified)
  FAR=1500    also pack a copy of each monster with this many triangles, shown when it is small on screen (0 = no)
  ONLY=S001,S008  only files starting with these        OUT=/tmp/test  other output folder (default models/packs)"""
import bpy, bmesh, sys, os, glob, math
from mathutils import Matrix, Vector
R=os.path.abspath(__file__).rsplit('/tools/',1)[0]
K={'monsters':'M','guns':'G','dummies':'D','eggs':'E','props':'P'}
MAXT=int(os.environ.get('MAXT','10000')); TEX=int(os.environ.get('TEX','512')); FAR=int(os.environ.get('FAR','0')); BOSS=int(os.environ.get('BOSSTEX',TEX))
OUT=os.environ.get('OUT') or R+'/models/packs'; ONLY=tuple(x for x in os.environ.get('ONLY','').split(',') if x)
os.makedirs(OUT,exist_ok=True)
def fewer(o,n):
    if len(o.data.polygons)<=n: return
    b=bmesh.new(); b.from_mesh(o.data)              # weld the texture seams first, else thinning tears the model open there
    bmesh.ops.remove_doubles(b,verts=b.verts,dist=1e-4); b.to_mesh(o.data); b.free()
    if o.data.attributes.get('custom_normal'): o.data.attributes.remove(o.data.attributes['custom_normal'])
    m=o.modifiers.new('d','DECIMATE'); m.ratio=n/len(o.data.polygons)*.98; bpy.context.view_layer.objects.active=o; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.ops.object.modifier_apply(modifier='d')
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35))
def tri(name,at,mat):
    s=.05; V=[(0,0,0),(s,0,0),(0,s,0),(0,0,s)]; F=[(0,2,1),(0,1,3),(0,3,2),(1,2,3)]
    c=Vector((s/2,s/2,s/2))                       # bounding box centre exactly on the point
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(Vector(v)-c) for v in V],[],F); me.materials.append(mat)
    o=bpy.data.objects.new(name,me); o.location=at; bpy.context.collection.objects.link(o); return o
for kind in (sys.argv[1:] or K):
    files=sorted(glob.glob(f'{R}/models/{kind}/*.glb'))
    if os.environ.get('RANGE') and kind=='monsters':   # RANGE=1-48 SUFFIX=_1 SKIP=81,89 : part of the monsters
        a_,b_=map(int,os.environ['RANGE'].split('-')); sk_={int(x) for x in os.environ.get('SKIP','').split(',') if x}
        files=[f for f in files if a_<=int(os.path.basename(f)[1:4])<=b_ and int(os.path.basename(f)[1:4]) not in sk_]
    if ONLY: files=[f for f in files if os.path.basename(f).startswith(ONLY)]
    if not files: continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mk=bpy.data.materials.new('marker'); shared={}; x=0; cols=6; total=0; bad=[]
    for i,f in enumerate(files):
        before=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f)
        obs=[o for o in bpy.data.objects if o not in before]; ms=[o for o in obs if o.type=='MESH']; assert len(ms)==1,(f,len(ms)); o=ms[0]
        o.data.transform(o.matrix_world); o.parent=None; o.matrix_world=Matrix.Identity(4)
        n=os.path.basename(f)[:-4].replace(' ','_'); full=f'SFM_{K[kind]}_{n}'
        fewer(o,MAXT)
        total+=len(o.data.polygons); o.name=full; o.data.name=full
        T=BOSS if kind=='monsters' and n[1:4].isdigit() and int(n[1:4])%8==0 else TEX
        for s in o.data.materials:
            for nd in s.node_tree.nodes:
                if nd.type=='TEX_IMAGE' and nd.image and nd.image.size[0]>T: nd.image.scale(T,T); nd.image.pack()
        if kind=='props':                       # the props of a zone share ONE material and texture
            z=n[:3]; m=shared.setdefault(z,o.data.materials[0]); o.data.materials[0]=m
        at=Vector(((i%cols)*14,(i//cols)*14,0)); o.location=at
        if FAR and kind=='monsters':
            lo=o.copy(); lo.data=o.data.copy(); bpy.context.collection.objects.link(lo); lo.name=lo.data.name=full+'_LO'; fewer(lo,FAR); total+=len(lo.data.polygons)
        tri(full+'_MO',at,mk); tri(full+'_MF',at+Vector((0,-1,0)),mk); tri(full+'_MU',at+Vector((0,0,1)),mk)
        for q in obs:
            if q.type!='MESH': bpy.data.objects.remove(q)
    out=f'{OUT}/SFM_{kind}{os.environ.get('SUFFIX','')}.glb'
    bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',export_image_format='JPEG',export_image_quality=88)
    print(f'PACK {kind}: {len(files)} models, {total} tris, {os.path.getsize(out)/1e6:.1f} MB')
