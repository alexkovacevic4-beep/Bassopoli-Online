'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const M = require('../engine');
const { caselle, carte } = require('../data');
const caso = require('./caso');

/** Casuale pilotato: i dadi escono nell'ordine dato (valori 1..6). */
const dadi = (...v) => () => (v.length ? v.shift() - 1 : 0);
const idx = nome => caselle.findIndex(c => c.nome === nome);
const [MASI, CASTELBALDO, ESTE, BAONE, ARQUA] = ['Masi', 'Castelbaldo', 'Este', 'Baone', 'Arquà Petrarca'].map(idx);

function nuova(n = 3, opz = {}) {
  const s = M.creaPartita(Array.from({ length: n }, (_, i) => ({ id: 'abcdef'[i], nome: 'ABCDEF'[i], pedina: 'x' + i })), opz, caso(7));
  s.giocatori.sort((x, y) => x.id < y.id ? -1 : 1);
  s.turno = 0;
  return s;
}
const G = (s, id) => M.giocatore(s, id);
const dai = (s, id, ...cas) => cas.forEach(i => { s.proprieta[i].di = id; });
const prossimaCarta = (s, mazzo, id) => { s.mazzi[mazzo] = [id, ...s.mazzi[mazzo].filter(x => x !== id)]; };
const rifiuta = (fn, re) => assert.throws(fn, e => e instanceof M.ErroreRegola && re.test(e.message));
const sano = s => assert.deepEqual(M.verifica(s), []);

test('si parte con 1500 S, 40 caselle, 16 carte per mazzo', () => {
  const s = nuova(6);
  assert.ok(s.giocatori.every(g => g.soldi === 1500));
  assert.equal(caselle.length, 40);
  assert.equal(carte.imprevisti.length, 16);
  assert.equal(carte.probabilita.length, 16);
  sano(s);
});

test('acquisto e affitto; raddoppio con il gruppo completo senza case', () => {
  let s = nuova();
  G(s, 'a').pos = 38; // 38 + 3 = Masi, passando dal VIA
  s = M.agisci(s, 'a', { tipo: 'tira' }, dadi(1, 2));
  assert.equal(s.fase, 'compra');
  assert.equal(G(s, 'a').soldi, 1700);
  s = M.agisci(s, 'a', { tipo: 'compra' });
  assert.equal(G(s, 'a').soldi, 1640);
  assert.equal(M.affitto(s, MASI, 7), 2);
  dai(s, 'a', CASTELBALDO);
  assert.equal(M.affitto(s, MASI, 7), 4);
  s = M.agisci(s, 'a', { tipo: 'passaTurno' });
  G(s, 'b').pos = 38;
  s = M.agisci(s, 'b', { tipo: 'tira' }, dadi(1, 2));
  assert.equal(G(s, 'b').soldi, 1696);
  assert.equal(G(s, 'a').soldi, 1644);
  sano(s);
});

test('prezzi e affitti sono quelli del Monopoly originale', () => {
  const paesi = caselle.filter(c => c.tipo === 'paese');
  assert.deepEqual(paesi.map(c => c.prezzo), [60, 60, 100, 100, 120, 140, 140, 160, 180, 180, 200, 220, 220, 240, 260, 260, 280, 300, 300, 320, 350, 400]);
  assert.deepEqual(paesi.map(c => c.affitti[0]), [2, 4, 6, 6, 8, 10, 10, 12, 14, 14, 16, 18, 18, 20, 22, 22, 24, 26, 26, 28, 35, 50]);
  assert.deepEqual(paesi.map(c => c.affitti[5]), [250, 450, 550, 550, 600, 750, 750, 900, 950, 950, 1000, 1050, 1050, 1100, 1150, 1150, 1200, 1275, 1275, 1400, 1500, 2000]);
});

