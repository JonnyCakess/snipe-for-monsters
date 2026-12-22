"""legokit: build studded LEGO-style game models in headless Blender (pip bpy). Z up, FRONT = -Y, feet on z=0.
Every shape is closed; studs are REAL geometry on a regular grid. finish() joins, bakes colour x soft light into one texture, exports GLB."""
import bpy, math, os
import numpy as np
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree

FAST=bool(os.environ.get('FAST'))   # FAST=1: quick low quality preview
def srgb(h):
    h=h.lstrip('#'); c=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple(x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in c)+(1,)

class Kit:
    def __init__(s,name,pitch=1.0,stud_r=.3,stud_h=.17,stud_seg=8,tol=.27):
        s.tol=tol
        bpy.ops.wm.read_factory_settings(use_empty=True)
        s.name=name; s.pitch=pitch; s.r=stud_r*pitch; s.h=stud_h*pitch; s.seg=stud_seg
        s.parts=[]; s.mats={}; s.keep=[]; s.nstud=0
    def mat(s,col,glow=0):
        k=(col,glow)
        if k not in s.mats:
            m=bpy.data.materials.new(col); m.use_nodes=True; m['col']=col; m['glow']=glow
            m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=srgb(col)
            m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.45
            s.mats[k]=m
        return s.mats[k]
    def mesh(s,verts,faces,col,at=(0,0,0),rot=(0,0,0),studs=True,smooth=True,glow=0,only=None,mirror=False):
        me=bpy.data.meshes.new('p'); me.from_pydata([tuple(v) for v in verts],[],faces)
        M=Matrix.Translation(at)@Euler([math.radians(a) for a in rot]).to_matrix().to_4x4()
        me.transform(M)
        def add(me,flip):
            me.materials.append(s.mat(col,glow))
            import bmesh
            b=bmesh.new(); b.from_mesh(me)
            bmesh.ops.recalc_face_normals(b,faces=b.faces); b.to_mesh(me); b.free()
            me.polygons.foreach_set('use_smooth',[smooth]*len(me.polygons))
            o=bpy.data.objects.new('p',me); bpy.context.collection.objects.link(o)
            o['studs']=studs; o['only']=list(only) if only else []
            s.parts.append(o); return o
        o=add(me,False)
        if mirror:
            m2=me.copy(); m2.materials.clear(); m2.transform(Matrix.Scale(-1,4,(1,0,0))); add(m2,True)
        return o
    # rounded solid: squarish super-ellipsoid. e=1 ball ... e=.35 rounded box. taper: top width factor. z0..z1 (-1..1) cuts a band
    def blob(s,size,col,e=.6,ev=None,nu=24,nv=14,taper=1,z0=-1,z1=1,grow=0,**k):
        ev=ev or e; a,b,c=[x/2 for x in size]
        f=lambda w,p: math.copysign(abs(w)**p,w)
        t0=math.asin(max(-1,min(1,math.copysign(abs(z0)**(1/ev),z0)))); t1=math.asin(max(-1,min(1,math.copysign(abs(z1)**(1/ev),z1))))
        V=[];F=[]
        for j in range(nv+1):
            t=t0+(t1-t0)*j/nv; cz=f(math.cos(t),ev) if abs(math.cos(t))>1e-6 else 0; z=f(math.sin(t),ev)
            w=1+(taper-1)*(z+1)/2
            for i in range(nu):
                u=2*math.pi*(i+.5)/nu
                V.append(((a*w+grow)*cz*f(math.cos(u),e),(b*w+grow)*cz*f(math.sin(u),e),c*z))
        for j in range(nv):
            for i in range(nu):
                i2=(i+1)%nu; F.append((j*nu+i,j*nu+i2,(j+1)*nu+i2,(j+1)*nu+i))
        F.append(tuple(range(nu))[::-1]); F.append(tuple(nv*nu+i for i in range(nu)))
        o=s.mesh(V,F,col,**k)
        for q in s.parts[-(2 if k.get('mirror') else 1):]:
            import bmesh
            b=bmesh.new(); b.from_mesh(q.data); bmesh.ops.remove_doubles(b,verts=b.verts,dist=1e-4); bmesh.ops.dissolve_degenerate(b,edges=b.edges,dist=1e-4); bmesh.ops.recalc_face_normals(b,faces=b.faces); b.to_mesh(q.data); b.free()
        return o
    def box(s,size,col,bevel=.12,**k):
        import bmesh
        b=bmesh.new(); bmesh.ops.create_cube(b,size=1); bmesh.ops.scale(b,vec=size,verts=b.verts)
        if bevel: bmesh.ops.bevel(b,geom=b.edges[:],offset=bevel,segments=2,profile=.5,affect='EDGES')
        b.verts.index_update(); V=[v.co.copy() for v in b.verts]; F=[tuple(v.index for v in f.verts) for f in b.faces]; b.free()
        k.setdefault('smooth',False); return s.mesh(V,F,col,**k)
    # flat outline (x,z) thickened along y, edges rounded
    def slab(s,outline,thick,col,bevel=.1,**k):
        import bmesh
        b=bmesh.new(); vs=[b.verts.new((x,-thick/2,z)) for x,z in outline]; f=b.faces.new(vs)
        r=bmesh.ops.extrude_face_region(b,geom=[f]); bmesh.ops.translate(b,vec=(0,thick,0),verts=[v for v in r['geom'] if isinstance(v,bmesh.types.BMVert)])
        if bevel:
            es=[e for e in b.edges if abs(e.verts[0].co.y-e.verts[1].co.y)<1e-6]
            bmesh.ops.bevel(b,geom=es,offset=bevel,segments=2,profile=.5,affect='EDGES',clamp_overlap=True)
        b.verts.index_update(); V=[v.co.copy() for v in b.verts]; F=[tuple(v.index for v in f.verts) for f in b.faces]; b.free()
        k.setdefault('smooth',False); return s.mesh(V,F,col,**k)
    # tube through points with radii
    def tube(s,pts,rad,col,seg=12,**k):
        P=[Vector(p) for p in pts]; V=[];F=[]
        up=Vector((1,0,0)) if abs((P[1]-P[0]).normalized().x)<.9 else Vector((0,0,1))
        for i,p in enumerate(P):
            t=(P[min(i+1,len(P)-1)]-P[max(i-1,0)]).normalized(); n=(up-t*up.dot(t)).normalized(); up=n; b=t.cross(n)
            for j in range(seg):
                a=2*math.pi*j/seg; V.append(p+(n*math.cos(a)+b*math.sin(a))*rad[i])
            if i:
                for j in range(seg):
                    j2=(j+1)%seg; F.append(((i-1)*seg+j,(i-1)*seg+j2,i*seg+j2,i*seg+j))
        F.append(tuple(range(seg))); F.append(tuple((len(P)-1)*seg+j for j in range(seg)))
        return s.mesh(V,F,col,**k)
    def nostuds(s,centre,radius): s.keep.append((Vector(centre),radius))
    def studs(s,flat=.74):
        dg=[]; V=[];T=[];own=[]
        for n,o in enumerate(s.parts):
            o0=len(V); V+= [v.co.copy() for v in o.data.vertices]
            for f in o.data.polygons: T.append([o0+i for i in f.vertices]); own.append(n)
        tree=BVHTree.FromPolygons(V,T); A=np.array(V); lo,hi=A.min(0),A.max(0); placed=[]
        jobs={}
        P=s.pitch
        for ax in range(3):
            u,v=[(1,2),(0,2),(0,1)][ax]
            def grid(q):
                n=int(math.ceil(max(abs(lo[q]),abs(hi[q]))/P))+1
                return [(i+.5)*P for i in range(-n,n)] if q!=2 else [P*.5+i*P for i in range(0,n+1)]
            for sg in (1,-1):
                d=Vector((0,0,0)); d[ax]=-sg
                for gu in grid(u):
                    for gv in grid(v):
                        o=Vector((0,0,0)); o[u]=gu;o[v]=gv;o[ax]=(hi[ax]+1) if sg>0 else (lo[ax]-1)
                        for _ in range(8):
                            loc,nr,fi,_d=tree.ray_cast(o,d)
                            if loc is None: break
                            par=s.parts[own[fi]]; on=par['only']
                            tag=('-' if sg<0 else '+')+'xyz'[ax]
                            hit=nr.dot(-d); 
                            if hit>flat and par['studs'] and (not on or tag in on): jobs.setdefault(own[fi],[]).append((hit,loc.copy(),nr.copy()))
                            break
        n2=s.seg; made=[]
        for pi,js in jobs.items():
            js.sort(key=lambda j:-j[0])
            vv=[];ff=[]
            for hit,loc,nr in js:
                if any((loc-c).length<r+s.r for c,r in s.keep): continue
                if any((loc-q).length<P*.86 for q in placed): continue
                a=nr.orthogonal().normalized(); b=nr.cross(a); ok=True
                for k in range(8):                       # whole footprint must sit on this same part
                    w=2*math.pi*k/8; p=loc+(a*math.cos(w)+b*math.sin(w))*s.r*1.12+nr*.5*P
                    l2,_,f2,dd=tree.ray_cast(p,-nr,P)
                    if l2 is None or own[f2]!=pi or abs(dd-.5*P)>s.tol*P: ok=False;break
                if not ok: continue
                placed.append(loc); base=len(vv); h0=-.12*P
                for r,h in ((s.r,h0),(s.r,s.h*.72),(s.r*.84,s.h)):
                    for k in range(n2):
                        w=2*math.pi*k/n2; vv.append(loc+(a*math.cos(w)+b*math.sin(w))*r+nr*h)
                for q in range(2):
                    for k in range(n2):
                        k2=(k+1)%n2; ff.append((base+q*n2+k,base+q*n2+k2,base+(q+1)*n2+k2,base+(q+1)*n2+k))
                ff.append(tuple(base+2*n2+k for k in range(n2))); s.nstud+=1
            if vv:
                me=bpy.data.meshes.new('st'); me.from_pydata([tuple(x) for x in vv],[],ff); me.materials.append(s.parts[pi].data.materials[0])
                made.append(me)
        for me in made:
            o=bpy.data.objects.new('studs',me); bpy.context.collection.objects.link(o); s.parts.append(o)
    def finish(s,out,tex=1024,samples=24,light=.55):
        if FAST: tex,samples=512,6
        bpy.ops.object.select_all(action='DESELECT')
        for o in s.parts: o.select_set(True)
        bpy.context.view_layer.objects.active=s.parts[0]; bpy.ops.object.join(); o=bpy.context.object
        lo=min(v.co.z for v in o.data.vertices); o.data.transform(Matrix.Translation((0,0,-lo)))
        o.name=o.data.name=s.name
        bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.quads_convert_to_tris()
        bpy.ops.uv.smart_project(angle_limit=math.radians(70),island_margin=.0015); bpy.ops.object.mode_set(mode='OBJECT')
        sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=samples
        w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1); w.node_tree.nodes['Background'].inputs[1].default_value=1
        sun=bpy.data.lights.new('s','SUN'); sun.energy=.9; sun.angle=.8; so=bpy.data.objects.new('s',sun); so.rotation_euler=(math.radians(28),math.radians(12),0); sc.collection.objects.link(so)
        def bake(kind,flt):
            im=bpy.data.images.new(kind,tex,tex)
            for m in o.data.materials:
                n=m.node_tree.nodes.new('ShaderNodeTexImage'); n.image=im; m.node_tree.nodes.active=n
            bpy.ops.object.bake(type='DIFFUSE',pass_filter=flt,margin=4)
            a=np.empty(tex*tex*4,np.float32); im.pixels.foreach_get(a); return a.reshape(-1,4)
        full=bake('full',{'COLOR','DIRECT','INDIRECT'}); flat=bake('flat',{'COLOR'})
        a=flat.copy(); a[:,:3]=np.clip(flat[:,:3]*(1-light)+full[:,:3]*light*1.0,0,1); a[:,3]=1
        bpy.data.objects.remove(so)
        im=bpy.data.images.new(s.name+'_tex',tex,tex); im.pixels.foreach_set(a.ravel()); im.update()
        os.makedirs(out,exist_ok=True); im.filepath_raw=f'{out}/{s.name}.png'; im.file_format='PNG'; im.save(); im.pack()
        m=bpy.data.materials.new(s.name); m.use_nodes=True; t=m.node_tree.nodes.new('ShaderNodeTexImage'); t.image=im
        p=m.node_tree.nodes['Principled BSDF']; m.node_tree.links.new(t.outputs[0],p.inputs['Base Color']); p.inputs['Roughness'].default_value=.45
        for f in o.data.polygons: f.material_index=0
        o.data.materials.clear(); o.data.materials.append(m)
        bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
        bpy.ops.export_scene.gltf(filepath=f'{out}/{s.name}.glb',export_format='GLB',use_selection=True)
        s.obj=o; d=o.dimensions
        print(f'MODEL {s.name} tris={len(o.data.polygons)} studs={s.nstud} size={d.x:.2f}x{d.y:.2f}x{d.z:.2f}')
        return o
    def shots(s,path,views=((-28,14),(0,6),(150,14)),res=560,samples=40):
        if FAST: res,samples=300,8
        sc=bpy.context.scene; o=s.obj; H=max(o.dimensions); c=Vector((0,0,o.dimensions.z/2))
        sc.view_settings.view_transform='Standard'
        w=sc.world.node_tree.nodes['Background']; w.inputs[0].default_value=(.62,.8,1,1); w.inputs[1].default_value=.75
        sun=bpy.data.lights.new('k','SUN'); sun.energy=2.6; sun.angle=.15; so=bpy.data.objects.new('k',sun); so.rotation_euler=(math.radians(48),math.radians(-18),math.radians(-28)); sc.collection.objects.link(so)
        g=bpy.data.meshes.new('g'); g.from_pydata([(-90,-90,-.01),(90,-90,-.01),(90,90,-.01),(-90,90,-.01)],[],[(0,1,2,3)]); g.materials.append(s.mat('#7cc86a')); go=bpy.data.objects.new('g',g); sc.collection.objects.link(go)
        cam=bpy.data.cameras.new('c'); cam.lens=60; co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co
        sc.render.resolution_x=sc.render.resolution_y=res; sc.cycles.samples=samples; sc.cycles.use_denoising=True
        fs=[]
        for i,(yaw,pit) in enumerate(views):
            y,p=math.radians(yaw),math.radians(pit); d=Vector((math.sin(y)*math.cos(p),-math.cos(y)*math.cos(p),math.sin(p)))
            co.location=c+d*H*2.35; co.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler()
            f=f'/tmp/_shot{os.getpid()}_{i}.png'; sc.render.filepath=f; bpy.ops.render.render(write_still=True); fs.append(f)
        from PIL import Image
        im=[Image.open(f).convert('RGB') for f in fs]; W=Image.new('RGB',(res*len(im),res)); [W.paste(x,(i*res,0)) for i,x in enumerate(im)]; W.save(path)
