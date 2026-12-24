// Küçük WebGL2 motoru: düz yüzeyli taşlar, gölge, sis, çatlak ışığı, parıltı ve parçacıklar. Dış kütüphane yok.
'use strict';
const V = {
  add: (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]], sub: (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]],
  mul: (a, s) => [a[0] * s, a[1] * s, a[2] * s], dot: (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2],
  cross: (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]],
  len: a => Math.hypot(a[0], a[1], a[2]), norm: a => { const l = Math.hypot(a[0], a[1], a[2]) || 1; return [a[0] / l, a[1] / l, a[2] / l]; },
  mix: (a, b, t) => a.map((x, i) => x + (b[i] - x) * t),
};
const hex = h => [(h >> 16 & 255) / 255, (h >> 8 & 255) / 255, (h & 255) / 255].map(c => c ** 1.9);
const clamp = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x));
const rnd = (a = 1, b) => b === undefined ? Math.random() * a : a + Math.random() * (b - a);
const M4 = {
  id: () => [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1],
  mul(a, b) {
    const o = new Array(16);
    for (let c = 0; c < 4; c++) for (let r = 0; r < 4; r++) o[c * 4 + r] = a[r] * b[c * 4] + a[4 + r] * b[c * 4 + 1] + a[8 + r] * b[c * 4 + 2] + a[12 + r] * b[c * 4 + 3];
    return o;
  },
  trs(p, r, s) { // Euler: y, x, z
    const cx = Math.cos(r[0]), sx = Math.sin(r[0]), cy = Math.cos(r[1]), sy = Math.sin(r[1]), cz = Math.cos(r[2]), sz = Math.sin(r[2]);
    const [a, b, c] = Array.isArray(s) ? s : [s, s, s];
    return [(cy * cz + sy * sx * sz) * a, cx * sz * a, (-sy * cz + cy * sx * sz) * a, 0,
      (-cy * sz + sy * sx * cz) * b, cx * cz * b, (sy * sz + cy * sx * cz) * b, 0, sy * cx * c, -sx * c, cy * cx * c, 0, p[0], p[1], p[2], 1];
  },
  pt: (m, p) => [m[0] * p[0] + m[4] * p[1] + m[8] * p[2] + m[12], m[1] * p[0] + m[5] * p[1] + m[9] * p[2] + m[13], m[2] * p[0] + m[6] * p[1] + m[10] * p[2] + m[14]],
  look(e, t, roll = 0) {
    const z = V.norm(V.sub(e, t)), up = [Math.sin(roll), Math.cos(roll), 0], x = V.norm(V.cross(up, z)), y = V.cross(z, x);
    return [x[0], y[0], z[0], 0, x[1], y[1], z[1], 0, x[2], y[2], z[2], 0, -V.dot(x, e), -V.dot(y, e), -V.dot(z, e), 1];
  },
  persp(f, a, n, fr, shift = 0) { const t = 1 / Math.tan(f / 2); return [t / a, 0, 0, 0, 0, t, 0, 0, 0, -shift, (fr + n) / (n - fr), -1, 0, 0, 2 * fr * n / (n - fr), 0]; },
  ortho: (s, n, f) => [1 / s, 0, 0, 0, 0, 1 / s, 0, 0, 0, 0, -2 / (f - n), 0, 0, 0, -(f + n) / (f - n), 1],
};

/** Sahne düğümü. */
class Node3 {
  constructor(mesh = null, p = [0, 0, 0], r = [0, 0, 0], s = 1) { Object.assign(this, { mesh, p, r, s, kids: [], on: true, tint: [1, 1, 1], glow: 1, crack: 0, flash: 0, add: 0, alpha: 1, w: M4.id(), off: rnd(50) }); }
  put(...k) { for (const c of k) { c.up = this; this.kids.push(c); } return this; }
  drop(c) { const i = this.kids.indexOf(c); if (i >= 0) this.kids.splice(i, 1); c.up = null; }
  each(f) { f(this); for (const c of this.kids) c.each(f); }
  update(w) { this.w = w ? M4.mul(w, M4.trs(this.p, this.r, this.s)) : M4.trs(this.p, this.r, this.s); for (const c of this.kids) c.update(this.w); }
  get at() { return [this.w[12], this.w[13], this.w[14]]; }
}

