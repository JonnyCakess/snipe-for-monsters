"""Shared parametric parts for guns.py and dummies.py, on top of legokit.Kit. Z up, front = -Y.
Guns are drawn in stud units (pitch 1): grip at y=0 with its bottom on z=0, barrel axis at z=4; done() scales to the in-game size."""
import sys,os,math,json,subprocess
D=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,D)
import legokit
from legokit import Kit,FAST
from mathutils import Vector,Matrix
ROOT=D.rsplit('/tools/',1)[0]
INK,BONE,STEEL,DARK,WOOD='#0b0a10','#efe6c4','#8d97a8','#2a2d38','#7a4a2a'
rd=math.radians
def lerp(a,b,t): return tuple(p+(q-p)*t for p,q in zip(a,b))
def bez(p,n):
    P=[Vector(q) for q in p]; out=[]
    for i in range(n+1):
        t=i/n; Q=P
        while len(Q)>1: Q=[a.lerp(b,t) for a,b in zip(Q,Q[1:])]
        out.append(Q[0])
    return out
# ---- flat outlines
def star(n,R,r,ph=90): return [((R if i%2==0 else r)*math.cos(rd(ph+180*i/n)),(R if i%2==0 else r)*math.sin(rd(ph+180*i/n))) for i in range(2*n)]
def disc(R,n=16): return [(R*math.cos(2*math.pi*(i+.5)/n),R*math.sin(2*math.pi*(i+.5)/n)) for i in range(n)]
def crescent(R,r,off,a0,a1,n=12):    # opening towards angle 0 (+a); inner circle shifted by off
    o=[(R*math.cos(rd(a0+(a1-a0)*i/n)),R*math.sin(rd(a0+(a1-a0)*i/n))) for i in range(n+1)]
    i0=math.atan2(o[0][1],o[0][0]-off); i1=math.atan2(o[-1][1],o[-1][0]-off)%(2*math.pi)
    return o+[(off+r*math.cos(i1+(i0-i1)*i/n),r*math.sin(i1+(i0-i1)*i/n)) for i in range(1,n)]
BOLT=[(-.25,1),(.45,1),(.12,.25),(.5,.25),(-.35,-1),(-.08,-.1),(-.5,-.1)]
def sc(o,a,b=None,dx=0,dz=0): b=a if b is None else b; return [(x*a+dx,z*b+dz) for x,z in o]
def flip(o): return [(-x,z) for x,z in o][::-1]

