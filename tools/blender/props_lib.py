"""props_lib: lane props (v18). One script per zone range (props_a/b/c.py) registers props with @prop(zone,'Name','L'|'M'|'S'); run(zones) builds
them, bakes ALL props of a zone into ONE shared texture (so they batch) and writes models/props/Z01_Name.glb.
House rules: 1 unit = 1 stud at scale 1, FRONT = -Y (towards the lane), feet on z=0 round the origin. S <= 4 wide, M <= 9 wide / 7 deep, L <= 16 wide / 14 deep.
Triangles: S 150-400, M 600-1200, L up to 3000. Colours: tokens of the zone palette in Shared/PropKit.luau ('g', 'g+' lighter and warmer, 'g-' darker and cooler).
env: FAST=1 (speckled bake)  TEX=512  ONLY=Name,Name"""
import sys, os, re, math, random; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import bpy, bmesh
from mathutils import Vector, Matrix
from helpers_zone import *
from helpers_z3 import curve, limb, twist, drip
from helpers_z4 import puddle, pit
from helpers_z5 import cane, mallow, swirl
from helpers_z7 import tone, crust, icicle, dome
from helpers_z8 import coral
from helpers_z10 import gem, lath, paint, geode
from helpers_z12 import flame, rag, branch, gnarl, gourd
from helpers_z13 import fire, log, hoop
from helpers_a import setup
ROOT=os.path.abspath(__file__).rsplit('/tools/',1)[0]; FAST=bool(os.environ.get('FAST')); TEX=int(os.environ.get('TEX','512'))
PAL=[]
for m in re.finditer(r'^\t\{ --\[\[pal (\d+)\]\](.*)\},?$',open(ROOT+'/src/ReplicatedStorage/Shared/PropKit.luau',encoding='utf-8').read(),re.M):
    PAL.append(dict(re.findall(r'(\w+) = "(\w{6})"',m[2])))
P={}                       # zone -> [(name,kind,fn)]
Zn=[1]; K=[None]
LIT,DRK=(255,243,176),(34,26,84)      # PropKit.Step uses the same numbers
def c(tok):
    if tok[0]=='#': return tok
    h=PAL[Zn[0]-1][tok.rstrip('+-')]; v=[int(h[i:i+2],16) for i in (0,2,4)]
    for s in tok[len(tok.rstrip('+-')):]: a,t=(LIT,.2) if s=='+' else (DRK,.26); v=[x+(y-x)*t for x,y in zip(v,a)]
    return '#%02x%02x%02x'%tuple(int(round(x)) for x in v)
def prop(zone,name,kind,pitch=None):
    def d(fn): P.setdefault(zone,[]).append((name,kind,fn,pitch)); return fn
    return d
# ---- shapes ------------------------------------------------------------------------------------------------
def three(tok,parts,top=.55):
    """3 colour steps on finished parts: light top, mid, dark foot/underside; studs follow"""
    k=K[0]
    for o in parts:
        z=[v.co.z for v in o.data.vertices]; lo,hi=min(z),max(z)
        tone(k,o,c(tok+'+'),lambda p,n:n.z>top); tone(k,o,c(tok+'-'),lambda p,n:n.z<-.2 or (p.z<lo+(hi-lo)*.24 and n.z<.5))
def lump(size,at,tok,e=.45,nu=12,nv=6,rot=(0,0,0),t3=True,**kw):
    k=K[0]; n=len(k.parts); k.blob(size,c(tok),e=e,nu=nu,nv=nv,at=at,rot=rot,**kw)
    if t3: three(tok,k.parts[n:])
def rock(size,at,tok,seed=1,rot=(0,0,0),e=.5,nu=8,nv=4,j=.1,**kw):
    k=K[0]; n=len(k.parts); hb.rock(k,size,c(tok),at,rot=rot,seed=seed,e=e,nu=nu,nv=nv,j=j,**kw); three(tok,k.parts[n:])
def block(size,at,tok,rot=(0,0,0),bev=.18,t3=False,**kw):
    """bevelled brick, at = centre of its FOOT"""
    k=K[0]; n=len(k.parts); k.box(size,c(tok),bevel=min(bev,min(size)*.3) if max(size)>1.2 else 0,at=(at[0],at[1],at[2]+size[2]/2),rot=rot,**kw)
    if t3: three(tok,k.parts[n:],.8)
