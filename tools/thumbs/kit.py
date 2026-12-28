"""THUMB KIT for "Shoot A Monster" - Roblox GFX style pictures: Blender (Cycles CPU) renders LAYERS, numpy/cv2 paints backdrop, glow, grade, text.
World: Z up, 1 unit = 1 stud, everything FACES -Y (camera stands at -Y). Avatar is 5.2 high, feet z=0, its RIGHT hand is at -X (left in the picture).
  import sys; sys.path.insert(0,'/tmp/thumb'); from kit import *
  scene(FINAL=False)                                   # False: 480x270 16 samples, True: 1920x1080 (or scene(size=(512,512)))
  camera((0,-14,4),(0,0,3.5),lens=40,focus=(0,0,4),fstop=.6)   # fstop smaller = more blur, None = all sharp (1 unit is treated as 1 m: use .1-1)
  a=avatar('noob',at=(0,0,0),yaw=20,face='shock',look=(.3,0),pose=dict(rarm=(-.6,-.3,1),larm=(.6,-.3,1),rleg=(0,.5,-1),head=(pitch,yaw,roll),lean=(pitch,roll)))
     styles noob | sniper | king | rookie; faces evil | shock | scared | happy | angry | cocky; arm/leg = DIRECTION it points to (local, -y = forward); extra=['crown','cape','goggles','chain']; hair='#hex'|None
     a.objs = object list, a.hand('R') = world point of the hand, a.move(...) not needed
  m=monster('S102',at=(4,10,0),yaw=-15,height=12,pose={'Jaw':(25,0,0),'Head':(-10,0,0),'Arm0A':(0,0,40)},glow=.6)   # degrees about x (+ = nose/jaw down), y, z(up); bones: print(bones('S102'))
  g=gun('Solar_Lance',a.hand('R'),aim=(x,y,z) direction, scale=.45)      # its handle sits at the point; g.muzzle = world point
  prop('Z13_LavaVent',at,yaw,height)  cash_pile(at,rx,ry,h,n)  cash(at,rot)  coin(at,rot)  egg(at,r,c1,c2)  water_pistol(p,aim,scale)  crown(at,r)  box/lathe/mat for more
  key(loc,target,color,power,size)  (area light; rims = strong coloured ones behind)   glow_light(at,color,power)   sky((r,g,b),strength) ambient   ground(color,z,studs=True)
  L=render(a.objs+[g.obj])   -> premultiplied linear RGBA float layer of ONLY these objects (all others still give shadow/light). render(objs,ghost=False) removes the others.
  img=backdrop(top,mid,low[,centre,rays,ray_color]); img=over(img,L); img=over(img,rim(L,'#fff',3)); beam(img,p2,p1,'#ff0',w); flare(img,p,color,r); sparks(...); smoke(...)
  p=project((x,y,z)) -> pixel.   out=finish(img,...) -> uint8;  out=text(out,'DAY 1',(x,y centre in 1920 px),size=190,fill=('#fff','#ffe14a'),tilt=-4);  save(out,path);  phone_test([paths],'/tmp/thumb/t/phone.jpg')
All pixel sizes are given for a 1920 wide picture and scale by themselves."""
import sys,os,math,random,io
sys.path[:0]=['/home/claude/sfm/tools/titan']
import numpy as np, cv2, bpy
from mathutils import Vector as V, Matrix as M, Euler, Quaternion as Q
from PIL import Image,ImageDraw,ImageFont,ImageFilter
R='/home/claude/sfm'; FONT=R+'/research/renderer/gui/FredokaOne-Regular.ttf'; TMP='/tmp/thumb/t'; os.makedirs(TMP,exist_ok=True)
rad=math.radians; S=dict(w=480,h=270,n=16)
def hexs(c):
    if isinstance(c,str): c=c.lstrip('#'); c=''.join(x*2 for x in c) if len(c)==3 else c; return tuple(int(c[i:i+2],16)/255 for i in(0,2,4))
    return tuple(c)[:3]
def lin(c): return tuple(x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in hexs(c))
# ---------- scene
def scene(FINAL=False,size=None,samples=None):
    bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene; w,h=size or ((1920,1080) if FINAL else (480,270)); S.update(w=w,h=h,n=samples or (56 if FINAL else 16)); _mats.clear()
    s.render.engine='CYCLES'; c=s.cycles; c.device='CPU'; c.samples=S['n']; c.use_denoising=True; c.denoiser='OPENIMAGEDENOISE'; c.use_adaptive_sampling=True; c.adaptive_threshold=.03; c.max_bounces=4; c.diffuse_bounces=2; c.glossy_bounces=2; c.transmission_bounces=2; c.caustics_reflective=c.caustics_refractive=False; c.sample_clamp_indirect=4
    s.render.resolution_x,s.render.resolution_y=w,h; s.render.film_transparent=True; s.render.threads_mode='FIXED'; s.render.threads=2; s.view_settings.view_transform='Raw'
    f=s.render.image_settings; f.file_format='OPEN_EXR'; f.color_mode='RGBA'; f.color_depth='16'
    W=bpy.data.worlds.new('w'); s.world=W; W.use_nodes=True; sky((.5,.6,.9),.35); return s
def sky(c,k): b=[n for n in bpy.context.scene.world.node_tree.nodes if n.type=='BACKGROUND'][0]; b.inputs[0].default_value=(*lin(c),1); b.inputs[1].default_value=k
def link(o): bpy.context.scene.collection.objects.link(o); return o
def camera(at,to,lens=40,focus=None,fstop=None,roll=0,centre_px=None):
    d=bpy.data.cameras.new('c'); o=link(bpy.data.objects.new('c',d)); d.lens=lens; o.location=at; q=(V(to)-V(at)).to_track_quat('-Z','Y'); o.rotation_euler=(q.to_matrix()@M.Rotation(rad(roll),3,'Z')).to_euler(); bpy.context.scene.camera=o; d.clip_end=2000
    if centre_px is not None: d.shift_x=(960-centre_px)/1920     # what the camera aims at lands at this x in the picture
    if fstop: d.dof.use_dof=True; d.dof.focus_distance=(V(focus or to)-V(at)).length; d.dof.aperture_fstop=fstop
    bpy.context.view_layer.update(); return o
def project(p):
    from bpy_extras.object_utils import world_to_camera_view as f
    s=bpy.context.scene; bpy.context.view_layer.update(); a=f(s,s.camera,V(p)); return (a.x*1920,(1-a.y)*1920*S['h']/S['w'])
def key(at,to,color='#fff',power=1500,size=3,spread=None):
    d=bpy.data.lights.new('k','AREA'); d.energy=power; d.size=size; d.color=lin(color); o=link(bpy.data.objects.new('k',d)); o.location=at; o.rotation_euler=(V(to)-V(at)).to_track_quat('-Z','Y').to_euler(); o.visible_camera=False; return o
def glow_light(at,color,power,r=.3): d=bpy.data.lights.new('p','POINT'); d.energy=power; d.color=lin(color); d.shadow_soft_size=r; o=link(bpy.data.objects.new('p',d)); o.location=at; o.visible_camera=False; return o
_mats={}
def mat(c,rough=.38,coat=.35,metal=0,emit=0,ecol=None):
    k=(str(c),rough,coat,metal,emit,str(ecol))
    if k in _mats: return _mats[k]
    m=bpy.data.materials.new('m'); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF'].inputs; b['Base Color'].default_value=(*lin(c),1); b['Roughness'].default_value=rough; b['Coat Weight'].default_value=coat; b['Coat Roughness'].default_value=.15; b['Metallic'].default_value=metal
    if emit: b['Emission Color'].default_value=(*lin(ecol or c),1); b['Emission Strength'].default_value=emit
    _mats[k]=m; return m
