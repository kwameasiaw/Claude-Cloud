"""Bake a destination: circuit, terrain, splat, racing line, scatter."""
import numpy as np, json, os, sys, math, gzip, time
from PIL import Image
from scipy.ndimage import gaussian_filter1d, gaussian_filter, map_coordinates
from scipy.spatial import cKDTree
from scipy.optimize import lsq_linear
import scipy.sparse as sp
D=os.path.dirname(os.path.abspath(__file__)); N=2048; CELL=2.0; HALF=N*CELL/2; HR=900.0; HB=-60.0
def hsh(ix,iy,s):
    n=(ix.astype(np.int64)*374761393+iy.astype(np.int64)*668265263+s*1274126177)&0xffffffff; n=((n^(n>>13))*1274126177)&0xffffffff; return ((n^(n>>16))&0xffff)/65535.0
def perlin(x,y,s):
    xi=np.floor(x);yi=np.floor(y);fx=x-xi;fy=y-yi;u=fx**3*(fx*(fx*6-15)+10);v=fy**3*(fy*(fy*6-15)+10);r=0
    for dx in(0,1):
        for dy in(0,1):
            a=hsh(xi+dx,yi+dy,s)*2*np.pi;r=r+(np.cos(a)*(fx-dx)+np.sin(a)*(fy-dy))*(u if dx else 1-u)*(v if dy else 1-v)
    return r*1.5
def fbm(x,y,s,o=6,l=2.03,g=.5):
    r=0;a=1;f=1
    for i in range(o): r=r+a*perlin(x*f+i*17.3,y*f-i*9.1,s+i);a*=g;f*=l
    return r
def ridge(x,y,s,o=6,g=.5):
    r=0;a=1;f=1;w=1
    for i in range(o): n=(1-np.abs(perlin(x*f+i*7.7,y*f+i*3.1,s+i)))**2*w; r=r+a*n; w=np.clip(n*1.6,0,1);a*=g;f*=2.03
    return r
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
# ---- terrain functions (x east, y north) metres, valid at any distance ----
def h_riviera(x,y):
    co=-405+60*perlin(x/500,y*0+.3,5)+22*perlin(x/160,y*0+.7,6); d=y-co; hills=70+230*ss(200,2600,d)+(130*fbm(x/900,y/900,7)+60*ridge(x/500,y/500,9)-30)*ss(-20,900,d)
    cliff=ss(-14,26,d)*.55+ss(0,240,d)*.45; return -26+cliff*(26+28+hills*ss(40,1500,d))+4*fbm(x/60,y/60,11,4)*ss(5,60,d)+60*ss(4000,9000,d)*ridge(x/3000,y/3000,3)*8
def h_alps(x,y):
    r=np.hypot(x,y*1.15); v=ss(500,3200,r); return 60+35*fbm(x/700,y/700,21)+v*(420*ridge(x/1500,y/1500,23,7)+120)+90*ss(200,1200,r)*(fbm(x/420,y/420,25)+.3)+ss(3000,9000,r)*1500*ridge(x/5200+3,y/5200,27,7)
def h_tokyo(x,y): return 6+3*fbm(x/500,y/500,31,3)-22*ss(-1250,-1330,y+60*perlin(x/500,y*0,33))+ss(9000,14000,np.hypot(x,y))*700*ridge(x/6000,y/6000,35)*ss(-2000,3000,y)
def h_desert(x,y):
    w=60*perlin(x/500,y/500,41);u=(x*.8+y*.6+w)/230;t=u-np.floor(u);dune=np.where(t<.72,(t/.72)**1.6,((1-t)/.28)**1.2);dn=dune*(12+16*(perlin(x/700,y/700,42)+.6).clip(0,2)); m=ss(.18,.32,fbm(x/1300+4,y/1300,44,4))
    r=np.hypot(x,y);return 20+dn*(1-m*.8)+14*fbm(x/900,y/900,45,3)+m*(90+30*fbm(x/200,y/200,47,4))*ss(300,1100,r)+ss(4500,10000,r)*420*ridge(x/4200,y/4200,48)*ss(1500,-3000,x)
