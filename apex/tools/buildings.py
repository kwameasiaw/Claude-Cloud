"""Houses as real models: recessed windows, shutters, sills, balconies, corrugated pantile roofs with eaves and ridges, chimneys.
One surface per LOD; COLOR.r = material id/16, .g = ambient occlusion, .b = random per part. z up, metres, ground at z=0."""
import numpy as np, sys
sys.argv=[sys.argv[0]]+sys.argv[1:]
from props import MB, glb, nz, out
WALL,ROOF,GLASS,SHUT,STONE,TRIM,METAL,PAPER,TIMBER,WALL2,PLANT=range(11)
class H:
    def __init__(s,lod,seed=1): s.m=MB(); s.lod=lod; s.r=np.random.default_rng(seed); s.top=9.
    def poly(s,P,n,mat,uv=None,ao=None,b=None,N=None):
        P=np.array(P,float); n=nz(np.array(n,float)); 
        if np.dot(np.cross(P[1]-P[0],P[2]-P[0]),n)<0: P=P[::-1]; uv=None if uv is None else np.array(uv)[::-1]; N=None if N is None else np.array(N)[::-1]; ao=ao if ao is None or np.isscalar(ao) else np.array(ao)[::-1]
        if uv is None:
            a=np.array([1.,0,0]) if abs(n[2])>.9 else nz(np.cross([0,0,1.],n)); c=np.cross(n,a); uv=np.stack([P@a,P@c],1)
        k=len(P); g=np.clip(.62+.38*np.clip(P[:,2]/1.3,0,1),0,1) if ao is None else np.broadcast_to(ao,(k,)); b=s.r.random() if b is None else b
        s.m.add('house',P,np.tile(n,(k,1)) if N is None else N,uv,np.stack([np.full(k,(mat+.5)/16),g,np.full(k,b),np.ones(k)],1),[[0,i,i+1] for i in range(1,k-1)])
    def box(s,a,b,mat,ao=None,skip='',rot=None):
        a=np.minimum(a,b).astype(float); b2=np.maximum(np.array(a),np.maximum(b,a)); b=np.maximum(np.array(b,float),a); r=s.r.random()
        x0,y0,z0=a; x1,y1,z1=b
        F={'-x':([(x0,y0,z0),(x0,y1,z0),(x0,y1,z1),(x0,y0,z1)],(-1,0,0)),'+x':([(x1,y0,z0),(x1,y1,z0),(x1,y1,z1),(x1,y0,z1)],(1,0,0)),'-y':([(x0,y0,z0),(x1,y0,z0),(x1,y0,z1),(x0,y0,z1)],(0,-1,0)),'+y':([(x0,y1,z0),(x1,y1,z0),(x1,y1,z1),(x0,y1,z1)],(0,1,0)),'-z':([(x0,y0,z0),(x1,y0,z0),(x1,y1,z0),(x0,y1,z0)],(0,0,-1)),'+z':([(x0,y0,z1),(x1,y0,z1),(x1,y1,z1),(x0,y1,z1)],(0,0,1))}
        for k,(P,n) in F.items():
            if k not in skip.split(): s.poly(P,n,mat,ao=ao if ao is not None or k!='-z' else .45,b=r)
    def beam(s,p,q,w,h,mat,up=(0,0,1)):
        p=np.array(p,float);q=np.array(q,float);d=nz(q-p);a=nz(np.cross(d,up));u=np.cross(a,d); c=[a*w/2+u*h/2,-a*w/2+u*h/2,-a*w/2-u*h/2,a*w/2-u*h/2]; r=s.r.random()
        for i in range(4): j=(i+1)%4; s.poly([p+c[i],p+c[j],q+c[j],q+c[i]],c[i]+c[j],mat,ao=.9,b=r)
        s.poly([p+x for x in c],-d,mat,ao=.9,b=r); s.poly([q+x for x in c],d,mat,ao=.9,b=r)
    def wall(s,o,u,W,z0,z1,ops=(),mat=WALL,depth=.20,style='shutter'):
        """ops: (centre x, sill z, width, height, kind) kind: w window, d door, f french door, a arch (open), p paper screen, n plain window"""
        o=np.array(o,float);u=nz(np.array(u,float));n=np.cross(u,[0,0,1.]); at=lambda x,z,d=0.:o+u*x+np.array([0,0,z])+n*d
        R=[(c-w/2,c+w/2,z,z+h,k) for c,z,w,h,k in ops]
        if s.lod:
            s.poly([at(0,z0),at(W,z0),at(W,z1),at(0,z1)],n,mat,ao=[.7 if z0<.6 else 1,.7 if z0<.6 else 1,.86,.86])
            for a,b,c,d,k in R:
                s.poly([at(a,c,.02),at(b,c,.02),at(b,d,.02),at(a,d,.02)],n,PAPER if k=='p' else GLASS,uv=[(0,0),(1,0),(1,1),(0,1)],ao=.8)
                if k in 'wf' and style=='shutter':
                    for q in((a-(b-a)/2,a),(b,b+(b-a)/2)): s.poly([at(q[0],c,.03),at(q[1],c,.03),at(q[1],d,.03),at(q[0],d,.03)],n,SHUT)
            return
        xs=sorted({0,W,*[a for a,_,_,_,_ in R],*[b for _,b,_,_,_ in R]}); zs=sorted({z0,z1,*[c for _,_,c,_,_ in R],*[d for _,_,_,d,_ in R]})
        g=lambda z:.66+.34*np.clip((z-z0)/1.4,0,1)-.22*np.clip((z-z1+.7)/.7,0,1)
        for i in range(len(xs)-1):
            run=None
            for j in range(len(zs)-1):
                X=(xs[i]+xs[i+1])/2;Z=(zs[j]+zs[j+1])/2
                if any(a<X<b and c<Z<d for a,b,c,d,_ in R): continue
                s.poly([at(xs[i],zs[j]),at(xs[i+1],zs[j]),at(xs[i+1],zs[j+1]),at(xs[i],zs[j+1])],n,mat,ao=[g(zs[j])]*2+[g(zs[j+1])]*2,b=.5)
        for a,b,c,d,k in R:
            D=1.6 if k=='a' else depth; r=s.r.random(); w=b-a
            if k=='a':
                th=np.linspace(np.pi,0,11); X=(a+b)/2+w/2*np.cos(th); Z=d-w/2+w/2*np.sin(th)
                for i in range(10):
                    s.poly([at(X[i],Z[i]),at(X[i+1],Z[i+1]),at(X[i+1],d),at(X[i],d)],n,mat,ao=.9,b=.5); m=u*-(np.cos(th[i])+np.cos(th[i+1]))+np.array([0,0,-(np.sin(th[i])+np.sin(th[i+1]))]); s.poly([at(X[i],Z[i]),at(X[i+1],Z[i+1]),at(X[i+1],Z[i+1],-.35),at(X[i],Z[i],-.35)],m,mat,ao=.7,b=.5)
                for x,sg in((a,1),(b,-1)): s.poly([at(x,c),at(x,d-w/2),at(x,d-w/2,-.35),at(x,c,-.35)],u*sg,mat,ao=.75,b=.5)
                continue
            for x,sg in((a,1),(b,-1)): s.poly([at(x,c),at(x,d),at(x,d,-D),at(x,c,-D)],u*sg,mat,ao=[.85,.85,.5,.5],b=.5)
            s.poly([at(a,d),at(b,d),at(b,d,-D),at(a,d,-D)],(0,0,-1),mat,ao=.5,b=.5); s.poly([at(a,c),at(b,c),at(b,c,-D),at(a,c,-D)],(0,0,1),STONE,ao=.8)
            pane=PAPER if k=='p' else (TIMBER if k=='d' else GLASS); s.poly([at(a,c,-D),at(b,c,-D),at(b,d,-D),at(a,d,-D)],n,pane,uv=[(0,0),(1,0),(1,1),(0,1)],ao=.9,b=r)
            def bar(x0,x1,y0,y1,dd,mt): 
                s.poly([at(x0,y0,dd),at(x1,y0,dd),at(x1,y1,dd),at(x0,y1,dd)],n,mt,ao=.95)
                if x1-x0<y1-y0: [s.poly([at(x,y0,dd),at(x,y1,dd),at(x,y1,-D),at(x,y0,-D)],u*sg,mt,ao=.7) for x,sg in((x0,-1),(x1,1))]
                else: [s.poly([at(x0,y,dd),at(x1,y,dd),at(x1,y,-D),at(x0,y,-D)],(0,0,sg),mt,ao=.7) for y,sg in((y0,-1),(y1,1))]
            mt=TIMBER if k in 'pd' else TRIM; f=.055; e=-D+.05
            for q in((a,a+f,c,d),(b-f,b,c,d),(a+f,b-f,c,c+f),(a+f,b-f,d-f,d)): bar(*q,e,mt)
            if k!='d': bar((a+b)/2-.03,(a+b)/2+.03,c+f,d-f,e,mt)
            for t in ((.36,.68) if k in 'wfn' and d-c>1 else ((.25,.5,.75) if k=='p' else ())): bar(a+f,b-f,c+(d-c)*t-.014,c+(d-c)*t+.014,e-.012,mt)
            if k in 'wn': q=at(a-.09,c-.07);  s.obox(q,u,n,w+.18,.13,.07,STONE)
            if k in 'wf' and style=='shutter':
                for x in(a-w/2-.02,b+.02): s.obox(at(x,c-.01),u,n,w/2,.045,d-c+.02,SHUT)
            if style=='trim' and k in 'wnd':
                for q,ww,hh in((at(a-.11,c-.02),.11,d-c+.13),(at(b,c-.02),.11,d-c+.13),(at(a-.15,d),w+.30,.13)): s.obox(q,u,n,ww,.04,hh,TRIM)
    def obox(s,p,u,n,w,d,h,mat):
        """box on a wall: corner p, width along u, depth out along n, height up"""
        p=np.array(p,float);z=np.array([0,0,1.]);U=u*w;N=n*d;Z=z*h;r=s.r.random()
        for P,m in(([p+N,p+N+U,p+N+U+Z,p+N+Z],n),([p,p+N,p+N+Z,p+Z],-u),([p+U,p+U+N,p+U+N+Z,p+U+Z],u),([p+Z,p+Z+U,p+Z+U+N,p+Z+N],z),([p,p+U,p+U+N,p+N],-z)):
            L=lambda a,b:np.linalg.norm(b-a); s.poly(P,m,mat,uv=[(0,0),(L(P[0],P[1]),0),(L(P[0],P[1]),L(P[1],P[2])),(0,L(P[1],P[2]))],b=r,ao=.55 if m is not n and np.dot(m,-z)>.5 else .95)
    def rface(s,E0,E1,rise,run,a0,a1,curve=0.,mat=ROOF,pitch=.23,amp=.035,tmin=0.):
        """one roof plane: eave E0->E1 (outside on the left hand), climbing 'rise' over 'run'; a0,a1 = horizontal set-in of the hips at each end (0 = gable)"""
        E0=np.array(E0,float);E1=np.array(E1,float);L=np.linalg.norm(E1-E0);u=(E1-E0)/L;inw=np.cross([0,0,1.],u); sl=np.hypot(rise,run); n=nz(-inw*rise+np.array([0,0,run]))
        k=max(1,int(round(L/pitch)))*4 if not s.lod else 1; xs=sorted({*np.round(np.linspace(0,L,k+1),4),*([round(a0,4)] if a0 else []),*([round(L-a1,4)] if a1 else [])}); xs=np.array(xs); seg=(5 if not s.lod else 3) if curve else 1
        tm=np.minimum(np.minimum(xs/a0 if a0 else 1.,(L-xs)/a1 if a1 else 1.),1.)*np.ones_like(xs); tm=np.clip(tm,0,1); P=[];N=[];U=[];C=[]; ph=2*np.pi*xs/pitch; w=(amp*np.sqrt(np.abs(.5+.5*np.cos(ph))) if not s.lod else 0*xs); dw=np.gradient(w,xs) if len(xs)>2 and not s.lod else 0*xs
        for j in range(seg+1):
            t=tmin+(tm-tmin).clip(0)*j/seg; h=t-curve*t*(1-t)*4*.25
            p=E0+u*xs[:,None]+inw*(run*t)[:,None]+np.array([0,0,rise])*h[:,None]; sn=rise/run*(1-curve*(1-2*t)); m=nz(np.stack([-inw*q+np.array([0,0,1.]) for q in sn])); P.append(p+m*w[:,None]); N.append(nz(m-u*np.clip(dw,-1.2,1.2)[:,None])); U.append(np.stack([xs,t*sl],1)); C.append(np.stack([np.full(len(xs),(mat+.5)/16),.62+.38*(.5+.5*np.cos(ph)) if not s.lod else np.full(len(xs),.85),np.full(len(xs),.5),np.ones(len(xs))],1))
        q=len(xs); F=[]
        for j in range(seg):
            for i in range(q-1): a=j*q+i; F+=[[a,a+1,a+q+1],[a,a+q+1,a+q]]
        s.m.add('house',np.concatenate(P),np.concatenate(N),np.concatenate(U),np.concatenate(C),F)
    def ridge(s,p,q,r=.11,mat=ROOF,n=6):
        if s.lod: return
        p=np.array(p,float);q=np.array(q,float);d=nz(q-p);a=nz(np.cross(d,[0,0,1.]));b=np.cross(a,d);th=np.linspace(-.35,np.pi+.35,n+1);N=np.cos(th)[:,None]*a+np.sin(th)[:,None]*b; L=np.linalg.norm(q-p); k=max(1,int(L/.38))
        for i in range(k):
            t0=i/k;t1=(i+1)/k; A=p+(q-p)*t0;B=p+(q-p)*t1; P=np.concatenate([A+N*r*1.14,B+N*r]); s.m.add('house',P,np.concatenate([N,N]),np.concatenate([np.stack([th*r,np.full(n+1,i*.38)],1)]*2),np.tile([(mat+.5)/16,.9,.5,1],(2*n+2,1)),[f for j in range(n) for f in([j,j+1,j+n+2],[j,j+n+2,j+n+1])])
        s.poly(p+N*r*1.14,-d,mat,ao=.7); s.poly(q+N*r,d,mat,ao=.7)
    def hip(s,x0,y0,x1,y1,z,rise,ov=.55,curve=0.,amp=.035,soffit=TRIM,rmat=ROOF):
        X0,X1,Y0,Y1=x0-ov,x1+ov,y0-ov,y1+ov; w,d=X1-X0,Y1-Y0
        if d>w: return s.hip_y(x0,y0,x1,y1,z,rise,ov,curve,amp,soffit,rmat)
        r=d/2; s.rface((X0,Y0,z),(X1,Y0,z),rise,r,r,r,curve,rmat,amp=amp); s.rface((X1,Y1,z),(X0,Y1,z),rise,r,r,r,curve,rmat,amp=amp); s.rface((X1,Y0,z),(X1,Y1,z),rise,r,r,r,curve,rmat,amp=amp); s.rface((X0,Y1,z),(X0,Y0,z),rise,r,r,r,curve,rmat,amp=amp)
        A=(X0+r,(Y0+Y1)/2,z+rise);B=(X1-r,(Y0+Y1)/2,z+rise); s.ridge(A,B)
        if not curve:
            for c,e in(((X0,Y0,z),A),((X0,Y1,z),A),((X1,Y0,z),B),((X1,Y1,z),B)): s.ridge(c,e,.09)
        s.eave(X0,Y0,X1,Y1,z,soffit); return A,B
    def hip_y(s,x0,y0,x1,y1,z,rise,ov,curve,amp,soffit,rmat):
        X0,X1,Y0,Y1=x0-ov,x1+ov,y0-ov,y1+ov; r=(X1-X0)/2
        for a,b in(((X0,Y0),(X1,Y0)),((X1,Y0),(X1,Y1)),((X1,Y1),(X0,Y1)),((X0,Y1),(X0,Y0))): s.rface((*a,z),(*b,z),rise,r,r,r,curve,rmat,amp=amp)
        A=((X0+X1)/2,Y0+r,z+rise);B=((X0+X1)/2,Y1-r,z+rise); s.ridge(A,B)
        for c,e in(((X0,Y0,z),A),((X1,Y0,z),A),((X0,Y1,z),B),((X1,Y1,z),B)): s.ridge(c,e,.09)
        s.eave(X0,Y0,X1,Y1,z,soffit)
    def eave(s,X0,Y0,X1,Y1,z,mat,t=.13):
        s.box((X0+.03,Y0+.03,z-t),(X1-.03,Y1-.03,z-.005),mat,ao=.6)
        if not s.lod:
            for a,b in(((X0-.05,Y0-.05),(X1+.05,Y0-.05)),((X0-.05,Y1+.05),(X1+.05,Y1+.05)),((X0-.05,Y0),(X0-.05,Y1)),((X1+.05,Y0),(X1+.05,Y1))): s.beam((*a,z-.05),(*b,z-.05),.10,.10,METAL)
    def gable(s,x0,y0,x1,y1,z,rise,ov=.6,og=.6,wall=WALL,amp=.035,board=TIMBER,rmat=ROOF,rafters=True,ops=()):
        """ridge along y; gables face -y/+y"""
        X0,X1,Y0,Y1=x0-ov,x1+ov,y0-og,y1+og; cx=(x0+x1)/2; half=(x1-x0)/2; sl=rise/half; ze=z-ov*sl; run=half+ov; R=rise+ov*sl
        s.rface((X0,Y1,ze+.12),(X0,Y0,ze+.12),R,run,0,0,0,rmat,amp=amp); s.rface((X1,Y0,ze+.12),(X1,Y1,ze+.12),R,run,0,0,0,rmat,amp=amp); s.ridge((cx,Y0,z+rise+.12),(cx,Y1,z+rise+.12),.13,rmat)
        for sg,X in((-1,X0),(1,X1)): s.poly([(X,Y0,ze),(X,Y1,ze),(cx,Y1,z+rise),(cx,Y0,z+rise)],(sg*sl,0,-1),board,ao=.5); s.poly([(X,Y0,ze),(X,Y1,ze),(X,Y1,ze+.12),(X,Y0,ze+.12)],(sg,0,0),board,ao=.8)
        for y,sg in((y0,-1),(y1,1)): s.poly([(x0,y,z),(x1,y,z),(cx,y,z+rise)],(0,sg,0),wall,ao=[.9,.9,.7])
        for y in(Y0,Y1):
            for X in(X0,X1): s.beam((X,y,ze+.03),(cx,y,z+rise+.03),.06,.24,board,up=(0,1,0)) if 0 else s.poly([(X,y,ze-.10),(cx,y,z+rise-.10),(cx,y,z+rise+.14),(X,y,ze+.14)],(0,-1 if y==Y0 else 1,0),board,ao=.95)
        if rafters and not s.lod:
            for y in np.arange(Y0+.15,Y1,.62):
                for sg,X in((-1,X0),(1,X1)): s.beam((X-sg*.05,y,ze-.06),(cx+sg*half,y,z-.06),.09,.13,board)
            for x,zz in((x0,z),(x1,z),(cx,z+rise)): 
                for y,Y in((y0,Y0),(y1,Y1)): s.beam((x,y,zz-.16),(x,Y+(.08 if Y>y else -.08)*-1,zz-.16),.16,.20,board)
    def rail(s,p,q,z,h=.95,mat=METAL,gap=.13,style='bars'):
        p=np.array([*p,z],float);q=np.array([*q,z],float); L=np.linalg.norm(q-p); up=np.array([0,0,1.])
        s.beam(p+up*h,q+up*h,.06,.05 if mat==METAL else .10,mat); s.beam(p+up*.10,q+up*.10,.04,.04 if mat==METAL else .08,mat)
        if s.lod: s.poly([p+up*.1,q+up*.1,q+up*h,p+up*h],np.cross(q-p,up),mat,ao=.6); return
        k=int(L/gap); u=(q-p)/max(L,1e-6); n=np.cross(u,up); w=.018 if mat==METAL else .085
        for i in range(k+1):
            c=p+u*(L*i/k); s.poly([c-u*w/2+up*.1,c+u*w/2+up*.1,c+u*w/2+up*h,c-u*w/2+up*h],n,mat,ao=.9); s.poly([c-u*w/2+up*.1,c+u*w/2+up*.1,c+u*w/2+up*h,c-u*w/2+up*h],-n,mat,ao=.7)
    def balcony(s,x0,x1,y,d,z,mat=METAL,slab=STONE):
        s.box((x0,y-d,z-.16),(x1,y,z),slab); s.rail((x0+.04,y-d+.05),(x1-.04,y-d+.05),z,mat=mat); s.rail((x0+.04,y-d+.05),(x0+.04,y),z,mat=mat); s.rail((x1-.04,y-d+.05),(x1-.04,y),z,mat=mat)
        if not s.lod:
            for x in np.linspace(x0+.25,x1-.25,3): s.box((x-.07,y-d*.7,z-.40),(x+.07,y,z-.16),slab)
    def chimney(s,x,y,z0,z1,w=.55,mat=WALL):
        s.box((x-w/2,y-w/2,z0),(x+w/2,y+w/2,z1),mat); s.box((x-w/2-.07,y-w/2-.07,z1),(x+w/2+.07,y+w/2+.07,z1+.10),STONE)
        if not s.lod:
            for a in(-1,1):
                for b in(-1,1): s.box((x+a*w*.36-.05,y+b*w*.36-.05,z1+.1),(x+a*w*.36+.05,y+b*w*.36+.05,z1+.34),mat)
            s.box((x-w/2-.04,y-w/2-.04,z1+.34),(x+w/2+.04,y+w/2+.04,z1+.40),ROOF)
    def block(s,x0,y0,x1,y1,z0,z1,F,mat=WALL,style='shutter',**k):
        """F: dict side->ops for S(-y) E(+x) N(+y) W(-x)"""
        w,d=x1-x0,y1-y0
        for sd,o,u,L in(('S',(x0,y0,0),(1,0,0),w),('E',(x1,y0,0),(0,1,0),d),('N',(x1,y1,0),(-1,0,0),w),('W',(x0,y1,0),(0,-1,0),d)):
            if sd in F: s.wall(o,u,L,z0,z1,F[sd],mat,style=style,**k)
