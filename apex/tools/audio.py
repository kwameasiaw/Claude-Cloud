# every sound in the game is synthesised here: engines, tyres, weather, impacts, UI, music
import numpy as np, soundfile as sf, os, sys
SR=44100; O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../game/assets/audio/'); os.makedirs(O,exist_ok=True); R=np.random.default_rng(11)
def wav(n,x,g=.9,ogg=False):
    x=np.asarray(x); x=x/np.abs(x).max()*g
    if not ogg: sf.write(O+n+'.wav',x,SR,subtype='PCM_16'); return
    with sf.SoundFile(O+n+'.ogg','w',SR,x.shape[1],format='OGG',subtype='VORBIS') as f:
        for i in range(0,len(x),4096): f.write(x[i:i+4096])
def filt(x,f): X=np.fft.rfft(x); fr=np.fft.rfftfreq(len(x),1/SR); return np.fft.irfft(X*f(fr),len(x))   # circular => loops stay seamless
def pk(fr,c,q,g): return g/np.sqrt(1+(q*(fr/c-c/np.maximum(fr,1e-3)))**2)
def bp(lo,hi,o=2): return lambda f:1/np.sqrt(1+(lo/np.maximum(f,1e-3))**(2*o))/np.sqrt(1+(f/hi)**(2*o))
# cyl, firing pattern bank (0/1), formants(Hz,Q,gain), pipe delays (ms), drive
ENG={'v8':(8,[0,1,0,1,0,1,0,1],[(150,1.4,1.),(390,2.2,.9),(860,2.4,.75),(1900,2,.45),(3600,2,.25)],[(4.1,-.55),(9.3,-.30)],2.4,.16),
'v10':(10,[0,1]*5,[(210,1.5,.7),(560,2.4,1.),(1250,2.6,.95),(2600,2.2,.6),(4800,2,.32)],[(2.9,-.60),(6.1,-.36)],2.8,.10),
'f6':(6,[0,0,0,1,1,1],[(120,1.3,1.),(300,2.,1.),(720,2.6,.6),(1700,2.4,.40),(3300,2,.22)],[(5.2,-.50),(8.8,-.36)],2.2,.24),
'v6':(6,[0,1]*3,[(170,1.5,.9),(470,2.2,1.),(1100,2.6,.85),(2300,2.2,.55),(4300,2,.34)],[(3.4,-.58),(7.4,-.34)],2.7,.14),
'w16':(16,[0,1,2,3]*4,[(85,1.2,1.2),(210,1.8,1.),(520,2.2,.65),(1300,2.2,.35),(2900,2,.20)],[(6.3,-.48),(11.0,-.30)],2.0,.20)}
RP=[1200,2600,4400,6400,8600]
def engine(kind,rpm,load):
    cyl,bank,forms,pipes,drv,uneven=ENG[kind]; cyc=120/rpm; nc=max(2,round(1.5/cyc)); N=int(round(nc*cyc*SR)); t=np.zeros(N); rg=np.random.default_rng(int(rpm)+cyl); ca=1+uneven*rg.normal(size=cyl); co=rg.normal(size=cyl)*.0016*cyc/.02
    x=np.zeros(N); yb=np.zeros(N)
    for c in range(nc):
        for k in range(cyl):
            p=((c+k/cyl)*cyc+co[k]*.35)*SR; a=ca[k]*(1+.07*rg.normal())*(1. if load else .55+.35*rg.random()); L=int(SR*.012); i0=int(p); u=(np.arange(L)-(p-i0))/SR; s=np.where(u>0,(1-np.exp(-u*9000))*np.exp(-u*(620 if load else 420))*a,0); s-=np.where(u>.0021,.42*np.exp(-(u-.0021)*520)*a,0)
            (x if bank[k]%2==0 else yb)[np.arange(i0,i0+L)%N]+=s
    fr=np.fft.rfftfreq(N,1/SR); lp=1/(1+(fr/(7500 if load else 2600))**2)
    def pipe(z,sc):
        H=np.ones_like(fr,dtype=complex)
        for d,g in pipes: H+=g*np.exp(-2j*np.pi*fr*d*sc/1000)/(1+(fr/2600)**2)
        F=(.30+(fr/(1500 if load else 3200)))/(1+(fr/7000)**2)+sum(pk(fr,c,q,g) for c,q,g in forms); return np.fft.irfft(np.fft.rfft(z)*H*F*lp,N)
    y=pipe(x,1.)+pipe(yb,1.13); y/=np.sqrt((y**2).mean()); n=filt(rg.normal(size=N),bp(500,5200)); env=np.abs(filt(y,lambda f:f<400)); y+=n/n.std()*(.10 if load else .05)*(.3+env*.5)*(rpm/8000)
    y=np.tanh(y*(.62*drv if load else .6)); y=filt(y,lambda f:1+(1.5 if load else .7)*bp(900,5200,1)(f)); g=filt(rg.normal(size=N),bp(1800,7000)); saw=((np.arange(N)/SR*rpm/60*cyl*1.5)%1-.5)*.05; y+=filt(saw,bp(700,6000))*(.8 if load else .5)*(rpm/7000)+g*.0
    if not load and rpm>2500:
        for _ in range(int(3*rpm/3000)): p=rg.integers(N); L=int(.035*SR); b=rg.normal(size=L)*np.exp(-np.arange(L)/SR*130); y[np.arange(p,p+L)%N]+=b*.16*rg.random()
    y=filt(y,lambda f:f/np.sqrt(f*f+45**2)); return y/np.sqrt((y**2).mean())