def lathe(prof,at,tok,seg=12,rot=(0,0,0),t3=False,**kw):
    k=K[0]; n=len(k.parts); hb.lathe(k,prof,c(tok),seg=seg,at=at,rot=rot,**kw)
    if t3: three(tok,k.parts[n:])
def trunk(pts,tok,n=6,seg=7,j=.12,seed=1,**kw): kw.setdefault('studs',False); gnarl(K[0],pts,n,c(tok),seg=seg,j=j,seed=seed,**kw)
def tube(pts,r,tok,seg=6,**kw): kw.setdefault('studs',False); K[0].tube(pts,r if isinstance(r,(list,tuple)) else [r]*len(pts),c(tok),seg=seg,**kw)
def cone(a,b,r,tok,seg=5,mid=None,**kw): kw.setdefault('smooth',False); K[0].cone(a,b,r,c(tok),mid=mid,seg=seg,**kw)
def tuft(at,n,h,toks,r=.28,spread=.9,seed=1):
    q=random.Random(seed); x,y,z=at
    for i in range(n):
        a=2*pi*(i+q.uniform(-.3,.3))/n; l=h*q.uniform(.7,1.05); s=spread*q.uniform(.6,1)
        cone((x+cos(a)*.25,y+sin(a)*.25,z-.1),(x+cos(a)*s,y+sin(a)*s,z+l),r,toks[i%len(toks)],seg=4,mid=(x+cos(a)*s*.4,y+sin(a)*s*.4,z+l*.6))
def blade(at,yaw,l,w,tok,up=.6,droop=.5,nv=4,studs=False,th=.14):
    """broad leaf from `at`, rising then drooping"""
    x,y,z=at; d=(cos(rad(yaw)),sin(rad(yaw)))
    leaf(K[0],[(x,y,z),(x+d[0]*l*.35,y+d[1]*l*.35,z+l*up*.8),(x+d[0]*l*.72,y+d[1]*l*.72,z+l*up),(x+d[0]*l,y+d[1]*l,z+l*(up-droop))],w,c(tok),side=(-d[1],d[0],0),nv=nv,nu=2,studs=studs,th=th)
def cap(at,r,h,tok,spots=None,seg=14,rot=(0,0,0),ns=5,seed=1,under=None,studs=True,sr=.17):
    """mushroom cap: dome with a rolled rim, pale gills, raised spots"""
    k=K[0]; n=len(k.parts); hb.lathe(k,[(0,h*.12),(r*.62,.0),(r*.96,-h*.12),(r,h*.1),(r*.86,h*.52),(r*.5,h*.88),(0,h)],c(tok),seg=seg,studs=studs)
    three(tok,k.parts[n:],.72)
    for o in k.parts[n:]: tone(k,o,c(under or 'w-'),lambda p,m:m.z<-.05 and (p.x**2+p.y**2)**.5<r*.9)
    if spots:
        q=random.Random(seed); sf=Surf(k.parts[n:])
        for i in range(ns):
            a=rad(-90+360*i/ns+q.uniform(-16,16)); el=rad(q.choice((22,34,58))); p,nn=sf.out((0,0,h*.1),(cos(a)*cos(el),sin(a)*cos(el),sin(el))); s=r*sr*q.uniform(.8,1.3)
            k.tube([p-nn*.12,p+nn*s*.35,p+nn*s*.55],[s,s*.95,s*.55],c(spots),seg=6,studs=False,smooth=False); k.nostuds(p,s)
    k.group(n,T(*at,*rot)); 
