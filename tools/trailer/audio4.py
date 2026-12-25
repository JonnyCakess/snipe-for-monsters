# our own bright, fast beat: same speed (164 bpm) and mood as the reference, not its tune
import numpy as np, scipy.io.wavfile as w
from scipy.signal import butter,sosfilt,fftconvolve
SR=44100; B=.3655; N=int(11.7*SR); mus=np.zeros((N+SR*3,2)); r=np.random.default_rng(2)
tt=lambda d:np.arange(int(d*SR))/SR
def flt(x,f,k='low'): return sosfilt(butter(2,f,k,fs=SR,output='sos'),x)
def add(x,t,g=1,p=0):
    i=int(t*SR)
    if i<0 or i>=len(mus): return
    x=x[:len(mus)-i]; mus[i:i+len(x),0]+=x*g*min(1,1-p); mus[i:i+len(x),1]+=x*g*min(1,1+p)
hz=lambda n:440*2**((n-69)/12)
def saw(f,d,det=.006): t=tt(d); return sum(2*((f*(1+q)*t+r.random())%1)-1 for q in(-det,-det/2,0,det/2,det))/5
def pluck(n,d=.3): t=tt(d); f=hz(n); return flt(saw(f,d)*.7+np.sign(np.sin(2*np.pi*f*t))*.3,5200)*np.exp(-t*9)
def lead(n,d): t=tt(d); f=hz(n); v=np.sin(2*np.pi*f*t+.25*np.sin(2*np.pi*5.5*t)*np.minimum(1,t*4)); return flt(np.tanh(2.2*v)+.35*saw(f*2,d),6500)*np.minimum(1,t*90)*np.minimum(1,(d-t)*30)
def clap(): t=tt(.22); return flt(r.standard_normal(len(t)),[900,7000],'band')*(np.exp(-t*24)+.5*np.exp(-np.abs(t-.012)*300))
def hat(d=.05): t=tt(d); return flt(r.standard_normal(len(t)),7500,'high')*np.exp(-t*70)
def kick(): t=tt(.2); return np.sin(2*np.pi*(150*t+9*(1-np.exp(-t*45))))*np.exp(-t*17)
def riser(d): t=tt(d); return flt(r.standard_normal(len(t)),2500,'high')*(t/d)**2.5
def crash(): t=tt(1.4); return flt(r.standard_normal(len(t)),3500,'high')*np.exp(-t*3.2)
CH=[(47,(59,62,66,71)),(43,(59,62,67,71)),(50,(57,62,66,69)),(45,(57,61,64,69))]
M=[78,None,81,78,None,83,None,81, 79,None,78,74,None,76,78,None, 81,None,86,85,None,81,None,78, 76,None,81,76,None,85,83,None]
for b in range(30):
    t=b*B; c,(ro,ch)=b//4%4,CH[b//4%4]; full=b>=4
    if b%4==0: add(crash(),t,.16 if b else .3)
    add(kick(),t,.55 if full else .3)
    if b%2: add(clap(),t,.42 if full else .22)
    for q in range(4): add(hat(),t+q*B/4,(.2,.1,.17,.1)[q],.25*(-1)**q)
    if b in(15,27,29): [add(clap(),t+q*B/4,.12+.08*q) for q in range(4)]
    for q in range(4): add(pluck(ch[(b*4+q)%4]+12*((b+q)%2)),t+q*B/4,.2 if full else .15,.5*(-1)**q)
    for n in ch: add(flt(saw(hz(n+12),B*.45),4200)*np.exp(-tt(B*.45)*3),t+B/2,.055); 
    for q in(0,1): add(flt(saw(hz(ro),B*.42),700),t+q*B/2,.11)
    if full or b>=2:
        for q in(0,1):
            m=M[(b*2+q)%32]
            if m: add(lead(m,B*.62 if M[(b*2+q+1)%32] else B*.95),t+q*B/2,.17)
add(riser(4*B),0,.22); add(riser(2*B),26*B,.3)
t=30*B; add(crash(),t,.4); add(kick(),t,.8)
for n in(47,59,66,71,74,78,83): add(lead(n,.7)*np.exp(-tt(.7)*4),t,.1)
ir=r.standard_normal(int(.9*SR))*np.exp(-tt(.9)*7); ir=flt(ir,5000)
for c in(0,1): mus[:,c]+=fftconvolve(mus[:,c],ir)[:len(mus)]*.012
mus=mus[:N]; mus=np.tanh(mus*1.7); mus[-int(.25*SR):]*=np.linspace(1,0,int(.25*SR))[:,None]; mus*=.93/np.abs(mus).max()
w.write('/tmp/film/a4.wav',SR,(mus*32767).astype(np.int16)); print('ok',np.sqrt((mus**2).mean()))
