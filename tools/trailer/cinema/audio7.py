# own hard phonk-ish beat for cut5 (118 bpm), hits on the picture
import numpy as np, scipy.io.wavfile as w
from scipy.signal import butter,sosfilt,fftconvolve
SR=44100; B=60/118; L=58*B; N=int(L*SR); mus=np.zeros((N+SR*3,2)); fx=np.zeros((N+SR*3,2)); r=np.random.default_rng(7)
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

def pad(d,ns,cut=1400): t=tt(d); x=sum(sum(np.sign(np.sin(2*np.pi*hz(n)*t*(1+q)+n)) for q in(-.004,.0,.0045))*.33 for n in ns)/len(ns); return flt(flt(x,cut),120,'high')*np.minimum(1,t*1.2)*np.minimum(1,(d-t)*1.6)
def pluck(n,d=1.1): t=tt(d); f=hz(n); return (np.sin(2*np.pi*f*t)+.4*np.sin(4*np.pi*f*t)*np.exp(-t*6)+.15*np.sin(6*np.pi*f*t)*np.exp(-t*12))*np.exp(-t*4.2)
def step(): t=tt(.12); return flt(nz(.12)[:len(t)],[200,1800],'band')*np.exp(-t*45)
def pop(): t=tt(.5); return np.tanh(3*nz(.5)[:len(t)]*np.exp(-t*34))*.5+flt(nz(.5)[:len(t)],700)*np.exp(-t*9)*1.2
def click(): t=tt(.05); return flt(nz(.05)[:len(t)],2500,'high')*np.exp(-t*130)
def sub(d): t=tt(d); return np.sin(2*np.pi*(34*t+22*(1-np.exp(-t*5))))*np.exp(-t*2.2)
# the calm half: D minor, soft chords, music box
for q,(ns,m) in enumerate([((50,57,62,65),(74,77,81,77)),((46,53,58,62),(74,77,82,77)),((53,60,65,69),(72,77,81,84)),((48,55,60,64),(72,76,79,76)),((50,57,62,65),(74,77,81,86)),((46,53,58,62),(74,82,81,77)),((45,52,57,61),(73,76,81,85))]):
    b=q*4; add(pad(4.4*B,ns,900+q*170),b-.1 if b else 0,.15+.012*q)
    for j,n in enumerate(m): add(pluck(n),b+j,.13,.35*(-1)**j); add(pluck(n+12,.6),b+j+.5,.05,-.35*(-1)**j)
    if q>=2: [add(hat(.03),b+j+.5,.05,.3) for j in range(4)]
    if q>=4: [add(kick(),b+j,.12+.05*(q-4)) for j in(0,2)]
    add(whoosh(.5),b-.45,.13,.4*(-1)**q,to=fx) if b else None
[add(pop(),8+j+.02,.36,.2,to=fx) for j in range(4)]; [add(crack(),8+j+.1,.12,.5,to=fx) for j in range(4)]
[add(whoosh(.35),12+j*1.05,.10,.6*(-1)**j,to=fx) for j in range(4)]
[add(step(),20+j*.753,.30,.25*(-1)**j,to=fx) for j in range(9)]; [add(click(),b,.35,to=fx) for b in(26.35,26.5)]
[add(clap(),27+j*.125,.10+.05*j) for j in range(4)]; add(riser(3.6*B),24,.42); add(growl(2*B,46),24.5,.10,to=fx)
mus[int(27.55*B*SR):int(28*B*SR)]*=.12; add(sub(.3),27.6,.2)
# the drop: D minor
RT=[38,38,34,36,38,38,41,33]; BL=[74,None,74,77,None,74,None,72, 74,None,69,None,72,None,73,None, 74,None,74,77,None,81,None,79, 77,None,76,None,74,73,69,None]
for b in range(28,56):
    big=b<52; add(kick(),b,.86); (b%2==1) and add(clap(),b,.62); (b%4==3) and add(kick(),b+.5,.6); (b%4==1) and add(kick(),b+.75,.45)
    for q in range(4): add(hat(),b+q/4,(.18,.10,.16,.12)[q],.3*(-1)**q)
    if b%8==7: [add(hat(),b+q/8,.10) for q in range(8)]
    if b%2==0: R=RT[((b-28)//2)%8]; add(bass(R,1.92*B,R+12 if b%8==6 else (R-2 if b%8==2 else None)),b,.50); add(sub(1.6*B),b,.28)
    for q in(0,1):
        m=BL[((b-28)*2+q)%32]
        if m: add(bell(m),b+q/2,.26,.18*(-1)**q); add(bell(m-12),b+q/2,.12); b>=44 and add(bell(m+12),b+q/2,.08)
add(kick(),56,.9); add(bass(38,2*B,26),56,.55); add(sub(2),56,.5)
[add(crash(),b,g) for b,g in((28,.6),(36,.25),(41,.45),(44,.3),(50,.45),(52,.4),(56,.45))]
# picture
add(shot(),28,1,to=fx); add(stomp(),28,1,to=fx); [add(whoosh(.35),b-.22,.42,p,to=fx) for b,p in((30,.5),(31.5,-.4),(33,.5),(34,-.5),(36,.3),(38,0))]
add(whoosh(1.6*B),38.4,.4,to=fx); add(shot(),40,1,to=fx); add(stomp(),40,1.1,to=fx); add(sub(2),40,.7,to=fx); [add(crack(),40+q*.2,.3,.4*(-1)**q,to=fx) for q in range(4)]
add(growl(2.6*B,46),41.1,.95,to=fx); add(stomp(),41,.6,to=fx); add(growl(1.6*B,58),44.1,.7,to=fx); add(growl(1.6*B,72),46.1,.75,to=fx); add(growl(1.6*B,90),48.1,.6,to=fx); [add(stomp(),b,.5,to=fx) for b in(44,45,46,47,48,49)]
add(whoosh(.5),51.6,.4,.5,to=fx); add(stomp(),52.05,.9,to=fx); [add(pluck(n,1.4),53.5+j*.12,.14,to=fx) for j,n in enumerate((86,89,93,98))]
duck=np.ones(len(mus))
for b in range(28,57): i=int(b*B*SR); n=int(.2*SR); duck[i:i+n]=np.minimum(duck[i:i+n],np.linspace(.55,1,n))
ir=np.stack([flt(nz(1.6),4200)*np.exp(-tt(1.6)*3.6) for _ in(0,1)],1); x=mus*duck[:,None]+fx; dr=int(28*B*SR); wet=np.stack([fftconvolve(x[:,c],ir[:,c])[:len(x)] for c in(0,1)],1); x+=wet*np.where(np.arange(len(x))<dr,.022,.007)[:,None]
x=x[:N]; x[:dr]*=.95; x=np.tanh(x*1.3); x[-int(1.1*SR):]*=np.linspace(1,0,int(1.1*SR))[:,None]**1.4; x*=.94/np.abs(x).max(); w.write('/tmp/film7/a7.wav',SR,(x*32767).astype(np.int16))
print('rms',[round(float(np.sqrt((x[int(b*B*SR):int((b+4)*B*SR)]**2).mean())),3) for b in range(0,56,4)])