def row(L,n,z,w=1.0,h=1.45,k='w',m=1.1):
    return [(x,z,w,h,k) for x in (np.linspace(m,L-m,n) if n>1 else [L/2])]
def plinth(h,x0,y0,x1,y1,z=.35,e=.06,mat=STONE): h.box((x0-e,y0-e,-2.2),(x1+e,y1+e,z),mat,skip='-z')
def villa(lod,v):
    h=H(lod,10+v)
    if v==0: # two storeys, hipped, side wing with terrace
        plinth(h,-5,-4,5,4); f=lambda L,n:row(L,n,3.95)+row(L,n,.95)
        S=row(10,4,3.75,1.05,2.1,'f')[1:3]+[row(10,4,3.95)[0],row(10,4,3.95)[3]]+row(10,4,.95)[:1]+row(10,4,.95)[3:]+[(4.1,.35,1.2,2.35,'d'),(6.3,.95,1.0,1.45,'w')]
        h.block(-5,-4,5,4,.35,6.3,dict(S=S,E=f(8,3),N=f(10,3),W=[(1.6,3.95,1,1.45,'w'),(6.4,3.95,1,1.45,'w')])); h.hip(-5,-4,5,4,6.42,2.05,.6)
        h.box((-5.05,-4.05,3.18),(5.05,4.05,3.32),TRIM); h.balcony(-2.1,2.1,-4,1.15,3.72)
        plinth(h,-9,-2.6,-5,3.2); h.block(-9,-2.6,-5,3.2,.35,3.35,dict(S=[(2,.35,1.7,2.4,'a')],N=row(4,1,.95),W=row(5.8,2,.95))); h.box((-9.1,-2.7,3.35),(-5,3.3,3.55),STONE); h.rail((-9,-2.6),(-5,-2.6),3.55); h.rail((-9,-2.6),(-9,3.2),3.55); h.rail((-9,3.2),(-5,3.2),3.55); h.wall((-9,-2.24,0),(1,0,0),4,.35,3.35,[(2,.36,1.3,2.1,'n')]); h.chimney(2.6,1.2,7.0,9.0); h.box((-1.7,-5.6,-1.2),(.8,-4,.18),STONE); h.box((-1.4,-6.0,-1.2),(.5,-5.6,.02),STONE)
    elif v==1: # tall three-storey town villa with an arcade
        plinth(h,-4.6,-4.4,4.6,4.4); T=lambda L,n:row(L,n,7.0,1,1.35)+row(L,n,4.0)+row(L,n,1.0)
        h.block(-4.6,-4.4,4.6,4.4,.35,9.3,dict(S=row(9.2,3,6.75,1.05,2.05,'f',1.7)+row(9.2,3,3.75,1.05,2.05,'f',1.7)+row(9.2,3,.35,1.9,2.75,'a',1.7),E=T(8.8,3),N=T(9.2,3),W=T(8.8,3))); h.wall((-4.6,-2.8,0),(1,0,0),9.2,.35,3.4,row(9.2,3,.36,1.3,2.3,'n',1.7)); h.poly([(-4.6,-4.4,3.3),(4.6,-4.4,3.3),(4.6,-2.8,3.3),(-4.6,-2.8,3.3)],(0,0,-1),WALL,ao=.45)
        for z in(3.42,6.42): h.box((-4.67,-4.47,z),(4.67,4.47,z+.14),TRIM)
        for x in(-2.9,0,2.9): h.balcony(x-.95,x+.95,-4.4,.62,6.72)
        h.balcony(-4.2,4.2,-4.4,.95,3.72); h.box((-4.72,-4.52,9.12),(4.72,4.52,9.3),TRIM); h.hip(-4.6,-4.4,4.6,4.4,9.43,1.95,.55); h.chimney(-2.2,1.5,10.2,12.0); h.chimney(2.4,-.4,10.4,12.1,.5)
    else: # L-shaped farmhouse with a little tower
        plinth(h,-5.6,-3.4,3.0,3.4); plinth(h,3.0,-3.0,6.6,.8); f=lambda L,n:row(L,n,3.85,.95,1.35)+row(L,n,.95)
        h.block(-5.6,-3.4,3,3.4,.35,5.9,dict(S=row(8.6,3,3.85,.95,1.35)+[(1.1,.95,1,1.45,'w'),(4.3,.35,1.25,2.35,'d'),(7.4,.95,1,1.45,'w')],E=[(5.4,3.85,.95,1.35,'w'),(5.4,.95,1,1.45,'w')],N=f(8.6,3),W=f(6.8,2))); h.hip(-5.6,-3.4,3,3.4,6.02,1.75,.6)
        h.block(3,-3,6.6,.8,.35,8.3,dict(S=[(1.8,.35,1.5,2.5,'a'),(1.8,3.85,1.05,1.4,'w'),(1.0,6.45,.75,1.2,'n'),(2.6,6.45,.75,1.2,'n')],E=[(1.9,3.85,1,1.4,'w'),(1.1,6.45,.75,1.2,'n'),(2.7,6.45,.75,1.2,'n'),(1.9,.95,1,1.4,'w')],N=[(1.8,6.45,.75,1.2,'n')],W=[(1.9,6.45,.75,1.2,'n')])); h.hip(3,-3,6.6,.8,8.42,1.25,.5); h.box((2.95,-3.05,6.02),(6.65,.85,6.14),TRIM); h.chimney(-3.2,.9,6.8,8.5)
        # timber pergola with vines
        for x in(-5.2,-2.6,0,2.4):
            h.box((x-.09,-6.2,-1.5),(x+.09,-6.02,2.7),TIMBER); h.beam((x,-6.4,2.78),(x,-3.4,2.78),.12,.16,TIMBER)
        for y in np.arange(-6.3,-3.4,.55 if not lod else 1.4): h.beam((-5.5,y,2.92),(2.7,y,2.92),.07,.10,TIMBER)
        h.box((-5.6,-6.4,-1.5),(2.8,-3.4,.12),STONE)
    return h.m
