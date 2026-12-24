// Taşlar, harfler, bilge ve devler. Hepsi kodla üretilir.
'use strict';
const seeded = s => () => (s = (s * 16807) % 2147483647) / 2147483647;
const face = (out, a, b, c, col, e = 0) => { const n = V.norm(V.cross(V.sub(b, a), V.sub(c, a))); for (const p of [a, b, c]) out.push(...p, ...n, ...col, e); };
const shade = (c, k) => c.map(x => x * k);

/** Köşeleri oynatılmış, düz yüzeyli kaya. round: 0 kutu, 1 küre. */
function rock(out, r, [w, h, d], { at = [0, 0, 0], n = 2, jit = .12, round = .35, cols, glow = 0, taper = 0 } = {}) {
  const memo = new Map(), pt = (x, y, z) => {
    const k = `${x},${y},${z}`; if (memo.has(k)) return memo.get(k);
    let p = [x / n * 2 - 1, y / n * 2 - 1, z / n * 2 - 1]; const s = V.mul(V.norm(p), 1.12); p = V.mix(p, s, round); const tp = 1 - taper * (p[1] * .5 + .5);
    p = [(p[0] * tp + (r() - .5) * jit * 2) * w / 2 + at[0], (p[1] + (r() - .5) * jit * 2) * h / 2 + at[1], (p[2] * tp + (r() - .5) * jit * 2) * d / 2 + at[2]]; memo.set(k, p); return p;
  };
  const q = (a, b, c, e) => { const col = shade(cols[r() * cols.length | 0], .85 + r() * .3); if (r() < .5) { face(out, a, b, c, col, glow); face(out, a, c, e, shade(col, .9 + r() * .2), glow); } else { face(out, a, b, e, col, glow); face(out, b, c, e, shade(col, .9 + r() * .2), glow); } };
  for (let i = 0; i < n; i++) for (let j = 0; j < n; j++) {
    q(pt(i, j, n), pt(i + 1, j, n), pt(i + 1, j + 1, n), pt(i, j + 1, n)); q(pt(i + 1, j, 0), pt(i, j, 0), pt(i, j + 1, 0), pt(i + 1, j + 1, 0));
    q(pt(n, i, j + 1), pt(n, i, j), pt(n, i + 1, j), pt(n, i + 1, j + 1)); q(pt(0, i, j), pt(0, i, j + 1), pt(0, i + 1, j + 1), pt(0, i + 1, j));
    q(pt(i, n, j + 1), pt(i + 1, n, j + 1), pt(i + 1, n, j), pt(i, n, j)); q(pt(i, 0, j), pt(i + 1, 0, j), pt(i + 1, 0, j + 1), pt(i, 0, j + 1));
  }
  return out;
}
/** Kırık uçlu diken ya da kristal: tabandan uca. */
function spike(out, r, a, b, w, col, glow = 0, sides = 5) {
  const ax = V.norm(V.sub(b, a)), u = V.norm(V.cross(ax, Math.abs(ax[1]) > .9 ? [1, 0, 0] : [0, 1, 0])), v = V.cross(ax, u), mid = V.mix(a, b, .28), ring = (c, k) => Array.from({ length: sides }, (_, i) => { const t = i / sides * 6.2832 + .3; return V.add(c, V.add(V.mul(u, Math.cos(t) * w * k * (.85 + r() * .3)), V.mul(v, Math.sin(t) * w * k * (.85 + r() * .3)))); });
  const A = ring(a, .75), B = ring(mid, 1);
  for (let i = 0; i < sides; i++) { const j = (i + 1) % sides, c = shade(col, .75 + r() * .5); face(out, A[i], A[j], B[j], c, glow); face(out, A[i], B[j], B[i], c, glow); face(out, B[i], B[j], b, shade(col, .8 + r() * .5), glow); face(out, A[j], A[i], a, c, glow); }
  return out;
}