class G(Kit):
    def cone(s,a,b,r,col=BONE,mid=None,seg=6,**kw):
        pts=[a]+([mid] if mid else [])+[b]; kw.setdefault('studs',False)
        s.tube(pts,[r]+([r*.66] if mid else [])+[r*.05],col,seg=seg,**kw)
    def horn(s,pts,r,col=BONE,n=5,seg=7,pw=.8,**kw):       # curved, tapering to a point
        kw.setdefault('studs',False); s.tube(bez(pts,n),[max(r*(1-i/n)**pw,r*.05) for i in range(n+1)],col,seg=seg,**kw)
    def limb(s,pts,r0,r1,col,n=4,seg=10,**kw): s.tube(bez(pts,n),[r0+(r1-r0)*i/n for i in range(n+1)],col,seg=seg,**kw)
    def line(s,pts,r,col,seg=4,**kw):                      # crack / wire
        kw.setdefault('studs',False); s.tube(pts,[r*.4]+[r]*(len(pts)-2)+[r*.4],col,seg=seg,**kw)
    def side(s,o,w,col,x=0,y=0,z=0,tilt=0,yaw=0,bevel=.16,**kw): return s.slab(o,w,col,bevel=bevel,at=(x,y,z),rot=(tilt,0,90+yaw),**kw)   # outline (y,z), thick in x
    def lathe(s,prof,col,at=(0,0,0),axis='y',seg=14,rot=(0,0,0),**kw):   # prof: (pos along axis, radius), closed at both ends
        V=[];n=len(prof)
        for t,r in prof:
            for j in range(seg):
                a=2*math.pi*(j+.5)/seg; c,q=r*math.cos(a),r*math.sin(a); V.append({'y':(c,t,q),'z':(c,q,t),'x':(t,c,q)}[axis])
        F=[((i-1)*seg+j,(i-1)*seg+(j+1)%seg,i*seg+(j+1)%seg,i*seg+j) for i in range(1,n) for j in range(seg)]
        F+=[tuple(range(seg)),tuple((n-1)*seg+j for j in range(seg))]
        return s.mesh(V,F,col,at=at,rot=rot,**kw)
    def bore(s,y0,y1,R,r,col,z=4,x=0,depth=1.2,inner=INK,seg=14,back=None,**kw):   # hollow pipe, muzzle at y1 (front)
        s.lathe([(y0,back or R),(y1+.12,R),(y1,R-.12),(y1,r),(y1+depth,r*.9)],col,at=(x,0,z),seg=seg,**kw)
        s.lathe([(y1+depth+.1,r*.89),(y1+depth*.6,r*.86)],inner,at=(x,0,z),seg=seg,studs=False,smooth=False,mirror=kw.get('mirror',False))
    def ring(s,at,R,r,col,axis='y',seg=16,ms=5,rot=(0,0,0),sq=1,**kw):   # torus
        V=[];kw.setdefault('studs',False)
        for i in range(seg):
            a=2*math.pi*i/seg
            for j in range(ms):
                b=2*math.pi*j/ms; w=R+r*math.cos(b); c,q,t=w*math.cos(a),w*math.sin(a),r*sq*math.sin(b); V.append({'y':(c,t,q),'z':(c,q,t),'x':(t,c,q)}[axis])
        F=[(i*ms+j,((i+1)%seg)*ms+j,((i+1)%seg)*ms+(j+1)%ms,i*ms+(j+1)%ms) for i in range(seg) for j in range(ms)]
        return s.mesh(V,F,col,at=at,rot=rot,**kw)
    def ball(s,at,r,col,nu=10,nv=6,sq=(1,1,1),**kw):
        kw.setdefault('studs',False); s.blob((2*r*sq[0],2*r*sq[1],2*r*sq[2]),col,e=1,nu=nu,nv=nv,at=at,**kw)
    def crystal(s,a,b,r,col,seg=5,sh=.68,**kw):
        kw.setdefault('studs',False); s.tube([a,lerp(a,b,sh),b],[r*.78,r,r*.06],col,seg=seg,smooth=False,**kw)
    def eye(s,at,w,h,col,yaw=0,tilt=-20,socket=True,slit=True,mirror=False,ink=INK):
        f=(math.sin(rd(yaw)),-math.cos(rd(yaw))); p=lambda d:(at[0]+f[0]*d*w,at[1]+f[1]*d*w,at[2]); r=(0,tilt,yaw)
        if socket: s.blob((w*1.42,w*.36,h*1.75),ink,e=.9,nu=12,nv=6,at=at,rot=r,studs=False,mirror=mirror)
        s.blob((w,w*.26,h),col,e=1,nu=10,nv=6,at=p(.12),rot=r,studs=False,mirror=mirror)
        if slit: s.blob((w*.16,w*.14,h*.92),INK,e=1,nu=6,nv=4,at=p(.21),rot=(0,tilt/2,yaw),studs=False,mirror=mirror)
    def xeye(s,at,w,col,yaw=0,t=.13,back=None,mirror=False):
        f=(math.sin(rd(yaw)),-math.cos(rd(yaw)))
        if back: s.ball(at,w*.72,back,nu=12,nv=6,sq=(1,.3,1) if yaw==0 else (1,.3,1),rot=(0,0,yaw),mirror=mirror); at=(at[0]+f[0]*w*.17,at[1]+f[1]*w*.17,at[2])
        for a,d in ((45,.05),(-45,.09)): s.box((w*1.3,t*1.5,w*.27),col,bevel=0,at=(at[0]+f[0]*d,at[1]+f[1]*d,at[2]),rot=(0,a,yaw),studs=False,mirror=mirror)
    def teeth(s,a,b,n,l,r,col=BONE,up=-1,lean=(0,0),jag=(1,.62,.85,.55),seg=5,mirror=False):   # a row of fangs from a to b; up=-1 hangs down
        for i in range(n):
            p=lerp(a,b,(i+.5)/n) if n>1 else lerp(a,b,.5); q=l*jag[i%len(jag)]
            s.cone(p,(p[0]+lean[0],p[1]+lean[1],p[2]+up*q),r,col,seg=seg,mirror=mirror)
    def scope(s,y0,y1,z,r,col,lens,rim=DARK,mounts=True,seg=12):  # y0 = front
        s.lathe([(y0,r*1.4),(y0+r*1.1,r*1.4),(y0+r*1.7,r),(y1-r*.9,r),(y1-r*.6,r*1.2),(y1,r*1.2)],col,at=(0,0,z),seg=seg,studs=False)
        s.lathe([(y0+.02,r*1.12),(y0-.12,r*.7)],lens,at=(0,0,z),seg=seg,studs=False); s.lathe([(y1-.02,r*.95),(y1+.08,r*.6)],lens,at=(0,0,z),seg=seg,studs=False)
        if mounts:
            for y in (y0+r*2.1,y1-r*1.5): s.box((r*.9,.5,1.5),rim,bevel=0,at=(0,y,z-r-.35),studs=False)
    def grip(s,col,w=1.3,style=0,guard=DARK):
        o={0:[(-.75,3.1),(.85,3.1),(1.45,.25),(1.2,0),(-.2,0),(-.4,.3)],
           1:[(-.8,3.1),(.9,3.1),(1.0,1.7),(1.7,.5),(1.5,0),(-.1,0),(-.35,.6),(-.2,1.5)],
           2:[(-.8,3.1),(1.0,3.1),(1.05,1.2),(1.9,.35),(1.0,0),(-.2,.1),(-.55,.9),(-.25,1.5),(-.6,2.1)]}[style]
        s.side(o,w,col,only=('+x','-x'))
        if guard:
            s.tube(bez([(0,-.4,1.1),(0,-2.5,.7),(0,-2.7,2.9)],4),[.17]*5,guard,seg=5,studs=False); s.cone((0,-1.2,2.9),(0,-1.05,1.45),.24,guard,seg=4)
    def done(s,kind,idx,muz=4,tex=512,light=.68,samples=20,views=None,flat=.74):
        import bpy,numpy as np
        info=next(r for r in json.load(open(ROOT+'/tools/stud_sizes.json')) if r['kind']==kind and r['id']==idx)
        if kind=='gun':      # stretch barrel / stock a little so that the grip sits where the hand is (ModelKit's pistol grip)
            rf=3+min(max(idx-6,0),10)*.05; want={1:.853,2:.883,3:.6,4:.624,5:.606}.get(idx,((rf-.9)+2.22+(idx-6)*.13)/info['size'])
            Y=[v.co.y for o in s.parts for v in o.data.vertices]; F=.3-min(Y); B=max(Y)-.3; q=max(.72,min(1.15,(F*(1-want)/want-1.4)/(B-1.4))); B=1.4+(B-1.4)*q; p=max(.93,min(1.12,(B*want/(1-want)-1.9)/(F-1.9)))
            for o in s.parts:
                for v in o.data.vertices: y=v.co.y; v.co.y=1.7+(y-1.7)*q if y>1.7 else -1.6+(y+1.6)*p if y<-1.6 else y
        s.studs(flat)
        for o in s.parts:
            if len(o.data.polygons) and o.data.polygons[0].use_smooth: o.data.set_sharp_from_angle(angle=rd(48))
        A=np.array([v.co for o in s.parts for v in o.data.vertices]); lo,hi=A.min(0),A.max(0); d=hi-lo
        if kind=='gun': f=info['size']/d[1]; note=f'fix z={(want-(.3-lo[1])/d[1])*info["size"]:.2f} muzzleY={((muz-lo[2])/d[2]-.6)*d[2]*f:.2f} lowest {lo[2]:.2f}'
        else: f=min(info['size']/d[2],info['foot']/max(d[0],d[1])); note=f'height {d[2]*f:.2f}/{info["size"]} foot {max(d[0],d[1])*f:.2f}/{info["foot"]}'
        M=Matrix.Scale(f,4)@Matrix.Translation((-(lo[0]+hi[0])/2,-(lo[1]+hi[1])/2,-lo[2]))
        for o in s.parts: o.data.transform(M)
        name=info['name'].replace(' ','_'); assert name==s.name,(name,s.name)
        s.finish(f'{ROOT}/models/{kind}s' if kind=='gun' else f'{ROOT}/models/dummies',tex=tex,samples=samples,light=light)
        print(f'NOTE {s.name} pitch={s.pitch*f:.2f} {note}')
        out=os.environ.get('SHOTS','/tmp/gear'); os.makedirs(out,exist_ok=True)
        s.look(f'{out}/{s.name}.png',views or (((90,4),(38,18)) if kind=='gun' else ((-30,9),(0,4),(150,12))),(480,330) if kind=='gun' else (400,480))
    def look(s,path,views,res):    # like Kit.shots, but the camera is fitted tightly to the model
        import bpy
        from PIL import Image
        sc=bpy.context.scene; o=s.obj; sc.view_settings.view_transform='Standard'
        w=sc.world.node_tree.nodes['Background']; w.inputs[0].default_value=(.62,.8,1,1); w.inputs[1].default_value=.75
        sun=bpy.data.lights.new('k','SUN'); sun.energy=2.6; sun.angle=.15; so=bpy.data.objects.new('k',sun); so.rotation_euler=(rd(48),rd(-18),rd(28 if views[0][0]>0 else -28)); sc.collection.objects.link(so)
        g=bpy.data.meshes.new('g'); g.from_pydata([(-90,-90,-.01),(90,-90,-.01),(90,90,-.01),(-90,90,-.01)],[],[(0,1,2,3)]); g.materials.append(s.mat('#7cc86a')); sc.collection.objects.link(bpy.data.objects.new('g',g))
        cam=bpy.data.cameras.new('c'); cam.lens=70; co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co
        sc.render.resolution_x,sc.render.resolution_y=res; sc.cycles.samples=6 if FAST else 24; sc.cycles.use_denoising=True
        dg=bpy.context.evaluated_depsgraph_get(); W=Image.new('RGB',(res[0]*len(views),res[1])); pts=[c for v in o.data.vertices for c in v.co]
        for i,(yaw,pit) in enumerate(views):
            y,p=rd(yaw),rd(pit); d=Vector((math.sin(y)*math.cos(p),-math.cos(y)*math.cos(p),math.sin(p))); co.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler(); bpy.context.view_layer.update()
            loc,_=co.camera_fit_coords(bpy.context.evaluated_depsgraph_get(),pts); co.location=loc+d*.05*max(o.dimensions)*2
            f=f'/tmp/_gear{os.getpid()}.png'; sc.render.filepath=f; bpy.ops.render.render(write_still=True); W.paste(Image.open(f).convert('RGB'),(i*res[0],0)); os.remove(f)
        W.save(path)

