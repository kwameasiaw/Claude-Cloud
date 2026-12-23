"""Paint leaf-cluster / frond / needle cards at 4x and downsample; also grass tufts."""
import numpy as np, os, math
from PIL import Image, ImageDraw, ImageFilter
out=os.path.join(os.path.dirname(__file__),'../game/assets/tex/'); R=np.random.default_rng(4); S=2048
def leaf(d,x,y,L,W,a,col,tip=1.0):
    c,s=math.cos(a),math.sin(a); t=np.linspace(0,1,9); w=W*np.sin(np.pi*t**.8)**tip; P=[(x+c*L*u-s*v,y+s*L*u+c*v) for u,v in zip(t,w)]+[(x+c*L*u+s*v,y+s*L*u-c*v) for u,v in zip(t[::-1],w[::-1])]
    d.polygon(P,fill=col); d.line([(x,y),(x+c*L*.95,y+s*L*.95)],fill=tuple(min(255,int(k*1.25)) for k in col[:3])+(255,),width=2)
def shade(c,k): return tuple(int(max(0,min(255,v*k))) for v in c)+(255,)
def fin(im,name,sz=1024):
    a=np.asarray(im).astype(np.float32); al=a[...,3:]/255; rgb=a[...,:3]
    # bleed colour into the transparent area to avoid dark fringes
    b=Image.fromarray((np.dstack([rgb*al,al*255])).astype(np.uint8)); acc=np.zeros_like(rgb); wt=np.zeros(al.shape,np.float32)+1e-3
    for r in(4,16,64,200):
        q=np.asarray(b.filter(ImageFilter.GaussianBlur(r))).astype(np.float32); acc=np.where(wt>.05,acc,q[...,:3]/np.maximum(q[...,3:]/255,1e-3)); wt=np.maximum(wt,q[...,3:]/255)
    o=np.dstack([np.clip(np.where(al>.5,rgb,acc),0,255),a[...,3:]]).astype(np.uint8)
    Image.fromarray(o).resize((sz,sz),Image.LANCZOS).save(out+name+'.webp',quality=90,exact=True)
