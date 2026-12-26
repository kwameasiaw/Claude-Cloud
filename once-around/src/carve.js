/* The knife. Runs in a worker.
   Drop random grains into a solid ball. Test each one against every picture.
   A grain that would stand in the light of even one picture is thrown away. */
function knife(post, job) {
  const { W, N, D, rot, masks, cap, seconds, need } = job, WW = W * W;
  const U = D / Math.sqrt(D * D - 1) * 1.004, half = W / 2, sc = half / U, r = job.r;
  let seed = 7; const rnd = () => { seed = seed + 0x6D2B79F5 | 0; let t = Math.imul(seed ^ seed >>> 15, 1 | seed); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
  // the light, thickened by the radius of one grain
  const R = Math.ceil(r), off = [];
  for (let a = -R; a <= R; a++) for (let b = -R; b <= R; b++) if (a * a + b * b <= r * r + .3) off.push(a * W + b);
  const no = off.length, fat = new Uint8Array(N * WW), cover = new Uint8Array(N * WW), px = new Int32Array(N);
  for (let f = 0; f < N; f++) for (let j = R; j < W - R; j++) for (let i = R; i < W - R; i++) { const q = f * WW + j * W + i; if (masks[q]) for (let o = 0; o < no; o++) fat[q + off[o]] = 1; }
  for (let q = 0; q < fat.length; q++) if (masks[q]) fat[q] = 1; // the outermost rows too
  const snap = v => Math.round(v * 32767) / 32767; // test grains exactly where they will be stored
  // how many pictures would this grain spoil? gives up once past lim
  function spoils(x, y, z, lim) {
    let h = 0;
    for (let i = 0, m = 0; i < N; i++, m += 9) {
      const k = D / (D - (x * rot[m + 6] + y * rot[m + 7] + z * rot[m + 8])) * sc;
      const a = (half + (x * rot[m] + y * rot[m + 1] + z * rot[m + 2]) * k) | 0, b = (half - (x * rot[m + 3] + y * rot[m + 4] + z * rot[m + 5]) * k) | 0;
      const q = i * WW + b * W + a; px[i] = q;
      if (fat[q] === 1 && ++h > lim) return h;
    }
    return h;
  }
  let n = 0, tried = 0, buf = [], kept0 = 0;
  const put = (x, y, z) => { n++; buf.push(Math.round(x * 32767), Math.round(y * 32767), Math.round(z * 32767)); for (let i = 0; i < N; i++) for (let o = 0; o < no; o++) { const e = px[i] + off[o]; if (cover[e] < 250) cover[e]++; } };
  const T0 = Date.now(); let last = T0;
  const flush = (phase, done) => { post({ grains: Int16Array.from(buf), n, tried, phase, done, ms: Date.now() - T0 }); buf = []; last = Date.now(); };
  const tick = phase => { if (Date.now() - last > 70) flush(phase, false); };

  // 1. dust, thrown at random
  const want = Math.max(1, N * .15 | 0);
  let miss = 0;
  while (n < cap * .8 && Date.now() - T0 < seconds * 500) {
    for (let t = 0; t < 4000; t++) {
      const x = snap(rnd() * 2 - 1), y = snap(rnd() * 2 - 1), z = snap(rnd() * 2 - 1); if (x * x + y * y + z * z > .9999) continue; tried++;
      if (spoils(x, y, z, 0)) continue;
      let g = 0; for (let i = 0; i < N; i++) if (cover[px[i]] < need) g++;
      if (g >= want) { put(x, y, z); miss = 0; } else miss++;
    }
    tick(1); if (miss > 60000) break;
  }
  // 2. wherever light still leaks, search along that one ray for a grain that may stay
  for (let tol = 0; tol <= job.tol; tol++) for (let f0 = 0; f0 < N; f0++) {
    const f = (f0 * 19) % N === 0 && f0 ? f0 : (f0 * 19) % N, m = f * 9;
    if (Date.now() - T0 > seconds * 1000) break;
    for (let j = 0; j < W; j++) for (let i = 0; i < W; i++) {
      const q = f * WW + j * W + i; if (cover[q] || masks[q] || (fat[q] && tol < 1)) continue;
      const u = (i + .5 - half) / sc, v = (half - j - .5) / sc, rr = u * u + v * v, a = 1 + rr / (D * D), B = -rr / D, d = B * B - a * (rr - .999); if (d <= 0) continue;
      const s = Math.sqrt(d), z0 = (-B - s) / a, z1 = (-B + s) / a; let best = 99, bx = 0, by = 0, bz = 0;
      if (fat[q]) continue;
      for (let k = 0; k < 40; k++) {
        const c = z0 + (z1 - z0) * rnd(), e = (D - c) / D, xr = u * e, yr = v * e; tried++;
        const x = snap(xr * rot[m] + yr * rot[m + 3] + c * rot[m + 6]), y = snap(xr * rot[m + 1] + yr * rot[m + 4] + c * rot[m + 7]), z = snap(xr * rot[m + 2] + yr * rot[m + 5] + c * rot[m + 8]);
        const h = spoils(x, y, z, Math.min(best - 1, tol)); if (h < best) { best = h; bx = x; by = y; bz = z; if (!h) break; }
      }
      if (best <= tol && n < cap) { spoils(bx, by, bz, 99); put(bx, by, bz); }
    }
    tick(2);
  }
  flush(3, true);
}
/* Before carving someone's words: two seconds of trial and error, on a coarse copy of the ball,
   to find angles at which the words get in each other's way as little as possible. */
function aim(job, ms) {
  const { N, D } = job, w = 96, k = job.W / w, ww = w * w, U = D / Math.sqrt(D * D - 1) * 1.004, h = w / 2, sc = h / U, P = 45000;
  const m = new Uint8Array(N * ww), wt = new Uint8Array(N * ww), q = job.q.map(x => x.slice());
  for (let f = 0; f < N; f++) for (let j = 0; j < w; j++) for (let i = 0; i < w; i++) m[f * ww + j * w + i] = job.masks[f * job.W * job.W + ((j + .5) * k | 0) * job.W + ((i + .5) * k | 0)];
  for (let f = 0; f < N; f++) for (let j = 6; j < w - 6; j++) for (let i = 6; i < w - 6; i++) { const e = f * ww + j * w + i; if (m[e] || Math.hypot(i + .5 - h, j + .5 - h) > .92 * sc) continue; let n = 0; for (let b = -6; b <= 6 && !n; b += 2) for (let a = -6; a <= 6; a++) if (m[e + b * w + a]) { n = 1; break; } wt[e] = n ? 4 : 1; }
  const pt = new Float32Array(P * 3); for (let i = 0; i < P;) { const x = Math.random() * 2 - 1, y = Math.random() * 2 - 1, z = Math.random() * 2 - 1; if (x * x + y * y + z * z < .99) { pt[i * 3] = x; pt[i * 3 + 1] = y; pt[i * 3 + 2] = z; i++; } }
  const px = [], cnt = new Uint8Array(P), keep = new Int32Array(P), c = new Uint8Array(ww + 2 * w), bad = new Float64Array(N);
  const proj = ([x, y, z, s], o) => { const a = 1-2*(y*y+z*z), b = 2*(x*y-z*s), d = 2*(x*z+y*s), e = 2*(x*y+z*s), f = 1-2*(x*x+z*z), g = 2*(y*z-x*s), l = 2*(x*z-y*s), n = 2*(y*z+x*s), r = 1-2*(x*x+y*y); for (let i = 0, t = 0; i < P; i++, t += 3) { const X = pt[t], Y = pt[t + 1], Z = pt[t + 2], u = D / (D - (X * l + Y * n + Z * r)) * sc; o[i] = ((h - (X * e + Y * f + Z * g) * u) | 0) * w + ((h + (X * a + Y * b + Z * d) * u) | 0); } return o; };
  const add = (f, o, v) => { const b = f * ww; for (let i = 0; i < P; i++) cnt[i] += v * m[b + o[i]]; };
  const score = () => { let n = 0, s = 0; for (let i = 0; i < P; i++) if (cnt[i] === 0) keep[n++] = i; for (let f = 0; f < N; f++) { c.fill(0); const o = px[f]; for (let i = 0; i < n; i++) { const e = o[keep[i]] + w; c[e] = c[e + 1] = c[e - 1] = c[e + w] = c[e - w] = 1; } let b = 0; const g = f * ww; for (let e = 0; e < ww; e++) if (c[e + w] === 0) b += wt[g + e]; bad[f] = b; s += b * b; } return s; };
  for (let f = 0; f < N; f++) { px[f] = proj(q[f], new Int32Array(P)); add(f, px[f], 1); }
  let best = score(), spare = new Int32Array(P); const T0 = Date.now();
  while (Date.now() - T0 < ms && best > 0) {
    let f = Math.random() * N | 0; const o = Math.random() * N | 0; if (bad[o] > bad[f]) f = o;
    const A = [.06, .2, .6, 1.4][Math.random() * 4 | 0] * Math.sqrt(-2 * Math.log(Math.random() + 1e-9)), u = Math.random() * 2 - 1, t = Math.random() * 6.283, v = Math.sqrt(1 - u * u), sn = Math.sin(A / 2), a = [v * Math.cos(t) * sn, v * Math.sin(t) * sn, u * sn, Math.cos(A / 2)], b = q[f];
    const nq = [a[3]*b[0]+a[0]*b[3]+a[1]*b[2]-a[2]*b[1], a[3]*b[1]-a[0]*b[2]+a[1]*b[3]+a[2]*b[0], a[3]*b[2]+a[0]*b[1]-a[1]*b[0]+a[2]*b[3], a[3]*b[3]-a[0]*b[0]-a[1]*b[1]-a[2]*b[2]];
    const old = px[f]; proj(nq, spare); add(f, old, -1); add(f, spare, 1); px[f] = spare; const s = score();
    if (s < best) { best = s; q[f] = nq; spare = old; } else { add(f, spare, -1); add(f, old, 1); px[f] = old; }
  }
  return q;
}
if (typeof module !== 'undefined') module.exports = knife;
