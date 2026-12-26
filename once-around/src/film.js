/* The film: one life in N silhouettes, drawn by a small side-view skeleton.
   Every age is the same rig; only its numbers change. Units: 1 = grown-up height. */
const FILM = (() => {
  const RAD = Math.PI / 180;
  // gait tables, % of stride (0 = heel strike). degrees, flexion positive
  const HIP   = [30, 27, 18, 8, -2, -11, -9, 8, 25, 32];
  const KNEE  = [4, 16, 14, 8, 5, 12, 38, 62, 48, 16];
  const ANKLE = [2, -7, 3, 8, 10, 4, -18, -8, 3, 4];
  const cyc = (t, p) => {
    const n = t.length, x = ((p % 1) + 1) % 1 * n, i = x | 0, f = x - i;
    const a = t[(i + n - 1) % n], b = t[i], c = t[(i + 1) % n], d = t[(i + 2) % n];
    return b + .5 * f * (c - a + f * (2 * a - 5 * b + 4 * c - d + f * (3 * (b - c) + d - a)));
  };

  // the ages -------------------------------------------------------------
  // H height, hd head height / H, leg leg length / H, w limb thickness, b body thickness
  // lean/bend: spine angle low/high, nod: head forward, hip/knee bias+gain, arm swing/bias, el elbow
  const A = {
    baby:   {H:.46, hd:.27, leg:.36, w:1.42, b:1.35, lean:80, bend:74, nod:34, hb:2,  hg:.62, kb:88, kg:.10, ank:-78, ab:16, ag:.95, el:4,  hem:0,  fl:0,   hair:0, tail:0, bun:0, cane:0, dia:1},
    toddler:{H:.50, hd:.245,leg:.37, w:1.36, b:1.32, lean:4,  bend:0,  nod:2,  hb:4,  hg:.72, kb:10, kg:.65, ank:0,   ab:96, ag:.35, el:38, hem:0,  fl:0,   hair:0, tail:0, bun:0, cane:0, dia:1},
    child:  {H:.66, hd:.19, leg:.44, w:1.02, b:1.02, lean:4,  bend:0,  nod:-6, hb:4,  hg:1.12,kb:6,  kg:1.1, ank:0,   ab:4,  ag:1.1, el:28, hem:.15,fl:.085,hair:.6,tail:1, bun:0, cane:0, dia:0},
    teen:   {H:.90, hd:.148,leg:.49, w:.90,  b:.88, lean:5,  bend:2,  nod:0,  hb:3,  hg:1.1, kb:3,  kg:1.05,ank:0,   ab:2,  ag:1.15,el:30, hem:0,  fl:0,   hair:1, tail:1, bun:0, cane:0, dia:0},
    adult:  {H:1.0, hd:.135,leg:.485,w:.95,  b:.96, lean:4,  bend:1,  nod:0,  hb:3,  hg:1.0, kb:3,  kg:1,   ank:0,   ab:0,  ag:1,   el:22, hem:.19,fl:.066,hair:1, tail:.4,bun:.2,cane:0, dia:0},
    middle: {H:.985,hd:.138,leg:.475,w:1.02, b:1.10, lean:6,  bend:6,  nod:3,  hb:4,  hg:.85, kb:5,  kg:.9,  ank:0,   ab:0,  ag:.7,  el:24, hem:.21,fl:.072, hair:1, tail:0, bun:1, cane:0, dia:0},
    old:    {H:.90, hd:.150,leg:.455,w:.98,  b:1.12, lean:20, bend:44, nod:16, hb:12, hg:.55, kb:16, kg:.55, ank:2,   ab:14, ag:.4,  el:36, hem:.24,fl:.074,hair:1, tail:0, bun:1, cane:1, dia:0},
  };
  const KEYS = Object.keys(A.baby);
  const mix = (a, b, t) => { const o = {}; for (const k of KEYS) o[k] = a[k] + (b[k] - a[k]) * t; return o; };

  // primitives -----------------------------------------------------------
  // [x1,y1,r1,x2,y2,r2] round cones, smooth-joined within one figure
  function figure(p, ph, opt = {}) {
    const H = p.H, S = [], hard = [];
    const cone = (a, ra, b, rb) => S.push([a[0], a[1], ra, b[0], b[1], rb]);
    const dir = (o, ang, l) => [o[0] + Math.sin(ang * RAD) * l, o[1] - Math.cos(ang * RAD) * l];
    const legL = p.leg * H, th = legL * .5, sh = legL * .46, ft = H * (.105 + .02 * (p.hd - .13) * 5);
    const headH = p.hd * H, neck = H * .035, tor = H * (1 - p.leg - p.hd) - neck;
    const w = H * p.w, b = H * p.b;
    const P = [0, 0];
    const mid = dir(P, 180 - p.lean, tor * .5), chest = dir(mid, 180 - p.bend, tor * .42);
    const low = [];
    const legs = [0, .5].map(o => {
      const hipA = p.hb + cyc(HIP, ph + o) * p.hg, kn = p.kb + cyc(KNEE, ph + o) * p.kg;
      const K = dir(P, hipA, th), sA = hipA - kn, An = dir(K, sA, sh), fA = sA + 90 + p.ank + cyc(ANKLE, ph + o);
      const heel = dir(An, fA, -ft * .22), T = dir(An, fA, ft * .78);
      const hl = [heel[0], heel[1] - w * .008], tt = [T[0] , T[1] - w * .012];
      low.push(K[1] - w * .034, hl[1] - w * .02, tt[1] - w * .014);
      return { K, An, hl, tt, hipA };
    });
    const arms = [.5, 0].map((o, i) => {
      const sA = p.ab + cyc(HIP, ph + o) * p.ag - 8 * p.ag, U = H * .172, F = H * .15;
      let a1 = sA, a2 = sA + p.el * (.7 + .3 * Math.sin((ph + o) * 6.283));
      if (opt.arm && opt.arm[i]) { a1 = a1 + (opt.arm[i][0] - a1) * opt.arm[i][2]; a2 = a2 + (opt.arm[i][1] - a2) * opt.arm[i][2]; }
      const sho = dir(chest, 180 - p.bend, -H * .01), E = dir(sho, a1, U), W = dir(E, a2, F), Hn = dir(W, a2, H * .035);
      if (p.lean > 50) low.push(Hn[1] - w * .02);
      return { sho, E, W, Hn };
    });
    const floor = Math.min(...low), lift = opt.lift || 0;
    const X = opt.x || 0, Y = -floor + lift;
    const mv = q => [q[0] + X, q[1] + Y];
    // body
    const Pm = mv(P), Mm = mv(mid), Cm = mv(chest);
    const back = [Math.cos(p.lean * RAD), Math.sin(p.lean * RAD)];
    cone([Pm[0] - back[0] * b * .008, Pm[1] + back[1] * b * .008], b * .062, Mm, b * .052);
    cone(Mm, b * .052, Cm, b * .060);
    if (p.dia > .02) S.push([Pm[0] - back[0] * H * .035 * p.dia, Pm[1] + back[1] * H * .03, b * .078 * p.dia, Pm[0], Pm[1], b * .07 * p.dia]);
    // head
    const nA = 180 - p.bend * .55 - p.nod * .5, nk = dir(chest, nA, neck + H * .045);
    const hc = dir(nk, 180 - p.nod * .6, headH * .47), hm = mv(hc), nm = mv(nk);
    cone(Cm, b * .040, nm, H * .030 + headH * .02);
    const tilt = p.nod * RAD * .8, R = (x, y) => [hm[0] + (x * Math.cos(tilt) + y * Math.sin(tilt)) * headH, hm[1] + (-x * Math.sin(tilt) + y * Math.cos(tilt)) * headH];
    const c1 = R(-.04, .08), c2 = R(.07, -.10), ch = R(.17, -.30), ns = R(.36, -.045), br = R(.2, .1);
    S.push([...c1, headH * .385, ...c2, headH * .30]);
    S.push([...c2, headH * .22, ...ch, headH * .125]);
    hard.push([...br, headH * .10, ...ns, headH * .045]);
    // hair
    const sway = Math.sin(ph * 12.566) * .06;
    if (p.hair > .02) S.push([...R(-.12, .16), headH * .40 * p.hair, ...R(-.24, -.06), headH * .27 * p.hair]);
    if (p.tail > .05) { const a = R(-.42, .22), m = R(-.74 , .02 + sway), e = R(-.80 - sway, -.42 * p.tail + sway); hard.push([...a, headH * .13 * p.tail, ...m, headH * .15 * p.tail], [...m, headH * .15 * p.tail, ...e, headH * .05 * p.tail]); }
    if (p.bun > .05) hard.push([...R(-.50, .06), headH * .20 * p.bun, ...R(-.54, .04), headH * .20 * p.bun]);
    if (p.hair < .3) hard.push([...R(-.02, .44), headH * .05, ...R(.06, .56), headH * .02]);
    // legs
    for (const l of legs) {
      const K = mv(l.K), An = mv(l.An);
      cone(Pm, b * .056, K, w * .036); cone(K, w * .037, mv(l.An), w * .021);
      cone(mv(l.hl), w * .021, mv(l.tt), w * .013); cone(An, w * .021, mv(l.tt), w * .013);
      S.push([K[0] - (K[0]-An[0])*.3 - w*.006, K[1] - (K[1]-An[1])*.3, w * .032, K[0], K[1], w * .034]); // calf
    }
    // skirt or coat
    if (p.hem > .02) {
      const sw = (legs[0].hipA + legs[1].hipA) / 2 * .5, wide = Math.abs(legs[0].hipA - legs[1].hipA) / 60;
      const c = mv(dir(P, sw, p.hem * H * .82)), d = p.fl * H * (.55 + .55 * wide), rr = p.fl * H * .42;
      S.push([Pm[0], Pm[1] + H * .02, b * .058, c[0] - d * .8, c[1], rr], [Pm[0], Pm[1] + H * .02, b * .062, c[0] + d * .8, c[1], rr], [c[0] - d * .8, c[1], rr, c[0] + d * .8, c[1], rr]);
    }
    // arms
    const hands = arms.map(a => {
      const s = mv(a.sho), E = mv(a.E), W = mv(a.W), Hn = mv(a.Hn);
      S.push([...s, w * .034, ...E, w * .025]); S.push([...E, w * .025, ...W, w * .018]); S.push([...W, w * .019, ...Hn, w * .019]);
      return Hn;
    });
    if (p.cane > .3) {
      const h = hands[0], tip = [h[0] + .035 + Math.sin(ph * 6.283) * .05, Math.max(0, Math.sin(ph * 6.283 + .8) * .03) + .006 + lift * (lift > .02)];
      hard.push([h[0] - .028, h[1] + .012, .012, h[0] + .02, h[1] + .016, .012], [h[0] + .015, h[1] + .014, .0115, ...tip, .0105]);
    }
    return { S, hard, hands, k: H * .022, head: hm, top: hm[1] + headH * .5 };
  }

  function balloon(hand, at, r, sw = 0) {
    const [bx, by] = at, out = [];
    out.push([bx, by, r, bx, by, r], [bx, by - r * .12, r * .985, bx, by - r * .2, r * .95], [bx, by - r * .3, r * .89, bx, by - r * .46, r * .77], [bx, by - r * .6, r * .62, bx, by - r * .8, r * .36], [bx, by - r * 1.0, r * .10, bx, by - r * 1.18, r * .16]);
    if (hand) { // string: a slack curve in 6 bits
      const y0 = by - r * 1.2, mx = (hand[0] + bx) / 2 + sw, my = (hand[1] + y0) / 2 - .01; let q = [bx, y0];
      for (let i = 1; i <= 8; i++) { const t = i / 8, u = 1 - t, n = [u * u * bx + 2 * u * t * mx + t * t * hand[0], u * u * y0 + 2 * u * t * my + t * t * hand[1]]; out.push([...q, .0085, ...n, .0085]); q = n; }
    }
    return out;
  }

  // timeline -------------------------------------------------------------
  // fractions of the turn, so the film can be cut to any number of frames
  const CH = [
    { at: 0,   name: 'Crawling' }, { at: 9/72,  name: 'First steps' }, { at: 19/72, name: 'A balloon' },
    { at: 33/72, name: 'Letting go' }, { at: 43/72, name: 'Hand in hand' }, { at: 56/72, name: 'Three legs' }, { at: 67/72, name: 'Held on' },
  ];
  const T = [[0, 'baby'], [8, 'baby'], [10.5, 'toddler'], [16, 'toddler'], [20, 'child'], [30, 'child'], [35, 'teen'], [38, 'teen'], [42, 'adult'], [50, 'adult'], [55, 'middle'], [60, 'old'], [72, 'old']];
  const sm = (a, b, x) => { x = Math.max(0, Math.min(1, (x - a) / (b - a))); return x * x * (3 - 2 * x); };

  function frame(f) { // f in [0,72)
    let i = 0; while (i < T.length - 2 && f >= T[i + 1][0]) i++;
    const p = mix(A[T[i][1]], A[T[i + 1][1]], sm(T[i][0], T[i + 1][0], f));
    // stride phase: small people take quicker steps
    const ph = f / 12;
    const parts = [];
    let bal = null, opt = { arm: [null, null] };
    if (f >= 18 && f < 33) { const t = sm(18, 20, f); opt.arm[0] = [118, 150, t]; }                 // holding the string
    if (f >= 31.5 && f < 36) opt.arm[0] = [140, 165, 1 - sm(33, 36, f)];                              // reaching after it
    const pair = sm(43, 45, f) * (1 - sm(54.5, 56.5, f));
    if (pair > 0) { opt.arm[0] = [34, 40, pair]; opt.x = -.13 * pair; }
    const up = f > 67 ? Math.pow((f - 67) / 5, 1.7) * .95 : 0;
    if (f > 63.5) { const t = sm(63.5, 66, f); opt.arm[1] = [150, 172, t]; }
    if (up) { opt.lift = up; p.hg *= .5; p.kb += 14 * sm(67, 69, f); p.ank = -30 * sm(67, 69, f); p.bend *= 1 - .7 * sm(66, 69, f); p.lean *= 1 - .6 * sm(66, 69, f); }
    const F = figure(p, ph, opt); parts.push(F);
    const r = .092;
    if (f >= 18 && f < 32) { const h = F.hands[0], g = sm(17.5, 20, f); parts.push({ S: [], hard: balloon(h, [h[0] - .10 + .02 * Math.sin(f), h[1] + .33 * g + .0], r * g, .02 * Math.sin(f * .9)), k: 0 }); }
    else if (f >= 32 && f < 41) { const t = f - 31, x = .12 + t * .045 + .015 * Math.sin(f * 1.3), y = .98 + t * .055; parts.push({ S: [], hard: balloon([x - .06, y - .36], [x, y], r, -.03), k: 0 }); }
    if (pair > .5) { // a smaller hand
      const c = { ...A.child, H: .47, hd: .225, leg: .40, w: 1.2, b: 1.12, tail: 0, hem: 0, fl: 0 };
      const ent = 0;
      const K = figure(c, ph * 1.0 + .5, { x: .185 + ent, arm: [null, [-112, -128, 1]] }); parts.push(K);
      const a = F.hands[0], b = K.hands[1]; parts.push({ S: [], hard: [[...a, .016, ...b, .015]], k: 0 });
    }
    if (f >= 60) { // the balloon comes back down
      const t = sm(60, 66, f), h = F.hands[1];
      const free = [-.42 + .02 * Math.sin(f), 1.55 - .32 * t], held = [h[0] - .05, h[1] + .36];
      const g = sm(64, 66.5, f), at = [free[0] + (held[0] - free[0]) * g, free[1] + (held[1] - free[1]) * g];
      const tail = [at[0] + .03, at[1] - .36], e = [tail[0] + (h[0] - tail[0]) * g, tail[1] + (h[1] - tail[1]) * g];
      parts.push({ S: [], hard: balloon(e, at, r, .02), k: 0 });
    }
    return parts;
  }

  // raster ---------------------------------------------------------------
  function sdCone(px, py, c) { // round cone, cheap version: radius lerped along the axis
    const bx = c[3] - c[0], by = c[4] - c[1], ax = px - c[0], ay = py - c[1], l = bx * bx + by * by;
    let t = l > 1e-9 ? (ax * bx + ay * by) / l : 0; t = t < 0 ? 0 : t > 1 ? 1 : t;
    const dx = ax - bx * t, dy = ay - by * t; return Math.sqrt(dx * dx + dy * dy) - (c[2] + (c[5] - c[2]) * t);
  }
  // draws into Uint8 mask, w*h, world box: x in [-ux,ux], y in [-uy,uy] of the picture plane
  function draw(f, w, h, ux, uy, scale, y0) {
    const m = new Uint8Array(w * h), parts = frame(f);
    for (const F of parts) {
      let x0 = 9, x1 = -9, ya = 9, yb = -9;
      for (const c of [...F.S, ...F.hard]) { const r = Math.max(c[2], c[5]) + .03; x0 = Math.min(x0, c[0] - r, c[3] - r); x1 = Math.max(x1, c[0] + r, c[3] + r); ya = Math.min(ya, c[1] - r, c[4] - r); yb = Math.max(yb, c[1] + r, c[4] + r); }
      const X = i => ((i + .5) / w * 2 - 1) * ux / scale, Y = j => ((1 - (j + .5) / h * 2) * uy - y0) / scale;
      const i0 = Math.max(0, Math.floor(((x0 * scale / ux) + 1) / 2 * w)), i1 = Math.min(w, Math.ceil(((x1 * scale / ux) + 1) / 2 * w));
      const j0 = Math.max(0, Math.floor((1 - (yb * scale + y0) / uy) / 2 * h)), j1 = Math.min(h, Math.ceil((1 - (ya * scale + y0) / uy) / 2 * h));
      for (let j = j0; j < j1; j++) for (let i = i0; i < i1; i++) {
        const x = X(i), y = Y(j); let d = 1, k = F.k;
        for (const c of F.S) { const e = sdCone(x, y, c); if (e < d + k) { const q = Math.max(k - Math.abs(d - e), 0) / k; d = Math.min(d, e) - q * q * k * .25; } }
        if (d > 0) for (const c of F.hard) { const e = sdCone(x, y, c); if (e < d) d = e; if (d <= 0) break; }
        if (d <= 0) m[j * w + i] = 1;
      }
    }
    return m;
  }
  return { draw, CH, frame };
})();
if (typeof module !== 'undefined') module.exports = FILM;