test('un doppio fa ritirare, il terzo manda in nebbia', () => {
  let s = nuova();
  G(s, 'a').pos = 16; // 16+4 = parcheggio
  s = M.agisci(s, 'a', { tipo: 'tira' }, dadi(2, 2));
  assert.equal(s.fase, 'tira');
  G(s, 'a').pos = 6; // +4 = transito
  s = M.agisci(s, 'a', { tipo: 'tira' }, dadi(2, 2));
  assert.equal(G(s, 'a').nebbia, false);
  s = M.agisci(s, 'a', { tipo: 'tira' }, dadi(5, 5));
  assert.equal(G(s, 'a').nebbia, true);
  assert.equal(G(s, 'a').pos, M.NEBBIA);
  assert.equal(s.fase, 'fine');
});

test('nebbia: doppio, pagamento, carta e terzo tentativo', () => {
  const base = nuova();
  Object.assign(G(base, 'a'), { nebbia: true, pos: M.NEBBIA });
  let s = M.agisci(base, 'a', { tipo: 'tira' }, dadi(5, 5));
  assert.equal(G(s, 'a').pos, 20);
  assert.equal(s.fase, 'fine', 'il doppio di uscita non fa ritirare');
  s = M.agisci(base, 'a', { tipo: 'pagaNebbia' });
  assert.equal(G(s, 'a').soldi, 1450);
  assert.equal(s.fase, 'tira');
  rifiuta(() => M.agisci(base, 'a', { tipo: 'usaCarta' }), /Non hai carte/);
  const c = structuredClone(base);
  c.mazzi.imprevisti = c.mazzi.imprevisti.filter(x => x !== 13);
  G(c, 'a').carte = [{ mazzo: 'imprevisti', id: 13 }];
  s = M.agisci(c, 'a', { tipo: 'usaCarta' });
  assert.equal(s.mazzi.imprevisti.at(-1), 13, 'la carta usata torna in fondo');
  sano(s);
  G(base, 'a').tentativi = 2;
  s = M.agisci(base, 'a', { tipo: 'tira' }, dadi(4, 6));
  assert.equal(G(s, 'a').soldi, 1450);
  assert.equal(G(s, 'a').pos, 20);
});

test('terzo tentativo senza soldi: prima si salda il debito, poi ci si muove', () => {
  const s0 = nuova();
  Object.assign(G(s0, 'a'), { nebbia: true, pos: M.NEBBIA, tentativi: 2, soldi: 10 });
  dai(s0, 'a', ESTE);
  let s = M.agisci(s0, 'a', { tipo: 'tira' }, dadi(4, 6));
  assert.equal(s.fase, 'debito');
  assert.equal(G(s, 'a').pos, M.NEBBIA);
  s = M.agisci(s, 'a', { tipo: 'ipoteca', casella: ESTE });
  assert.equal(G(s, 'a').soldi, 120);
  assert.equal(G(s, 'a').pos, 20);
  sano(s);
});

test('costruzione uniforme, capannone, scorte della banca', () => {
  let s = nuova();
  dai(s, 'a', BAONE);
  rifiuta(() => M.agisci(s, 'a', { tipo: 'costruisci', casella: BAONE }), /gruppo completo/);
  dai(s, 'a', ARQUA);
  G(s, 'a').soldi = 5000;
  s = M.agisci(s, 'a', { tipo: 'costruisci', casella: BAONE, case: 0 });
  rifiuta(() => M.agisci(s, 'a', { tipo: 'costruisci', casella: BAONE, case: 0 }), /Già fatto/);
  rifiuta(() => M.agisci(s, 'a', { tipo: 'costruisci', casella: BAONE, case: 1 }), /già costruito in questo turno/);
  s.costruite = [];
  rifiuta(() => M.agisci(s, 'a', { tipo: 'costruisci', casella: BAONE, case: 1 }), /uniforme/);
  for (let k = 0; k < 4; k++) {
    s.costruite = [];
    s = M.agisci(s, 'a', { tipo: 'costruisci', casella: ARQUA });
    s = M.agisci(s, 'a', { tipo: 'costruisci', casella: BAONE });
  }
  assert.equal(s.proprieta[BAONE].case, 5);
  assert.equal(s.proprieta[ARQUA].case, 4);
  assert.deepEqual(s.banca, { casette: 28, capannoni: 11 });
  assert.equal(M.affitto(s, BAONE, 7), 1500);
  rifiuta(() => M.agisci(s, 'a', { tipo: 'ipoteca', casella: ARQUA }), /edifici/);
  sano(s);
});

