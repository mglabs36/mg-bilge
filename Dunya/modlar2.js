// Göktaşı Yağmuru ve Yıkılan Köprü. Ortak araçlar oyun.js'ten `o` ile gelir.
'use strict';
const ZOR = [{ ad: 'ÇIRAK', renk: '#8dffb8' }, { ad: 'USTA', renk: '#ffd257' }, { ad: 'EFSANE', renk: '#ff7a5a' }, { ad: 'KÂBUS', renk: '#c98cff' }];
DURAKLAR.push(
  { ad: 'GÖKTAŞI YAĞMURU', unvan: 'Doğru sözü taşıyanı vur', git: 'VUR', renk: '#ff7a4a', tur: 'gok', env: { ...DEVLER[2].env, top: hex(0x0c0618), mid: hex(0x3a1236), hor: hex(0xe0562a), star: 1, storm: 0, moonR: .12, moonC: hex(0xffc8a0), glowC: hex(0xff6a2a) } },
  { ad: 'YIKILAN KÖPRÜ', unvan: 'Harfleri diz, düşmeden koş', git: 'KOŞ', renk: '#ffcf5a', tur: 'kopru', env: { ...DEVLER[0].env, top: hex(0x14203a), mid: hex(0x6a4a86), hor: hex(0xff8f5c), cloudC: hex(0xf09a78), cloudS: hex(0x3e2a58), star: .1, moonR: 0, aur: 0, ring: 1, moonC: hex(0xf6e4d0), glowC: hex(0xffcf5a) } });

/** Soru: ipucu, doğru söz ve n yanlış söz. z yükseldikçe tanımlar zorlaşır, yanlışlar aynı konudan seçilir. */
function soruSec(n, enCok = 9, z = 0) {
  const R = Math.random(), al = L => L[rnd(L.length) | 0], uy = w => w.length <= enCok && !w.includes(' '), Y = []; let q, dogru, X, yasak, tuzak;
  if (R < .55) { let a, L = z && Math.random() < .5 + z * .15 ? VERI.zorKisa : VERI.kisa; do a = al(L); while (!uy(a[1])); q = a[0]; dogru = a[1]; const ay = z && a[2] ? VERI.zorKisa.filter(x => x[2] === a[2]) : L; X = () => al(ay)[1]; yasak = [dogru]; }
  else { const k = R > .77, L = k ? VERI.zit : VERI.es, D = k ? VERI.es : VERI.zit; let a, t; do { a = al(L); t = rnd() < .5; dogru = t ? a[1] : a[0]; } while (!uy(dogru)); const s = t ? a[0] : a[1]; q = s.toLocaleUpperCase('tr') + (k ? ' sözünün zıttı' : ' ile aynı anlam'); X = () => al(D)[rnd(2) | 0]; yasak = a.slice(); const ters = D.find(p => p.includes(s)); if (z && ters) tuzak = ters.find(w => w !== s); for (const p of [...VERI.es, ...VERI.zit]) if (p.includes(s)) yasak.push(...p.filter(w => w !== tuzak)); for (const p of VERI.es) if (p.includes(dogru)) yasak.push(...p); if (yasak.includes(tuzak)) tuzak = null; }
  if (tuzak && uy(tuzak) && Math.random() < .7) Y.push(tuzak); let d = 0; while (Y.length < n) { if (++d > 90) X = () => al(VERI.kisa)[1]; const w = X(); if (uy(w) && !yasak.includes(w) && !Y.includes(w)) Y.push(w); } return { q, dogru, yanlis: Y };
}

