// Bütün sesler hesaplanır: davul, gümleme, kükreme, çınlama ve savaş müziği.
'use strict';
const SES = {
  acik: true, x: null,
  basla() {
    if (this.x) { this.x.resume(); return; } const C = window.AudioContext || window.webkitAudioContext; if (!C) return; const x = this.x = new C(); this.ana = x.createGain(); this.ana.gain.value = this.acik ? .8 : 0; const k = x.createDynamicsCompressor(); k.threshold.value = -16; k.ratio.value = 6; this.ana.connect(k).connect(x.destination);
    const n = this.gur = x.createBuffer(1, x.sampleRate * 2, x.sampleRate), d = n.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
    const len = x.sampleRate * 2.6 | 0, ir = x.createBuffer(2, len, x.sampleRate); for (let c = 0; c < 2; c++) { const a = ir.getChannelData(c); for (let i = 0; i < len; i++) a[i] = (Math.random() * 2 - 1) * (1 - i / len) ** 3; } this.yanki = x.createConvolver(); this.yanki.buffer = ir; const g = x.createGain(); g.gain.value = .32; this.yanki.connect(g).connect(this.ana);
    this.muzik = x.createGain(); this.muzik.gain.value = .5; this.muzik.connect(this.ana); this.adim = 0; this.sonraki = x.currentTime + .1; this.gerilim = 0; setInterval(() => this.cal(), 60);
  },
  sustur() { this.acik = !this.acik; if (this.ana) this.ana.gain.setTargetAtTime(this.acik ? .8 : 0, this.x.currentTime, .05); return this.acik; },
  zarf(g, t, a, s, v) { g.gain.setValueAtTime(.0001, t); g.gain.linearRampToValueAtTime(v, t + a); g.gain.exponentialRampToValueAtTime(.0001, t + a + s); },
  ton(f, { t = 0, s = .3, v = .2, tip = 'sine', f2, yer = this.ana, yan = true, a = .004 } = {}) { const x = this.x; if (!x) return; const T = x.currentTime + t, o = x.createOscillator(), g = x.createGain(); o.type = tip; o.frequency.setValueAtTime(f, T); if (f2) o.frequency.exponentialRampToValueAtTime(f2, T + s); this.zarf(g, T, a, s, v); o.connect(g); g.connect(yer); if (yan) g.connect(this.yanki); o.start(T); o.stop(T + a + s + .05); },
  hava({ t = 0, s = .4, v = .3, f = 900, f2 = f, q = .8, tip = 'lowpass', yer = this.ana, yan = true, a = .004 } = {}) { const x = this.x; if (!x) return; const T = x.currentTime + t, b = x.createBufferSource(), k = x.createBiquadFilter(), g = x.createGain(); b.buffer = this.gur; b.loop = true; k.type = tip; k.Q.value = q; k.frequency.setValueAtTime(f, T); k.frequency.exponentialRampToValueAtTime(f2, T + a + s); this.zarf(g, T, a, s, v); b.connect(k).connect(g); g.connect(yer); if (yan) g.connect(this.yanki); b.start(T, Math.random()); b.stop(T + a + s + .05); },
  harf(i) { const n = [0, 3, 5, 7, 10, 12, 15, 17][i] ?? 19; this.ton(293.7 * 2 ** (n / 12), { s: .22, v: .16, tip: 'triangle' }); },
  olmaz() { this.ton(150, { f2: 90, s: .22, v: .22, tip: 'sawtooth', yan: false }); },
  firla() { this.hava({ s: .35, v: .2, f: 500, f2: 3200, tip: 'bandpass', q: 1.4 }); },
  carp(g = 1) { this.ton(120, { f2: 32, s: .5 + g * .2, v: .55 * Math.min(1.4, g) }); this.hava({ s: .3 + g * .25, v: .4 * Math.min(1.3, g), f: 2600, f2: 180 }); },
  yikim(s = 2) { this.ton(70, { f2: 24, s, v: .8 }); this.hava({ s, v: .6, f: 1400, f2: 70 }); for (let i = 0; i < 8; i++) this.hava({ t: i * s / 9 + Math.random() * .1, s: .25, v: .28, f: 900 + Math.random() * 900, f2: 160 }); },
  kukre(s = 1.8) { for (const [f, v] of [[62, .3], [93, .2], [41, .34]]) this.ton(f * 1.3, { f2: f * .62, s, v, tip: 'sawtooth', a: .18 }); this.hava({ s, v: .5, f: 700, f2: 240, tip: 'bandpass', q: 1.1, a: .2 }); },
  yuklen(s = 1.4) { this.ton(110, { f2: 880, s, v: .16, tip: 'sawtooth', a: s * .8 }); this.hava({ s, v: .25, f: 300, f2: 6000, tip: 'bandpass', a: s * .8 }); },
  kir() { [0, 7, 12, 19].forEach((n, i) => this.ton(392 * 2 ** (n / 12), { t: i * .05, s: .6, v: .2, tip: 'triangle' })); this.hava({ s: .5, v: .3, f: 5000, f2: 1200, tip: 'highpass' }); },
  zafer() { [[0, 0], [.18, 7], [.36, 12], [.6, 15], [.6, 7], [.6, 0], [1.2, 14], [1.4, 12], [1.4, 19]].forEach(([t, n]) => this.ton(220 * 2 ** (n / 12), { t, s: 1.5, v: .2, tip: 'sawtooth', a: .03 })); },
  /** Adım adım çalan savaş davulu; gerilim arttıkça dolar. */
  cal() {
    const x = this.x; if (!x || x.state !== 'running') return; const M = this.muzik, vur = .172;
    while (this.sonraki < x.currentTime + .15) {
      const t = this.sonraki - x.currentTime, i = this.adim % 16, bar = this.adim / 16 | 0, g = this.gerilim, kok = [36.7, 36.7, 43.65, 32.7][(bar >> 1) % 4] * 2;
      if (i % 16 === 0) { for (const k of [1, 1.5, 2]) this.ton(kok * k, { t, s: vur * 17, v: .07, tip: 'sawtooth', a: .5, yer: M }); }
      if (g > 0) {
        if ([0, 6, 10].includes(i)) this.ton(96, { t, f2: 38, s: .3, v: .5, yer: M }); if (i === 4 || i === 12) { this.hava({ t, s: .16, v: .22, f: 2400, f2: 700, yer: M }); this.ton(170, { t, f2: 90, s: .16, v: .22, yer: M }); }
        if (g > 1 && i % 2 === 1) this.hava({ t, s: .05, v: .08, f: 7000, tip: 'highpass', yer: M, yan: false }); if (g > 1 && [3, 7, 11, 14, 15].includes(i)) this.ton(120, { t, f2: 60, s: .16, v: .26, yer: M });
        const a = [0, 7, 12, 10, 7, 15, 12, 7][(i >> 1)]; if (i % 2 === 0) this.ton(kok * 4 * 2 ** (a / 12), { t, s: .17, v: .05 + g * .012, tip: 'square', yer: M });
      } else if (i % 8 === 0) this.ton(kok * 4 * 2 ** ([0, 7, 3, 10, 12, 7, 15, 10][(this.adim >> 3) % 8] / 12), { t, s: 1.6, v: .09, tip: 'triangle', yer: M });
      this.sonraki += vur; this.adim++;
    }
  },
};