// Harf çizgisi -> üçgenler (kulak kesme, delikler köprüyle bağlanır)
function letterMesh(ch, col, sideCol, glow, sis = 0) {
  const [w, cs] = VERI.harf[ch] || VERI.harf.A, area = c => { let s = 0; for (let i = 0; i < c.length; i++) { const a = c[i], b = c[(i + 1) % c.length]; s += a[0] * b[1] - b[0] * a[1]; } return s / 2; };
  const loops = cs.map(f => { const o = []; for (let i = 0; i < f.length; i += 2) o.push([f[i] - w / 2, f[i + 1] - .5]); return o; });
  const inside = (p, c) => { let k = false; for (let i = 0, j = c.length - 1; i < c.length; j = i++) if ((c[i][1] > p[1]) !== (c[j][1] > p[1]) && p[0] < (c[j][0] - c[i][0]) * (p[1] - c[i][1]) / (c[j][1] - c[i][1]) + c[i][0]) k = !k; return k; };
  const depth = loops.map((c, i) => loops.filter((o, j) => j !== i && inside(c[0], o)).length), out = [], D = .2;
  loops.forEach((c, i) => { const hole = depth[i] % 2; if ((area(c) < 0) !== !!hole) c.reverse(); });
  if (sis) loops.forEach(c => { const q = c.map((p, i) => { const a = c[(i + c.length - 1) % c.length], b = c[(i + 1) % c.length], n = (u, v) => { const l = Math.hypot(v[0] - u[0], v[1] - u[1]) || 1; return [(v[1] - u[1]) / l, -(v[0] - u[0]) / l]; }, s = n(a, p), t = n(p, b), k = Math.max(.5, 1 + s[0] * t[0] + s[1] * t[1]); return [p[0] + (s[0] + t[0]) / k * sis, p[1] + (s[1] + t[1]) / k * sis]; }); q.forEach((p, i) => { c[i][0] = p[0]; c[i][1] = p[1]; }); });
  // Pah için her köşenin içe kaymış yeri
  const kay = new Map(); loops.forEach(c => c.forEach((p, i) => { const a = c[(i + c.length - 1) % c.length], b = c[(i + 1) % c.length], n = (u, v) => { const l = Math.hypot(v[0] - u[0], v[1] - u[1]) || 1; return [-(v[1] - u[1]) / l, (v[0] - u[0]) / l]; }, s = n(a, p), t = n(p, b), k = Math.max(.45, 1 + s[0] * t[0] + s[1] * t[1]); kay.set(p, [p[0] + (s[0] + t[0]) / k * .026, p[1] + (s[1] + t[1]) / k * .026]); })); const icN = p => kay.get(p) || p;
  loops.forEach((outer, i) => {
    if (depth[i] % 2) return; let poly = outer.slice();
    loops.filter((c, j) => depth[j] % 2 && inside(c[0], outer)).sort((a, b) => Math.max(...b.map(p => p[0])) - Math.max(...a.map(p => p[0]))).forEach(h => {
      let hi = 0; h.forEach((p, k) => { if (p[0] > h[hi][0]) hi = k; }); let best = -1, bd = 1e9;
      const cross = (a, b, c, d) => { const o = (p, q, r) => (q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0]); return o(a, b, c) * o(a, b, d) < -1e-12 && o(c, d, a) * o(c, d, b) < -1e-12; };
      poly.forEach((p, k) => { const dd = Math.hypot(p[0] - h[hi][0], p[1] - h[hi][1]); if (dd < bd && !poly.some((q, m) => cross(p, h[hi], q, poly[(m + 1) % poly.length])) && !h.some((q, m) => cross(p, h[hi], q, h[(m + 1) % h.length]))) { bd = dd; best = k; } });
      if (best < 0) best = 0; poly = [...poly.slice(0, best + 1), ...h.slice(hi), ...h.slice(0, hi + 1), ...poly.slice(best)];
    });
    const o = (a, b, c) => (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]); let guard = 4000;
    while (poly.length > 2 && guard--) {
      let cut = false;
      for (let k = 0; k < poly.length; k++) {
        const a = poly[(k + poly.length - 1) % poly.length], b = poly[k], c = poly[(k + 1) % poly.length], s = o(a, b, c);
        if (s <= 1e-9) { if (s > -1e-9) { poly.splice(k, 1); cut = true; break; } continue; }
        if (poly.some(p => p !== a && p !== b && p !== c && !(p[0] === a[0] && p[1] === a[1]) && !(p[0] === b[0] && p[1] === b[1]) && !(p[0] === c[0] && p[1] === c[1]) && o(a, b, p) >= -1e-9 && o(b, c, p) >= -1e-9 && o(c, a, p) >= -1e-9)) continue;
        face(out, [...icN(a), D + .039], [...icN(b), D + .039], [...icN(c), D + .039], col, glow); face(out, [...c, -D], [...b, -D], [...a, -D], col, glow); poly.splice(k, 1); cut = true; break;
      }
      if (!cut) poly.splice(0, 1);
    }
  });
  const pah = .026, ic = c => c.map(icN);
  for (const c of loops) { const q = ic(c); for (let i = 0; i < c.length; i++) { const a = c[i], b = c[(i + 1) % c.length], A = q[i], B = q[(i + 1) % c.length], n = col.map((x, k) => (x + sideCol[k]) / 2); face(out, [...a, D], [...b, D], [...B, D + pah * 1.5], n, glow * .7); face(out, [...a, D], [...B, D + pah * 1.5], [...A, D + pah * 1.5], n, glow * .7); } }
  for (const c of loops) for (let i = 0; i < c.length; i++) { const a = c[i], b = c[(i + 1) % c.length]; face(out, [...a, -D], [...b, -D], [...b, D], sideCol, glow * .5); face(out, [...a, -D], [...b, D], [...a, D], sideCol, glow * .5); }
  return { a: out, w };
}

