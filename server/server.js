'use strict';
/*
 * BASSOPOLI ONLINE: server. Tiene le stanze, l'orologio e i salvataggi; le regole stanno in engine.js.
 * I giocatori mandano solo richieste: dadi, mazzi e controlli stanno tutti qui.
 */
const http = require('http');
const path = require('path');
const fs = require('fs');
const os = require('os');
const crypto = require('crypto');
const { WebSocketServer } = require('ws');
let dati, M;
try {
  dati = require('./data');
  M = require('./engine'); // controlla anche che data.js sia coerente
} catch (e) {
  // Per un errore di battitura serve la riga del file; per un dato sbagliato basta la spiegazione.
  console.error('\n  Bassopoli non parte.\n\n' + (e instanceof SyntaxError ? String(e.stack).split('\n    at ')[0] : e.message.startsWith('data.js') ? e.message : e.stack) + '\n');
  process.exit(1);
}
const bot = require('./bot');
const { creaCopie } = require('./copie');

const LETTERE = 'ABCDEFGHJKLMNPQRSTUVWXYZ'; // senza I e O, che si confondono
const PORTA = 3100;
// Cresce quando cambiano i messaggi: un gioco vecchio se ne accorge e chiede di aggiornarsi.
const PROTOCOLLO = 1;
const MAX_STANZE = 500;
const TEMPI = {
  assenza: 60000,      // dopo quanto un bot sostituisce chi è scollegato e deve giocare
  capoAssente: 30000,  // dopo quanto il ruolo di capo passa a un altro
  battito: 10000,      // ogni quanto si controlla se i giocatori rispondono
  rilancio: 8000,      // tempo minimo garantito dopo ogni rilancio
  raffica: 30,         // messaggi di fila accettati da un giocatore, poi 10 al secondo
  mikado: 25000,       // tempo per scegliere il mikado; 0 = si comincia senza (solo per i test)
  asta: null,          // solo per i test: durata delle aste in millisecondi
  bot: 1               // moltiplicatore dei tempi dei bot e delle animazioni
};
const VELOCITA = { calma: 1.5, normale: 1, svelta: 0.5 };
const DURATE_ASTA = [0, 8, 15, 25]; // 0 = si gioca senza aste
const GIRI = [0, 10, 15, 20, 30];

const casuale = n => crypto.randomInt(n);
const impronta = t => crypto.createHash('sha256').update(String(t)).digest('hex');
/** Riconosce i prezzi e le carte in uso: il gioco ne ha una copia sua e deve essere la stessa. */
const IMPRONTA_DATI = impronta(JSON.stringify(dati)).slice(0, 12);
class Rifiuto extends Error { constructor(m, codice = 'richiesta') { super(m); this.codice = codice; } }
const no = (m, codice) => { throw new Rifiuto(m, codice); };

/* ---------- indirizzi ---------- */

function indirizziLocali() {
  const trovati = [];
  for (const [nome, lista] of Object.entries(os.networkInterfaces())) {
    for (const a of lista) {
      if (a.family !== 'IPv4' || a.internal || a.address.startsWith('169.254.')) continue;
      let punti = a.address.startsWith('192.168.') ? 3 : a.address.startsWith('10.') ? 2 : 1;
      if (/vethernet|virtual|vmware|wsl|docker|hyper-v|tailscale|zerotier|vpn|tun|tap/i.test(nome)) punti -= 5;
      trovati.push({ ip: a.address, nome, punti });
    }
  }
  return trovati.sort((a, b) => b.punti - a.punti);
}

/* ---------- server ---------- */