test('una casetta per paese a turno, anche con i doppi o rivendendola', () => {
  let s = nuova(2);
  dai(s, 'a', BAONE, ARQUA);
  G(s, 'a').soldi = 5000; G(s, 'a').pos = 16; G(s, 'b').pos = 16;
  s = M.agisci(s, 'a', { tipo: 'costruisci', casella: BAONE });
  assert.deepEqual(M.possibili(s, 'a').costruisci, [ARQUA]);
  s = M.agisci(s, 'a', { tipo: 'costruisci', casella: ARQUA });
  assert.deepEqual(M.possibili(s, 'a').costruisci, []);
  s = M.agisci(s, 'a', { tipo: 'vendi', casella: ARQUA });
  rifiuta(() => M.agisci(s, 'a', { tipo: 'costruisci', casella: ARQUA }), /già costruito/);
  s = M.agisci(s, 'a', { tipo: 'tira' }, dadi(2, 2)); // parcheggio, e il doppio non dà una casetta in più
  assert.equal(s.fase, 'tira');
  assert.deepEqual(M.possibili(s, 'a').costruisci, []);
  G(s, 'a').pos = 16;
  s = M.agisci(M.agisci(s, 'a', { tipo: 'tira' }, dadi(1, 3)), 'a', { tipo: 'passaTurno' });
  s = M.agisci(M.agisci(s, 'b', { tipo: 'tira' }, dadi(1, 3)), 'b', { tipo: 'passaTurno' });
  assert.deepEqual(M.possibili(s, 'a').costruisci, [ARQUA]); // al turno dopo si riparte, sempre in modo uniforme
  delete s.costruite; // partita salvata prima di questa regola
  s = M.agisci(s, 'a', { tipo: 'costruisci', casella: ARQUA });
  assert.deepEqual(s.costruite, [ARQUA]);
  sano(s);
});

test('mikado: chi ha il più lungo comincia, poi gli altri in ordine', () => {
  let s = nuova(4, { mikado: true });
  assert.equal(s.fase, 'mikado');
  assert.deepEqual([...s.mikado.bastoni].sort(), [1, 2, 3, 4, 5, 6]);
  assert.deepEqual(M.attesi(s), ['a', 'b', 'c', 'd']);
  assert.deepEqual(M.pubblico(s).mikado, { quanti: 6, scelte: {} }); // le lunghezze restano segrete
  assert.equal(M.possibili(s, 'a').scambia, false);
  assert.equal(M.possibili(s, 'a').arrenditi, false);
  rifiuta(() => M.agisci(s, 'a', { tipo: 'tira' }, dadi(1, 2)), /non si può/);
  rifiuta(() => M.agisci(s, 'a', { tipo: 'arrenditi' }), /aspetta/);
  sano(s);
  const lungo = k => s.mikado.bastoni.indexOf(k), [due, cinque, sei, uno] = [2, 5, 6, 1].map(lungo);
  s = M.agisci(s, 'a', { tipo: 'mikado', bastone: due });
  rifiuta(() => M.agisci(s, 'b', { tipo: 'mikado', bastone: due }), /soffiato/);
  rifiuta(() => M.agisci(s, 'a', { tipo: 'mikado', bastone: sei }), /già pescato/);
  for (const x of [-1, 6, 1.5, '1', undefined]) rifiuta(() => M.agisci(s, 'b', { tipo: 'mikado', bastone: x }), /Scegli/);
  s = M.agisci(s, 'b', { tipo: 'mikado', bastone: cinque });
  s = M.agisci(s, 'd', { tipo: 'mikado', bastone: uno });
  assert.deepEqual(M.attesi(s), ['c']);
  sano(s);
  s = M.agisci(s, 'c', { tipo: 'mikado', bastone: sei });
  assert.equal(s.fase, 'tira');
  assert.equal(s.mikado, null);
  assert.deepEqual(s.giocatori.map(g => g.id), ['c', 'b', 'a', 'd']);
  assert.equal(M.corrente(s).id, 'c');
  assert.deepEqual(s.eventi.find(e => e.tipo === 'mikado').ordine[0], { chi: 'c', bastone: sei });
  rifiuta(() => M.agisci(s, 'a', { tipo: 'mikado', bastone: 0 }), /già stati pescati/);
  sano(s);
});

