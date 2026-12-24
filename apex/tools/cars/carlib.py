"""Car body surfacing toolkit: lofted feature lines + manifold cuts. x fwd, y left, z up, metres."""
import numpy as np, json, struct
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import gaussian_filter1d
import manifold3d as m3
from manifold3d import Manifold, Mesh, CrossSection
from shapely.geometry import Polygon, LineString
from shapely.ops import unary_union

def curve(knots, xs, smooth=0.035):
    k=np.array(sorted(knots),float); f=PchipInterpolator(k[:,0],k[:,1],extrapolate=False)
    d=np.linspace(k[0,0],k[-1,0],1500); v=f(d); s=smooth/(d[1]-d[0])
    if s>0.3: v=gaussian_filter1d(v,s,mode='nearest')
    return np.interp(xs,d,v)

def spl(pts,n=16,closed=True):
    """smooth closed catmull-rom through pts; a point given as (x,y,'c') is a hard corner"""
    P=[np.array(p[:2],float) for p in pts]; C=[len(p)>2 for p in pts]; N=len(P); out=[]
    rng=range(N if closed else N-1)
    for i in rng:
        a,b,c,d=P[(i-1)%N],P[i],P[(i+1)%N],P[(i+2)%N]
        if not closed and i==0:a=b
        if not closed and i==N-2:d=c
        t1=(c-a)/2 if not C[i] else (c-b); t2=(d-b)/2 if not C[(i+1)%N] else (c-b)
        L=np.linalg.norm(c-b); 
        for t in (t1,t2):
            l=np.linalg.norm(t); 
            if l>1.2*L: t*=1.2*L/l
        for u in np.linspace(0,1,n,endpoint=False):
            h=u*u; q=h*u
            out.append((2*q-3*h+1)*b+(q-2*h+u)*t1+(-2*q+3*h)*c+(q-h)*t2)
    if not closed: out.append(P[-1])
    return np.array(out)

def fillet_section(P,R,B,ns=9,nf=7):
    """polyline P (K,2) with fillet radius R and segment bulge B -> samples"""
    K=len(P); T=[]; 
    ent=[None]*K; ex=[None]*K
    for i in range(K):
        if i in(0,K-1): ent[i]=ex[i]=P[i]; continue
        a=P[i-1]-P[i]; c=P[i+1]-P[i]; la=np.linalg.norm(a)+1e-9; lc=np.linalg.norm(c)+1e-9
        r=min(R[i],0.48*la,0.48*lc); ent[i]=P[i]+a/la*r; ex[i]=P[i]+c/lc*r
    out=[P[0]]
    for i in range(K-1):
        s,e=ex[i],ent[i+1]; d=e-s; n=np.array([d[1],-d[0]]); 
        for u in np.linspace(0,1,ns+1)[1:]:
            out.append(s+d*u+n*B[i]*(4*u*(1-u) if i<K-2 else .9*u*(2-u))) # the centre segment crowns: no valley down the middle
        if i+1<K-1:
            for u in np.linspace(0,1,nf+1)[1:]:
                out.append((1-u)**2*ent[i+1]+2*u*(1-u)*P[i+1]+u*u*ex[i+1])
    return np.array(out)

