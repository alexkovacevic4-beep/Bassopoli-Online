/* Quello che nel gioco è stampato: tabellone, mazzi, timbro e icone. Gira in un browser, lo lancia stampa.js. */
const K = '#0f2742', CARTA = '#fffef8', ROSSO = '#e4131f', ARANCIO = '#f7941d', AZZURRO = '#35b4f0', PRATO = '#c9eebd';
const P = 200; // punti per casella
const FASCIA = 0.36;
const NS = 'http://www.w3.org/2000/svg';
const icone = {
  stazione: '<path d="M6 4h12q2 0 2 2v9q0 3-3 3H7q-3 0-3-3V6q0-2 2-2zM7 7v4h4V7zm6 0v4h4V7zM8 13.500a1.300 1.300 0 100 .1zm8 0a1.300 1.300 0 100 .1zM7 18.500h2L7 22H4.500zm8 0h2l2.500 3.500H17z" fill-rule="evenodd"/>',
  luce: '<path d="M12 2a7 7 0 00-4 12.700V17h8v-2.300A7 7 0 0012 2zM8.500 18.500h7V20h-7zM10 21h4v1.500h-4z"/>',
  acqua: '<path d="M12 2q7 9 7 13a7 7 0 01-14 0Q5 11 12 2zM8.500 15a3.500 3.500 0 003.500 3.500V17a2 2 0 01-2-2z" fill-rule="evenodd"/>',
  conto: '<path d="M5 2h14v20l-2.300-2-2.400 2L12 20l-2.300 2-2.400-2L5 22zM8 6v1.800h8V6zm0 4v1.800h8V10zm0 4v1.800h5V14z" fill-rule="evenodd"/>',
  bevuta: '<path d="M4 8.200h12v1.600h2.300q3.200 0 3.200 3.200v2.300q0 3.200-3.200 3.200H16V22H4zM16 12v4.300h2q1.300 0 1.300-1.300v-1.700Q19.300 12 18 12zM6.300 11v8h1.500v-8zm2.950 0v8h1.500v-8zm2.950 0v8h1.500v-8z" fill-rule="evenodd"/><path d="M3.300 7.200Q1.800 3.400 5.500 3.200 7 .9 10 2 13 .9 14.500 3.200 18.200 3.400 16.700 7.200z"/>',
  imprevisti: '<path d="M9.500 2h5l-1 13h-3zM12 17a2.400 2.400 0 100 4.800 2.400 2.400 0 000-4.800z"/>',
  probabilita: '<path d="M12 2l2.200 6.300L21 6l-3.300 6L21 18l-6.800-2.300L12 22l-2.200-6.300L3 18l3.300-6L3 6l6.800 2.300z"/>',
  via: '<path d="M3 9h10V4l9 8-9 8v-5H3z"/>',
  nebbia: '<path d="M2 6h13v2H2zm15 0h5v2h-5zM5 11h17v2H5zM2 16h9v2H2zm11 0h8v2h-8z"/>',
  bar: '<path d="M5 3h14q.5 9-6 10.500V19h4v2H7v-2h4v-5.500Q4.500 12 5 3zm2 2q.2 5 5 6.500Q16.800 10 17 5z" fill-rule="evenodd"/>',
  chat: '<path d="M5 3h14q3 0 3 3v8q0 3-3 3h-6l-5 5v-5H5q-3 0-3-3V6q0-3 3-3zM7 8.500a1.500 1.500 0 100 3 1.500 1.500 0 000-3zm5 0a1.500 1.500 0 100 3 1.500 1.500 0 000-3zm5 0a1.500 1.500 0 100 3 1.500 1.500 0 000-3z" fill-rule="evenodd"/>',
  menu: '<path d="M4 4.500h16q1.200 0 1.200 1.500T20 7.500H4Q2.800 7.500 2.800 6T4 4.500zm0 6h16q1.200 0 1.200 1.500T20 13.500H4q-1.200 0-1.200-1.500T4 10.500zm0 6h16q1.200 0 1.200 1.500T20 19.500H4q-1.200 0-1.200-1.500T4 16.500z"/>',
  caigo: '<path d="M12 2L1.500 20.500h21zM7 13h10v1.600H7zm-1.500 3.200h13v1.600h-13zM9 9.800h6v1.600H9z" fill-rule="evenodd"/>'
};
const MAPPA = 772, puntoMappa = (lat, lon) => [Math.round((lon - 11.35) * 1160 + 60), Math.round((45.43 - lat) * 1650 + 20)];
const PARTICELLE = ['M-14-10L3-14 15-5 11 11-9 13z', 'M-12-13L12-11 14 6 1 14-15 8z', 'M-15-4L-3-14 14-8 12 12-11 11z'];
const SCRITTA = { destra: [20, 5, 'start'], sinistra: [-20, 5, 'end'], sopra: [0, -20, 'middle'], sotto: [0, 32, 'middle'] };
const FERROVIA = 'M-10 338L195 345 416 353 524 332 522 431 532 507 548 640M524 332L600 180 668-10';
const ADIGE = 'M-10 404C40 420 70 455 104 502S165 546 228 560 330 548 380 556 440 556 480 566 530 570 562 567 640 516 680 500 740 508 782 516';
const CANALI = ['M330 268Q350 330 340 402T430 480 560 480 772 420', 'M0 250Q90 260 150 300T256 384 300 480 396 550'];
// curve di livello dei Colli Euganei, dal basso in alto: nel gioco diventano gradini
const COLLI = [
  ['M392 150Q400 96 462 90T556 128 578 214 540 284 474 300 418 262 392 150z', '#b5df8c'], ['M412 160Q418 116 464 110T538 142 556 212 524 264 474 276 430 244 412 160z', '#9dd270'],
  ['M430 166Q438 134 468 132T506 158 494 196 452 206 430 166z', '#83c354'], ['M446 168Q452 150 468 150T488 166 478 184 454 186 446 168z', '#6ab03e'],
  ['M494 214Q508 198 526 206T536 236 512 254 492 240 494 214z', '#83c354'], ['M506 222Q516 214 524 220T522 236 508 238 506 222z', '#6ab03e'], ['M448 226Q460 216 472 224T474 250 456 252 448 226z', '#83c354']
];
const STRADE = 'M0 300L130 282 250 300 330 268M60 282L48 410M130 282L112 500M250 300L262 545M330 268L322 545M0 360L112 372 256 384 340 402 480 398M112 470L262 478 400 470 520 474M400 402L396 552M460 398L470 556M600 300L590 540M600 300L772 280M640 292L646 510M700 286L712 498M596 400L772 392M592 460L772 452M0 190L120 200 210 190M60 194L70 285M120 200L140 100M0 120L140 100M600 180L772 160M680 170L700 286M640 60L772 50M0 560L228 640 460 620 772 650';
const TESTI = '400 {}px Stretto', FORTE = '400 {}px Nero', INSEGNA = FORTE;