def engines():
    for k in ENG:
        for i,r in enumerate(RP):
            for l in (0,1): y=engine(k,r,l); y=np.clip(y*(.20 if l else .15),-.99,.99); sf.write(O+f'{k}_{i}_{l}.wav',y,SR,subtype='PCM_16')
def noise(s): return R.normal(size=int(s*SR))
def env(n,a,d): t=np.arange(n)/SR; return np.minimum(t/a,1)*np.exp(-t/d)
def fxs():
    wav('wind',filt(noise(4),lambda f:bp(90,900,1)(f)+.12*bp(1500,6000)(f)),.6); wav('roll',filt(noise(3),bp(70,700,1)),.6); wav('rain',filt(noise(4),lambda f:bp(900,9000,1)(f))+.8*filt(noise(4)*(R.random(4*SR)>.985),bp(1500,8000)),.5)
    n=2*SR; t=np.arange(n)/SR; fm=6*np.sin(2*np.pi*3*t)+4*np.sin(2*np.pi*7.5*t); ph=2*np.pi*(820*t)+fm*.8; sq=sum(np.sin(ph*h+h)*g for h,g in ((1,1),(1.5,.35),(2,.55),(3,.3),(4,.12))); am=.75+.25*filt(noise(2),lambda f:f<26)*9; nn=filt(noise(2),bp(700,3400)); wav('squeal',sq*np.clip(am,.2,1.4)*.6+nn/nn.std()*.7,.55)
    g=filt(noise(2),bp(200,4200,1))*(.4+np.abs(filt(noise(2),lambda f:f<38))*14); wav('gravel',g,.7); sc=filt(noise(1.5),lambda f:bp(300,7000,1)(f)+pk(f,1150,9,3)+pk(f,2730,12,2.4)+pk(f,4100,14,1.8)); wav('scrape',sc,.6)
    n=2*SR; t=np.arange(n)/SR; wh=sum(np.sin(2*np.pi*round(f)*t+R.random()*6)*g for f,g in ((2900,1),(2914,.6),(5800,.25)))+filt(noise(2),bp(2000,8000))*3; wav('turbo',wh,.4)
    n=int(.55*SR); t=np.arange(n)/SR; b=filt(R.normal(size=n),bp(1200,7500))*env(n,.012,.11)*(1+.5*np.sign(np.sin(2*np.pi*(34-22*t)*t))); wav('bov',b,.6)
    n=int(.16*SR); t=np.arange(n)/SR; wav('shift',filt(R.normal(size=n),bp(250,3000))*env(n,.001,.018)*3+np.sin(2*np.pi*95*t)*env(n,.002,.03),.7)
    for i in range(3):
        n=int(.9*SR); t=np.arange(n)/SR; y=filt(R.normal(size=n),bp(60,2600,1))*env(n,.001,.07)*7+np.sin(2*np.pi*(62+9*i)*t)*env(n,.002,.10)*1.4
        for f in R.uniform(500,5200,9): y+=np.sin(2*np.pi*f*t+R.random()*6)*env(n,.001,R.uniform(.03,.2))*.13
        for _ in range(14): p=R.integers(int(.4*SR)); m=int(.03*SR); y[p:p+m]+=R.normal(size=m)*env(m,.0005,.006)*.35
        wav(f'crash{i}',np.tanh(y*1.3),.9)
    for i in range(2):
        n=int(6.5*SR); t=np.arange(n)/SR; y=filt(R.normal(size=n),bp(28,190,1))*(np.exp(-t/2.1)*np.minimum(t/.05,1))*(1+1.4*np.abs(filt(R.normal(size=n),lambda f:f<5))*14)*3
        if i==0: m=int(.5*SR); y[:m]+=filt(R.normal(size=m),bp(300,6000,1))*env(m,.002,.09)*5
        wav(f'thunder{i}',np.tanh(y*1.4),.9)
    n=int(2.2*SR); t=np.arange(n)/SR; k=np.exp(-((t-.55)/.30)**2); ns=R.normal(size=n); y=filt(ns,bp(200,1600,1))*k*2+filt(ns,bp(2000,9000))*np.exp(-((t-.50)/.16)**2)*1.6; f=60+520*np.exp(-((t-.52)/.22)**2); y+=np.sin(2*np.pi*np.cumsum(f)/SR)*k*.7+np.sin(2*np.pi*46*t)*np.where(t>.5,np.exp(-(t-.5)/.5),0)*1.1
    for h,a in ((523,.12),(784,.10),(1046,.09),(1568,.06)): y+=np.sin(2*np.pi*h*t)*np.where(t>.5,np.exp(-(t-.5)/.6)*np.minimum((t-.5)/.02,1),0)*a*2
    wav('gate',np.tanh(y),.9)
    def tone(fs,d,dec): n=int(d*SR); t=np.arange(n)/SR; return sum(np.sin(2*np.pi*f*t)*g for f,g in fs)*np.minimum(t/.003,1)*np.exp(-t/dec)
    wav('beep',tone(((660,1),(1320,.35),(1980,.12)),.42,.16),.6); wav('go',tone(((990,1),(1980,.4),(1485,.5),(2970,.12)),1.1,.40),.7); wav('ui',tone(((1450,1),(2900,.3)),.06,.012),.35); wav('ok',np.concatenate([tone(((740,1),(1480,.3)),.07,.05),tone(((1110,1),(2220,.3)),.22,.07)]),.45); wav('back',np.concatenate([tone(((740,1),),.06,.05),tone(((494,1),),.16,.06)]),.4); wav('best',np.concatenate([tone(((f,1),(f*2,.35),(f*3,.1)),.10 if i<3 else .8,.12 if i<3 else .3) for i,f in enumerate((784,988,1175,1568))]),.55)
    n=3*SR; t=np.arange(n)/SR; y=np.sin(2*np.pi*50*t)*.6+np.sin(2*np.pi*100*t)*.3+filt(noise(3),bp(80,900))*2; wav('tunnel',y,.35)