class Body:
    def __init__(s,spec,nst=180):
        """spec: lines: list of K dict(y=[(x,v)],z=[(x,v)]), r=[per key knots or const], b=[per seg], bow=[(x,b)], x0,x1"""
        x0,x1=spec['x']; s.x0,s.x1=x0,x1
        u=np.linspace(0,1,nst); 
        # denser at the ends
        e=spec.get('endpow',1.0); w=(1-np.cos(np.pi*u))/2; xs=x0+(x1-x0)*(0.45*u+0.55*w)
        s.xs=xs; K=len(spec['lines']); sm=spec.get('smooth',0.035)
        ev=lambda k:curve(k,xs,sm) if isinstance(k,(list,tuple)) else np.full(nst,float(k))
        Y=np.array([ev(l['y']) for l in spec['lines']]); Z=np.array([ev(l['z']) for l in spec['lines']])
        R=np.array([ev(r) for r in spec['r']]); B=np.array([ev(b) for b in spec['b']]); bow=ev(spec['bow']); s.W=W=Y.max()
        p=spec.get('bowp',2.2); xo=np.array([ev(l.get('x',0.0)) for l in spec['lines']])
        rows=[]
        for i in range(nst):
            P=np.stack([Y[:,i],Z[:,i]],1); q=fillet_section(P,R[:,i],B[:,i])
            al=np.r_[0,np.cumsum(np.linalg.norm(np.diff(q,axis=0),axis=1))]; kl=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; qx=np.interp(al/al[-1],kl/kl[-1],xo[:,i]) # by distance, so tight corners stay in line
            rows.append(np.stack([xs[i]-bow[i]*(np.abs(q[:,0])/W)**p+qx,np.maximum(q[:,0],0),q[:,1]],1))
        G=np.array(rows)
        def cap(r0,sg):
            r0=r0.copy(); iw=int(np.argmax(r0[:,1])); lo=r0[:iw+1]; hi=r0[iw:][::-1]; f=lambda a,k,y:np.interp(y,np.maximum.accumulate(a[:,1])+np.arange(len(a))*1e-7,a[:,k])
            y=r0[:,1]; xm=(f(lo,0,y)+f(hi,0,y))/2; zm=(f(lo,2,y)+f(hi,2,y))/2; h=np.abs(f(hi,2,y)-f(lo,2,y)); out=[]
            for t in (.04,.12,.25,.42,.6,.78,.97):
                e=np.sin(t*np.pi/2); out.append(np.stack([r0[:,0]*(1-t)+xm*t+sg*spec.get('bulge',.05)*np.minimum(h/.3,1)*e,y*(1-.02*e),r0[:,2]*(1-t)+zm*t],1))
            return np.array(out)
        G=np.concatenate([cap(G[0],-1)[::-1],G,cap(G[-1],1)]); s.half=G
        M=G.shape[1]; mir=G[:,M-2:0:-1].copy(); mir[:,:,1]*=-1
        s.G=np.concatenate([G,mir],1); s.n,s.m=s.G.shape[:2]
        s.normals()
    def normals(s):
        G=s.G; du=np.roll(G,-1,1)-np.roll(G,1,1); dv=np.gradient(G,axis=0)
        n=np.cross(du,dv); l=np.linalg.norm(n,axis=2,keepdims=True); n/=np.where(l<1e-9,1,l)
        c=G.mean(1,keepdims=True); 
        if (n*(G-c)).sum()<0: n=-n
        s.N=n
    def mesh(s,off=0.0,trim=0.0):
        V=(s.G-s.N*off).copy(); n,m=s.n,s.m
        if trim: 
            V[:,:,0]=np.clip(V[:,:,0],s.G[:,:,0].min()+trim,s.G[:,:,0].max()-trim)
        P=V.reshape(-1,3); N=s.N.reshape(-1,3); c0=V[0].mean(0); c1=V[-1].mean(0)
        def seal(r,sg): # zip the pinched end along its own curve: a fan from the middle would cut across the grille
            q=V[r]; M=m//2+1; iw=int(np.argmax(q[:M,1])); lo=[k%m for k in range(m-iw,m+iw+1)]; hi=list(range(m-iw,iw-1,-1)); a=b=0; T=[]
            while a<len(lo)-1 or b<len(hi)-1:
                if b>=len(hi)-1 or (a<len(lo)-1 and q[lo[a+1],1]<=q[hi[b+1],1]): t=(lo[a],lo[a+1],hi[b]); a+=1
                else: t=(lo[a],hi[b+1],hi[b]); b+=1
                if len(set(t))==3: T.append(t)
            return np.array(T)[:,::sg]+r*m
        F=[]
        i,j=np.meshgrid(np.arange(n-1),np.arange(m),indexing='ij'); i=i.ravel(); j=j.ravel(); k=(j+1)%m
        a=i*m+j;b=i*m+k;c=(i+1)*m+k;d=(i+1)*m+j
        F=np.concatenate([np.stack([a,b,c],1),np.stack([a,c,d],1)])
        F0=F
        for s0,s1 in((1,1),(1,-1),(-1,1),(-1,-1)): # pick the winding that closes the shell
            F=np.concatenate([F0,seal(0,s0),seal(n-1,s1)]); e=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); k=e[:,0]*(n*m)+e[:,1]
            if len(np.unique(k))==len(k): break
        return P,N,F

def to_man(P,F,N=None):
    v=P[F]; vol=(v[:,0]*np.cross(v[:,1],v[:,2])).sum()
    if vol<0: F=F[:,::-1]
    VP=np.hstack([P,N if N is not None else np.zeros_like(P)]).astype(np.float32)
    M=Manifold(Mesh(VP,F.astype(np.uint32)))
    if M.status()!=m3.Error.NoError: 
        me=Mesh(VP,F.astype(np.uint32)); me.merge(); M=Manifold(me)
    assert M.status()==m3.Error.NoError,M.status()
    return M

def prism(poly,axis,a,b):
    """2D shape -> prism. axis 'y': poly in (x,z); 'x': (y,z); 'z': (x,y)."""
    if isinstance(poly,np.ndarray): poly=Polygon(poly)
    if not poly.is_valid: poly=poly.buffer(0)
    gs=poly.geoms if hasattr(poly,'geoms') else [poly]; cs=[]
    from shapely.geometry.polygon import orient
    for g in map(orient,gs):
        for r in [g.exterior]+list(g.interiors): cs.append(np.array(r.coords)[:-1])
    M=Manifold.extrude(CrossSection(cs),b-a).translate([0,0,a])
    if axis=='y': T=[[1,0,0,0],[0,0,1,0],[0,1,0,0]]
    elif axis=='x': T=[[0,0,1,0],[1,0,0,0],[0,1,0,0]]
    else: T=[[1,0,0,0],[0,1,0,0],[0,0,1,0]]
    M=M.transform(np.array(T,float)) 
    return M.set_properties(3,lambda p,o:[0,0,0])