def h_iceland(x,y):
    r=np.hypot(x,y);co=x+1650+120*perlin(x*0,y/500,51);l=ss(-30,60,co);return -14+l*(26+30*(fbm(x/600,y/600,52)+.4)+9*ridge(x/90,y/90,54,4)+170*ss(500,2600,r)*ridge(x/1300,y/1300,56,6))+ss(3500,9000,r)*l*900*ridge(x/4600,y/4600,57,7)+l*950*np.exp(-((x-5200)**2+(y-4200)**2)/2/1500**2)-l*230*np.exp(-((x-5200)**2+(y-4200)**2)/2/330**2)
def h_fuji(x,y):
    r=np.hypot(x,y);f=np.hypot(x+3000,y-8200);lake=np.exp(-(((x+250)/420)**2+((y-250)/300)**2)**2);cone=2700*np.exp(-f/2300)*(1+.03*fbm(x/900,y/900,66))+0;return 24+22*fbm(x/600,y/600,61)+90*ss(700,2600,r)*(fbm(x/900,y/900,63)+.45)-34*lake+np.minimum(cone,2050)*ss(2500,5500,r+ (y>2000)*2000)+ss(5000,11000,r)*260*ridge(x/3000,y/3000,65)
W={
'riviera':dict(h=h_riviera,L=4700,w=12.0,sea=-14,pts=[(-700,-330),(-250,-350),(150,-470),(420,-360),(640,-430),(1000,-400),(1180,-260),(1080,-100),(760,-60),(660,60),(760,200),(1040,260),(1120,460),(960,640),(640,560),(420,640),(300,860),(60,900),(-60,720),(60,480),(-60,300),(-340,340),(-480,560),(-720,600),(-820,400),(-700,180),(-900,20),(-1160,-60),(-1180,-260),(-1000,-330)]),
'alps':dict(h=h_alps,L=5000,w=11.5,sea=None,pts=[(-200,-640),(300,-650),(800,-600),(1000,-400),(900,-180),(560,-130),(400,-20),(520,110),(900,150),(1050,300),(920,460),(560,440),(240,360),(80,520),(180,760),(40,960),(-220,900),(-300,640),(-260,300),(-420,120),(-760,140),(-960,-40),(-960,-420),(-700,-640)]),
'tokyo':dict(h=h_tokyo,L=4500,w=13.0,sea=-6,pts=[(-300,-700),(400,-700),(900,-700),(965,-635),(960,-300),(895,-240),(560,-240),(500,-180),(500,180),(565,245),(900,250),(965,320),(960,700),(880,780),(300,780),(230,700),(230,420),(160,350),(-200,350),(-280,420),(-280,700),(-360,780),(-800,780),(-880,700),(-880,-300),(-860,-620),(-780,-700)]),
'desert':dict(h=h_desert,L=5300,w=13.0,sea=None,pts=[(-300,-600),(260,-610),(760,-680),(1140,-480),(1180,-80),(1000,80),(700,-40),(420,-60),(300,100),(480,300),(900,420),(960,640),(760,800),(340,720),(80,560),(-140,700),(-160,960),(-420,1060),(-700,900),(-640,600),(-820,360),(-700,60),(-860,-160),(-1120,-300),(-1060,-560),(-740,-620)]),
'iceland':dict(h=h_iceland,L=4900,w=11.5,sea=-9,pts=[(-420,-500),(100,-520),(520,-460),(820,-640),(1140,-460),(1080,-120),(760,60),(840,380),(1080,640),(860,920),(480,820),(380,520),(200,400),(20,520),(40,820),(-140,980),(-460,900),(-620,640),(-480,360),(-620,80),(-1000,-40),(-1080,-360),(-800,-500)]),
'sakura':dict(h=h_fuji,L=4600,w=11.5,sea=3.0,pts=[(-250,-620),(260,-630),(640,-540),(700,-280),(960,-140),(1120,140),(940,420),(640,380),(520,620),(700,860),(480,1060),(120,960),(-120,760),(-420,860),(-760,760),(-960,460),(-860,120),(-1010,-160),(-900,-460),(-620,-600)])}
def closed_curve(P,L):
    P=np.array(P,float);n=len(P);Q=np.vstack([P,P[:1]]);from scipy.interpolate import CubicSpline
    t=np.concatenate([[0],np.cumsum(np.sqrt(np.linalg.norm(np.diff(Q,axis=0),axis=1)))]);c=CubicSpline(t,Q,bc_type='periodic');u=np.linspace(0,t[-1],20001);q=c(u)
    for _ in range(2):
        d=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(q,axis=0),axis=1))]);k=L/d[-1];q=q*k;d=d*k;s=np.linspace(0,d[-1],20001);q=np.stack([np.interp(s,d,q[:,i]) for i in(0,1)],1)
    return q
