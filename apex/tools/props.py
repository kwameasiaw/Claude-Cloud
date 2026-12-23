"""Trees (LOD0/LOD1 + rendered impostor) and rocks -> glb"""
import numpy as np, json, struct, os, sys, math
D=os.path.dirname(os.path.abspath(__file__)); out=D+'/../game/assets/props/'
class MB:
    def __init__(s): s.d={}
    def add(s,mat,P,N,UV,C,F):
        o=s.d.setdefault(mat,[[],[],[],[],[],0]); 
        for k,a in enumerate((P,N,UV,C)): o[k].append(np.asarray(a,np.float32))
        o[4].append(np.asarray(F)+o[5]); o[5]+=len(P)
def glb(path,meshes):
    buf=bytearray();bv=[];acc=[];mats=[];mi={};ms=[]
    def add(a,t,ct,ty,mm=False):
        while len(buf)%4:buf.append(0)
        b=a.tobytes();bv.append(dict(buffer=0,byteOffset=len(buf),byteLength=len(b),target=t));buf.extend(b);d=dict(bufferView=len(bv)-1,componentType=ct,count=a.size if ty=='SCALAR' else len(a),type=ty)
        if mm:d['min']=a.min(0).tolist();d['max']=a.max(0).tolist()
        acc.append(d);return len(acc)-1
    for n,m in meshes:
        pr=[]
        for mat,o in m.d.items():
            if mat not in mi: mi[mat]=len(mats);mats.append(dict(name=mat,doubleSided=True,pbrMetallicRoughness=dict(baseColorFactor=[1,1,1,1],metallicFactor=0,roughnessFactor=.9)))
            P,N,U,C=[np.concatenate(o[k]).astype(np.float32) for k in range(4)]; cv=lambda P:np.ascontiguousarray(np.stack([P[:,0],P[:,2],-P[:,1]],1))
            pr.append(dict(attributes=dict(POSITION=add(cv(P),34962,5126,'VEC3',True),NORMAL=add(cv(N),34962,5126,'VEC3'),TEXCOORD_0=add(U,34962,5126,'VEC2'),COLOR_0=add(C,34962,5126,'VEC4')),indices=add(np.concatenate(o[4]).astype(np.uint32).ravel(),34963,5125,'SCALAR'),material=mi[mat]))
        ms.append(dict(name=n,primitives=pr))
    j=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=list(range(len(ms))))],nodes=[dict(name=m['name'],mesh=i) for i,m in enumerate(ms)],meshes=ms,materials=mats,accessors=acc,bufferViews=bv,buffers=[dict(byteLength=len(buf))])
    js=json.dumps(j).encode();js+=b' '*(-len(js)%4);buf.extend(b'\0'*(-len(buf)%4));open(path,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(js)+len(buf))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(buf),b'BIN\0')+buf)
def nz(v): return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
def limb(m,path,rad,n=7):
    path=np.array(path,float);t=nz(np.gradient(path,axis=0));P=[];N=[];U=[];C=[];L=0
    for i,(p,d,r) in enumerate(zip(path,t,rad)):
        a=nz(np.cross(d,[.3,.95,.1]));b=np.cross(a,d); th=np.linspace(0,2*np.pi,n+1)
        if i:L+=np.linalg.norm(path[i]-path[i-1])
        q=np.cos(th)[:,None]*a+np.sin(th)[:,None]*b;P.append(p+r*q);N.append(q);U.append(np.stack([np.linspace(0,max(1,round(rad[0]*4)),n+1),np.full(n+1,L/2)],1));C.append(np.tile([.55+.45*min(1,p[2]/2),min(1,p[2]/14)*.15,0,1],(n+1,1)))
    F=[]
    for i in range(len(path)-1):
        for j in range(n): a=i*(n+1)+j;b=a+1;c=b+n+1;e=a+n+1;F+=[[a,b,c],[a,c,e]]
    m.add('bark',np.concatenate(P),np.concatenate(N),np.concatenate(U),np.concatenate(C),F)