def mesh(v,f,m=None,mx=None,smooth=None,parent=None):
    d=bpy.data.meshes.new('x'); d.from_pydata([tuple(p) for p in v],[],[tuple(int(i) for i in q) for q in f]); d.update(); o=link(bpy.data.objects.new('x',d))
    if m: d.materials.append(m if not isinstance(m,str) else mat(m))
    if smooth is not None: d.shade_smooth(); d.set_sharp_from_angle(angle=rad(smooth))
    if mx is not None: o.matrix_world=mx
    if parent: o.parent=parent
    return o
def box(size,at=(0,0,0),m='#fff',bevel=.07,mx=None,parent=None,rot=(0,0,0),seg=3,taper=1):
    x,y,z=[s/2 for s in size]; v=[(a*x*(taper if c<0 else 1),b*y*(taper if c<0 else 1),c*z) for a in(-1,1) for b in(-1,1) for c in(-1,1)]; f=[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]
    o=mesh(v,f,m,parent=parent); o.matrix_basis=(mx or M())@M.Translation(at)@Euler([rad(r) for r in rot]).to_matrix().to_4x4()
    if bevel: b=o.modifiers.new('b','BEVEL'); b.width=min(bevel,min(size)*.45); b.segments=seg
    o.data.shade_smooth(); o.data.set_sharp_from_angle(angle=rad(91 if bevel else 30)); 
    if bevel: w=o.modifiers.new('n','WEIGHTED_NORMAL'); w.keep_sharp=False
    return o
def lathe(prof,at=(0,0,0),m='#fff',seg=48,mx=None,parent=None,rot=(0,0,0),smooth=50):
    """prof = [(radius,z),...] bottom to top"""
    v=[(r*math.sin(2*math.pi*k/seg),-r*math.cos(2*math.pi*k/seg),z) for r,z in prof for k in range(seg)]; n=len(prof); f=[(i*seg+k,i*seg+(k+1)%seg,(i+1)*seg+(k+1)%seg,(i+1)*seg+k) for i in range(n-1) for k in range(seg)]
    if prof[0][0]>1e-4: f.append(tuple(range(seg))[::-1])
    if prof[-1][0]>1e-4: f.append(tuple((n-1)*seg+k for k in range(seg)))
    o=mesh(v,f,m,smooth=smooth,parent=parent); o.matrix_basis=(mx or M())@M.Translation(at)@Euler([rad(r) for r in rot]).to_matrix().to_4x4(); return o
def tube(pts,r,m,seg=10,parent=None):
    c=bpy.data.curves.new('t','CURVE'); c.dimensions='3D'; c.bevel_depth=r; c.bevel_resolution=3; s=c.splines.new('POLY'); s.points.add(len(pts)-1)
    for p,q in zip(s.points,pts): p.co=(*q,1)
    s.use_smooth=True; c.materials.append(m if not isinstance(m,str) else mat(m)); o=link(bpy.data.objects.new('t',c)); o.parent=parent; return o