function avvia({ porta = PORTA, host = '0.0.0.0', cartella = path.join(__dirname, 'salvataggi'), tempi = {}, chiave = null } = {}) {
  const T = { ...TEMPI, ...tempi };
  const copie = chiave ? creaCopie(chiave) : null; // solo su internet, dove i salvataggi non durano
  const stanze = new Map();
  let inChiusura = false;
  fs.mkdirSync(cartella, { recursive: true });

  /* ----- salvataggi ----- */

  const fileDi = codice => path.join(cartella, `${codice}.json`);

  function scrivi(st) {
    clearTimeout(st.timerSalva); st.timerSalva = null;
    const d = {
      codice: st.codice, capo: st.capo, contatore: st.contatore, opzioni: st.opzioni, attivita: st.attivita,
      partita: st.partita,
      giocatori: st.giocatori.map(({ id, nome, pedina, bot, impronta, uscito }) => ({ id, nome, pedina, bot, impronta, uscito }))
    };
    const testo = JSON.stringify(d);
    if (copie) {
      const copia = JSON.stringify({ t: 'copia', codice: st.codice, copia: copie.chiudi(d) });
      for (const g of st.giocatori) manda(g.ws, copia);
    }
    const tmp = fileDi(st.codice) + '.tmp';
    try {
      fs.writeFileSync(tmp, testo);
      fs.renameSync(tmp, fileDi(st.codice));
    } catch (e) {
      console.error(`Salvataggio di ${st.codice} non riuscito (${e.code || e.message}): riprovo.`);
      if (!inChiusura) st.timerSalva = setTimeout(() => scrivi(st), 2000);
    }
  }
  function salva(st) {
    st.attivita = Date.now();
    if (!st.timerSalva && stanze.has(st.codice)) st.timerSalva = setTimeout(() => scrivi(st), 150);
  }

  /** Rimette in piedi una stanza da un salvataggio o da una copia. */
  function riapri(d) {
    for (const g of [...d.giocatori, ...(d.partita ? d.partita.giocatori : [])]) g.pedina = dati.pedineVecchie[g.pedina] || g.pedina;
    if (d.partita) {
      const guai = M.verifica(d.partita);
      if (guai.length) throw new Error('non va d\'accordo con data.js: ' + guai[0]);
    }
    const st = nuovaStanza(d.codice);
    Object.assign(st, { capo: d.capo, contatore: d.contatore, opzioni: d.opzioni, attivita: d.attivita, partita: d.partita });
    st.giocatori = d.giocatori.map(g => ({ ...g, ws: null, scollegatoDal: g.bot ? null : Date.now(), automatico: false }));
    return st;
  }

  const suoPosto = (giocatori, token) => {
    const cerca = Buffer.from(impronta(token || ''));
    return giocatori.find(x => x.impronta && crypto.timingSafeEqual(Buffer.from(x.impronta), cerca));
  };
  const passo = d => d.partita ? d.partita.versioneStato : -1;
  /**
   * Chi rientra porta la sua copia: serve se il server nel frattempo ha dimenticato la partita.
   * Vale anche se un altro è rientrato prima con una copia più vecchia, purché da allora nessuno abbia mosso.
   */
  function riprendiDaCopia(codice, m) {
    const c = copie && m.copia ? copie.apri(m.copia) : null;
    if (!c || c.codice !== codice || !suoPosto(c.giocatori, m.token)) return;
    const st = stanze.get(codice);
    if (!st) {
      if (stanze.size >= MAX_STANZE) no('Troppe partite aperte: riprova più tardi.');
      try { riapri(c).daCopia = passo(c); } catch (e) { console.error(`Copia di ${codice} rifiutata: ${e.message}`); stanze.delete(codice); }
    } else if (st.daCopia !== undefined && st.daCopia === passo(st) && passo(c) > passo(st) && suoPosto(st.giocatori, m.token)) {
      st.partita = c.partita; st.opzioni = c.opzioni; st.daCopia = passo(c); st.asta = null; st.ferma = true;
      trasmetti(st);
    }
  }

  function carica() {
    for (const f of fs.readdirSync(cartella)) {
      if (!/^[A-Z]{4}\.json$/.test(f)) continue;
      try {
        riapri(JSON.parse(fs.readFileSync(path.join(cartella, f), 'utf8')));
      } catch (e) {
        console.error(`Partita ${f} messa da parte: ${e.message}`);
        stanze.delete(f.slice(0, 4));
        try { fs.renameSync(path.join(cartella, f), path.join(cartella, f + '.scartata')); } catch { /* resta lì */ }
      }
    }
  }

  /* ----- stanze ----- */

  function nuovaStanza(codice) {
    const st = {
      codice, capo: null, contatore: 0, giocatori: [], spettatori: new Set(), partita: null,
      opzioni: { giri: 0, asta: 15, velocita: 'normale' }, attivita: Date.now(),
      asta: null, mikado: 0, animazioneFino: 0, timer: null, timerAsta: null, timerSalva: null, ferma: true
    };
    stanze.set(codice, st);
    return st;
  }
  function codiceLibero() {
    for (;;) {
      const c = Array.from({ length: 4 }, () => LETTERE[casuale(LETTERE.length)]).join('');
      if (!stanze.has(c)) return c;
    }
  }
  function elimina(st) {
    clearTimeout(st.timer); clearTimeout(st.timerAsta); clearTimeout(st.timerSalva);
    stanze.delete(st.codice);
    for (const ws of st.spettatori) manda(ws, { t: 'fuori', motivo: 'La stanza è stata chiusa.' });
    fs.rmSync(fileDi(st.codice), { force: true });
  }
  const trovaStanza = codice => stanze.get(String(codice || '').trim().toUpperCase()) ||
    no('Nessuna partita con questo codice. Ricontrolla le 4 lettere.', 'stanza');
  const presenti = st => st.giocatori.filter(g => g.ws);
  const togliStanzaSeVuota = st => { if (!st.giocatori.some(g => !g.bot)) { elimina(st); return true; } return false; };

  function pulisci() {
    const ora = Date.now();
    for (const st of stanze.values()) {
      if (presenti(st).length) continue;
      if (ora - st.attivita > (st.partita ? (copie ? 12 : 7 * 24) : 2) * 3600e3) elimina(st); // con le copie basta riportarla
    }
  }

  /* ----- messaggi in uscita ----- */

  const manda = (ws, m) => { if (ws && ws.readyState === 1) ws.send(typeof m === 'string' ? m : JSON.stringify(m)); };

  function base(st) {
    const p = st.partita && M.pubblico(st.partita);
    if (p) p.registro = p.registro.slice(-80);
    return {
      t: 'stanza', codice: st.codice, capo: st.capo, opzioni: st.opzioni,
      giocatori: st.giocatori.map(g => ({ id: g.id, nome: g.nome, pedina: g.pedina, bot: g.bot, collegato: g.bot || !!g.ws, automatico: !!g.automatico })),
      partita: p,
      astaMs: st.partita && st.partita.asta && st.asta ? Math.max(0, st.asta.fine - Date.now()) : null,
      astaDurata: st.asta ? st.asta.durata : null,
      mikadoMs: st.partita && st.partita.fase === 'mikado' && st.mikado ? Math.max(0, st.mikado - Date.now()) : null,
      mikadoDurata: T.mikado
    };
  }
  /** `anima` dice al gioco che gli eventi nello stato sono nuovi e vanno mostrati. */
  function trasmetti(st, anima = false) {
    const m = base(st);
    for (const g of st.giocatori) {
      if (g.ws) manda(g.ws, { ...m, anima, tu: g.id, puoi: st.partita ? M.possibili(st.partita, g.id) : null });
    }
    if (st.spettatori.size) {
      const testo = JSON.stringify({ ...m, anima, tu: null, puoi: null });
      for (const ws of st.spettatori) manda(ws, testo);
    }
  }

  /* ----- orologio: bot, assenze, aste, capo ----- */

  /** Quanto dura nel gioco l'animazione degli eventi (stessi tempi di gioco/tavolo.gd). */
  function durataAnimazione(eventi) {
    return eventi.reduce((t, e) => t +
      (e.tipo === 'mikado' ? 3000 + 400 * e.ordine.length : e.tipo === 'dadi' ? 1900 : e.tipo === 'nebbia' ? 2200 : e.tipo === 'acquisto' || (e.tipo === 'aggiudicata' && e.chi) ? 2000 :
        e.tipo === 'muovi' ? Math.abs(e.passi) * Math.min(200, 2600 / Math.abs(e.passi)) + 300 : 0), 0);
  }
  const ritmo = st => T.bot * (VELOCITA[st.opzioni.velocita] || 1);

  function applica(st, nuovo) {
    if (nuovo === st.partita) return;
    st.partita = nuovo;
    st.animazioneFino = Math.max(Date.now(), st.animazioneFino) + durataAnimazione(nuovo.eventi) * Math.min(1, T.bot);
    orologioAsta(st);
    salva(st);
    trasmetti(st, true);
    programma(st);
  }

  function orologioAsta(st) {
    const a = st.partita && st.partita.asta;
    if (!a || st.ferma) { clearTimeout(st.timerAsta); st.asta = null; return; }
    const ora = Date.now(), durata = T.asta || st.opzioni.asta * 1000;
    if (st.asta && st.asta.id === a.id && st.asta.offerta === a.offerta) return;
    if (!st.asta || st.asta.id !== a.id) st.asta = { id: a.id, fine: Math.max(ora, st.animazioneFino) + durata };
    else st.asta.fine = Math.max(st.asta.fine, ora + Math.min(durata, T.rilancio));
    st.asta.offerta = a.offerta;
    st.asta.durata = durata;
    clearTimeout(st.timerAsta);
    st.timerAsta = setTimeout(() => {
      if (st.partita && st.asta) applica(st, M.scadeAsta(st.partita, st.asta.id));
    }, st.asta.fine - ora);
  }

  const giocaIlBot = (st, g) => g.bot || (!g.ws && (g.uscito || Date.now() - g.scollegatoDal >= T.assenza));

  function programma(st) {
    clearTimeout(st.timer); st.timer = null;
    if (inChiusura || !stanze.has(st.codice)) return;
    const ora = Date.now(), scadenze = [];
    const umaniQui = st.giocatori.some(g => g.ws);

    // Il capo assente cede il posto al primo giocatore collegato.
    const capo = st.giocatori.find(g => g.id === st.capo);
    if (umaniQui && !(capo && capo.ws)) {
      const manca = capo && !capo.uscito ? capo.scollegatoDal + T.capoAssente - ora : 0;
      if (manca <= 0) {
        st.capo = presenti(st)[0].id;
        salva(st); trasmetti(st);
      } else scadenze.push(manca);
    }

    const s = st.partita;
    if (s && s.fase !== 'finita') {
      // Senza nessuno collegato la partita si ferma e aspetta: niente bot che giocano da soli di notte.
      if (!umaniQui) { st.ferma = true; orologioAsta(st); return; }
      if (st.ferma) {
        st.ferma = false;
        for (const g of st.giocatori) if (!g.bot && !g.ws && !g.uscito) g.scollegatoDal = ora;
        if (s.asta) { orologioAsta(st); trasmetti(st); }
        if (s.fase === 'mikado') { st.mikado = ora + T.mikado; trasmetti(st); }
      }
      if (s.fase === 'mikado') {
        if (ora >= st.mikado) return applica(st, M.scadeMikado(s, casuale));
        scadenze.push(st.mikado - ora);
      }
      const attesi = M.attesi(s);
      let mossa = null, cambiato = false;
      const inizio = casuale(st.giocatori.length);
      for (let k = 0; k < st.giocatori.length; k++) {
        const g = st.giocatori[(inizio + k) % st.giocatori.length];
        if (giocaIlBot(st, g)) {
          if (!g.bot && !g.automatico && attesi.includes(g.id)) { g.automatico = true; cambiato = true; }
          if (!mossa && bot.decidi(s, g.id, casuale)) mossa = g;
        } else if (!g.ws && attesi.includes(g.id)) scadenze.push(g.scollegatoDal + T.assenza - ora);
      }
      if (cambiato) trasmetti(st);
      if (mossa) {
        const pausa = s.fase === 'carta' ? 4700 : s.fase === 'asta' ? 900 + casuale(1400) : s.fase === 'fine' ? 900 : s.fase === 'mikado' ? 700 + casuale(1100) : 1100;
        st.timer = setTimeout(() => muoviBot(st, mossa.id), Math.max(0, st.animazioneFino - ora) + pausa * ritmo(st));
        return;
      }
    }
    if (scadenze.length) st.timer = setTimeout(() => programma(st), Math.max(20, Math.min(...scadenze) + 10));
  }

  function muoviBot(st, id) {
    const s = st.partita, g = st.giocatori.find(x => x.id === id);
    if (!s || !g || !giocaIlBot(st, g)) return programma(st);
    const az = bot.decidi(s, id, casuale);
    if (!az) return programma(st);
    let nuovo;
    try {
      nuovo = M.agisci(s, id, az, casuale);
    } catch (e) {
      console.error(`Mossa del bot respinta (${st.codice}, ${az.tipo}): ${e.message}`);
      const sicura = az.tipo === 'accetta' ? { tipo: 'rifiutaScambio', scambio: az.scambio } : bot.ripiego(s, id);
      if (!sicura) return;
      nuovo = M.agisci(s, id, sicura, casuale);
    }
    applica(st, nuovo);
  }

  /* ----- persone ----- */

  function nomePulito(v) {
    const nome = String(typeof v === 'string' ? v : '').replace(/[\p{C}\p{Zl}\p{Zp}]/gu, '').replace(/\s+/g, ' ').trim();
    if (!nome) no('Scrivi il tuo nome.', 'nome');
    return Array.from(nome).slice(0, 14).join('').trim();
  }
  function controllaPosto(st, nome, pedina, tranne = null) {
    if (!dati.pedine.some(p => p.id === pedina)) no('Scegli una pedina.', 'pedina');
    const altri = st.giocatori.filter(g => g.id !== tranne);
    if (altri.some(g => g.pedina === pedina)) no('Questa pedina è già presa: scegline un\'altra.', 'pedina');
    if (altri.some(g => g.nome.toLowerCase() === nome.toLowerCase())) no('C\'è già qualcuno con questo nome.', 'nome');
  }
  function siediti(st, ws, nome, pedina) {
    const token = crypto.randomBytes(24).toString('hex');
    const g = { id: 'g' + (++st.contatore), nome, pedina, bot: false, impronta: impronta(token), uscito: false, automatico: false, ws: null, scollegatoDal: null };
    st.giocatori.push(g);
    if (!st.capo) st.capo = g.id;
    collega(st, g, ws);
    manda(ws, { t: 'benvenuto', codice: st.codice, id: g.id, token });
    salva(st); trasmetti(st); programma(st);
  }
  function collega(st, g, ws) {
    if (g.ws && g.ws !== ws) {
      manda(g.ws, { t: 'fuori', motivo: 'Hai aperto la partita da un\'altra parte.', altrove: true });
      const vecchio = g.ws;
      vecchio.posto = null;
      vecchio.close(4001);
    }
    lascia(ws);
    ws.posto = { st, g };
    Object.assign(g, { ws, scollegatoDal: null, automatico: false, uscito: false });
  }
  /** Stacca la connessione dal posto che occupava. */
  function lascia(ws, perSempre = false) {
    if (ws.guarda) { ws.guarda.spettatori.delete(ws); ws.guarda = null; }
    if (!ws.posto) return;
    const { st, g } = ws.posto;
    ws.posto = null;
    if (g.ws !== ws) return;
    g.ws = null; g.scollegatoDal = Date.now(); g.uscito = perSempre;
    if (perSempre && !st.partita) {
      st.giocatori = st.giocatori.filter(x => x !== g);
      if (togliStanzaSeVuota(st)) return;
    }
    if (inChiusura) return;
    salva(st);
    trasmetti(st); programma(st);
  }

  /* ----- richieste dei giocatori ----- */

  const postoDi = ws => ws.posto || no('Prima entra in una partita.', 'posto');
  function daCapo(ws) {
    const { st, g } = postoDi(ws);
    if (st.capo !== g.id) no('Lo può fare solo chi ha creato la partita.', 'capo');
    return st;
  }
  const inSala = st => { if (st.partita) no('La partita è già cominciata.', 'cominciata'); };

  const RICHIESTE = {
    crea(ws, m) {
      if (stanze.size >= MAX_STANZE) no('Troppe partite aperte: riprova più tardi.');
      const nome = nomePulito(m.nome);
      if (!dati.pedine.some(p => p.id === m.pedina)) no('Scegli una pedina.', 'pedina');
      lascia(ws);
      siediti(nuovaStanza(codiceLibero()), ws, nome, m.pedina);
    },
    sbircia(ws, m) {
      const st = trovaStanza(m.codice);
      manda(ws, { t: 'sbirciata', codice: st.codice, cominciata: !!st.partita, prese: st.giocatori.map(g => g.pedina), piena: st.giocatori.length >= 6 });
    },
    entra(ws, m) {
      const st = trovaStanza(m.codice);
      if (st.partita) no('Questa partita è già cominciata: aspetta la prossima.', 'cominciata');
      if (ws.posto && ws.posto.st === st) no('Sei già dentro.');
      if (st.giocatori.length >= 6) no('La stanza è piena: siete già in 6.', 'piena');
      const nome = nomePulito(m.nome);
      controllaPosto(st, nome, m.pedina);
      siediti(st, ws, nome, m.pedina);
    },
    rientra(ws, m) {
      const codice = String(m.codice || '').toUpperCase();
      riprendiDaCopia(codice, m);
      const st = stanze.get(codice), g = st && suoPosto(st.giocatori, m.token);
      if (!g) no('Questa partita non c\'è più.', 'token');
      collega(st, g, ws);
      salva(st); programma(st); trasmetti(st);
    },
    guarda(ws, m) {
      const st = trovaStanza(m.codice);
      lascia(ws);
      ws.guarda = st;
      st.spettatori.add(ws);
      manda(ws, { ...base(st), anima: false, tu: null, puoi: null });
    },
    cambia(ws, m) {
      const { st, g } = postoDi(ws);
      inSala(st);
      const nome = m.nome === undefined ? g.nome : nomePulito(m.nome), pedina = m.pedina === undefined ? g.pedina : m.pedina;
      controllaPosto(st, nome, pedina, g.id);
      Object.assign(g, { nome, pedina });
      salva(st); trasmetti(st);
    },
    aggiungiBot(ws) {
      const st = daCapo(ws);
      inSala(st);
      if (st.giocatori.length >= 6) no('Siete già in 6.', 'piena');
      const usati = st.giocatori.map(g => g.nome.toLowerCase());
      const liberi = dati.nomiBot.filter(n => !usati.includes(n.toLowerCase()));
      const pedine = dati.pedine.filter(p => !st.giocatori.some(g => g.pedina === p.id));
      const id = 'g' + (++st.contatore);
      st.giocatori.push({ id, nome: liberi.length ? liberi[casuale(liberi.length)] : 'Bot ' + st.contatore, pedina: pedine[casuale(pedine.length)].id,
        bot: true, impronta: null, uscito: false, automatico: false, ws: null, scollegatoDal: null });
      salva(st); trasmetti(st);
    },
    togli(ws, m) {
      const st = daCapo(ws);
      inSala(st);
      const g = st.giocatori.find(x => x.id === m.id);
      if (!g || g.id === st.capo) no('Questo giocatore non si può togliere.');
      st.giocatori = st.giocatori.filter(x => x !== g);
      if (g.ws) { manda(g.ws, { t: 'fuori', motivo: 'Chi ha creato la partita ti ha tolto dalla stanza.' }); g.ws.posto = null; }
      salva(st); trasmetti(st);
    },
    opzioni(ws, m) {
      const st = daCapo(ws);
      inSala(st);
      const o = m.opzioni && typeof m.opzioni === 'object' ? m.opzioni : {};
      if (GIRI.includes(o.giri)) st.opzioni.giri = o.giri;
      if (DURATE_ASTA.includes(o.asta)) st.opzioni.asta = o.asta;
      if (Object.hasOwn(VELOCITA, o.velocita)) st.opzioni.velocita = o.velocita;
      salva(st); trasmetti(st);
    },
    avvia(ws) {
      const st = daCapo(ws);
      inSala(st);
      if (st.giocatori.length < 2) no('Serve almeno un altro giocatore: invita qualcuno o aggiungi un bot.');
      st.ferma = false; st.animazioneFino = 0; st.asta = null; st.mikado = Date.now() + T.mikado;
      applica(st, M.creaPartita(st.giocatori, { giri: st.opzioni.giri, senzaAste: st.opzioni.asta === 0, mikado: T.mikado > 0 }, casuale));
    },
    rivincita(ws) {
      const st = daCapo(ws);
      if (!st.partita || st.partita.fase !== 'finita') no('La partita non è ancora finita.');
      st.partita = null;
      st.giocatori = st.giocatori.filter(g => g.bot || g.ws);
      st.giocatori.forEach(g => { g.automatico = false; });
      salva(st); trasmetti(st);
    },
    azione(ws, m) {
      const { st, g } = postoDi(ws);
      if (!st.partita) no('La partita non è ancora cominciata.');
      const az = m.azione;
      if (!az || typeof az !== 'object') no('Azione sconosciuta.');
      if (M.AZIONI_DI_PASSO.includes(az.tipo) && !Number.isInteger(az.passo)) no('Richiesta incompleta.');
      applica(st, M.agisci(st.partita, g.id, az, casuale));
    },
    reazione(ws, m) {
      const { st, g } = postoDi(ws);
      if (!Number.isInteger(m.n) || !dati.reazioni[m.n]) return;
      const ora = Date.now();
      if (ora - (ws.ultimaReazione || 0) < 1200) return;
      ws.ultimaReazione = ora;
      const testo = { t: 'reazione', chi: g.id, n: m.n };
      for (const x of st.giocatori) manda(x.ws, testo);
      for (const x of st.spettatori) manda(x, testo);
    },
    esci(ws) { postoDi(ws); lascia(ws, true); manda(ws, { t: 'uscito' }); },
    ping(ws) { manda(ws, { t: 'pong' }); }
  };

  /* ----- http e websocket ----- */

  // Il gioco parla solo via websocket: in http si risponde giusto a chi controlla se il server è vivo.
  const http_ = http.createServer((req, res) => { res.writeHead(200, { 'Content-Type': 'text/plain; charset=utf-8' }); res.end('Bassopoli\n'); });
  const wss = new WebSocketServer({ server: http_, maxPayload: 64 * 1024 });
  wss.on('error', () => { /* già gestito da http_ */ });

  wss.on('connection', ws => {
    ws.vivo = true; ws.gettoni = T.raffica; ws.ultimo = Date.now(); ws.posto = null; ws.guarda = null;
    manda(ws, { t: 'ciao', protocollo: PROTOCOLLO, dati: IMPRONTA_DATI, indirizzi: copie ? [] : indirizziLocali().map(a => a.ip) });
    ws.on('pong', () => { ws.vivo = true; });
    ws.on('error', () => { /* segue sempre "close" */ });
    ws.on('close', () => lascia(ws));
    ws.on('message', grezzo => {
      ws.vivo = true;
      const ora = Date.now();
      ws.gettoni = Math.min(T.raffica, ws.gettoni + (ora - ws.ultimo) / 100) - 1;
      ws.ultimo = ora;
      if (ws.gettoni < 0) { ws.gettoni = 0; return; }
      let m;
      try { m = JSON.parse(grezzo); } catch { return; }
      if (!m || typeof m !== 'object' || !Object.hasOwn(RICHIESTE, m.t)) return;
      try {
        RICHIESTE[m.t](ws, m);
      } catch (e) {
        if (e instanceof Rifiuto || e instanceof M.ErroreRegola) manda(ws, { t: 'errore', messaggio: e.message, codice: e.codice, per: m.t });
        else { console.error('Errore imprevisto:', e); manda(ws, { t: 'errore', messaggio: 'Qualcosa è andato storto. Riprova.', codice: 'interno', per: m.t }); }
      }
    });
  });

  const battito = setInterval(() => {
    for (const ws of wss.clients) {
      if (!ws.vivo) { ws.terminate(); continue; }
      ws.vivo = false; ws.ping();
    }
  }, T.battito);
  const pulizia = setInterval(pulisci, 600e3);

  carica();
  pulisci();

  function chiudi() {
    if (inChiusura) return Promise.resolve();
    inChiusura = true;
    clearInterval(battito); clearInterval(pulizia);
    for (const st of stanze.values()) { clearTimeout(st.timer); clearTimeout(st.timerAsta); if (st.timerSalva) scrivi(st); }
    const fine = () => {
      for (const ws of wss.clients) ws.terminate();
      return new Promise(ok => { wss.close(); http_.close(() => ok()); http_.closeAllConnections(); });
    };
    if (!copie) return fine();
    for (const ws of wss.clients) ws.close(1012); // così le ultime copie arrivano prima della chiusura
    return new Promise(ok => setTimeout(ok, 400)).then(fine);
  }

  return new Promise((ok, ko) => {
    http_.once('error', ko);
    http_.listen(porta, host, () => ok({ porta: http_.address().port, chiudi, stanze }));
  });
}