class Car:
    def __init__(s,name,body,tail=None):
        """tail=(x at centre, forward sweep at the flank, power, rake): slice the pinched end seam off with a clean curved face"""
        s.name=name; s.body=body; P,N,F=body.mesh(); s.B=to_man(P,F,N).as_original(); s.tail=tail
        if tail: s.B=(s.B-s.tailcut(0)).as_original()
        s.idB=s.B.original_id()
        s.src={s.idB:'paint'}; s.parts=[]; s.B0=s.B; s.inner={}
    def inn(s,d):
        if d not in s.inner:
            P,N,F=s.body.mesh(d,d); s.inner[d]=to_man(P,F,-N).as_original()
            if s.tail: s.inner[d]=(s.inner[d]-s.tailcut(d)).as_original()
        return s.inner[d]
    def tx(s,y,z,out=0.0):
        """x of the tail face at (y,z); out>0 stands proud of it"""
        a,b,p,k=s.tail; return a+b*(np.abs(y)/float(np.max(s.body.W)))**p+k*(z-.60)-out
    def tailcut(s,d):
        y=np.linspace(-1.15,1.15,93); z=np.linspace(-.1,1.5,33); Y,Z=np.meshgrid(y,z,indexing='ij'); X=s.tx(Y,Z)+d; e=1e-4
        fy=(s.tx(Y+e,Z)-s.tx(Y-e,Z))/(2*e); fz=(s.tx(Y,Z+e)-s.tx(Y,Z-e))/(2*e); N=np.stack([-np.ones_like(Y),fy,fz],-1); N/=np.linalg.norm(N,axis=-1,keepdims=True)
        A=np.stack([X,Y,Z],-1); Bk=np.stack([np.full_like(X,-4.),Y,Z],-1); n,m=Y.shape; P=np.vstack([A.reshape(-1,3),Bk.reshape(-1,3)]); NN=np.vstack([N.reshape(-1,3),0*N.reshape(-1,3)]); k=n*m
        i,j=np.meshgrid(np.arange(n-1),np.arange(m-1),indexing='ij'); i=i.ravel();j=j.ravel(); a=i*m+j;b=a+1;c=a+m+1;dd=a+m
        F=[np.stack([a,dd,c],1),np.stack([a,c,b],1),np.stack([a+k,c+k,dd+k],1),np.stack([a+k,b+k,c+k],1)]
        for e_ in (np.arange(m),):
            for r,fl in((0,0),((n-1)*m,1)):
                q=r+np.arange(m-1); t=q+1; f=[np.stack([q,t,t+k],1),np.stack([q,t+k,q+k],1)]; F+=[x[:,::-1] for x in f] if fl else f
        for r,fl in((0,1),(m-1,0)):
            q=r+np.arange(n-1)*m; t=q+m; f=[np.stack([q,t,t+k],1),np.stack([q,t+k,q+k],1)]; F+=[x[:,::-1] for x in f] if fl else f
        return to_man(P,np.concatenate(F),NN)
    def tail_tube(s,pts,r,mat,out=0.0,mirror=True,n=12,sm=10):
        q=spl([(*p,'c') if len(p)==2 else p[:2] for p in pts],sm,False); P,F=tube([(s.tx(y,z,out),y,z) for y,z in q],r,n); s.add(P,F,mat,mirror=mirror)
    def tail_solid(s,poly,mat,out,back,mirror=False):
        """a block following the tail face: 'out' proud of it, reaching 'back' behind it"""
        me=prism(poly,'x',0,1); me=me.refine_to_length(.04) if hasattr(me,'refine_to_length') else me.refine(6)
        M=me.warp(lambda v:(float(s.tx(v[1],v[2]))-out+(out+back)*v[0],v[1],v[2])); s.add_man(M,mat,35)
        if mirror: s.add_man(M.mirror([0,1,0]),mat,35)
    def holes(s,y,z,r,depth=.30,mat='dark'):
        for sg in((1,-1) if y>.02 else (1,)): x=s.tx(y,z); s.cutman(Manifold.cylinder(depth+.2,r,r,48).rotate([0,90,0]).translate([x-.2,sg*y,z]),mat)
    def exhaust(s,y,z,r,out=.03,mat='metal',rim='black'):
        """a rolled-lip tailpipe sitting in its own recess"""
        s.holes(y,z,r*1.22); x=float(s.tx(y,z)); m=y>.02
        prof=[(r*.86,-.16),(r,-.16),(r,out-.012),(r*1.03,out-.004),(r*1.02,out+.002),(r*.96,out+.003),(r*.90,out-.006),(r*.86,out-.03)]
        P,F=revolve(prof,48); P=P[:,[1,0,2]]*[-1,1,1]+[x,y,z]; s.add(P,F[:,::-1],mat,mirror=m)
        P,F=revolve([(r*.87,-.10),(.0005,-.10),(.0005,-.11),(r*.87,-.11)],32); s.add(P[:,[1,0,2]]*[-1,1,1]+[x,y,z],F[:,::-1],'dark',mirror=m)
        P,F=revolve([(r*1.22,-.012),(r*1.30,-.012),(r*1.31,.003),(r*1.27,.007),(r*1.21,.004)],48); s.add(P[:,[1,0,2]]*[-1,1,1]+[x,y,z],F[:,::-1],rim,mirror=m)
    def number_plate(s,z,hw=.235,hh=.055):
        r=lambda a,b,c:Polygon([(-a+c,-b),(a-c,-b),(a,-b+c),(a,b-c),(a-c,b),(-a+c,b),(-a,b-c),(-a,-b+c)])
        mv=lambda P:Polygon([(u,v+z) for u,v in P.exterior.coords]); s.tail_solid(mv(r(hw+.012,hh+.012,.012)),'black',.007,.02); s.tail_solid(mv(r(hw,hh,.006)),'plate',.0105,.01)
    def diffuser(s,ys,x0,ztop,hw,mat='dark',zb=.150,lip=True):
        """carbon ramp under the tail with swept fins and end fences"""
        s.tint(Polygon([(-hw,.05),(hw,.05),(hw,ztop),(-hw,ztop)]),'x',(-3,x0-.02),'dark',mirror=False)
        xe=float(s.tx(0,ztop))
        f=Polygon(spl([(x0,zb+.02,'c'),(xe+.30,zb+.015,'c'),(xe+.13,zb+.075),(xe+.03,zb+.16),(xe-.005,ztop-.045,'c'),(xe+.02,ztop+.02,'c'),(xe+.22,ztop-.02,'c'),(x0,zb+.09,'c')],6))
        for y in ys:
            for sg in((1,-1) if abs(y)>1e-3 else (1,)): s.add_man(prism(f,'y',sg*y-.006,sg*y+.006),mat)
        for sg in(1,-1): s.add_man(prism(f.buffer(.004),'y',sg*hw-.006,sg*hw+.006),mat)
    def _pr(s,poly,axis,a,b):
        return prism(poly,axis,a,b)
    def region(s,poly,axis,rng,mirror=True):
        c=prism(poly,axis,*rng)
        if mirror:
            c=c+c.mirror([0,1,0])
        return c
    def patch(s,poly,axis,rng,depth,mat,gap=0.003,floor='dark',keep=True,sink=0.0,mirror=True):
        """uniform-depth recess with an inset cover plate made of the original surface"""
        if not (axis=='x' and rng[1]<0): poly=ease(poly,mat=='glass')
        c=s.region(poly,axis,rng,mirror); cid=c.as_original(); s.src[cid.original_id()]=floor
        inn=s.inn(depth); s.src[inn.original_id()]=floor
        shell=(cid-inn) if s.tail and axis=='x' and rng[1]<0 else (cid^s.B0)-inn  # tail: cut past the skin so no coincident faces are left
        if keep:
            p=Polygon(poly) if isinstance(poly,np.ndarray) else poly
            q=p.buffer(-gap); c2=s.region(q,axis,rng,mirror)
            cov=(c2^s.B0)-s.inn(max(0.004,min(depth*0.6,0.012)))
            s.parts.append(('man',cov,{s.idB:mat},'dark',sink))
        s.trimcov(shell,keep)
        s.B=s.B-shell
    def trimcov(s,M,skiplast=False):
        n=len(s.parts)-(1 if skiplast else 0)
        for i in range(n):
            p=s.parts[i]
            if p[0]=='man' and p[4]==0: s.parts[i]=('man',p[1]-M,*p[2:])
    def line(s,pts,axis,rng,w=0.004,depth=0.012,mirror=True,mat='seam',closed=False,clip=None):
        pts=np.asarray(pts,float); pts=soft(pts,False) if not closed and 3<=len(pts)<=12 else pts
        l=LineString(pts) if not closed else Polygon(pts).exterior; q=l.buffer(w/2,cap_style='flat')
        if clip is not None: q=q.intersection(Polygon(clip).buffer(-.001))
        s.patch(q,axis,rng,depth,mat,keep=False,mirror=mirror,floor=mat)
    def onbody(s,A,axis='y',up=.004):
        """points (x,z) -> on the flank, or (x,y) -> on the roof, standing 'up' proud of the skin"""
        P,N,F=s.body.mesh(); i,j,k={'y':(0,2,1),'z':(0,1,2),'x':(1,2,0)}[axis]; T=P[F]; TN=N[F]; out=[]
        for a,b in A:
            for tr in range(60):
                p=T[:,:,[i,j]]-[a,b]; c=[p[:,(m+1)%3,0]*p[:,(m+2)%3,1]-p[:,(m+1)%3,1]*p[:,(m+2)%3,0] for m in range(3)]; d=c[0]+c[1]+c[2]; ok=(np.abs(d)>1e-12)&(np.minimum.reduce([x*np.sign(d) for x in c])>=-1e-12)
                if ok.any(): break
                b=b-.004*np.sign(b) # off the top edge: slide back on
            w=np.stack(c,1)[ok]/d[ok][:,None]; h=(T[ok][:,:,k]*w).sum(1); up_=up; m=int(np.argmax(h)); n=(TN[ok][m]*w[m][:,None]).sum(0); n/=np.linalg.norm(n)+1e-9
            q=np.zeros(3); q[i]=a; q[j]=b; q[k]=h[m]; out.append(q+n*up)
        return np.array(out)
    def splitter(s,xc,k,yw,p,z,xb=1.72,t=.020,curl=.075,mat='carbon'):
        """thin lofted front lip: rounded nose, ends that sweep up and die into the arch"""
        S=[]
        for y in np.linspace(-yw,yw,61):
            a=abs(y)/yw; e=max(0,(a-.80)/.20); x=xc-k*a**p-.05*e*e; c=max(.16,x-xb); S.append((y,x,z+curl*e*e,c,-1.5,t*(1-.45*e)/c,0))
        P,F=wing(S); s.add(P,F,mat)
    def skirt(s,K,z,hw=.075,ht=.011,mat='carbon'):
        """tapered sill blade following outer edge knots K=[(x,y)..]"""
        xs=np.linspace(K[0][0],K[-1][0],60); k=np.array(sorted(K)); y=np.interp(xs,k[:,0],k[:,1]); y=gaussian_filter1d(y,3,mode='nearest'); u=np.linspace(0,1,60); e=np.minimum(1,np.minimum(u,1-u)/.16); f=np.sqrt(np.clip(1-(1-e)**2,0.004,1))
        P,F=sweep(np.stack([xs,y-hw*(.35+.65*f),z+.030*(1-f)+.02*u],1),hw*f,ht*(.35+.65*f)); s.add(P,F,mat,mirror=True)
    def tint(s,poly,axis,rng,mat,mirror=True,gap=0.0):
        """recolour region of the surface flush"""
        s.patch(poly,axis,rng,0.006,mat,gap=gap,floor=mat,mirror=mirror)
    def cut(s,poly,axis,rng,mat='dark',mirror=True):
        c=s.region(ease(poly) if axis!='x' or rng[1]>0 else poly,axis,rng,mirror).as_original(); s.src[c.original_id()]=mat; s.trimcov(c); s.B=s.B-c
    def cutman(s,M,mat='dark'):
        M=M.set_properties(3,lambda p,o:[0,0,0]).as_original(); s.src[M.original_id()]=mat; s.trimcov(M); s.B=s.B-M
    def add(s,P,F,mat,N=None,mirror=False,smooth=40):
        P=np.asarray(P,float);F=np.asarray(F,int); s.parts.append(('raw',P,F,mat,N,smooth))
        if mirror:
            Q=P*[1,-1,1]; NN=None if N is None else N*[1,-1,1]; s.parts.append(('raw',Q,F[:,::-1],mat,NN,smooth))
    def add_man(s,M,mat,smooth=30):
        me=M.to_mesh(); s.add(np.array(me.vert_properties)[:,:3],np.array(me.tri_verts),mat,smooth=smooth)
    def arch(s,x,r,z,y0=.55,y1=1.15):
        for sg in(1,-1): s.cutman(Manifold.cylinder(y1-y0,r,r,96).rotate([90,0,0]).translate([x,y1 if sg>0 else -y0,z]),'dark')
    def pipe(s,c,r,l,mat='bronze',mirror=True):
        P,F=revolve([(r,0),(r,l),(r*.86,l+.004),(r*.80,l-.012),(r*.80,0)],32); s.add(P[:,[1,0,2]]*[-1,1,1]+c,F[:,::-1],mat,mirror=mirror)
        P,F=revolve([(r*.82,l*.35),(.0005,l*.35),(.0005,l*.25),(r*.82,l*.25)],32); s.add(P[:,[1,0,2]]*[-1,1,1]+c,F[:,::-1],'dark',mirror=mirror)
    def collect(s):
        D=s.B.decompose(); s.B=max(D,key=lambda d:d.volume()); out={}
        def push(mat,P,N,F):
            o=out.setdefault(mat,[[],[],[],0]); o[0].append(P);o[1].append(N);o[2].append(F+o[3]);o[3]+=len(P)
        def man(M,src,default,sink=0.0):
            if M.is_empty(): print('  empty patch',set(src.values())); return
            me=M.to_mesh(); vp=np.array(me.vert_properties); T=np.array(me.tri_verts); ri=np.array(me.run_index); ro=np.array(me.run_original_id)
            mats=np.empty(len(T),object)
            for k in range(len(ro)): mats[ri[k]//3:ri[k+1]//3]=src.get(ro[k],default)
            isb=np.zeros(len(T),bool)
            for k in range(len(ro)): isb[ri[k]//3:ri[k+1]//3]= ro[k]==s.idB
            P=vp[:,:3][T]; fn=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]); ar=np.linalg.norm(fn,axis=1); ok=ar>1e-10; fn/=np.maximum(ar,1e-12)[:,None]
            NN=np.repeat(fn[:,None],3,1)
            pn=vp[:,3:6][T]; l=np.linalg.norm(pn,axis=2,keepdims=True); g=isb&(l[:,:,0].min(1)>0.3); pn=pn/np.maximum(l,1e-6)
            fl=(pn*fn[:,None]).sum(2,keepdims=True); 
            use=g[:,None]&(fl[:,:,0]>0.2); NN=np.where(use[:,:,None],pn,NN)
            if sink: P=P-NN*sink
            for m in set(mats):
                k=(mats==m)&ok
                if m is None or not k.any(): continue
                p=P[k].reshape(-1,3);n=NN[k].reshape(-1,3); key=np.round(np.hstack([p*20000,n*200])).astype(np.int64)
                _,ix,inv=np.unique(key,axis=0,return_index=True,return_inverse=True)
                push(m,p[ix],n[ix],inv.reshape(-1,3))
        man(s.B,s.src,'dark')
        for p in s.parts:
            if p[0]=='man': man(p[1],p[2],p[3],p[4])
            else:
                _,P,F,mat,N,sm=p
                if N is None: P,N,F=smooth_normals(P,F,sm)
                push(mat,P,N,F)
        return {k:(np.concatenate(v[0]),np.concatenate(v[1]),np.concatenate(v[2])) for k,v in out.items()}