# ---------- faces (crisp 2D art, x right, y up, -1..1)
def face_png(kind,look=(0,0),brow='#2a1710'):
    N=2048; im=Image.new('RGBA',(N,N),(0,0,0,0)); d=ImageDraw.Draw(im); X=lambda p:(N/2+p[0]*N/2,N/2-p[1]*N/2); K=(18,10,14,255)
    def poly(p,c): d.polygon([X(q) for q in p],fill=c)
    def smoothp(p,n=14):   # closed catmull-rom
        o=[]; L=len(p)
        for i in range(L):
            a,b,c,e=[np.array(p[(i+j)%L],float) for j in(-1,0,1,2)]
            for t in np.linspace(0,1,n,endpoint=False): o.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-e)*t*t+(3*b-a-3*c+e)*t**3))
        return o
    def ell(c,rx,ry,col,rot=0):
        t=np.linspace(0,2*np.pi,90); cr,sr=math.cos(rad(rot)),math.sin(rad(rot)); poly([(c[0]+rx*np.cos(a)*cr-ry*np.sin(a)*sr,c[1]+rx*np.cos(a)*sr+ry*np.sin(a)*cr) for a in t],col)
    def masked(shape,fn):    # draw fn only inside shape
        nonlocal im,d
        ms=Image.new('L',(N,N),0); ImageDraw.Draw(ms).polygon([X(q) for q in shape],fill=255); lay=Image.new('RGBA',(N,N),(0,0,0,0)); o,od=im,d; im,d=lay,ImageDraw.Draw(lay); fn(); lay=im; im,d=o,od; im.paste(lay,(0,0),Image.composite(lay.getchannel('A'),Image.new('L',(N,N),0),ms))
    def grow(p,k): p=np.array(p); c=p.mean(0); q=p-c; n=np.linalg.norm(q,axis=1,keepdims=True); return [tuple(x) for x in c+q*(1+k/n)]
    W_=(255,255,255,255); lx,ly=look
    def eye(cx,cy,rx,ry,iris,pr,lid=None,rot=0,small=False):
        t=np.linspace(0,2*np.pi,90,endpoint=False); s=[(cx+rx*np.cos(a),cy+ry*np.sin(a)) for a in t]
        if lid: s=[(x,min(y,cy+lid[0]+lid[1]*(x-cx))) for x,y in s]
        poly(grow(s,.035),K); poly(s,W_)
        def f():
            p=(cx+lx*rx*.55,cy+ly*ry*.55); ell(p,pr*1.0,pr*1.12,K); ell(p,pr*.82,pr*.94,(*[int(255*v) for v in hexs(iris)],255)); ell(p,pr*.5,pr*.58,K); ell((p[0]-pr*.32,p[1]+pr*.4),pr*.3,pr*.33,W_); ell((p[0]+pr*.3,p[1]-pr*.38),pr*.14,pr*.14,(255,255,255,200))
        masked(s,f)
    def browp(cx,cy,l,h,rot,bend=.05):
        t=np.linspace(-1,1,20); up=[(l*x,h*(1-.55*abs(x)**3)+bend*(1-x*x)) for x in t]; lo=[(l*x,-h*(1-.55*abs(x)**3)+bend*(1-x*x)) for x in t[::-1]]; c,s=math.cos(rad(rot)),math.sin(rad(rot)); poly([(cx+x*c-y*s,cy+x*s+y*c) for x,y in up+lo],(*[int(255*v) for v in hexs(brow)],255))
    def mouth(p,teeth='both',tongue=True,gap=0,sharp=False):
        s=smoothp(p); poly(grow(s,.04),K); a=np.array(s); x0,y0=a.min(0); x1,y1=a.max(0); w,h=x1-x0,y1-y0
        def f():
            poly(s,(92,10,26,255))
            if tongue: ell(((x0+x1)/2,y0+h*.02),w*.33,h*.36,(255,92,112,255)); ell(((x0+x1)/2,y0+h*.05),w*.2,h*.24,(255,128,140,255))
            if teeth=='both' or teeth=='top':
                xs=np.linspace(x0-.02,x1+.02,40); top=[max([q[1] for q in s if abs(q[0]-x)<.05] or [y1]) for x in xs]; th=h*(.30 if teeth=='top' else .34); poly([(x,y+.1) for x,y in zip(xs,top)]+[(x,y-th) for x,y in list(zip(xs,top))[::-1]],W_)
            if teeth=='both': 
                xs=np.linspace(x0-.02,x1+.02,40); bot=[min([q[1] for q in s if abs(q[0]-x)<.05] or [y0]) for x in xs]; poly([(x,y-.1) for x,y in zip(xs,bot)]+[(x,y+h*.24) for x,y in list(zip(xs,bot))[::-1]],W_)
            if teeth=='grin':   # clenched, wide, with lines
                poly(s,W_); n=7
                mid=[(x,np.mean([max([q[1] for q in s if abs(q[0]-x)<.05] or [y1]),min([q[1] for q in s if abs(q[0]-x)<.05] or [y0])])) for x in np.linspace(x0,x1,40)]; d.line([X(q) for q in mid],fill=(120,120,140,255),width=int(N*.011))
                for k in range(1,n): x=x0+w*k/n; d.line([X((x,y0-.1)),X((x,y1+.1))],fill=(150,150,170,255),width=int(N*.008))
                
        masked(s,f)
    if kind=='evil':
        eye(-.38,.16,.25,.25,'#ff3b1f',.13,lid=(.10,-.42)); eye(.38,.16,.25,.25,'#ff3b1f',.13,lid=(.10,.42)); browp(-.40,.42,.31,.075,-24); browp(.40,.42,.31,.075,24)
        mouth([(-.66,-.18),(-.3,-.30),(.1,-.32),(.45,-.24),(.74,-.02),(.62,-.40),(.3,-.66),(-.08,-.70),(-.42,-.54)],'grin',False)
    elif kind=='cocky':
        eye(-.36,.16,.23,.27,'#2aa7ff',.14,lid=(.12,-.2)); eye(.36,.16,.23,.27,'#2aa7ff',.14,lid=(.2,.1)); browp(-.38,.42,.29,.07,-12); browp(.38,.58,.29,.07,14)
        mouth([(-.5,-.28),(0,-.30),(.4,-.22),(.68,-.05),(.55,-.45),(.2,-.66),(-.2,-.6)],'top')
    elif kind=='happy':
        eye(-.35,.18,.23,.30,'#7a3cff',.16); eye(.35,.18,.23,.30,'#7a3cff',.16); browp(-.37,.66,.27,.06,10,.08); browp(.37,.66,.27,.06,-10,.08)
        mouth([(-.62,-.16),(-.25,-.25),(.25,-.25),(.62,-.16),(.55,-.50),(.26,-.80),(-.26,-.80),(-.55,-.50)],'top')
    elif kind=='shock':
        eye(-.36,.22,.27,.33,'#3a2417',.10); eye(.36,.22,.27,.33,'#3a2417',.10); browp(-.40,.74,.25,.055,20,.07); browp(.40,.74,.25,.055,-20,.07)
        mouth([(-.24,-.30),(0,-.22),(.24,-.30),(.33,-.58),(.22,-.88),(0,-.95),(-.22,-.88),(-.33,-.58)],'top')
    elif kind=='scared':
        eye(-.36,.18,.26,.30,'#3a2417',.10); eye(.36,.18,.26,.30,'#3a2417',.10); browp(-.40,.60,.25,.055,24); browp(.40,.60,.25,.055,-24)
        mouth([(-.52,-.62),(-.3,-.38),(0,-.33),(.3,-.38),(.52,-.62),(.3,-.70),(0,-.66),(-.3,-.70)],'grin',False)
        poly(smoothp([(.80,.42),(.72,.22),(.80,.12),(.88,.22)]),(120,215,255,255))
    elif kind=='angry':
        eye(-.37,.14,.25,.24,'#ff3b1f',.12,lid=(.08,-.5)); eye(.37,.14,.25,.24,'#ff3b1f',.12,lid=(.08,.5)); browp(-.38,.38,.32,.085,-28); browp(.38,.38,.32,.085,28)
        mouth([(-.5,-.36),(0,-.24),(.5,-.36),(.6,-.66),(.3,-.76),(0,-.72),(-.3,-.76),(-.6,-.66)],'both')
    im=im.resize((1024,1024),Image.LANCZOS); p=f'{TMP}/face_{kind}_{os.getpid()}_{random.randrange(10**6)}.png'
    a=np.array(im).astype(float); im.save(p); return p
def skin_face_mat(skin,png,emit=.45):
    m=mat(skin,rough=.4).copy(); t=m.node_tree; n=t.nodes; b=n['Principled BSDF']; i=n.new('ShaderNodeTexImage'); i.image=bpy.data.images.load(png); i.extension='CLIP'; i.interpolation='Cubic'
    x=n.new('ShaderNodeMix'); x.data_type='RGBA'; x.inputs[6].default_value=(*lin(skin),1); t.links.new(i.outputs[1],x.inputs[0]); t.links.new(i.outputs[0],x.inputs[7]); t.links.new(x.outputs[2],b.inputs['Base Color'])
    y=n.new('ShaderNodeMath'); y.operation='MULTIPLY'; y.inputs[1].default_value=emit; t.links.new(i.outputs[1],y.inputs[0]); t.links.new(i.outputs[0],b.inputs['Emission Color']); t.links.new(y.outputs[0],b.inputs['Emission Strength']); return m
def clump(p0,p1,p2,w,t,m,parent,up=(0,0,1),prof=(.62,.95,1,.86,.6,.12)):
    """one blocky strand of hair along a bezier, w wide, t thick"""
    p0,p1,p2=map(V,(p0,p1,p2)); n=len(prof); v=[]; f=[]
    for i,k in enumerate(prof):
        s=i/(n-1); c=p0*(1-s)**2+p1*2*s*(1-s)+p2*s*s; d=((p1-p0)*(1-s)+(p2-p1)*s).normalized(); u=V(up); a=d.cross(u); a=a.normalized() if a.length>1e-3 else V((1,0,0)); b=a.cross(d).normalized()
        for x,y in((-1,-.35),(-.55,-1),(.55,-1),(1,-.35),(.7,.75),(0,1),(-.7,.75)): v.append(c+a*x*w*k/2+b*y*t*k/2)
    g=7
    for i in range(n-1): f+=[(i*g+k,i*g+(k+1)%g,(i+1)*g+(k+1)%g,(i+1)*g+k) for k in range(g)]
    f+=[tuple(range(g))[::-1],tuple((n-1)*g+k for k in range(g))]; o=mesh(v,f,m,smooth=38,parent=parent); b=o.modifiers.new('b','BEVEL'); b.width=.025; b.segments=2; b.limit_method='ANGLE'; return o
