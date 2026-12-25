import cut; from cut import *
from PIL import ImageFont
MF='/usr/share/fonts/truetype/google-fonts/ofl/montserrat/Montserrat[wght].ttf'
def box(s,z=62,fg=(12,12,16),bg=(255,255,255),padx=34,pady=20,rad=26,minw=0,al='c'):
    def f():
        ft=ImageFont.truetype(MF,z); ft.set_variation_by_axes([800]); ls=s.split('\n'); w=max(minw,int(max(ft.getlength(x) for x in ls))+2*padx); lh=int(z*1.24); h=lh*len(ls)+2*pady
        m=Image.new('L',(w*2,h*2)); ImageDraw.Draw(m).rounded_rectangle((0,0,w*2-1,h*2-1),rad*2,fill=255); m=m.resize((w,h),Image.LANCZOS); o=Image.new('RGBA',(w,h),(*bg,255)); o.putalpha(m); d=ImageDraw.Draw(o)
        for i,x in enumerate(ls): d.text((w/2 if al=='c' else padx,pady+lh*(i+.5)),x,font=ft,fill=(*fg,255),anchor='mm' if al=='c' else 'lm')
        return np.array(o)
    return cached(('box',s,z,fg,bg,minw,al),f)
def cap(fr,s,t,y=1500): put(fr,box(s),540,y,min(1,.82+t*1.8)); return fr
def fly(t): # 7.2: one bullet, all 18 zones, no cut
    zz=lambda q:-6-q/7.2*1925
    z=zz(t); X=lambda q:math.sin(q*2.1)*11; Y=lambda q:9+3.5*math.sin(q*2.9+1)
    p=np.array([X(t),Y(t),z]); a=t-.045; e=np.array([X(a)*.55,Y(a)+3.6,z+12]); at=np.array([X(t+.12)*.9,Y(t+.1)*.9+1,z-40]); b=min(17,max(0,int((-z+10)/110)))
    ins=[world('green'),inst(cached('bul',bullet),p,rot(-(X(t+.02)-X(t))*.45,0,t*20),.95)]
    for i in range(18):
        for k,s in enumerate((i*8+2,i*8+5,i*8+7)):
            zc=-i*110-34-k*32; 
            if -190<zc-z<8:
                sx=(-1 if (i+k)%2 else 1)*(13+4*k)-X((-(zc)-6)/1925*7.2)*.35; hop=max(0,1-abs(zc-z+16)/26); ins.append(walker(s,(sx,hop*4,zc),PI+(.5 if sx<0 else -.5),t,1.25,1.5))
    sp=[(*(p+[0,0,1.7+i*.5]),.5*(1-i/16),1,.65-.03*i,.2,.45*(1-i/14),1) for i in range(14)]
    fr=grade(zblur(shoot(head(look(e,at,-math.cos(t*2.1)*.16),84,'day' if b<12 else 'dusk',90,60),ins,sp),.012),.25)
    u=(-z+10)/110-b; put(fr,box('Zone %d  %s'%(b+1,ZONES[b]),66,(255,255,255),(14,14,20)),540,330,1+.12*math.exp(-u*9))
    cap(fr,'one bullet flies through\nALL 18 zones',t,1520) if t<2.6 else None
    return flash(fr,sm(7.05,7.2,t),(255,245,220))
def quiet(f,t0=0):
    def g(t):
        k=cut.title; cut.title=lambda *a,**q:None; p=cut.put
        try: return f(t+t0)
        finally: cut.title=k
    return g
def boss3(t): return cap(quiet(boss)(t),'the whole server\nfights bosses',t)
def rich3(t): return cap(quiet(plot,1.2)(t),'your monsters make cash\nwhile you play',t,330)
def end3(t): # 3.0: search bar
    e=np.array([-10+t*2,26,92.]); fr=shoot(head(look(e,(-37,17,107)),60,'day',50,40),[world('green')]+[walker(s,(x,12,z),math.sin(t+i)*.5,t,.92) for i,(s,x,z) in enumerate(PN)]); s=cv2.GaussianBlur(cv2.resize(fr,(270,480),interpolation=cv2.INTER_AREA),(0,0),4); fr=(cv2.resize(s,(OW,OH))*.55).astype(np.uint8)
    put(fr,box('Search on Roblox:',70),540,560,min(1,.82+t*1.8)); q='snipe for monsters'; n=min(len(q),int(max(0,t-.25)/.055)); tx=q[:n]+('|' if int(t*4)%2 or n<len(q) else ' ')
    put(fr,box(tx,72,(20,20,26),(255,255,255),46,34,60,930,'l'),540,740)
    u=t-1.45
    if u>0: put(fr,_icon(),540,1130,.8*(1+.25*math.exp(-u*12)*math.cos(u*20)))
    u=t-1.75
    if u>0: put(fr,box('code KRAMPUS = free candy canes',52,(255,255,255),(214,30,60)),540,1500,min(1,.7+u*3))
    return fr
from cut import _icon
CUT3=[('fly',fly,7.2),('boss3',boss3,1.6),('rich3',rich3,1.6),('end3',end3,3.0)]
if __name__=='__main__':
    src=open('/tmp/film/cut.py').read(); i=src.index("if __name__"); g=dict(globals()); g['CUT']=CUT3; exec(src[i:],g)