test('mikado: finito il tempo, chi manca ne prende uno a caso', () => {
  let s = nuova(6, { mikado: true });
  s = M.agisci(s, 'c', { tipo: 'mikado', bastone: 0 });
  s = M.scadeMikado(s, caso(3));
  assert.equal(s.fase, 'tira');
  const scelti = s.eventi.find(e => e.tipo === 'mikado').ordine.map(o => o.bastone);
  assert.equal(new Set(scelti).size, 6);
  assert.equal(M.scadeMikado(s, caso(3)), s);
  sano(s);
});

test('bancarotta per scelta: soldi persi, proprietà libere e senza aste', () => {
  let s = nuova(3);
  dai(s, 'a', BAONE, ARQUA, MASI); dai(s, 'b', ESTE);
  G(s, 'a').soldi = 5000;
  s = M.agisci(s, 'a', { tipo: 'costruisci', casella: BAONE });
  s = M.agisci(s, 'a', { tipo: 'ipoteca', casella: MASI });
  s = M.agisci(s, 'a', { tipo: 'proponi', a: 'b', offre: { soldi: 10 }, chiede: { caselle: [ESTE] } });
  assert.equal(M.possibili(s, 'a').arrenditi, true);
  s = M.agisci(s, 'a', { tipo: 'arrenditi' });
  assert.equal(G(s, 'a').fallito, true);
  assert.equal(G(s, 'a').soldi, 0);
  for (const i of [BAONE, ARQUA, MASI]) assert.deepEqual(s.proprieta[i], { di: null, case: 0, ipotecata: false });
  assert.equal(s.asta, null);
  assert.deepEqual(s.scambi, []);
  assert.equal(M.corrente(s).id, 'b');
  assert.equal(s.fase, 'tira');
  rifiuta(() => M.agisci(s, 'a', { tipo: 'arrenditi' }), /Sei in bancarotta/);
  sano(s);
});

test('bancarotta per scelta fuori turno: gli altri continuano da dove erano', () => {
  let s = nuova(3);
  G(s, 'a').pos = 0;
  s = M.agisci(s, 'a', { tipo: 'tira' }, dadi(1, 2)); // a sta decidendo se comprare Castelbaldo
  const passo = s.passo;
  s = M.agisci(s, 'c', { tipo: 'arrenditi' });
  assert.equal(s.fase, 'compra'); assert.equal(s.passo, passo);
  s = M.agisci(s, 'a', { tipo: 'compra' });
  assert.equal(s.proprieta[CASTELBALDO].di, 'a');
  sano(s);
  s = M.agisci(s, 'b', { tipo: 'arrenditi' }); // resta uno solo
  assert.equal(s.fase, 'finita'); assert.equal(s.vincitore, 'a');
});

test('bancarotta per scelta con un debito: tutto a chi si doveva pagare; se si arrende lui, il debito sparisce', () => {
  let s = nuova(3);
  dai(s, 'b', BAONE, ARQUA); s.proprieta[ARQUA].case = 5; s.proprieta[BAONE].case = 5; s.banca.capannoni -= 2;
  dai(s, 'a', MASI);
  Object.assign(G(s, 'a'), { pos: ARQUA - 3, soldi: 1990 });
  s = M.agisci(s, 'a', { tipo: 'tira' }, dadi(1, 2));
  assert.equal(s.fase, 'debito');
  const ceduto = M.agisci(s, 'a', { tipo: 'arrenditi' });
  assert.equal(ceduto.proprieta[MASI].di, 'b');
  assert.equal(G(ceduto, 'b').soldi, 1500 + 1990);
  assert.equal(M.corrente(ceduto).id, 'b');
  sano(ceduto);
  const condonato = M.agisci(s, 'b', { tipo: 'arrenditi' });
  assert.equal(condonato.fase, 'fine');
  assert.equal(G(condonato, 'a').soldi, 1990);
  sano(condonato);
  const terzo = M.agisci(s, 'c', { tipo: 'arrenditi' });
  assert.equal(terzo.fase, 'debito'); assert.equal(terzo.passo, s.passo);
  sano(terzo);
});