def chalet(lod,v):
    h=H(lod,30+v)
    if v<2: # alpine: stone ground floor, timber above, deep gable, carved balcony across the front
        w,d=((5.2,5.6),(4.4,5.0))[v]; z1=2.9; z2=5.6
        plinth(h,-w,-d,w,d,.5,.12); W=2*w; D=2*d
        h.block(-w,-d,w,d,.5,z1,dict(S=[(1.5,1.2,1.1,1.15,'w'),(W/2,.5,1.3,2.15,'d'),(W-1.5,1.2,1.1,1.15,'w')],E=row(D,3,1.2,1,1.1),N=row(W,2,1.2,1,1.1),W=row(D,3,1.2,1,1.1)),mat=WALL)
        h.block(-w-.10,-d-.10,w+.10,d+.10,z1,z2,dict(S=row(W+.2,4,z1+.35,1.05,1.95,'f',1.3),E=row(D+.2,3,z1+.95,1,1.2),N=row(W+.2,3,z1+.95,1,1.2),W=row(D+.2,3,z1+.95,1,1.2)),mat=TIMBER)
        rise=w*.50; h.gable(-w-.1,-d-.1,w+.1,d+.1,z2,rise,1.15,1.55,TIMBER,.022); y=-d-.12
        if not lod:
            for x in(-.75,.75): h.obox((x-.42,y-.02,z2+.35),np.array([1.,0,0]),np.array([0,-1.,0]),.84,.05,1.05,TRIM); h.poly([(x-.35,y-.08,z2+.42),(x+.35,y-.08,z2+.42),(x+.35,y-.08,z2+1.32),(x-.35,y-.08,z2+1.32)],(0,-1,0),GLASS,uv=[(0,0),(1,0),(1,1),(0,1)])
            for x in np.arange(-w,w+.1,W/4): h.beam((x,y+.1,z1-.55),(x,y-1.15,z1+.02),.14,.16,TIMBER)
            for sx in(-1,1):
                for zz in np.arange(z1+.15,z2,.44): h.box((sx*(w+.10)-.10,-d-.28,zz),(sx*(w+.10)+.10,-d-.08,zz+.22),TIMBER)
        h.box((-w-.1,y-1.25,z1+.1),(w+.1,y,z1+.24),TIMBER); h.rail((-w-.05,y-1.2),(w+.05,y-1.2),z1+.24,1.0,TIMBER,.135); h.rail((-w-.05,y-1.2),(-w-.05,y),z1+.24,1.0,TIMBER,.135); h.rail((w+.05,y-1.2),(w+.05,y),z1+.24,1.0,TIMBER,.135)
        if not lod: h.box((-w,y-1.42,z1+.95),(w,y-1.25,z1+1.15),TIMBER); h.box((-w+.03,y-1.44,z1+1.12),(w-.03,y-1.23,z1+1.36),PLANT)
        h.chimney(w*.4,1.2,z2+rise*.4,z2+rise+1.1,.75,STONE); h.box((-1.4,y-1.3,-1.5),(1.4,-d,.42),STONE)
        for k in range(1 if lod else 9): 
            if not lod: h.box((w+.15,-d+1.0+k*.30,.55),(w+.55,-d+1.26+k*.30,1.05+.25*h.r.random()),TIMBER)
    else: # nordic: corrugated sheet walls and roof, white trims
        plinth(h,-3.8,-4.8,3.8,4.8,.4,.05); h.block(-3.8,-4.8,3.8,4.8,.4,3.3,dict(S=[(1.6,1.15,1.1,1.3,'n'),(3.8,.4,1.0,2.1,'d'),(6.0,1.15,1.1,1.3,'n')],E=row(9.6,4,1.15,1.05,1.3,'n'),N=row(7.6,2,1.15,1.05,1.3,'n'),W=row(9.6,4,1.15,1.05,1.3,'n')),mat=WALL2,style='trim',depth=.09)
        h.gable(-3.8,-4.8,3.8,4.8,3.3,3.1,.32,.32,WALL2,.018,TRIM,METAL,False); h.chimney(0,1.4,5.6,7.2,.6,WALL)
        for x,y in((-3.8,-4.8),(3.8,-4.8),(3.8,4.8),(-3.8,4.8)): h.box((x-.07,y-.07,.4),(x+.07,y+.07,3.3),TRIM)
        for y in(-4.84,4.84): h.poly([(-.5,y,4.1),(.5,y,4.1),(.5,y,5.2),(-.5,y,5.2)],(0,np.sign(y),0),GLASS,uv=[(0,0),(1,0),(1,1),(0,1)])
        h.box((-1.1,-6.1,-1.5),(1.1,-4.8,.36),TIMBER)
    return h.m