function svg(vista, interno) { const s = document.createElementNS(NS, 'svg'); s.setAttribute('viewBox', vista); s.innerHTML = interno; return s; }
async function immagine(s, lato) {
  s.setAttribute('width', lato); s.setAttribute('height', lato);
  const i = new Image(); i.src = 'data:image/svg+xml,' + encodeURIComponent(new XMLSerializer().serializeToString(s)); await i.decode(); return i;
}
const icona = (nome, colore, lato = 480) => { const s = svg('0 0 24 24', icone[nome]); s.setAttribute('fill', colore); return immagine(s, lato); };
function tela(larga, alta, nitida, disegna) {
  const c = document.createElement('canvas'), x = c.getContext('2d'); c.width = larga * nitida; c.height = alta * nitida;
  x.scale(nitida, nitida); disegna(x, larga, alta); return c.toDataURL('image/png');
}
/** Scrive un testo centrato, a capo tra le parole, con il corpo più grande che ci sta. */
function scrivi(x, testo, cx, cy, larga, alta, max, font = TESTI, riga = 1) {
  const parole = testo.split(' ');
  for (let corpo = max; ; corpo -= 1) {
    x.font = font.replace('{}', corpo);
    const righe = [];
    for (const p of parole) { const u = righe.at(-1); if (u !== undefined && x.measureText(u + ' ' + p).width <= larga) righe[righe.length - 1] = u + ' ' + p; else righe.push(p); }
    if (corpo > 18 && (righe.length * corpo * riga > alta || righe.some(r => x.measureText(r).width > larga))) continue;
    x.textAlign = 'center'; x.textBaseline = 'middle';
    const mezzo = x.measureText('H'), alza = (mezzo.actualBoundingBoxAscent - mezzo.actualBoundingBoxDescent) / 2;
    righe.forEach((r, i) => x.fillText(r, cx, alza + cy + (i - (righe.length - 1) / 2) * corpo * riga));
    return;
  }
}
const chiaro = c => { const [r, g, b] = [1, 3, 5].map(k => parseInt(c.slice(k, k + 2), 16)); return r * 0.3 + g * 0.59 + b * 0.11 > 150; };

