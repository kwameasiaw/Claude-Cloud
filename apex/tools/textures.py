"""Surface sets from the scanned pack -> <name>_a.webp (albedo) + <name>_n.webp (normal xy, roughness, height)"""
import numpy as np, json, os
from PIL import Image
from scipy.ndimage import zoom
src='/opt/npm/_zaisma_materials-realistic/package/'; out=os.path.join(os.path.dirname(__file__),'../game/assets/tex/')
M=json.load(open(src+'material-set.json'))['materials']
hx=lambda h:np.array([int(h[i:i+2],16)/255 for i in(1,3,5)])
use={'asphalt':(None,None),'grass':('#4d6629','#6e7434'),'lawn':('#4f6b2a','#77803c'),'dry_grass':('#8f7f4c','#6d6a38'),'forest_floor':('#54422c','#3f4a22'),'rock':('#8a8378','#6d6656'),'mossy_rock':('#5f6350','#4c5a24'),'sandstone':('#b58a5c','#93683f'),'sand':('#d6b283','#c29a68'),
 'snow':('#eef2f8','#dfe8f4'),'gravel':('#8b857b','#6f685c'),'lava':('#2a2827','#1b1a1a'),'concrete':('#a5a19a','#8e8a82'),'plaster':('#d9d2c4','#c4bbaa'),'roof_tiles':('#b0603c','#8f4629'),'bark':('#a58f78','#8a745c'),'moss':('#6c7a35','#4e6427'),'paving':('#8f8b85','#77736d'),'granite':('#6f6d6b','#55534f'),'pebbles':(None,None),'dirt':('#6b5640','#54432f')}
for n,(c,a) in use.items():
    if n not in M: print('missing',n); continue
    m=M[n]; im=np.asarray(Image.open(src+m['picture']['file']).convert('L')).astype(np.float32)/255
    H=1024; lum=im[:,:H]; h=im[:,H:2*H]; acc=zoom(im[:H//2,2*H:],2,order=1); ro=zoom(im[H//2:,2*H:],2,order=1)
    c=hx(c or m['color']); a=hx(a or m.get('accent_color',m['color'])); lin=lambda x:x**2.2
    base=lin(c)*(1-acc[...,None])+lin(a)*acc[...,None]; l=lum/ max(lum.mean(),1e-3); alb=np.clip(base*(l[...,None]**1.7),0,1)**(1/2.2)
    if h.shape[1]!=H: h=np.full((H,H),.5)
    p=m['picture']; hr=p.get('height_range_m',[0,.01]); sz=p['size_m']; hm=h*(hr[1]-hr[0]); px=sz/H
    # scan height is smooth: add fine relief from luminance so close-ups keep grain
    fine=(lum-0.5)*(hr[1]-hr[0])*0.25
    q=hm+fine; dx=(np.roll(q,-1,1)-np.roll(q,1,1))/(2*px); dy=(np.roll(q,-1,0)-np.roll(q,1,0))/(2*px); k=1/np.sqrt(1+dx*dx+dy*dy)
    N=np.stack([(-dx*k*.5+.5),(dy*k*.5+.5),np.clip(ro,0,1)],-1)
    Image.fromarray((alb*255).astype(np.uint8)).save(out+n+'_a.webp',quality=90)
    Image.fromarray((np.dstack([N,h])*255).clip(0,255).astype(np.uint8)).save(out+n+'_n.webp',quality=92,exact=True)
    print(n,'size_m',sz,'relief',round(hr[1]-hr[0],4),'rough',round(float(ro.mean()),2),end=' | ')