def smooth_normals(P,F,ang):
    _,ix,inv=np.unique(np.round(P*50000).astype(np.int64),axis=0,return_index=True,return_inverse=True); W=inv.ravel()[F]
    v=P[F]; fn=np.cross(v[:,1]-v[:,0],v[:,2]-v[:,0]); ar=np.linalg.norm(fn,axis=1); k=ar>1e-12; F=F[k];W=W[k];fn=fn[k];ar=ar[k]; un=fn/ar[:,None]
    ca=np.cos(np.radians(ang)); order=np.argsort(W.ravel(),kind='stable'); wv=W.ravel()[order]; fi=np.repeat(np.arange(len(F)),3)[order]
    st=np.searchsorted(wv,np.arange(len(ix)));en=np.searchsorted(wv,np.arange(len(ix)),side='right')
    CN=np.zeros((len(F)*3,3))
    for a,b in zip(st,en):
        if b<=a: continue
        f=fi[a:b]; U=un[f]; m=(U@U.T)>ca; n=m@fn[f]; CN[order[a:b]]=n
    CN/=np.maximum(np.linalg.norm(CN,axis=1,keepdims=True),1e-12); CP=P[F].reshape(-1,3)
    key=np.round(np.hstack([CP*50000,CN*200])).astype(np.int64); _,ix,inv=np.unique(key,axis=0,return_index=True,return_inverse=True)
    return CP[ix],CN[ix],inv.reshape(-1,3)

