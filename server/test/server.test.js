'use strict';
const { describe, test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('fs');
const os = require('os');
const path = require('path');
const WebSocket = require('ws');
const { avvia } = require('../server');
const M = require('../engine');
const bot = require('../bot');
const caso = require('./caso');

const dormi = ms => new Promise(r => setTimeout(r, ms));
const cartellaNuova = () => fs.mkdtempSync(path.join(os.tmpdir(), 'bassopoli-'));
const LENTI = { assenza: 60000, capoAssente: 60000, asta: 20000, bot: 0.02, mikado: 0 };

/** Un telefono finto. */
class Telefono {
  constructor(srv) {
    this.arrivati = []; this.stato = null;
    this.ws = new WebSocket(`ws://127.0.0.1:${srv.porta}`);
    this.ws.on('message', d => {
      const m = JSON.parse(d);
      if (m.t === 'stanza') this.stato = m;
      if (m.t === 'benvenuto') Object.assign(this, { token: m.token, id: m.id, codice: m.codice });
      this.arrivati.push(m);
      if (this.quando) this.quando(m);
    });
    this.aperto = new Promise((ok, ko) => { this.ws.on('open', ok); this.ws.on('error', ko); });
  }
  manda(m) { this.ws.send(JSON.stringify(m)); }
  azione(a) { this.manda({ t: 'azione', azione: { passo: this.stato.partita.passo, ...a } }); }
  async finche(cond, cosa = 'condizione', ms = 5000) {
    const fine = Date.now() + ms;
    for (;;) {
      const r = cond();
      if (r) return r;
      if (Date.now() > fine) assert.fail(`Attesa scaduta: ${cosa}`);
      await dormi(5);
    }
  }
  errore(codice) { return this.finche(() => this.arrivati.find(m => m.t === 'errore' && (!codice || m.codice === codice)), 'errore ' + codice); }
  chiudi() { this.ws.terminate(); }
}
async function stanza(srv, n) {
  const pedine = ['birra', 'spritz', 'jack', 'vodka', 'vino', 'disaronno'], tel = [];
  for (let i = 0; i < n; i++) {
    const t = new Telefono(srv);
    await t.aperto;
    t.manda(i ? { t: 'entra', codice: tel[0].codice, nome: 'Tel' + i, pedina: pedine[i] } : { t: 'crea', nome: 'Capo', pedina: pedine[0] });
    await t.finche(() => t.token && t.stato, 'ingresso');
    tel.push(t);
  }
  return tel;
}
async function comincia(tel) {
  tel[0].manda({ t: 'avvia' });
  await Promise.all(tel.map(t => t.finche(() => t.stato && t.stato.partita, 'avvio')));
}
const con = (tempi, fn) => async () => {
  const cartella = cartellaNuova();
  const srv = await avvia({ porta: 0, host: '127.0.0.1', cartella, tempi: { ...LENTI, ...tempi } });
  try { await fn(srv, cartella); } finally { await srv.chiudi(); fs.rmSync(cartella, { recursive: true, force: true }); }
};
/** Modifica a mano la partita sul server e la rimanda a tutti, per preparare una situazione. */
async function prepara(srv, tel, fn) {
  const st = srv.stanze.get(tel[0].codice), s = structuredClone(st.partita);
  fn(s);
  s.versioneStato += 1000;
  st.partita = s;
  tel[0].manda({ t: 'rientra', codice: st.codice, token: tel[0].token });
  await Promise.all(tel.map(t => t.finche(() => t.stato.partita.versioneStato >= s.versioneStato, 'preparazione')));
  return st;
}

describe('server', { concurrency: true }, () => {
  test('ingresso: codice, pedine uniche, stanza piena, token segreto', con({}, async srv => {
    const tel = await stanza(srv, 3);
    assert.match(tel[0].codice, /^[A-Z]{4}$/);
    const x = new Telefono(srv); await x.aperto;
    x.manda({ t: 'entra', codice: 'ZZZZ', nome: 'X', pedina: 'vino' }); await x.errore('stanza');
    x.manda({ t: 'entra', codice: tel[0].codice, nome: 'X', pedina: 'spritz' }); await x.errore('pedina');
    x.manda({ t: 'entra', codice: tel[0].codice, nome: 'capo', pedina: 'vino' }); await x.errore('nome');
    tel[1].manda({ t: 'aggiungiBot' }); await tel[1].errore('capo');
    for (let i = 0; i < 3; i++) tel[0].manda({ t: 'aggiungiBot' });
    await tel[0].finche(() => tel[0].stato.giocatori.length === 6);
    assert.equal(new Set(tel[0].stato.giocatori.map(g => g.pedina)).size, 6);
    x.manda({ t: 'entra', codice: tel[0].codice, nome: 'X', pedina: 'vino' }); await x.errore('piena');
    for (const t of tel) {
      const altrui = tel.filter(y => y !== t).map(y => y.token), testo = JSON.stringify(t.arrivati);
      assert.ok(altrui.every(k => !testo.includes(k)), 'un token è arrivato al telefono sbagliato');
      assert.ok(!testo.includes('impronta'));
    }
    x.manda({ t: 'rientra', codice: tel[0].codice, token: 'inventato' }); await x.errore('token');
  }));

  test('due ingressi nello stesso istante con la stessa pedina: ne passa uno', con({}, async srv => {
    const [capo] = await stanza(srv, 1), a = new Telefono(srv), b = new Telefono(srv);
    await Promise.all([a.aperto, b.aperto]);
    a.manda({ t: 'entra', codice: capo.codice, nome: 'A', pedina: 'vino' });
    b.manda({ t: 'entra', codice: capo.codice, nome: 'B', pedina: 'vino' });
    await capo.finche(() => (a.token || b.token) && [...a.arrivati, ...b.arrivati].some(m => m.t === 'errore'));
    assert.equal(!!a.token + !!b.token, 1);
  }));

  test('azioni fuori turno e doppi tocchi', con({}, async srv => {
    const tel = await stanza(srv, 3); await comincia(tel);
    const st = await prepara(srv, tel, s => { s.giocatori[s.turno].pos = 16; });
    const chi = tel.find(t => t.id === M.corrente(st.partita).id), altro = tel.find(t => t !== chi);
    altro.azione({ tipo: 'tira' }); await altro.errore('turno');
    chi.manda({ t: 'azione', azione: { tipo: 'tira' } }); await chi.errore('richiesta');
    assert.equal(st.partita.dadi, null);
    const prima = st.partita.versioneStato;
    for (let i = 0; i < 5; i++) chi.azione({ tipo: 'tira' });
    await chi.finche(() => chi.arrivati.filter(m => m.t === 'errore' && m.codice === 'vecchia').length === 4, 'doppi tocchi scartati');
    assert.equal(st.partita.versioneStato, prima + 1, 'un solo tiro');
  }));

  test('rilanci simultanei: vince il primo, l\'altro viene avvisato', con({ asta: 3000, rilancio: 300 }, async srv => {
    const tel = await stanza(srv, 3); await comincia(tel);
    const st = await prepara(srv, tel, s => { const g = s.giocatori[s.turno]; g.pos = 1; s.fase = 'compra'; s.passo++; });
    tel.find(t => t.id === M.corrente(st.partita).id).azione({ tipo: 'rifiuta' });
    await Promise.all(tel.map(t => t.finche(() => t.stato.partita.asta)));
    assert.ok(tel[1].stato.astaMs > 0);
    const asta = st.partita.asta.id;
    tel.forEach(t => t.azione({ tipo: 'offri', quanto: 50, asta }));
    const superati = () => tel.filter(t => t.arrivati.some(m => m.codice === 'superata')).length;
    await tel[0].finche(() => superati() === 2, 'due offerte superate');
    assert.equal(st.partita.asta.offerta, 50);
    const leader = st.partita.asta.leader;
    await tel[0].finche(() => !tel[0].stato.partita.asta, 'fine del conto alla rovescia', 8000);
    assert.equal(st.partita.proprieta[1].di, leader);
    assert.equal(M.giocatore(st.partita, leader).soldi, 1450);
    assert.deepEqual(M.verifica(st.partita), []);
  }));

  test('disconnessione: il bot subentra dopo l\'attesa, al rientro si riprende il posto', con({ assenza: 400 }, async srv => {
    const tel = await stanza(srv, 2); await comincia(tel);
    const st = srv.stanze.get(tel[0].codice);
    const via = tel.find(t => t.id === M.corrente(st.partita).id), resta = tel.find(t => t !== via);
    const versione = st.partita.versioneStato;
    via.chiudi();
    await resta.finche(() => !resta.stato.giocatori.find(g => g.id === via.id).collegato);
    await dormi(150);
    assert.equal(st.partita.versioneStato, versione, 'prima dell\'attesa nessuno gioca al suo posto');
    await resta.finche(() => st.partita.versioneStato > versione, 'il bot gioca');
    assert.ok(st.giocatori.find(g => g.id === via.id).automatico);
    const torna = new Telefono(srv); await torna.aperto;
    torna.manda({ t: 'rientra', codice: via.codice, token: via.token });
    await torna.finche(() => torna.stato);
    assert.equal(torna.stato.tu, via.id);
    const io = torna.stato.giocatori.find(g => g.id === via.id);
    assert.ok(io.collegato && !io.automatico);
    await dormi(60);
    const ferma = st.partita.versioneStato;
    if (M.attesi(st.partita).includes(via.id)) { await dormi(500); assert.equal(st.partita.versioneStato, ferma, 'il bot si è fatto da parte'); }
  }));

  test('se escono tutti la partita aspetta; il capo passa a un altro', con({ assenza: 100, capoAssente: 100 }, async srv => {
    const tel = await stanza(srv, 2);
    tel[0].manda({ t: 'aggiungiBot' }); await comincia(tel);
    const st = srv.stanze.get(tel[0].codice);
    tel[0].chiudi();
    await tel[1].finche(() => tel[1].stato.capo === tel[1].id, 'passaggio del capo');
    tel[1].chiudi();
    await tel[1].finche(() => st.giocatori.every(g => !g.ws));
    await dormi(50);
    const v = st.partita.versioneStato;
    await dormi(400);
    assert.equal(st.partita.versioneStato, v);
  }));

  test('stesso posto da due schede: resta l\'ultima', con({}, async srv => {
    const [a] = await stanza(srv, 2), b = new Telefono(srv); await b.aperto;
    b.manda({ t: 'rientra', codice: a.codice, token: a.token });
    await a.finche(() => a.arrivati.some(m => m.t === 'fuori' && m.altrove));
    await b.finche(() => b.stato && b.stato.tu === a.id);
    await dormi(50);
    assert.ok(srv.stanze.get(a.codice).giocatori[0].ws, 'la chiusura della vecchia scheda non stacca la nuova');
  }));

  test('riavvio del server: la partita e i posti restano', async () => {
    const cartella = cartellaNuova();
    let srv = await avvia({ porta: 0, host: '127.0.0.1', cartella, tempi: LENTI });
    const tel = await stanza(srv, 2); await comincia(tel);
    const st = srv.stanze.get(tel[0].codice);
    tel.find(t => t.id === M.corrente(st.partita).id).azione({ tipo: 'tira' });
    await tel[0].finche(() => tel[0].stato.partita.dadi);
    const prima = structuredClone(st.partita);
    await srv.chiudi();
    assert.ok(!fs.readFileSync(path.join(cartella, tel[0].codice + '.json'), 'utf8').includes(tel[0].token), 'il token non va su disco in chiaro');
    srv = await avvia({ porta: 0, host: '127.0.0.1', cartella, tempi: LENTI });
    try {
      const t = new Telefono(srv); await t.aperto;
      t.manda({ t: 'rientra', codice: tel[1].codice, token: tel[1].token });
      await t.finche(() => t.stato);
      assert.equal(t.stato.tu, tel[1].id);
      assert.deepEqual(t.stato.partita.giocatori, prima.giocatori);
      assert.deepEqual(srv.stanze.get(tel[0].codice).partita.mazzi, prima.mazzi);
    } finally { await srv.chiudi(); fs.rmSync(cartella, { recursive: true, force: true }); }
  });

  test('server che dimentica tutto: la partita torna dalle copie dei giocatori, e nessuno le può toccare', async () => {
    const apri = (chiave = 'segreta') => avvia({ porta: 0, host: '127.0.0.1', cartella: cartellaNuova(), tempi: LENTI, chiave });
    let srv = await apri();
    const tel = await stanza(srv, 2), codice = tel[0].codice;
    await comincia(tel);
    const copiaDi = t => t.arrivati.filter(m => m.t === 'copia').at(-1);
    const turno = tel.find(t => t.stato.puoi.tocca);
    await turno.finche(() => tel.every(copiaDi), 'prima copia');
    const vecchia = copiaDi(tel[0]).copia, prima = tel[0].stato.partita.versioneStato;
    turno.azione({ tipo: 'tira' });
    await tel[0].finche(() => tel[0].stato.partita.versioneStato > prima, 'mossa');
    await srv.chiudi(); // spento appena dopo la mossa: l'ultima copia deve arrivare lo stesso
    await tel[0].finche(() => copiaDi(tel[0]).copia !== vecchia && tel[0].ws.readyState === 3, 'ultima copia');
    const ultima = copiaDi(tel[0]).copia, stato = tel[0].stato.partita;
    assert.ok(!/mazzo|segret/.test(Buffer.from(ultima, 'base64').toString('latin1')));

    srv = await apri();
    const x = new Telefono(srv); await x.aperto;
    x.manda({ t: 'rientra', codice, token: tel[0].token }); await x.errore('token'); // senza copia non c'è più
    const b = Buffer.from(ultima, 'base64'); b[60] ^= 1;
    for (const m of [{ token: tel[0].token, copia: b.toString('base64') }, { token: 'altro', copia: ultima }, { token: tel[0].token, copia: { a: 1 } }]) {
      x.arrivati = []; x.manda({ t: 'rientra', codice, ...m }); await x.errore('token');
    }
    assert.equal(srv.stanze.size, 0);
    // il primo che rientra ha una copia vecchia; il secondo porta quella giusta
    const due = new Telefono(srv); await due.aperto;
    due.manda({ t: 'rientra', codice, token: tel[1].token, copia: vecchia });
    await due.finche(() => due.stato, 'rientro con la copia vecchia');
    assert.equal(due.stato.partita.versioneStato, prima);
    const uno = new Telefono(srv); await uno.aperto;
    uno.manda({ t: 'rientra', codice, token: tel[0].token, copia: ultima });
    await uno.finche(() => uno.stato, 'rientro');
    await due.finche(() => due.stato.partita.versioneStato === stato.versioneStato, 'allineamento');
    assert.deepEqual(uno.stato.partita.giocatori, stato.giocatori);
    assert.equal(uno.stato.tu, tel[0].stato.tu);
    // una copia vecchia non riporta indietro una partita in corso
    uno.manda({ t: 'rientra', codice, token: tel[0].token, copia: vecchia });
    await dormi(80);
    assert.equal(due.stato.partita.versioneStato, stato.versioneStato);
    await srv.chiudi();
    // la copia di un altro server non vale
    srv = await apri('diversa');
    const y = new Telefono(srv); await y.aperto;
    y.manda({ t: 'rientra', codice, token: tel[0].token, copia: ultima }); await y.errore('token');
    assert.deepEqual(y.arrivati[0].indirizzi, []);
    await srv.chiudi();
  });
  test('le partite salvate con le vecchie pedine si riaprono con quelle nuove', async () => {
    const cartella = cartellaNuova(), giocatori = [['g1', 'panda'], ['g2', 'spritz'], ['g3', 'nutria']].map(([id, pedina]) => ({ id, nome: id, pedina, bot: false, impronta: '', uscito: false }));
    fs.writeFileSync(path.join(cartella, 'VECC.json'), JSON.stringify({ codice: 'VECC', capo: 'g1', contatore: 3, opzioni: { giri: 0, asta: 15, velocita: 'normale' }, attivita: Date.now(), partita: M.creaPartita(giocatori, { giri: 0 }, () => 0), giocatori }));
    const srv = await avvia({ porta: 0, host: '127.0.0.1', cartella });
    const st = srv.stanze.get('VECC');
    assert.deepEqual(st.giocatori.map(g => g.pedina), ['vino', 'spritz', 'jack']);
    assert.deepEqual(st.partita.giocatori.map(g => g.pedina).sort(), ['jack', 'spritz', 'vino']);
    await srv.chiudi();
  });

  test('la stanza senza aste fa partire una partita senza aste', con({}, async srv => {
    const tel = await stanza(srv, 2);
    tel[0].manda({ t: 'opzioni', opzioni: { asta: 0 } });
    await tel[1].finche(() => tel[1].stato.opzioni.asta === 0);
    await comincia(tel);
    assert.equal(tel[1].stato.partita.opzioni.senzaAste, true);
  }));
  test('mikado: si pesca tutti insieme, le lunghezze restano segrete, il tempo decide per chi manca', con({ mikado: 600 }, async srv => {
    const tel = await stanza(srv, 3);
    tel[0].manda({ t: 'aggiungiBot' });
    await comincia(tel);
    assert.equal(tel[1].stato.partita.fase, 'mikado');
    assert.ok(tel[1].stato.mikadoMs > 0 && tel[1].stato.mikadoMs <= 600);
    assert.ok(tel[1].arrivati.every(m => !JSON.stringify(m).includes('bastoni')));
    await tel[0].finche(() => Object.keys(tel[0].stato.partita.mikado.scelte).length === 1, 'il bot pesca');
    const presi = Object.values(tel[0].stato.partita.mikado.scelte), libero = [0, 1, 2, 3, 4, 5].find(i => !presi.includes(i));
    tel[0].azione({ tipo: 'mikado', bastone: libero }); tel[1].azione({ tipo: 'mikado', bastone: libero });
    const [a, b] = [tel[0], tel[1]];
    await a.finche(() => [a, b].some(t => t.arrivati.some(m => m.t === 'errore' && m.codice === 'preso')), 'uno dei due arriva tardi');
    await tel[2].finche(() => tel[2].stato.partita.fase !== 'mikado', 'scadenza');
    const m = tel[2].arrivati.find(x => x.t === 'stanza' && x.partita && x.partita.eventi.some(e => e.tipo === 'mikado'));
    const e = m.partita.eventi.find(x => x.tipo === 'mikado'), lunghi = e.ordine.map(o => e.bastoni[o.bastone]);
    assert.deepEqual(lunghi, [...lunghi].sort((x, y) => y - x));
    assert.deepEqual(m.partita.giocatori.map(g => g.id), e.ordine.map(o => o.chi));
    assert.deepEqual(M.verifica(srv.stanze.get(tel[0].codice).partita), []);
  }));

  test('scambio tra telefoni, con controproposta', con({}, async srv => {
    const tel = await stanza(srv, 2); await comincia(tel);
    const [a, b] = tel, st = await prepara(srv, tel, s => { s.proprieta[1].di = a.id; s.proprieta[3].di = b.id; });
    a.azione({ tipo: 'proponi', a: b.id, offre: { soldi: 50 }, chiede: { caselle: [3] } });
    const t1 = await b.finche(() => b.stato.partita.scambi[0]);
    b.azione({ tipo: 'controproponi', scambio: t1.id, offre: { caselle: [3] }, chiede: { soldi: 120 } });
    const t2 = await a.finche(() => a.stato.partita.scambi.find(t => t.da === b.id));
    a.azione({ tipo: 'accetta', scambio: t2.id }); a.azione({ tipo: 'accetta', scambio: t2.id });
    await a.finche(() => a.stato.partita.proprieta[3].di === a.id);
    await a.errore('vecchia');
    assert.equal(M.giocatore(st.partita, b.id).soldi, 1620);
  }));

  test('spazzatura e valanghe di messaggi non buttano giù il server', con({}, async srv => {
    const tel = await stanza(srv, 2); await comincia(tel);
    const x = tel[1], prima = srv.stanze.get(x.codice).partita.versioneStato;
    for (const m of ['', 'null', '[]', '{"t":"__proto__"}', '{"t":"azione"}', '{"t":"azione","azione":{"tipo":"toString"}}',
      '{"t":"azione","azione":{"tipo":"offri","quanto":1e99}}', '{"t":"entra","codice":{},"nome":[],"pedina":1}',
      '{"t":"reazione","n":"length"}', '{"t":"rientra","token":{"a":1}}', '{"t":"opzioni","opzioni":null}',
      '{"t":"azione","azione":{"tipo":"proponi","a":"g1","offre":{"caselle":{"length":1}},"chiede":7}}']) x.ws.send(m);
    for (let i = 0; i < 300; i++) x.ws.send('{"t":"ping"}');
    await dormi(100);
    assert.ok(x.arrivati.filter(m => m.t === 'pong').length < 60, 'il freno funziona');
    assert.ok(!x.arrivati.some(m => m.codice === 'interno'));
    assert.equal(srv.stanze.get(x.codice).partita.versioneStato, prima);
    const g = new Telefono(srv); await g.aperto;
    g.manda({ t: 'guarda', codice: x.codice }); await g.finche(() => g.stato);
    assert.equal(g.stato.tu, null);
    // in http non esce niente: né file, né stanze
    for (const via of ['', 'server.js', 'salvataggi/' + x.codice + '.json', '../server.js']) assert.equal(await (await fetch(`http://127.0.0.1:${srv.porta}/${via}`)).text(), 'Bassopoli\n', via);
  }));

  test('appena collegati il server dice versione dei messaggi e dei dati, uguali a quelli copiati nel gioco', con({}, async srv => {
    const g = new Telefono(srv); await g.aperto;
    const c = await g.finche(() => g.arrivati.find(m => m.t === 'ciao'), 'ciao');
    assert.equal(c.protocollo, 1);
    assert.equal(c.dati, require('../../gioco/dati/gioco.json').impronta, 'lancia "npm run dati"');
  }));

  test('server avviato dal gioco: si spegne da solo, salvando, quando il gioco si chiude', async () => {
    const cartella = cartellaNuova(), porta = 20000 + Math.floor(Math.random() * 20000);
    const p = require('child_process').spawn(process.execPath, [path.join(__dirname, '..', 'server.js'), '--figlio', '--porta', String(porta), '--cartella', cartella], { stdio: ['pipe', 'ignore', 'ignore'] });
    const finito = new Promise(ok => p.on('exit', ok));
    let g; for (let k = 0; k < 50 && !g; k++) { await dormi(100); const x = new Telefono({ porta }); g = await x.aperto.then(() => x, () => null); }
    g.manda({ t: 'crea', nome: 'Ada', pedina: 'vino' });
    await g.finche(() => g.codice, 'benvenuto');
    p.stdin.end();
    assert.equal(await finito, 0);
    assert.ok(fs.existsSync(path.join(cartella, g.codice + '.json')));
    fs.rmSync(cartella, { recursive: true, force: true });
  });

  // Qui i telefoni sono robot velocissimi: senza alzare il freno qualche mossa verrebbe scartata e la partita si fermerebbe.
  test('partita intera: 3 telefoni e 1 bot, con cadute di linea', con({ raffica: 1e6, bot: 0.001, mikado: 3000, asta: 400, rilancio: 50, assenza: 60, capoAssente: 60 }, async srv => {
    const tel = await stanza(srv, 3), rnd = caso(5);
    tel[0].manda({ t: 'aggiungiBot' }); tel[0].manda({ t: 'opzioni', opzioni: { giri: 10, velocita: 'svelta' } });
    const attacca = t => {
      t.quando = m => {
        if (m.t !== 'stanza' || !m.partita || m.partita.fase === 'finita' || !m.tu) return;
        const az = bot.decidi(m.partita, m.tu, rnd);
        if (az) setTimeout(() => { if (t.ws.readyState === 1 && t.stato === m) t.azione(az); }, 1);
      };
    };
    await tel[0].finche(() => tel[0].stato.giocatori.length === 4 && tel[0].stato.opzioni.giri === 10);
    tel.forEach(attacca);
    await comincia(tel);
    const st = srv.stanze.get(tel[0].codice);
    let cadute = 0;
    const fine = Date.now() + 40000;
    while (st.partita.fase !== 'finita') {
      assert.ok(Date.now() < fine, `partita ferma in fase ${st.partita.fase}, giro ${st.partita.giro}`);
      assert.deepEqual(M.verifica(st.partita), []);
      await dormi(80);
      if (cadute < 6) {
        const i = cadute++ % 3, vecchio = tel[i];
        vecchio.chiudi();
        await dormi(100);
        const t = new Telefono(srv); await t.aperto;
        Object.assign(t, { token: vecchio.token, codice: vecchio.codice }); attacca(t);
        t.manda({ t: 'rientra', codice: t.codice, token: t.token });
        await t.finche(() => t.stato, 'rientro');
        tel[i] = t;
      }
    }
    assert.ok(st.partita.vincitore);
    assert.equal(st.partita.classifica.length, 4);
    const capo = tel.find(t => t.stato.tu === st.capo);
    capo.manda({ t: 'rivincita' });
    await capo.finche(() => capo.stato && !capo.stato.partita, 'ritorno in sala');
  }));
});