def card(m,mat,root,up,side,h,w,cen,ao,wind,bend=0,seg=1,nmix=.8,uv=(0,0,1,1),anchor=0.0):
    up=nz(up);side=nz(side-up*np.dot(side,up));nrm=np.cross(side,up);P=[];N=[];U=[];C=[]
    for i in range(seg+1):
        t=i/seg;p=root+up*h*(t-anchor)+np.array([0,0,-bend*h*t*t])
        for s in(-.5,.5):
            q=p+side*w*s;P.append(q);r=nz(q-cen);N.append(nz(r*nmix+nrm*(1-nmix)*np.sign(np.dot(nrm,r)+1e-6)));U.append([uv[0]+(s+.5)*(uv[2]-uv[0]),uv[3]-t*(uv[3]-uv[1])]);C.append([ao,wind*(.4+.6*t),0,1])
    F=[]
    for i in range(seg): a=i*2;F+=[[a,a+1,a+3],[a,a+3,a+2]]
    m.add(mat,P,N,U,C,F)
def broad(seed,H,cw,ch,base,n,size,trunk):
    """three levels: lod0 real branches and small leaf sprays, lod1 medium, lod2 far"""
    L=[]
    for lod in(0,1,2):
        r=np.random.default_rng(seed);m=MB();cen=np.array([0,0,base+ch*.5]); tw=np.cumsum(np.vstack([[0,0,0],np.column_stack([r.normal(0,.10,(5,2)),np.full(5,(base+ch*.35)/5)])]),0)
        flare=np.linspace(trunk,trunk*.55,6); flare[0]*=1.45; limb(m,tw,flare,(12,8,5)[lod]); top=tw[-2]; tips=[]
        for i in range((9,7,3)[lod]):
            a=2*np.pi*i/(9 if lod==0 else 7)+r.uniform(-.3,.3);e=cen+np.array([math.cos(a)*cw*.33,math.sin(a)*cw*.33,r.uniform(-.1,.28)*ch]);st=tw[3]+(tw[5]-tw[3])*r.uniform(0,.8) if lod==0 else top;mid=(st+e)/2+np.array([0,0,-.05*ch])+r.normal(0,.06*cw,3)*(lod==0);limb(m,[st,(st+mid)/2+r.normal(0,.04*cw,3),mid,e] if lod==0 else [st,mid,e],[trunk*.42,trunk*.34,trunk*.24,trunk*.08] if lod==0 else [trunk*.45,trunk*.28,trunk*.1],(6,5,4)[lod])
            if lod==0:
                for k in range(3):
                    q=mid+(e-mid)*r.uniform(0,.7);d=nz(nz(e-mid)+r.normal(0,.7,3)+np.array([0,0,.25]));z=q+d*cw*r.uniform(.10,.17);limb(m,[q,(q+z)/2+np.array([0,0,-.03*cw]),z],[trunk*.15,trunk*.10,trunk*.04],4)
        k=(int(n*3.4),n,n//4)[lod]; sz=size*(.60,1.,1.75)[lod]; rr=np.random.default_rng(seed+5)
        lobes=[(cen+np.array([math.cos(a)*cw*.25,math.sin(a)*cw*.25,rr.uniform(-.16,.2)*ch]),rr.uniform(.27,.36)) for a in np.linspace(0,2*np.pi,6)[:-1]]+[(cen+np.array([0,0,ch*.22]),.33)]
        for i in range(k):
            lc,lr=lobes[i%len(lobes)]; d=nz(r.normal(0,1,3)); d[2]=abs(d[2])*.9-.25; q=r.uniform(.55 if lod else .42,1)**.5; p=lc+d*q*np.array([cw,cw,ch*1.05])*lr
            up=nz(d*.6+np.array([0,0,.6 if lod else .25])+r.normal(0,.35 if lod else .55,3)); side=r.normal(0,1,3); depth=np.linalg.norm((p-cen)/np.array([cw*.5,cw*.5,ch*.5])); ao=np.clip(.35+.65*depth**1.5,.3,1)*np.clip(.72+.28*(p[2]-base)/ch,0,1)
            card(m,'leaf',p,up,side,sz*r.uniform(.75,1.25),sz*r.uniform(.75,1.25),(cen-np.array([0,0,ch*.2]))*.45+(lc-np.array([0,0,ch*.12]))*.55,ao,.5,anchor=.5,bend=.10 if lod==0 else 0,nmix=.8 if lod else .72)
        L.append(('lod%d'%lod,m))
    return L
def bush(seed,h,w,n,size):
    L=[]
    for lod in(0,1):
        r=np.random.default_rng(seed);m=MB();lb=[(np.array([r.uniform(-.3,.3)*w,r.uniform(-.3,.3)*w,h*r.uniform(.30,.55)]),r.uniform(.55,.95)) for _ in range(5)]
        for i in range(n if lod==0 else n//4):
            c,k=lb[i%5];d=nz(r.normal(0,1,3));d[2]=abs(d[2])*.95-.12;p=c+d*np.array([w*.42,w*.42,h*.50])*k*r.uniform(.55,1)**.5;p[2]=max(p[2],.06);z=size*r.uniform(.75,1.3)*(1 if lod==0 else 1.9);ao=np.clip(.32+.75*p[2]/h,.3,1)
            card(m,'leaf',p,nz(d*.5+np.array([0,0,.6])+r.normal(0,.45,3)),r.normal(0,1,3),z,z,np.array([0,0,-.1]),ao,.35,anchor=.45,nmix=.8)
        L.append(('lod%d'%lod,m))
    return L
def conifer(seed,H,w,rows,per,tr=.22,base=.10):
    L=[]
    for lod in(0,1,2):
        r=np.random.default_rng(seed);m=MB();limb(m,[[0,0,0],[.02,.01,H*.12],[.03,0,H*.4],[0,0,H*.97]],[tr*1.35,tr,tr*.65,.02],(10,7,4)[lod])
        R=(int(rows*1.35),rows,rows//2)[lod];pp=(per+1,per,per-1)[lod]
        for i in range(R):
            t=i/(R-1);z=H*(base+(1-base-.05)*t**.92);l=w*(1-t)**.82+.35
            for j in range(pp):
                a=2*np.pi*j/pp+i*2.4+r.uniform(-.25,.25);zz=z+r.uniform(-.5,.5)*H/R*(lod==0);d=np.array([math.cos(a),math.sin(a),.12-.35*(1-t)]);s0=np.cross(d,[0,0,1.]);s=nz(s0)+np.array([0,0,r.uniform(-.3,.3)]);ll=l*r.uniform(.72 if lod==0 else .82,1.18)*(1.12 if lod==2 else 1); cen=np.array([0,0,z-l*.6])
                if lod==0:
                    card(m,'leaf',np.array([0,0,zz]),d,s,ll,ll*.62,cen,np.clip(.46+.5*t,.42,1),.35,bend=.20,seg=3,nmix=.66)
                    for sg in(-1,1):
                        q=r.uniform(.30,.55);p=np.array([0,0,zz])+nz(d)*ll*q-np.array([0,0,.20*ll*q*q]);e=nz(nz(d)+nz(s0)*sg*.85+np.array([0,0,-.18])); card(m,'leaf',p,e,np.cross(e,[0,0,1.])+np.array([0,0,r.uniform(-.35,.35)]),ll*.55,ll*.40,cen,np.clip(.52+.5*t,.5,1),.45,bend=.14,seg=1,nmix=.66)
                else: card(m,'leaf',np.array([0,0,z]),d,s,ll,ll*(.95 if lod==1 else 1.3),cen,np.clip(.5+.5*t,.45,1),.35,bend=.16,seg=2 if lod==1 else 1,nmix=.7)
                if (i+j)%2==0: card(m,'leaf',np.array([0,0,zz-.05]),d-np.array([0,0,.25]),np.array([0,0,1.])+s*.5,ll*.95,ll*(.8 if lod else .55),cen,np.clip(.4+.5*t,.4,1),.35,bend=.1,seg=1,nmix=.7)
        for a in(0,1.05,2.1): card(m,'leaf',np.array([0,0,H*.86]),np.array([0,0,1.]),np.array([math.cos(a),math.sin(a),0]),H*.15,.9 if lod else .6,np.array([0,0,H*.8]),1,.4)
        L.append(('lod%d'%lod,m))
    return L
def cypress(seed,H,w,n):
    L=[]
    for lod in(0,1,2):
        r=np.random.default_rng(seed);m=MB();limb(m,[[0,0,0],[0,0,H*.5]],[.16,.08],(9,6,5)[lod])
        k=(int(n*4.2),int(n*1.9),n//2)[lod]
        for i in range(k):
            t=(i+.5)/k;z=.4+t*H*.88;rr=w*.5*math.sin(math.pi*min(1,.12+.88*t)**.75)**.8*(1+(.10*math.sin(t*23+i*.7)+r.uniform(-.10,.12))*(lod==0));a=i*2.399;d=np.array([math.cos(a),math.sin(a),0]);h=(.95,1.35,2.5)[lod]*(1-.35*t)
            card(m,'leaf',np.array([0,0,z])+d*rr*(.72 if lod==0 else .55),np.array([d[0]*.22,d[1]*.22,1])+r.normal(0,.10,3)*(lod==0),np.cross(d,[0,0,1.])+r.normal(0,.25 if lod else .5,3),h,h*.75,np.array([0,0,z-.4]),r.uniform(.7 if lod else .55,1),.25,nmix=.9 if lod else .78,anchor=.25)
        L.append(('lod%d'%lod,m))
    return L
def palm(seed,H,n):
    L=[]
    for lod in(0,1,2):
        r=np.random.default_rng(seed);m=MB();lean=r.uniform(.4,1.2);path=[[lean*(t**2),0,H*t] for t in np.linspace(0,1,7)];limb(m,path,np.array([.34,.24,.21,.19,.17,.16,.17]),(14,9,5)[lod]);top=np.array(path[-1])
        N0=(int(n*1.5),n,n//2+2)[lod]
        for i in range(N0):
            a=i*2.399;e=.95-(1.75 if lod==0 else 1.35)*(i/N0 if lod==0 else i/n);d=np.array([math.cos(a),math.sin(a),e]);card(m,'leaf',top,d,np.cross(d,[0,0,1.]),r.uniform(3.0,3.7),1.7 if lod<2 else 2.3,top-np.array([0,0,1.6]),np.clip(.75+.25*e,.5,1),.9,bend=.42+(.12 if lod==0 else 0),seg=(7,5,2)[lod],nmix=.75)
        L.append(('lod%d'%lod,m))
    return L
def rock(seed):
    import bmesh; from mathutils import noise,Vector
    L=[]; rg=np.random.default_rng(seed*17); planes=[(Vector(nz(rg.normal(0,1,3)*np.array([1,1,.8]))),rg.uniform(.60,.92)) for _ in range(17)]
    for lod,sub in((0,5),(1,4),(2,3)):
        bm=bmesh.new();bmesh.ops.create_icosphere(bm,subdivisions=sub,radius=1); o=Vector((seed*7.3,seed*3.1,0)); ao=[]
        for v in bm.verts:
            c=v.co.normalized();q=c*(1.02+.34*noise.noise(c*1.1+o)+.12*noise.noise(c*2.6+o))
            for ax,dd in planes:
                e=q.dot(ax)-dd-.05*noise.noise(c*3.1+ax*4)
                if e>-.03: q-=ax*(e if e>.03 else (e+.03)**2/.12)*.93
            st=noise.noise(Vector((q.x*1.2,q.y*1.2,q.z*7))+o); f=noise.fractal(q*4.2+o,.9,2.1,4); cr=max(0,.10-abs(noise.noise(q*1.9+o*2)))*1.3
            q*=1+.018*st+.030*f-cr*.42; v.co=Vector((q.x*1.18,q.y*.98,q.z*.78)); ao.append(np.clip(1-cr*4.2,.45,1)*np.clip(.72+.5*(v.co.z+.35),.5,1))
        bm.normal_update();m=MB();P=np.array([v.co for v in bm.verts]);N=np.array([v.normal for v in bm.verts]);F=[[v.index for v in f.verts] for f in bm.faces];C=np.tile([1.,0,0,1],(len(P),1));C[:,0]=ao;m.add('rock',P,N,P[:,:2]*.5,C,F);L.append(('lod%d'%lod,m))
    return L
B={'bush0':bush(21,1.25,1.9,150,.62),'bush1':bush(22,.75,1.35,110,.46),'bush2':bush(23,1.9,2.4,190,.80)}
T={'oak':('leaf_broad',broad(1,9,8.5,7.0,1.9,190,2.0,.30)),'oak2':('leaf_broad',broad(9,7,6.4,6.0,1.4,150,1.8,.22)),'autumn':('leaf_autumn',broad(5,9,7.6,7.6,1.9,190,1.9,.27)),'sakura':('leaf_sakura',broad(3,6,8.6,4.8,1.7,190,1.9,.27)),'olive':('leaf_olive',broad(7,5,5.4,4.0,1.2,140,1.5,.27)),
 'pine':('leaf_conifer',conifer(2,15,3.1,30,6)),'pine2':('leaf_conifer',conifer(8,10.5,2.5,24,6,.16)),'cypress':('leaf_cypress',cypress(4,9.5,1.9,85)),'palm':('leaf_palm',palm(6,8.5,26)),'palm2':('leaf_palm',palm(12,6.2,24))}
def impostor(name,tex):
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=out+name+'.glb');S=bpy.context.scene;hh=ww=0
    for o in list(S.objects):
        if o.name.startswith(('lod1','lod2')): bpy.data.objects.remove(o);continue
        if o.type=='MESH':
            for v in o.data.vertices: hh=max(hh,(o.matrix_world@v.co).z);ww=max(ww,abs((o.matrix_world@v.co).x),abs((o.matrix_world@v.co).y))
    for m in bpy.data.materials:
        m.use_nodes=True;nt=m.node_tree;nt.nodes.clear();o=nt.nodes.new('ShaderNodeOutputMaterial');d=nt.nodes.new('ShaderNodeBsdfDiffuse');t=nt.nodes.new('ShaderNodeTexImage');t.image=bpy.data.images.load(D+'/../game/assets/tex/'+(tex if m.name.startswith('leaf') else 'bark_a')+'.webp');nt.links.new(t.outputs[0],d.inputs[0])
        if m.name.startswith('leaf'):
            x=nt.nodes.new('ShaderNodeMixShader');tr=nt.nodes.new('ShaderNodeBsdfTransparent');g=nt.nodes.new('ShaderNodeMath');g.operation='GREATER_THAN';g.inputs[1].default_value=.45;tl=nt.nodes.new('ShaderNodeBsdfTranslucent');ad=nt.nodes.new('ShaderNodeMixShader');nt.links.new(t.outputs[0],tl.inputs[0]);nt.links.new(d.outputs[0],ad.inputs[1]);nt.links.new(tl.outputs[0],ad.inputs[2]);nt.links.new(t.outputs[1],g.inputs[0]);nt.links.new(g.outputs[0],x.inputs[0]);nt.links.new(tr.outputs[0],x.inputs[1]);nt.links.new(ad.outputs[0],x.inputs[2]);nt.links.new(x.outputs[0],o.inputs[0])
        else: em=nt.nodes.new('ShaderNodeEmission');em.inputs[1].default_value=.62;nt.links.new(t.outputs[0],em.inputs[0]);nt.links.new(em.outputs[0],o.inputs[0]) # trunks: flat bark colour, whatever way the normals face
    w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(1.5,1.5,1.5,1);sz=max(hh,2*ww)*1.02
    c=bpy.data.cameras.new('c');c.type='ORTHO';c.ortho_scale=sz;co=bpy.data.objects.new('c',c);S.collection.objects.link(co);S.camera=co;co.location=(0,-60,sz/2);co.rotation_euler=(math.pi/2,0,0);c.clip_end=200
    S.render.engine='CYCLES';S.cycles.samples=16;S.cycles.use_denoising=False;S.cycles.transparent_max_bounces=24;S.cycles.max_bounces=3;S.render.film_transparent=True;S.view_settings.view_transform='Standard';S.render.resolution_x=S.render.resolution_y=512;S.render.filepath='/tmp/claude-0/s/091776857020/scratchpad/imp_'+name+'.png';bpy.ops.render.render(write_still=True)
    from PIL import Image,ImageFilter
    im=Image.open(S.render.filepath).convert('RGBA');a=np.asarray(im).astype(np.float32);a=np.dstack([a[...,:3],np.clip(a[...,3:]*(1.7 if tex=='leaf_palm' else 1),0,255)]);al=a[...,3:]/255;b=Image.fromarray((np.dstack([a[...,:3]*al,al*255])).astype(np.uint8)).filter(ImageFilter.GaussianBlur(6));q=np.asarray(b).astype(np.float32);bl=q[...,:3]/np.maximum(q[...,3:]/255,.02)
    Image.fromarray(np.dstack([np.where(al>.6,a[...,:3],np.clip(bl,0,255)),a[...,3:]]).astype(np.uint8)).save(out+name+'_imp.webp',quality=88,exact=True);return sz
if __name__=='__main__':
    meta={}
    for i,(n,(tex,L)) in enumerate(T.items()):
        if len(sys.argv)>1 and i%3!=int(sys.argv[1]): continue
        glb(out+n+'.glb',L);sz=impostor(n,tex);meta[n]=dict(tex=tex,size=round(float(sz),2));print(n,[sum(len(np.concatenate(o[4])) for o in m.d.values()) for _,m in L],meta[n],flush=True)
    if len(sys.argv)<2 or sys.argv[1]=='0':
        for s in range(3): glb(out+f'rock{s}.glb',rock(s+1))
        for n,L in B.items(): glb(out+n+'.glb',L)
    json.dump(meta,open(out+f'trees{sys.argv[1] if len(sys.argv)>1 else ""}.json','w'))