/** Beş dev. Renkler: taş tonları, zırh, ışık; gökyüzü ve ışık ayarı. */
const DEVLER = [
  { ad: 'KAYAÇ', unvan: 'Uyuyan dağ', can: 150, vur: 9, sure: 13, seed: 11, tas: [0x62646c, 0x7b7c84, 0x484a52], zirh: [0x3f5c40, 0x55744c, 0x2d4632], isik: 0xff8420, boynuz: 'koc',
    env: { top: 0x0d1636, mid: 0x4a3a63, hor: 0xf08a4c, cloudC: 0xf7a878, cloudS: 0x5a3f66, neb: 0x4a2f5a, sunC: 0xffcb9a, sky: 0x8494d0, gnd: 0x6a4038, rimC: 0xffb27a, moonC: 0xf3dcc0, star: .15, moonR: .15, ring: 0, aur: 0, storm: 0 } },
  { ad: 'BUZUL', unvan: 'Bin yılın soğuğu', can: 210, vur: 11, sure: 12, seed: 29, tas: [0x7fa9c9, 0xa9cfe6, 0x5b86ab], zirh: [0xe6f6ff, 0xc3e6f7, 0x9fd0ea], isik: 0x57f0ff, boynuz: 'kristal',
    env: { top: 0x050a24, mid: 0x0f2a52, hor: 0x3f86a0, cloudC: 0xa8d5e6, cloudS: 0x24486e, neb: 0x1a2f7a, sunC: 0xa8d8ff, sky: 0x5f8fc0, gnd: 0x24405e, rimC: 0x9fe8ff, moonC: 0xdcefff, star: 1, moonR: .11, ring: 0, aur: 1, storm: 0 } },
  { ad: 'KORHAN', unvan: 'Yanan taht', can: 280, vur: 13, sure: 11, seed: 47, tas: [0x2c2526, 0x3b3030, 0x1d191b], zirh: [0x4a3a38, 0x5d4642, 0x332a2b], isik: 0xff5a14, boynuz: 'uzun',
    env: { top: 0x1a0710, mid: 0x5c1616, hor: 0xff7a2a, cloudC: 0xff8f45, cloudS: 0x4a1418, neb: 0x7a1a10, sunC: 0xff8a3c, sky: 0x8a4a3c, gnd: 0x7a2c14, rimC: 0xff8040, moonC: 0xff9a5a, star: .1, moonR: .2, ring: 0, aur: 0, storm: .55 } },
  { ad: 'GÖKYAR', unvan: 'Fırtınanın yumruğu', can: 360, vur: 15, sure: 10.5, seed: 73, tas: [0x3a3d63, 0x4d5184, 0x2a2b49], zirh: [0xb08a3c, 0xd2ab55, 0x8a6a2c], isik: 0xa58bff, boynuz: 'tac',
    env: { top: 0x0b0c26, mid: 0x2b2c62, hor: 0x7a6cb8, cloudC: 0x8d86c8, cloudS: 0x23224c, neb: 0x3a2a7a, sunC: 0xb9b0ff, sky: 0x6a68b0, gnd: 0x2a2850, rimC: 0xc4b8ff, moonC: 0xcfc8ff, star: .25, moonR: 0, ring: 0, aur: 0, storm: 1 } },
  { ad: 'HİÇLİK', unvan: 'Sözleri yutan', can: 460, vur: 17, sure: 10, seed: 91, tas: [0x17121f, 0x231a30, 0x0f0c16], zirh: [0xe9e2f2, 0xcfc4de, 0xb3a6c6], isik: 0xff2f8e, boynuz: 'hale',
    env: { top: 0x05020c, mid: 0x1c0a33, hor: 0x8a1f6a, cloudC: 0x7a2a72, cloudS: 0x1a0a2c, neb: 0x8a1f7a, sunC: 0xff7ac0, sky: 0x5a3a78, gnd: 0x3a1038, rimC: 0xff8ad0, moonC: 0xffb8e0, star: 1, moonR: .26, ring: 1, aur: 0, storm: 0 } },
  { ad: 'ZEHRAN', unvan: 'Bataklığın nefesi', can: 540, vur: 18, sure: 9.6, seed: 137, tas: [0x2b3a2a, 0x3a4c34, 0x1e2a20], zirh: [0x6a3f86, 0x8453a4, 0x4e2c66], isik: 0xa8ff2e, boynuz: 'uzun',
    env: { top: 0x06120e, mid: 0x1c3a2a, hor: 0x8fae3a, cloudC: 0xa9c25a, cloudS: 0x213a2a, neb: 0x2a5a2a, sunC: 0xe0ff9a, sky: 0x6f9a68, gnd: 0x2c4424, rimC: 0xd0ff80, moonC: 0xe8ffc0, star: .4, moonR: .13, ring: 0, aur: .5, storm: .1 } },
  { ad: 'AYNAZ', unvan: 'Bin yüzlü ayna', can: 640, vur: 20, sure: 9.2, seed: 59, tas: [0x8f98b0, 0xb4bccf, 0x6c7590], zirh: [0xf4f0ff, 0xd8dcf0, 0xffe6a0], isik: 0xffe27a, boynuz: 'tac',
    env: { top: 0x101a3a, mid: 0x4a5a94, hor: 0xf0cfa8, cloudC: 0xf4e4e0, cloudS: 0x5a6290, neb: 0x6a7ac0, sunC: 0xfff2d0, sky: 0xa8b4e4, gnd: 0x6a6a90, rimC: 0xfff0d0, moonC: 0xffffff, star: .6, moonR: .22, ring: 1, aur: .3, storm: 0 } },
  { ad: 'KADİM', unvan: 'İlk sözün bekçisi', can: 800, vur: 22, sure: 8.8, seed: 211, tas: [0x1c1a22, 0x2c2832, 0x121016], zirh: [0xd9a441, 0xf2c566, 0xa87a2a], isik: 0xff3b2a, boynuz: 'hale',
    env: { top: 0x080208, mid: 0x3a0c14, hor: 0xd8602a, cloudC: 0xd87a4a, cloudS: 0x2c0c14, neb: 0x8a2a1a, sunC: 0xffb070, sky: 0x8a4a48, gnd: 0x4a1c18, rimC: 0xffa060, moonC: 0xff7050, star: 1, moonR: .3, ring: 1, aur: 0, storm: .8 } },
];
for (const d of DEVLER) { for (const k in d.env) if (Array.isArray(d.env[k]) === false && k !== 'star' && !['moonR', 'ring', 'aur', 'storm'].includes(k)) d.env[k] = hex(d.env[k]); d.env.glowC = hex(d.isik); d.renk = '#' + d.isik.toString(16).padStart(6, '0'); }