module.exports = { avvia, indirizziLocali, IMPRONTA_DATI };

/*
 * Da riga di comando:  node server.js [--porta 3100] [--cartella salvataggi] [--figlio]
 * --figlio lo usa il gioco con "Ospita partita": i messaggi vanno in un file e il server si spegne quando il gioco si chiude.
 */
if (require.main === module) {
  const voce = (nome, altrimenti) => { const i = process.argv.indexOf('--' + nome); return i > 0 && process.argv[i + 1] ? process.argv[i + 1] : altrimenti; };
  const porta = Number(voce('porta', process.env.PORT)) || PORTA, cartella = voce('cartella', process.env.DATA_DIR), figlio = process.argv.includes('--figlio');
  const chiave = process.env.CHIAVE || null; // su internet: accende le copie di sicurezza (vedi copie.js)
  if (figlio) {
    const diario = path.join(cartella || __dirname, 'server.log');
    fs.mkdirSync(path.dirname(diario), { recursive: true });
    fs.writeFileSync(diario, '');
    console.log = console.error = (...x) => { try { fs.appendFileSync(diario, x.map(v => (v && v.stack) || String(v)).join(' ') + '\n'); } catch { /* pazienza */ } };
  }
  avvia({ porta, cartella, chiave }).then(srv => {
    console.log(`\n  BASSOPOLI è acceso sulla porta ${srv.porta}. Pronti, partenza, ombra!\n`);
    indirizziLocali().forEach(a => console.log(`  In casa ci si collega a:  ${a.ip}:${srv.porta}   (${a.nome})`));
    console.log('  Per spegnere: Ctrl+C. Le partite restano salvate.\n');
    const spegni = () => srv.chiudi().then(() => process.exit(0));
    process.on('SIGINT', spegni);
    process.on('SIGTERM', spegni);
    if (figlio) { process.stdin.resume(); process.stdin.on('end', spegni); process.stdin.on('error', spegni); process.stdin.on('close', spegni); }
  }).catch(e => {
    console.error(e.code === 'EADDRINUSE' ? `\n  La porta ${porta} è già occupata: forse Bassopoli è già acceso.\n` : e);
    process.exit(e.code === 'EADDRINUSE' ? 3 : 1);
  });
}