def track(name,c):
    q=closed_curve(c['pts'],c['L']);n=int(round(c['L']/2));d=np.linspace(0,1,len(q));C=np.stack([np.interp(np.arange(n)/n,d,q[:,i]) for i in(0,1)],1)
    # straighten the gate zone: blend towards chord for +-140 m round s=0
    for it in range(2): C=gaussian_filter1d(C,2,axis=0,mode='wrap')
    g=95;idx=np.arange(-g-60,g+61);a=C[-g];b=C[g];tt=(idx+g)/(2*g);line=a+(b-a)*tt[:,None];w=1-ss(g-45,g+20,np.abs(idx));C[idx]=C[idx]*(1-w[:,None])+line*w[:,None]
    for it in range(4):
        C2=gaussian_filter1d(C,3 if name!='tokyo' else 2.2,axis=0,mode='wrap');w=np.ones(n);w[np.arange(-60,61)]=0;w=gaussian_filter1d(w,8,mode='wrap');C=C+(C2-C)*w[:,None]
    # re-space
    cl=np.vstack([C,C[:1]]);s=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(cl,axis=0),axis=1))]);n=int(round(s[-1]/2));u=np.arange(n)*s[-1]/n;C=np.stack([np.interp(u,s,cl[:,i]) for i in(0,1)],1);step=s[-1]/n
    T=(np.roll(C,-1,0)-np.roll(C,1,0));T/=np.linalg.norm(T,axis=1,keepdims=True);R=np.stack([T[:,1],-T[:,0]],1) # right-hand normal
    th=np.unwrap(np.arctan2(T[:,1],T[:,0]));k=gaussian_filter1d((np.roll(th,-1)-np.roll(th,1)+np.pi)%(2*np.pi)-np.pi,3,mode='wrap')/(2*step)
    H=c['h'](C[:,0],C[:,1]);H=gaussian_filter1d(H,55,mode='wrap')
    if c['sea'] is not None:H=np.maximum(H,c['sea']+7)
    i=np.arange(-190,191);w=1-ss(75,190,np.abs(i));H[i]=H[i]*(1-w)+H[0]*w;fz=np.ones(n);fz[np.arange(-75,76)]=0
    for _ in range(6000):
        g=np.roll(H,-1)-H;ov=np.clip(np.abs(g)-.062*step,0,None)*np.sign(g)*.45;H=H+(ov-np.roll(ov,1))*fz
    H=gaussian_filter1d(H,10,mode='wrap'); H[np.arange(-62,63)]=H[0]
    bank=np.clip(gaussian_filter1d(k,14,mode='wrap')*6.0,-.085,.085);i=np.arange(-130,131);bank[i]*=ss(70,125,np.abs(i))
    hw=c['w']/2;out=gaussian_filter1d(np.clip(np.abs(k)*110,0,1),18,mode='wrap')
    bl=hw+2.2+np.where(k<0,9*out,1.5*out);br=hw+2.2+np.where(k>0,9*out,1.5*out)   # k>0 = left turn: outside is right
    if name=='tokyo': bl=hw+1.6+(bl-hw-2.2)*.35;br=hw+1.6+(br-hw-2.2)*.35
    bl=gaussian_filter1d(bl,12,mode='wrap');br=gaussian_filter1d(br,12,mode='wrap')
    i=np.arange(-130,131);w=1-ss(85,125,np.abs(i));bl[i]=bl[i]*(1-w)+(6.5+1.2)*w;br[i]=br[i]*(1-w)+(6.5+1.2)*w;wd=np.full(n,c['w']);wd[i]=wd[i]*(1-w)+13*w
    # min-curvature racing line
    D2=sp.diags([1.,-2.,1.],[-1,0,1],shape=(n,n)).tolil();D2[0,n-1]=1;D2[n-1,0]=1;D2=D2.tocsr();A=sp.vstack([D2@sp.diags(R[:,0]),D2@sp.diags(R[:,1]),sp.identity(n)*.0006]);b=np.concatenate([-D2@C[:,0],-D2@C[:,1],np.zeros(n)]);lim=wd/2-1.5
    ln=lsq_linear(A,b,(-lim,lim),lsmr_tol='auto',max_iter=60).x;ln=gaussian_filter1d(ln,5,mode='wrap');Pl=C+R*ln[:,None]
    a=np.roll(Pl,-3,0)-Pl;e=Pl-np.roll(Pl,3,0);kl=((np.arctan2(a[:,1],a[:,0])-np.arctan2(e[:,1],e[:,0])+np.pi)%(2*np.pi)-np.pi)/((np.linalg.norm(a,axis=1)+np.linalg.norm(e,axis=1))/2);kl=gaussian_filter1d(kl,4,mode='wrap')
    return dict(C=C,T=T,R=R,H=H,bank=bank,wd=wd,bl=bl,br=br,ln=ln,kl=kl,k=k,step=step,n=n,hw=hw)
