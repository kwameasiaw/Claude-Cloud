{
const $ = i => document.getElementById(i), stage = $('stage'), cv = $('gl');
const gl = cv.getContext('webgl2', { antialias: false, alpha: false, powerPreference: 'high-performance' });
const calm = matchMedia('(prefers-reduced-motion:reduce)').matches;
const small = Math.min(screen.width, screen.height) < 600;
const D = 4.5, U = D / Math.sqrt(D * D - 1) * 1.004, WALL = 5.4, FLOOR = 2.62, W = 384, S = small ? 640 : 1024, CAP = small ? 300000 : 460000;
const PATH = /*PATH*/[]; // 48 orientations, as quaternions, found by a long search for the least conflict

/* ---------- small maths ---------- */
const qmul = (a, b) => [a[3]*b[0]+a[0]*b[3]+a[1]*b[2]-a[2]*b[1], a[3]*b[1]-a[0]*b[2]+a[1]*b[3]+a[2]*b[0], a[3]*b[2]+a[0]*b[1]-a[1]*b[0]+a[2]*b[3], a[3]*b[3]-a[0]*b[0]-a[1]*b[1]-a[2]*b[2]];
const slerp = (a, b, t) => { let d = a[0]*b[0]+a[1]*b[1]+a[2]*b[2]+a[3]*b[3], s = 1; if (d < 0) { d = -d; s = -1; } let u = 1 - t, v = t; if (d < .9995) { const o = Math.acos(d), k = Math.sin(o); u = Math.sin(o * u) / k; v = Math.sin(o * t) / k; } const q = [0,1,2,3].map(i => a[i] * u + b[i] * v * s), l = Math.hypot(...q); return q.map(x => x / l); };
const qmat = ([x, y, z, w]) => [1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w), 2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w), 2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]; // rows
const sm = x => { x = x < 0 ? 0 : x > 1 ? 1 : x; return x * x * (3 - 2 * x); };
const mix = (a, b, t) => a.map((x, i) => x + (b[i] - x) * t);
const sub = (a, b) => a.map((x, i) => x - b[i]), dot = (a, b) => a[0]*b[0]+a[1]*b[1]+a[2]*b[2];
const cross = (a, b) => [a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0]], unit = a => { const l = Math.hypot(...a); return a.map(x => x / l); };
const hex = h => [1, 3, 5].map(i => Math.pow(parseInt(h.slice(i, i + 2), 16) / 255, 2.2));

/* ---------- the colour of the hour ---------- */
const HOURS = [['#ff9d8a', '#4a0f35'], ['#ffb14e', '#5b1430'], ['#ffd53a', '#5c0f3c'], ['#5fdcc2', '#062c52'], ['#79c0ff', '#161a5e'], ['#bda2ff', '#260c50'], ['#ff7d6b', '#450833']].map(p => p.map(hex));
const hour = u => { const x = ((u % 1) + 1) % 1 * HOURS.length, i = x | 0, f = sm((x - i - .4) / .6), a = HOURS[i], b = HOURS[(i + 1) % HOURS.length]; return [mix(a[0], b[0], f), mix(a[1], b[1], f)]; };
const css = c => 'rgb(' + c.map(x => Math.round(255 * Math.pow(Math.min(1, x), 1 / 2.2))).join() + ')';

/* ---------- state ---------- */
let film = null;          // {N, q:[quat], rot:Float32Array, caps, life, rate}
let t = 0, playing = !calm, held = false, idle = 9, live = 0, target = null;
let shove = null, view = 'room', following = false, grain = null, visible = true;
let n = 0, tried = 0, carving = false, dirty = true, worker = null;
const pos = new Int16Array(CAP * 4);