test('bancarotta per scelta mentre si legge una carta da tenere: la carta torna nel mazzo', () => {
  let s = nuova(3);
  prossimaCarta(s, 'imprevisti', 13);
  G(s, 'a').pos = 4;
  s = M.agisci(s, 'a', { tipo: 'tira' }, dadi(1, 2));
  assert.equal(s.fase, 'carta');
  s = M.agisci(s, 'a', { tipo: 'arrenditi' });
  assert.equal(s.carta, null);
  assert.equal(M.corrente(s).id, 'b');
  sano(s);
});

test('capannone senza casette in banca: si vende tutto il gruppo', () => {
  let s = nuova();
  dai(s, 'a', MASI, CASTELBALDO);
  s.proprieta[MASI].case = s.proprieta[CASTELBALDO].case = 5;
  s.banca = { casette: 3, capannoni: 10 };
  rifiuta(() => M.agisci(s, 'a', { tipo: 'vendi', casella: MASI }), /vendi tutto il gruppo/);
  s = M.agisci(s, 'a', { tipo: 'svuotaGruppo', casella: MASI });
  assert.deepEqual(s.banca, { casette: 3, capannoni: 12 });
  assert.equal(G(s, 'a').soldi, 1500 + 250);
});

test('stazioni 25/50/100/200 e società 4x/10x', () => {
  const s = nuova(), st = [5, 15, 25, 35];
  [25, 50, 100, 200].forEach((v, k) => { dai(s, 'a', st[k]); assert.equal(M.affitto(s, 5, 7), v); });
  dai(s, 'b', 12); assert.equal(M.affitto(s, 12, 9), 36);
  dai(s, 'b', 28); assert.equal(M.affitto(s, 12, 9), 90);
});

test('ipoteca a metà prezzo, riscatto +10%, niente affitto nel frattempo', () => {
  let s = nuova();
  dai(s, 'a', ESTE);
  s = M.agisci(s, 'a', { tipo: 'ipoteca', casella: ESTE });
  assert.equal(G(s, 'a').soldi, 1660);
  assert.equal(M.affitto(s, ESTE, 7), 0);
  s = M.agisci(s, 'a', { tipo: 'riscatta', casella: ESTE });
  assert.equal(G(s, 'a').soldi, 1660 - 176);
});

test('asta: rilancio minimo, offerta superata, ritiro, scadenza', () => {
  const base = nuova();
  G(base, 'a').pos = 38;
  let s = M.agisci(M.agisci(base, 'a', { tipo: 'tira' }, dadi(1, 2)), 'a', { tipo: 'rifiuta' });
  assert.equal(s.fase, 'asta');
  s = M.agisci(s, 'b', { tipo: 'offri', quanto: 10, asta: s.asta.id });
  rifiuta(() => M.agisci(s, 'c', { tipo: 'offri', quanto: 10, asta: s.asta.id }), /preceduto/);
  rifiuta(() => M.agisci(s, 'c', { tipo: 'offri', quanto: 99999, asta: s.asta.id }), /schei/);
  rifiuta(() => M.agisci(s, 'b', { tipo: 'offri', quanto: 50, asta: s.asta.id }), /già tua/);
  const scaduta = M.scadeAsta(s, s.asta.id);
  assert.equal(scaduta.proprieta[MASI].di, 'b');
  s = M.agisci(s, 'c', { tipo: 'offri', quanto: 30, asta: s.asta.id });
  s = M.agisci(s, 'a', { tipo: 'fermati', asta: s.asta.id });
  s = M.agisci(s, 'b', { tipo: 'fermati', asta: s.asta.id });
  assert.equal(s.proprieta[MASI].di, 'c');
  assert.equal(G(s, 'c').soldi, 1470);
  assert.equal(s.fase, 'fine');
  sano(s);
});

