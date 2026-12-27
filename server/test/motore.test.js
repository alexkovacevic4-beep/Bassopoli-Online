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
  assert.equal(M.affitto(s, MASI, 7), 4);
  dai(s, 'a', CASTELBALDO);
  assert.equal(M.affitto(s, MASI, 7), 8);
  s = M.agisci(s, 'a', { tipo: 'passaTurno' });
  G(s, 'b').pos = 38;
  s = M.agisci(s, 'b', { tipo: 'tira' }, dadi(1, 2));
  assert.equal(G(s, 'b').soldi, 1692);
  assert.equal(G(s, 'a').soldi, 1648);
  sano(s);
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
  rifiuta(() => M.agisci(s, 'a', { tipo: 'costruisci', casella: BAONE, case: 1 }), /uniforme/);
  for (let k = 0; k < 4; k++) {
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