/* ---------- WebGL ---------- */
if (!gl) { $('fail').hidden = false; throw new Error('no webgl2'); }
const prog = (v, f) => { const p = gl.createProgram(); for (const [k, s] of [[gl.VERTEX_SHADER, v], [gl.FRAGMENT_SHADER, f]]) { const o = gl.createShader(k); gl.shaderSource(o, '#version 300 es\nprecision highp float;\n' + s); gl.compileShader(o); if (!gl.getShaderParameter(o, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(o)); gl.attachShader(p, o); } gl.linkProgram(p); const u = {}, c = gl.getProgramParameter(p, gl.ACTIVE_UNIFORMS); for (let i = 0; i < c; i++) { const a = gl.getActiveUniform(p, i).name; u[a.replace('[0]', '')] = gl.getUniformLocation(p, a); } return { p, u }; };

// 1. the shadow: every grain, seen from the lamp, blocking a little light
const pShadow = prog(`layout(location=0) in vec3 p; uniform mat3 R; uniform float D,U,size;
void main(){ vec3 q=R*p; gl_Position=vec4(q.xy*D/(D-q.z)/U,0.,1.); gl_PointSize=size; }`,
`out vec4 o; void main(){ vec2 d=gl_PointCoord*2.-1.; if(dot(d,d)>1.)discard; o=vec4(0.,0.,0.,.8); }`);

// 2. the room: a wall, a floor, dusty air
const pRoom = prog(`const vec2 v[3]=vec2[3](vec2(-1.,-1.),vec2(3.,-1.),vec2(-1.,3.)); out vec2 s; void main(){ s=v[gl_VertexID]; gl_Position=vec4(s,0.,1.); }`,
`in vec2 s; out vec4 o;
uniform sampler2D A,B,L; uniform float fade,live,D,U,wall,floorY,aspect,tanF,air; uniform vec2 shift; uniform vec3 C,X,Y,Z,hi,lo;
float hash(vec2 p){ return fract(52.9829189*fract(dot(p,vec2(.06711056,.00583715)))); }
float h2(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
float noise(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y); }
float pass(vec2 uv,float lod){ vec2 c=uv/U*.5+.5; float e=max(abs(uv.x),abs(uv.y))/U; if(e>1.) return 1.;
  float h=mix(textureLod(A,c,lod).r,textureLod(B,c,lod).r,fade); return mix(mix(h,textureLod(L,c,lod).r,live),1.,lod>1.?smoothstep(.86,1.,e):0.); }
float lit(vec3 p,float lod){ float k=D/(D-p.z); vec2 uv=p.xy*k; if(dot(p,p)>1.&&p.z>0.) return 1.; return pass(uv,lod); }
vec3 wallCol(vec3 p,float lod){
  float k=D/(D+wall); vec2 uv=p.xy*k; float l=pass(uv,lod); l=lod<2.?smoothstep(.16,.8,l):l;
  float r=length(uv); float pool=mix(.80,1.06,exp(-r*r*.20));
  float g=1.+.035*(noise(p.xy*3.1)-.5)+.03*(noise(p.xy*21.)-.5);
  vec3 dark=lo*(.8+1.1*pass(uv,6.5)); vec3 c=mix(dark,hi*pool*g*(1.+.16*(1.-smoothstep(.9,1.08,r))),l);
  return c; }
void main(){
  vec2 q=(s-shift)*vec2(aspect,1.)*tanF; vec3 d=normalize(X*q.x+Y*q.y+Z);
  float tw=(-wall-C.z)/d.z, tf=d.y<-1e-4?(-floorY-C.y)/d.y:1e9; bool fl=tf<tw&&tf>0.; float T=fl?tf:tw; if(T<0.)T=30.;
  vec3 p=C+d*T,c;
  if(!fl) { c=wallCol(p,.7); c*=1.-.22*exp(-(p.y+floorY)*2.2); }
  else {
    vec3 r=vec3(d.x,-d.y,d.z); float tt=(-wall-p.z)/r.z; vec3 w=p+r*tt; float away=max(0.,p.z+wall);
    float l=lit(p,3.); vec3 own=mix(lo*1.25,hi*.80,l);
    vec3 re=wallCol(w,clamp(1.6+away*1.1,1.6,5.5)); float fr=.30+.5*pow(1.-abs(d.y),3.);
    c=mix(own,re,fr)*(1.-.24*exp(-away*1.7)); c*=1.+.03*(noise(p.xz*9.)-.5);
  }
  float j=hash(gl_FragCoord.xy), sum=0.; const int M=22; float T1=min(T,16.);
  for(int i=0;i<M;i++){ vec3 a=C+d*T1*(float(i)+j)/float(M); sum+=lit(a,2.4); }
  sum/=float(M); c=mix(c,hi*1.04,air*sum*sum);
  o=vec4(pow(c,vec3(1./2.2))+(h2(gl_FragCoord.xy)-.5)/200.,1.);
}`);

// 3. the ball itself, grain by grain
const pBall = prog(`layout(location=0) in vec3 p; layout(location=1) in float a; uniform mat3 R; uniform float aspect,tanF,px,rad; uniform vec2 shift; uniform vec3 C,X,Y,Z,hi,lo; out vec3 c;
void main(){ vec3 q=R*p, v=q-C; float z=dot(v,Z); vec2 e=vec2(dot(v,X)/aspect,dot(v,Y))/tanF+shift*z;
  gl_Position=vec4(e,z*1.004-.2,z); gl_PointSize=clamp(rad*px/z,1.,14.);
  float s=sqrt(max(0.,1.-dot(q.xy,q.xy))), f=s-q.z, b=s+q.z;
  float front=exp(-3.1*f), back=exp(-3.2*b); vec3 dust=mix(vec3(1.,.90,.80),vec3(1.,.97,.93),a);
  c=dust*front*(.72+.34*a)+hi*back*.75+mix(lo,hi,.10)*(.55+.3*a); c=pow(c,vec3(1./2.2)); }`,
`in vec3 c; out vec4 o; void main(){ vec2 d=gl_PointCoord*2.-1.; if(dot(d,d)>1.1)discard; o=vec4(c,1.); }`);

const vao = gl.createVertexArray(), vbo = gl.createBuffer(); gl.bindVertexArray(vao); gl.bindBuffer(gl.ARRAY_BUFFER, vbo); gl.bufferData(gl.ARRAY_BUFFER, CAP * 8, gl.DYNAMIC_DRAW);
gl.enableVertexAttribArray(0); gl.vertexAttribPointer(0, 3, gl.SHORT, true, 8, 0); gl.enableVertexAttribArray(1); gl.vertexAttribPointer(1, 1, gl.SHORT, true, 8, 6);
const none = gl.createVertexArray();
const plate = s => { const tex = gl.createTexture(); gl.bindTexture(gl.TEXTURE_2D, tex); const lv = Math.floor(Math.log2(s)) + 1; gl.texStorage2D(gl.TEXTURE_2D, lv, gl.RGBA8, s, s); for (const [k, v] of [[gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR], [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE]]) gl.texParameteri(gl.TEXTURE_2D, k, v); const fb = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, fb); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, tex, 0); return { tex, fb, s, key: -1 }; };
let A = plate(S), B = plate(S); const L = plate(S), T = plate(160);

