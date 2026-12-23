"""Distant terrain: the analytic height field, carved with slope-following gullies, saved as an outer 96 m grid, an inner 48 m ring and a 2048^2 normal + cavity map."""
import sys,gzip,numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates
import worlds as W
M=384; EXT=M*96.; R=2048; HALF=W.HALF
AMP=dict(riviera=.9,alps=1.35,tokyo=1.,desert=.8,iceland=1.1,sakura=1.0)
def carve(h,px,X,Y,amp,seed):
    """gullies: at every octave blend cosine stripes that run down the local slope"""
    gy,gx=np.gradient(h,px); rin=np.maximum(np.abs(X),np.abs(Y)); fade=W.ss(2050,3000,rin).astype(np.float32); out=np.zeros_like(h); wl=1250.; a=wl*.085*amp
    for o in range(5):
        sl=np.hypot(gx,gy)+1e-5; dx,dy=-gy/sl,gx/sl; mask=W.ss(.05,.42,sl).astype(np.float32); u=X/wl;v=Y/wl; iu=np.floor(u);iv=np.floor(v); C=np.zeros_like(h);S=np.zeros_like(h);Wt=np.zeros_like(h)+1e-6
        for i in(-1,0,1):
            for j in(-1,0,1):
                cu=iu+i;cv=iv+j; px_=u-(cu+W.hsh(cu,cv,seed+o*7).astype(np.float32)); py_=v-(cv+W.hsh(cu,cv,seed+o*7+3).astype(np.float32)); w=np.exp(-2.2*(px_*px_+py_*py_)); ph=(px_*dx+py_*dy)*2*np.pi*1.05; C+=w*np.cos(ph);S+=w*np.sin(ph);Wt+=w
        C/=Wt;S/=Wt; q=a*mask*fade; out+=q*(C-.25)*(1.0 if o else .8); k=q*2*np.pi*1.05/wl; gx=gx-k*S*dx; gy=gy-k*S*dy; wl*=.5; a*=.52
    return out
def main(name):
    c=W.W[name]; px=EXT/R; g=((np.arange(R)-R/2+.5)*px).astype(np.float32); X,Y=np.meshgrid(g,-g); h=c['h'](X.astype(np.float64),Y.astype(np.float64)).astype(np.float32); Hs=h
    e=carve(h[::-1],px,X[::-1],Y[::-1],AMP[name],list(W.W).index(name)+11)[::-1]; h=h+e
    if c['sea'] is not None: h=np.where(Hs<c['sea'],np.minimum(h,Hs),h)
    gy,gx=np.gradient(h,px); k=1/np.sqrt(1+gx*gx+gy*gy); cav=np.clip(.5+(h-gaussian_filter(h,3))/(px*1.6)*.5+(h-gaussian_filter(h,11))/(px*7)*.5,0,1)
    Image.fromarray((np.stack([-gx*k*.5+.5,-gy*k*.5+.5,cav],-1)*255+.5).clip(0,255).astype(np.uint8)).save(W.D+'/../game/assets/worlds/'+name+'_fn.webp',quality=90,method=4)
    hs=gaussian_filter(h,.8)
    def grid(n,cell):
        f=(np.arange(n)-n/2+.5)*cell; FX,FZ=np.meshgrid(f,f); r=map_coordinates(hs,[(FZ+EXT/2)/px-.5,(FX+EXT/2)/px-.5],order=1,mode='nearest'); rin=np.maximum(np.abs(FX),np.abs(FZ)); return FX,FZ,rin,np.where(rin<HALF-60,np.minimum(r,0)-60 if c['sea'] is None else -60,r-3)
    _,_,_,a=grid(M,96.); open(W.D+'/../game/assets/worlds/'+name+'_f.bin','wb').write(gzip.compress(a.astype('<f4').tobytes(),7))
    n=240; FX,FZ,rin,b=grid(n,48.); b=np.where(rin>rin.max()-30,b-45,b); open(W.D+'/../game/assets/worlds/'+name+'_f2.bin','wb').write(gzip.compress(b.astype('<f4').tobytes(),7)); print(name,'carve',float(e.min()),float(e.max()))
if __name__=='__main__':
    for n in sys.argv[1:]: main(n)