def hair(col,tip,parent,seed=3,R0=.66,H=1.22):
    m,m2=mat(col,.42,.25),mat(tip,.42,.25); o=[]; r=random.Random(seed); top=H/2
    o.append(lathe([(R0*1.06,.12),(R0*1.09,.3),(R0*1.07,top-.08),(R0*.85,top+.09),(R0*.4,top+.15),(0,top+.16)],m=m,parent=parent,at=(0,.10,0)))
    def ring(n,z,a0,a1,rr,ln,drop,w,j=.12):
        for k in range(n):
            a=rad(a0+(a1-a0)*(k+.5)/n+r.uniform(-5,5)); s,c=math.sin(a),-math.cos(a); L=ln*r.uniform(1-j,1+j); q=lambda e,zz,tw=0:(e*math.sin(a+tw),-e*math.cos(a+tw)+.06,zz); tw=r.uniform(-.1,.22)
            o.append(clump(q(rr*.72,z+.05),q(rr+.2,z+.1),q(rr+.1+L*.33,z-drop*r.uniform(.8,1.2),tw),w*r.uniform(.9,1.15),.26,m2 if r.random()<.33 else m,parent,up=(s,c,.6)))
    ring(9,.16,84,276,R0,.5,.55,.44); ring(9,.36,68,292,R0,.5,.42,.46); ring(8,.58,40,320,R0*.8,.6,.2,.46)
    for x,z,l,s in((-.46,.60,.50,-1),(-.22,.68,.40,-1),(.05,.70,.42,1),(.30,.67,.40,1),(.50,.59,.52,1)):   # fringe, swept, stays above the brows
        o.append(clump((x*.7,-.30,z),(x+.05,-R0-.16,z+.10),(x*1.18+s*.10,-R0*math.cos(min(1.2,abs(x)*1.4))-.10,z-l*.72),.36,.2,m2 if x in(-.22,.30) else m,parent,up=(0,-1,.4)))
    for x,y,hh,lx,ly in((-.3,0,.42,-.25,.05),(.02,-.12,.5,.1,-.18),(.3,.05,.44,.3,.05),(0,.3,.42,.05,.3),(-.25,.32,.36,-.25,.3),(.28,.36,.36,.3,.3)): o.append(clump((x,y,top-.05),(x*1.1,y,top+.2),(x+lx,y+ly,top+hh),.42,.32,m2 if hh>.43 else m,parent,up=(lx,ly-.3,.1)))
    return o
class A: pass
STYLE=dict(noob=dict(skin='#ffd21f',torso='#1377e6',sleeve=None,leg='#7cc21c',shoe=None,hair=None),
 rookie=dict(skin='#ffd21f',torso='#1377e6',sleeve=None,leg='#7cc21c',shoe=None,hair=('#6b3413','#8a4a1c')),
 king=dict(skin='#ffd21f',torso='#1377e6',sleeve=None,leg='#7cc21c',shoe=None,hair=None,extra=['crown','cape','chain']),
 sniper=dict(skin='#f6c79b',torso='#e8501c',sleeve='#171a26',leg='#1b2136',shoe='#0c0d14',hair=('#7a3310','#d8701c'),extra=['jacket','goggles']))
def avatar(style='noob',at=(0,0,0),yaw=0,face='shock',look=(0,0),pose=None,head=1.28,scale=1,hair_col=None,extra=None,face_emit=.45,brow=None):
    st=dict(STYLE[style]); ex=list(st.get('extra',[]))+list(extra or []); p=dict(rarm=(0,0,-1),larm=(0,0,-1),rleg=(0,0,-1),lleg=(0,0,-1),head=(0,0,0),lean=(0,0)); p.update(pose or {}); a=A(); n0=set(bpy.data.objects)
    E=lambda n,mx,par=None:(lambda o:(setattr(o,'parent',par),setattr(o,'matrix_basis',mx),o)[2])(link(bpy.data.objects.new(n,None)))
    root=E('root',M.Translation(at)@M.Rotation(rad(yaw),4,'Z')@M.Scale(scale,4)); body=E('body',M.Translation((0,0,2))@M.Rotation(rad(p['lean'][0]),4,'X')@M.Rotation(rad(p['lean'][1]),4,'Y'),root)
    T=mat(st['torso']); sk=mat(st['skin'],.4); box((2,1,2),(0,0,1),T,.09,parent=body)
    def limb(d,piv,par,cols):
        d=V(d).normalized(); r=d.rotation_difference(V((0,0,-1))).inverted() if abs(d.z)<.999 or d.z<0 else Quaternion_flip; L=E('limb',M.Translation(piv)@r.to_matrix().to_4x4(),par)
        for (z0,z1,c,g) in cols: box((1+g,1+g,z0-z1),(0,0,(z0+z1)/2),mat(c,.4),.085,parent=L)
        return L
    Quaternion_flip=Q((1,0,0),math.pi); arm=[(.5,-1.5,st['skin'],-.02)]
    if st['sleeve']: arm=[(.5,-.95,st['sleeve'],.02),(-.9,-1.08,st['torso'],.05),(-1.0,-1.5,st['skin'],-.04)]
    lg=[(0,-2,st['leg'],-.02)] if not st['shoe'] else [(0,-1.55,st['leg'],-.02),(-1.5,-2,st['shoe'],.05)]
    a.RA=limb(p['rarm'],(-1.5,0,1.5),body,arm); a.LA=limb(p['larm'],(1.5,0,1.5),body,arm); limb(p['rleg'],(-.5,0,2),root,lg); limb(p['lleg'],(.5,0,2),root,lg)
    h=p['head']; H=E('head',M.Translation((0,0,2.0+.60*head))@Euler((rad(h[0]),rad(h[2]),rad(h[1]))).to_matrix().to_4x4()@M.Scale(head,4),body); a.head=H
    png=face_png(face,look,brow or (st['hair'][0] if st['hair'] else '#1a1210')); fm=skin_face_mat(st['skin'],png,face_emit); R0,hh,b=.66,.60,.17; pr=[(R0-b,-hh)]+[(R0-b+b*math.sin(t),-hh+b-b*math.cos(t)) for t in np.linspace(.2,math.pi/2,6)]+[(R0,z) for z in np.linspace(-hh+b+.05,hh-b-.05,8)]+[(R0-b+b*math.sin(t),hh-b+b*math.cos(t)) for t in np.linspace(math.pi/2,.2,6)]+[(R0-b,hh)]
    o=lathe(pr,m=fm,seg=96,parent=H,smooth=60); uv=o.data.uv_layers.new(name='u'); co=[v.co for v in o.data.vertices]
    for pl in o.data.polygons:
        for li in pl.loop_indices: c=co[o.data.loops[li].vertex_index]; an=math.atan2(c.x,-c.y); uv.data[li].uv=(.5+an/2.25,.5+(c.z-.03)/1.14) if len(pl.vertices)==4 and abs(an)<1.4 else (-5,-5)
    hc=hair_col or st['hair']
    if hc: hair(hc[0],hc[1],H)
    if 'jacket' in ex:
        J=mat(st['sleeve'],.42)
        for s in(-1,1):
            box((.74,1.14,2.04),(s*.66,0,1.0),J,.08,parent=body); box((.30,.1,1.2),(s*.33,-.60,1.42),mat('#2a3047'),.04,parent=body,rot=(0,s*13,0)); box((.42,.08,.4),(s*.70,-.60,.42),mat('#242a3d'),.03,parent=body); box((.46,.05,.12),(s*.70,-.65,.58),mat(st['torso']),.02,parent=body)
        box((1.5,.5,.42),(0,.36,2.0),J,.12,parent=body); box((2.06,1.06,.26),(0,0,.13),mat('#7a3f16'),.05,parent=body); box((.42,.1,.34),(0,-.56,.13),mat('#ffc62b',.25,metal=.8),.04,parent=body)
    if 'goggles' in ex:
        lathe([(R0*1.16,-.07),(R0*1.18,0),(R0*1.16,.07)],m=mat('#15161f'),parent=H,at=(0,.05,.52),smooth=30)
        for s in(-1,1): lathe([(.25,-.09),(.27,.04),(.21,.09)],m=mat('#ffb020',.25,metal=.6),parent=H,at=(s*.27,-R0-.17,.56),rot=(78,0,s*14),seg=32); lathe([(.2,0),(.15,.06),(0,.08)],m=mat('#30e0ff',.05,1,emit=1.2),parent=H,at=(s*.27,-R0-.255,.575),rot=(78,0,s*14),seg=32)
    if 'crown' in ex: crown((0,.02,hh-.10),R0*1.0,parent=H)
    if 'cape' in ex: cape(body)
    if 'chain' in ex:
        g=mat('#ffb916',.2,.5,metal=.85); tube([(.62*math.cos(t),-.56-.05*math.sin(-t),2.0+.95*math.sin(t)) for t in np.linspace(math.pi,2*math.pi,20)],.075,g,parent=body); lathe([(0,-.08),(.3,-.08),(.34,0),(.3,.08),(0,.08)],m=g,parent=body,at=(0,-.68,.95),rot=(90,0,0),smooth=40); 
    bpy.context.view_layer.update(); a.objs=[o for o in bpy.data.objects if o not in n0 and o.type in('MESH','CURVE')]; a.root=root; a.body=body
    a.hand=lambda s,k=-1.35:(a.RA if s=='R' else a.LA).matrix_world@V((0,0,k)); return a