const NOISE = `float h1(vec3 p){p=fract(p*.3183099+.1);p*=17.;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
float n3(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.-2.*f);return mix(mix(mix(h1(i),h1(i+vec3(1,0,0)),f.x),mix(h1(i+vec3(0,1,0)),h1(i+vec3(1,1,0)),f.x),f.y),mix(mix(h1(i+vec3(0,0,1)),h1(i+vec3(1,0,1)),f.x),mix(h1(i+vec3(0,1,1)),h1(i+vec3(1,1,1)),f.x),f.y),f.z);}
float fbm(vec3 p){float a=.5,s=0.;for(int i=0;i<4;i++){s+=a*n3(p);p=p*2.03+7.;a*=.5;}return s;}`;

const SH = {
  main: [`layout(location=0)in vec3 p;layout(location=1)in vec3 n;layout(location=2)in vec4 c;uniform mat4 M,VP,S;uniform float t,wave;out vec3 wp,wn,op;out vec4 vc;out vec4 sp;
void main(){vec3 q=p;if(wave>0.)q.xz+=wave*(1.-p.y)*vec2(sin(t*3.+p.y*3.),cos(t*2.3+p.y*4.)*.6);vec4 w=M*vec4(q,1);wp=w.xyz;wn=mat3(M)*n;op=p;vc=c;sp=S*w;gl_Position=VP*w;}`,
  `in vec3 wp,wn,op;in vec4 vc,sp;out vec4 o;uniform vec3 eye,sun,sunC,sky,gnd,fogC,cloudC,rimC,tint,glowC;uniform float glow,crack,flash,alpha,off,t,add,fogD,cloudY;uniform highp sampler2D sm;${NOISE}
void main(){vec3 n=normalize(wn),v=normalize(eye-wp);float d=max(dot(n,sun),0.);vec3 s=sp.xyz/sp.w*.5+.5;float sh=1.;
if(s.x>0.&&s.x<1.&&s.y>0.&&s.y<1.&&s.z<1.){vec2 q=s.xy*1024.-.5,f=fract(q);ivec2 k=ivec2(floor(q));vec4 e;for(int i=0;i<4;i++)e[i]=step(s.z-.0018,texelFetch(sm,clamp(k+ivec2(i&1,i>>1),ivec2(0),ivec2(1023)),0).r);sh=mix(mix(e.x,e.y,f.x),mix(e.z,e.w,f.x),f.y);}
vec3 a=mix(gnd,sky,n.y*.5+.5)*.55;float gr=.86+.28*n3(op*1.7+off);vec3 base=vc.rgb*tint*gr;
vec3 col=base*(a+sunC*d*sh*1.45);float f=pow(1.-max(dot(n,v),0.),3.);col+=rimC*f*(.35+.65*max(n.y,0.));
float g=vc.a*glow;vec3 em=vc.rgb*tint*g*1.3;
if(crack>0.){vec3 q=op*.42+off;q+=.42*vec3(n3(q*2.7),n3(q*2.7+9.),n3(q*2.7+23.));float r=abs(n3(q*1.5)-.5)+.06*abs(n3(q*6.)-.5);float w=.012+.03*crack;float k=smoothstep(w,w*.2,r)*smoothstep(0.,.25,crack)*(1.-vc.a);k*=.75+.25*sin(t*3.+op.y);col*=1.-.6*smoothstep(w*2.4,w*.6,r)*min(crack*2.,1.);em+=glowC*k*2.;g=max(g,k);}
col+=em;if(add>.5)col=vc.rgb*tint*glow;col=mix(col,vec3(1),flash);
if(add<.5){float D=length(wp-eye);float F=1.-exp(-pow(D*fogD,1.6));float H=smoothstep(cloudY+7.,cloudY-2.,wp.y+1.6*sin(wp.x*.35+t*.4)*cos(wp.z*.3));col=mix(col,fogC,F);col=mix(col,cloudC,H);g*=(1.-F*.5)*(1.-H);}
o=vec4(col*alpha,add>.5?alpha*clamp(g,0.,1.):clamp(max(g,flash),0.,1.));}`],
  depth: [`layout(location=0)in vec3 p;uniform mat4 M,VP;void main(){gl_Position=VP*M*vec4(p,1);}`, `void main(){}`],
  sky: [`out vec2 u;void main(){vec2 p=vec2(gl_VertexID==1?3.:-1.,gl_VertexID==2?3.:-1.);u=p;gl_Position=vec4(p,.9999,1);}`,
  `in vec2 u;out vec4 o;uniform vec3 fx,fy,fz,eye,top,mid,hor,cloudC,cloudS,neb,sunC,gunes,moonC;uniform vec2 tan_;uniform float shift,t,star,aur,storm,cloudY,moonR,ring,bolt;${NOISE}
void main(){vec3 d=normalize(fx*u.x*tan_.x+fy*(u.y-shift)*tan_.y+fz);float y=d.y;vec3 c=mix(hor,mid,smoothstep(-.02,.28,y));c=mix(c,top,smoothstep(.2,.85,y));float g=0.;
float sd=max(dot(d,gunes),0.);c+=sunC*(pow(sd,8.)*.22+pow(sd,60.)*.5);
float nb=fbm(d*3.1+vec3(0,t*.01,3));c+=neb*pow(nb,2.6)*2.4*smoothstep(-.05,.4,y);
if(star>0.){vec3 q=d*150.;vec3 i=floor(q);float h=h1(i);vec3 f=fract(q)-.5;float s=smoothstep(.985,1.,h)*smoothstep(.45,.0,length(f))*(.6+.4*sin(t*2.+h*90.));c+=s*star*smoothstep(.02,.35,y);g+=s*star*.5;}
if(aur>0.){float x=d.x/(y+.35),z=t*.05;float w=fbm(vec3(x*2.2,z,1.));float b=pow(1.-abs(y-.42-.26*w+.06*sin(x*4.+t*.3)),14.);b*=.6+.6*n3(vec3(x*26.,t*.7,0));c+=mix(vec3(.1,1.,.62),vec3(.45,.3,1.),clamp(y*1.7-.2,0.,1.))*b*aur;g+=b*aur*.35;}
vec3 md=normalize(vec3(.33,.62,-1.));float m=acos(clamp(dot(d,md),-1.,1.));if(moonR>0.){vec3 mx=normalize(cross(md,vec3(.35,1,0))),my=cross(mx,md);vec2 p=vec2(dot(d,mx),dot(d,my))/moonR;float r=length(p);
 float rr=length(vec2(p.x,p.y*3.6));float R=ring*smoothstep(1.35,1.42,rr)*smoothstep(2.25,2.1,rr)*(.45+.55*n3(vec3(rr*16.,0,0)));bool front=p.y<0.;
 if(r<1.){float z=sqrt(1.-r*r);vec3 N=vec3(p,z);float l=clamp(dot(N,normalize(vec3(-.7,.45,.4)))*1.25+.12,0.,1.);vec3 mc=moonC*(.55+.6*fbm(vec3(p*3.+2.,1.)))*l;c=mix(c,mc+c*.25,smoothstep(1.,.97,r));}
 if(R>0.&&(front||r>1.))c=mix(c,moonC*1.1,R*.6);c+=moonC*exp(-max(r-1.,0.)*3.2)*.13;}
if(storm>0.){float k=fbm(vec3(d.xz/(abs(y)+.22)*1.4,t*.12));c=mix(c,mix(top*.6,mid*1.25,k),storm*smoothstep(.03,.3,y)*smoothstep(.25,.6,k));c+=vec3(.7,.75,1.)*bolt*pow(k,2.)*1.6;}
if(y<.03){float T=(cloudY-eye.y)/min(y,-.004);vec2 q=(eye+d*T).xz;float k=fbm(vec3(q*.05+vec2(t*.09,0),t*.05)),k2=fbm(vec3(q*.05+vec2(t*.09+.25,.25),t*.05));float l=clamp(.5+(k-k2)*3.4,0.,1.);vec3 cc=mix(cloudS,cloudC,l*.75+k*.35);cc+=sunC*pow(max(dot(normalize(vec3(d.x,0,d.z)),normalize(vec3(gunes.x,0,gunes.z))),0.),6.)*.3*k;float F=1.-exp(-T*.0065);c=mix(cc,hor,F);c=mix(c,hor,smoothstep(-.03,.03,y));}
o=vec4(c,clamp(g,0.,1.));}`],
  pts: [`layout(location=0)in vec4 p;layout(location=1)in vec4 c;uniform mat4 VP;uniform float px;out vec4 vc;void main(){vec4 q=VP*vec4(p.xyz,1);gl_Position=q;gl_PointSize=clamp(p.w*px*.62/q.w,1.,px*.075);vc=c*smoothstep(3.,14.,q.w);}`,
  `in vec4 vc;out vec4 o;void main(){vec2 q=gl_PointCoord*2.-1.;float r=dot(q,q);if(r>1.)discard;float a=(1.-r);a*=a;o=vec4(vc.rgb*a,a*vc.a);}`],
  dim: [``, `in vec2 u;out vec4 o;uniform float all,alt,y0,y1,ust;void main(){float y=u.y*.5+.5;float k=all*mix(1.-alt,1.,smoothstep(y0,y1,y))*mix(1.,1.-ust,smoothstep(.8,1.,y));o=vec4(vec3(k),1.);}`],
  blur: [``, `in vec2 u;out vec4 o;uniform sampler2D s;uniform vec2 d;uniform float first;void main(){vec2 q=u*.5+.5;vec3 c=vec3(0);float w[5]=float[5](.227,.194,.121,.054,.016);for(int i=-4;i<=4;i++){vec4 x=texture(s,q+d*float(i));c+=(first>.5?x.rgb*x.a+max(x.rgb-1.0,0.):x.rgb)*w[abs(i)];}o=vec4(c,1);}`],
  post: [``, `in vec2 u;out vec4 o;uniform sampler2D s,b1,b2;uniform float ca,vig,white,sat,t;uniform vec3 whiteC;void main(){vec2 q=u*.5+.5,k=u*ca*dot(u,u);vec3 c=vec3(texture(s,q+k).r,texture(s,q).g,texture(s,q-k).b);c+=texture(b1,q).rgb*.6+texture(b2,q).rgb*.7;
float l=dot(c,vec3(.3,.6,.1));c=mix(vec3(l),c,sat);c=max(c*1.1-.018,0.);c=c*(2.51*c+.03)/(c*(2.43*c+.59)+.14);c*=1.-vig*min(dot(u,u),1.6)*.34;c=pow(clamp(c,0.,1.),vec3(.4545));c=mix(c,whiteC,white);c+=(fract(sin(dot(gl_FragCoord.xy,vec2(12.98,78.2))+t)*43758.)-.5)*.018;o=vec4(c,1);}`],
};
SH.dim[0] = SH.blur[0] = SH.post[0] = SH.sky[0];