# ---------- generic solids ----------
def grid(G,cu=False,cv=False,flip=False):
    n,m=G.shape[:2]; i,j=np.meshgrid(np.arange(n if cu else n-1),np.arange(m if cv else m-1),indexing='ij'); i=i.ravel();j=j.ravel()
    a=i*m+j;b=i*m+(j+1)%m;c=((i+1)%n)*m+(j+1)%m;d=((i+1)%n)*m+j
    F=np.concatenate([np.stack([a,b,c],1),np.stack([a,c,d],1)]); 
    return G.reshape(-1,3),(F[:,::-1] if flip else F)
def tube(path,r,n=10):
    path=np.asarray(path,float); t=np.gradient(path,axis=0); t/=np.linalg.norm(t,axis=1,keepdims=True); up=np.array([0,0,1.]); G=[]
    r=np.broadcast_to(r,(len(path),)) 
    for p,d,rr in zip(path,t,r):
        a=np.cross(d,up); 
        if np.linalg.norm(a)<1e-3:a=np.array([0,1.,0])
        a/=np.linalg.norm(a); b=np.cross(a,d); th=np.linspace(0,2*np.pi,n,endpoint=False)
        G.append(p+rr*(np.cos(th)[:,None]*a+np.sin(th)[:,None]*b))
    P,F=grid(np.array(G),cv=True); k=len(P); m=len(path)
    P=np.vstack([P,path[0],path[-1]]); j=np.arange(n); F=np.vstack([F,np.stack([np.full(n,k),(j+1)%n,j],1),np.stack([np.full(n,k+1),(m-1)*n+j,(m-1)*n+(j+1)%n],1)])
    return P,F