def crown(at,r,parent=None,mx=None):
    g=mat('#ffb10a',.18,.6,metal=.75,emit=.25,ecol='#ff8a00'); n=40; v=[];f=[]
    for k in range(n):
        a=2*math.pi*k/n; t=(k%8)/8; z=.36+.34*abs(1-2*((t+.5)%1))**.9; s,c=math.sin(a),-math.cos(a)
        for rr,zz in((r*1.05,0),(r*1.18,z),(r*1.10,z),(r*.97,0)): v.append((s*rr,c*rr,zz))
    for k in range(n): j=(k+1)%n; f+=[(4*k+i,4*j+i,4*j+(i+1)%4,4*k+(i+1)%4) for i in range(4)]
    o=mesh(v,f,g,smooth=40,parent=parent); o.matrix_basis=(mx or M())@M.Translation(at); out=[o,lathe([(r*1.04,-.04),(r*1.13,0),(r*1.14,.12),(r*1.05,.15)],m=g,parent=o)]
    for k in range(5):
        a=2*math.pi*(k*8+4)/n; s,c=math.sin(a),-math.cos(a); out.append(lathe([(0,-.11),(.08,-.08),(.11,0),(.08,.08),(0,.11)],m=g,parent=o,at=(s*r*1.15,c*r*1.15,.78),seg=16)); a+=0; out.append(lathe([(0,-.09),(.1,0),(0,.09)],m=mat(['#ff1f3d','#1fb4ff'][k%2],.05,1,emit=.7),parent=o,at=(s*r*1.15,c*r*1.15,.24),seg=8,smooth=5))
    return out
def cape(body,col='#d3122b'):
    nx,nz=24,16; v=[]; f=[]
    for j in range(nz+1):
        for i in range(nx+1): u,t=i/nx*2-1,j/nz; w=1.1+.95*t; v.append((u*w,.58+.75*t+.13*t*math.sin(u*9+t*2),2.02-3.5*t))
    f=[(j*(nx+1)+i,j*(nx+1)+i+1,(j+1)*(nx+1)+i+1,(j+1)*(nx+1)+i) for j in range(nz) for i in range(nx)]; o=mesh(v,f,mat(col,.5,.2),smooth=60,parent=body); s=o.modifiers.new('s','SOLIDIFY'); s.thickness=.08
    for k in range(9): a=-1+2*k/8; lathe([(0,-.24),(.17,-.17),(.24,0),(.17,.17),(0,.24)],m=mat('#fff6ea',.7,0),parent=body,at=(a*1.12,-.42+.75*(1-a*a)**.5 if abs(a)<.99 else -.42,2.02),seg=14)
# ---------- game assets
def gmat(img_path,rough=.36,glow=0):
    m=bpy.data.materials.new('t'); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']; i=t.nodes.new('ShaderNodeTexImage'); i.image=bpy.data.images.load(img_path); t.links.new(i.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=rough; b.inputs['Coat Weight'].default_value=.4; b.inputs['Coat Roughness'].default_value=.18
    if glow: # bright + saturated parts of the texture shine
        s=t.nodes.new('ShaderNodeSeparateColor'); s.mode='HSV'; t.links.new(i.outputs[0],s.inputs[0]); q=t.nodes.new('ShaderNodeMapRange'); q.inputs[1].default_value=.72; q.inputs[2].default_value=1; q.inputs[4].default_value=glow; q2=t.nodes.new('ShaderNodeMath'); q2.operation='MULTIPLY'; t.links.new(s.outputs[2],q.inputs[0]); t.links.new(q.outputs[0],q2.inputs[0]); t.links.new(s.outputs[1],q2.inputs[1]); t.links.new(i.outputs[0],b.inputs['Emission Color']); t.links.new(q2.outputs[0],b.inputs['Emission Strength'])
    return m
_src={}
def _load(sid):
    if sid not in _src:
        import skin; o=skin.source(sid); P=o['P'].astype(float); r=skin.rig(sid,P,o['F']); f=f'{TMP}/{sid}.png'; Image.open(io.BytesIO(o['img'])).convert('RGB').save(f); _src[sid]=(o,P,r,f)
    return _src[sid]
def bones(sid): r=_load(sid)[2]; return {n:(tuple(p.round(2)),r[0][q] if q>=0 else None) for n,p,q in zip(r[0],r[2],r[1])}   # positions: x, y up, z front
def monster(sid,at=(0,0,0),yaw=0,height=None,pose=None,glow=0,tilt=0,jaw_fill=False):
    """pose {bone:(x,y,z) degrees}: x>0 tips the nose down / opens the jaw, y rolls, z turns. tilt = whole body nose down"""
    o,P,(names,par,pos,J,W,*_),tex=_load(sid); pose=dict(pose or {}); X=[]
    C=np.array([[1,0,0],[0,0,1],[0,-1,0.]])             # blender -> gltf
    for i,n in enumerate(names):
        x,y,z=[rad(k) for k in pose.get(n,(0,0,0))]; Rb=np.array(Euler((x,y,z)).to_matrix()); Rg=C@Rb@C.T; T=np.eye(4); T[:3,:3]=Rg; T[:3,3]=pos[i]-Rg@pos[i]; X.append(X[par[i]]@T if par[i]>=0 else T)
    X=np.array(X); G=np.einsum('vk,vkij->vij',W,X[J]); Pn=np.einsum('vij,vj->vi',G[:,:3,:3],P)+G[:,:3,3]; Nn=np.einsum('vij,vj->vi',G[:,:3,:3],o['N']); H=P[:,1].max(); s=(height or H)/H
    Z=lambda q:np.c_[q[:,0],-q[:,2],q[:,1]]; F=o['F'].reshape(-1,3).astype(int); d=bpy.data.meshes.new(sid); d.from_pydata(Z(Pn).tolist(),[],F.tolist()); d.update(); uv=d.uv_layers.new(name='u'); U=o['UV'][F.ravel()]; 
    uv.data.foreach_set('uv',np.c_[U[:,0],1-U[:,1]].ravel()); d.shade_smooth(); d.normals_split_custom_set_from_vertices((lambda n:n/np.linalg.norm(n,axis=1,keepdims=True).clip(1e-9))(Z(Nn)).tolist()); d.materials.append(gmat(tex,glow=glow))
    ob=link(bpy.data.objects.new(sid,d)); ob.matrix_world=M.Translation(at)@M.Rotation(rad(yaw),4,'Z')@M.Rotation(rad(tilt),4,'X')@M.Scale(s,4); a=A(); a.obj=ob; a.objs=[ob]
    if jaw_fill and 'Jaw' in names:   # closes the hole you see through a wide open lower jaw
        q=P[(W*(J==names.index('Jaw'))).sum(1)>.9]; cf=np.polyfit(q[:,2],q[:,1],1); hu=cv2.convexHull((q[:,[0,2]]).astype(np.float32))[:,0]; c=hu.mean(0); hu=c+(hu-c)*.84; lo=.12*np.ptp(q[:,1]); p=[(x,np.polyval(cf,z)-lo,z) for x,z in hu]+[(c[0],np.polyval(cf,c[1])-lo-.1*np.ptp(q[:,1]),c[1])]
        p=np.c_[np.array(p),np.ones(len(p))]@X[names.index('Jaw')].T; n=len(p)-1; g=mesh(Z(p[:,:3]).tolist(),[(i,(i+1)%n,n) for i in range(n)],mat('#4a0712',.3,.6),smooth=80); g.matrix_world=ob.matrix_world; a.objs.append(g)
    bpy.context.view_layer.update()
    def bone(n,off=(0,0,0)): i=names.index(n); q=X[i]@np.array([*(pos[i]+np.array(off)),1]); return ob.matrix_world@V((q[0],-q[2],q[1]))
    a.bone=bone; return a
