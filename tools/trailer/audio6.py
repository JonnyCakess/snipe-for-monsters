# own hard phonk-ish beat for cut6 (New Year) (164 bpm), hits on the picture
import numpy as np, scipy.io.wavfile as w
from scipy.signal import butter,sosfilt,fftconvolve
SR=44100; B=.3655; L=48*B; N=int(L*SR); mus=np.zeros((N+SR*3,2)); fx=np.zeros((N+SR*3,2)); r=np.random.default_rng(7)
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

def whistle(d): t=tt(d); f=700+1500*(t/d)**.8; return np.sin(2*np.pi*np.cumsum(f*(1+.012*np.sin(2*np.pi*17*t)))/SR)*np.sin(np.pi*t/d)**.7*.5+flt(nz(d)[:len(t)],[1500,5000],'band')*.15*np.sin(np.pi*t/d)
def boom(k=1): t=tt(1.3); return np.tanh(2.2*(np.sin(2*np.pi*(44*t+4*(1-np.exp(-t*22))))*np.exp(-t*4.5)+.7*flt(nz(1.3)[:len(t)],1100)*np.exp(-t*6)))*k
def crackle(d=1.1):
    t=tt(d); x=np.zeros(len(t))
    for q in np.sort(r.random(70)**.8*(d-.05)): j=int(q*SR); n=int(.006*SR); x[j:j+n]+=r.standard_normal(n)*np.exp(-np.arange(n)/60)*(1-q/d)
    return flt(x,2500,'high')
def fire(b,g=.6,p=0,cr=.5): add(boom(),b,g,p,to=fx); add(crackle(),b+.25,cr*g,p,to=fx)
# quiet: ticking clock, one rocket, three heavy beats, the shot
add(air(8*B,(53,57,60)),0,.10); [add(flt(nz(.03),2500,'high')*np.exp(-tt(.03)*160),b/2,.35,.3*(-1)**b) for b in range(8)]; add(growl(1.5*B,48),.3,.10,to=fx); add(growl(1.4*B,44),2.2,.12,to=fx); add(whistle(2.6*B),1.2,.16,to=fx); fire(3.9,.35)
for b in(4,5,6): add(kick(),b,.9); add(stomp(),b,.6,to=fx); add(clap(),b,.4); add(bell(77,.7),b,.3); add(crack(),b,.25,to=fx)
add(riser(3*B),4,.35); add(shot(),7,.95,to=fx); add(stomp(),7,.8,to=fx); add(whoosh(.8*B),7.1,.4,to=fx)
# Auld Lang Syne (Scotland, 1788) as the riff: (note, beats), from the pick-up on beat 7
M=[(72,1),(77,1.5),(77,.5),(77,1),(81,1),(79,1.5),(77,.5),(79,1),(81,1),(77,1.5),(77,.5),(81,1),(84,1),(86,3),(86,1),(84,1.5),(81,.5),(81,1),(77,1),(79,1.5),(77,.5),(79,1),(81,1),(77,1.5),(74,.5),(74,1),(72,1),(77,3),(86,1),(84,1.5),(81,.5),(81,1),(77,1),(79,1.5),(77,.5),(79,1),(86,1)]
RT=[41,36,41,34,41,36,34,41,41,36]
b=7.
for n,l in M:
    if b<47.5: add(bell(n,min(.75,.28+.2*l)),b,.33,.12*(-1)**int(b)); add(bell(n-12,.3),b,.13); (l>=1) and add(bell(n,.25),b+.5,.10,.5)
    b+=l
for b in range(8,48):
    R=RT[(b-8)//4]; add(kick(),b,.75); (b%2==1) and add(clap(),b,.55); (b%4==3) and add(kick(),b+.5,.6)
    for q in range(4): add(hat(),b+q/4,(.2,.11,.16,.11)[q],.3*(-1)**q)
    if b%2==0: add(bass(R,1.9*B,R+12 if b%8==6 else None),b,.42)
[add(crash(),b,g) for b,g in((8,.45),(12,.3),(16,.2),(24,.4),(36,.5),(42.2,.3))]
# picture
add(whistle(1.9*B),8.05,.22,to=fx); add(growl(1.8*B,80),8,.5,to=fx); fire(10,1.1,0,.9); add(shot(),10,.4,to=fx)
[fire(12+q*.95,.38,.6*(-1)**q) for q in range(4)]; [add(stomp(),12+q*.96,.3,to=fx) for q in range(4)]
for i in range(4): b=16+2*i; add(whoosh(.24),b-.3,.22,.5*(-1)**i,to=fx); add(growl(.7*B,58+9*i),b+.05,.4,to=fx); add(shot(),b+.75,.55,to=fx); add(whistle(.5*B),b+.78,.2,to=fx); fire(b+1.25,.85,.2*(-1)**i,.8)
[add(whoosh(.3),24+i*.667,.2,.6*(-1)**i,to=fx) for i in range(1,18)]; [fire(24.3+i*.667,.34,.6*(-1)**i) for i in range(18)]; add(riser(4*B),32,.35)
fire(36,1,0,.9); add(growl(3*B,60),36,.55,to=fx); [fire(37+q*.9,.32,.6*(-1)**q) for q in range(12)]; add(stomp(),42.2,.6,to=fx)
duck=np.ones(len(mus))
for b in range(8,48): i=int(b*B*SR); n=int(.16*SR); duck[i:i+n]=np.minimum(duck[i:i+n],np.linspace(.62,1,n))
ir=np.stack([flt(nz(.8),4500)*np.exp(-tt(.8)*7) for _ in(0,1)],1); x=mus*duck[:,None]+fx
for c in(0,1): x[:,c]+=fftconvolve(x[:,c],ir[:,c])[:len(x)]*.010
x=x[:N]; x=np.tanh(x*1.25); x[-int(.3*SR):]*=np.linspace(1,0,int(.3*SR))[:,None]; x*=.93/np.abs(x).max(); w.write('/tmp/film/a6.wav',SR,(x*32767).astype(np.int16))
print('rms per 4 beats',[round(float(np.sqrt((x[int(b*B*SR):int((b+4)*B*SR)]**2).mean())),3) for b in range(0,48,4)])