class Dev {
  constructor(m, d) {
    this.d = d; const r = this.r = seeded(d.seed), S = d.tas.map(hex), Z = d.zirh.map(hex), G = d.env.glowC, N = (f, p, rot, s) => { const a = []; f(a); return new Node3(m.mesh(a), p, rot, s); };
    const R = (s, o) => a => rock(a, r, s, { cols: S, ...o }), grp = p => new Node3(null, p), arm = this.zirh = [];
    const plate = (parent, size, p, rot, o) => { const n = N(a => { rock(a, r, size, { cols: Z, jit: .1, n: 2, round: .3, ...o }); for (let i = 0; i < 2; i++) spike(a, r, [(r() - .5) * size[0] * .6, size[1] * .2, size[2] * .2], [(r() - .5) * size[0] * .8, size[1] * (.8 + r() * .4), size[2] * .7], size[0] * .1, Z[0]); }, p, rot); parent.put(n); arm.push(n); return n; };
    this.kok = grp([0, 0, -40]); this.govde = N(R([19, 17, 11], { n: 4, jit: .09, round: .45 }), [0, 9, 0]); this.kok.put(this.govde);
    this.govde.put(N(R([13, 14, 9], { n: 3 }), [0, -12, 0]));
    // Göğüsteki öz
    this.oz = N(a => { spike(a, r, [0, 0, 0], [0, 4.4, 0], 2.3, G, 1, 6); spike(a, r, [0, 0, 0], [0, -4.4, 0], 2.3, G, 1, 6); }, [0, .6, 5.6]); this.govde.put(this.oz);
    this.govde.put(N(a => { for (let i = 0; i < 8; i++) { const t = i / 8 * 6.283, c = [Math.cos(t) * 4.4, Math.sin(t) * 5.2 + .6, 5.1]; rock(a, r, [2.6, 2.6, 2.4], { at: c, cols: S, n: 1, jit: .2, round: 0 }); } }));
    plate(this.govde, [7.5, 8, 3.4], [-6.3, 3.4, 5], [.1, -.3, .16]); plate(this.govde, [7.5, 8, 3.4], [6.3, 3.4, 5], [.1, .3, -.16]);
    plate(this.govde, [6.5, 5, 3], [-5, -5.2, 5], [-.1, -.25, -.2]); plate(this.govde, [6.5, 5, 3], [5, -5.2, 5], [-.1, .25, .2]);
    this.govde.put(N(a => { for (let i = 0; i < 9; i++) { const x = (i - 4) * 2.1, e = d.boynuz === 'kristal' ? 1.5 : 1; spike(a, r, [x, 5.5, -4], [x * 1.55, 5 + (13 - Math.abs(x)) * .72 * e + r() * 2, -8 - r() * 3], 1.5, i % 2 && d.boynuz !== 'koc' ? G : S[0], i % 2 && d.boynuz !== 'koc' ? .8 : 0); } }));
    // Baş
    this.bas = grp([0, 9, 2.4]); this.govde.put(this.bas); const H = N(R([8.4, 8, 7.8], { n: 3, jit: .09, round: .5, taper: .1 }), [0, 3.6, 0]); this.bas.put(H);
    this.gozler = [-1, 1].map(s => { const n = N(a => { const p = [[-1.25, -.15], [1.2, -.62], [1.15, .12], [-.95, .62]].map(([x, y]) => [x * -s, y, 0]); if (s > 0) p.reverse(); face(a, p[0], p[1], p[2], G, 1.3); face(a, p[0], p[2], p[3], G, 1.3); }, [s * 1.95, 3.8, 4.28]); this.bas.put(n); return n; });
    this.bas.put(N(a => { for (const s of [-1, 1]) rock(a, r, [4.2, 1.7, 2.6], { at: [0, 0, 0].map((_, i) => [s * 2.1, 5.35, 3.7][i]), cols: S, jit: .14, n: 2, round: .2 }); rock(a, r, [1.7, 3.2, 2], { at: [0, 3, 4.1], cols: S, jit: .12, n: 1, round: .1 }); }));
    this.cene = grp([0, 1.5, .4]); this.bas.put(this.cene); this.cene.put(N(a => { rock(a, r, [6.8, 2.8, 6.6], { at: [0, -1.4, 1.1], cols: S, jit: .1, n: 2, round: .3 }); for (let i = 0; i < 6; i++) spike(a, r, [-2.4 + i * .96, -.3, 4], [-2.4 + i * .96, 1.1 + r() * .5, 4.3], .36, shade(Z[1], 1.1)); }));
    this.agiz = N(a => rock(a, r, [4.6, 1.5, 1], { at: [0, .1, 3.3], cols: [G], glow: 1, n: 1, jit: .05, round: 0 })); this.bas.put(this.agiz); this.agiz.p = [0, 1, 0];
    const horn = (pts, w, c = Z[2], g = 0) => a => { for (const s of [-1, 1]) for (let i = 0; i + 1 < pts.length; i++) { const f = p => [p[0] * s, p[1], p[2]]; spike(a, r, f(pts[i]), V.mix(f(pts[i]), f(pts[i + 1]), 1.35), w * (1 - i * .22), c, g, 6); } };
    const B = { koc: horn([[3.4, 6, 0], [7, 7.4, -1], [8.8, 4.2, 1], [7.4, 1.6, 4]], 1.6), kristal: horn([[2.4, 7, 0], [4.4, 14, -1]], 1.5, G, .7), uzun: horn([[3, 6.6, 0], [6.6, 9, .5], [7.4, 14.5, 2.6]], 1.5),
      tac: a => { for (let i = 0; i < 7; i++) { const t = (i / 6 - .5) * 2.7; spike(a, r, [Math.sin(t) * 4, 7, Math.cos(t) * 3.4], [Math.sin(t) * 5.6, 11 + (i === 3 ? 3 : i % 2 ? 1.4 : 0), Math.cos(t) * 4.2], .9, Z[1]); } },
      hale: a => { for (let i = 0; i < 16; i++) { const t = i / 16 * 6.283; spike(a, r, [Math.cos(t) * 8, 5 + Math.sin(t) * 8, -3], [Math.cos(t) * (i % 2 ? 10 : 12.5), 5 + Math.sin(t) * (i % 2 ? 10 : 12.5), -3], .7, i % 2 ? Z[0] : G, i % 2 ? 0 : 1); } } }[d.boynuz];
    this.boynuz = N(B); this.bas.put(this.boynuz); plate(this.bas, [6, 2.6, 5], [0, 8, 0], [.1, 0, 0]);
    // Kollar
    this.kol = [-1, 1].map(s => {
      const k = grp([s * 11.6, 5.2, .5]), on = grp([s * 1.6, -9.4, 0]); k.put(N(R([9, 9, 9], { n: 3, jit: .1, round: .6 })), N(R([5.4, 9, 5.4], { n: 2 }), [s * 1.2, -5.6, 0]), on);
      on.put(N(R([7.2, 12, 7.2], { n: 3, jit: .11, round: .4, taper: .22 }), [0, -4.6, 0])); const el = grp([0, -11, 0]); on.put(el); el.put(N(a => { rock(a, r, [8.6, 6, 7.6], { cols: S, n: 2, jit: .1, round: .3 }); for (let i = 0; i < 4; i++) rock(a, r, [2, 3.4, 4], { at: [-3 + i * 2, -3.6, 1.4], cols: S, n: 1, jit: .12, round: .1 }); rock(a, r, [2.6, 3.6, 3], { at: [-s * 4.8, -1.4, 1.8], cols: S, n: 1, jit: .12, round: .1 }); }));
      plate(k, [10, 5, 9.6], [s * .8, 3.6, 0], [0, 0, -s * .26]); plate(on, [8.2, 6.4, 3], [0, -3.6, 3.4], [0, 0, 0]); this.govde.put(k); return { k, on, el, s };
    });
    this.t = r() * 9; this.yuk = -46; this.sars = 0; this.sarsYon = [0, 0]; this.poz = { vur: [0, 0], isin: 0, kukre: 0, uyku: 1 }; this.hasar = 0; this.parla = 0; this.ofke = 0;
  }
  get gogus() { return M4.pt(this.govde.w, [0, .6, 6.4]); }
  get yuz() { return M4.pt(this.bas.w, [0, 3.4, 5]); }
  tick(dt) {
    this.t += dt * (1 + this.ofke * .7); const t = this.t, b = Math.sin(t * 1.15), P = this.poz, u = P.uyku; this.sars *= Math.exp(-dt * 3.6);
    const sw = Math.sin(t * 17) * this.sars, ez = Math.max(-P.vur[0], -P.vur[1], 0); this.kok.p[1] = this.yuk; this.kok.p[0] = this.sarsYon[0] * this.sars * 1.8 + Math.sin(t * .5) * .6; this.kok.r[0] = -this.sars * .16 + P.kukre * -.12 - (Math.max(P.vur[0], 0) + Math.max(P.vur[1], 0)) * .04 + ez * .3 + u * .16; this.kok.p[2] = -40 + ez * 13; this.kok.r[2] = this.sarsYon[0] * this.sars * -.07 + sw * .015;
    this.govde.s = [1 + b * .012, 1 + b * .018, 1 + b * .02]; this.govde.r[1] = Math.sin(t * .47) * .07 + (P.vur[0] - P.vur[1]) * -.24;
    this.bas.r[0] = Math.sin(t * .8) * .05 + u * .55 - P.kukre * .5 + P.isin * .22 - this.sars * .35; this.bas.r[1] = Math.sin(t * .37) * .16 * (1 - P.isin); this.bas.r[2] = sw * .05;
    const open = Math.max(P.kukre, P.isin, this.sars * .7); this.cene.r[0] = open * .62; this.agiz.glow = .15 + open * 1.5;
    this.kol.forEach((a, i) => { const v = P.vur[i], h = P.kukre; // v: 0 dur, 1 kalk, -1 indir
      const up = Math.max(v, 0), dn = Math.max(-v, 0); a.k.r[0] = -.28 - up * 2.5 - dn * 1.42 - h * .5 + b * .03 + u * .2; a.k.r[2] = a.s * (.24 + h * .55 + up * .12 + Math.sin(t * .9 + i) * .03) * (1 - dn * .9); a.on.r[0] = -.5 - up * .7 + dn * .28 - h * .7 + u * .3 + Math.sin(t + i * 2) * .04; });
    this.oz.r[1] = t * .8; this.oz.s = 1 + Math.sin(t * 3.2) * .08 + this.parla * .5; this.oz.glow = (.55 + .45 * Math.sin(t * 3.2) + this.parla * 2) * (1 - u * .8); this.parla *= Math.exp(-dt * 3); this.gozler.forEach(g => g.glow = (1 - u) * (1.1 + this.ofke * .8 + this.parla));
    const fl = this.isik || 0; this.isik = Math.max(0, fl - dt * 5); this.kok.each(n => { n.flash = fl * .3; if (!n.ozel) n.crack = this.hasar; }); if (this.d.boynuz === 'hale') this.boynuz.r[2] = t * .25;
  }
}