def _glb(f):
    n=set(bpy.data.objects); 
    import logging; logging.disable(50); bpy.ops.import_scene.gltf(filepath=f); return [o for o in bpy.data.objects if o not in n and o.type=='MESH']
def gun(name,at,aim=(0,-1,0),scale=.45,roll=0,grip=.6):
    o=_glb(f'{R}/models/guns/{name}.glb')[0]; f=-V(aim).normalized(); x=V((0,0,1)).cross(f).normalized()*-1 if abs(f.z)<.99 else V((1,0,0)); x=f.cross(V((0,0,1))).normalized(); z=x.cross(f); m=M((x,f,z)).transposed().to_4x4(); o.rotation_mode='QUATERNION'
    c_=np.array([v.co for v in o.data.vertices]); lw=c_[c_[:,2]<.5]; gy=float(lw[:,1].mean()); fr=c_[c_[:,1]<c_[:,1].min()+.3].mean(0); o.matrix_world=M.Translation(at)@m@M.Rotation(rad(roll),4,'Y')@M.Scale(scale,4)@M.Translation((0,-gy,-grip)); bpy.context.view_layer.update(); a=A(); a.obj=o; a.objs=[o]; a.muzzle=o.matrix_world@V((float(fr[0]),float(fr[1]),float(fr[2]))); a.at=lambda p:o.matrix_world@V(p)
    for m_ in o.data.materials: b=m_.node_tree.nodes.get('Principled BSDF'); b.inputs['Roughness'].default_value=.3; b.inputs['Coat Weight'].default_value=.6
    return a
