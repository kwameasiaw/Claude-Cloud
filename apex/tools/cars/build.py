import sys,importlib,os,json,time; sys.path.insert(0,os.path.dirname(__file__)); from carlib import *
out=os.path.join(os.path.dirname(__file__),'../../game/assets/cars'); os.makedirs(out,exist_ok=True)
def mirror(D): return {k:(P*[1,-1,1],N*[1,-1,1],F[:,::-1]) for k,(P,N,F) in D.items()}
for n in sys.argv[1:]:
    t=time.time(); C,i=importlib.import_module(n).build(); D=C.collect(); nodes=[('body',(0,0,0),D)]
    for a,k,tw,R in(('F','front','tf','rf'),('R','rear','tr','rr')):
        x=i['wb']/2*(1 if a=='F' else -1); sp,st=i[k]
        for s,sg in(('L',1),('R',-1)):
            nodes+=[(f'wheel_{a}{s}',(x,sg*i[tw]/2,i[R]),sp if sg>0 else mirror(sp)),(f'cal_{a}{s}',(x,sg*i[tw]/2,i[R]),st if sg>0 else mirror(st))]
    k=write_glb(f'{out}/{n}.glb',nodes); print(n,'tris',k,{m:len(v[2]) for m,v in D.items()},round(time.time()-t,1),'s')