/** Arkadan görünen bilge: koyu pelerin, kukuleta, omuzluk, asa. */
class Bilge {
  constructor(m) {
    const r = seeded(5), a = [], K = hex(0x232838), Y = hex(0x343c54), A = hex(0xffc26a), Z = hex(0xb98a3c), n = 11, L = [[0, 1.28, .98], [.5, 1.02, .8], [1.2, .74, .56], [1.9, .66, .44], [2.3, .74, .42], [2.55, .34, .3]];
    const ring = ([y, w, d], j) => Array.from({ length: n }, (_, i) => { const t = i / n * 6.283; return [Math.cos(t) * w, y + (j ? 0 : (i % 2 ? .3 : -.02) + r() * .12), Math.sin(t) * d]; });
    const H = L.map(ring); for (let j = 0; j + 1 < H.length; j++) for (let i = 0; i < n; i++) { const P = H[j], Q = H[j + 1], k = (i + 1) % n, c = shade(i % 3 ? K : Y, .75 + r() * .5); face(a, P[k], P[i], Q[i], c); face(a, P[k], Q[i], Q[k], c); }
    this.n = new Node3(m.mesh(a)); this.n.wave = .09; const h = []; rock(h, r, [.82, .9, .86], { at: [0, 2.86, 0], cols: [Y, K], n: 2, jit: .07, round: .75 }); spike(h, r, [0, 2.95, .1], [0, 2.2, .72], .24, K); for (const s of [-1, 1]) { rock(h, r, [.72, .34, .8], { at: [s * .72, 2.36, 0], cols: [Z], n: 1, jit: .1, round: .2 }); spike(h, r, [s * .8, 2.4, 0], [s * 1.35, 2.85, .1], .17, Z); }
    const s = []; rock(s, r, [.11, 4.4, .11], { at: [0, 1.7, 0], cols: [hex(0x3a2c22)], n: 1, jit: .02, round: 0 }); for (const q of [-1, 1]) spike(s, r, [0, 3.5, 0], [q * .5, 4.6, 0], .1, Z); const g = []; spike(g, r, [0, 4.2, 0], [0, 5.2, 0], .26, A, 1.2, 6); spike(g, r, [0, 4.35, 0], [0, 3.8, 0], .26, A, 1.2, 6);
    this.asa = new Node3(m.mesh(s), [1.25, .2, .1]); this.tas = new Node3(m.mesh(g)); this.asa.put(this.tas); this.n.put(new Node3(m.mesh(h)), this.asa); this.t = 0; this.kaldir = 0;
  }
  get uc() { return M4.pt(this.asa.w, [0, 4.4, 0]); }
  tick(dt) { this.t += dt; this.kaldir *= Math.exp(-dt * 3); this.n.s = [1, 1 + Math.sin(this.t * 2) * .012, 1]; this.asa.p[1] = .2 + this.kaldir * .8; this.asa.r[0] = -this.kaldir * .45; this.tas.glow = .8 + this.kaldir * 2 + Math.sin(this.t * 4) * .15; }
}