def recolor(o,c,rough=.18,metal=.9,emit=.15):   # e.g. a golden gun: keeps light/dark of the texture
    for i,m in enumerate(o.data.materials):
        t=m.node_tree; b=t.nodes['Principled BSDF']; l=b.inputs['Base Color'].links[0].from_socket; bw=t.nodes.new('ShaderNodeRGBToBW'); r=t.nodes.new('ShaderNodeValToRGB'); c0=lin(c); r.color_ramp.elements[0].color=(c0[0]*.35,c0[1]*.18,c0[2]*.1,1); r.color_ramp.elements[1].color=(*c0,1); r.color_ramp.elements[1].position=.4; t.links.new(l,bw.inputs[0]); t.links.new(bw.outputs[0],r.inputs[0]); t.links.new(r.outputs[0],b.inputs['Base Color']); b.inputs['Metallic'].default_value=metal; b.inputs['Roughness'].default_value=rough; t.links.new(r.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=emit
def prop(name,at,yaw=0,height=None):
    import glob; o=_glb(glob.glob(f'{R}/models/props/{name}*.glb')[0])[0]; z=[v.co.z for v in o.data.vertices]; s=(height or max(z)-min(z))/(max(z)-min(z)); o.rotation_mode='QUATERNION'; o.matrix_world=M.Translation(at)@M.Rotation(rad(yaw),4,'Z')@M.Scale(s,4)@M.Translation((0,0,-min(z))); return o
def cash(at,rot=(0,0,0),s=1):
    mx=M.Translation(at)@Euler([rad(r) for r in rot]).to_matrix().to_4x4()@M.Scale(s,4); g=mat('#22c94b',.5,.2,emit=.12); o=box((1.25,.62,.34),m=g,bevel=.03,mx=mx,seg=2); r=[o]
    for z in(-.09,0,.09): r.append(box((1.262,.632,.014),(0,0,z),mat('#0e7a2c',.6,0),0,parent=o))
    r+=[box((.3,.645,.365),m=mat('#fff3c4',.5,.1),bevel=.02,parent=o,seg=2)]
    for z in(-.176,.176):
        for x in(-.4,.4): r.append(lathe([(.17,-.004),(.17,.004)],m=mat('#b6ffbe',.5,.1),at=(x,0,z),parent=o,seg=20))
    return r
def cash_pile(at,rx,ry,h,n,seed=1,s=1):
    """mound of bundles, h high in the middle"""
    r=random.Random(seed); o=[]
    for k in range(n): a,q=r.uniform(0,2*math.pi),r.random()**.5; z=h*(1-q*q)*r.uniform(.82,1.0); o+=cash((at[0]+rx*q*math.cos(a),at[1]+ry*q*math.sin(a),at[2]+z),(r.uniform(-28,28),r.uniform(-28,28),r.uniform(0,360)),s)
    return o
def coin(at,rot=(90,0,0),s=1): 
    o=lathe([(0,-.05),(.24,-.05),(.26,-.09),(.36,-.09),(.38,0),(.36,.09),(.26,.09),(.24,.05),(0,.05)],m=mat('#ffbe18',.2,.6,metal=.8,emit=.25,ecol='#ff9a00'),smooth=35,mx=M.Translation(at)@Euler([rad(r) for r in rot]).to_matrix().to_4x4()@M.Scale(s,4)); return [o]
def egg(at,r=.6,c1='#fff4dc',c2='#ff8a3a',rot=(0,0,0)):
    t=np.linspace(0,math.pi,24); o=lathe([(max(0,r*math.sin(a)*(1-.16*math.cos(math.pi-a))),r*1.28*(1-math.cos(a))) for a in t],m=c1,mx=M.Translation(at)@Euler([rad(x) for x in rot]).to_matrix().to_4x4(),smooth=80); g=[o]; rr=random.Random(2)
    for k in range(11): a,b=k*2.4,.55+2.0*((k*.618)%1); q=V((math.sin(b)*math.sin(a),-math.sin(b)*math.cos(a),0))*r*(1-.16*math.cos(math.pi-b))*.985; d=lathe([(0,-.02),(.17*r*2,-.01),(.14*r*2,.03),(0,.045)],m=c2,parent=o,seg=18); z=r*1.28*(1-math.cos(b)); n=V((q.x,q.y,(z-r*1.28)*.6)).normalized(); d.matrix_basis=M.Translation((q.x,q.y,z))@n.to_track_quat('Z','Y').to_matrix().to_4x4()@M.Scale(rr.uniform(.6,1.1),4); g.append(d)
    return g
def water_pistol(at,aim=(0,-1,0),scale=1):
    f=-V(aim).normalized(); x=f.cross(V((0,0,1))).normalized(); z=x.cross(f); mx=M.Translation(at)@M((x,f,z)).transposed().to_4x4()@M.Scale(scale,4); o=link(bpy.data.objects.new('wp',None)); o.matrix_world=mx; g,y=mat('#35d13f',.3,.6),mat('#ff7a14',.3,.6)
    r=[box((.42,1.5,.44),(0,-.45,.62),g,.1,parent=o),box((.34,.42,.95),(0,.08,.1),g,.08,parent=o,rot=(-10,0,0)),box((.26,.35,.26),(0,-1.33,.62),y,.06,parent=o),box((.1,.12,.3),(0,-.32,.28),y,.03,parent=o),lathe([(.12,0),(.3,.08),(.3,.5),(.2,.58),(.0,.6)],m=mat('#6fd6ff',.08,1,emit=.3),at=(0,-.35,.8),parent=o,seg=24),lathe([(.13,0),(.13,.12)],m=y,at=(0,-.35,1.38),parent=o)]
    bpy.context.view_layer.update(); return r
def ground(c='#3a2a3a',z=0,size=400,studs=None,rough=.5,pitch=1.0,area=(-20,20,-12,30)):
    o=[box((size,size,.2),(0,0,z-.1),mat(c,rough,.2),0)]
    if studs is not False:
        x0,x1,y0,y1=area; seg=14; v=[];f=[]; r,h=.3*pitch,.17*pitch
        for i in range(int((x1-x0)/pitch)):
            for j in range(int((y1-y0)/pitch)):
                b=len(v); cx,cy=x0+(i+.5)*pitch,y0+(j+.5)*pitch
                for rr,zz in((r,0),(r,h*.8),(r*.88,h)): v+=[(cx+rr*math.cos(2*math.pi*k/seg),cy+rr*math.sin(2*math.pi*k/seg),z+zz) for k in range(seg)]
                f+=[(b+q*seg+k,b+q*seg+(k+1)%seg,b+(q+1)*seg+(k+1)%seg,b+(q+1)*seg+k) for q in(0,1) for k in range(seg)]+[tuple(b+2*seg+k for k in range(seg))]
        o.append(mesh(v,f,mat(studs if isinstance(studs,str) else c,rough,.2),smooth=30))
    return o
# ---------- layers
def flat(x):
    if not isinstance(x,(list,tuple)): x=[x]
    for o in x:
        if isinstance(o,(list,tuple)): yield from flat(o)
        elif hasattr(o,'objs'): yield from o.objs
        elif o is not None: yield o
def render(objs=None,ghost=True,samples=None):
    s=bpy.context.scene; keep=set(flat(objs)) if objs is not None else None
    for o in bpy.data.objects:
        if o.type in('MESH','CURVE'): v=keep is None or o in keep; o.visible_camera=v; o.hide_render=not(v or ghost)
    s.cycles.samples=samples or S['n']; f=f'{TMP}/r{os.getpid()}.exr'; s.render.filepath=f
    with open(os.devnull,'w') as n:
        k=os.dup(1); os.dup2(n.fileno(),1); 
        try: bpy.ops.render.render(write_still=True)
        finally: os.dup2(k,1); os.close(k)
    i=bpy.data.images.load(f); a=np.empty(S['w']*S['h']*4,np.float32); i.pixels.foreach_get(a); bpy.data.images.remove(i); os.remove(f); return np.nan_to_num(a.reshape(S['h'],S['w'],4)[::-1].copy()).clip(0,60)
def over(bg,fg,k=1): a=fg[...,3:]*k; return np.dstack([bg[...,:3]*(1-a)+fg[...,:3]*k]+([bg[...,3:]*(1-a)+a] if bg.shape[2]==4 else []))
u_=lambda:S['w']/1920
def blur(a,r): r=max(r*u_(),.3); return cv2.GaussianBlur(a,(0,0),r)
def grid(): y,x=np.mgrid[0:S['h'],0:S['w']].astype(np.float32); return x/u_(),y/u_()
def rim(L,color='#fff',w=4,k=1.6,soft=1.2):
    """thin light line round a layer (GFX outline)"""
    a=L[...,3]; r=max(1,int(round(w*u_()))); e=cv2.dilate(a,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*r+1,)*2))-a; e=blur(e,soft).clip(0,1); return np.dstack([e*c*k for c in lin(color)]+[e])
def halo(img,L,color,r=60,k=.8): e=blur(L[...,3],r); return img+np.dstack([e*c*k for c in lin(color)])   # glow BEHIND a layer: call before over()
def noise(seed=1,octs=5,base=3):
    r=np.random.default_rng(seed); o=np.zeros((S['h'],S['w']),np.float32); t=0
    for k in range(octs): n=base*2**k; g=r.random((max(2,int(n*S['h']/S['w'])+2),n+2)).astype(np.float32); o+=cv2.resize(g,(S['w'],S['h']),interpolation=cv2.INTER_CUBIC)*.5**k; t+=.5**k
    return o/t
def backdrop(top,mid,low,centre=(960,500),rays=0,ray_color='#fff',glow=None,glow_r=700,clouds=0,seed=1,n=14):
    x,y=grid(); t=(y/(1920*S['h']/S['w']))[...,None]; a,b,c=[np.array(lin(q),np.float32) for q in(top,mid,low)]; f=lambda e:e*e*(3-2*e); img=np.where(t<.55,a+(b-a)*f((t/.55).clip(0,1)),b+(c-b)*f(((t-.55)/.45).clip(0,1))); dx,dy=x-centre[0],y-centre[1]; d=np.hypot(dx,dy)
    if clouds: q=((noise(seed)-.45)*3).clip(0,1)[...,None]; img=img*(1-clouds*.6*(1-q))+q*clouds*np.array(b)*.9
    if rays: w=(np.sin(np.arctan2(dy,dx)*n)*4).clip(-1,1)*.5+.5; img=img+(w*np.exp(-d/1300)*rays)[...,None]*np.array(lin(ray_color))
    if glow: img=img+np.exp(-(d/glow_r)**2)[...,None]*np.array(lin(glow))*1.6
    return img.astype(np.float32)
def beam(img,p,q,color,w=10,k=6,core='#fff',taper=True,glow=5):
    x,y=grid(); p,q=np.array(p,float),np.array(q,float); d=q-p; n=np.hypot(*d); t=(((x-p[0])*d[0]+(y-p[1])*d[1])/n/n); r=np.hypot(x-p[0]-t.clip(0,1)*d[0],y-p[1]-t.clip(0,1)*d[1]); ww=w*(.12+.88*t.clip(0,1)) if taper else w; c=np.exp(-(r/ww)**2)*k; g=np.exp(-(r/(ww*glow)))*k*.35*(t.clip(0,1) if taper else 1); return img+c[...,None]*(np.array(lin(core))*.7+np.array(lin(color))*.3)+g[...,None]*np.array(lin(color))
def flare(img,p,color,r=60,k=4,star=0):
    x,y=grid(); dx,dy=x-p[0],y-p[1]; d=np.hypot(dx,dy); g=np.exp(-(d/r)**2)*k+np.exp(-d/(r*2.2))*k*.35
    if star: g=g+k*star*(np.exp(-np.abs(dy)/(r*.09)-np.abs(dx)/(r*3))+np.exp(-np.abs(dx)/(r*.09)-np.abs(dy)/(r*3)))
    return img+g[...,None]*np.array(lin(color))+(np.exp(-(d/(r*.55))**2)*k)[...,None]
