import numpy as np, wave
from scipy.signal import butter,sosfilt,fftconvolve
SR=48000; T=34.0; N=int(T*SR); rng=np.random.default_rng(4)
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
def cow(f,d=.26): t=tt(d); return flt(np.sign(np.sin(2*np.pi*f*t))*.5+np.sin(2*np.pi*f*2*t)*.3,3800)*np.exp(-t*13)*.5 # square pluck
def saw(f,d): t=tt(d); return sum(((f*x*t)%1)*2-1 for x in(.994,1,1.007))/3
def nt(s): return 55*2**(s/12)
kk,cl=kick(),clap(); B=.4
# E-minor-ish riff in 8ths (semitones above A1)
riff=[24,28,31,None,36,None,31,28, 26,None,31,None,35,33,31,None]; roots=[3,3,-4,-2]
dropstart,build=0,(99,99)
for b in range(84):
    t=b*B; bar=b//4; beat=b%4
    if t<dropstart: # hook: heartbeat + tension
        if beat in(0,) : add(mus,kk,t,.75); 
        if beat==0: add(mus,kk,t+.2,.45)
        if t>=.8: 
            for q in range(2 if t<1.6 else 4): add(mus,hat(),t+q*B/(2 if t<1.6 else 4),.6)
        continue
    if t>=32.8: continue
    if 0:
        if beat==0: add(mus,kk,t,.75); add(mus,kk,t+.2,.45)
        continue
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

add(fx,whoosh(.8,0),.1,.8); add(fx,boom(),.9,1.0); add(fx,crack(),.9,1); add(fx,whoosh(.3),1.35,.6); add(fx,tick(),1.62,1)
add(fx,shot(),2.7,.8); add(fx,ding(520,.3),2.95,.5); add(fx,shot(),3.77,1.1); add(fx,whoosh(.7),3.8,.9); add(fx,boom(),4.42,1.0); add(fx,crack(),4.42,1); add(fx,whoosh(1.0),4.7,.8)
for i in range(9): add(fx,crack(),5.75+i*.13+.02*(i%3),.7*.9**i,(-.4,.4)[i%2]); 
for i,f in enumerate((784,1046,1568)): add(fx,ding(f,.5),7.0+i*.18,.6)
add(fx,boom(),7.45,.5)
for i in range(6): add(fx,ding(392*2**(i*2/12),.3),8.05+i*.27,.55); add(fx,boom(),8.05+i*.27,.25+.1*i)
for i in range(3): add(fx,crack(),10.05+i*.27,1.1); add(fx,boom(),10.05+i*.27,.4)
add(fx,riser(.5),10.5,.5); add(fx,boom(),11.05,1.0); add(fx,riser(.7),11.12,.6); add(fx,boom(),11.86,1.0)
for i,f in enumerate((1046,1318,1568,2093,2637)): add(fx,ding(f,.7),12.35+i*.06,.5)
for i in range(10): add(fx,shot(.5),13.25+i*.2,.45); add(fx,ding(660*2**(i/12),.1),13.3+i*.2,.35)
for i in range(4): add(fx,whoosh(.25),15.12+i*1.2,.7); add(fx,crack(),15.5+i*1.2,.7); add(fx,coin(),15.55+i*1.2,.5); add(fx,coin(),15.95+i*1.2,.5)
add(fx,shot(),19.95,1.1)
for i in range(18): add(fx,whoosh(.42),19.95+i*.4,.75,(-.5,.5)[i%2]); add(fx,ding(523*2**(i/12),.18),20.05+i*.4,.3)
add(fx,boom(),27.1,1.0)
for q in(.25,.5,.75,.95,1.1,1.2): add(fx,shot(.8),27.2+q-.1,.5); add(fx,crack(),27.2+q,.5)
for i in range(9): add(fx,coin(),28.85+i*.17,.42,(-.4,.4)[i%2])
for i in range(18): add(fx,tick(),30.65+i*.055,.9)
add(fx,boom(),31.85,.7); add(fx,ding(1568,.8),31.87,.6); add(fx,ding(2093,.9),32.15,.5)
N=int(33.4*SR)
ir=rng.standard_normal((int(.9*SR),2))*np.exp(-np.arange(int(.9*SR))/SR*6)[:,None]; wet=np.stack([fftconvolve(flt(fx[:,c],500,'high'),ir[:,c])[:len(fx)] for c in(0,1)],1); wet*=.16*np.abs(fx).max()/np.abs(wet).max()
duck=np.ones(len(mus))
for t0,g,d in((3.77,.4,.9),(11.05,.4,.75),(11.86,.5,.3)): i=int(t0*SR); n=int(d*SR); duck[i:i+n]=np.minimum(duck[i:i+n],np.linspace(g,1,n)**1)
m=mus*(env*duck)[:,None]*.62+fx[:len(mus)]*.62+wet; m=np.tanh(m*1.25)
m=m[:N]; e=np.ones(N); e[-int(.5*SR):]=np.linspace(1,0,int(.5*SR)); m=m*e[:,None]; m*=.93/np.abs(m).max()
w=wave.open('/tmp/film/a3.wav','wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((m*32767).astype('<i2').tobytes()); w.close()