def soft(P,closed,it=3,k=.22):
    """Chaikin corner cutting: straight runs stay straight, corners turn into tight curves"""
    P=np.asarray(P,float)
    for _ in range(it):
        A=P if closed else P[:-1]; B=np.roll(P,-1,0) if closed else P[1:]; Q=np.stack([A*(1-k)+B*k,A*k+B*(1-k)],1).reshape(-1,2); P=Q if closed else np.vstack([P[0],Q[1:-1],P[-1]])
    return P
def ease(p,glass=False,r=.010):
    p=Polygon(p) if isinstance(p,np.ndarray) else p
    if p.geom_type!='Polygon' or len(p.interiors): return p
    q=np.array(p.exterior.coords)[:-1]
    if glass and len(q)<=16: return Polygon(soft(q,True))
    if len(q)>16: return p
    w=np.ptp(q,0).min(); r=min(r,w*.18); e=p.buffer(-r,quad_segs=4).buffer(2*r,quad_segs=4).buffer(-r,quad_segs=4); return e if e.geom_type=='Polygon' and e.area>.8*p.area else p
def sweep(path,hw,ht,n=24,pw=.55):
    """flat superelliptic section swept along a path"""
    path=np.asarray(path,float); t=np.gradient(path,axis=0); t/=np.linalg.norm(t,axis=1,keepdims=True); th=np.linspace(0,2*np.pi,n,endpoint=False); f=lambda v:np.sign(v)*np.abs(v)**pw; G=[]
    for p,d,a,b in zip(path,t,hw,ht):
        s=np.cross(d,[0,0,1.]); s/=np.linalg.norm(s); u=np.cross(s,d); G.append(p+(f(np.cos(th))*a)[:,None]*s+(f(np.sin(th))*b)[:,None]*u)
    G=np.array(G); P,F=grid(G,cv=True); k=len(P); m=len(G); j=np.arange(n); P=np.vstack([P,G[0].mean(0),G[-1].mean(0)])
    F=np.vstack([F,np.stack([np.full(n,k),(j+1)%n,j],1),np.stack([np.full(n,k+1),(m-1)*n+j,(m-1)*n+(j+1)%n],1)]); v=P[F]
    if (v[:,0]*np.cross(v[:,1],v[:,2])).sum()<0: F=F[:,::-1]
    return P,F
def rnd(p,r=.028):
    """soften the corners of a side plate"""
    p=Polygon(p); return p.buffer(-r).buffer(r,quad_segs=5)
def scoop(x,y,z,rx,ry,rz):
    """clean rounded air-curtain duct, mirrored"""
    m=Manifold.sphere(1,40).scale([rx,ry,rz]).translate([x,y,z]); return m+m.mirror([0,1,0])
def hull_box(a,b):
    return Manifold.cube([b[0]-a[0],b[1]-a[1],b[2]-a[2]]).translate(list(a))
def airfoil(c,t=0.12,cam=-0.05,n=18):
    u=(1-np.cos(np.linspace(0,np.pi,n)))/2; yt=5*t*(0.2969*np.sqrt(u)-0.126*u-0.3516*u**2+0.2843*u**3-0.1036*u**4); yc=cam*4*u*(1-u)
    return np.vstack([np.stack([-u*c,(yc+yt)*c],1),np.stack([-u[::-1][1:-1]*c,((yc-yt)*c)[::-1][1:-1]],1)])
def wing(secs):
    """secs: list of (y,x_lead,z,chord,aoa_deg,thick,cam)"""
    G=[]
    for y,x,z,c,a,t,cam in secs:
        q=airfoil(c,t,cam); a=np.radians(a); R=np.array([[np.cos(a),-np.sin(a)],[np.sin(a),np.cos(a)]]); q=q@R; G.append(np.stack([x+q[:,0],np.full(len(q),y),z+q[:,1]],1))
    G=np.array(G); P,F=grid(G,cv=True); m=G.shape[1]; k=len(P); n=len(G); j=np.arange(m)
    P=np.vstack([P,G[0].mean(0),G[-1].mean(0)]); F=np.vstack([F,np.stack([np.full(m,k),(j+1)%m,j],1),np.stack([np.full(m,k+1),(n-1)*m+j,(n-1)*m+(j+1)%m],1)])
    v=P[F]; 
    if (v[:,0]*np.cross(v[:,1],v[:,2])).sum()<0: F=F[:,::-1]
    return P,F