def cluster(name,cols,L,W,n,tip=1.0,twig=(70,55,38),blossom=False):
    im=Image.new('RGBA',(S,S),(0,0,0,0)); d=ImageDraw.Draw(im); tips=[]
    for i in range(15):
        a=R.uniform(-math.pi,0)*.92-.04*math.pi; r=R.uniform(.5,.88)*S*.5; x0,y0=S/2,S*.62; x1,y1=x0+math.cos(a)*r,y0+math.sin(a)*r*1.05+S*.10*R.uniform(-.5,1.2)
        d.line([(x0,y0),((x0+x1)/2+R.uniform(-60,60),(y0+y1)/2),(x1,y1)],fill=twig+(255,),width=10)
        for t in np.linspace(.15,1.05,n//15): tips.append((x0+(x1-x0)*t,y0+(y1-y0)*t,a))
    for a in np.linspace(0,2*np.pi,10): tips+= [(S/2+math.cos(a)*S*R.uniform(.05,.36),S*.55+math.sin(a)*S*R.uniform(.05,.33),a) for _ in range(n//40)]
    R.shuffle(tips); m=len(tips)
    for i,(x,y,a) in enumerate(tips):
        k=.45+.65*i/m
        for _ in range(3): 
            c=cols[R.integers(len(cols))]; xx,yy=x+R.normal(0,45),y+R.normal(0,45)
            if blossom:
                rr=L*R.uniform(.7,1.2); 
                for q in range(5): leaf(d,xx,yy,rr,rr*.42,q*2*math.pi/5+a,shade(c,k*R.uniform(.9,1.1)),.6)
                d.ellipse([xx-7,yy-7,xx+7,yy+7],fill=shade((200,90,110),k))
            else: leaf(d,xx,yy,L*R.uniform(.7,1.25),W*R.uniform(.8,1.2),a+R.normal(0,.9),shade(c,k*R.uniform(.85,1.15)),tip)
    fin(im,name)
cluster('leaf_broad',[(82,112,40),(96,124,46),(70,98,36),(112,132,52)],120,34,420)
cluster('leaf_autumn',[(196,96,28),(214,138,36),(168,62,24),(150,120,44)],120,36,420)
cluster('leaf_sakura',[(250,205,216),(244,184,200),(255,226,232),(238,170,190)],58,20,420,blossom=True)
cluster('leaf_olive',[(116,126,88),(98,112,74),(136,142,104)],110,15,460)
# conifer branch: main stem + drooping side twigs with needles
def conifer(name,cols):
    im=Image.new('RGBA',(S,S),(0,0,0,0)); d=ImageDraw.Draw(im); d.line([(S/2,S-10),(S/2,60)],fill=(78,60,42,255),width=16); T=[]
    for t in np.linspace(.03,.97,30):
        for sg in(-1,1):
            y=S-20-t*(S-90); L=(1-t)**.75*S*.46+50; a=-(.35+.25*t); T.append((S/2,y,L*R.uniform(.85,1.08),sg,a,t))
    R.shuffle(T)
    for i,(x,y,L,sg,a,t) in enumerate(T):
        k=.55+.6*i/len(T); n=int(L/7); px,py=x,y; ang=a
        for j in range(n):
            u=j/n; ang=a+u*.45; nx,ny=px+sg*math.cos(ang)*7,py+math.sin(ang)*7; d.line([(px,py),(nx,ny)],fill=shade((86,66,44),k),width=6)
            for q in(-1,1):
                na=ang+q*R.uniform(.5,1.0); l=R.uniform(34,58)*(1-.4*u); c=cols[R.integers(len(cols))]; d.line([(nx,ny),(nx+sg*math.cos(na)*l,ny+math.sin(na)*l)],fill=shade(c,k*(.8+.5*u)*R.uniform(.85,1.15)),width=5)
            px,py=nx,ny
    fin(im,name)
conifer('leaf_conifer',[(46,74,42),(54,86,48),(38,64,40),(66,96,52)]); conifer('leaf_cypress',[(40,62,32),(52,76,38),(34,52,30)])
# palm frond: separate, drooping leaflets with daylight between them
im=Image.new('RGBA',(S,S),(0,0,0,0)); d=ImageDraw.Draw(im); 
for j in range(46):
    t=j/46
    for sg in(-1,1):
        y=S-60-t*(S-150)+R.uniform(-8,8); L=math.sin(math.pi*min(1,t*.90+.12))**.55*S*.44*R.uniform(.88,1.06); a=-(.42+.62*t)+R.normal(0,.07); x=S/2; c,s=math.cos(a)*sg,math.sin(a); k=R.uniform(.70,1.2); w=13*(1-.35*t); dr=L*R.uniform(.10,.26)
        U=np.linspace(0,1,9); W=w*np.sin(np.pi*np.minimum(1,U*.86+.14))**.7; P=[(x+c*L*u,y+s*L*u+dr*u*u-v) for u,v in zip(U,W)]+[(x+c*L*u,y+s*L*u+dr*u*u+v) for u,v in zip(U[::-1],W[::-1])]
        d.polygon(P,fill=shade((92,116,50) if R.random()>.06 else (150,132,74),k)); d.line([(x+c*L*u,y+s*L*u+dr*u*u) for u in U],fill=shade((132,150,78),k),width=3)
d.line([(S/2,S),(S/2,60)],fill=(150,138,84,255),width=16); fin(im,'leaf_palm')
# grass tufts
def tuft(name,cols,seed=False):
    im=Image.new('RGBA',(S,S),(0,0,0,0)); d=ImageDraw.Draw(im); n=230
    for i in range(n):
        x=S*(.5+R.normal(0,.17)); h=S*R.uniform(.35,.93)*(1-.7*abs(x/S-.5)); b=R.normal(0,.16)*h+(x-S/2)*.35; k=.5+.6*i/n; c=cols[R.integers(len(cols))]; w=R.uniform(9,17); t=np.linspace(0,1,10)
        L=[(x+b*u*u-w*(1-u)**.7,S-h*u) for u in t]+[(x+b*u*u+w*(1-u)**.7,S-h*u) for u in t[::-1]]; d.polygon(L,fill=shade(c,k))
        if seed and R.random()<.3: d.ellipse([x+b-10,S-h-36,x+b+10,S-h+26],fill=shade((190,160,100),k))
    fin(im,name,512)
tuft('grass_green',[(86,112,42),(104,126,52),(74,98,38),(128,136,66)]); tuft('grass_dry',[(168,148,88),(148,130,72),(186,168,108),(122,118,58)],True)