def main(items,script):
    """items: {name: function}. No argument = all, else names / numbers / a-b ranges. Every model runs in its own process."""
    names=list(items); want=[]
    if len(sys.argv)>2 and sys.argv[1]=='--one': items[sys.argv[2]](); sys.stdout.flush(); os._exit(0)
    for a in sys.argv[1:]:
        if a.replace('-','').isdigit(): p=a.split('-'); want+=names[int(p[0])-1:int(p[-1])]
        else: want+=[n for n in names if n.lower().startswith(a.lower())]
    for n in (want or names):
        r=subprocess.run([sys.executable,script,'--one',n],capture_output=True,text=True)
        for l in (r.stdout+r.stderr).splitlines():
            if l.startswith(('MODEL','NOTE')): print(l,flush=True)
        if r.returncode or 'MODEL' not in r.stdout: print('FAILED',n,r.stderr[-1500:],flush=True)

def sheet(names,out,cols,cell,labels,src=None,crop=None):
    from PIL import Image,ImageDraw,ImageFont
    src=src or os.environ.get('SHOTS','/tmp/gear'); im=[Image.open(f'{src}/{n}.png') for n in names]
    if crop: im=[crop(i) for i in im]
    w=cell; h=int(w*im[0].height/im[0].width); rows=-(-len(im)//cols); W=Image.new('RGB',(cols*w,rows*(h+26)),'#15161c'); d=ImageDraw.Draw(W); F=ImageFont.load_default(17)
    for i,(p,l) in enumerate(zip(im,labels)): x,y=i%cols*w,i//cols*(h+26); W.paste(p.resize((w,h),Image.LANCZOS),(x,y+26)); d.text((x+8,y+3),l,fill='white',font=F)
    os.makedirs(os.path.dirname(out),exist_ok=True); W.save(out)