def plate(poly,axis,a,b): 
    M=prism(poly,axis,a,b); return M

# ---------- wheels: axis y, outboard +y, centre origin ----------
def revolve(prof,n=72,closed=True):
    th=np.linspace(0,2*np.pi,n,endpoint=False); prof=np.asarray(prof,float)
    G=np.stack([np.stack([r*np.cos(th),np.full(n,y),r*np.sin(th)],1) for r,y in prof]); P,F=grid(G,cu=closed,cv=True)
    v=P[F]; 
    if (v[:,0]*np.cross(v[:,1],v[:,2])).sum()<0:F=F[:,::-1]
    return P,F
def make_wheel(R,w,rim,design,rim_mat='rim',lip_mat='rim',cal_mat='caliper',disc=0.19,cl=True,cap_mat='metal'):
    """returns dict mat->(P,N,F) for a spinning set and a static (caliper) set"""
    spin={};stat={}
    def put(D,mat,P,F,sm=35):
        P,N,F=smooth_normals(np.asarray(P,float),np.asarray(F),sm); o=D.setdefault(mat,[[],[],[],0]); o[0].append(P);o[1].append(N);o[2].append(F+o[3]);o[3]+=len(P)
    h=w/2; s=R-rim
    # tyre with shoulder, sidewall bulge and tread grooves
    tp=[(rim-0.006,h*0.80),(rim+0.010,h*0.92),(rim+s*0.35,h*1.02),(rim+s*0.62,h*1.03),(rim+s*0.84,h*0.985),(R-0.006,h*0.90),(R-0.001,h*0.80)]
    gro=[]
    for g in(0.52,0.18,-0.18,-0.52): gro+=[(R,h*g+0.0065),(R-0.007,h*g+0.005),(R-0.007,h*g-0.005),(R,h*g-0.0065)]
    tp=tp+gro+[(r,-y) for r,y in tp[::-1]]; tp+=[(rim-0.012,-h*0.8),(rim-0.012,h*0.78)]
    put(spin,'tyre',*revolve(tp,96),sm=28)
    # barrel
    bo=h*0.86
    rp=[(rim+0.006,bo),(rim+0.004,bo+0.006),(rim-0.010,bo+0.004),(rim-0.018,bo-0.010),(rim-0.022,bo-0.05),(rim-0.034,0),(rim-0.034,-bo*0.9),(rim+0.004,-bo),(rim-0.008,-bo*0.85),(rim-0.012,0),(rim-0.004,bo-0.04)]
    put(spin,lip_mat,*revolve(rp,96))
    # spokes
    design(lambda mat,P,F,sm=30:put(spin,mat,P,F,sm),rim-0.016,bo)
    # disc
    dr=disc; dy=-0.012; holes=[]
    pr=[(dr,dy+0.017),(dr*0.52,dy+0.017),(dr*0.52,dy-0.017),(dr,dy-0.017)]; put(spin,'disc',*revolve(pr,72),sm=20)
    put(spin,'dark',*revolve([(dr*0.55,dy+0.03),(0.02,dy+0.03),(0.02,dy-0.03),(dr*0.55,dy-0.03)],40),sm=20)
    H=[] 
    for ring,(rr,k) in enumerate([(0.62,18),(0.76,18),(0.90,18)]):
        for i in range(k):
            a=2*np.pi*(i+ring*0.33)/k; c=np.array([rr*dr*np.cos(a),0,rr*dr*np.sin(a)]); th=np.linspace(0,2*np.pi,8,endpoint=False)
            H.append(np.vstack([c+[0,dy+0.0176,0],c+np.stack([0.0045*np.cos(th),np.full(8,dy+0.0176),0.0045*np.sin(th)],1)]))
    P=np.vstack(H);F=[]
    for i in range(len(H)): F+=[[i*9,i*9+1+(j+1)%8,i*9+1+j] for j in range(8)]
    put(spin,'dark',P,F)
    # caliper (static): arc block
    a0,a1=np.radians(150),np.radians(222); th=np.linspace(a0,a1,22); ri,ro=dr*0.60,min(dr*1.10,rim-0.045); yy=[dy+0.055,dy-0.055]
    G=[]
    for k,t in enumerate(th):
        e=min(k,21-k)/4; e=min(1,e); r2=ri+(ro-ri)*(0.80+0.20*e); y0=dy+0.030+0.030*e; c,q=np.cos(t),np.sin(t)
        pts=[(ri,y0-0.01),(ri+0.01,y0),(r2-0.012,y0),(r2,y0-0.012),(r2,-y0+2*dy),(ri,-y0+2*dy)]; G.append([[r*c,y,r*q] for r,y in pts])
    G=np.array(G);P,F=grid(G,cv=True); m=6;k=len(P); P=np.vstack([P,G[0].mean(0),G[-1].mean(0)]);j=np.arange(m)
    F=np.vstack([F,np.stack([np.full(m,k),(j+1)%m,j],1),np.stack([np.full(m,k+1),21*m+j,21*m+(j+1)%m],1)]); v=P[F]
    if (v[:,0]*np.cross(v[:,1],v[:,2])).sum()<0:F=F[:,::-1]
    put(stat,cal_mat,P,F,30)
    fin=lambda D:{k:(np.concatenate(v[0]),np.concatenate(v[1]),np.concatenate(v[2])) for k,v in D.items()}
    return fin(spin),fin(stat)