class Motor {
  constructor(canvas) {
    const g = this.g = canvas.getContext('webgl2', { antialias: false, alpha: false, powerPreference: 'high-performance' });
    if (!g) throw new Error('webgl2');
    this.c = canvas; this.P = {}; this.quality = 1; this.maxPts = 2600;
    for (const k in SH) this.P[k] = this.prog(...SH[k]);
    this.empty = g.createVertexArray();
    this.pd = new Float32Array(this.maxPts * 8); this.pv = g.createVertexArray(); this.pb = g.createBuffer();
    g.bindVertexArray(this.pv); g.bindBuffer(g.ARRAY_BUFFER, this.pb); g.bufferData(g.ARRAY_BUFFER, this.pd, g.DYNAMIC_DRAW);
    for (let i = 0; i < 2; i++) { g.enableVertexAttribArray(i); g.vertexAttribPointer(i, 4, g.FLOAT, false, 32, i * 16); }
    this.shadow = g.createTexture(); g.bindTexture(g.TEXTURE_2D, this.shadow); g.texStorage2D(g.TEXTURE_2D, 1, g.DEPTH_COMPONENT24, 1024, 1024);
    for (const [a, b] of [[g.TEXTURE_MIN_FILTER, g.NEAREST], [g.TEXTURE_MAG_FILTER, g.NEAREST], [g.TEXTURE_WRAP_S, g.CLAMP_TO_EDGE], [g.TEXTURE_WRAP_T, g.CLAMP_TO_EDGE]]) g.texParameteri(g.TEXTURE_2D, a, b);
    this.sf = g.createFramebuffer(); g.bindFramebuffer(g.FRAMEBUFFER, this.sf); g.framebufferTexture2D(g.FRAMEBUFFER, g.DEPTH_ATTACHMENT, g.TEXTURE_2D, this.shadow, 0); g.drawBuffers([g.NONE]); g.readBuffer(g.NONE);
    this.hdr = !!g.getExtension('EXT_color_buffer_float') || !!g.getExtension('EXT_color_buffer_half_float');
  }
  prog(v, f) {
    const g = this.g, p = g.createProgram();
    for (const [t, s] of [[g.VERTEX_SHADER, v], [g.FRAGMENT_SHADER, f]]) {
      const x = g.createShader(t); g.shaderSource(x, '#version 300 es\nprecision highp float;precision highp int;\n' + s); g.compileShader(x);
      if (!g.getShaderParameter(x, g.COMPILE_STATUS)) throw new Error(g.getShaderInfoLog(x) + s.slice(0, 90)); g.attachShader(p, x);
    }
    g.linkProgram(p); if (!g.getProgramParameter(p, g.LINK_STATUS)) throw new Error(g.getProgramInfoLog(p));
    const u = {}; for (let i = 0, n = g.getProgramParameter(p, g.ACTIVE_UNIFORMS); i < n; i++) { const a = g.getActiveUniform(p, i); u[a.name] = [g.getUniformLocation(p, a.name), a.type]; }
    return { p, u };
  }
  use(P, vals) {
    const g = this.g; if (this.cur !== P) { g.useProgram(P.p); this.cur = P; }
    for (const k in vals) { const x = P.u[k]; if (!x) continue; const v = vals[k], t = x[1];
      if (t === g.FLOAT) g.uniform1f(x[0], v); else if (t === g.FLOAT_VEC3) g.uniform3fv(x[0], v); else if (t === g.FLOAT_VEC2) g.uniform2fv(x[0], v); else if (t === g.FLOAT_MAT4) g.uniformMatrix4fv(x[0], false, v); else g.uniform1i(x[0], v); }
  }
  /** Köşe dizisi: konum 3, normal 3, renk 3, ışıma 1. */
  mesh(a) {
    const g = this.g, v = g.createVertexArray(), b = g.createBuffer(); g.bindVertexArray(v); g.bindBuffer(g.ARRAY_BUFFER, b); g.bufferData(g.ARRAY_BUFFER, new Float32Array(a), g.STATIC_DRAW);
    [[3, 0], [3, 12], [4, 24]].forEach(([n, o], i) => { g.enableVertexAttribArray(i); g.vertexAttribPointer(i, n, g.FLOAT, false, 40, o); });
    return { v, b, n: a.length / 10 };
  }
  target(w, h, ms) {
    const g = this.g, o = { w, h, f: g.createFramebuffer(), t: g.createTexture() }, F = this.hdr ? g.RGBA16F : g.RGBA8;
    g.bindTexture(g.TEXTURE_2D, o.t); g.texStorage2D(g.TEXTURE_2D, 1, F, w, h);
    for (const [a, b] of [[g.TEXTURE_MIN_FILTER, g.LINEAR], [g.TEXTURE_MAG_FILTER, g.LINEAR], [g.TEXTURE_WRAP_S, g.CLAMP_TO_EDGE], [g.TEXTURE_WRAP_T, g.CLAMP_TO_EDGE]]) g.texParameteri(g.TEXTURE_2D, a, b);
    g.bindFramebuffer(g.FRAMEBUFFER, o.f); g.framebufferTexture2D(g.FRAMEBUFFER, g.COLOR_ATTACHMENT0, g.TEXTURE_2D, o.t, 0);
    if (ms) {
      o.mf = g.createFramebuffer(); g.bindFramebuffer(g.FRAMEBUFFER, o.mf); o.rc = g.createRenderbuffer(); o.rd = g.createRenderbuffer();
      const n = Math.min(ms, g.getInternalformatParameter(g.RENDERBUFFER, F, g.SAMPLES)[0] || 0);
      g.bindRenderbuffer(g.RENDERBUFFER, o.rc); g.renderbufferStorageMultisample(g.RENDERBUFFER, n, F, w, h); g.framebufferRenderbuffer(g.FRAMEBUFFER, g.COLOR_ATTACHMENT0, g.RENDERBUFFER, o.rc);
      g.bindRenderbuffer(g.RENDERBUFFER, o.rd); g.renderbufferStorageMultisample(g.RENDERBUFFER, n, g.DEPTH_COMPONENT24, w, h); g.framebufferRenderbuffer(g.FRAMEBUFFER, g.DEPTH_ATTACHMENT, g.RENDERBUFFER, o.rd);
    }
    return o;
  }
  free(o) { if (!o) return; const g = this.g; g.deleteTexture(o.t); g.deleteFramebuffer(o.f); if (o.mf) { g.deleteFramebuffer(o.mf); g.deleteRenderbuffer(o.rc); g.deleteRenderbuffer(o.rd); } }
  resize() {
    const d = Math.min(devicePixelRatio || 1, 2) * this.quality, w = Math.max(2, Math.round(this.c.clientWidth * d)), h = Math.max(2, Math.round(this.c.clientHeight * d));
    if (this.c.width === w && this.c.height === h && this.T) return;
    this.c.width = w; this.c.height = h; for (const k in this.T || {}) this.free(this.T[k]);
    const q = (x, n) => Math.max(2, x >> n); this.T = { m: this.target(w, h, 4), a1: this.target(q(w, 2), q(h, 2)), b1: this.target(q(w, 2), q(h, 2)), a2: this.target(q(w, 4), q(h, 4)), b2: this.target(q(w, 4), q(h, 4)) };
  }
  tri(P, vals, tex) { const g = this.g; this.use(P, vals); tex.forEach((t, i) => { g.activeTexture(g.TEXTURE0 + i); g.bindTexture(g.TEXTURE_2D, t); }); g.bindVertexArray(this.empty); g.drawArrays(g.TRIANGLES, 0, 3); }
  draw(root, cam, env, parts, t) {
    this.resize(); const g = this.g, { m, a1, b1, a2, b2 } = this.T, asp = m.w / m.h; root.update();
    const Vw = M4.look(cam.eye, cam.at, cam.roll), Pm = M4.persp(cam.fov, asp, .3, 600, cam.shift), VP = this.VP = M4.mul(Pm, Vw), list = [], adds = [];
    root.each(n => { n.vis = n.on && (!n.up || n.up.vis); if (n.vis && n.mesh) (n.add ? adds : list).push(n); });
    // Gölge
    const c = env.shadowAt || [0, 4, -16], sv = M4.look(V.add(c, V.mul(env.sun, 90)), c), S = M4.mul(M4.ortho(46, 1, 190), sv);
    g.bindFramebuffer(g.FRAMEBUFFER, this.sf); g.viewport(0, 0, 1024, 1024); g.enable(g.DEPTH_TEST); g.depthMask(true); g.clear(g.DEPTH_BUFFER_BIT); g.disable(g.BLEND); g.enable(g.CULL_FACE); g.cullFace(g.BACK);
    this.use(this.P.depth, { VP: S }); for (const n of list) { this.use(this.P.depth, { M: n.w }); g.bindVertexArray(n.mesh.v); g.drawArrays(g.TRIANGLES, 0, n.mesh.n); }
    // Sahne
    g.bindFramebuffer(g.FRAMEBUFFER, m.mf); g.viewport(0, 0, m.w, m.h); g.clear(g.DEPTH_BUFFER_BIT); g.activeTexture(g.TEXTURE0); g.bindTexture(g.TEXTURE_2D, this.shadow);
    const M = this.P.main; this.use(M, { VP, S, eye: cam.eye, t, sm: 0, add: 0, ...env });
    const one = n => { this.use(M, { M: n.w, tint: n.tint, glow: n.glow, crack: n.crack, flash: n.flash, alpha: n.alpha, off: n.off, wave: n.wave || 0 }); g.bindVertexArray(n.mesh.v); g.drawArrays(g.TRIANGLES, 0, n.mesh.n); };
    list.forEach(one);
    const tn = Math.tan(cam.fov / 2), fz = V.norm(V.sub(cam.at, cam.eye));
    g.depthFunc(g.LEQUAL); g.disable(g.CULL_FACE); this.tri(this.P.sky, { fx: [Vw[0], Vw[4], Vw[8]], fy: [Vw[1], Vw[5], Vw[9]], fz, eye: cam.eye, tan_: [tn * asp, tn], shift: cam.shift, t, ...env }, [this.shadow]);
    g.enable(g.BLEND); g.blendFunc(g.ONE, g.ONE); g.depthMask(false);
    if (adds.length) { this.use(M, { add: 1 }); adds.forEach(one); }
    if (parts.length) {
      const n = Math.min(parts.length, this.maxPts), a = this.pd; for (let i = 0; i < n; i++) { const p = parts[i], k = p.c, f = p.f; a.set([p.x, p.y, p.z, p.s, k[0] * f * .6, k[1] * f * .6, k[2] * f * .6, f * .4], i * 8); }
      g.bindBuffer(g.ARRAY_BUFFER, this.pb); g.bufferSubData(g.ARRAY_BUFFER, 0, a, 0, n * 8); this.use(this.P.pts, { VP, px: m.h / tn }); g.bindVertexArray(this.pv); g.drawArrays(g.POINTS, 0, n);
    }
    const D = cam.dim; if (D && (D.all < 1 || D.alt > 0 || D.ust > 0)) { g.disable(g.DEPTH_TEST); g.blendFunc(g.ZERO, g.SRC_COLOR); this.tri(this.P.dim, D, []); }
    // Arayüz: dünyanın önünde duran üç boyutlu taş katman. 1 birim = 20 CSS pikseli.
    if (cam.ui && cam.ui.kids.length) {
      const H = this.c.clientHeight / 20, z = H / 2 / Math.tan(.3), U = cam.ui, L = [], A2 = [], e = [0, 0, z]; U.update(); U.each(n => { n.vis = n.on && (!n.up || n.up.vis); if (n.vis && n.mesh) (n.add ? A2 : L).push(n); });
      g.disable(g.BLEND); g.enable(g.DEPTH_TEST); g.depthMask(true); g.depthFunc(g.LEQUAL); g.clear(g.DEPTH_BUFFER_BIT); this.uiVP = M4.mul(M4.persp(.6, asp, 2, 400), M4.look(e, [0, 0, 0], 0)); this.use(M, { VP: this.uiVP, S: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 9, 9, 9, 1], eye: e, add: 0, ...env, fogD: 0, cloudY: -9e3, ...(cam.uiIsik || {}) }); L.forEach(one);
      if (A2.length) { g.enable(g.BLEND); g.blendFunc(g.ONE, g.ONE); g.depthMask(false); this.use(M, { add: 1 }); A2.forEach(one); }
    }
    g.depthMask(true); g.disable(g.BLEND); g.disable(g.DEPTH_TEST);
    g.bindFramebuffer(g.READ_FRAMEBUFFER, m.mf); g.bindFramebuffer(g.DRAW_FRAMEBUFFER, m.f); g.blitFramebuffer(0, 0, m.w, m.h, 0, 0, m.w, m.h, g.COLOR_BUFFER_BIT, g.NEAREST);
    const pass = (dst, src, d, first) => { g.bindFramebuffer(g.FRAMEBUFFER, dst.f); g.viewport(0, 0, dst.w, dst.h); this.tri(this.P.blur, { s: 0, d, first }, [src.t]); };
    pass(a1, m, [1.2 / a1.w, 0], 1); pass(b1, a1, [0, 1.2 / a1.h], 0); pass(a2, b1, [1.4 / a2.w, 0], 0); pass(b2, a2, [0, 1.4 / a2.h], 0);
    g.bindFramebuffer(g.FRAMEBUFFER, null); g.viewport(0, 0, m.w, m.h); this.tri(this.P.post, { s: 0, b1: 1, b2: 2, ca: cam.ca || 0, vig: 1, white: cam.white || 0, whiteC: cam.whiteC || [1, 1, 1], sat: cam.sat ?? 1.08, t: t % 7 }, [m.t, b1.t, b2.t]);
  }
  /** Dünya noktasının ekrandaki yeri (CSS pikseli). */
  project(p) { const m = this.VP; if (!m) return [0, 0, 1]; const w = m[3] * p[0] + m[7] * p[1] + m[11] * p[2] + m[15], q = M4.pt(m, p); return [(q[0] / w * .5 + .5) * this.c.clientWidth, (.5 - q[1] / w * .5) * this.c.clientHeight, w]; }
}