function shadow(to, R, mip = true) {
  gl.bindFramebuffer(gl.FRAMEBUFFER, to.fb); gl.viewport(0, 0, to.s, to.s); gl.disable(gl.DEPTH_TEST); gl.clearColor(1, 1, 1, 1); gl.clear(gl.COLOR_BUFFER_BIT);
  if (n) { gl.enable(gl.BLEND); gl.blendFunc(gl.ZERO, gl.ONE_MINUS_SRC_ALPHA); gl.useProgram(pShadow.p); const u = pShadow.u; gl.uniformMatrix3fv(u.R, true, R); gl.uniform1f(u.D, D); gl.uniform1f(u.U, U); gl.uniform1f(u.size, Math.max(1.5, to.s / W * 1.95)); gl.bindVertexArray(vao); gl.drawArrays(gl.POINTS, 0, n); gl.disable(gl.BLEND); }
  if (mip) { gl.bindTexture(gl.TEXTURE_2D, to.tex); gl.generateMipmap(gl.TEXTURE_2D); }
}

/* ---------- camera ---------- */
const cam = { C: [0, 0, 9], at: [0, 0, 0], f: .5, sh: [0, 0], air: .2 };
function shot() {
  const a = stage.clientWidth / stage.clientHeight, wide = sm((a - .75) / .7);
  if (view === 'lamp') return { C: [0, 0, D], at: [0, 0, 0], f: (a < 1 ? .30 / a : .33), sh: [0, .06], air: .06 };
  if (view === 'near') return { C: a < 1 ? [-1.5, .9, 3.3] : [-1.9, .75, 2.3], at: [0, 0, -.1], f: a < 1 ? .66 : .40, sh: a < 1 ? [0, .12] : [.12, .1], air: .10 };
  const w = { C: [-5.7, 1.0, 4.3], at: [-.35, 0, -3.1], f: .335 + .17 * Math.max(0, 1.75 - a), sh: [.10, .11], air: .09 }, p = { C: [-1.5, 5.9, 5.6], at: [-.10, -.55, -2.2], f: .50 * Math.max(1, .56 / a), sh: [.03, -.09], air: .09 };
  const o = {}; for (const k in w) o[k] = Array.isArray(w[k]) ? mix(p[k], w[k], wide) : p[k] + (w[k] - p[k]) * wide; return o;
}
function basis() { const Z = unit(sub(cam.at, cam.C)), X = unit(cross(Z, [0, 1, 0])), Y = cross(X, Z); return { X, Y, Z }; }
const toScreen = (p, b, a, w, h) => { const v = sub(p, cam.C), z = dot(v, b.Z); return [((dot(v, b.X) / a / cam.f / z + cam.sh[0]) * .5 + .5) * w, (.5 - (dot(v, b.Y) / cam.f / z + cam.sh[1]) * .5) * h]; };

