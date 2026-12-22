"""Pack models/<kind>/*.glb into one GLB per kind (models/packs/*.glb) for a single File > Import 3D in Studio.
Each mesh becomes SFM_<K>_<name> plus 3 tiny markers (_MO origin, _MF front, _MU up) read by Shared/ModelImport.luau.
usage: python3 pack_models.py [monsters guns dummies eggs]"""
import bpy, sys, os, glob, math
from mathutils import Matrix, Vector
R=os.path.abspath(__file__).rsplit('/tools/',1)[0]
K={'monsters':'M','guns':'G','dummies':'D','eggs':'E'}
MAXT=int(os.environ.get('MAXT','10000')); TEX=int(os.environ.get('TEX','512'))
os.makedirs(R+'/models/packs',exist_ok=True)
def tri(name,at,mat):
    s=.05; V=[(0,0,0),(s,0,0),(0,s,0),(0,0,s)]; F=[(0,2,1),(0,1,3),(0,3,2),(1,2,3)]
    c=Vector((s/2,s/2,s/2))                       # bounding box centre exactly on the point
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(Vector(v)-c) for v in V],[],F); me.materials.append(mat)
    o=bpy.data.objects.new(name,me); o.location=at; bpy.context.collection.objects.link(o); return o
for kind in (sys.argv[1:] or K):
    files=sorted(glob.glob(f'{R}/models/{kind}/*.glb'))
    if not files: continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mk=bpy.data.materials.new('marker'); x=0; cols=6; total=0; bad=[]
    for i,f in enumerate(files):
        before=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f)
        obs=[o for o in bpy.data.objects if o not in before]; ms=[o for o in obs if o.type=='MESH']; assert len(ms)==1,(f,len(ms)); o=ms[0]
        o.data.transform(o.matrix_world); o.parent=None; o.matrix_world=Matrix.Identity(4)
        n=os.path.basename(f)[:-4].replace(' ','_'); full=f'SFM_{K[kind]}_{n}'
        if len(o.data.polygons)>MAXT:
            m=o.modifiers.new('d','DECIMATE'); m.ratio=MAXT/len(o.data.polygons)*.98; bpy.context.view_layer.objects.active=o; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.ops.object.modifier_apply(modifier='d')
        total+=len(o.data.polygons); o.name=full; o.data.name=full
        for s in o.data.materials:
            for nd in s.node_tree.nodes:
                if nd.type=='TEX_IMAGE' and nd.image and nd.image.size[0]>TEX: nd.image.scale(TEX,TEX); nd.image.pack()
        at=Vector(((i%cols)*14,(i//cols)*14,0)); o.location=at
        tri(full+'_MO',at,mk); tri(full+'_MF',at+Vector((0,-1,0)),mk); tri(full+'_MU',at+Vector((0,0,1)),mk)
        for q in obs:
            if q.type!='MESH': bpy.data.objects.remove(q)
    out=f'{R}/models/packs/SFM_{kind}.glb'
    bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',export_image_format='JPEG',export_image_quality=88)
    print(f'PACK {kind}: {len(files)} models, {total} tris, {os.path.getsize(out)/1e6:.1f} MB')