# --- music -------------------------------------------------------------
def nf(m): return 440*2**((m-69)/12)
def saw(f,n,det=(0,),ph=None):
    t=np.arange(n)/SR; o=np.zeros(n)
    for d in det:
        q=(f*2**(d/1200)*t+R.random())%1; dt=f/SR; s=2*q-1; a=q<dt; s[a]-=(2*q[a]/dt-(q[a]/dt)**2-1); b=q>1-dt; u=(q[b]-1)/dt; s[b]-=(u*u+2*u+1); o+=s
    return o/len(det)
def lpf(x,fc,q=1.0):   # time-varying state-variable low-pass, block based
    from scipy.signal import lfilter
    fc=np.broadcast_to(np.asarray(fc,float),(len(x),)); y=np.zeros_like(x); zi=np.zeros(2); B=256
    for i in range(0,len(x),B):
        w=2*np.pi*min(fc[i],18000)/SR; al=np.sin(w)/(2*q); c=np.cos(w); b=np.array([(1-c)/2,1-c,(1-c)/2])/(1+al); a=np.array([1,-2*c/(1+al),(1-al)/(1+al)]); y[i:i+B],zi=lfilter(b,a,x[i:i+B],zi=zi)
    return y
def rev(x,s=2.4,m=.25):
    n=int(s*SR); t=np.arange(n)/SR; o=[]
    for c in range(2): ir=R.normal(size=n)*np.exp(-t*6.9/s); ir=filt(ir,bp(250,6500,1)); ir/=np.sqrt((ir**2).sum()); L=len(x)+n; F=1<<int(np.ceil(np.log2(L))); y=np.fft.irfft(np.fft.rfft(x if x.ndim==1 else x[:,c],F)*np.fft.rfft(ir,F),F)[:L]; y[:n]+=y[len(x):L]; o.append(y[:len(x)])
    return np.stack(o,1)*m
