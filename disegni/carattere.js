'use strict';
/* Costruisce i caratteri del gioco (tutto maiuscolo, geometrico, anni Trenta) e li salva in gioco/caratteri.
 * Le misure sono in unità: altezza delle lettere 700. Si lancia con: node disegni/carattere.js, poi disegni/stampa.js */
const fs = require('fs'), path = require('path');
const ALTO = 700, EM = 1080;

/* ----- forme: un contorno è una lista di punti [x, y, sulla curva] ----- */
const area = c => c.reduce((s, p, i) => { const q = c[(i + 1) % c.length]; return s + p[0] * q[1] - q[0] * p[1]; }, 0);
const pieno = c => area(c) > 0 ? c.slice().reverse() : c, buco = c => area(c) < 0 ? c.slice().reverse() : c;
const rad = g => g * Math.PI / 180;
function arco(cx, cy, rx, ry, da, a) {
  const n = Math.max(1, Math.ceil(Math.abs(a - da) / 30)), d = (a - da) / n, k = 1 / Math.cos(rad(d / 2)), r = [];
  for (let i = 0; i <= n; i++) {
    const g = rad(da + d * i); r.push([cx + rx * Math.cos(g), cy + ry * Math.sin(g), 1]);
    if (i < n) { const m = rad(da + d * (i + 0.5)); r.push([cx + rx * k * Math.cos(m), cy + ry * k * Math.sin(m), 0]); }
  }
  return r;
}
const giro = (...a) => arco(...a, 0, 360).slice(0, -1);
const poli = (...p) => pieno(p.map(([x, y]) => [x, y, 1]));
const asse = (x, y, w, h) => poli([x, y], [x + w, y], [x + w, y + h], [x, y + h]);
const anello = (cx, cy, rx, ry, t) => [pieno(giro(cx, cy, rx, ry)), buco(giro(cx, cy, rx - t, ry - t))];
const spicchio = (cx, cy, rx, ry, t, da, a) => pieno([...arco(cx, cy, rx, ry, da, a), ...arco(cx, cy, rx - t, ry - t, a, da)]);
/** Pancia a D: lato dritto a sinistra, mezzo tondo a destra. */
function pancia(y0, y1, xr, t) {
  const d = (m, x0) => { const r = (y1 - y0) / 2 - m, rx = Math.min(r, xr - m - x0); return [[x0, y0 + m, 1], ...arco(xr - m - rx, (y0 + y1) / 2, rx, r, -90, 90), [x0, y1 - m, 1]]; };
  return [pieno(d(0, 0)), buco(d(t, t))];
}
/** Tratto di spessore t lungo una linea di punti fitti. */
function tratto(p, t) {
  const su = [], giu = [];
  p.forEach((q, i) => { const a = p[Math.max(0, i - 1)], b = p[Math.min(p.length - 1, i + 1)], l = Math.hypot(b[0] - a[0], b[1] - a[1]), n = [-(b[1] - a[1]) / l * t / 2, (b[0] - a[0]) / l * t / 2]; su.push([q[0] + n[0], q[1] + n[1], 1]); giu.push([q[0] - n[0], q[1] - n[1], 1]); });
  return pieno([...su, ...giu.reverse()]);
}
const fitto = (cx, cy, rx, ry, da, a) => { const n = Math.ceil(Math.abs(a - da) / 5); return Array.from({ length: n + 1 }, (_, i) => { const g = rad(da + (a - da) * i / n); return [cx + rx * Math.cos(g), cy + ry * Math.sin(g)]; }); };