test('senza aste: chi non compra passa oltre e la casella resta libera', () => {
  let s = nuova(3, { senzaAste: true });
  s = M.agisci(M.agisci(s, 'a', { tipo: 'tira' }, dadi(1, 2)), 'a', { tipo: 'rifiuta' });
  assert.equal(s.asta, null); assert.equal(s.fase, 'fine');
  assert.equal(s.proprieta[CASTELBALDO].di, null); assert.equal(G(s, 'a').soldi, 1500);
  s = M.agisci(s, 'a', { tipo: 'passaTurno' });
  assert.equal(M.agisci(s, 'b', { tipo: 'tira' }, dadi(1, 2)).fase, 'compra', 'chi ci passa dopo la può comprare');
  // anche fallendo verso la banca non parte nessuna asta
  s = nuova(3, { senzaAste: true });
  dai(s, 'a', MASI); s.proprieta[MASI].ipotecata = true; G(s, 'a').soldi = 10; G(s, 'a').pos = 1;
  s = M.agisci(M.agisci(s, 'a', { tipo: 'tira' }, dadi(1, 2)), 'a', { tipo: 'bancarotta' });
  assert.ok(G(s, 'a').fallito); assert.equal(s.asta, null); assert.deepEqual(s.proprieta[MASI], { di: null, case: 0, ipotecata: false });
  sano(s);
});
test('bancarotta verso un giocatore: passa tutto al creditore', () => {
  let s = nuova();
  dai(s, 'b', BAONE, ARQUA); s.proprieta[BAONE].case = s.proprieta[ARQUA].case = 5; s.banca.capannoni = 10;
  dai(s, 'a', ESTE); s.proprieta[ESTE].ipotecata = true;
  Object.assign(G(s, 'a'), { pos: 34, soldi: 90 });
  s = M.agisci(s, 'a', { tipo: 'tira' }, dadi(1, 2));
  assert.equal(s.fase, 'debito');
  rifiuta(() => M.agisci(s, 'a', { tipo: 'racimola' }), /Neanche/);
  s = M.agisci(s, 'a', { tipo: 'bancarotta' });
  assert.equal(s.proprieta[ESTE].di, 'b');
  assert.equal(s.proprieta[ESTE].ipotecata, true);
  assert.equal(G(s, 'b').soldi, 1590);
  assert.equal(M.corrente(s).id, 'b');
  sano(s);
});

test('bancarotta verso la banca: tutto all\'asta; non si fallisce se si può pagare', () => {
  let s = nuova();
  dai(s, 'a', MASI, CASTELBALDO);
  Object.assign(G(s, 'a'), { pos: 1, soldi: 150 });
  const ricco = M.agisci(s, 'a', { tipo: 'tira' }, dadi(1, 2));
  assert.equal(ricco.fase, 'debito');
  rifiuta(() => M.agisci(ricco, 'a', { tipo: 'bancarotta' }), /ancora pagare/);
  const salvo = M.agisci(ricco, 'a', { tipo: 'racimola' });
  assert.equal(G(salvo, 'a').soldi, 10);
  G(s, 'a').soldi = 20;
  s = M.agisci(M.agisci(s, 'a', { tipo: 'tira' }, dadi(1, 2)), 'a', { tipo: 'bancarotta' });
  assert.equal(s.fase, 'asta');
  assert.equal(s.proprieta[MASI].di, null);
  s = M.scadeAsta(s, s.asta.id);
  assert.equal(s.asta.casella, CASTELBALDO);
  s = M.scadeAsta(s, s.asta.id);
  assert.equal(M.corrente(s).id, 'b');
  sano(s);
});

test('vince l\'ultimo rimasto', () => {
  let s = nuova(2);
  Object.assign(G(s, 'a'), { pos: 1, soldi: 20 });
  s = M.agisci(M.agisci(s, 'a', { tipo: 'tira' }, dadi(1, 2)), 'a', { tipo: 'bancarotta' });
  assert.equal(s.fase, 'finita');
  assert.equal(s.vincitore, 'b');
});