/** Centro e misure della casella i, in caselle: gli angoli sono larghi una volta e mezza. */
function riquadro(i) {
  const lato = Math.floor(i / 10), k = i % 10, orizz = lato % 2 === 0, l = k === 0 ? 0.75 : k + 1;
  const [x, z] = [[12 - l, 11.25], [0.75, 12 - l], [l, 0.75], [11.25, l]][lato];
  return { x: x - 6, z: z - 6, w: k === 0 || !orizz ? 1.5 : 1, d: k === 0 || orizz ? 1.5 : 1, lato, angolo: k === 0 };
}
function iconaCasella(c) {
  if (c.tipo === 'societa') return /acqua/i.test(c.nome) ? 'acqua' : 'luce';
  if (c.tipo === 'tassa') return /bere/i.test(c.nome) ? 'bevuta' : 'conto';
  return { stazione: 'stazione', imprevisti: 'imprevisti', probabilita: 'probabilita', via: 'via', prigione: 'nebbia', parcheggio: 'bar', vaiInNebbia: 'caigo' }[c.tipo];
}

function casella(x, c, i, disegno) {
  const r = riquadro(i), m = 0.018, X = (r.x - r.w / 2 + 6 + m) * P, Y = (r.z - r.d / 2 + 6 + m) * P, W = (r.w - 2 * m) * P, H = (r.d - 2 * m) * P;
  x.fillStyle = { prigione: '#ffb45c', vaiInNebbia: '#bfe6fb', parcheggio: '#ffe45c', via: '#ffd9dc' }[c.tipo] || CARTA;
  x.fillRect(X, Y, W, H);
  if (c.gruppo) {
    const f = FASCIA * P, colore = DATI.gruppi[c.gruppo].colore;
    x.fillStyle = colore; x.fillRect(...[[X, Y, W, f], [X + W - f, Y, f, H], [X, Y + H - f, W, f], [X, Y, f, H]][r.lato]);
    x.fillStyle = K; x.fillRect(...[[X, Y + f, W, 5], [X + W - f - 5, Y, 5, H], [X, Y + H - f - 5, W, 5], [X + f, Y, 5, H]][r.lato]);
    const [nx, ny] = [[X + W / 2, Y + f / 2], [X + W - f / 2, Y + H / 2], [X + W / 2, Y + H - f / 2], [X + f / 2, Y + H / 2]][r.lato];
    x.fillStyle = chiaro(colore) ? K : '#fff'; scrivi(x, String(i), nx, ny + 3, f, f, 42, FORTE);
  }
  const prezzo = c.prezzo || c.importo, schei = prezzo + ' S';
  x.fillStyle = K;
  if (r.angolo) {
    if (c.tipo === 'via') {
      x.fillStyle = ROSSO; scrivi(x, 'VIA', X + W / 2, Y + H * 0.27, W * 0.9, H * 0.5, 104, INSEGNA);
      x.save(); x.translate(X + W / 2, Y + H * 0.63); x.scale(-1, 1); x.drawImage(disegno, -72, -72, 144, 144); x.restore(); x.fillStyle = K; scrivi(x, 'Ritira 200 S', X + W / 2, Y + H * 0.9, W * 0.9, 40, 36); return;
    }
    scrivi(x, c.tipo === 'prigione' ? c.motto : c.nome, X + W / 2, Y + H * 0.2, W * 0.86, H * 0.3, 46, FORTE);
    x.drawImage(disegno, X + W / 2 - 62, Y + H * 0.36, 124, 124);
    if (c.transito) scrivi(x, c.transito, X + W / 2, Y + H * 0.88, W * 0.9, 40, 38);
    return;
  }
  // zona libera: tolta la fascia verso il centro e il bordo esterno per il segno del padrone
  const f = (c.gruppo ? FASCIA : 0.08) * P, o = 0.2 * P, carta = !prezzo;
  const [zx, zy, zw, zh] = [[X, Y + f, W, H - f - o], [X + o, Y, W - f - o, H], [X, Y + o, W, H - f - o - (c.gruppo ? 0.12 * P : 0)], [X + f, Y, W - f - o, H]][r.lato];
  const cx = zx + zw / 2;
  if (r.lato === 2) {
    scrivi(x, c.nome, cx, zy + zh * (disegno ? 0.84 : 0.66), zw * 0.94, zh * (disegno ? 0.36 : 0.56), 48);
    if (disegno) { const g = carta ? 124 : 84; x.drawImage(disegno, cx - g / 2, zy + zh * (carta ? 0.08 : 0.24), g, g); }
    if (prezzo) scrivi(x, schei, cx, zy + zh * 0.11, zw, 44, 40, FORTE);
  } else if (r.lato === 0) {
    scrivi(x, c.nome, cx, zy + zh * (disegno ? 0.18 : 0.36), zw * 0.94, zh * (disegno ? 0.36 : 0.56), 48);
    if (disegno) { const g = carta ? 128 : 88; x.drawImage(disegno, cx - g / 2, zy + zh * 0.38, g, g); }
    if (prezzo) scrivi(x, schei, cx, zy + zh * 0.9, zw, 44, 40, FORTE);
  } else {
    scrivi(x, c.nome, cx, zy + zh * (disegno ? 0.22 : 0.34), zw * 0.89, zh * (disegno ? 0.42 : 0.56), 48);
    if (disegno) { const g = carta ? 104 : 80; x.drawImage(disegno, prezzo ? zx + zw * 0.08 : cx - g / 2, zy + zh * (carta ? 0.4 : 0.5), g, g); }
    if (prezzo) scrivi(x, schei, disegno ? zx + zw * 0.7 : cx, zy + zh * (disegno ? 0.7 : 0.82), zw, 44, 40, FORTE);
  }
}