def spokes(n,mat,rh,secs,face_mat=None,twist=0.0,split=0.0,centre='metal',cr=0.034,phase=0.0,hub=0.07):
    """secs: list of (t 0..1, halfwidth, y_front frac, depth, ang offset)"""
    def f(put,rr,bo):
        for i in range(n):
            for sg in ((1,-1) if split else (1,)):
                G=[]
                for t,hw,yf,dp,ao in secs:
                    r=rh+(rr-rh)*t; a=2*np.pi*i/n+phase+sg*(split*t**1.0)+ao*(sg if split else 1)+twist*t; y=bo*yf
                    c=np.array([np.cos(a),0,np.sin(a)]); tt=np.array([-np.sin(a),0,np.cos(a)]); o=np.array([0,1.,0]); ch=min(hw*0.35,0.006)
                    G.append([r*c+tt*u+o*v for u,v in[(-hw,y-dp),(-hw,y-ch),(-hw+ch,y),(hw-ch,y),(hw,y-ch),(hw,y-dp)]])
                G=np.array(G);P,F=grid(G,cv=True);m=6;k=len(P);nn=len(G);P=np.vstack([P,G[0].mean(0),G[-1].mean(0)]);j=np.arange(m)
                F=np.vstack([F,np.stack([np.full(m,k),(j+1)%m,j],1),np.stack([np.full(m,k+1),(nn-1)*m+j,(nn-1)*m+(j+1)%m],1)]);v=P[F]
                if (v[:,0]*np.cross(v[:,1],v[:,2])).sum()<0:F=F[:,::-1]
                put(mat,P,F,25)
        yh=bo*secs[0][2]
        put(mat,*revolve([(hub,yh-0.004),(hub-0.006,yh),(cr,yh+0.002),(0.001,yh+0.002),(0.001,yh-0.06),(hub,yh-0.06)],40))
        put(centre,*revolve([(cr,yh+0.001),(cr*0.95,yh+0.014),(cr*0.7,yh+0.018),(0.0005,yh+0.018),(0.0005,yh)],24 if cr>0.03 else 20))
    return f

# ---------- GLB ----------
MATS={'paint':((.8,.8,.8),.3,.25),'paint2':((.02,.02,.02),.2,.3),'carbon':((.03,.03,.032),.1,.35),'black':((.012,.012,.013),0,.12),'glass':((.01,.012,.014),0,.03),'dark':((.008,.008,.009),0,.7),
'mesh':((.02,.02,.02),.4,.5),'lens':((.6,.65,.7),0,.02),'lampin':((.05,.05,.055),.6,.3),'drl':((1,1,1),0,.3),'tail':((.5,.0,.0),0,.2),'tailglass':((.12,.0,.004),0,.06),'metal':((.7,.7,.72),1,.25),'accent':((.8,.02,.02),0,.3),
'tyre':((.018,.018,.018),0,.85),'rim':((.05,.05,.055),.8,.35),'rim2':((.6,.6,.62),1,.25),'disc':((.35,.33,.31),.9,.35),'caliper':((.75,.02,.02),0,.3),'plate':((.8,.8,.8),0,.5),'interior':((.12,.1,.09),0,.8),'badge':((.8,.65,.1),.3,.3),'bronze':((.55,.4,.27),1,.3),'seam':((.1,.1,.1),0,.6)}
def write_glb(path,nodes):
    """nodes: list of (name,translation(car space),{mat:(P,N,F)})"""
    buf=bytearray();bv=[];acc=[];mats=[];mi={};meshes=[];nd=[]
    def add(a,tgt,ct,ty,mm=False):
        while len(buf)%4:buf.append(0)
        b=a.tobytes();bv.append(dict(buffer=0,byteOffset=len(buf),byteLength=len(b),target=tgt));buf.extend(b)
        d=dict(bufferView=len(bv)-1,componentType=ct,count=len(a) if ty!='SCALAR' else a.size,type=ty)
        if mm:d['min']=a.min(0).tolist();d['max']=a.max(0).tolist()
        acc.append(d);return len(acc)-1
    cv=lambda P:np.stack([-P[:,1],P[:,2],-P[:,0]],1).astype(np.float32)
    for name,tr,D in nodes:
        pr=[]
        for mat,(P,N,F) in D.items():
            if mat not in mi:
                mi[mat]=len(mats);c,me,ro=MATS[mat];mats.append(dict(name=mat,pbrMetallicRoughness=dict(baseColorFactor=[*c,1],metallicFactor=me,roughnessFactor=ro)))
            pr.append(dict(attributes=dict(POSITION=add(cv(P),34962,5126,'VEC3',True),NORMAL=add(cv(N),34962,5126,'VEC3')),indices=add(F.astype(np.uint32).ravel(),34963,5125,'SCALAR'),material=mi[mat]))
        meshes.append(dict(name=name,primitives=pr));t=cv(np.array([tr],float))[0].tolist();nd.append(dict(name=name,mesh=len(meshes)-1,translation=t))
    j=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=list(range(len(nd))))],nodes=nd,meshes=meshes,materials=mats,accessors=acc,bufferViews=bv,buffers=[dict(byteLength=len(buf))])
    js=json.dumps(j).encode();js+=b' '*(-len(js)%4);buf.extend(b'\0'*(-len(buf)%4))
    open(path,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(js)+len(buf))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(buf),b'BIN\0')+buf)
    return sum(len(v[2]) for _,_,D in nodes for v in D.values())