/* ---------- carving ---------- */
const source = $('film-src').textContent + '\n' + $('carve-src').textContent + '\nonmessage=e=>{const j=e.data;if(j.life){j.masks=new Uint8Array(j.N*j.W*j.W);for(let i=0;i<j.N;i++)j.masks.set(FILM.draw(i*72/j.N,j.W,j.W,j.U,j.U,.9,-.488),i*j.W*j.W)}if(!j.life&&j.N>1){j.q=aim(j,j.think);postMessage({q:j.q});j.rot=j.q.flatMap(([x,y,z,w])=>[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w),2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w),2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)])}knife(m=>postMessage(m,[m.grains.buffer]),j)}';
const blob = URL.createObjectURL(new Blob([source], { type: 'text/javascript' }));
function carve(f, masks) {
  film = f; f.rot = new Float32Array(f.N * 9); f.q.forEach((q, i) => f.rot.set(qmat(q), i * 9));
  if (worker) worker.terminate();
  n = 0; tried = 0; carving = true; dirty = true; A.key = B.key = -1; grain = null; sheetAt = 0; pics = []; t = f.life ? 16 : 0; target = null;
  $('strip').style.height = f.life ? '' : '14px'; layoutSheet(); caption(Math.round(t) % f.N); drawStrip();
  worker = new Worker(blob);
  worker.onmessage = e => { const m = e.data; if (m.q) { film.q = m.q; m.q.forEach((q, i) => film.rot.set(qmat(q), i * 9)); dirty = true; return; } const g = m.grains, k = g.length / 3; let o = n * 4;
    for (let i = 0; i < k && o < pos.length; i++, o += 4) { pos[o] = g[i * 3]; pos[o + 1] = g[i * 3 + 1]; pos[o + 2] = g[i * 3 + 2]; pos[o + 3] = Math.random() * 32767; }
    gl.bindBuffer(gl.ARRAY_BUFFER, vbo); gl.bufferSubData(gl.ARRAY_BUFFER, n * 8, pos, n * 4, o - n * 4); n = o / 4; tried = m.tried; dirty = true;
    if (m.done) { carving = false; pics = []; sheetAt = 0; $('kept').textContent = n.toLocaleString() + ' grains were kept out of ' + (tried / 1e6).toFixed(1) + ' million tried, and that'; }
    stat(); };
  worker.postMessage({ W, N: f.N, D, U, rot: Float64Array.from(f.rot), q: f.q, think: 600 + f.N * 170, life: f.life, masks, cap: CAP, seconds: small ? 14 : 11, need: 2, r: .8, tol: 0 }, masks ? [masks.buffer] : []);
  stat();
}
const stat = () => { $('stat').textContent = carving ? (n ? `Carving: ${n.toLocaleString()} grains kept` : film.life ? 'Carving' : 'Finding the angles') : `${n.toLocaleString()} grains, all standing still`; };

const life = () => ({ N: 48, q: PATH, life: true, rate: 4.8, caps: null });
const CH = FILM.CH;
function hide(text) {
  const words = text.trim().split(/\s+/).filter(Boolean).slice(0, 24); if (!words.length) return false;
  const N = words.length, c = document.createElement('canvas'); c.width = c.height = W; const x = c.getContext('2d', { willReadFrequently: true }), masks = new Uint8Array(N * W * W);
  words.forEach((w, i) => { x.fillStyle = '#000'; x.fillRect(0, 0, W, W); let z = W * .33; const font = () => { x.font = `900 ${z}px Figtree, system-ui, sans-serif`; }; font(); const m = x.measureText(w).width, room = W * .76; if (m > room) { z *= room / m; font(); } x.fillStyle = '#fff'; x.textAlign = 'center'; x.textBaseline = 'alphabetic'; const b = x.measureText(w); x.fillText(w, W / 2, W / 2 + (b.actualBoundingBoxAscent - b.actualBoundingBoxDescent) / 2); const d = x.getImageData(0, 0, W, W).data; for (let k = 0; k < W * W; k++) masks[i * W * W + k] = d[k * 4] > 127 ? 1 : 0; });
  const q = N === 1 ? [PATH[0]] : words.map((_, i) => PATH[Math.round(i * 48 / N) % 48]);
  carve({ N, q, life: false, rate: 1.5, caps: words }, masks); return true;
}