const paesi = () => DATI.caselle.filter(c => c.mappa).map(c => ({ c, punto: puntoMappa(c.mappa[0], c.mappa[1]), scritta: SCRITTA[c.mappa[2]] || SCRITTA.destra }));
const disegnoMappa = () => svg(`0 0 ${MAPPA} ${MAPPA}`, `
  <path d="M0 0h772v772H0z" fill="${PRATO}"/><path fill="none" stroke="#f7fff0" stroke-width="2.4" d="${STRADE}"/>
  <path fill="none" stroke="${AZZURRO}" stroke-width="3.4" d="${CANALI.join('')}"/>
  <g stroke="#5b8f2c" stroke-width="1.300">${COLLI.map(([p, c]) => `<path d="${p}" fill="${c}"/>`).join('')}
    <path d="M132-10Q130 40 176 56T262 30 280-10z" fill="#b5df8c"/><path d="M156-10Q156 26 186 38T244 18 256-10z" fill="#9dd270"/><path d="M182-10Q184 14 204 18T234-10z" fill="#83c354"/></g>
  <g fill="none"><path d="${ADIGE}" stroke="${K}" stroke-width="17"/><path d="${ADIGE}" stroke="${AZZURRO}" stroke-width="14"/>
    <path d="${FERROVIA}" stroke="${K}" stroke-width="6"/><path d="${FERROVIA}" stroke="#fff" stroke-width="3" stroke-dasharray="11 11"/></g>
  <g stroke="${K}" stroke-width="1.700">${paesi().map(({ c, punto: [x, y] }, i) => `<path transform="translate(${x} ${y})" d="${PARTICELLE[i % 3]}" fill="${DATI.gruppi[c.gruppo].colore}"/>`).join('')}</g>
  <g fill="#fff" stroke="${K}" stroke-width="2.500">${[[195, 345], [416, 353], [524, 332], [532, 507]].map(([x, y]) => `<circle cx="${x}" cy="${y}" r="5"/>`).join('')}</g>`);

