# own hard phonk-ish beat for cut5 (164 bpm), hits on the picture
import numpy as np, scipy.io.wavfile as w
from scipy.signal import butter,sosfilt,fftconvolve
SR=44100; B=.3655; L=64*B; N=int(L*SR); mus=np.zeros((N+SR*3,2)); fx=np.zeros((N+SR*3,2)); r=np.random.default_rng(7)
tt=lambda d:np.arange(int(d*SR))/SR
def flt(x,f,k='low'): return sosfilt(butter(2,f,k,fs=SR,output='sos'),x)
def add(x,b,g=1,p=0,to=None):
    to=mus if to is None else to; i=int(b*B*SR)
    if i<0 or i>=len(to): return
    x=x[:len(to)-i]; to[i:i+len(x),0]+=x*g*min(1,1-p); to[i:i+len(x),1]+=x*g*min(1,1+p)
hz=lambda n:440*2**((n-69)/12); nz=lambda d:r.standard_normal(int(d*SR))
def kick(): t=tt(.34); return np.tanh(3*np.sin(2*np.pi*(46*t+7.5*(1-np.exp(-t*38))))*np.exp(-t*9))
def bass(n,d,to=None):
    t=tt(d); f=hz(n)*np.ones_like(t)
    if to: f*=2**((to-n)/12*np.clip((t-d*.45)/(d*.3),0,1))
    return np.tanh(3.2*np.sin(2*np.pi*np.cumsum(f)/SR))*np.minimum(1,t*200)*np.minimum(1,(d-t)*25)*np.exp(-t*.9)
def bell(n,d=.34):
    t=tt(d); f=hz(n); x=np.sign(np.sin(2*np.pi*f*t))+np.sign(np.sin(2*np.pi*f*1.504*t)); return np.tanh(1.8*flt(x,[f*.8,min(9000,f*5)],'band'))*np.exp(-t*8.5)
def clap(): t=tt(.26); return np.tanh(2*flt(nz(.26)[:len(t)],[800,7500],'band')*(np.exp(-t*20)+.6*np.exp(-np.abs(t-.014)*250)))
def hat(d=.045): t=tt(d); return flt(nz(d)[:len(t)],8000,'high')*np.exp(-t*80)
def crash(d=1.6): t=tt(d); return flt(nz(d)[:len(t)],3200,'high')*np.exp(-t*2.6)
def riser(d): t=tt(d); return flt(nz(d)[:len(t)],1800,'high')*(t/d)**2.2
def stomp(k=1): t=tt(.8); return np.tanh(2.6*(np.sin(2*np.pi*(38*t+5*(1-np.exp(-t*30))))*np.exp(-t*6)+.35*flt(nz(.8)[:len(t)],500)*np.exp(-t*9)))*k
def growl(d,f0=62): # a monster's throat: buzzing low tone with a moving mouth
    t=tt(d); f=f0*(1+.25*np.sin(np.pi*t/d))*(1+.03*np.sin(2*np.pi*23*t)); x=2*((np.cumsum(f)/SR)%1)-1; x=x*(.6+.4*np.sin(2*np.pi*31*t))+.5*nz(d)[:len(t)]
    return np.tanh(2.6*(flt(x,[250,900],'band')+.6*flt(x,[1100,2400],'band')))*np.sin(np.pi*np.clip(t/d,0,1))**.6