/** t: spessore, s: quanto è larga (1 = come nella foto). Ogni glifo: [spazio a sinistra, larghezza, spazio a destra, contorni]. */
function lettere(t, s) {
  const H = ALTO, D = 75 * (0.55 + 0.45 * s), T = 40 * s, m0 = 284 + (140 - t) / 2, R = 367; // m0: base del traversino di mezzo
  const g = {}, w = k => k * s, meta = H / 2;
  const obl = k => t * k; // larghezza orizzontale dei tratti obliqui
  const A = (W, inv) => { const y = v => inv ? H - v : v, p = 725, k = (W / 2) / p, f = obl(1.09), b0 = 62, b1 = 62 + t * 0.71, yi = (W / 2 - f) / k;
    return inv ? [poli([0, H], [W / 2, y(p)], [W, H], [W - f, H], [W / 2, y(yi)], [f, H])]
      : [poli([0, 0], [W / 2, p], [W, 0], [W - f, 0], [W - f - k * b0, b0], [f + k * b0, b0], [f, 0]), buco([[f + k * b1, b1, 1], [W - f - k * b1, b1, 1], [W / 2, yi, 1]])]; };
  const WA = w(555);
  g.A = [0, WA, 0, A(WA)];
  g.B = [D, w(402), T, [...pancia(m0, H, w(378), t), ...pancia(0, m0 + t, w(402), t)]];
  const rx = R * s, cx = rx;
  g.C = [T * 0.8, rx * 1.72, 0, [spicchio(cx, meta, rx, R, t, 45, 315)]];
  g.D = [D, w(531), T, pancia(0, H, w(531), t)];
  const barre = (W, ...y) => y.map(v => asse(0, v, W, t));
  g.E = [D, w(373), 45 * s, [asse(0, 0, t, H), ...barre(w(373), 0, m0, H - t)]];
  g.F = [D, w(375), 20 * s, [asse(0, 0, t, H), ...barre(w(375), m0, H - t)]];
  g.G = [T * 0.8, rx * 2, T, [spicchio(cx, meta, rx, R, t, 45, 360), poli([cx, meta], [cx * 2, meta], [cx + rx * Math.sqrt(1 - (t * 0.92 / R) ** 2), meta - t * 0.92], [cx, meta - t * 0.92])]];
  g.H = [D, w(440), D, [asse(0, 0, t, H), asse(w(440) - t, 0, t, H), asse(0, m0, w(440), t)]];
  g.I = [D, t, D, [asse(0, 0, t, H)]];
  { const W = w(265), r = 238, c = W - Math.min(r, W * 0.92); g.J = [10, W, D, [asse(W - t, r - 13, t, H - r + 13), pieno([...arco(c, r - 13, W - c, r, -90, 0), ...arco(c, r - 13, W - c - t, r - t, 0, -90), [0, t - 13, 1], [0, -13, 1]])]]; }
  { const k = 0.583 * s, f = obl(1.22), XR = w(477), XL = w(509), y = (XL - XR + k * H) / (2 * k), X = XL - k * y, yb = v => H - (XR - v) / k; // braccio e gamba di K
    g.K = [D, XL, 0, [asse(0, 0, t, H), poli([XR - f, H], [XR, H], [t * 0.6, yb(t * 0.6)], [t * 0.6, yb(t * 0.6 + f)]), poli([XL - f, 0], [XL, 0], [X, y], [X - f, y])]]; }
  g.L = [D, w(370), 15 * s, [asse(0, 0, t, H), asse(0, 0, w(370), t)]];
  { const W = w(515), v = t * 1.7, b = 188 + (140 - t) * 0.6, k = (719 - b - v) / (W / 2), i = b + (W / 2 - t) * k; g.M = [D, W, D, [poli([0, 0], [0, 719], [W / 2, b + v], [W, 719], [W, 0], [W - t, 0], [W - t, i], [W / 2, b], [t, i], [t, 0])]]; }
  { const W = w(440), k = (738 - 1.79 * t) / W; g.N = [D, W, D, [poli([0, 0], [0, 719], [W - t, 719 - k * (W - t)], [W - t, H], [W, H], [W, -19], [t, -19 + k * (W - t)], [t, 0])]]; }
  g.O = [T * 0.8, rx * 2, T * 0.8, anello(cx, meta, rx, R, t)];
  g.P = [D, w(437), 15 * s, [asse(0, 0, t, H), ...pancia(182, H, w(437), t)]];
  { const q = (a, b) => [cx + (a + b) * 0.707 * (0.5 + s / 2), meta + (b - a) * 0.707]; g.Q = [T * 0.8, rx * 2, T * 0.8, [...anello(cx, meta, rx, R, t), poli(q(R - t * 0.6, -t / 2), q(R - t * 0.6, t / 2), q(447, t / 2), q(447, -t / 2))]]; }
  { const X = w(485), f = obl(1.3), k = 0.83 * s; g.R = [D, X, 0, [asse(0, 0, t, H), ...pancia(182, H, w(437), t), poli([X - f, 0], [X, 0], [X - k * 235, 235], [X - f - k * 235, 235])]]; }
  { // la S sottile e inclinata: due mezzi archi uniti da un tratto dritto
    const W = w(271), a = W - t / 2 - 12, rr = 224 - t / 2, x1 = W - 14, y1 = 713 - t / 2 - rr, x2 = 0, y2 = -13 + t / 2 + rr, an = 28;
    g.S = [T * 0.6, W, T * 0.6, [tratto([...fitto(x1, y1, a - 14 + 12, rr, 90, 180 + an), ...fitto(x2, y2, a, rr, an, -90)], t)]]; }
  g.T = [0, w(375), 0, [asse(0, H - t, w(375), t), asse(w(375) / 2 - t / 2, 0, t, H)]];
  { const W = w(440), r = 220; g.U = [D, W, D, [pieno([[0, H, 1], ...arco(W / 2, r - 13, W / 2, r, 180, 360), [W, H, 1], [W - t, H, 1], ...arco(W / 2, r - 13, W / 2 - t, Math.max(r - t, W / 2 - t), 360, 180), [t, H, 1]])]]; }
  g.V = [0, w(552), 0, A(w(552), true)];
  { const W = w(793), a = w(260), b = W - a, f = obl(1.08), c = W / 2, k = a / 725, ni = H - (a - f) / k, k2 = (c - a) / (720 - ni); g.W = [0, W, 0, [poli([0, H], [f, H], [a, ni], [c, 720], [b, ni], [W - f, H], [W, H], [b, -25], [c, -25 + (c - a) / ((k + k2) / 2)], [a, -25])]]; }
  { const W = w(590), f = obl(1.19); g.X = [0, W, 0, [poli([0, 0], [f, 0], [W - 14, H], [W - 14 - f, H]), poli([W - f, 0], [W, 0], [14 + f, H], [14, H])]]; }
  { const W = w(608), f = obl(1.17), k = (W / 2 - t / 2) / (H - 308); g.Y = [0, W, 0, [poli([0, H], [f, H], [W / 2, H - (W / 2 - f) / k], [W - f, H], [W, H], [W / 2 + t / 2, 308], [W / 2 + t / 2, 0], [W / 2 - t / 2, 0], [W / 2 - t / 2, 308])]]; }
  { const W = w(488), k = (W - obl(1.12)) / H, x = v => v * k; g.Z = [15 * s, W, 25 * s, [poli([20 * s, H], [W, H], [W - (H - t) * k, t], [W - 8, t], [W - 8, 0], [0, 0], [x(H - t), H - t], [20 * s, H - t])]]; }

  /* ----- cifre: tutte larghe uguali, così i soldi non ballano ----- */
  const L = w(470), n = Math.min(t, 0.4 * L), C = 32 * (0.5 + s / 2), cifra = c => [C, L, C, c];
  g[0] = cifra(anello(L / 2, meta, L / 2 + 6, 363, n));
  { const x = L * 0.6; g[1] = cifra([asse(x - n / 2, 0, n, H), poli([x - n / 2, H], [x - n / 2 - w(135), 590], [x - n / 2 - w(135), 590 - n * 1.05], [x, H - n * 1.05])]); }
  { const r = L / 2 - n / 2, y = 713 - n / 2 - r * 1.02; g[2] = cifra([asse(0, 0, L, n), tratto([...fitto(L / 2 - 4, y, r, r * 1.02, 170, -32), [n * 0.62, n * 0.55]], n), poli([0, 0], [n * 1.1, 0], [n * 1.1, n], [0, n * 0.9])]); }
  { const q = L * 0.47, m = 356 - n / 2, r1 = (713 - m) / 2, r2 = (m + n + 13) / 2; g[3] = cifra([spicchio(q, 713 - r1, L * 0.5, r1, n, -90, 158), spicchio(q, r2 - 13, L * 0.53, r2, n, -158, 90), asse(q - w(60), m, w(62), n)]); }
  { const f = obl(1.2) * (n / t), k = w(290) / 430, x = L - n * 0.45, b = 140; g[4] = cifra([poli([w(290), H], [x, H], [x, 0], [x - n, 0], [x - n, b], [0, b], [0, b + n * 0.93]), buco([[x - n, b + n, 1], [f + k * (n * 0.07), b + n, 1], [x - n, b + n * 0.93 + (x - n - f) / k, 1]]), asse(x, b, n * 0.45, n)]); }
  { const r = 236, q = L * 0.48; g[5] = cifra([asse(w(60), H - n, w(370), n), poli([w(60), H], [w(60) + n * 0.95, H], [w(48) + n * 0.95, 308], [w(28), 330]), spicchio(q, r - 13, L * 0.52, r, n, -155, 122)]); }
  { const r = 232, a = L / 2 + 4, sei = [...anello(L / 2, r - 13, a, r, n), tratto([[L * 0.70, H - 8], [L * 0.33, 400], ...fitto(L / 2, r - 13, a - n / 2, r - n / 2, 150, 185)], n), ]; g[6] = cifra(sei); g[9] = cifra(sei.map(c => c.map(([x, y, o]) => [L - x, H - y, o]))); }
  { const f = obl(1.12) * (n / t); g[7] = cifra([poli([0, H], [L, H], [L * 0.36 + f / 2, 0], [L * 0.36 - f / 2, 0], [L - f - (L * 0.64 - f / 2) * n / H, H - n], [0, H - n])]); }
  g[8] = cifra([...anello(L / 2, 713 - 196, L * 0.45, 196, n * 0.93), ...anello(L / 2, 214 - 13 + 4, L * 0.52, 222, n)]);

  /* ----- segni ----- */
  const p = t * 1.06, punto = (y, x = 0) => pieno(giro(x + p / 2, y + p / 2, p / 2, p / 2)), virgola = (y, x = 0) => poli([x + p * 0.1, y + p], [x + p, y + p], [x + p * 0.62, y - p * 0.75], [x - p * 0.05, y - p * 0.75]), Q = 45 * (0.5 + s / 2), l = t * 0.82;
  g['.'] = [Q, p, Q, [punto(0)]]; g['·'] = [Q, p, Q, [punto(280)]]; g[','] = [Q, p, Q, [virgola(0)]]; g[':'] = [Q, p, Q, [punto(0), punto(360)]]; g[';'] = [Q, p, Q, [virgola(0), punto(360)]];
  g['…'] = [Q, p * 4.2, Q, [punto(0), punto(0, p * 1.6), punto(0, p * 3.2)]];
  g['!'] = [Q, p, Q, [punto(0), poli([0, H], [p, H], [p * 0.8, 215], [p * 0.2, 215])]];
  { const W = w(390), r = W / 2 - t / 2, y = 713 - t / 2 - r; g['?'] = [Q * 0.6, W, Q * 0.6, [punto(0, W / 2 - p / 2), tratto([...fitto(W / 2, y, r, r, 175, -20), [W * 0.62, y - r * 0.75], [W / 2, 330], [W / 2, 215]], t * 0.95)]]; }
  g["'"] = [Q * 0.6, p * 0.8, Q * 0.6, [poli([0, H], [p * 0.8, H], [p * 0.62, 450], [p * 0.18, 450])]]; g['’'] = g["'"]; g['‘'] = g["'"];
  g['"'] = [Q * 0.6, p * 2, Q * 0.6, [0, p * 1.2].map(x => poli([x, H], [x + p * 0.8, H], [x + p * 0.62, 450], [x + p * 0.18, 450]))]; g['“'] = g['”'] = g['"'];
  g['-'] = [Q * 0.8, w(230), Q * 0.8, [asse(0, 300, w(230), l)]]; g['–'] = [Q * 0.8, w(420), Q * 0.8, [asse(0, 300, w(420), l)]]; g._ = [0, w(420), 0, [asse(0, -110, w(420), l * 0.7)]];
  { const W = w(400) + 20, q = 345, h = W / 2, d = l * 0.5; g['+'] = [Q, W, Q, [asse(0, q - d, W, l), asse(h - d, q - h, l, W)]];
    const x = h * 0.8; g['×'] = [Q * 0.6, x * 2, Q * 0.6, [1, -1].map(v => tratto([[x - v * x, q - x], [x + v * x, q + x]], l))]; g['='] = [Q, W, Q, [asse(0, 420, W, l), asse(0, 230, W, l)]]; }
  g['/'] = [10, w(330), 10, [poli([0, -60], [t * 0.95, -60], [w(330), 760], [w(330) - t * 0.95, 760])]];
  { const W = w(190) + t * 0.4, c = [...arco(W + 260, 330, W + 260, 470, 120, 240), ...arco(W + 260, 330, W + 260 - t * 0.92, 470 - t * 0.2, 240, 120)]; const x0 = Math.min(...c.map(q => q[0])), W2 = Math.max(...c.map(q => q[0])) - x0; g['('] = [Q * 0.7, W2, Q * 0.4, [pieno(c.map(([x, y, o]) => [x - x0, y, o]))]]; g[')'] = [Q * 0.4, W2, Q * 0.7, [pieno(c.map(([x, y, o]) => [W2 - x + x0, y, o]))]]; }
  { const W = w(610), r = w(140), e = t * 0.72; g['%'] = [Q * 0.6, W, Q * 0.6, [...anello(r, 713 - 165, r, 165, e), ...anello(W - r, 152, r, 165, e), poli([W * 0.18, 0], [W * 0.18 + t * 0.85, 0], [W * 0.82, H], [W * 0.82 - t * 0.85, H])]]; }
  g['°'] = [Q * 0.6, 250, Q * 0.6, anello(125, 590, 125, 125, t * 0.6)];
  g[' '] = [0, 210 * (0.35 + 0.65 * s), 0, []];

  /* ----- accenti ----- */
  const accento = (base, verso) => { const [a, W, b, c] = g[base], x = W / 2, f = t * 0.62; return [a, W, b, [...c, poli([x - verso * (95 + f / 2), 905], [x - verso * (95 - f) + verso * f * 0.4, 905], [x + verso * 60, 765], [x - verso * 25, 765])]]; };
  for (const [k, b, v] of [['À', 'A', 1], ['Á', 'A', -1], ['È', 'E', 1], ['É', 'E', -1], ['Ì', 'I', 1], ['Í', 'I', -1], ['Ò', 'O', 1], ['Ó', 'O', -1], ['Ù', 'U', 1], ['Ú', 'U', -1]]) g[k] = accento(b, v);
  return g;
}
/** Coppie da avvicinare, in parti di 1000. */
const COPPIE = { AV: -95, VA: -95, AT: -75, TA: -85, AY: -100, YA: -100, AW: -70, WA: -70, LT: -85, LV: -90, LY: -100, PA: -75, FA: -65, TO: -25, OT: -25, OV: -25, VO: -25, OA: -20, AO: -20, YO: -45, OY: -45, RT: -15, RV: -15, LO: -25, AC: -20, TC: -25, KO: -25, 'L\'': -60, 'T.': -70, 'P.': -90, 'V.': -80, 'Y.': -80, 'F.': -80, 'À ': 0 };