test('partita veloce: dopo N giri vince il più ricco', () => {
  let s = nuova(2, { giri: 1 });
  G(s, 'b').soldi = 3000;
  G(s, 'a').pos = 16; G(s, 'b').pos = 17;
  s = M.agisci(M.agisci(s, 'a', { tipo: 'tira' }, dadi(1, 3)), 'a', { tipo: 'passaTurno' });
  s = M.agisci(M.agisci(s, 'b', { tipo: 'tira' }, dadi(1, 2)), 'b', { tipo: 'passaTurno' });
  assert.equal(s.fase, 'finita');
  assert.equal(s.vincitore, 'b');
});

test('il rilancio a una proposta appena scaduta parte come proposta nuova', () => {
  let s = nuova(2);
  dai(s, 'a', MASI); dai(s, 'b', BAONE);
  s = M.agisci(s, 'a', { tipo: 'proponi', a: 'b', offre: { caselle: [MASI] }, chiede: { caselle: [BAONE] } });
  const id = s.scambi[0].id, rilancio = { tipo: 'controproponi', scambio: id, offre: { caselle: [BAONE] }, chiede: { caselle: [MASI], soldi: 50 } };
  s = M.agisci(s, 'a', { tipo: 'rifiutaScambio', scambio: id });
  rifiuta(() => M.agisci(s, 'b', rilancio), /non c'è più/);
  rifiuta(() => M.agisci(s, 'b', { ...rilancio, a: 'b' }), /non si può scambiare/);
  s = M.agisci(s, 'b', { ...rilancio, a: 'a' });
  assert.deepEqual(s.scambi.map(t => [t.da, t.a, t.chiede.soldi]), [['b', 'a', 50]]);
  sano(s);
});

test('scambi: accetta, controproposta, carte, gruppo edificato', () => {
  let s = nuova();
  dai(s, 'a', MASI); dai(s, 'b', CASTELBALDO);
  s.mazzi.imprevisti = s.mazzi.imprevisti.filter(x => x !== 13);
  s.mazzi.probabilita = s.mazzi.probabilita.filter(x => x !== 11);
  G(s, 'a').carte = [{ mazzo: 'imprevisti', id: 13 }];
  G(s, 'b').carte = [{ mazzo: 'probabilita', id: 11 }];
  s = M.agisci(s, 'a', { tipo: 'proponi', a: 'b', offre: { soldi: 100 }, chiede: { caselle: [CASTELBALDO] } });
  rifiuta(() => M.agisci(s, 'c', { tipo: 'accetta', scambio: s.scambi[0].id }), /non è per te/);
  s = M.agisci(s, 'b', { tipo: 'controproponi', scambio: s.scambi[0].id, offre: { caselle: [CASTELBALDO], carte: 1 }, chiede: { soldi: 150, carte: 1 } });
  assert.equal(s.scambi.length, 1);
  s = M.agisci(s, 'a', { tipo: 'accetta', scambio: s.scambi[0].id });
  assert.equal(s.proprieta[CASTELBALDO].di, 'a');
  assert.equal(G(s, 'b').soldi, 1650);
  assert.deepEqual(G(s, 'a').carte, [{ mazzo: 'probabilita', id: 11 }]);
  assert.deepEqual(G(s, 'b').carte, [{ mazzo: 'imprevisti', id: 13 }]);
  sano(s);
  s = M.agisci(s, 'a', { tipo: 'costruisci', casella: MASI });
  rifiuta(() => M.agisci(s, 'b', { tipo: 'proponi', a: 'a', offre: { soldi: 10 }, chiede: { caselle: [CASTELBALDO] } }), /edifici/);
  for (const brutto of [{ soldi: -5 }, { soldi: 1.5 }, { caselle: ['1'] }, { caselle: [0] }, { soldi: '10' }]) {
    rifiuta(() => M.agisci(s, 'c', { tipo: 'proponi', a: 'a', offre: brutto, chiede: { soldi: 1 } }), /non valido/);
  }
});

test('ogni carta fa quello che dice', () => {
  const pesca = (mazzo, id, prep) => {
    const s = nuova();
    G(s, 'a').pos = mazzo === 'imprevisti' ? 19 : 14; // +3 = Imprevisti 22 / Probabilità 17
    prossimaCarta(s, mazzo, id);
    if (prep) prep(s);
    const p = M.agisci(s, 'a', { tipo: 'tira' }, dadi(1, 2));
    assert.equal(p.fase, 'carta');
    const f = M.agisci(p, 'a', { tipo: 'leggiCarta' });
    sano(f);
    return f;
  };
  const soldi = { imprevisti: { 1: -50, 3: -60, 4: -40, 5: -80, 6: -40, 7: 0, 11: 50, 12: 100, 14: 70 },
    probabilita: { 0: 100, 1: 50, 2: 20, 3: 20, 4: 45, 5: -100, 6: -50, 7: 50, 8: 25, 9: -30, 10: -30, 12: 0, 14: 10 } };
  for (const [m, l] of Object.entries(soldi)) for (const [id, v] of Object.entries(l)) {
    assert.equal(G(pesca(m, +id), 'a').soldi, 1500 + v, `${m} ${id}`);
  }
  assert.equal(G(pesca('imprevisti', 0), 'a').pos, 19);
  assert.equal(G(pesca('imprevisti', 2), 'a').nebbia, true);
  assert.equal(G(pesca('probabilita', 15), 'a').nebbia, true);
  assert.equal(G(pesca('imprevisti', 8), 'a').pos, 31);
  assert.equal(G(pesca('imprevisti', 9), 'a').pos, 39);
  for (const [m, id] of [['imprevisti', 15], ['probabilita', 13]]) {
    const s = pesca(m, id);
    assert.equal(G(s, 'a').pos, 0);
    assert.equal(G(s, 'a').soldi, 1700);
  }
  assert.equal(G(pesca('imprevisti', 13), 'a').carte.length, 1);
  assert.equal(G(pesca('probabilita', 11), 'a').carte.length, 1);
  const st = pesca('imprevisti', 10, s => dai(s, 'b', 25));
  assert.equal(G(st, 'a').pos, 25);
  assert.equal(G(st, 'b').soldi, 1550, 'affitto doppio in stazione');
  const con = s => { dai(s, 'a', MASI, CASTELBALDO); s.proprieta[MASI].case = 5; s.proprieta[CASTELBALDO].case = 4; s.banca = { casette: 28, capannoni: 11 }; };
  assert.equal(G(pesca('imprevisti', 7, con), 'a').soldi, 1500 - 200);
  assert.equal(G(pesca('probabilita', 12, con), 'a').soldi, 1500 - 275);
});

test('compleanno: chi non può pagare fa il debito al posto del giocatore di turno', () => {
  let s = nuova();
  G(s, 'a').pos = 14; prossimaCarta(s, 'probabilita', 2);
  G(s, 'b').soldi = 5; dai(s, 'b', MASI);
  s = M.agisci(M.agisci(s, 'a', { tipo: 'tira' }, dadi(1, 2)), 'a', { tipo: 'leggiCarta' });
  assert.deepEqual(M.attesi(s), ['b']);
  s = M.agisci(s, 'b', { tipo: 'racimola' });
  assert.equal(G(s, 'a').soldi, 1520);
  assert.equal(s.fase, 'fine');
});

test('azioni fuori turno, ripetute o inventate non cambiano lo stato', () => {
  const s = nuova(), prima = JSON.stringify(s);
  rifiuta(() => M.agisci(s, 'b', { tipo: 'tira' }, dadi(1, 2)), /turno/);
  rifiuta(() => M.agisci(s, 'a', { tipo: 'tira', passo: s.passo - 1 }, dadi(1, 2)), /Già fatto/);
  rifiuta(() => M.agisci(s, 'a', { tipo: 'constructor' }), /sconosciuta/);
  rifiuta(() => M.agisci(s, 'a', { tipo: '__proto__' }), /sconosciuta/);
  rifiuta(() => M.agisci(s, 'z', { tipo: 'tira' }), /Non sei/);
  for (const casella of [undefined, null, -1, 40, 'x', 0, 1.5]) rifiuta(() => M.agisci(s, 'a', { tipo: 'ipoteca', casella }), /./);
  assert.equal(JSON.stringify(s), prima);
});

test('lo stato pubblico non rivela l\'ordine dei mazzi', () => {
  const p = M.pubblico(nuova());
  assert.deepEqual(p.mazzi, { imprevisti: 16, probabilita: 16 });
});