def shift(n,*a): K[0].group(n,T(*a))
def mark(): return len(K[0].parts)
# ---- finishing ----------------------------------------------------------------------------------------------
def tris(o): return sum(len(f.vertices)-2 for f in o.data.polygons)
def close(k,name,kind,pitch):
    """studs, culling, join; stud sides are remembered so that they cost no texture space"""
    for o in k.parts:
        b=bmesh.new(); b.from_mesh(o.data)
        if b.calc_volume(signed=True)<0: bmesh.ops.reverse_faces(b,faces=b.faces); b.to_mesh(o.data)
        b.free()
        if o['studs'] and not len(o['only']): o['only']=['+x','-x','+y','-y','+z']
    p=pitch or {'S':1.25,'M':1.5,'L':1.7}[kind]; k.pitch=p; k.r=.31*p; k.h=.2*p; k.studs(); k.name=name; dict(zip(k.done.__code__.co_freevars,(x.cell_contents for x in k.done.__closure__)))['cull']()
    body=[o for o in k.parts if not o.name.startswith('studs')]; st=[o for o in k.parts if o.name.startswith('studs')]
    for o in k.parts:
        a=o.data.attributes.new('side','INT','FACE'); s=o in st
        if s: a.data.foreach_set('value',[int(i%(k.seg+1)<k.seg) for i in range(len(o.data.polygons))])
    bpy.ops.object.select_all(action='DESELECT')
    for o in k.parts: o.select_set(True)
    bpy.context.view_layer.objects.active=k.parts[0]; bpy.ops.object.join(); o=bpy.context.object
    b=bmesh.new(); b.from_mesh(o.data); lo=min(v.co.z for v in b.verts)
    bmesh.ops.delete(b,geom=[f for f in b.faces if f.normal.z<-.8 and f.calc_center_median().z<lo+.12],context='FACES'); b.to_mesh(o.data); b.free()
    o.data.transform(Matrix.Translation((0,0,-lo))); o.name=o.data.name=name; k.nstud_=0; k.parts=[]; k.keep=[]
    if hasattr(k,'toned'): k.toned.clear()
    return o
def unwrap(o):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
    b=bmesh.new(); b.from_mesh(o.data); L=b.faces.layers.int['side']
    for f in b.faces: f.select=not f[L]
    for f in b.faces: f.hide=bool(f[L])
    b.to_mesh(o.data); b.free()
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_mode(type='FACE'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.0025); bpy.ops.object.mode_set(mode='OBJECT')
    b=bmesh.new(); b.from_mesh(o.data); L=b.faces.layers.int['side']; U=b.loops.layers.uv.active
    for f in b.faces: f.hide=False
    for f in b.faces:
        if not f[L]: continue
        top=next((g for e in f.edges for g in e.link_faces if not g[L]),None)       # the stud's top: same colour, so borrow its texels
        if top is None: continue
        cen=sum((l[U].uv for l in top.loops),Vector((0,0)))/len(top.loops); uv={l.vert:l[U].uv.copy() for l in top.loops}
        ed=[l for l in f.loops if l.vert in uv]
        for l in f.loops:
            if l.vert in uv: l[U].uv=cen.lerp(uv[l.vert],.8)
            else: q=min(ed,key=lambda m:(m.vert.co-l.vert.co).length); l[U].uv=cen.lerp(uv[q.vert],.8)
    b.to_mesh(o.data); b.free()
