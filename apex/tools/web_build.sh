#!/bin/bash
# web_build.sh <work dir> : browser build -> dist/apex-web/ and dist/apex-web-netlify.zip (every file under 10 MB)
set -e; T="$(cd "$(dirname "$0")" && pwd)"; A="$T/.."; W="$1"; "$T/web_project.sh" "$W/proj"
cd "$W/proj"; godot --headless --import </dev/null >/dev/null 2>&1; mkdir -p "$W/raw"; godot --headless --export-release Web "$W/raw/index.html" </dev/null > "$W/export.log" 2>&1; ! grep -iE "^(SCRIPT )?ERROR" "$W/export.log"
O="$A/dist/apex-web"; rm -rf "$O"; mkdir -p "$O/data"; cp "$A/web/_headers" "$A/web/thumbnail.jpg" "$O/"; cp "$W/raw/index.js" "$W/raw"/index.audio*.js "$O/"; python3 "$T/web_audio.py" "$O/index.js"; cp "$W/raw/index.icon.png" "$O/icon.png"; cp "$A/game/CREDITS.txt" "$O/"
SITE="$SITE" python3 - "$W/raw" "$O" "$A/web/index.html" <<'P'
import sys,os,gzip,hashlib,json
raw,out,page=sys.argv[1:]; N=9_000_000
def split(b,n):
    h=hashlib.sha256(b).hexdigest()[:10]; r=[]
    for i in range(0,len(b),N): f=f'data/{n}-{h}-{i//N:02d}.bin'; open(f'{out}/{f}','wb').write(b[i:i+N]); r.append([f,len(b[i:i+N])])
    return r
w=open(raw+'/index.wasm','rb').read(); p=open(raw+'/index.pck','rb').read(); m={'wasm':split(gzip.compress(w,9,mtime=0),'engine'),'pck':split(p,'game'),'wasmSize':len(w),'pckSize':len(p),'args':[]}
mb=round(sum(x[1] for x in m['wasm']+m['pck'])/1e6); s=open(page).read().replace('__MANIFEST__',json.dumps(m,separators=(',',':'))).replace('__MB__',str(mb)).replace('__SITE__',os.environ.get('SITE','')); open(out+'/index.html','w').write(s); print('download',mb,'MB; largest file',max(os.path.getsize(os.path.join(d,f)) for d,_,F in os.walk(out) for f in F))
P
cd "$O"; rm -f ../apex-web-netlify.zip; zip -qr -0 ../apex-web-netlify.zip .; ls -la ../apex-web-netlify.zip | awk '{print $5,$9}'