/* ---------- music box: the ball is the cylinder, each picture is a pin ---------- */
let ac = null, bus = null, lastPluck = 0;
const TUNE = [76,72,79,84,72,79, 81,69,76,72,69,76, 77,72,81,84,72,81, 79,74,71,74,67,74, 79,71,83,88,76,83, 81,72,84,77,72,81, 74,77,81,79,77,74, 72,76,79,84,88,91];
const BASS = [48,,,55,,, 45,,,52,,, 41,,,48,,, 43,,,50,,, 40,,,47,,, 41,,,48,,, 38,,,43,,, 48,,,,,,];
const OCT = [12, 12, 12, 0, 0, 0, -12, 0];
function audio() {
  ac = new (window.AudioContext || window.webkitAudioContext)(); bus = ac.createGain(); bus.gain.value = .9; const comp = ac.createDynamicsCompressor(); bus.connect(comp).connect(ac.destination);
  const len = ac.sampleRate * 3.2 | 0, ir = ac.createBuffer(2, len, ac.sampleRate); for (let c = 0; c < 2; c++) { const d = ir.getChannelData(c); let y = 0; for (let i = 0; i < len; i++) { y += ((Math.random() * 2 - 1) - y) * (.55 - .4 * i / len); d[i] = y * Math.pow(1 - i / len, 3.2); } }
  const cv = ac.createConvolver(), g = ac.createGain(); cv.buffer = ir; g.gain.value = .55; bus.connect(cv).connect(g).connect(comp);
}
function tine(m, v, dec, pan) {
  const f = 440 * Math.pow(2, (m - 69) / 12), T = ac.currentTime, p = ac.createStereoPanner(); p.pan.value = pan; p.connect(bus);
  for (const [r, a, d] of [[1, 1, 1], [2.002, .18, .6], [5.42, .16, .14], [9.1, .05, .06]]) { if (f * r > 15000) continue; const o = ac.createOscillator(), g = ac.createGain(); o.frequency.value = f * r; g.gain.setValueAtTime(0, T); g.gain.linearRampToValueAtTime(v * a, T + .003); g.gain.exponentialRampToValueAtTime(1e-4, T + dec * d); o.connect(g).connect(p); o.start(T); o.stop(T + dec * d + .02); }
}
function low(m, v) { const f = 440 * Math.pow(2, (m - 69) / 12), T = ac.currentTime, lp = ac.createBiquadFilter(), g = ac.createGain(); lp.type = 'lowpass'; lp.frequency.value = 420; g.gain.setValueAtTime(0, T); g.gain.linearRampToValueAtTime(v, T + .16); g.gain.setTargetAtTime(0, T + .5, .35); for (const c of [-4, 4]) { const o = ac.createOscillator(); o.type = 'sawtooth'; o.frequency.value = f; o.detune.value = c; o.connect(lp); o.start(T); o.stop(T + 2.4); } lp.connect(g).connect(bus); }
function pluck(i) {
  if (!ac || ac.state !== 'running') return; const now = performance.now(); if (now - lastPluck < 45) return; lastPluck = now;
  if (!film.life) { const s = [72, 76, 79, 81, 84, 79, 88, 86]; tine(s[i % 8], .30, 2.4, 0); tine(s[(i + 2) % 8] - 12, .16, 2.4, .2); return; }
  const bar = i / 6 | 0, age = i / 48; tine(TUNE[i] + OCT[bar], (i % 3 ? .15 : .27), 1.1 + age * 1.7, Math.sin(i * 1.7) * .4);
  if (BASS[i]) { tine(BASS[i] + (bar < 3 ? 24 : 12), .14, 2.2, 0); if (bar > 2) low(BASS[i], .035 + .05 * age); }
}