def sparks(img,p,color,n=60,spread=900,size=5,seed=1,k=5,streak=0,box_=None):
    r=random.Random(seed); l=np.zeros(img.shape[:2],np.float32); u=u_()
    for _ in range(n):
        if box_: x,y=r.uniform(box_[0],box_[2]),r.uniform(box_[1],box_[3])
        else: a,d=r.uniform(0,6.283),spread*r.random()**1.4; x,y=p[0]+d*math.cos(a),p[1]+d*math.sin(a)*.7
        s=size*r.uniform(.3,1.2); A_=math.atan2(y-p[1],x-p[0]); e=streak*r.uniform(.3,1); t=8; cv2.line(l,(int(x*u*256/1),int(y*u*256)),(int((x+e*math.cos(A_))*u*256),int((y+e*math.sin(A_))*u*256)),r.uniform(.5,1),max(1,int(s*u*1.6)),cv2.LINE_AA,8)
    l=l+blur(l,size*1.6)*1.2; return img+l[...,None]*k*np.array(lin(color))
def smoke(img,color,k=.7,y0=700,seed=3,x0=None,x1=None,base=4):
    x,y=grid(); m=((y-y0)/350).clip(0,1)*((noise(seed,5,base)-.3)*2.2).clip(0,1)
    if x0 is not None: m=m*((x-x0)/200).clip(0,1)
    if x1 is not None: m=m*((x1-x)/200).clip(0,1)
    m=(m*k)[...,None]; return img*(1-m)+m*np.array(lin(color))
def rain(img,color='#bcd2e6',n=500,k=.35,seed=1,x1=1920,length=70,dx=-14):
    r=random.Random(seed); l=np.zeros(img.shape[:2],np.float32); u=u_()
    for _ in range(n): x,y,e=r.uniform(0,x1),r.uniform(-60,1080),r.uniform(.4,1); cv2.line(l,(int(x*u*256),int(y*u*256)),(int((x+dx*e)*u*256),int((y+length*e)*u*256)),e,max(1,int(2.4*u)),cv2.LINE_AA,8)
    return img+l[...,None]*k*np.array(lin(color))
def finish(img,exposure=1.0,bloom=.35,thr=1.0,sat=1.18,contrast=1.10,vignette=.25,sharpen=.35):
    """linear -> punchy 8 bit: bloom, soft highlights that keep colour, contrast, saturation"""
    a=img[...,:3].astype(np.float32)*exposure; h=np.minimum((a-thr).clip(0),6); a=a+bloom*(blur(h,10)*.5+blur(h,38)*.35+blur(h,110)*.25)
    pk=a.max(2,keepdims=True); t=np.where(pk<.6,pk,.6+.4*(1-np.exp(-(pk-.6)/.4))); a=a*t/pk.clip(1e-6); w=((pk-1.6)/6).clip(0,.85); a=a*(1-w)+w     # very bright turns white
    if vignette: x,y=grid(); H=1920*S['h']/S['w']; a=a*(1-vignette*(((x-960)/960)**2*.5+((y-H/2)/(H/2))**2*.5)[...,None]**1.4)
    a=np.where(a<=.0031308,a*12.92,1.055*a.clip(1e-6)**(1/2.4)-.055); a=.5+(a-.5)*contrast*(1); g=a@np.array([.3,.59,.11],np.float32); a=g[...,None]+(a-g[...,None])*sat; a=a.clip(0,1)
    if sharpen: a=(a+sharpen*(a-blur(a,1.6))).clip(0,1)
    return (a*255+.5).astype(np.uint8)
def text(img,words,at,size=190,fill=('#ffffff','#ffd83a'),stroke='#14060a',sw=.11,tilt=-4,depth=.07,shadow=.6,font=FONT,shine=True):
    """thick outline, extruded edge, soft shadow. at = centre (1920 px picture)"""
    h,w=img.shape[:2]; u=w/1920; ss=2; f=ImageFont.truetype(font,int(size*u*ss)); st=int(size*sw*u*ss); pad=int(size*u*ss*.6); b=f.getbbox(words,stroke_width=st); W,H=b[2]-b[0]+2*pad,b[3]-b[1]+2*pad; o=(pad-b[0],pad-b[1])
    ms=lambda s,dy=0:(lambda m:(ImageDraw.Draw(m).text((o[0],o[1]+dy),words,font=f,fill=255,stroke_width=s),np.asarray(m,np.float32)/255)[1])(Image.new('L',(W,H),0))
    body,out=ms(int(size*.012*u*ss)),ms(st); dp=int(size*depth*u*ss); ex=out.copy()
    for k in range(1,dp+1): ex=np.maximum(ex,np.vstack([np.zeros((k,W),np.float32),out[:-k]]))
    ys=np.where(body.max(1)>.5)[0]; t=((np.arange(H)-ys[0])/(ys[-1]-ys[0])).clip(0,1)[:,None,None]; c0,c1=[np.array(hexs(c)) for c in fill]; col=np.broadcast_to(c0+(c1-c0)*t,(H,W,3)).copy()
    if shine: e=np.maximum(0,body-np.vstack([np.zeros((int(size*.035*u*ss)+1,W),np.float32),body[:-(int(size*.035*u*ss)+1)]]))[...,None]; col=col*(1-.8*e)+.8*e
    e=np.maximum(0,body-np.vstack([body[(int(size*.04*u*ss)+1):],np.zeros((int(size*.04*u*ss)+1,W),np.float32)]))[...,None]; col=col*(1-.22*e)
    sh=cv2.GaussianBlur(np.vstack([np.zeros((dp*2,W),np.float32),ex[:-dp*2]]) if dp else ex,(0,0),size*.06*u*ss)*shadow; A_=ex+(1-ex)*sh; rgb=np.array(hexs(stroke))*(1-body[...,None])+col*body[...,None]; rgb=np.where(ex[...,None]>0,rgb,0); L=np.dstack([rgb*ex[...,None],A_]).astype(np.float32)
    m=cv2.getRotationMatrix2D((W/2,H/2),-tilt,1/ss); m[0,2]+=at[0]*u-W/2; m[1,2]+=at[1]*u-H/2; L=cv2.warpAffine(cv2.GaussianBlur(L,(0,0),.7),m,(w,h),flags=cv2.INTER_AREA); a=img.astype(np.float32)/255; return ((a*(1-L[...,3:])+L[...,:3]).clip(0,1)*255+.5).astype(np.uint8)
def save(img,p): Image.fromarray(img).save(p); return p
def phone_test(paths,out=TMP+'/phone.jpg',big=900):
    """one sheet: each picture big, 200 px and 150 px on a dark page"""
    ims=[Image.open(p).convert('RGB') for p in paths]; bh=max(int(big*i.height/i.width) for i in ims); s=Image.new('RGB',((big+10)*len(ims),bh+130),'#191b1f')
    for k,i in enumerate(ims):
        x=k*(big+10); s.paste(i.resize((big,int(big*i.height/i.width)),Image.LANCZOS),(x,0))
        for dx,w in((10,200),(230,150),(400,100)): s.paste(i.resize((w,int(w*i.height/i.width)),Image.LANCZOS),(x+dx,bh+8))
    s.save(out,quality=88); return out