def minka(lod,v):
    h=H(lod,50+v); w,d=((5.4,3.9),(4.4,3.6))[v]; W=2*w;D=2*d; zf=.62; z1=3.2
    for x in np.linspace(-w-1,w+1,5 if lod else 7):
        for y in(-d-1,d+1): h.box((x-.16,y-.16,-1.8),(x+.16,y+.16,zf-.2),STONE)
    h.box((-w-1.1,-d-1.1,zf-.2),(w+1.1,d+1.1,zf),TIMBER); h.box((-w,-d,-1.8),(w,d,zf-.2),STONE,skip='-z'); n=6 if v==0 else 5; sp=W/n
    h.block(-w,-d,w,d,zf,z1,dict(S=[(sp*(i+.5),zf+.04,sp-.14,2.05,'p') for i in range(n)],E=[(D*.28,zf+.04,1.75,2.05,'p'),(D*.74,zf+.85,1.3,1.1,'p')],N=[(sp*(i+.5),zf+.75,sp-.5,1.2,'p') for i in range(0,n,2)],W=[(D*.72,zf+.04,1.75,2.05,'p'),(D*.26,zf+.85,1.3,1.1,'p')]),mat=WALL,depth=.10)
    for x in np.linspace(-w,w,n+1):
        for y in(-d,d): h.box((x-.075,y-.075,zf),(x+.075,y+.075,z1),TIMBER)
    for y in np.linspace(-d,d,5):
        for x in(-w,w): h.box((x-.075,y-.075,zf),(x+.075,y+.075,z1),TIMBER)
    for z in(zf+2.12,z1-.14): h.box((-w-.04,-d-.04,z),(w+.04,d+.04,z+.12),TIMBER)
    for x in np.linspace(-w-1,w+1,5):
        for y in(-d-1,d+1): h.box((x-.07,y-.07,zf),(x+.07,y+.07,2.75),TIMBER)
    # lower skirt roof then hip-and-gable main roof, both with a gentle sag
    X,Y=w+1.75,d+1.75; run=1.95
    for a,b in(((-X,-Y),(X,-Y)),((X,-Y),(X,Y)),((X,Y),(-X,Y)),((-X,Y),(-X,-Y))): h.rface((*a,2.78),(*b,2.78),.95,run,run,run,.35,ROOF,.26,.04)
    h.box((-X+.05,-Y+.05,2.62),(X-.05,Y-.05,2.76),TIMBER,ao=.45)
    h.block(-w,-d,w,d,z1,4.5,dict(S=[],E=[],N=[],W=[]),mat=WALL)
    X,Y=w+1.05,d+1.05; R=2.9; hs=1.35; ty=hs/Y; rx=X-hs
    for a,b in(((-X,-Y),(X,-Y)),((X,Y),(-X,Y))): h.rface((*a,4.35),(*b,4.35),R,Y,0,0,.40,ROOF,.26,.04) if 0 else h.rface((a[0]*rx/X,a[1],4.35),(b[0]*rx/X,b[1],4.35),R,Y,0,0,.40,ROOF,.26,.04)
    zt=4.35+R*(ty-.40*ty*(1-ty))
    for sg in(-1,1):
        a,b=((X,-Y),(X,Y)) if sg>0 else ((-X,Y),(-X,-Y)); h.rface((*a,4.35),(*b,4.35),(zt-4.35),hs,hs,hs,.15,ROOF,.26,.04)
        for t in(-1,1): h.poly([(sg*rx,t*Y,4.37),(sg*X,t*Y,4.37),(sg*rx,t*(Y-hs),zt)],(0,t*.6,1),ROOF,ao=.85)
        h.poly([(sg*(rx-.35),-(Y-hs),zt),(sg*(rx-.35),Y-hs,zt),(sg*(rx-.35),0,4.35+R-.05)],(sg,0,0),TIMBER,ao=.7)
        k=8
        for t in(-1,1):
            for i in range(k):
                q=lambda f:np.array([sg*(rx+.02),t*Y*(1-f),4.35+R*(f-.40*f*(1-f))+.02]); f0=ty+(1-ty)*i/k; f1=ty+(1-ty)*(i+1)/k; h.beam(q(f0),q(f1),.12,.24,TIMBER)
    h.box((-X+.05,-Y+.05,4.18),(X-.05,Y-.05,4.33),TIMBER,ao=.45); h.box((-rx-.1,-.17,4.35+R-.05),(rx+.1,.17,4.35+R+.32),ROOF)
    h.ridge((-rx-.2,0,4.35+R+.32),(rx+.2,0,4.35+R+.32),.19)
    for sg in(-1,1): h.box((sg*(rx+.05)-.12,-.24,4.35+R+.1),(sg*(rx+.05)+.12,.24,4.35+R+.75),ROOF)
    h.box((-1.0,-d-1.9,-1.5),(1.0,-d-1.1,.30),STONE); return h.m
if __name__=='__main__':
    for nm,f,k in(('villa',villa,3),('chalet',chalet,3),('minka',minka,2)):
        for v in range(k):
            L=[('L%d'%l,f(l,v)) for l in(0,1)]; glb(out+f'{nm}{v}.glb',L); print(nm,v,[sum(len(np.concatenate(o[4])) for o in m.d.values()) for _,m in L])