/* ---------- strip and sheet: the shadows, measured back off the ball ---------- */
let pics = [], sheetAt = 0, wait = 0; const px = new Uint8Array(160 * 160 * 4);
function layoutSheet() { const s = $('sheet'), w = s.clientWidth || 1000, cols = film.life ? (w > 900 ? 8 : w > 520 ? 6 : 4) : Math.min(film.N, w > 700 ? 4 : 2), rows = Math.ceil(film.N / cols), k = Math.min(2, devicePixelRatio || 1); s._c = cols; s.width = w * k; s.height = w / cols * rows * k; s.style.aspectRatio = s.width + '/' + s.height; pics.forEach((_, i) => paint(i)); }
function paint(i) {
  const p = pics[i]; if (!p) return; const s = $('sheet'), x = s.getContext('2d'), c = s.width / s._c, r = c * .47, X = (i % s._c + .5) * c, Y = ((i / s._c | 0) + .5) * c;
  x.save(); x.beginPath(); x.arc(X, Y, r, 0, 7); x.clip(); x.fillStyle = css(hour(i / film.N)[0]); x.fillRect(X - r, Y - r, 2 * r, 2 * r); x.drawImage(p, X - r, Y - r, 2 * r, 2 * r); x.restore();
}
function measure() {
  if (carving || sheetAt >= film.N || ++wait % 2) return; const i = sheetAt++; shadow(T, film.rot.subarray(i * 9, i * 9 + 9), false); gl.readPixels(0, 0, 160, 160, gl.RGBA, gl.UNSIGNED_BYTE, px);
  const dk = hour(i / film.N)[1].map(v => 255 * Math.pow(v, 1 / 2.2)), c = document.createElement('canvas'); c.width = c.height = 160; const x = c.getContext('2d'), d = x.createImageData(160, 160);
  for (let j = 0; j < 160; j++) for (let k = 0; k < 160; k++) { const o = (j * 160 + k) * 4; d.data[o] = dk[0]; d.data[o + 1] = dk[1]; d.data[o + 2] = dk[2]; d.data[o + 3] = 255 - px[((159 - j) * 160 + k) * 4]; }
  x.putImageData(d, 0, 0); pics[i] = c; paint(i);
}
const inks = new Map(); // the wanted shapes, small, for the scrubber
function ink(i) {
  if (!inks.has(i)) { const w = 84, h = 160, m = FILM.draw(i * 72 / 48, w, h, .84, 1.6, 1.86, -1.56), c = document.createElement('canvas'); c.width = w; c.height = h; const x = c.getContext('2d'), d = x.createImageData(w, h); for (let k = 0; k < w * h; k++) { d.data[k * 4] = 35; d.data[k * 4 + 1] = 8; d.data[k * 4 + 2] = 31; d.data[k * 4 + 3] = m[k] * 255; } x.putImageData(d, 0, 0); inks.set(i, c); }
  return inks.get(i);
}
function drawStrip() {
  const s = $('strip'), w = s.clientWidth, h = s.clientHeight, k = Math.min(2, devicePixelRatio || 1); if (!w) return; if (s.width !== (w * k | 0) || s.height !== (h * k | 0)) { s.width = w * k; s.height = h * k; }
  const x = s.getContext('2d'); x.setTransform(k, 0, 0, k, 0, 0); x.clearRect(0, 0, w, h); const N = film.N, cw = w / N, H = h - 7, u = ((t % N) + N) % N, cur = Math.round(u) % N;
  if (film.life) { const every = [1, 2, 3, 4, 6].find(e => cw * e > H * .43) || 6; for (let i = 0; i < N; i += every) { x.globalAlpha = (cur / every | 0) * every === i ? 1 : .38; const dw = H * 84 / 160; x.drawImage(ink(i), (i + every / 2) * cw - dw / 2, 0, dw, H); } }
  x.globalAlpha = .22; x.fillStyle = '#23081f'; x.fillRect(0, h - 3, w, 2); x.globalAlpha = 1; const bw = Math.max(cw, 8); x.fillRect(Math.min(w - bw, u / N * w), h - 4, bw, 4);
}