function centro(x, mappa) {
  const lato = 9 * P, u = lato / MAPPA;
  x.save(); x.translate(1.5 * P, 1.5 * P); x.beginPath(); x.rect(4, 4, lato - 8, lato - 8); x.clip();
  x.drawImage(mappa, 0, 0, lato, lato);
  x.textBaseline = 'alphabetic'; x.lineJoin = 'round';
  const nomi = [...paesi().map(({ c, punto: [a, b], scritta: [dx, dy, ancora] }) => [c.nome, a + dx, b + dy, ancora, K, 18, TESTI]),
    ['Colli Euganei', 522, 80, 'middle', '#3f6b17', 21, FORTE], ['Colli Berici', 118, 36, 'end', '#3f6b17', 21, FORTE], ['Adige', 614, 503, 'middle', '#0a66a8', 21, FORTE]];
  for (const [t, a, b, ancora, colore, corpo, font] of nomi) {
    x.font = font.replace('{}', corpo * u); x.textAlign = { start: 'left', middle: 'center', end: 'right' }[ancora];
    x.strokeStyle = PRATO; x.lineWidth = 5 * u; x.strokeText(t, a * u, b * u); x.fillStyle = colore; x.fillText(t, a * u, b * u);
  }
  x.fillStyle = PRATO; x.fillRect(0, 7 * P, lato, 2 * P); x.fillStyle = K; x.fillRect(0, 7 * P, lato, 6);
  // l'insegna
  const [a, b, w, h] = [2.0 * P, 7.33 * P, 5.0 * P, 1.05 * P];
  const lastra = (dx, dy, g, colore) => { x.fillStyle = colore; x.beginPath(); x.roundRect(a + dx - g, b + dy - g, w + 2 * g, h + 2 * g, 34 + g); x.fill(); };
  lastra(0, 12, 8, K); lastra(0, 0, 8, K); lastra(0, 0, 0, '#fff'); lastra(0, 0, -9, ROSSO);
  x.fillStyle = '#fff'; scrivi(x, 'BASSOPOLI', 4.5 * P, b + h / 2, w * 0.9, h, 190, INSEGNA);
  x.fillStyle = K; scrivi(x, 'Il gioco della Bassa padovana e vicentina', 4.5 * P, 8.68 * P, 5 * P, 60, 46);
  x.restore();
}

async function dorso(tipo, nome, colore) {
  const i = await icona(tipo, colore);
  return tela(300, 400, 2, (x, w, a) => {
    x.fillStyle = colore; x.fillRect(0, 0, w, a); x.strokeStyle = '#fff'; x.lineWidth = 7; x.beginPath(); x.roundRect(18, 18, w - 36, a - 36, 16); x.stroke();
    x.fillStyle = '#fff'; x.beginPath(); x.arc(w / 2, 158, 92, 0, 7); x.fill(); x.drawImage(i, w / 2 - 66, 92, 132, 132);
    x.fillStyle = K; scrivi(x, nome, w / 2, 316, w - 64, 60, 60, INSEGNA);
  });
}
/** L'impronta lasciata dal timbro, con l'inchiostro che non prende dappertutto. */
const impronta = () => tela(640, 256, 2, (x, w, a) => {
  x.strokeStyle = x.fillStyle = '#d8101c'; x.lineWidth = 15; x.beginPath(); x.roundRect(12, 12, w - 24, a - 24, 26); x.stroke();
  x.lineWidth = 4; x.beginPath(); x.roundRect(30, 30, w - 60, a - 60, 14); x.stroke();
  scrivi(x, 'VENDUTO', w / 2, a / 2, w - 84, a, 170, INSEGNA);
  let s = 7; const caso = () => (s = s * 16807 % 2147483647) / 2147483647;
  x.globalCompositeOperation = 'destination-out';
  for (let i = 0; i < 1500; i++) { x.globalAlpha = 0.2 + caso() * 0.5; x.beginPath(); x.arc(caso() * w, caso() * a, 0.5 + caso() ** 3 * 3.6, 0, 7); x.fill(); }
  x.globalAlpha = 0.22; for (let i = 0; i < 9; i++) { x.save(); x.translate(caso() * w, caso() * a); x.rotate(caso() * 3); x.scale(3.5, 1); x.beginPath(); x.arc(0, 0, 8 + caso() * 18, 0, 7); x.fill(); x.restore(); }
});