def bake(name):
    t0=time.time();c=W[name];K=track(name,c);n=K['n'];g=(np.arange(N)-N/2)*CELL;X,Y=np.meshgrid(g,-g) # row 0 = north -> godot z=-y grows with row
    B=c['h'](X,Y);tree=cKDTree(K['C']);d,i=tree.query(np.stack([X.ravel(),Y.ravel()],1),distance_upper_bound=420,workers=4);far=i>=n;i[far]=0;d=d.reshape(N,N);i=i.reshape(N,N);d=np.where(np.isinf(d),420,d)
    off=((X-K['C'][i,0])*K['R'][i,0]+(Y-K['C'][i,1])*K['R'][i,1]);along=((X-K['C'][i,0])*K['T'][i,0]+(Y-K['C'][i,1])*K['T'][i,1]);grade=(np.roll(K['H'],-1)-np.roll(K['H'],1))/(2*K['step'])
    bar=np.where(off>0,K['br'][i],K['bl'][i]);inner=bar+3.0;rh=K['H'][i]+grade[i]*along+np.clip(off,-inner,inner)*-K['bank'][i]*-1*np.sign(1) # +off right; bank>0 (left turn) raises right side
    delta=np.abs(B-rh);reach=8+delta*1.35;w=1-ss(0,1,(d-inner)/np.maximum(reach,1)); w=np.where(d>415,0,w);HT=B*(1-w)+(rh-.12)*w;HT=np.where(d<inner-1,rh-.45,HT)
    gx=np.gradient(HT,CELL,axis=1);gy=np.gradient(HT,CELL,axis=0);slope=np.hypot(gx,gy);ao=np.clip(1+(HT-gaussian_filter(HT,9))*-.0+(gaussian_filter(HT,6)-HT)*-.06,.45,1)
    k=1/np.sqrt(1+gx**2+gy**2);NM=np.stack([-gx*k*.5+.5,-gy*k*.5+.5,ao],-1)
    n1=fbm(X/160,Y/160,71,5);n2=fbm(X/34,Y/34,73,4);var=np.clip(.5+.9*n1+.45*n2,0,1);rock=ss(.55,.95,slope+.22*n2);shoulder=(1-ss(1.5,7+3*n2,d-bar))*ss(-20,0,d-bar+20)
    if name=='alps':var=np.clip(ss(300,430,HT+90*n1+30*n2)+0*var,0,1);rock=ss(.75,1.15,slope+.2*n2)
    if name=='desert':rock=ss(.70,1.05,slope+.15*n2)
    if name=='iceland':var=np.clip(ss(-.1,.35,n1+.5*n2),0,1);rock=ss(.5,.8,slope+.3*n2)
    if name=='riviera':rock=np.maximum(ss(.62,1.0,slope+.2*n2),ss(6,-6,HT))
    SP=np.stack([var,rock,np.clip(shoulder,0,1)],-1); o=D+'/../game/assets/worlds/'+name
    hq=np.round((HT-HB)/HR*65535/3)*3;open(o+'_h.bin','wb').write(gzip.compress(np.clip(hq,0,65535).astype('<u2').tobytes(),7))
    Image.fromarray((NM*255+.5).clip(0,255).astype(np.uint8)).save(o+'_n.webp',quality=88);Image.fromarray((SP*255).clip(0,255).astype(np.uint8)).resize((1024,1024),Image.LANCZOS).save(o+'_s.webp',quality=88)
    # far terrain 384^2 @ 96 m
    M=384;fg=(np.arange(M)-M/2+.5)*96.;FX,FY=np.meshgrid(fg,-fg);FH=c['h'](FX,FY);rin=np.maximum(np.abs(FX),np.abs(FY));FH=np.where(rin<HALF-60,np.minimum(FH,0)-60 if c['sea'] is None else -60,FH-3);open(o+'_f.bin','wb').write(gzip.compress(FH.astype('<f4').tobytes(),7))
    TR=np.stack([K['C'][:,0],K['H'],-K['C'][:,1],K['bank'],K['wd'],K['bl'],K['br'],K['ln'],K['kl'],K['k']],1).astype('<f4');open(o+'_t.bin','wb').write(TR.tobytes())
    # ---- scatter ----
    rg=np.random.default_rng(abs(hash(name))%1000 if 0 else sum(map(ord,name)));smp=lambda A,x,y:map_coordinates(A,[(HALF-y)/CELL,(x+HALF)/CELL],order=1);S={}
    def put(kind,x,y,sc,rot=None,z=None,ex=None):
        z=smp(HT,x,y) if z is None else z;rot=rg.uniform(0,2*np.pi,len(x)) if rot is None else rot;a=np.stack([x,z,-y,sc,rot]+([] if ex is None else list(ex)),1).astype('<f4');S.setdefault(kind,[]).append(a)
    def scat(num,dens,dmin,dmax,smax,hmin=-1e9,hmax=1e9,power=1.6):
        j=rg.integers(0,n,num*6);sd=rg.choice([-1,1],num*6);r=np.where(sd>0,K['br'][j],K['bl'][j])+dmin+(dmax-dmin)*rg.random(num*6)**power;x=K['C'][j,0]+K['R'][j,0]*sd*r+rg.normal(0,6,num*6);y=K['C'][j,1]+K['R'][j,1]*sd*r+rg.normal(0,6,num*6)
        ok=(np.abs(x)<HALF-10)&(np.abs(y)<HALF-10);x=x[ok];y=y[ok];dd=smp(d,x,y);bb=smp(gaussian_filter(bar.astype(np.float32),2),x,y);z=smp(HT,x,y);s=smp(slope,x,y);ok=(dd>bb+dmin*.8)&(s<smax)&(z>hmin)&(z<hmax)&(rg.random(len(x))<dens(x,y));x=x[ok][:num];y=y[ok][:num];return x,y
    cl=lambda sc,sd,t0,t1:lambda x,y:ss(t0,t1,fbm(x/sc,y/sc,sd,3));u=lambda a,b,m:rg.uniform(a,b,m);one=lambda x,y:np.ones(len(x));sea=(c['sea'] if c['sea'] is not None else -1e9)
    if name=='riviera':
        for kd,m,a,b,f in(('cypress',1500,.7,1.15,cl(140,81,-.1,.3)),('olive',2400,.7,1.25,cl(180,83,-.2,.3)),('oak2',1300,.6,1.0,cl(200,85,-.1,.4)),('palm',420,.8,1.1,cl(160,87,0,.3))):
            x,y=scat(m,f,3.5 if kd!='palm' else 2.5,420 if kd!='palm' else 60,.75,sea+14);put(kd,x,y,u(a,b,len(x)))
        x,y=scat(900,one,2.5,300,3,-10);put('rock',x,y,u(.4,2.2,len(x))**1.4)
        x,y=scat(420,cl(260,89,.0,.25),16,520,.45,sea+16,power=1.1);put('villa',x,y,u(.8,1.25,len(x)),ex=(u(0,1,len(x)),))
    if name=='alps':
        for kd,m in(('pine',6500),('pine2',4200)):
            x,y=scat(m,cl(170,81,-.32,.12),4.5,700,.95,-1e9,430,power=1.5);put(kd,x,y,u(.75,1.35,len(x)))
        x,y=scat(1200,one,3,400,3);put('rock',x,y,u(.4,3.0,len(x))**1.3);x,y=scat(70,one,18,260,.35,hmax=330);put('chalet',x,y,u(.9,1.3,len(x)),ex=(u(0,1,len(x)),))
    if name=='sakura':
        j=np.arange(0,n,7);sd=np.where(rg.random(len(j))<.5,-1,1)
        for q in(-1,1):
            jj=np.arange(3*(q>0),n,6);jj=jj[ss(-.15,.1,perlin(jj/90.,jj*0+.5+q,91))>.4];r=np.where(q>0,K['br'][jj],K['bl'][jj])+rg.uniform(3.2,5.2,len(jj));x=K['C'][jj,0]+K['R'][jj,0]*q*r;y=K['C'][jj,1]+K['R'][jj,1]*q*r;ok=(smp(d,x,y)>8.5)&(smp(HT,x,y)>4)&(np.minimum(jj,n-jj)>70);put('sakura',x[ok],y[ok],u(.8,1.15,ok.sum()))
        for kd,m,f in(('sakura',1500,cl(150,81,-.05,.25)),('pine2',2600,cl(180,83,-.05,.25)),('oak',2000,cl(190,85,0,.3)),('autumn',160,cl(200,87,.1,.4))):
            x,y=scat(m,f,7,560,.8,5);put(kd,x,y,u(.7,1.2,len(x)))
        x,y=scat(600,one,3,300,3,3);put('rock',x,y,u(.3,1.6,len(x)));x,y=scat(120,cl(200,89,0,.2),16,420,.3,6);put('minka',x,y,u(.9,1.2,len(x)),ex=(u(0,1,len(x)),))
    if name=='desert':
        x,y=scat(420,cl(130,81,.05,.3),3,90,.4);put('palm',x,y,u(.8,1.2,len(x)));x,y=scat(300,cl(130,81,.05,.3),3,80,.4);put('palm2',x,y,u(.7,1.1,len(x)));x,y=scat(1500,one,2.5,500,3);put('rock',x,y,u(.3,2.6,len(x))**1.3)
        # skyline cluster to the north east
        m=150;a=rg.normal(0,1,m);b=rg.normal(0,1,m);x=2600+a*620;y=1700+b*560;hh=(60+260*np.exp(-(a*a+b*b)*.9))*rg.uniform(.55,1.25,m);put('tower',x,y,hh,z=np.full(m,8.),rot=rg.integers(0,4,m)*np.pi/2+.4,ex=(u(26,52,m),u(26,52,m),u(0,1,m)))
        S.setdefault('burj',[]).append(np.array([[2600,8,-1700,1,0]],'<f4'))
    if name=='iceland':
        x,y=scat(4200,cl(90,81,-.3,.1),1.6,420,3,-6);put('rock',x,y,u(.3,2.6,len(x))**1.5);x,y=scat(46,one,20,380,.35,4);put('chalet',x,y,u(.7,1.0,len(x)),ex=(u(0,1,len(x)),))
    if name=='tokyo':
        bx=[]
        for q in(-1,1):
            s=0.
            while s<n*K['step']-10:
                wf=rg.uniform(16,34);j=int((s+wf/2)/K['step'])%n;dep=rg.uniform(16,26);r=(K['br'][j] if q>0 else K['bl'][j])+4.5+dep/2+2.2;x=K['C'][j]+K['R'][j]*q*r;s+=wf+rg.uniform(.3,2.0)
                cs=[x+K['T'][j]*a*wf/2+K['R'][j]*b*dep/2 for a in(-1,0,1) for b in(-1,0,1)];dm=min(smp(d,np.array([p[0]]),np.array([p[1]]))[0]-smp(bar,np.array([p[0]]),np.array([p[1]]))[0] for p in cs)
                if dm<2.5 or min(j,n-j)*2<150 or any((x[0]-e[0])**2+(x[1]-e[1])**2<((max(wf,dep)+max(e[3],e[4]))*.46)**2 for e in bx[-400:]):continue
                bx.append((x[0],x[1],rg.choice([rg.uniform(14,36),rg.uniform(30,80),rg.uniform(70,170)],p=[.42,.40,.18]),wf,dep,math.atan2(-K['T'][j][1],K['T'][j][0]) if 0 else math.atan2(K['T'][j][1],K['T'][j][0])))
        e=np.array(bx);put('tower',e[:,0],e[:,1],e[:,2],rot=e[:,5],z=smp(HT,e[:,0],e[:,1])-1,ex=(e[:,3],e[:,4],u(0,1,len(e))))
        gx_,gy_=np.meshgrid(np.arange(-1900,1900,44.),np.arange(-1150,1950,44.));x=gx_.ravel()+u(-5,5,gx_.size);y=gy_.ravel()+u(-5,5,gx_.size);ok=(smp(d,x,y)>62)&(rg.random(len(x))<.86);x=x[ok];y=y[ok];hh=rg.uniform(14,60,len(x))+150*(rg.random(len(x))**5)*(1.5*np.exp(-((x-200)**2+(y-150)**2)/9e5)+.35)
        put('tower',x,y,hh,rot=np.zeros(len(x)),ex=(u(20,33,len(x)),u(20,33,len(x)),u(0,1,len(x))));S['tokyotower']=[np.array([[120,8,-60,1,0]],'<f4')]
        jj=np.arange(0,n,9)
        for q in(-1,1):
            r=np.where(q>0,K['br'][jj],K['bl'][jj])+2.2;x=K['C'][jj,0]+K['R'][jj,0]*q*r;y=K['C'][jj,1]+K['R'][jj,1]*q*r;ok=(np.minimum(jj,n-jj)>75)&(rg.random(len(jj))<.5);put('oak2',x[ok],y[ok],u(.55,.75,ok.sum()))
    man={};buf=b''
    for kd,v in S.items():
        a=np.concatenate(v);man[kd]=[len(buf)//4,len(a),a.shape[1]];buf+=a.tobytes()
    open(o+'_o.bin','wb').write(buf);R_=1/np.maximum(np.abs(K['kl']),1e-6)
    json.dump(dict(n=n,step=K['step'],hr=HR,hb=HB,cell=CELL,size=N,sea=c['sea'],far_n=M,far_cell=96.,objects=man),open(o+'.json','w'))
    im=np.stack([(HT-HT.min())/(np.percentile(HT,99.5)-HT.min())*200]*3,-1).clip(0,255).astype(np.uint8);im[...,0]=np.maximum(im[...,0],np.where(d<bar,255,0));im[...,2]=np.maximum(im[...,2],np.where(rock>.5,150,0));im[...,1]=np.where(var>.6,np.maximum(im[...,1],120),im[...,1])
    if c['sea'] is not None:im[HT<c['sea']]=(20,60,160)
    Image.fromarray(im).resize((640,640)).save(f'/tmp/claude-0/s/091776857020/scratchpad/w_{name}.png');print(name,'n',n,'len',round(n*K['step']),'minR line',round(R_.min()),'H',round(K['H'].min()),round(K['H'].max()),'grade',round(float(np.abs(grade).max()),3),{k:v[1] for k,v in man.items()},round(time.time()-t0),'s',flush=True)
if __name__=="__main__":
    for w in(sys.argv[1:] or W): bake(w)