/* ---------- each frame ---------- */
const ease = x => { const y = x < .5 ? 4 * x * x * x : 1 - Math.pow(-2 * x + 2, 3) / 2; return x + (y - x) * .7; };
let last = 0, step = -1, capNow = '', slow = 0, scale = 1;
function frame(now) {
  requestAnimationFrame(frame); const dt = Math.min(.1, (now - last) / 1000 || .016); last = now; if (!visible || document.hidden) return; if (!film) return;
  const N = film.N;
  // where are we in the turn
  idle += dt;
  if (target != null) { t += (target - t) * Math.min(1, dt * 9); if (Math.abs(target - t) < .004) { t = target; target = null; } }
  else if (!held && playing && !shove && idle > .9 && !(carving && n < CAP * .3)) t += dt * film.rate;
  else if (!held && idle > .12) { const r = Math.round(t); t += (r - t) * Math.min(1, dt * 10); }
  const wantLive = held || shove || target != null || (idle < .9 && !carving) ? 1 : 0; live += (wantLive - live) * Math.min(1, dt * (wantLive ? 14 : 4)); if (live < .004) live = 0;
  const u = ((t % N) + N) % N, i = Math.floor(u) % N, f = u - Math.floor(u), j = (i + 1) % N;
  let q = slerp(film.q[i], film.q[j], ease(f));
  if (shove) { shove.t += dt; const a = shove.a * Math.exp(-shove.t * 1.25) * Math.cos(shove.t * 5.2); q = qmul([...shove.k.map(v => v * Math.sin(a / 2)), Math.cos(a / 2)], q); if (shove.t > 4.2) shove = null; }
  const near = Math.round(u) % N; if (near !== step) { if (step >= 0) pluck(near); step = near; caption(near); drawStrip(); } else if (held || target != null) drawStrip();
  // shadows
  const R = Float32Array.from(qmat(q)), rot = k => film.rot.subarray(k * 9, k * 9 + 9);
  if (dirty) { A.key = B.key = -1; dirty = false; }
  if (A.key !== i) { if (B.key === i) [A, B] = [B, A]; else { shadow(A, rot(i)); A.key = i; } }
  if (B.key !== j) { shadow(B, rot(j)); B.key = j; }
  if (live) shadow(L, R); else measure();
  // camera
  const g = shot(), m = 1 - Math.exp(-dt * 3.2), c0 = cam.C[2] === 9 ? 1 : m; for (const k in g) cam[k] = Array.isArray(g[k]) ? mix(cam[k], g[k], c0) : cam[k] + (g[k] - cam[k]) * c0;
  const b = basis(), dpr = Math.min(devicePixelRatio || 1, small ? 1.6 : 1.75) * scale, w = Math.max(1, stage.clientWidth * dpr | 0), h = Math.max(1, stage.clientHeight * dpr | 0); if (cv.width !== w || cv.height !== h) { cv.width = w; cv.height = h; }
  const [hi, lo] = hour(u / N), asp = w / h;
  gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.viewport(0, 0, w, h); gl.clear(gl.DEPTH_BUFFER_BIT); gl.disable(gl.DEPTH_TEST);
  const common = P => { gl.useProgram(P.p); const v = P.u; gl.uniform1f(v.aspect, asp); gl.uniform1f(v.tanF, cam.f); gl.uniform2fv(v.shift, cam.sh); gl.uniform3fv(v.C, cam.C); gl.uniform3fv(v.X, b.X); gl.uniform3fv(v.Y, b.Y); gl.uniform3fv(v.Z, b.Z); gl.uniform3fv(v.hi, hi); gl.uniform3fv(v.lo, lo); return v; };
  let v = common(pRoom); [A, B, L].forEach((p, k) => { gl.activeTexture(gl.TEXTURE0 + k); gl.bindTexture(gl.TEXTURE_2D, p.tex); }); gl.activeTexture(gl.TEXTURE0);
  gl.uniform1i(v.A, 0); gl.uniform1i(v.B, 1); gl.uniform1i(v.L, 2); gl.uniform1f(v.fade, sm((f - .55) / .45)); gl.uniform1f(v.live, live); gl.uniform1f(v.D, D); gl.uniform1f(v.U, U); gl.uniform1f(v.wall, WALL); gl.uniform1f(v.floorY, FLOOR); gl.uniform1f(v.air, cam.air); gl.bindVertexArray(none); gl.drawArrays(gl.TRIANGLES, 0, 3);
  v = common(pBall); gl.enable(gl.DEPTH_TEST); gl.uniformMatrix3fv(v.R, true, R); gl.uniform1f(v.px, h / cam.f); gl.uniform1f(v.rad, .0056); gl.bindVertexArray(vao); gl.drawArrays(gl.POINTS, 0, n);
  // one grain
  if (following && n > 2000) {
    if (grain == null) { let best = -9; for (let k = 0; k < 4000; k++) { const e = (Math.random() * n | 0) * 4, x = pos[e] / 32767, y = pos[e + 1] / 32767, z = pos[e + 2] / 32767, r = Math.hypot(x, y, z), sc = (r > .8 ? 1 : 0) - Math.abs(R[3] * x + R[4] * y + R[5] * z - .55); if (sc > best) { best = sc; grain = [x, y, z]; } } }
    const p = [0, 3, 6].map(k => R[k] * grain[0] + R[k + 1] * grain[1] + R[k + 2] * grain[2]), k = (D + WALL) / (D - p[2]), e = [p[0] * k, p[1] * k, -WALL], sw = stage.clientWidth, sh = stage.clientHeight, a = toScreen(p, b, asp, sw, sh), z = toScreen(e, b, asp, sw, sh);
    const set = (id, o) => { for (const y in o) $(id).setAttribute(y, o[y]); }; set('l1', { x1: a[0], y1: a[1], x2: z[0], y2: z[1] }); set('c1', { cx: a[0], cy: a[1] }); set('c2', { cx: z[0], cy: z[1] });
  }
  if (!carving) { slow = slow * .95 + dt * .05; if (slow > .042 && scale > .55) { scale *= .85; slow = .02; } }
}
function caption(i) {
  const c = $('cap'); if (film.caps) { c.replaceChildren(...film.caps.flatMap((w, k) => { const e = document.createElement(k === i ? 'span' : 'i'); e.textContent = w; return [e, ' ']; })); return; }
  let s = ''; for (const h of CH) if (i / 48 >= h.at - .001) s = h.name; if (s !== capNow || c.children.length) c.textContent = capNow = s;
}