/** Le banconote: il numero sta anche nell'angolo a sinistra, che resta scoperto quando sono a ventaglio. */
const TAGLI = { 500: ['#f9b233', '#8a4b00'], 100: ['#f3e2b3', '#7a5a1e'], 50: ['#8fd0f2', '#0d4f7c'], 20: ['#a5dd94', '#1c6430'], 10: ['#ffe45c', '#7d6200'], 5: ['#f9a8c3', '#8f1f4b'], 1: ['#f5f4ef', '#4c5560'] };
function banconota(taglio, treno) {
  const [carta, tinta] = TAGLI[taglio];
  return tela(300, 158, 2, (x, w, a) => {
    x.beginPath(); x.roundRect(0, 0, w, a, 9); x.clip(); x.fillStyle = carta; x.fillRect(0, 0, w, a);
    x.save(); x.globalAlpha = 0.16; x.strokeStyle = tinta; x.lineWidth = 1; for (let i = 0; i < 46; i++) { x.beginPath(); x.ellipse(w / 2, a / 2, 20 + i * 5, 12 + i * 3, i * 0.13, 0, 7); x.stroke(); } x.restore();
    x.strokeStyle = tinta; x.lineWidth = 3; x.beginPath(); x.roundRect(1.5, 1.5, w - 3, a - 3, 8); x.stroke(); x.lineWidth = 2; x.beginPath(); x.roundRect(9, 9, w - 18, a - 18, 5); x.stroke();
    x.fillStyle = carta; x.beginPath(); x.ellipse(w / 2, a / 2, 66, 48, 0, 0, 7); x.fill(); x.lineWidth = 4; x.stroke(); x.lineWidth = 1.5; x.beginPath(); x.ellipse(w / 2, a / 2, 59, 41, 0, 0, 7); x.stroke();
    x.fillStyle = tinta; scrivi(x, String(taglio), w / 2, a / 2, 100, 70, 58, FORTE);
    for (const [cx, cy] of [[46, 32], [w - 46, 32], [46, a - 32], [w - 46, a - 32]]) scrivi(x, String(taglio), cx, cy, 62, 40, 33, FORTE);
    x.globalAlpha = 0.75; x.drawImage(treno[tinta], 32, a / 2 - 14, 28, 28); x.drawImage(treno[tinta], w - 60, a / 2 - 14, 28, 28); x.globalAlpha = 1;
    scrivi(x, 'Bassopoli', w / 2, 20, 90, 20, 18, TESTI); scrivi(x, 'Schei', w / 2, a - 19, 90, 20, 18, TESTI);
  });
}
/** Le etichette delle bottiglie-pedina. */
function etichette() {
  const e = (w, a, f) => tela(w, a, 2, f), cornice = (x, w, a, c, m = 10, l = 4) => { x.strokeStyle = c; x.lineWidth = l; x.strokeRect(m, m, w - 2 * m, a - 2 * m); };
  const birra = e(512, 220, (x, w, a) => { // gira tutto intorno alla lattina: il disegno c'è due volte
    x.fillStyle = '#12924a'; x.fillRect(0, 0, w, a); x.fillStyle = '#0b6b35'; x.fillRect(0, 0, w, 22); x.fillRect(0, a - 22, w, 22); x.fillStyle = '#ffd400'; x.fillRect(0, 22, w, 6); x.fillRect(0, a - 28, w, 6);
    for (const c of [128, 384]) { x.fillStyle = '#fff'; x.beginPath(); x.ellipse(c, a / 2, 112, 66, 0, 0, 7); x.fill(); x.fillStyle = ROSSO; scrivi(x, 'BIRRA', c, a / 2 - 8, 184, 80, 66, FORTE); x.fillStyle = K; scrivi(x, 'Della Bassa', c, a / 2 + 36, 150, 30, 24, TESTI); }
  });
  const vino = e(300, 260, (x, w, a) => { x.fillStyle = '#fff6df'; x.fillRect(0, 0, w, a); cornice(x, w, a, '#b08a3a'); x.fillStyle = '#7d1238';
    for (const [i, j] of [[0, 0], [1, 0], [2, 0], [0.5, 1], [1.5, 1], [1, 2]]) { x.beginPath(); x.arc(w / 2 - 20 + i * 20, 38 + j * 17, 10.5, 0, 7); x.fill(); }
    scrivi(x, 'VINO', w / 2, 138, 240, 90, 88, FORTE); x.fillStyle = K; scrivi(x, 'Rosso', w / 2, 194, 200, 40, 38, FORTE); scrivi(x, 'Colli Euganei', w / 2, 228, 230, 30, 28, TESTI); });
  const disaronno = e(300, 300, (x, w, a) => { x.fillStyle = '#e9b949'; x.fillRect(0, 0, w, a); cornice(x, w, a, '#5c2f00', 10, 6); cornice(x, w, a, '#5c2f00', 21, 2); x.fillStyle = '#4a2300';
    scrivi(x, 'Disaronno', w / 2, 136, 244, 80, 80, TESTI); scrivi(x, 'Originale', w / 2, 192, 200, 34, 32, FORTE); x.beginPath(); x.arc(w / 2, 66, 24, 0, 7); x.fill(); x.fillStyle = '#e9b949'; scrivi(x, 'D', w / 2, 67, 40, 40, 34, FORTE); x.fillStyle = '#4a2300'; scrivi(x, 'Amaretto', w / 2, 240, 190, 30, 28, TESTI); });
  const vodka = e(300, 260, (x, w, a) => { x.fillStyle = '#fff'; x.fillRect(0, 0, w, a); cornice(x, w, a, '#ff4d8d', 9, 6);
    x.save(); x.translate(w / 2, 66); x.fillStyle = '#e8173f'; x.beginPath(); x.moveTo(0, 44); x.bezierCurveTo(-48, 10, -42, -26, -16, -26); x.quadraticCurveTo(0, -30, 16, -26); x.bezierCurveTo(42, -26, 48, 10, 0, 44); x.fill();
    x.fillStyle = '#1e9e46'; for (const g of [-1, -0.45, 0.45, 1]) { x.save(); x.translate(0, -24); x.rotate(g); x.beginPath(); x.ellipse(0, -4, 6, 19, 0, 0, 7); x.fill(); x.restore(); }
    x.fillStyle = '#ffe45c'; for (const [i, j] of [[-15, -6], [0, -10], [15, -6], [-8, 8], [8, 8], [0, 24]]) { x.beginPath(); x.ellipse(i, j, 2.4, 3.8, 0, 0, 7); x.fill(); } x.restore();
    x.fillStyle = K; scrivi(x, 'VODKA', w / 2, 156, 250, 80, 82, FORTE); x.fillStyle = '#e0246a'; scrivi(x, 'Alla fragola', w / 2, 216, 240, 40, 42, TESTI); });
  const jack = e(300, 400, (x, w, a) => { x.fillStyle = '#121212'; x.fillRect(0, 0, w, a); cornice(x, w, a, '#fff', 12, 5); cornice(x, w, a, '#fff', 22, 1.5); x.fillStyle = '#fff';
    scrivi(x, 'JACK', w / 2, 82, 210, 80, 84, FORTE); scrivi(x, "DANIEL'S", w / 2, 148, 236, 70, 60, FORTE); x.beginPath(); x.ellipse(w / 2, 226, 64, 40, 0, 0, 7); x.strokeStyle = '#fff'; x.lineWidth = 3; x.stroke(); scrivi(x, 'N. 7', w / 2, 227, 100, 50, 46, FORTE);
    scrivi(x, 'Tennessee', w / 2, 302, 220, 50, 48, TESTI); scrivi(x, 'Whiskey', w / 2, 350, 220, 50, 40, FORTE); });
  return { birra, vino, disaronno, vodka, jack };
}