def run(zones,only=None):
    only=only or tuple(x for x in os.environ.get('ONLY','').split(',') if x)
    for z in zones:
        Zn[0]=z; k=K[0]=setup('Z%02d'%z,pitch=1.3,stud_r=.31,stud_h=.2,stud_seg=6,tol=.34); obs=[]
        for name,kind,fn,pitch in P[z]:
            if only and name not in only: continue
            random.seed(z*100+len(obs)); fn(); s=sum(1 for _ in k.parts); o=close(k,'Z%02d_%s'%(z,name),kind,pitch); obs.append(o); d=o.dimensions
            n=tris(o); hi={'S':400,'M':1200,'L':3000}[kind]; print('PROP',o.name,kind,'tris',n,'size %.1f x %.1f x %.1f'%tuple(d),'' if n<=hi else '!!! OVER %d'%hi)
        for i,o in enumerate(obs):
            a=o.data.attributes.new('pid','INT','FACE'); a.data.foreach_set('value',[i]*len(o.data.polygons)); o.data.transform(Matrix.Translation((i*70,0,0)))
        bpy.ops.object.select_all(action='DESELECT')
        for o in obs: o.select_set(True)
        names=[o.name for o in obs]; bpy.context.view_layer.objects.active=obs[0]; bpy.ops.object.join(); o=bpy.context.object; unwrap(o)
        gc=PAL[z-1].get('G','7d8a6a'); g=bpy.data.meshes.new('g'); g.from_pydata([(-60,-60,0),(500,-60,0),(500,60,0),(-60,60,0)],[],[(0,1,2,3)]); g.materials.append(k.mat('#'+gc)); go=bpy.data.objects.new('g',g); bpy.context.collection.objects.link(go)
        for m in bpy.data.materials:                                      # tokens listed in PropKit as glowing get lifted
            if m.get('col') in k.glowcols: s=m.node_tree.nodes['Principled BSDF'].inputs['Base Color']; s.default_value=[min(3,x*1.5+.02) for x in s.default_value[:3]]+[1]
        sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=8 if FAST else 40; sc.cycles.max_bounces=3
        w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.93,.97,1,1); w.node_tree.nodes['Background'].inputs[1].default_value=1
        sun=bpy.data.lights.new('s','SUN'); sun.energy=1.1; sun.angle=.9; sun.color=(1,.96,.86); so=bpy.data.objects.new('s',sun); so.rotation_euler=(rad(26),rad(10),0); sc.collection.objects.link(so)
        bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
        def bake(kind,flt):
            im=bpy.data.images.new(kind,TEX,TEX)
            for m in o.data.materials: n=m.node_tree.nodes.new('ShaderNodeTexImage'); n.image=im; m.node_tree.nodes.active=n
            bpy.ops.object.bake(type='DIFFUSE',pass_filter=flt,margin=3); a=np.empty(TEX*TEX*4,np.float32); im.pixels.foreach_get(a); return a.reshape(-1,4)
        full=bake('full',{'COLOR','DIRECT','INDIRECT'}); flat=bake('flat',{'COLOR'}); a=flat.copy(); a[:,:3]=np.clip(flat[:,:3]*.22+full[:,:3]*.78,0,1); a[:,3]=1
        im=bpy.data.images.new('P_Z%02d'%z,TEX,TEX); im.pixels.foreach_set(a.ravel()); im.update(); out=ROOT+'/models/props'; os.makedirs(out,exist_ok=True)
        im.filepath_raw=os.environ.get('TMPDIR','/tmp')+'/P_Z%02d_%d.png'%(z,os.getpid()); im.file_format='PNG'; im.save(); im.pack(); os.remove(im.filepath_raw)
        m=bpy.data.materials.new('P_Z%02d'%z); m.use_nodes=True; t=m.node_tree.nodes.new('ShaderNodeTexImage'); t.image=im
        p=m.node_tree.nodes['Principled BSDF']; m.node_tree.links.new(t.outputs[0],p.inputs['Base Color']); p.inputs['Roughness'].default_value=.45
        for i,n in enumerate(names):
            q=o.copy(); q.data=o.data.copy(); sc.collection.objects.link(q); b=bmesh.new(); b.from_mesh(q.data); L=b.faces.layers.int['pid']
            bmesh.ops.delete(b,geom=[f for f in b.faces if f[L]!=i],context='FACES'); bmesh.ops.triangulate(b,faces=b.faces); 
            for f in b.faces: f.material_index=0
            b.to_mesh(q.data); b.free(); q.data.transform(Matrix.Translation((-i*70,0,0))); q.data.materials.clear(); q.data.materials.append(m)
            for x in ('side','pid'): q.data.attributes.remove(q.data.attributes[x])
            q.name=q.data.name=n; bpy.ops.object.select_all(action='DESELECT'); q.select_set(True); bpy.context.view_layer.objects.active=q
            bpy.ops.export_scene.gltf(filepath=f'{out}/{n}.glb',export_format='GLB',use_selection=True,export_image_format='JPEG',export_image_quality=90)
        print('ZONE',z,'done')
def main():
    a=[x for x in sys.argv[1:] if x[0].isdigit()] or ['%d-%d'%(min(P),max(P))]; Z=[]
    for x in a: l,h=(x.split('-')+[x])[:2]; Z+=range(int(l),int(h)+1)
    run([z for z in Z if z in P])