/* ---------- hands ---------- */
let x0 = 0, t0 = 0; const per = () => film.life ? 26 : 110;
cv.addEventListener('pointerdown', e => { held = true; target = null; x0 = e.clientX; t0 = t; cv.setPointerCapture(e.pointerId); cv.classList.add('held'); });
cv.addEventListener('pointermove', e => { if (held) t = t0 + (e.clientX - x0) / per(); });
const drop = () => { if (held) { held = false; idle = 0; cv.classList.remove('held'); } }; cv.addEventListener('pointerup', drop); cv.addEventListener('pointercancel', drop);
const strip = $('strip'); let sk = false; const seek = e => { const r = strip.getBoundingClientRect(); t = Math.max(0, Math.min(film.N - .51, (e.clientX - r.left) / r.width * film.N - .5)); };
strip.addEventListener('pointerdown', e => { sk = held = true; target = null; strip.setPointerCapture(e.pointerId); seek(e); }); strip.addEventListener('pointermove', e => { if (sk) seek(e); }); for (const k of ['pointerup', 'pointercancel']) strip.addEventListener(k, () => { sk = held = false; idle = 0; });
const setPlay = v => { playing = v; $('play').textContent = v ? 'Pause' : 'Play'; if (v) idle = 9; };
$('play').onclick = () => setPlay(!playing);
$('snd').onclick = e => { if (!ac) audio(); const on = e.currentTarget.getAttribute('aria-pressed') !== 'true'; e.currentTarget.setAttribute('aria-pressed', on); on ? ac.resume() : ac.suspend(); };
const look = v => { view = view === v ? 'room' : v; $('lamp').setAttribute('aria-pressed', view === 'lamp'); $('near').setAttribute('aria-pressed', view === 'near'); stage.dataset.view = view; };
$('lamp').onclick = () => look('lamp'); $('near').onclick = () => look('near');
$('knock').onclick = () => { const a = Math.random() * 6.28; shove = { k: unit([Math.cos(a), Math.sin(a), .5]), a: 1.0, t: 0 }; if (ac && ac.state === 'running') { tine(43, .3, 1.2, 0); tine(50, .2, .9, 0); } };
$('one').onclick = e => { following = !following; grain = null; e.currentTarget.setAttribute('aria-pressed', following); $('ray').classList.toggle('on', following); };
const form = v => { $('form').hidden = !v; $('tools').hidden = v; if (v) $('words').focus({ preventScroll: true }); };
$('write').onclick = () => form(true); $('cancel').onclick = () => form(false);
const LEDE = $('lede').textContent;
const submit = async text => { try { await Promise.race([document.fonts.load('900 60px Figtree', text), new Promise(r => setTimeout(r, 1500))]); } catch {} if (!hide(text)) return; form(false); $('back').hidden = false; $('lede').textContent = 'A new ball, carved for you, and just as still. Turned to a few exact angles, its shadow says what you wrote.'; setPlay(!calm); };
$('form').onsubmit = e => { e.preventDefault(); submit($('words').value); };
$('back').onclick = () => { $('back').hidden = true; $('lede').textContent = LEDE; carve(life()); };
cv.addEventListener('keydown', e => { const d = { ArrowRight: 1, ArrowLeft: -1 }[e.key]; if (d) { e.preventDefault(); setPlay(false); target = Math.round(target ?? t) + d; } else if (e.key === ' ') { e.preventDefault(); setPlay(!playing); } });
$('sheet').onclick = e => { const s = $('sheet'), r = s.getBoundingClientRect(), c = r.width / s._c, i = Math.floor((e.clientY - r.top) / c) * s._c + Math.floor((e.clientX - r.left) / c); if (i < film.N) { setPlay(false); t = i; target = null; stage.scrollIntoView({ behavior: calm ? 'auto' : 'smooth' }); } };
const io = new IntersectionObserver(e => { visible = e[0].isIntersecting || sheetAt < (film ? film.N : 0); }); io.observe(stage);
let rz = 0; const ro = new ResizeObserver(() => { clearTimeout(rz); rz = setTimeout(() => { if (film) { layoutSheet(); drawStrip(); } }, 120); }); ro.observe(stage);
cv.addEventListener('webglcontextlost', () => { $('fail').textContent = 'The graphics were interrupted. Reload to carve the ball again.'; $('fail').hidden = false; });

const start = d => { $('words').value = d.w || ''; if (calm) setPlay(false); carve(life()); if (d.mine) submit(d.w); requestAnimationFrame(frame); };
const hot = window.claude?.hot; hot?.snapshot?.(() => ({ w: $('words').value, mine: film && !film.life }));
hot?.ready ? hot.ready(start) : start(hot?.data ?? {});
window.__o = { seek: v => { t = v; target = null; setPlay(false); idle = 9; }, state: () => ({ n, carving, t, live, sheetAt, scale }) };
}
