import numpy as np, wave
from scipy.signal import butter,sosfilt,fftconvolve
SR=48000; T=32.0; N=int(T*SR); rng=np.random.default_rng(4)
mus=np.zeros((N+SR*3,2)); fx=np.zeros((N+SR*3,2)); kicks=[]
def add(b,s,t,g=1,pan=0):
    i=int(t*SR); s=s[:len(b)-i]; b[i:i+len(s),0]+=s*g*min(1,1-pan); b[i:i+len(s),1]+=s*g*min(1,1+pan)
def tt(d): return np.arange(int(d*SR))/SR
def flt(x,f,k='low',o=2): return sosfilt(butter(o,np.array(f)/(SR/2),k,output='sos'),x)
def nz(d): return rng.standard_normal(int(d*SR))
def kick():
    t=tt(.34); return np.tanh(np.sin(2*np.pi*(46*t+ (150-46)*(1-np.exp(-t*34))/34))*np.exp(-t*7.5)*2.4)*.9+flt(nz(.34),3000,'high')*np.exp(-t*400)*.35
def bass(f,d):
    t=tt(d); g=f*(1+.9*np.exp(-t*30)); p=2*np.pi*np.cumsum(g)/SR; return np.tanh((np.sin(p)+.18*np.sin(2*p))*2.6)*np.minimum(1,(d-t)/.04)*np.exp(-t*1.2)*.62
def clap():
    t=tt(.28); e=sum(np.where(t>=o,np.exp(-(t-o)*q),0) for o,q in((0,140),(.011,140),(.023,16))); return flt(nz(.28),[900,6500],'band')*e*.6
def hat(d=.05,o=0): t=tt(d); return flt(nz(d),8000,'high')*np.exp(-t*(70 if not o else 14))*.3
def cow(f,d=.22): # the drift cowbell
    t=tt(d); s=np.sign(np.sin(2*np.pi*f*t))+np.sign(np.sin(2*np.pi*f*1.482*t))*.8; return np.tanh(flt(s,[f*.9,f*4.5],'band')*1.4)*np.exp(-t*9)*.42
