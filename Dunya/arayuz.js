// Arayüz: koyu taş ve altından çerçeveler, başlıklar, haykırışlar ve geçişler.
// Yazı ve düğmeler sayfanın kendi netliğinde durur; kırılan parçalar ve perde üç boyutlu katmanda çizilir. 1 birim = 20 CSS pikseli.
'use strict';
function arayuzKur(o) {
  const { m, sur, bekle } = o, B = 20, kok = new Node3(), oge = [], enkaz = [], MES = {}; let T = 0;
  const yer = r => [(r.left + r.width / 2 - innerWidth / 2) / B, (innerHeight / 2 - r.top - r.height / 2) / B], sil = n => n.each(q => { if (q.ozgun && q.mesh) { m.g.deleteBuffer(q.mesh.b); m.g.deleteVertexArray(q.mesh.v); q.mesh = null; } });
  // Harfler: üstten alta koyulaşan yüz, parlak pah
  const TON = { ak: [0xfffaf0, 0xe9d2a6, 0x7a4a1c], logo: [0xfff2c0, 0xf09a1c, 0x6a2c06], altin: [0xfff0b8, 0xf2a62a, 0x7a3408], koyu: [0x2c1608, 0x3c2210, 0x1a0c04], kor: [0xffd0b8, 0xe8452a, 0x5a0e08] }, HARF = {};
  const harf = (h, ton = 'ak') => HARF[ton + h] ||= (() => { const [u, a, k] = TON[ton].map(hex), { a: A, w } = letterMesh(h, [1, 1, 1], [.45, .45, .45], 0); for (let i = 0; i < A.length; i += 10) { const y = clamp(A[i + 1] + .5), on = A[i + 6] > .9 ? 1 : A[i + 6] > .6 ? .75 : 0, c = V.mix(a, u, y ** .8), d = V.mix(k, c, on); for (let j = 0; j < 3; j++) A[i + 6 + j] = d[j]; A[i + 9] = on === 1 ? .16 : on ? .4 : 0; } const kon = letterMesh(h, hex(0x1a0e14), hex(0x120a10), 0, .055).a; for (let i = 0; i < kon.length; i += 10) kon[i + 2] = kon[i + 2] * .7 - .14; return { me: m.mesh(ton === 'logo' ? A : [...A, ...kon]), w }; })();
  /** Metni harf düğümlerine dizer; enCok birime sığdırır. */
  const dizi = (t, S, enCok, ton, ara = .05) => { const L = [...t], W = L.map(h => h === ' ' ? .34 : (VERI.harf[h]?.[0] || .5) + ara), top = W.reduce((a, b) => a + b, 0), s = Math.min(S, enCok / top), g = new Node3(); let x = -top / 2; L.forEach((h, i) => { if (h !== ' ' && VERI.harf[h]) { const n = new Node3(harf(h, ton).me, [(x + W[i] / 2) * s, 0, 0], [0, 0, 0], s); n.x0 = n.p[0]; n.s0 = s; n.no = i; n.ozel = 1; g.put(n); } x += W[i]; }); g.boy = s; g.en = top * s; return g; };
  // Çerçeveler: her öğe aynı koyu taş ve altından kesilir. SVG olduğu için her çözünürlükte keskindir.
  (() => {
    const cok = (i, c, w = 60) => { const k = Math.max(0, c - i * .586), a = i, b = w - i; return `${a + k},${a} ${b - k},${a} ${b},${a + k} ${b},${b - k} ${b - k},${b} ${a + k},${b} ${a},${b - k} ${a},${a + k}`; };
    const yap = (ad, c, kat) => { let d = '', g = ''; kat.forEach(([i, r, st], n) => { let f = r; if (Array.isArray(r)) { d += `<linearGradient id="g${n}" x2="0" y2="1">${r.map(([o, k, op = 1]) => `<stop offset="${o}" stop-color="${k}" stop-opacity="${op}"/>`).join('')}</linearGradient>`; f = `url(#g${n})`; } g += st ? `<polygon points="${cok(i, c)}" fill="none" stroke="${f}" stroke-width="${st}"/>` : `<polygon points="${cok(i, c)}" fill="${f}"/>`; }); document.documentElement.style.setProperty('--c-' + ad, `url("data:image/svg+xml,${encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" width="240" height="240" viewBox="0 0 60 60"><defs>${d}</defs>${g}</svg>`)}")`); };
    const altin = [[0, '#fff6cf'], [.22, '#f0b94e'], [.5, '#8f5312'], [.56, '#ffe39a'], [1, '#a8651a']], bronz = [[0, '#d8ab66'], [.5, '#6b4720'], [1, '#a67a3e']], par = o => [[0, '#fff', o], [.5, '#fff', 0]];
    yap('ana', 13, [[0, '#1c0b03'], [1.4, altin], [4.6, '#5b2706'], [5.6, [[0, '#ffe48f'], [.5, '#ffbe3c'], [.5, '#f7a51f'], [1, '#d96f0c']]], [6.4, par(.85), 1]]);
    yap('tas', 11, [[0, '#07040d'], [1, bronz], [2.6, '#0a0713'], [3.2, [[0, '#40375a'], [.5, '#2b2440'], [1, '#1f1930']]], [3.9, par(.28), .8]]);
    yap('cam', 11, [[0, '#07040d', 0], [.8, bronz], [2.1, '#0c0816'], [2.6, [[0, '#1d172b'], [1, '#110c1c']]], [3.2, par(.16), .7]]);
    yap('secili', 11, [[0, '#1c0b03'], [1, altin], [3.8, '#4a2206'], [4.4, [[0, '#a8691a'], [.5, '#74410f'], [1, '#532b0c']]], [5, par(.5), .8]]);
    yap('iyi', 11, [[0, '#04170c'], [1, [[0, '#d9ffe6'], [.5, '#2f8f58'], [1, '#8fe8b2']]], [3.4, '#07341c'], [4, [[0, '#35c776'], [1, '#117a43']]], [4.7, par(.5), .8]]);
    yap('kotu', 11, [[0, '#1c0403'], [1, [[0, '#ffd2c8'], [.5, '#9a3222'], [1, '#e88a78']]], [3.4, '#3c0905'], [4, [[0, '#dd5038'], [1, '#8e1f12']]], [4.7, par(.45), .8]]);
    yap('pencere', 20, [[0, '#07040d'], [1.2, altin], [3.6, '#0a0713'], [4.4, [[0, '#2a2240'], [.34, '#181226'], [1, '#120d1d']]], [5.2, par(.3), .8]]);
  })();
  const olcer = document.createElement('canvas').getContext('2d'), sig = (t, enCok, boy) => { olcer.font = '100px Tas'; return Math.min(boy, enCok / (olcer.measureText(t).width / 100 + .06)); };
  /** Yazının yerinde üç boyutlu harfler doğurur ve öne savurur. */
  const patlat = (el, t, ton) => { const r = el.getBoundingClientRect(); if (!r.width) return; const [x, y] = yer(r), g = dizi(t, Math.min(r.height / B, 4), r.width / B * .8, ton); g.p = [x, y, .6]; kok.put(g); kok.update(); g.kids.slice().forEach(n => savur(n, [n.p[0] * 1.6, rnd(2, 12), rnd(14, 34)])); kok.drop(g); for (let i = 0; i < 16; i++) { const n = new Node3(parcaM(i % 4), [x + rnd(-r.width / 45, r.width / 45), y + rnd(-1.4, 1.4), 0], [rnd(6), rnd(6), 0], rnd(.6, 1.5)); kok.put(n); enkaz.push({ n, v: [(n.p[0] - x) * 2 + rnd(-4, 4), rnd(-2, 14), rnd(8, 30)], a: [rnd(-7, 7), rnd(-7, 7), 0], t: 1.1 }); } };

  /** Ana düğme: basınca parmağın olduğu yere doğru eğilir, kırılınca parçalanır. */
  function dugme(el) {
    el.classList.add('ana'); el.addEventListener('pointerdown', e => { const r = el.getBoundingClientRect(); el.style.setProperty('--ex', ((e.clientX - r.left) / r.width - .5) * 14 + 'deg'); el.style.setProperty('--ey', ((e.clientY - r.top) / r.height - .5) * -16 + 'deg'); });
    return { el, kir: () => patlat(el, el.textContent.trim(), 'altin') };
  }
  const renk = () => { const c = getComputedStyle(document.documentElement).getPropertyValue('--isik').trim(); return hex(parseInt((c || '#ffb03a').slice(1), 16)); };
  const parcaM = i => MES['p' + i] ||= (() => { const a = []; rock(a, seeded(500 + i), [1.3, .9, .8], { cols: [0x3a3448, 0x5a5068, 0xb08a4a].map(hex), n: 1, jit: .3, round: .1 }); return m.mesh(a); })();
  const savur = (n, v) => { const w = n.w, s = Math.hypot(w[0], w[1], w[2]); n.up && n.up.drop(n); n.p = [w[12], w[13], w[14]]; n.s = s; kok.put(n); enkaz.push({ n, v, a: [rnd(-6, 6), rnd(-6, 6), rnd(-4, 4)], t: 1.2 }); };

  /** Altın başlık: yerine sığacak boyu bulur, değişince geldiği yönden döner. */
  function baslik(el, sec = {}) {
    const q = { el, ann: '', yon: 0 }; el.classList.add('altinYazi');
    q.tick = () => { const a = el.textContent + innerWidth; if (a === q.ann) return; q.ann = a; el.style.fontSize = sig(el.textContent, innerWidth - (sec.pay || 48), sec.boy || 46) + 'px'; el.style.setProperty('--yon', q.yon || 0); el.classList.remove('gel'); el.offsetWidth; el.classList.add('gel'); };
    oge.push(q); return q;
  }
  /** Bir öğenin yerine hazır çizilmiş simge koyar. Ad işlev ise değiştikçe yenilenir. */
  function simge(el, ad) { el.classList.add('sim'); const q = { ann: null, tick() { const a = typeof ad === 'function' ? ad() || '' : ad; if (a === q.ann) return; q.ann = a; el.style.backgroundImage = a ? `url(resim/${a}.webp)` : 'none'; } }; q.tick(); if (typeof ad === 'function') oge.push(q); return q; }

  // ---- Haykırış: ekrana çarpan altın harfler
  const hayEl = document.createElement('div'); hayEl.id = 'hay'; hayEl.setAttribute('aria-hidden', 'true'); document.body.append(hayEl); let hay = null;
  const harfKur = (t, boy, ton) => { hayEl.className = 'altinYazi ' + ton; hayEl.style.fontSize = sig(t, innerWidth - 40, boy) + 'px'; hayEl.replaceChildren(...[...t].map((h, i) => { const b = document.createElement('b'); b.textContent = h === ' ' ? '\u00a0' : h; b.style.animationDelay = i * .04 + 's'; return b; })); };
  const haySil = (kir = true) => { if (!hay) return; const H = hay; hay = null; if (kir) patlat(hayEl, H.t0, H.ton); hayEl.replaceChildren(); hayEl.className = ''; };
  function haykir(t, tur = '') { haySil(false); const kal = tur.includes('kalsin'), ton = tur.includes('guc') ? 'kor' : tur.includes('altin') ? 'altin' : 'ak'; harfKur(t, tur.includes('dev') ? 96 : tur.includes('guc') ? 52 : kal ? 76 : 80, ton); hayEl.classList.add('gir', kal ? 'ust' : 'orta'); hay = { t0: t, t: 0, ton, kisa: tur.includes('kisa') }; }
  const hayAdim = dt => { if (!hay) return; hay.t += dt; if (hay.kisa && hay.t > 1.05) haySil(); };

  // ---- Perde: üçgen taşlar dönerek kapanır, açılır
  let perde = null; async function kapat(c = [.1, .08, .14]) {
    if (perde) kok.drop(perde); const W = innerWidth / B, H = innerHeight / B, nx = Math.max(4, Math.round(W / 4.6)), ny = Math.round(H / 4.6), g = perde = kok.put(new Node3(null, [0, 0, 11])).kids.at(-1), r = seeded(77), P = [], z = .84, w = W * z + 1.4, h = H * z + 1.4; for (let i = 0; i <= nx; i++) for (let j = 0; j <= ny; j++) P[i * (ny + 1) + j] = [(i / nx - .5) * w + (i && i < nx ? (r() - .5) * 1.5 : 0), (j / ny - .5) * h + (j && j < ny ? (r() - .5) * 1.5 : 0), 0];
    for (let i = 0; i < nx; i++) for (let j = 0; j < ny; j++) { const q = (a, b) => P[a * (ny + 1) + b], Q = [q(i, j), q(i + 1, j), q(i + 1, j + 1), q(i, j + 1)], M = V.mul(Q.reduce(V.add), .25), a = [], L = Q.map(p => V.sub(p, M)), k = () => V.mul(V.mix(c, hex(0x2c2638), .5), .8 + r() * .7), t = [0, 0, .5 + r() * .5]; for (let e = 0; e < 4; e++) face(a, L[e], L[(e + 1) % 4], t, k()); for (let e = 0; e < 4; e++) face(a, L[(e + 1) % 4], L[e], [0, 0, -.4], V.mul(c, 1.6), .5); const n = new Node3(m.mesh(a), M); n.ozgun = 1; n.d = Math.hypot(M[0], M[1] * .7) / Math.hypot(w / 2, h * .35); n.e = r() * 2 - 1; g.put(n); }
    o.SES.hava({ s: .7, v: .35, f: 300, f2: 2400, tip: 'bandpass', a: .3 }); const D = x => g.kids.forEach(n => { const e = clamp(x * 1.9 - (1 - n.d) * .9); n.on = e > 0; n.s = Math.max(.01, e); n.r = [(1 - e) * 2.6 * n.e, (1 - e) * 3.1, 0]; n.p[2] = (1 - e) * 7; }); D(0); await sur(.62, D, 'l'); o.SES.carp(.8);
  }
  async function ac(yon = 1) { const g = perde; if (!g) return; o.SES.hava({ s: .6, v: .3, f: 2600, f2: 300, tip: 'bandpass' }); await sur(.6, x => g.kids.forEach(n => { const e = 1 - clamp(x * 1.9 - n.d * .9); n.on = e > 0; n.s = Math.max(.01, e); n.r = [(1 - e) * 2.4 * n.e, (1 - e) * -3.1, 0]; n.p[2] = (1 - e) * 12; }), 'l'); g.kids.forEach(sil); kok.drop(g); if (perde === g) perde = null; }
  /** Perde kapalıyken oyunun adı görünür. */
  async function kart(t, ton = 'altin') { haySil(false); harfKur(t, 64, ton); hayEl.classList.add('gir', 'kart'); await sur(.5, () => {}, 'l'); return () => { hayEl.classList.add('cik'); sur(.35, () => {}, 'l').then(() => { if (!hay) { hayEl.replaceChildren(); hayEl.className = ''; } }); }; }

  // ---- Simge taşları
  const mesh = (ad, f) => MES[ad] ||= (() => { const a = []; f(a, seeded(ad.length * 13 + 5)); return m.mesh(a); })(), G = hex(0xffd257), GRI = [0x8a8298, 0xa39ab4, 0x6e667c].map(hex);
  const SIMGE = {
    tas: () => mesh('tas', (a, r) => { spike(a, r, [0, 0, 0], [0, .95, 0], .56, G, .35, 6); spike(a, r, [0, 0, 0], [0, -.95, 0], .56, G, .35, 6); }),
    zor0: () => mesh('zor0', (a, r) => { spike(a, r, [0, -.7, 0], [0, .8, 0], .5, hex(0x7dffb0), .5, 5); }),
    zor1: () => mesh('zor1x', (a, r) => { for (const s of [-1, 1]) spike(a, r, [s * .1, -.8, 0], [s * .5, .8, 0], .4, hex(0xffcf4a), .5, 5); }),
    zor2: () => mesh('zor2xx', (a, r) => { spike(a, r, [0, -.8, 0], [0, 1.05, 0], .42, hex(0xff5a3a), .5, 5); for (const s of [-1, 1]) spike(a, r, [s * .2, -.8, 0], [s * .9, .45, 0], .36, hex(0xff5a3a), .5, 5); }),
    zor3: () => mesh('zor3xxx', (a, r) => { const c = hex(0xb06aff); rock(a, r, [.9, .8, .8], { cols: [c], n: 2, jit: .12, round: .4, glow: .2 }); for (let i = 0; i < 9; i++) { const t = i / 9 * 6.283; spike(a, r, [Math.cos(t) * .3, Math.sin(t) * .3, 0], [Math.cos(t) * (i % 2 ? .95 : 1.25), Math.sin(t) * (i % 2 ? .95 : 1.25), 0], .2, c, .7, 4); } }),
    oyunlar: () => mesh('oyunlar', (a, r) => { for (const x of [-1, 1]) for (const y of [-1, 1]) rock(a, r, [.86, .86, .7], { at: [x * .5, y * .5, 0], cols: x * y > 0 ? [G, shade(G, .8)] : GRI, n: 1, jit: .08, round: .1, glow: x * y > 0 ? .2 : 0 }); }),
    kusam: () => mesh('kusam', (a, r) => { rock(a, r, [1.5, 1.7, .9], { at: [0, -.3, 0], cols: [hex(0x8c2f3a), hex(0xa83c46), hex(0x6e2230)], n: 2, jit: .06, round: .2, taper: .45 }); rock(a, r, [.8, .8, .8], { at: [0, .78, 0], cols: [hex(0xa83c46), hex(0x8c2f3a)], n: 2, jit: .06, round: .8 }); rock(a, r, [.46, .46, .3], { at: [0, .7, .34], cols: [hex(0x120a10)], n: 1, jit: .04, round: .4 }); for (const s of [-1, 1]) spike(a, r, [s * .4, .3, 0], [s * 1.05, .62, 0], .22, G, .15); }),
    gorev: () => mesh('gorevx', (a, r) => { rock(a, r, [1.5, 1.9, .4], { cols: [0xd8c096, 0xc4a878, 0xe6d2aa].map(hex), n: 2, jit: .04, round: .05 }); for (let i = 0; i < 3; i++) { rock(a, r, [.75, .15, .16], { at: [.2, .5 - i * .5, .24], cols: [hex(0x5a3a1c)], n: 1, jit: .05, round: 0 }); rock(a, r, [.22, .22, .2], { at: [-.45, .5 - i * .5, .24], cols: [G], n: 1, jit: .05, round: .2, glow: .5 }); } }),
    b_kehanet: () => mesh('b_keh', (a, r) => { const c = hex(0xffd257); for (let i = 0; i < 8; i++) { const t = i / 8 * 6.283; spike(a, r, [Math.cos(t) * .5, Math.sin(t) * .5, 0], [Math.cos(t) * 1.15, Math.sin(t) * 1.15, 0], .15, c, .5, 4); } rock(a, r, [.95, .95, .7], { cols: [hex(0xfff2c0), c], n: 2, jit: .04, round: 1, glow: .55 }); }),
    b_zaman: () => mesh('b_zam', (a, r) => { const c = hex(0x6fd0ff); spike(a, r, [0, .95, 0], [0, -.12, 0], .72, c, .4, 6); spike(a, r, [0, -.95, 0], [0, .12, 0], .72, c, .4, 6); for (const y of [-1, 1]) rock(a, r, [1.5, .22, .9], { at: [0, y, 0], cols: [G], n: 1, jit: .03 }); }),
    b_kalkan: () => mesh('b_kal', (a, r) => { const c = hex(0x8fa4ff), P = [[-.85, .8], [.85, .8], [.85, -.05], [0, -1.1], [-.85, -.05]], z = [0, .1, .42]; for (let i = 0; i < 5; i++) { const p = P[i], q = P[(i + 1) % 5]; face(a, [...q, .1], [...p, .1], z, shade(c, .7 + r() * .6), .25); face(a, [...p, .1], [...q, .1], [0, .1, -.3], G, 0); } spike(a, r, [0, .1, .3], [0, .1, .8], .24, G, .5, 5); }),
    b_sifa: () => mesh('b_sif', (a, r) => { const c = hex(0x6cf0a0); rock(a, r, [.62, 1.9, .6], { cols: [c, shade(c, .8)], n: 1, jit: .05, round: .1, glow: .4 }); rock(a, r, [1.9, .62, .62], { cols: [c, shade(c, .8)], n: 1, jit: .05, round: .1, glow: .4 }); }),
    b_ofke: () => mesh('b_ofk', (a, r) => { for (const [x, h, w] of [[0, 1.2, .5], [-.45, .7, .36], [.48, .85, .38]]) spike(a, r, [x * .4, -.95, 0], [x, h, 0], w, hex(0xff5a2a), .55, 5); spike(a, r, [0, -.9, .3], [.05, .35, .35], .26, hex(0xffd257), 1, 5); }),
    b_talih: () => mesh('b_tal', (a, r) => { for (let i = 0; i < 4; i++) { const t = i / 4 * 6.283 + .785; rock(a, r, [.85, .85, .4], { at: [Math.cos(t) * .55, Math.sin(t) * .55, 0], cols: [hex(0xd88cff), hex(0xb060e8)], n: 1, jit: .08, round: .6, glow: .4 }); } rock(a, r, [.4, .4, .5], { cols: [G], n: 1, jit: .05, round: .4, glow: .7 }); }),
    canta: () => mesh('canta', (a, r) => { const S = [0x9a5a2a, 0xb46c34, 0x7a4420].map(hex); rock(a, r, [1.9, 1.25, 1.2], { at: [0, -.25, 0], cols: S, n: 2, jit: .04, round: .08 }); rock(a, r, [1.95, .7, 1.25], { at: [0, .5, 0], cols: S, n: 2, jit: .04, round: .4 }); for (const x of [-.6, .6]) rock(a, r, [.2, 1.95, 1.35], { at: [x, .05, 0], cols: [G], n: 1, jit: .02 }); rock(a, r, [.36, .42, .3], { at: [0, .12, .68], cols: [G], n: 1, jit: .05, glow: .6 }); }),
    beceri: () => mesh('becerix', (a, r) => { for (let i = 0; i < 3; i++) { const t = i / 3 * 6.283 + 1.57; spike(a, r, [0, 0, 0], [Math.cos(t) * 1.15, Math.sin(t) * 1.15, 0], .34, [hex(0x6fd0ff), hex(0xff6a3a), hex(0x6cf0a0)][i], .5, 5); } rock(a, r, [.6, .6, .6], { cols: [G], n: 1, jit: .05, round: .6, glow: .6 }); }),
    basari: () => mesh('basarim', (a, r) => { rock(a, r, [1.3, 1, 1], { at: [0, .35, 0], cols: [G, shade(G, .8)], n: 2, jit: .04, round: .45, glow: .15 }); rock(a, r, [.24, .7, .24], { at: [0, -.35, 0], cols: [G], n: 1, jit: .04 }); rock(a, r, [.95, .3, .7], { at: [0, -.82, 0], cols: [shade(G, .7)], n: 1, jit: .04 }); for (const s of [-1, 1]) { spike(a, r, [s * .55, .6, 0], [s * 1.12, .5, 0], .13, G); spike(a, r, [s * 1.05, .62, 0], [s * .5, -.05, 0], .13, G); } }),
  };
  return {
    kok, dugme, baslik, simge, SIMGE, haykir, haySil, kapat, ac, kart, dizi, harf, renk, yer,
    adim(dt) { T += dt; for (const q of oge) q.tick(dt); hayAdim(dt); for (let i = enkaz.length - 1; i >= 0; i--) { const e = enkaz[i]; e.v[1] -= 34 * dt; e.n.p = V.add(e.n.p, V.mul(e.v, dt)); e.n.r = V.add(e.n.r, V.mul(e.a, dt)); e.t -= dt; if (e.t <= 0 || e.n.p[2] > 52) { kok.drop(e.n); enkaz.splice(i, 1); } } },
    /** Sonuç yıldızları birer birer çarpar. */
    yildizlar(L, n) { L.forEach((el, i) => { if (i < n) bekle(.35 + i * .28).then(() => { if (!el.isConnected) return; el.classList.add('vur'); o.SES.carp(1); o.SES.harf(i * 3 + 2); o.sars(.5); }); }); }, yildizSil() {},
  };
}