/** Bilgenin durduğu yüzen kaya. */
function arena(m) {
  const r = seeded(3), a = [], S = [0x5f564e, 0x746859, 0x4a433e].map(hex), n = 14, top = [], mid = [], low = [];
  for (let i = 0; i < n; i++) { const t = i / n * 6.283, k = 6.4 + r() * 1.3; top.push([Math.cos(t) * k, (r() - .5) * .2, Math.sin(t) * k * .9]); mid.push([Math.cos(t) * k * (.8 + r() * .15), -2.4 - r(), Math.sin(t) * k * .72]); low.push([Math.cos(t) * k * .4, -6 - r() * 3, Math.sin(t) * k * .35]); }
  for (let i = 0; i < n; i++) { const j = (i + 1) % n, c = () => shade(S[r() * 3 | 0], .85 + r() * .3); face(a, [0, .05, 0], top[j], top[i], c()); face(a, top[i], top[j], mid[j], c()); face(a, top[i], mid[j], mid[i], c()); face(a, mid[i], mid[j], low[j], c()); face(a, mid[i], low[j], low[i], c()); face(a, low[i], low[j], [0, -12, 0], c()); }
  for (let i = 0; i < 9; i++) { const t = r() * 6.283; rock(a, r, [.8 + r(), .6 + r() * 1.5, .8 + r()], { at: [Math.cos(t) * 5.8, .4, Math.sin(t) * 5], cols: S, n: 1, jit: .2, round: .1 }); }
  const g = new Node3(null, [0, 0, 3]); g.put(new Node3(m.mesh(a))); const q = [], R = hex(0xffd27a); for (let i = 0; i < 40; i++) { const t = i / 40 * 6.283, u = (i + .7) / 40 * 6.283, P = (x, k) => [Math.cos(x) * k, .16, Math.sin(x) * k]; for (const [A, B] of [[3.5, 3.72], [4.6, 4.7]]) { face(q, P(t, A), P(u, B), P(t, B), R, 1); face(q, P(t, A), P(u, A), P(u, B), R, 1); } }
  g.cember = new Node3(m.mesh(q)); g.put(g.cember); return g;
}
function uzakAdalar(m) {
  const r = seeded(21), g = new Node3(), S = [0x7a7570, 0x928a80, 0x5f5b58].map(hex);
  for (let i = 0; i < 14; i++) { const a = [], w = 5 + r() * 11; rock(a, r, [w, w * .35, w * .8], { cols: S, n: 2, jit: .16, round: .4 }); spike(a, r, [0, 0, 0], [(r() - .5) * 3, -w * (.9 + r()), 0], w * .4, S[1], 0, 7); if (r() < .6) for (let k = 0; k < 3; k++) spike(a, r, [(r() - .5) * w * .5, 0, 0], [(r() - .5) * w * .6, w * (.4 + r() * .7), 0], w * .11, S[0]);
    const s = i % 2 ? 1 : -1, n = new Node3(m.mesh(a), [s * (24 + r() * 70), -2 + r() * 34, -45 - r() * 90], [0, r() * 6, 0]); n.faz = r() * 6; n.y0 = n.p[1]; g.put(n); }
  return g;
}
/** Düz halka (şok dalgası) ve ışık huzmesi. */
const halka = m => { const a = [], W = [1, 1, 1]; for (let i = 0; i < 48; i++) { const t = i / 48 * 6.283, u = (i + 1) / 48 * 6.283, P = (x, k) => [Math.cos(x) * k, Math.sin(x) * k, 0]; face(a, P(t, .8), P(u, 1), P(t, 1), W, 1); face(a, P(t, .8), P(u, .8), P(u, 1), W, 1); } return m.mesh(a); };
const huzme = m => { const a = [], W = [1, 1, 1]; for (let i = 0; i < 10; i++) { const t = i / 10 * 6.283, u = (i + 1) / 10 * 6.283, P = (x, y) => [Math.cos(x), y, Math.sin(x)]; face(a, P(u, 0), P(t, 0), P(t, 1), W, 1); face(a, P(u, 0), P(t, 1), P(u, 1), W, 1); } return m.mesh(a); };
/** Mühür kılıcı: ucu aşağıda, boyu 1. */
const kilic = m => { const a = [], r = seeded(8), B = hex(0xfff2cf), E = hex(0xffcf6a), W = .055, T = .018; const L = [[0, 0, 0], [-W, .12, 0], [-W, .72, 0], [W, .72, 0], [W, .12, 0]]; for (const s of [1, -1]) { const m1 = [0, .12, T * s], m2 = [0, .72, T * s], q = [[L[0], L[4], m1], [L[0], m1, L[1]], [L[1], m1, m2], [L[1], m2, L[2]], [m1, L[4], L[3]], [m1, L[3], m2]]; for (const [x, y, z] of q) s > 0 ? face(a, x, y, z, B, .42) : face(a, z, y, x, B, .42); }
  rock(a, r, [.34, .045, .06], { at: [0, .74, 0], cols: [E], n: 2, jit: .05, glow: .5 }); rock(a, r, [.035, .18, .035], { at: [0, .85, 0], cols: [hex(0x8a3b26)], n: 1, jit: .02 }); rock(a, r, [.08, .08, .08], { at: [0, .96, 0], cols: [E], n: 1, jit: .1, round: .8, glow: .8 }); return m.mesh(a); };