def song(name,bpm,prog,bars,mode):
    beat=60/bpm; bar=int(round(4*beat*SR)); N=bar*bars; st=beat/4*SR; dry=np.zeros((N,2)); wet=np.zeros((N,2)); duck=np.ones(N)
    def add(buf,x,p,g=1,pan=0): p=int(p)%N; i=np.arange(p,p+len(x))%N; buf[i,0]+=x*g*np.sqrt(.5-.5*pan)*1.41; buf[i,1]+=x*g*np.sqrt(.5+.5*pan)*1.41
    kn=int(.32*SR); kt=np.arange(kn)/SR; kick=np.sin(2*np.pi*(48*kt+ (170/34)*(1-np.exp(-34*kt))))*np.exp(-kt/.13); kick[:200]+=R.normal(size=200)*np.linspace(.4,0,200)
    sn=int(.26*SR); stt=np.arange(sn)/SR; snare=filt(R.normal(size=sn),bp(900,9000,1))*np.exp(-stt/.075)*1.3+np.sin(2*np.pi*190*stt)*np.exp(-stt/.05)*.6; hn=int(.07*SR); hat=filt(R.normal(size=hn),bp(7000,16000))*np.exp(-np.arange(hn)/SR/.016); on=int(.24*SR); oh=filt(R.normal(size=on),bp(6500,15000))*np.exp(-np.arange(on)/SR/.075)
    race=mode=='race'
    for b in range(bars):
        sec=b/bars; full=b>=bars//8; brk=(bars*5//8<=b<bars*6//8); root,ch=prog[(b//(1 if race else 2))%len(prog)]; p0=b*bar
        for k in range(4):
            if full and not brk or (not race and b>=4):
                p=p0+k*beat*SR
                if race or k in(0,2): add(dry,kick,p,.95); dn=int(.30*SR); i=np.arange(int(p),int(p)+dn)%N; duck[i]=np.minimum(duck[i],.30+.70*(np.arange(dn)/dn)**.8)
                if k%2==1: add(dry,snare,p,.50); add(wet,snare,p,.35)
        if b>=(bars//16):
            for k in range(16):
                if not brk or k%2==0: add(dry,hat,p0+k*st,(.20 if k%4 else .11)*(1 if race else .6),.25*(-1)**k)
            if race and full and not brk:
                for k in range(4): add(dry,oh,p0+(k*4+2)*st,.20)
        # bass
        if full or not race:
            for k in range(16 if race else 8):
                L=int(st*(1 if race else 2)*.92); m=root+(12 if race and k%8 in(3,6) else 0); x=saw(nf(m-12),L,(-7,7))*.7+np.sin(2*np.pi*nf(m-12)*np.arange(L)/SR)*.7; e=np.arange(L)/SR; x=lpf(x,(260+ (1900 if race else 700)*np.exp(-e/.07)*(.6+.8*sec)),1.3)*np.minimum(e/.003,1)*np.minimum((L-np.arange(L))/300,1); add(dry,x,p0+k*st*(1 if race else 2),.42 if not brk else .2)
        # pads
        L=bar; e=np.arange(L)/L
        for j,m in enumerate(ch): x=lpf(saw(nf(m),L,(-11,-4,4,11)),500+1500*(sec if race else .4)+500*np.sin(np.pi*e),.8)*np.minimum(np.arange(L)/2500,1)*np.minimum((L-np.arange(L))/2500,1); add(wet,x,p0,.22,(-.6,.6,-.2,.3)[j%4]); add(dry,x,p0,.07,(.6,-.6,.2,-.3)[j%4])
        # arp + lead
        seq=[0,1,2,3,2,1,3,2]
        for k in range(16):
            if race or k%2==0:
                m=ch[seq[(k+b)%8]%len(ch)]+12*(1+(k%4==3)); L=int(st*1.6); e=np.arange(L)/SR; x=lpf(saw(nf(m),L,(-5,5)),500+(1200+3800*sec)*np.exp(-e/.09),1.6)*np.exp(-e/.11)*np.minimum(e/.002,1); g=.16 if race else .13; add(dry,x,p0+k*st,g,.45*np.sin(k*1.9)); add(wet,x,p0+k*st,g*.9,-.45*np.sin(k*1.9)); add(dry,x,p0+(k+3)*st,g*.35,-.5*np.sin(k*1.9))
        if b>=bars//4 and not brk and (b//4)%2==1:
            mel=[(0,3,2),(3,3,3),(6,2,1),(8,3,2),(11,3,0),(14,2,1)]
            for s,l,j in mel: m=ch[j%len(ch)]+12; L=int(st*l); e=np.arange(L)/SR; x=lpf(saw(nf(m)*1.0,L,(-9,0,9)),2600,.9)*np.minimum(e/.01,1)*np.minimum((L-np.arange(L))/900,1); add(wet,x,p0+s*st,.26); add(dry,x,p0+s*st,.15)
    mix=dry*np.where(True,1,1)+rev(wet,2.8,.55); low=mix*duck[:,None]*.55+mix*.45; mix=np.tanh(low*1.15)*.9; wav(name,mix,.8,True)
if __name__=='__main__':
    a=sys.argv[1:] or ['eng','fx','m1','m2','m3']
    if 'eng' in a: engines()
    if 'fx' in a: fxs()
    A=[(45,[57,60,64,71]),(41,[57,60,65,67]),(48,[55,60,64,71]),(43,[55,59,62,69])]
    B=[(38,[57,62,65,69]),(46,[58,62,65,70]),(41,[57,60,65,72]),(36,[55,60,64,70])]; C=[(40,[55,59,64,67]),(48,[55,60,64,67]),(43,[55,59,62,67]),(38,[54,57,62,69])]
    if 'm1' in a: song('menu',96,A,16,'menu')
    if 'm2' in a: song('race1',128,B,40,'race')
    if 'm3' in a: song('race2',140,C,40,'race')