def saw(f,d): t=tt(d); return sum(((f*x*t)%1)*2-1 for x in(.994,1,1.007))/3
def nt(s): return 55*2**(s/12)
kk,cl=kick(),clap(); B=.4
# E-minor-ish riff in 8ths (semitones above A1)
riff=[24,None,24,27,None,24,22,None, 24,None,24,31,None,29,27,None]; roots=[0,0,-4,-2]
dropstart,build=3.2,(16.0,17.6)
for b in range(80):
    t=b*B; bar=b//4; beat=b%4
    if t<dropstart: # hook: heartbeat + tension
        if beat in(0,) : add(mus,kk,t,.75); 
        if beat==0: add(mus,kk,t+.2,.45)
        if t>=1.6: 
            for q in range(2 if t<2.4 else 4): add(mus,hat(),t+q*B/(2 if t<2.4 else 4),.6)
        continue
    if t>=30.8: continue
    if t>=27.2 and t<27.6: pass
    add(mus,kk,t,1.0); kicks.append(t)
    if beat in(1,3): add(mus,cl,t,.95)
    if beat==3 and bar%2: add(mus,kk,t+.3,.75); kicks.append(t+.3)
    for q in range(4): add(mus,hat(),t+q*.1,(.75 if q==2 else .4),.25 if q%2 else -.25)
    if beat==2: add(mus,hat(.22,1),t+.2,.55)
    r=roots[(bar//1)%4]; 
    if beat in(0,2) or (beat==3): add(mus,bass(nt(r)*(1 if beat!=3 else 1.189),.38 if beat!=0 else .75),t,.8 if beat!=3 else .55)
    for q in range(2):
        n=riff[(b*2+q)%16]
        if n is not None and not(build[0]<=t<build[1]): add(mus,cow(nt(n+12+(r if r in(-4,-2) else 0)*0)),t+q*.2,.62,.18 if q else -.18)
# pad
for i in range(20):
    t0=i*1.6; f=nt(12+roots[i%4]); d=1.7; t=tt(d); s=sum(saw(f*x,d) for x in(1,1.189,1.498)); add(mus,flt(s,900 if t0>=3.2 else 420)*np.minimum(1,t/.05)*np.minimum(1,(d-t)/.1),t0,.05 if t0>=3.2 else .11)
# sidechain
env=np.ones(len(mus)); 
for k in kicks: i=int(k*SR); n=int(.2*SR); env[i:i+n]=np.minimum(env[i:i+n],.55+.45*np.linspace(0,1,n))
# ---- effects
def shot(big=1):
    t=tt(1.3); a=nz(1.3); s=np.tanh(a*np.exp(-t*60)*3)*.9+flt(a,1400)*np.exp(-t*7)*1.0+np.sin(2*np.pi*(60*t+90*(1-np.exp(-t*25))/25))*np.exp(-t*8)*1.0; return np.tanh(s*1.5)*.95*big
def boom(): t=tt(1.6); return np.tanh((np.sin(2*np.pi*(34*t+70*(1-np.exp(-t*12))/12))*np.exp(-t*3)*1.6+flt(nz(1.6),500)*np.exp(-t*5)*1.2))*.95
def whoosh(d=.5,up=1):
    t=tt(d); n=nz(d); o=np.zeros_like(n); K=12
    for i in range(K):
        a,b=int(i*len(n)/K),int((i+1)*len(n)/K); q=i/(K-1); f=500*(12**(q if up else 1-q)); w=flt(n,[f,f*2.2],'band'); m=np.clip(1-np.abs(np.arange(len(n))-(a+b)/2)/(b-a),0,1); o+=w*m
    return o*np.sin(np.pi*np.clip(t/d,0,1))**1.3*1.3
def riser(d): t=tt(d); return (flt(nz(d),3000,'high')*(t/d)**2*.4+np.sin(2*np.pi*(200*t+500*t*t/d))*(t/d)**2*.22)*np.minimum(1,(d-t)/.01)
def ding(f=1318,d=.7): t=tt(d); return sum(np.sin(2*np.pi*f*m*t)*np.exp(-t*(5+m*2))*a for m,a in((1,.5),(2,.25),(3.01,.14)))
def coin(): return np.concatenate([ding(1568,.07)*1.2,ding(2093,.35)])*.6
def tick(): t=tt(.03); return np.sin(2*np.pi*2400*t)*np.exp(-t*160)*.6
def crack(): t=tt(.12); return flt(nz(.12),[1500,7000],'band')*np.exp(-t*50)*1.1
add(fx,whoosh(.7),.05,.45); add(fx,boom(),0,.7); add(fx,ding(2200,.1),.96,.4); add(fx,riser(2.2),.2,.55); add(fx,shot(),2.4,1.0); add(fx,ding(1760),2.52,.45); add(fx,whoosh(.5),2.8,.7); add(fx,boom(),3.2,.9)
add(fx,whoosh(.4,0),4.6,.6); add(fx,tick(),5.0,.7); add(fx,tick(),5.35,.7); add(fx,ding(1760,.25),5.85,.6); add(fx,ding(2349,.3),5.95,.6)
add(fx,shot(),6.4,1.05); add(fx,whoosh(1.7),6.4,.85); add(fx,boom(),8.0,1.0); add(fx,crack(),8.0,1)
for i,f in enumerate((1046,1318,1568,2093)): add(fx,ding(f,.6),8.15+i*.08,.5)
for i in range(16): add(fx,crack(),9.6+i*.2,.35); add(fx,ding(700*2**(i/12),.12),9.6+i*.2,.28)
add(fx,whoosh(3.2),12.7,.9); add(fx,boom(),15.7,.6)
for i in range(4): add(fx,crack(),16+i*.4,.7); add(fx,whoosh(.25),15.9+i*.4,.5); add(fx,shot(.5),16+i*.4,.4)
for i in range(9): add(fx,crack(),17.6+.95*(1-(1-i/9)**.6),.3+.07*i)
add(fx,riser(.95),17.62,.6); add(fx,boom(),18.6,.9)
for i,f in enumerate((1046,1318,1568,2093,2637)): add(fx,ding(f,.6),18.62+i*.05,.45)
for i in range(16): add(fx,coin(),19.7+i*.165,.42,(-.4,.4)[i%2])
for i in range(16): add(fx,ding((2637,3136,3520,3951)[i%4],.4),22.4+i*.1,.16,(-.5,.5)[i%2]) # sleigh bells
for i in range(32): add(fx,hat(.06),22.4+i*.1,.5)
add(fx,whoosh(.4,0),22.2,.6)
for i in range(4): add(fx,boom(),24+i*.4,.45); add(fx,crack(),24+i*.4,.5)
for q in(.25,.5,.75,.95,1.1,1.2): add(fx,shot(.8),25.6+q-.1,.5); add(fx,crack(),25.6+q,.5)
add(fx,whoosh(.4),26.9,.7); add(fx,boom(),27.2,1.0)
for i,f in enumerate((1046,1318,1568,2093)): add(fx,ding(f,.9),28.4+i*.07,.4)
add(fx,boom(),30.8,.8); 
ir=rng.standard_normal((int(.9*SR),2))*np.exp(-np.arange(int(.9*SR))/SR*6)[:,None]; wet=np.stack([fftconvolve(flt(fx[:,c],500,'high'),ir[:,c])[:len(fx)] for c in(0,1)],1); wet*=.16*np.abs(fx).max()/np.abs(wet).max()
duck=np.ones(len(mus))
for t0,g,d in((2.4,.25,.6),(6.4,.4,1.5),(8.0,.55,.25)): i=int(t0*SR); n=int(d*SR); duck[i:i+n]=np.minimum(duck[i:i+n],np.linspace(g,1,n)**1)
m=mus*(env*duck)[:,None]*.62+fx*.62+wet; m=np.tanh(m*1.25)
m=m[:N]; e=np.ones(N); e[-int(.5*SR):]=np.linspace(1,0,int(.5*SR)); m=m*e[:,None]; m*=.93/np.abs(m).max()
w=wave.open('/tmp/film/a.wav','wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((m*32767).astype('<i2').tobytes()); w.close()