def shot(): t=tt(1.1); return np.tanh(4*nz(1.1)[:len(t)]*np.exp(-t*26))*.8+stomp()[:len(t)].tolist()[0]*0+flt(nz(1.1)[:len(t)],900)*np.exp(-t*4)*1.6
def whoosh(d): t=tt(d); x=nz(d)[:len(t)]; return (flt(x,[500,2500],'band')+.6*flt(x,4000,'high'))*np.sin(np.pi*t/d)**2
def crack(): t=tt(.25); x=np.zeros(len(t)); [x.__setitem__(slice(i,i+900),x[i:i+900]+nz(1)[:len(x[i:i+900])]*np.exp(-np.arange(len(x[i:i+900]))/110)) for i in (0,1500,2300,4200)]; return flt(x,1500,'high')*1.2
def air(d,ns): t=tt(d); return sum(np.sin(2*np.pi*hz(n)*t*(1+q))+.4*np.sin(4*np.pi*hz(n)*t) for n in ns for q in(-.003,.003))*np.sin(np.pi*t/d)/len(ns)
# 0-4 night: air, a ticking heart, snoring; everything sucked in before the drop
add(air(4*B*1.05,(49,56,59)),0,.10); [add(bell(n,.6),b,.05,.4) for b,n in((0,73),(1.5,76),(2.5,72))]; [add(kick(),b,.2) for b in(0,.3,2,2.3)]; add(growl(1.5*B,48),.3,.10,to=fx); add(growl(1.4*B,44),2.2,.12,to=fx); add(riser(2*B),2,.28)
# the beat
BL=[73,None,73,76,None,73,None,72, 73,None,68,None,71,None,72,None, 73,None,73,76,None,80,None,78, 76,None,75,None,73,72,None,71]; RO=[(37,None),(37,40),(33,None),(32,44)]
for b in range(4,64):
    brk=22<=b<22.55; slow=40<=b<44
    if 16<=b<20 and b>=18: pass
    if not slow:
        add(kick(),b,.72); (b%2==1) and add(clap(),b,.55)
        for q in range(4): add(hat(),b+q/4,(.2,.11,.16,.11)[q],.3*(-1)**q)
        if b%4==3: add(kick(),b+.5,.6)
    else: add(kick(),b,.3+.05*(b-40)); [add(hat(),b+q/8,.05+.03*(b-40)) for q in range(8)]
    if b%2==0: a,z=RO[((b-4)//4)%4]; add(bass(a,1.9*B,z if b%4==2 else None),b,.42 if not slow else .2)
    if not slow:
        for q in(0,1):
            m=BL[((b-4)*2+q)%32]
            if m: add(bell(m+(12 if b>=56 and q else 0)),b+q/2,.27,.18*(-1)**q); add(bell(m-12),b+q/2,.10)
[add(crash(),b,g) for b,g in((58.2,.3),(4,.4),(8,.2),(16,.2),(20,.35),(28,.2),(38,.4),(44.35,.4),(49,.3),(56,.45),(60,.2))]
# picture
add(growl(2.6*B,70),4,.75,to=fx); [add(stomp(),4+q*.96,.55,to=fx) for q in range(4)]
for i in range(8): add(whoosh(.24),8+i-.3,.22,.5*(-1)**i,to=fx); add(stomp(),8+i+.02,.3,to=fx)
[add(growl(.8*B,f),b,.38,to=fx) for b,f in((8.1,58),(12.1,80),(13.1,66),(15.1,52))]
add(flt(nz(.05),3000,'high')*np.exp(-tt(.05)*60),16.1,.5,to=fx); add(shot(),19.45,.85,to=fx); add(shot(),20.02,.6,to=fx); [add(whoosh(.3),20+i-.32,.34,.6*(-1)**i,to=fx) for i in range(1,18)]; [add(growl(.7*B,f),b,.28,.4*(-1)**i,to=fx) for i,(b,f) in enumerate(((23,60),(26,78),(29,52),(32,70),(35,56)))]; add(riser(4*B),34,.3); add(shot(),38,.85,to=fx); add(stomp(),38,1,to=fx)
EGG=__import__('json').load(open('/tmp/film/egg5.json')) # beats of cracks / claws / out / land / roar
EGG={k:([x+16 for x in v] if isinstance(v,list) else v+16) for k,v in EGG.items()}
[add(crack(),b,.55,to=fx) for b in EGG['crack']]; add(riser(3.5*B),EGG['out']-3.5,.3); add(crack(),EGG['out'],.7,to=fx); add(shot(),EGG['out'],.4,to=fx); add(stomp(),EGG['land'],1,to=fx); add(growl(3*B,64),EGG['roar'],.95,to=fx)
add(growl(3*B,50),49,.6,to=fx); [add(shot(),49+(q-.25)/B,.3,to=fx) for q in(.25,.5,.75,.95,1.1,1.2)]
[(add(whoosh(.25),b-.25,.3,to=fx),add(crack(),b+.3,.3,to=fx)) for b in(53,54,55)]
add(growl(3*B,60),56,.6,to=fx); [add(stomp(),56+q*.96,.3,to=fx) for q in range(8)]; add(stomp(),58.2,.6,to=fx); add(crash(1.2),63.6,.1)
duck=np.ones(len(mus)); 
for b in range(4,64): i=int(b*B*SR); n=int(.16*SR); duck[i:i+n]=np.minimum(duck[i:i+n],np.linspace(.62,1,n))
ir=np.stack([flt(nz(.8),4500)*np.exp(-tt(.8)*7) for _ in(0,1)],1)
x=mus*duck[:,None]+fx; 
for c in(0,1): x[:,c]+=fftconvolve(x[:,c],ir[:,c])[:len(x)]*.010
x=x[:N]; x=np.tanh(x*1.25); x[-int(.3*SR):]*=np.linspace(1,0,int(.3*SR))[:,None]; x*=.93/np.abs(x).max(); w.write('/tmp/film/a5.wav',SR,(x*32767).astype(np.int16))
q=[round(float(np.sqrt((x[int(b*B*SR):int((b+4)*B*SR)]**2).mean())),3) for b in range(0,64,4)]; print('rms per 4 beats',q)