function modlarKur2(o) {
  const { m, kok, sur, bekle, toz, dalga, sacil, sars, haykir, not, ucan, git, $, yaz, kayit, harfMesh, buyuk, rekor, rekorOku, sozEkle, Y } = o, K = V.add; let G = null, H = null;
  const { zor } = o, canCiz = (id, n, top = 3) => $(id).replaceChildren(...Array.from({ length: top }, (_, i) => { const b = document.createElement('i'); b.className = i < n ? 'on' : ''; return b; })), yeniden = (id, c) => { const e = $(id); e.className = ''; void e.offsetWidth; e.className = c; };
  const yazi = (w, S = 1) => { const L = [...buyuk(w)], A = L.map(h => (VERI.harf[h]?.[0] || .8) + .05), W = A.reduce((a, b) => a + b, 0), g = new Node3(); let x = -W / 2; L.forEach((h, i) => { g.put(new Node3(harfMesh(h), [(x + A[i] / 2) * S, 0, 0], [0, 0, 0], S)); x += A[i]; }); g.en = W * S; return g; };
  const KOR = []; const korMesh = i => KOR[i] ||= (() => { const a = [], r = seeded(140 + i), S = [0x3a2a30, 0x4c363a, 0x2a1e26].map(hex); rock(a, r, [2, 2, 2], { cols: S, n: 3, jit: .1, round: .7 }); for (let k = 0; k < 9; k++) { const u = V.norm([r() - .5, r() - .5, (r() - .75) * .8]); spike(a, r, V.mul(u, .7), V.mul(u, 1.35), .16, k % 2 ? hex(0xff6a2a) : S[0], k % 2 ? .9 : 0); } return m.mesh(a); })();
  const TASM = []; const tasMesh = i => TASM[i] ||= (() => { const a = [], r = seeded(170 + i), S = [0x8a7458, 0xa28a68, 0x6e5a46].map(hex); rock(a, r, [3, 1.3, 2.9], { cols: S, n: 2, jit: .06, round: .1 }); spike(a, r, [0, -.4, 0], [(r() - .5), -3.4 - r() * 1.6, 0], 1.1, S[2], 0, 6); return m.mesh(a); })();
  const isin = (a, b, c, k = .35) => { const h = new Node3(o.HUZME), f = V.sub(b, a); h.add = 1; h.tint = c; h.k = k; h.update = () => { const u = V.norm(f), r = V.norm(V.cross(u, [1, 0, .01])), q = V.cross(r, u), g = h.k; h.w = [q[0] * g, q[1] * g, q[2] * g, 0, f[0], f[1], f[2], 0, r[0] * g, r[1] * g, r[2] * g, 0, ...a, 1]; }; kok.put(h); sur(.35, x => { h.k = k * (1 - x); h.alpha = 1 - x; }).then(() => kok.drop(h)); };

  const vitrin = tur => {
    const g = new Node3(), v = { n: g, y: 0, tick: null, bitir() {} };
    if (tur === 'gok') { const L = [0, 1, 2, 3, 4].map(i => { const n = new Node3(korMesh(i % 3), [0, 0, 0], [rnd(6), rnd(6), 0], i ? 1.3 + (i % 3) * .5 : 6.4); n.crack = .75; n.ozel = 1; g.put(n); return n; }); kok.put(g); v.tick = (dt, t) => { L.forEach((n, i) => { n.r[0] += dt * (i ? .8 : .14); n.r[1] += dt * .2; if (!i) n.p = [2, 16 + v.y, -30]; else { const a = t * .5 + i * 1.57; n.p = [2 + Math.cos(a) * 12, 16 + v.y + Math.sin(a) * 4, -30 + Math.sin(a) * 11]; } }); toz(K(L[0].p, [rnd(-4, 4), 5, -2]), 1, { v: 2, s: 2.2, c: [1, .4, .12], o: .9, g: 6, dag: 2 }); }; return v; }
    if (tur === 'kopru') { const L = [...'KÖPRÜ'].map((h, i) => { const n = new Node3(tasMesh(i % 3), [0, 0, 0], [.35, -.2, 0], 1.4), k = new Node3(harfMesh(h), [0, .95, .4], [-.75, 0, 0], 2); k.glow = .7; n.put(k); g.put(n); return n; }); kok.put(g); v.tick = (dt, t) => L.forEach((n, i) => { n.p = [(i - 2) * 4.3 + .8, 13 + v.y + (i - 2) * 1.8 + Math.sin(t * 1.4 + i) * .6, -30 - Math.abs(i - 2)]; n.r[2] = Math.sin(t + i) * .05; }); return v; }
    return null;
  };

  // ==== Göktaşı Yağmuru ====
  const POZG = { eye: [0, 6, 18], at: [0, 16, -40], fov: 1.08, shift: .1 };
  async function gok() {
    G = { can: 3, puan: 0, seri: 0, tur: 0, L: [], soz: [], buyuk: null, kilit: 1, t: 0, sure: 9, vur: 0 }; o.bilge.n.p = [0, .05, -1]; o.SES.gerilim = 0; await git(POZG, 1); if (!G) return; $('gok').classList.add('gir'); yaz('gPuan', '0'); canCiz('gCan', 3); yaz('gSoru', ''); o.mod = 'gok'; o.SES.gerilim = 1; if (!kayit.gokVar) not('Doğru sözün üstüne dokun', 'uzun'); await bekle(kayit.gokVar ? .4 : 1.4); gokTur();
  }
  function gokTur() {
    if (!G || G.can <= 0) return; G.tur++; if (!G.buyuk && G.tur % [7, 6, 5, 4][zor()] === 0) buyukGel(); const z = zor(), n = [3, 4, 5, 5][z], S = soruSec(n - 1, 8, z), W = [S.dogru, ...S.yanlis].sort(() => Math.random() - .5), ust = .5, alt = -.22; yaz('gSoru', S.q); yeniden('gSoru', 'oSoru gir'); G.t = 0; G.sure = Math.max([6, 3.6, 2.9, 2.4][z], [11, 6.8, 5.6, 4.8][z] * o.G.sureK() - G.tur * .13); G.yer = 0; G.dogru = S.dogru; G.kilit = 0;
    W.forEach((w, i) => { const k = new Node3(), y = yazi(w), b = new Node3(korMesh(i % 3)); b.crack = .55; b.ozel = 1; b.s = [y.en * .64, .95 + y.en * .1, 1]; y.kids.forEach(h => { h.p[2] = 1.05; h.glow = .9; }); k.put(b, ...y.kids.splice(0)); k.kids.forEach(c => c.up = k); k.w0 = w; k.en = y.en; k.b = b; k.sx = (i % 2 ? 1 : -1) * .42 * (rnd() < .5 && n < 4 ? .9 : 1); k.sy = ust - (ust - alt) * i / (n - 1); k.faz = rnd(6); gokYer(k, 0); kok.put(k); G.L.push(k); }); o.SES.hava({ s: 1.4, v: .25, f: 3000, f2: 400, tip: 'bandpass', a: .4 });
  }
  function gokYer(k, x) {
    const c = o.kam, f = V.norm(V.sub(c.at, c.eye)), r = [1, 0, 0], u = V.cross(r, f), T = Math.tan(c.fov / 2), A = Math.min(.85, innerWidth / innerHeight), D = 90 - 66 * x, sx = k.sx * (.35 + .65 * Math.min(1, x * 3 + .1)), sy = k.sy + .5 * (1 - Math.min(1, x * 4)) ** 2; k.p = K(K(c.eye, V.mul(f, D)), K(V.mul(r, sx * D * T * A), V.mul(u, (sy - c.shift) * D * T))); k.s = D * T * A * 2 * (.33 + .13 * x * x) / (k.en * 1.28) * Math.min(1, x * 9 + .05); if (k.en < 3) k.s *= .8;
  }
  const patlat = (k, g = 1) => { const p = k.p.slice(); toz(p, 40 * g, { v: 22, s: 1.4, c: [1, .5, .15], yon: [0, 2, 10] }); dalga(p, 9 * g, .5, [1, .6, .25], false); sacil(p, 6, 14, 1.1); const L = k.kids.slice(1); kok.drop(k); L.forEach(h => { if (Math.random() < .7) { k.put(h); } }); };
  function gokBitir(k, dogru) {
    const D = G, L = D.L; D.L = []; D.kilit = 1; sozEkle(D.dogru); if (!D.soz.includes(D.dogru)) D.soz.push(D.dogru); const ilk = L.indexOf(k); if (ilk >= 0) L.splice(ilk, 1), patlat(k, 1.4); L.forEach((n, i) => bekle(.1 + i * .09).then(() => { if (n.up) { o.SES.carp(.5); patlat(n, .7); } }));
    if (!dogru) { if (!o.G.koru()) D.can--; D.seri = 0; canCiz('gCan', D.can); sars(1.3); o.ca = .03; o.itme = .8; o.SES.yikim(1.3); o.SES.olmaz(); yeniden('yara', 'gir'); not('Doğrusu: ' + buyuk(D.dogru), 'uzun'); o.ada.p[1] = -1; if (D.can <= 0) return gokBitti(); }
    bekle(dogru ? .75 : 1.3).then(() => { if (G === D && D.can > 0 && o.mod === 'gok') gokTur(); });
  }
  function gokDokun(e) {
    if (!G || G.kilit || o.mod !== 'gok') return; const A = Math.min(innerWidth, 460), L = G.L.map(k => { const [x, y] = m.project(k.p); return [Math.hypot((x - e.clientX) / 1.9, y - e.clientY), k]; }).sort((a, b) => a[0] - b[0]); if (!L[0] || L[0][0] > A * .15) return; const k = L[0][1], ok = k.w0 === G.dogru; o.bilge.kaldir = 1.4; o.SES.firla(); isin(o.bilge.uc, k.p, ok ? [1, .85, .4] : [1, .25, .15], .4);
    if (ok) { G.seri++; G.vur++; const v = Math.round((100 + G.seri * 15 + 80 * (1 - G.t / G.sure)) * (1 + zor() * .5) * o.G.kat()); G.puan += v; yaz('gPuan', G.puan); o.SES.kir(); o.SES.carp(1); sars(.5); ucan('+' + v, k.p, G.seri > 3 ? 'dev' : ''); Y.olay('gok'); if (G.seri % 5 === 0) haykir('SERİ ×' + G.seri, '', 'kisa altin'); if (G.buyuk) buyukVur(); }
    gokBitir(k, ok);
  }
  function buyukGel() { const n = new Node3(korMesh(1), [0, 30, -150], [0, 0, 0], 22); n.crack = .5; kok.put(n); G.buyuk = { n, can: [3, 5, 6, 7][zor()], t: 0, sure: [42, 34, 31, 28][zor()] }; haykir('DEV GÖKTAŞI', '', 'dev kisa'); o.SES.kukre(2); o.SES.gerilim = 2; sars(.6); not(`${G.buyuk.can} doğru sözle parçala`, 'uzun'); }
  function buyukVur() { const B = G.buyuk; B.can--; B.n.crack = 1 - B.can / 10; B.n.flash = 1; isin(o.bilge.uc, B.n.p, [1, .6, .3], 1); toz(B.n.p, 90, { v: 40, s: 3, c: [1, .5, .2] }); if (B.can > 0) { B.t = Math.max(0, B.t - .12); return; } const p = B.n.p.slice(); kok.drop(B.n); G.buyuk = null; o.beyaz = .8; sars(1.4); o.SES.yikim(3.4); o.SES.zafer(); for (let i = 0; i < 4; i++) dalga(p, 40 + i * 20, 1 + i * .25, [1, .7, .4], false); toz(p, 300, { v: 50, s: 3, c: [1, .55, .2], o: 1.8 }); sacil(p, 26, 34, 4); G.puan += 500; yaz('gPuan', G.puan); G.can = Math.min(3, G.can + 1); canCiz('gCan', G.can); haykir('PARÇALANDI', '+500 ve bir can', 'altin kisa'); o.SES.gerilim = 1; Y.olay('buyuk'); }
  async function gokBitti() {
    const D = G; o.mod = 'gecis'; o.SES.gerilim = 0; $('gok').classList.remove('gir'); o.hizHedef = .5; if (D.buyuk) { kok.drop(D.buyuk.n); toz(D.buyuk.n.p, 200, { v: 40, s: 3, c: [1, .5, .2] }); D.buyuk = null; } o.beyaz = .7; sars(1.4); o.SES.yikim(3); await bekle(.8); o.hizHedef = 1; o.sat = .4; kayit.gokVar = 1; const y = rekor('gokRekor', D.puan); haykir(y ? 'REKOR' : 'DÜŞTÜN', '', 'kalsin' + (y ? ' altin' : '')); o.sonGoster({ iyi: y, ozet: `${D.puan} puan, ${D.vur} göktaşı. Rekorun ${rekorOku('gokRekor')}`, soz: D.soz, tas: D.puan / 90, devam: 'YENİDEN VUR', tekrar: () => { gokSil(); gok(); } });
  }
  const gokSil = () => { if (!G) return; G.L.forEach(k => kok.drop(k)); if (G.buyuk) kok.drop(G.buyuk.n); G = null; $('gok').classList.remove('gir'); o.bilge.n.p = [0, .05, -3.4]; };
  function gokAdim(dt, t) {
    if (o.mod === 'gok' && !G.kilit) { G.t += dt; const x = G.t / G.sure; if (zor() > 1 && x > .3 && !G.yer && G.L.length > 2) { G.yer = 1; const [p, q] = G.L.slice().sort(() => Math.random() - .5), a = [p.sx, p.sy], b = [q.sx, q.sy]; o.SES.firla(); sur(.5, e => { p.sx = a[0] + (b[0] - a[0]) * e; p.sy = a[1] + (b[1] - a[1]) * e; q.sx = b[0] + (a[0] - b[0]) * e; q.sy = b[1] + (a[1] - b[1]) * e; }); } G.L.forEach((k, i) => { gokYer(k, x); k.r = [Math.sin(t * 1.3 + k.faz) * .08, Math.sin(t + k.faz) * .14, Math.sin(t * .9 + k.faz) * .05]; k.b.r[0] = Math.sin(t * .7 + k.faz) * .3; if (Math.random() < .6) toz(K(k.p, [rnd(-1, 1) * k.s * k.en * .5, k.s, -1.5]), 1, { v: 2, s: .5 + k.s * .55, c: [1, .42, .12], o: .7, g: 9 }); }); if (x >= 1) gokBitir(G.L.find(k => k.w0 === G.dogru), false); }
    const B = G.buyuk; if (B && o.mod === 'gok') { B.t += dt / B.sure; B.n.p = [Math.sin(t * .4) * 5, 34 - B.t * 14, -150 + B.t * 95]; B.n.r[0] += dt * .15; B.n.r[1] += dt * .1; B.n.flash = Math.max(0, B.n.flash - dt * 3); if (Math.random() < .5) toz(K(B.n.p, [rnd(-18, 18), 16, -8]), 1, { v: 4, s: 6, c: [1, .35, .1], o: 1, g: 8 }); if (B.t >= 1) { kok.drop(B.n); G.buyuk = null; sars(1.4); o.beyaz = 1; o.SES.yikim(3); G.can = 1; if (!G.kilit) gokBitir(G.L[0], false); else { G.can = 0; canCiz('gCan', 0); gokBitti(); } } }
  }
  $('gok').addEventListener('pointerdown', gokDokun);

  // ==== Yıkılan Köprü ====
  const yerT = n => [Math.sin(n * .38) * 2.4, Math.sin(n * .23) * .8, -n * 3.5];
  function tasKoy(n, h) { const k = new Node3(tasMesh(n & 1 ? 1 : 2), yerT(n), [0, Math.cos(n * .38) * -.2, 0]); k.no = n; k.v0 = 1; if (h) { const L = new Node3(harfMesh(h), [0, .74, .15], [-1.1, 0, 0], 2.1); L.glow = .7; k.put(L); } H.g.put(k); H.T.push(k); if (h) { const y = k.p[1]; k.p[1] = y - 16; sur(.26, x => k.p[1] = y - 16 * (1 - x), 'geri').then(() => toz([k.p[0], y, k.p[2]], 16, { v: 7, s: .9, c: [1, .8, .45] })); } return k; }
  async function kopru() {
    H = { g: new Node3(), T: [], i: 0, poz: 0, yik: -5, tut: 1.5, kel: 0, puan: 0, soz: [], ipucu: 3 + Y.guc('ipucu'), b: new Bilge(m), son: '' }; kok.put(H.g); H.g.put(H.b.n); Y.giydir(H.b); H.b.n.r[1] = 0; o.ada.on = false; for (let i = -5; i <= 0; i++) tasKoy(i); o.SES.gerilim = 0; const p = yerT(0); await git({ eye: K(p, KE), at: K(p, KA), fov: 1.05, shift: .3 }, 1); if (!H) return; $('kopru').classList.add('gir'); o.mod = 'kopru'; o.SES.gerilim = 1; if (!kayit.kopruVar) not('Sözün harflerine sırayla dokun', 'uzun'); H.yik = -5; kopruSoru();
  }
  const KE = [5.2, 10.5, 15.5], KA = [-1.2, -4, -12];
  function kopruSoru() {
    let S; do S = soruSec(1, 8, zor()); while (S.dogru.length < 3 || S.dogru === H.son); H.son = S.dogru; H.w = S.dogru; H.k = 0; H.q = S.q; H.kel++; yaz('kSoru', S.q); yeniden('kSoru', 'oSoru gir'); const A = [...'abcçdefgğhıijklmnoöprsştuüvyz'], n = [1, 4, 5, 6][zor()], L = [...H.w]; for (let i = 0; i < n && L.length < 12; i++) L.push(A[rnd(A.length) | 0]); while (L.length < 6) L.push(A[rnd(A.length) | 0]); L.sort(() => Math.random() - .5);
    $('kHarf').replaceChildren(...L.map((h, i) => { const b = document.createElement('button'); b.textContent = buyuk(h); b.dataset.h = h; b.style.animationDelay = i * .025 + 's'; b.onclick = () => kopruBas(h, b); return b; })); $('kHarf').style.setProperty('--sut', L.length > 10 ? 6 : L.length > 8 ? 5 : L.length > 6 ? 4 : 3); kopruYaz();
  }
  const kopruYaz = () => { $('kYer').replaceChildren(...[...H.w].map((h, i) => { const b = document.createElement('b'); b.textContent = i < H.k ? buyuk(h) : ''; b.className = i < H.k ? 'on' : i === H.k ? 'sira' : ''; return b; })); yaz('kAdim', H.i + ' adım'); yaz('kIpucuSay', H.ipucu); $('kIpucu').disabled = !H.ipucu; };
  function kopruBas(h, b) {
    if (!H || o.mod !== 'kopru' || H.kilit || b.disabled) return;
    if (h !== H.w[H.k]) { if (o.G.koru()) return; H.yik += [.6, 1.4, 1.8, 2.3][zor()]; H.yanlis = (H.yanlis || 0) + 1; H.seri = 0; o.SES.olmaz(); sars(.5); b.className = ''; void b.offsetWidth; b.className = 'yanlis'; return; }
    b.disabled = true; H.i++; H.k++; H.b.kaldir = .8; tasKoy(H.i, buyuk(h)); o.SES.harf(H.k); sars(.18); Y.olay('kopru'); kopruYaz(); if (zor() > 1 && H.k % 2 === 0) { const E = $('kHarf'); E.append(...[...E.children].sort(() => Math.random() - .5)); }
    if (H.k === H.w.length) { const D = H; H.kilit = 1; H.tut = .7; H.yik = Math.max(H.yik - 1, H.i - [8, 7, 6, 5][zor()]); sozEkle(H.w); if (!H.soz.includes(H.w)) H.soz.push(H.w); o.SES.kir(); H.seri = (H.seri || 0) + 1; const p = yerT(H.i); dalga(K(p, [0, 1, 0]), 12, .6, [1, .85, .4]); toz(K(p, [0, 1, 0]), 60, { v: 14, s: .8, c: [1, .8, .35] }); if (H.seri && H.seri % 4 === 0) haykir(['HIZLI', 'DURMA', 'EFSANE'][Math.min(2, H.seri / 4 - 1)], '', 'kisa altin'); bekle(.5).then(() => { if (H === D && o.mod === 'kopru') { D.kilit = 0; kopruSoru(); } }); }
  }
  async function kopruBitti() {
    const D = H; o.mod = 'gecis'; o.SES.gerilim = 0; $('kopru').classList.remove('gir', 'tehlike'); o.hizHedef = .5; o.SES.yikim(3); sars(1.3); const y0 = D.b.n.p[1]; not(D.k < D.w.length ? 'Söz: ' + buyuk(D.w) : '', 'uzun'); if (!D.soz.includes(D.w)) D.soz.push(D.w); o.kok.update(); D.T.forEach(k => { if (k.no <= D.i) { k.kids.slice().forEach(h => o.kopar(h, [rnd(-3, 3), rnd(0, 4), 0], 4)); o.kopar(k, [rnd(-2, 2), 0, rnd(-1, 2)], 4); } }); await sur(1.2, x => { D.b.n.p[1] = y0 - x * x * 26; D.b.n.r[0] = x * 1.6; }, 'l'); o.hizHedef = 1; o.sat = .4; $('kopru').classList.remove('tehlike'); kayit.kopruVar = 1; const y = rekor('kopruRekor', D.i); haykir(y ? 'REKOR' : 'DÜŞTÜN', '', 'kalsin' + (y ? ' altin' : '')); o.sonGoster({ iyi: y, ozet: `${D.i} adım, ${D.kel - 1} söz. Rekorun ${rekorOku('kopruRekor')} adım`, soz: D.soz, tas: D.i * .45 * (1 + zor() * .5), devam: 'YENİDEN KOŞ', tekrar: () => { kopruSil(); kopru(); } });
  }
  const kopruSil = () => { if (!H) return; kok.drop(H.g); H = null; o.ada.on = true; $('kopru').classList.remove('gir', 'tehlike'); };
  function kopruAdim(dt) {
    const h = H, b = h.b.n; h.b.tick(dt); if (o.mod !== 'kopru') return; const f = h.i - h.poz; h.poz = Math.min(h.i, h.poz + dt * Math.max(4.2, f * 5)); const a = Math.floor(h.poz), q = h.poz - a, A = yerT(a), B = yerT(a + 1); b.p = K(V.mix(A, B, q), [0, .62 + Math.sin(q * Math.PI) * 1.5, 0]); b.r[1] = Math.cos(h.poz * .38) * -.25; b.r[0] = -q * (1 - q) * .8;
    const e = Math.min(1, dt * 4), p = yerT(h.poz); o.kam.eye = V.mix(o.kam.eye, K(p, KE), e); o.kam.at = V.mix(o.kam.at, K(p, KA), e); o.uzak.p[2] = p[2] * .8; if (h.tut > 0) h.tut -= dt; else h.yik += dt / o.G.sureK() / o.G.kat() * ([.3, .6, .75, .9][zor()] + Math.min(.6, h.kel * .02));
    for (const k of h.T.slice()) if (k.no <= h.yik) { h.T.splice(h.T.indexOf(k), 1); o.kok.update(); toz(k.at, 24, { v: 7, s: 1.6, c: [.35, .26, .18], g: -4 }); k.kids.slice().forEach(L => o.kopar(L, [rnd(-3, 3), 2, 0], 3)); o.kopar(k, [rnd(-1, 1), 0, 0], 4); o.SES.hava({ s: .5, v: .35, f: 900, f2: 120 }); sars(.22); }
    const teh = h.i - h.yik < 2.2; $('kopru').classList.toggle('tehlike', teh); if (teh) sars(.2); o.SES.gerilim = teh ? 2 : 1; if (h.yik >= h.i) kopruBitti();
  }
  $('kIpucu').onclick = () => { if (!H || H.kilit || !H.ipucu || o.mod !== 'kopru') return; const b = [...$('kHarf').children].find(x => !x.disabled && x.dataset.h === H.w[H.k]); if (!b) return; H.ipucu--; kopruBas(H.w[H.k], b); };
  addEventListener('keydown', e => { if (o.mod !== 'kopru') return; const c = e.key.toLocaleLowerCase('tr'), b = [...$('kHarf').children].find(x => !x.disabled && x.dataset.h === c); if (b) b.onclick(); });
  const kehanetGok = () => { if (!G || G.kilit) return false; const k = G.L.find(k => k.w0 === G.dogru), [x, y] = m.project(k.p); bekle(.25).then(() => gokDokun({ clientX: x, clientY: y })); return true; }, kehanetKopru = () => { if (!H || H.kilit) return false; const D = H, w = H.w, n = w.length - H.k; for (let i = 0; i < n; i++) bekle(.1 + i * .16).then(() => { if (H !== D || H.w !== w || H.kilit) return; const b = [...$('kHarf').children].find(x => !x.disabled && x.dataset.h === H.w[H.k]); if (b) kopruBas(H.w[H.k], b); }); return true; };
  return { kehanetGok, kehanetKopru, vitrin, gok, kopru, temizle() { gokSil(); kopruSil(); o.uzak.p[2] = 0; }, adim(dt, t) { if (G) gokAdim(dt, t); if (H) kopruAdim(dt, t); }, get G() { return G; }, get H() { return H; } };
}