async function tutto() {
  await Promise.all(['400 40px Stretto', '400 40px Nero'].map(f => document.fonts.load(f)));
  const colori = { imprevisti: ARANCIO, probabilita: AZZURRO, via: ROSSO, conto: ROSSO, bevuta: ROSSO, caigo: ROSSO, acqua: '#0b8fe0', luce: '#f2b200' }, icone2 = {}, file = {};
  for (const n of Object.keys(icone)) { icone2[n] = await icona(n, colori[n] || K); const b = await icona(n, '#fff', 192); file[`icone/${n}.png`] = tela(192, 192, 1, x => x.drawImage(b, 0, 0, 192, 192)); }
  const mappa = await immagine(disegnoMappa(), 9 * P * 2);
  file['carta.png'] = tela(12 * P, 12 * P, 2, x => { x.fillStyle = K; x.fillRect(0, 0, 12 * P, 12 * P); centro(x, mappa); DATI.caselle.forEach((c, i) => casella(x, c, i, icone2[iconaCasella(c)])); });
  file['imprevisti.png'] = await dorso('imprevisti', 'Imprevisti', ARANCIO);
  file['probabilita.png'] = await dorso('probabilita', 'Probabilità', AZZURRO);
  file['venduto.png'] = impronta();
  const treno = {}; for (const [, t] of Object.values(TAGLI)) treno[t] = await icona('stazione', t, 96);
  for (const t of Object.keys(TAGLI)) file[`soldi/${t}.png`] = banconota(t, treno);
  for (const [n, d] of Object.entries(etichette())) file[`etichette/${n}.png`] = d;
  return { file, colli: COLLI.map(c => c[1]) };
}