/* ----- il file TrueType ----- */
function ttf(nome, g, scala) {
  const chiavi = Object.keys(g), glifi = [[60, 300, 60, [asse(0, 0, 300, ALTO), buco([[50, 50, 1], [250, 50, 1], [250, 650, 1], [50, 650, 1]])]], ...chiavi.map(k => g[k])];
  const b16 = (...v) => { const b = Buffer.alloc(v.length * 2); v.forEach((x, i) => b.writeUInt16BE(((Math.round(x) % 65536) + 65536) % 65536, i * 2)); return b; }, b32 = (...v) => { const b = Buffer.alloc(v.length * 4); v.forEach((x, i) => b.writeUInt32BE(x >>> 0, i * 4)); return b; };
  const loca = [0], glyf = [], hmtx = []; let dove = 0, mp = 0, mc = 0, tutti = [1e4, 1e4, -1e4, -1e4], amax = 0;
  for (const [a, W, b, c] of glifi) {
    const avanza = Math.round(a + W + b), punti = c.map(q => q.map(([x, y, o]) => [Math.round(x + a), Math.round(y), o])), p = punti.flat(); amax = Math.max(amax, avanza);
    let buf = Buffer.alloc(0), x0 = 0;
    if (p.length) {
      const xs = p.map(q => q[0]), ys = p.map(q => q[1]), box = [Math.min(...xs), Math.min(...ys), Math.max(...xs), Math.max(...ys)]; x0 = box[0];
      tutti = [Math.min(tutti[0], box[0]), Math.min(tutti[1], box[1]), Math.max(tutti[2], box[2]), Math.max(tutti[3], box[3])];
      let fine = -1; const fini = punti.map(q => fine += q.length), delta = i => p.map((q, k) => q[i] - (k ? p[k - 1][i] : 0));
      buf = Buffer.concat([b16(punti.length, ...box, ...fini, 0), Buffer.from(p.map((q, k) => q[2] | (k ? 0 : 0x40))), b16(...delta(0)), b16(...delta(1))]);
      if (buf.length % 4) buf = Buffer.concat([buf, Buffer.alloc(4 - buf.length % 4)]);
      mp = Math.max(mp, p.length); mc = Math.max(mc, punti.length);
    }
    glyf.push(buf); dove += buf.length; loca.push(dove); hmtx.push(b16(avanza, x0));
  }
  const codici = {}; chiavi.forEach((k, i) => { codici[k.codePointAt(0)] = i + 1; const m = k.toLowerCase(); if (m !== k && m.length === 1) codici[m.codePointAt(0)] = i + 1; }); codici[160] = codici[32];
  const cc = Object.keys(codici).map(Number).sort((a, b) => a - b), n = cc.length + 1, e = Math.floor(Math.log2(n)), seg = f => b16(...cc.map(f));
  const sotto = Buffer.concat([b16(4, 16 + n * 8, 0, n * 2, 2 ** (e + 1), e, n * 2 - 2 ** (e + 1)), seg(c => c), b16(0xffff, 0), seg(c => c), b16(0xffff), seg(c => codici[c] - c), b16(1), seg(() => 0), b16(0)]);
  const cop = Object.entries(COPPIE).map(([k, v]) => [codici[k.codePointAt(0)], codici[k.codePointAt(1)], v * scala]).filter(k => k[2]).sort((a, b) => a[0] - b[0] || a[1] - b[1]), ek = Math.floor(Math.log2(cop.length));
  const kern = Buffer.concat([b16(0, 1, 0, 14 + cop.length * 6, 1, cop.length, 6 * 2 ** ek, ek, 6 * (cop.length - 2 ** ek)), ...cop.map(k => b16(...k))]);
  const voci = [[1, nome], [2, 'Regular'], [3, nome + ' 1'], [4, nome], [5, 'Version 1.0'], [6, nome.replace(/ /g, '')]], testi = voci.map(v => Buffer.from(v[1], 'utf16le').swap16()); let o = 0;
  const name = Buffer.concat([b16(0, voci.length, 6 + voci.length * 12), ...voci.map((v, i) => { const r = b16(3, 1, 0x409, v[0], testi[i].length, o); o += testi[i].length; return r; }), ...testi]);
  const SU = 920, GIU = 190, tab = {
    'OS/2': Buffer.concat([b16(4, 500, 700, 5, 0, 650, 600, 0, 75, 650, 600, 0, 350, 50, 300, 0), Buffer.alloc(10), b32(3, 0, 0, 0), Buffer.from('BASS'), b16(0x40, cc[0], cc.at(-1), SU, -GIU, 0, SU, GIU), b32(1, 0), b16(500, ALTO, 0, 32, 2)]),
    cmap: Buffer.concat([b16(0, 1, 3, 1), b32(12), sotto]), glyf: Buffer.concat(glyf),
    head: Buffer.concat([b32(0x10000, 0x10000, 0, 0x5F0F3CF5), b16(3, EM), b32(0, 0, 0, 0), b16(...tutti, 0, 8, 2, 1, 0)]),
    hhea: Buffer.concat([b32(0x10000), b16(SU, -GIU, 0, amax, 0, 0, amax, 1, 0, 0, 0, 0, 0, 0, 0, hmtx.length)]), hmtx: Buffer.concat(hmtx), kern, loca: b32(...loca),
    maxp: Buffer.concat([b32(0x10000), b16(glifi.length, mp, mc, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0)]), name, post: Buffer.concat([b32(0x30000, 0), b16(-100, 60), b32(0, 0, 0, 0, 0)])
  };
  const nomi = Object.keys(tab).sort(), somma = b => { let s = 0; for (let i = 0; i < b.length; i += 4) s = (s + ((b[i] << 24 | b[i + 1] << 16 | b[i + 2] << 8 | b[i + 3]) >>> 0)) >>> 0; return s; }, q = Math.floor(Math.log2(nomi.length));
  const pad = b => b.length % 4 ? Buffer.concat([b, Buffer.alloc(4 - b.length % 4)]) : b; let off = 12 + nomi.length * 16;
  const cima = Buffer.concat([b32(0x10000), b16(nomi.length, 16 * 2 ** q, q, 16 * (nomi.length - 2 ** q)), ...nomi.map(k => { const b = pad(tab[k]), r = Buffer.concat([Buffer.from(k.padEnd(4)), b32(somma(b), off, tab[k].length)]); off += b.length; return r; })]);
  const file = Buffer.concat([cima, ...nomi.map(k => pad(tab[k]))]); let h = 12 + nomi.length * 16; for (const k of nomi) { if (k === 'head') break; h += pad(tab[k]).length; }
  file.writeUInt32BE((0xB1B0AFBA - somma(file)) >>> 0, h + 8); return file;
}
const dir = path.join(__dirname, '../gioco/caratteri');
for (const [f, nome, t, s] of [['bassopoli-nero', 'Bassopoli Nero', 140, 1], ['bassopoli-medio', 'Bassopoli Medio', 98, 0.86], ['bassopoli-stretto', 'Bassopoli Stretto', 104, 0.7]]) { fs.writeFileSync(path.join(dir, f + '.ttf'), ttf(nome, lettere(t, s), s)); console.log(f); }
