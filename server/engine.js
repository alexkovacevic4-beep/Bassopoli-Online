'use strict';
/*
 * BASSOPOLI: motore delle regole. Niente rete, niente DOM, niente orologio.
 *
 *   let stato = creaPartita([{id, nome, pedina, bot}], opzioni, casuale)
 *   stato = agisci(stato, idGiocatore, {tipo: 'tira'}, casuale)
 *
 * agisci() lavora su una copia: se l'azione non è valida lancia ErroreRegola e
 * lo stato di partenza resta intatto. `casuale(n)` restituisce un intero 0..n-1.
 *
 * Fasi: mikado (solo all'inizio), tira, compra, asta, carta, debito, fine, finita.
 * stato.passo cambia a ogni cambio di fase: serve a scartare i doppi tocchi.
 */
const dati = require('./data');
const { regole, gruppi, caselle, carte } = dati;

const N = 40;
const LOG_MAX = 150;
const COMPRABILI = ['paese', 'stazione', 'societa'];

class ErroreRegola extends Error {
  constructor(messaggio, codice = 'regola') { super(messaggio); this.codice = codice; }
}
const no = (messaggio, codice) => { throw new ErroreRegola(messaggio, codice); };

/* ---------- controllo di data.js ---------- */

function indiceCasella(rif) {
  if (Number.isInteger(rif)) return rif >= 0 && rif < N ? rif : -1;
  return caselle.findIndex(c => c.nome.toLowerCase() === String(rif).toLowerCase());
}

function controllaDati() {
  const err = [];
  if (caselle.length !== N) err.push(`Le caselle devono essere ${N}, ora sono ${caselle.length}.`);
  const tipi = ['via', 'paese', 'probabilita', 'imprevisti', 'tassa', 'stazione', 'societa', 'prigione', 'parcheggio', 'vaiInNebbia'];
  caselle.forEach((c, i) => {
    const dove = `Casella ${i} (${c.nome})`;
    if (!c.nome) err.push(`Casella ${i}: manca il nome.`);
    if (!tipi.includes(c.tipo)) err.push(`${dove}: tipo "${c.tipo}" sconosciuto.`);
    if (COMPRABILI.includes(c.tipo) && !(c.prezzo > 0 && Number.isInteger(c.prezzo))) err.push(`${dove}: il prezzo deve essere un numero intero.`);
    if (c.tipo === 'paese') {
      if (!gruppi[c.gruppo]) err.push(`${dove}: il gruppo "${c.gruppo}" non esiste.`);
      if (!Array.isArray(c.affitti) || c.affitti.length !== 6 || !c.affitti.every(Number.isInteger)) err.push(`${dove}: servono 6 affitti interi.`);
    }
    if (c.tipo === 'tassa' && !Number.isInteger(c.importo)) err.push(`${dove}: manca l'importo.`);
  });
  if (!caselle[0] || caselle[0].tipo !== 'via') err.push('La casella 0 deve essere il VIA.');
  if (caselle.filter(c => c.tipo === 'prigione').length !== 1) err.push('Serve una e una sola casella "prigione".');
  if (caselle.filter(c => c.tipo === 'stazione').length > regole.affittiStazioni.length) err.push('Ci sono più stazioni che affitti in affittiStazioni.');
  if (caselle.filter(c => c.tipo === 'societa').length > regole.moltiplicatoriSocieta.length) err.push('Ci sono più società che moltiplicatori.');
  for (const [mazzo, lista] of Object.entries(carte)) {
    if (!lista.length) err.push(`Il mazzo ${mazzo} è vuoto.`);
    lista.forEach((c, i) => {
      const dove = `Mazzo ${mazzo}, carta ${i + 1}`;
      if (!c.testo) err.push(`${dove}: manca il testo.`);
      if (c.vaiA !== undefined && indiceCasella(c.vaiA) < 0) err.push(`${dove}: la casella "${c.vaiA}" non esiste.`);
      if (c.prossimaStazione && !caselle.some(x => x.tipo === 'stazione')) err.push(`${dove}: non ci sono stazioni.`);
      for (const k of ['daOgnuno', 'aOgnuno', 'perCasetta', 'perCapannone', 'indietro']) {
        if (c[k] !== undefined && !(Number.isInteger(c[k]) && c[k] >= 0)) err.push(`${dove}: "${k}" deve essere un numero intero.`);
      }
      if (c.soldi !== undefined && ![].concat(c.soldi).every(Number.isInteger)) err.push(`${dove}: "soldi" deve essere un numero intero.`);
    });
    if (lista.every(c => c.esciDallaNebbia)) err.push(`Il mazzo ${mazzo} non può avere solo carte da conservare.`);
  }
  if (err.length) throw new Error('data.js contiene errori:\n - ' + err.join('\n - '));
}
controllaDati();

const NEBBIA = caselle.findIndex(c => c.tipo === 'prigione');
const comprabile = i => Number.isInteger(i) && i >= 0 && i < N && COMPRABILI.includes(caselle[i].tipo);
const GRUPPO = caselle.map((c, i) => comprabile(i)
  ? caselle.map((d, j) => j).filter(j => c.tipo === 'paese' ? caselle[j].gruppo === c.gruppo : caselle[j].tipo === c.tipo)
  : []);

/* ---------- letture ---------- */

const giocatore = (s, id) => s.giocatori.find(g => g.id === id);
const corrente = s => s.giocatori[s.turno];
const vivi = s => s.giocatori.filter(g => !g.fallito);
const possiede = (s, id, i) => !!s.proprieta[i] && s.proprieta[i].di === id;
const proprietaDi = (s, id) => Object.keys(s.proprieta).map(Number).filter(i => s.proprieta[i].di === id);
const costoCasa = i => gruppi[caselle[i].gruppo].costoCasa;
const valoreIpoteca = i => Math.floor(caselle[i].prezzo / 2);
const costoRiscatto = i => valoreIpoteca(i) + Math.ceil(valoreIpoteca(i) * regole.interesseIpoteca);
const gruppoCompleto = (s, id, i) => caselle[i].tipo === 'paese' && GRUPPO[i].every(j => possiede(s, id, j));
const gruppoEdificato = (s, i) => caselle[i].tipo === 'paese' && GRUPPO[i].some(j => s.proprieta[j].case > 0);

function affitto(s, i, dadi) {
  const p = s.proprieta[i], c = caselle[i];
  if (!p || !p.di || p.ipotecata) return 0;
  const quante = GRUPPO[i].filter(j => possiede(s, p.di, j)).length;
  if (c.tipo === 'stazione') return regole.affittiStazioni[quante - 1];
  if (c.tipo === 'societa') return regole.moltiplicatoriSocieta[quante - 1] * dadi;
  if (p.case === 0 && gruppoCompleto(s, p.di, i)) return c.affitti[0] * 2;
  return c.affitti[p.case];
}

function edifici(s, id) {
  let casette = 0, capannoni = 0;
  for (const i of proprietaDi(s, id)) {
    if (s.proprieta[i].case === 5) capannoni++; else casette += s.proprieta[i].case;
  }
  return { casette, capannoni };
}

/** Quanto può racimolare vendendo e ipotecando tutto. */
function liquidabile(s, id) {
  return proprietaDi(s, id).reduce((t, i) => {
    const p = s.proprieta[i];
    if (p.case) t += p.case * Math.floor(costoCasa(i) / 2);
    return p.ipotecata ? t : t + valoreIpoteca(i);
  }, giocatore(s, id).soldi);
}

function patrimonio(s, id) {
  return proprietaDi(s, id).reduce((t, i) => {
    const p = s.proprieta[i];
    return t + (p.ipotecata ? caselle[i].prezzo - valoreIpoteca(i) : caselle[i].prezzo) + (p.case ? p.case * costoCasa(i) : 0);
  }, giocatore(s, id).soldi);
}

/** Chi deve fare qualcosa perché la partita vada avanti. */
function attesi(s) {
  switch (s.fase) {
    case 'finita': return [];
    case 'mikado': return s.giocatori.filter(g => s.mikado.scelte[g.id] === undefined).map(g => g.id);
    case 'debito': return [s.debiti[0].da];
    case 'asta': return s.giocatori.filter(g => puoRilanciare(s, g)).map(g => g.id);
    default: return [corrente(s).id];
  }
}

/* ---------- utilità di scrittura ---------- */

const aChi = x => (/^a/i.test(x.nome) ? 'ad ' : 'a ') + x.nome; // giocatori e paesi

function mescola(lista, casuale) {
  for (let i = lista.length - 1; i > 0; i--) {
    const j = casuale(i + 1);
    [lista[i], lista[j]] = [lista[j], lista[i]];
  }
  return lista;
}

function annota(s, testo, chi = null) {
  s.registro.push({ n: ++s.contaRegistro, testo, chi });
  if (s.registro.length > LOG_MAX) s.registro.splice(0, s.registro.length - LOG_MAX);
}
const evento = (s, tipo, resto) => s.eventi.push({ tipo, ...resto });

function fase(s, nome) { s.fase = nome; s.passo++; }

function incassa(s, g, quanto) {
  g.soldi += quanto;
  evento(s, 'soldi', { chi: g.id, quanto });
}
function deve(s, da, a, quanto, motivo) {
  if (quanto > 0) s.debiti.push({ da, a, quanto, motivo });
}

/* ---------- creazione ---------- */

function creaPartita(giocatori, opzioni, casuale) {
  if (giocatori.length < 2 || giocatori.length > 6) no('Servono da 2 a 6 giocatori.');
  const s = {
    versione: 1,
    opzioni: { giri: Number.isInteger(opzioni && opzioni.giri) && opzioni.giri > 0 ? opzioni.giri : 0, senzaAste: !!(opzioni && opzioni.senzaAste) },
    giocatori: mescola(giocatori.map(g => ({
      id: g.id, nome: g.nome, pedina: g.pedina, soldi: regole.soldiIniziali, pos: 0,
      nebbia: false, tentativi: 0, carte: [], fallito: false, ultimoScambio: -99
    })), casuale),
    proprieta: {},
    banca: { casette: regole.casette, capannoni: regole.capannoni },
    mazzi: {},
    turno: 0, giro: 1, contaTurni: 1, doppi: 0, dadi: null,
    fase: 'tira', passo: 1, versioneStato: 1,
    mikado: null, costruite: [], // costruite: dove si è già costruito in questo turno
    carta: null, asta: null, codaAste: [], debiti: [], daFare: [], scambi: [], prossimoId: 1,
    registro: [], contaRegistro: 0, eventi: [], classifica: null, vincitore: null
  };
  for (let i = 0; i < N; i++) if (comprabile(i)) s.proprieta[i] = { di: null, case: 0, ipotecata: false };
  for (const m of Object.keys(carte)) s.mazzi[m] = mescola(carte[m].map((_, i) => i), casuale);
  if (opzioni && opzioni.mikado) {
    // Due bastoncini in più dei giocatori: anche l'ultimo ha da scegliere. Lunghezze tutte diverse, quindi niente pareggi.
    s.mikado = { bastoni: mescola(Array.from({ length: s.giocatori.length + 2 }, (_, i) => i + 1), casuale), scelte: {} };
    s.fase = 'mikado';
    annota(s, 'Si pescano i mikado: chi ha il più lungo comincia.');
  } else comincia(s);
  return s;
}
function comincia(s) {
  annota(s, `Pronti, partenza, ombra! Comincia ${corrente(s).nome}.`, corrente(s).id);
  evento(s, 'inizio', { chi: corrente(s).id });
}

/* ---------- mikado: decide l'ordine di gioco ---------- */

const mikadoLiberi = s => Array.from({ length: s.mikado.quanti || s.mikado.bastoni.length }, (_, i) => i).filter(i => !Object.values(s.mikado.scelte).includes(i));
function dopoMikado(s) {
  if (attesi(s).length) return;
  const { bastoni, scelte } = s.mikado;
  s.giocatori.sort((a, b) => bastoni[scelte[b.id]] - bastoni[scelte[a.id]]);
  s.turno = 0; s.mikado = null;
  evento(s, 'mikado', { bastoni, ordine: s.giocatori.map(g => ({ chi: g.id, bastone: scelte[g.id] })) });
  annota(s, `Dal mikado più lungo al più corto: ${s.giocatori.map(g => g.nome).join(', ')}.`);
  comincia(s);
  fase(s, 'tira');
}

/* ---------- movimento e caselle ---------- */

function muovi(s, g, passi) {
  const da = g.pos;
  g.pos = ((da + passi) % N + N) % N;
  evento(s, 'muovi', { chi: g.id, da, passi });
  if (passi > 0 && da + passi >= N) {
    incassa(s, g, regole.stipendioVia);
    annota(s, `${g.nome} passa dal VIA e ritira ${regole.stipendioVia} S.`, g.id);
  }
}

function inNebbia(s, g) {
  evento(s, 'nebbia', { chi: g.id, da: g.pos });
  g.pos = NEBBIA; g.nebbia = true; g.tentativi = 0;
  s.doppi = 0; s.daFare = [];
  annota(s, `Xe calà el caìgo: ${g.nome} è in nebbia.`, g.id);
}

function atterra(s, g, moltiplica = 1) {
  const i = g.pos, c = caselle[i];
  switch (c.tipo) {
    case 'paese': case 'stazione': case 'societa': {
      const p = s.proprieta[i];
      if (!p.di) { s.daFare.unshift({ tipo: 'compra', casella: i }); return; }
      if (p.di === g.id) { annota(s, `${g.nome} è a casa sua: ${c.nome}.`, g.id); return; }
      const padrone = giocatore(s, p.di);
      if (p.ipotecata) { annota(s, `${c.nome} è ipotecata: ${g.nome} non paga niente.`, g.id); return; }
      const quanto = affitto(s, i, s.dadi[0] + s.dadi[1]) * moltiplica;
      evento(s, 'affitto', { chi: g.id, a: padrone.id, quanto, casella: i });
      deve(s, g.id, padrone.id, quanto, `affitto di ${c.nome}`);
      return;
    }
    case 'tassa':
      deve(s, g.id, null, c.importo, c.nome);
      return;
    case 'imprevisti': case 'probabilita':
      s.daFare.unshift({ tipo: 'pesca', mazzo: c.tipo });
      return;
    case 'vaiInNebbia':
      inNebbia(s, g);
      return;
    case 'parcheggio':
      annota(s, `${g.nome} parcheggia in doppia fila davanti al bar.`, g.id);
      return;
    case 'prigione':
      annota(s, `${g.nome} passa in nebbia: solo de passajo.`, g.id);
  }
}

function applicaCarta(s, g, c) {
  const altri = vivi(s).filter(x => x.id !== g.id);
  if (c.soldi !== undefined) {
    for (const v of [].concat(c.soldi)) {
      if (v >= 0) incassa(s, g, v); else deve(s, g.id, null, -v, 'carta');
    }
  }
  if (c.daOgnuno) for (const x of altri) deve(s, x.id, g.id, c.daOgnuno, 'carta');
  if (c.aOgnuno) for (const x of altri) deve(s, g.id, x.id, c.aOgnuno, 'carta');
  if (c.perCasetta || c.perCapannone) {
    const e = edifici(s, g.id);
    deve(s, g.id, null, e.casette * (c.perCasetta || 0) + e.capannoni * (c.perCapannone || 0), 'lavori');
  }
  if (c.nebbia) inNebbia(s, g);
  else if (c.vaiA !== undefined) {
    const meta = indiceCasella(c.vaiA);
    muovi(s, g, (meta - g.pos + N) % N || N);
    atterra(s, g);
  } else if (c.indietro) {
    muovi(s, g, -c.indietro);
    atterra(s, g);
  } else if (c.prossimaStazione) {
    let passi = 1;
    while (caselle[(g.pos + passi) % N].tipo !== 'stazione') passi++;
    muovi(s, g, passi);
    atterra(s, g, c.prossimaStazione);
  }
}

/* ---------- la pompa: porta avanti la partita finché non serve qualcuno ---------- */

function avanti(s) {
  for (;;) {
    if (s.fase === 'finita') return;
    if (s.debiti.length) {
      const d = s.debiti[0], g = giocatore(s, d.da);
      if (g.soldi < d.quanto) { fase(s, 'debito'); return; }
      g.soldi -= d.quanto;
      evento(s, 'soldi', { chi: g.id, quanto: -d.quanto });
      const a = d.a && giocatore(s, d.a);
      if (a) incassa(s, a, d.quanto);
      annota(s, `${g.nome} paga ${d.quanto} S ${a ? aChi(a) : 'alla banca'} (${d.motivo}).`, g.id);
      s.debiti.shift();
      continue;
    }
    if (s.asta) { fase(s, 'asta'); return; }
    if (s.codaAste.length) { apriAsta(s, s.codaAste.shift()); continue; }
    if (corrente(s).fallito) { prossimoTurno(s); return; }
    const g = corrente(s);
    const f = s.daFare.shift();
    if (!f) { fase(s, s.doppi > 0 && !g.nebbia ? 'tira' : 'fine'); return; }
    if (f.tipo === 'compra') { fase(s, 'compra'); return; }
    if (f.tipo === 'muovi') { muovi(s, g, f.passi); atterra(s, g); continue; }
    if (f.tipo === 'pesca') {
      const id = s.mazzi[f.mazzo].shift();
      const c = carte[f.mazzo][id];
      if (!c.esciDallaNebbia) s.mazzi[f.mazzo].push(id);
      s.carta = { mazzo: f.mazzo, id, chi: g.id };
      evento(s, 'carta', { chi: g.id, mazzo: f.mazzo, id });
      annota(s, `${g.nome} pesca: ${c.testo} ${c.effetto}`, g.id);
      fase(s, 'carta');
      return;
    }
  }
}

function prossimoTurno(s) {
  s.doppi = 0; s.daFare = []; s.costruite = [];
  const prima = s.turno;
  do { s.turno = (s.turno + 1) % s.giocatori.length; } while (corrente(s).fallito);
  if (s.turno <= prima) {
    s.giro++;
    if (s.opzioni.giri && s.giro > s.opzioni.giri) {
      s.giro = s.opzioni.giri;
      annota(s, `Finiti i ${s.opzioni.giri} giri: si contano gli schei.`);
      concludi(s);
      return;
    }
  }
  s.contaTurni++;
  const g = corrente(s);
  s.scambi = s.scambi.filter(t => t.da !== g.id);
  evento(s, 'turno', { chi: g.id });
  fase(s, 'tira');
}

function concludi(s) {
  const inGioco = vivi(s).map(g => ({ id: g.id, patrimonio: patrimonio(s, g.id), soldi: g.soldi }))
    .sort((a, b) => b.patrimonio - a.patrimonio || b.soldi - a.soldi);
  const fuori = s.giocatori.filter(g => g.fallito).sort((a, b) => b.fallitoAl - a.fallitoAl)
    .map(g => ({ id: g.id, patrimonio: 0, soldi: 0 }));
  s.classifica = [...inGioco, ...fuori];
  s.vincitore = inGioco[0].id;
  s.asta = null; s.codaAste = []; s.debiti = []; s.daFare = []; s.scambi = []; s.carta = null;
  annota(s, `${giocatore(s, s.vincitore).nome} vince la partita. Paga da bere!`, s.vincitore);
  evento(s, 'vittoria', { chi: s.vincitore });
  fase(s, 'finita');
}

/* ---------- aste ---------- */

const minimo = a => a.offerta + regole.rilancioMinimo;
const puoRilanciare = (s, g) => !!s.asta && !g.fallito && g.id !== s.asta.leader &&
  !s.asta.fermi.includes(g.id) && g.soldi >= minimo(s.asta);

function apriAsta(s, casella) {
  s.asta = { id: s.prossimoId++, casella, offerta: 0, leader: null, fermi: [] };
  annota(s, `Asta per ${caselle[casella].nome}: chi offre?`);
  evento(s, 'asta', { casella });
  if (!s.giocatori.some(g => puoRilanciare(s, g))) assegnaAsta(s);
}

function assegnaAsta(s) {
  const a = s.asta;
  s.asta = null;
  if (a.leader) {
    const g = giocatore(s, a.leader);
    g.soldi -= a.offerta;
    evento(s, 'soldi', { chi: g.id, quanto: -a.offerta });
    s.proprieta[a.casella].di = g.id;
    annota(s, `${g.nome} si prende ${caselle[a.casella].nome} all'asta per ${a.offerta} S.`, g.id);
  } else {
    annota(s, `Nessuno vuole ${caselle[a.casella].nome}: resta alla banca.`);
  }
  evento(s, 'aggiudicata', { casella: a.casella, chi: a.leader, quanto: a.offerta });
}

function dopoOfferta(s) {
  if (s.giocatori.some(g => puoRilanciare(s, g))) return;
  assegnaAsta(s);
  avanti(s);
}

/* ---------- costruzioni e ipoteche: ogni funzione dice perché NON si può, o null ---------- */

const gestisce = (s, g) => !g.fallito && (
  (corrente(s).id === g.id && ['tira', 'compra', 'fine'].includes(s.fase)) ||
  (s.fase === 'debito' && s.debiti[0].da === g.id));

function vietatoCostruire(s, g, i) {
  if (corrente(s).id !== g.id || !['tira', 'fine'].includes(s.fase)) return 'Si costruisce solo nel proprio turno.';
  if (!comprabile(i) || caselle[i].tipo !== 'paese' || !possiede(s, g.id, i)) return 'Non è un tuo paese.';
  if (!gruppoCompleto(s, g.id, i)) return 'Ti serve il gruppo completo.';
  if (GRUPPO[i].some(j => s.proprieta[j].ipotecata)) return 'Nel gruppo c\'è un\'ipoteca: prima riscattala.';
  const n = s.proprieta[i].case;
  if (n >= 5) return 'C\'è già un capannone.';
  if (s.costruite && s.costruite.includes(i)) return 'Qui hai già costruito in questo turno: aspetta il prossimo.'; // manca nelle partite salvate prima
  if (GRUPPO[i].some(j => s.proprieta[j].case < n)) return 'Costruisci in modo uniforme: prima gli altri paesi del gruppo.';
  if (n === 4 ? s.banca.capannoni < 1 : s.banca.casette < 1) return n === 4 ? 'La banca ha finito i capannoni.' : 'La banca ha finito le casette.';
  if (g.soldi < costoCasa(i)) return 'Non hai abbastanza schei.';
  return null;
}
function vietatoVendere(s, g, i) {
  if (!gestisce(s, g)) return 'Adesso non puoi vendere.';
  if (!comprabile(i) || !possiede(s, g.id, i) || !s.proprieta[i].case) return 'Qui non c\'è niente da vendere.';
  const n = s.proprieta[i].case;
  if (GRUPPO[i].some(j => s.proprieta[j].case > n)) return 'Vendi in modo uniforme: prima dagli altri paesi del gruppo.';
  if (n === 5 && s.banca.casette < 4) return 'La banca non ha 4 casette da darti in cambio: vendi tutto il gruppo.';
  return null;
}
function vietatoSvuotare(s, g, i) {
  if (!gestisce(s, g)) return 'Adesso non puoi vendere.';
  if (!comprabile(i) || !possiede(s, g.id, i) || !gruppoEdificato(s, i)) return 'Qui non c\'è niente da vendere.';
  return null;
}
function vietatoIpotecare(s, g, i) {
  if (!gestisce(s, g)) return 'Adesso non puoi ipotecare.';
  if (!comprabile(i) || !possiede(s, g.id, i)) return 'Non è tua.';
  if (s.proprieta[i].ipotecata) return 'È già ipotecata.';
  if (gruppoEdificato(s, i)) return 'Prima vendi gli edifici del gruppo.';
  return null;
}
function vietatoRiscattare(s, g, i) {
  if (corrente(s).id !== g.id || !['tira', 'compra', 'fine'].includes(s.fase)) return 'Si riscatta solo nel proprio turno.';
  if (!comprabile(i) || !possiede(s, g.id, i) || !s.proprieta[i].ipotecata) return 'Non c\'è nessuna ipoteca da riscattare.';
  if (g.soldi < costoRiscatto(i)) return 'Non hai abbastanza schei.';
  return null;
}

function demolisciUna(s, g, i) {
  const p = s.proprieta[i];
  if (p.case === 5) { s.banca.capannoni++; s.banca.casette -= 4; } else s.banca.casette++;
  p.case--;
  incassa(s, g, Math.floor(costoCasa(i) / 2));
}
function demolisciGruppo(s, g, i) {
  let ricavo = 0;
  for (const j of GRUPPO[i]) {
    const p = s.proprieta[j];
    ricavo += p.case * Math.floor(costoCasa(j) / 2);
    if (p.case === 5) s.banca.capannoni++; else s.banca.casette += p.case;
    p.case = 0;
  }
  incassa(s, g, ricavo);
  return ricavo;
}
function ipoteca(s, g, i) {
  s.proprieta[i].ipotecata = true;
  incassa(s, g, valoreIpoteca(i));
  annota(s, `${g.nome} ipoteca ${caselle[i].nome} per ${valoreIpoteca(i)} S.`, g.id);
}

/** Vende e ipoteca il minimo indispensabile, partendo da ciò che rende meno. */
function racimola(s, g, quanto) {
  const perRendita = lista => lista.sort((a, b) => caselle[a].prezzo - caselle[b].prezzo);
  const ipotecabili = soloSciolte => perRendita(proprietaDi(s, g.id).filter(i =>
    !vietatoIpotecare(s, g, i) && (!soloSciolte || !gruppoCompleto(s, g.id, i))));
  while (g.soldi < quanto) {
    const sciolta = ipotecabili(true)[0];
    if (sciolta !== undefined) { ipoteca(s, g, sciolta); continue; }
    const vuota = ipotecabili(false)[0];
    if (vuota !== undefined) { ipoteca(s, g, vuota); continue; }
    const edificate = perRendita(proprietaDi(s, g.id).filter(i => s.proprieta[i].case));
    const una = edificate.find(i => !vietatoVendere(s, g, i));
    if (una !== undefined) { demolisciUna(s, g, una); annota(s, `${g.nome} vende un edificio ${aChi(caselle[una])}.`, g.id); continue; }
    if (edificate.length) { demolisciGruppo(s, g, edificate[0]); annota(s, `${g.nome} vende tutti gli edifici del gruppo ${gruppi[caselle[edificate[0]].gruppo].nome.toLowerCase()}.`, g.id); continue; }
    return;
  }
}

/* ---------- bancarotta ---------- */

/** Con `aste` la banca mette all'asta le proprietà che le tornano; altrimenti restano libere sul tabellone. */
function fallimento(s, g, aste) {
  const suo = s.debiti[0] && s.debiti[0].da === g.id ? s.debiti[0] : null;
  const creditore = suo && suo.a ? giocatore(s, suo.a) : null;
  const mie = proprietaDi(s, g.id);
  for (const i of mie) if (s.proprieta[i].case) demolisciGruppo(s, g, i);
  if (creditore) {
    if (g.soldi) incassa(s, creditore, g.soldi);
    creditore.carte.push(...g.carte);
    for (const i of mie) s.proprieta[i].di = creditore.id;
  } else {
    for (const c of g.carte) s.mazzi[c.mazzo].push(c.id);
    for (const i of mie) { s.proprieta[i].di = null; s.proprieta[i].ipotecata = false; }
    if (aste) s.codaAste.push(...mie);
  }
  g.soldi = 0; g.carte = []; g.fallito = true; g.fallitoAl = s.contaRegistro;
  g.nebbia = false;
  s.debiti = s.debiti.filter(d => d.da !== g.id && d.a !== g.id);
  if (corrente(s).id === g.id) {
    s.daFare = [];
    // La carta che stava leggendo, se era da tenere, torna nel mazzo.
    if (s.carta && carte[s.carta.mazzo][s.carta.id].esciDallaNebbia) s.mazzi[s.carta.mazzo].push(s.carta.id);
    s.carta = null;
  }
  annota(s, `${g.nome} va in bancarotta. ${creditore ? `Tutto ${aChi(creditore)}.` : aste ? 'La banca mette tutto all\'asta.' : 'Le sue proprietà tornano libere.'}`, g.id);
  evento(s, 'bancarotta', { chi: g.id, a: creditore ? creditore.id : null });
  if (vivi(s).length === 1) concludi(s);
}

/* ---------- scambi ---------- */

function leggiLato(l) {
  l = l && typeof l === 'object' ? l : {};
  const lista = Array.isArray(l.caselle) ? l.caselle : [];
  if (lista.length > N || !lista.every(comprabile)) no('Scambio non valido.');
  const soldi = l.soldi === undefined ? 0 : l.soldi, quanteCarte = l.carte === undefined ? 0 : l.carte;
  if (!Number.isInteger(soldi) || soldi < 0 || !Number.isInteger(quanteCarte) || quanteCarte < 0) no('Scambio non valido.');
  return { caselle: [...new Set(lista)].sort((a, b) => a - b), soldi, carte: quanteCarte };
}
const vuoto = l => !l.caselle.length && !l.soldi && !l.carte;

/** Controlla beni e persone; i soldi si guardano a parte perché vanno e vengono. */
function scambioImpossibile(s, t) {
  const da = giocatore(s, t.da), a = giocatore(s, t.a);
  if (!da || !a || da === a || da.fallito || a.fallito) return 'Con questo giocatore non si può scambiare.';
  for (const [g, l] of [[da, t.offre], [a, t.chiede]]) {
    if (l.caselle.some(i => !possiede(s, g.id, i))) return `${g.nome} non ha più quella proprietà.`;
    if (l.caselle.some(i => gruppoEdificato(s, i))) return 'Prima vanno venduti gli edifici del gruppo.';
    if (l.carte > g.carte.length) return `${g.nome} non ha quella carta.`;
  }
  return null;
}
function scambioScoperto(s, t) {
  for (const [id, l] of [[t.da, t.offre], [t.a, t.chiede]]) {
    const g = giocatore(s, id);
    if (l.soldi > g.soldi) return `${g.nome} non ha abbastanza schei.`;
  }
  if (s.fase === 'debito') {
    const d = s.debiti[0].da;
    const netto = d === t.da ? t.chiede.soldi - t.offre.soldi : d === t.a ? t.offre.soldi - t.chiede.soldi : 1;
    if (netto <= 0) return 'Chi ha un debito può scambiare solo per incassare schei.';
  }
  return null;
}
function proponi(s, g, az, sostituisce = null) {
  if (['mikado', 'asta', 'finita'].includes(s.fase)) no('Adesso non si può scambiare: aspetta un attimo.');
  const t = { id: s.prossimoId++, da: g.id, a: az.a, offre: leggiLato(az.offre), chiede: leggiLato(az.chiede) };
  const perche = scambioImpossibile(s, t) || scambioScoperto(s, t);
  if (perche) no(perche);
  if (vuoto(t.offre) || vuoto(t.chiede)) no('Ognuno deve mettere qualcosa sul piatto.');
  if (s.scambi.some(x => x.da === g.id && x.id !== sostituisce)) no('Hai già una proposta in giro: ritirala o aspetta la risposta.');
  if (sostituisce) s.scambi = s.scambi.filter(x => x.id !== sostituisce);
  s.scambi.push(t);
  g.ultimoScambio = s.contaTurni;
  annota(s, `${g.nome} ${sostituisce ? 'rilancia' : 'propone uno scambio'} ${aChi(giocatore(s, t.a))}.`, g.id);
  evento(s, 'proposta', { chi: g.id, a: t.a, id: t.id });
}
const trovaScambio = (s, id) => s.scambi.find(t => t.id === id) || no('Questa proposta non c\'è più.', 'vecchia');

/* ---------- azioni ---------- */

function turnoIn(s, g, ...fasi) {
  if (corrente(s).id !== g.id) no('Non è il tuo turno.', 'turno');
  if (!fasi.includes(s.fase)) no('Adesso non si può fare.', 'fase');
}
function esegui(perche, fn) { if (perche) no(perche); fn(); }

const AZIONI = {
  mikado(s, g, az) {
    if (s.fase !== 'mikado') no('I mikado sono già stati pescati.', 'vecchia');
    if (s.mikado.scelte[g.id] !== undefined) no('Il tuo mikado l\'hai già pescato.', 'vecchia');
    if (!Number.isInteger(az.bastone) || az.bastone < 0 || az.bastone >= s.mikado.bastoni.length) no('Scegli un mikado.');
    if (!mikadoLiberi(s).includes(az.bastone)) no('Te l\'hanno soffiato: scegline un altro.', 'preso');
    s.mikado.scelte[g.id] = az.bastone;
    dopoMikado(s);
  },

  tira(s, g, az, casuale) {
    turnoIn(s, g, 'tira');
    const d = [1 + casuale(6), 1 + casuale(6)], doppio = d[0] === d[1];
    s.dadi = d;
    evento(s, 'dadi', { chi: g.id, dadi: d });
    if (g.nebbia) {
      if (doppio) {
        g.nebbia = false; g.tentativi = 0; s.doppi = 0;
        annota(s, `${g.nome} fa doppio ${d[0]} ed esce dalla nebbia.`, g.id);
      } else {
        g.tentativi++;
        if (g.tentativi < regole.tentativiNebbia) {
          annota(s, `${g.nome} tira ${d[0]} e ${d[1]}: ancora nebbia (tentativo ${g.tentativi} di ${regole.tentativiNebbia}).`, g.id);
          avanti(s);
          return;
        }
        g.nebbia = false; g.tentativi = 0;
        annota(s, `${g.nome} non trova la strada: paga ed esce dalla nebbia.`, g.id);
        deve(s, g.id, null, regole.uscitaNebbia, 'uscita dalla nebbia');
      }
      s.daFare.push({ tipo: 'muovi', passi: d[0] + d[1] });
      avanti(s);
      return;
    }
    s.doppi = doppio ? s.doppi + 1 : 0;
    if (s.doppi === 3) {
      annota(s, `Terzo doppio di fila per ${g.nome}: troppo cul.`, g.id);
      inNebbia(s, g);
    } else {
      annota(s, `${g.nome} tira ${d[0]} e ${d[1]}${doppio ? ': doppio!' : '.'}`, g.id);
      s.daFare.push({ tipo: 'muovi', passi: d[0] + d[1] });
    }
    avanti(s);
  },

  pagaNebbia(s, g) {
    turnoIn(s, g, 'tira');
    if (!g.nebbia) no('Non sei in nebbia.');
    if (g.soldi < regole.uscitaNebbia) no('Non hai abbastanza schei.');
    g.soldi -= regole.uscitaNebbia; g.nebbia = false; g.tentativi = 0;
    evento(s, 'soldi', { chi: g.id, quanto: -regole.uscitaNebbia });
    annota(s, `${g.nome} paga ${regole.uscitaNebbia} S ed esce dalla nebbia.`, g.id);
    fase(s, 'tira');
  },

  usaCarta(s, g) {
    turnoIn(s, g, 'tira');
    if (!g.nebbia) no('Non sei in nebbia.');
    if (!g.carte.length) no('Non hai carte per uscire dalla nebbia.');
    const c = g.carte.shift();
    s.mazzi[c.mazzo].push(c.id);
    g.nebbia = false; g.tentativi = 0;
    annota(s, `${g.nome} usa la carta ed esce gratis dalla nebbia.`, g.id);
    fase(s, 'tira');
  },

  compra(s, g) {
    turnoIn(s, g, 'compra');
    const c = caselle[g.pos];
    if (g.soldi < c.prezzo) no('Non hai abbastanza schei: ipoteca qualcosa o rinuncia.');
    g.soldi -= c.prezzo;
    s.proprieta[g.pos].di = g.id;
    evento(s, 'soldi', { chi: g.id, quanto: -c.prezzo });
    evento(s, 'acquisto', { chi: g.id, casella: g.pos });
    annota(s, `${g.nome} compra ${c.nome} per ${c.prezzo} S.`, g.id);
    avanti(s);
  },

  rifiuta(s, g) {
    turnoIn(s, g, 'compra');
    annota(s, `${g.nome} non compra ${caselle[g.pos].nome}${s.opzioni.senzaAste ? ': resta libera' : ''}.`, g.id);
    if (!s.opzioni.senzaAste) s.codaAste.push(g.pos);
    avanti(s);
  },

  leggiCarta(s, g) {
    turnoIn(s, g, 'carta');
    const { mazzo, id } = s.carta, c = carte[mazzo][id];
    s.carta = null;
    if (c.esciDallaNebbia) g.carte.push({ mazzo, id });
    applicaCarta(s, g, c);
    avanti(s);
  },

  passaTurno(s, g) {
    turnoIn(s, g, 'fine');
    prossimoTurno(s);
  },

  offri(s, g, az) {
    if (!s.asta || (az.asta !== undefined && az.asta !== s.asta.id)) no('L\'asta è già finita.', 'vecchia');
    if (s.asta.leader === g.id) no('L\'offerta più alta è già tua.');
    if (g.fallito || s.asta.fermi.includes(g.id)) no('Sei fuori da questa asta.');
    if (!Number.isInteger(az.quanto)) no('Offerta non valida.');
    if (az.quanto < minimo(s.asta)) no(`Qualcuno ti ha preceduto: ora servono almeno ${minimo(s.asta)} S.`, 'superata');
    if (az.quanto > g.soldi) no('Non hai abbastanza schei.');
    s.asta.offerta = az.quanto; s.asta.leader = g.id;
    evento(s, 'offerta', { chi: g.id, quanto: az.quanto });
    dopoOfferta(s);
  },

  fermati(s, g, az) {
    if (!s.asta || (az.asta !== undefined && az.asta !== s.asta.id)) no('L\'asta è già finita.', 'vecchia');
    if (s.asta.leader === g.id) no('L\'offerta più alta è tua: non puoi ritirarti.');
    if (g.fallito || s.asta.fermi.includes(g.id)) no('Sei già fuori da questa asta.');
    s.asta.fermi.push(g.id);
    dopoOfferta(s);
  },

  costruisci(s, g, az) {
    if (az.case !== undefined && comprabile(az.casella) && s.proprieta[az.casella].case !== az.case) no('Già fatto.', 'vecchia');
    esegui(vietatoCostruire(s, g, az.casella), () => {
      const p = s.proprieta[az.casella];
      g.soldi -= costoCasa(az.casella);
      evento(s, 'soldi', { chi: g.id, quanto: -costoCasa(az.casella) });
      if (p.case === 4) { s.banca.capannoni--; s.banca.casette += 4; } else s.banca.casette--;
      p.case++;
      s.costruite = [...(s.costruite || []), az.casella];
      evento(s, 'cantiere', { chi: g.id, casella: az.casella, case: p.case });
      annota(s, `${g.nome} costruisce ${p.case === 5 ? 'un capannone' : 'una casetta a schiera'} ${aChi(caselle[az.casella])}.`, g.id);
    });
  },

  vendi(s, g, az) {
    if (az.case !== undefined && comprabile(az.casella) && s.proprieta[az.casella].case !== az.case) no('Già fatto.', 'vecchia');
    esegui(vietatoVendere(s, g, az.casella), () => {
      demolisciUna(s, g, az.casella);
      annota(s, `${g.nome} vende un edificio ${aChi(caselle[az.casella])}.`, g.id);
      if (s.fase === 'debito') avanti(s);
    });
  },

  svuotaGruppo(s, g, az) {
    esegui(vietatoSvuotare(s, g, az.casella), () => {
      demolisciGruppo(s, g, az.casella);
      annota(s, `${g.nome} vende tutti gli edifici del gruppo ${gruppi[caselle[az.casella].gruppo].nome.toLowerCase()}.`, g.id);
      if (s.fase === 'debito') avanti(s);
    });
  },

  ipoteca(s, g, az) {
    esegui(vietatoIpotecare(s, g, az.casella), () => {
      ipoteca(s, g, az.casella);
      if (s.fase === 'debito') avanti(s);
    });
  },

  riscatta(s, g, az) {
    esegui(vietatoRiscattare(s, g, az.casella), () => {
      g.soldi -= costoRiscatto(az.casella);
      evento(s, 'soldi', { chi: g.id, quanto: -costoRiscatto(az.casella) });
      s.proprieta[az.casella].ipotecata = false;
      annota(s, `${g.nome} riscatta ${caselle[az.casella].nome} per ${costoRiscatto(az.casella)} S.`, g.id);
    });
  },

  racimola(s, g) {
    if (s.fase !== 'debito' || s.debiti[0].da !== g.id) no('Non hai debiti da pagare.');
    if (liquidabile(s, g.id) < s.debiti[0].quanto) no('Neanche vendendo tutto ce la fai.');
    racimola(s, g, s.debiti[0].quanto);
    avanti(s);
  },

  bancarotta(s, g) {
    if (s.fase !== 'debito' || s.debiti[0].da !== g.id) no('Non hai debiti da pagare.');
    if (liquidabile(s, g.id) >= s.debiti[0].quanto) no('Puoi ancora pagare: vendi o ipoteca qualcosa.');
    fallimento(s, g, !s.opzioni.senzaAste);
    avanti(s);
  },

  /** Bancarotta per scelta, anche fuori dal proprio turno: va tutto alla banca, o a chi si doveva pagare. */
  arrenditi(s, g) {
    if (['mikado', 'asta'].includes(s.fase)) no('Adesso non puoi: aspetta un attimo.');
    const suoTurno = corrente(s).id === g.id, debito = s.debiti[0];
    fallimento(s, g, false);
    // Gli altri continuano da dove erano; si va avanti solo se si aspettava proprio lui, o un pagamento a lui.
    if (suoTurno || (debito && s.debiti[0] !== debito)) avanti(s);
  },

  proponi(s, g, az) { proponi(s, g, az); },

  controproponi(s, g, az) {
    // La proposta può scadere mentre l'altro compone il rilancio: allora parte come proposta nuova.
    if (az.a !== undefined && !s.scambi.some(x => x.id === az.scambio)) return proponi(s, g, az);
    const t = trovaScambio(s, az.scambio);
    if (t.a !== g.id) no('Questa proposta non è per te.');
    proponi(s, g, { a: t.da, offre: az.offre, chiede: az.chiede }, t.id);
  },

  accetta(s, g, az) {
    const t = trovaScambio(s, az.scambio);
    if (t.a !== g.id) no('Questa proposta non è per te.');
    if (['asta', 'finita'].includes(s.fase)) no('Aspetta la fine dell\'asta.');
    const perche = scambioImpossibile(s, t) || scambioScoperto(s, t);
    if (perche) no(perche);
    const da = giocatore(s, t.da);
    const passa = (x, y, l) => {
      for (const i of l.caselle) s.proprieta[i].di = y.id;
      x.soldi -= l.soldi; y.soldi += l.soldi;
      y.carte.push(...x.carte.splice(0, l.carte));
    };
    // Le carte si staccano prima, così nessuno restituisce quella appena ricevuta.
    const mie = g.carte.splice(0, t.chiede.carte);
    passa(da, g, t.offre);
    passa(g, da, { ...t.chiede, carte: 0 });
    da.carte.push(...mie);
    const netto = t.offre.soldi - t.chiede.soldi;
    if (netto) { evento(s, 'soldi', { chi: g.id, quanto: netto }); evento(s, 'soldi', { chi: da.id, quanto: -netto }); }
    s.scambi = s.scambi.filter(x => x.id !== t.id);
    annota(s, `Affare fatto tra ${da.nome} e ${g.nome}: ${descrivi(t.offre)} per ${descrivi(t.chiede)}.`, g.id);
    evento(s, 'affare', { chi: g.id, a: da.id });
    if (s.fase === 'debito') avanti(s);
  },

  rifiutaScambio(s, g, az) {
    const t = trovaScambio(s, az.scambio);
    if (t.a !== g.id && t.da !== g.id) no('Questa proposta non è tua.');
    s.scambi = s.scambi.filter(x => x.id !== t.id);
    annota(s, t.da === g.id ? `${g.nome} ritira la proposta.` : `${g.nome} rifiuta lo scambio di ${giocatore(s, t.da).nome}.`, g.id);
    if (t.a === g.id) evento(s, 'rifiuto', { chi: g.id, a: t.da });
  }
};

function descrivi(l) {
  const pezzi = l.caselle.map(i => caselle[i].nome);
  if (l.soldi) pezzi.push(`${l.soldi} S`);
  if (l.carte) pezzi.push(l.carte === 1 ? 'una carta nebbia' : `${l.carte} carte nebbia`);
  return pezzi.join(' + ') || 'niente';
}

// Azioni legate a un momento preciso: chi le invia deve indicare il passo che vedeva.
const AZIONI_DI_PASSO = ['tira', 'pagaNebbia', 'usaCarta', 'compra', 'rifiuta', 'leggiCarta', 'passaTurno', 'racimola', 'bancarotta'];

/** Copia profonda. Le voci del registro non cambiano mai: si copia solo la lista, ed è molto più veloce. */
const clona = v => {
  if (v === null || typeof v !== 'object') return v;
  if (Array.isArray(v)) return v.map(clona);
  const r = {};
  for (const k in v) r[k] = clona(v[k]);
  return r;
};
function copia(stato) {
  const { registro, eventi, ...resto } = stato;
  const s = clona(resto);
  s.registro = registro.slice();
  s.eventi = [];
  return s;
}
function chiudi(s) {
  s.scambi = s.scambi.filter(t => !scambioImpossibile(s, t));
  s.versioneStato++;
  return s;
}

function agisci(stato, id, azione, casuale) {
  if (stato.fase === 'finita') no('La partita è finita.', 'finita');
  if (!azione || typeof azione !== 'object' || !Object.hasOwn(AZIONI, azione.tipo)) no('Azione sconosciuta.');
  if (azione.passo !== undefined && azione.passo !== stato.passo) no('Già fatto.', 'vecchia');
  const s = copia(stato);
  const g = giocatore(s, id);
  if (!g) no('Non sei in questa partita.');
  if (g.fallito) no('Sei in bancarotta: ormai guardi e commenti.');
  AZIONI[azione.tipo](s, g, azione, casuale);
  return chiudi(s);
}

/** Chiamata da chi tiene l'orologio quando il conto alla rovescia dell'asta finisce. */
function scadeAsta(stato, idAsta) {
  if (!stato.asta || stato.asta.id !== idAsta) return stato;
  const s = copia(stato);
  assegnaAsta(s);
  avanti(s);
  return chiudi(s);
}

/** Quando il tempo per scegliere finisce, chi manca prende un mikado a caso. */
function scadeMikado(stato, casuale) {
  if (stato.fase !== 'mikado') return stato;
  const s = copia(stato);
  for (const id of attesi(s)) { const liberi = mikadoLiberi(s); s.mikado.scelte[id] = liberi[casuale(liberi.length)]; }
  dopoMikado(s);
  return chiudi(s);
}

/** Cosa può fare adesso un giocatore: serve al gioco per accendere i pulsanti giusti. */
function possibili(s, id) {
  const g = giocatore(s, id);
  if (!g || g.fallito || s.fase === 'finita') return { tocca: false };
  const mie = proprietaDi(s, id), io = corrente(s).id === id;
  const debitore = s.fase === 'debito' && s.debiti[0].da === id;
  const r = {
    tocca: attesi(s).includes(id),
    costruisci: mie.filter(i => !vietatoCostruire(s, g, i)),
    vendi: mie.filter(i => !vietatoVendere(s, g, i)),
    svuota: mie.filter(i => !vietatoSvuotare(s, g, i)),
    ipoteca: mie.filter(i => !vietatoIpotecare(s, g, i)),
    riscatta: mie.filter(i => !vietatoRiscattare(s, g, i)),
    scambia: !['mikado', 'asta', 'finita'].includes(s.fase),
    arrenditi: !['mikado', 'asta', 'finita'].includes(s.fase)
  };
  if (io && s.fase === 'tira' && g.nebbia) {
    r.pagaNebbia = g.soldi >= regole.uscitaNebbia;
    r.usaCarta = g.carte.length > 0;
  }
  if (io && s.fase === 'compra') r.compra = g.soldi >= caselle[g.pos].prezzo;
  if (debitore) r.salvabile = liquidabile(s, id) >= s.debiti[0].quanto;
  if (s.asta) r.offri = puoRilanciare(s, g) ? minimo(s.asta) : 0;
  return r;
}

/** Stato da mandare ai giocatori: senza l'ordine dei mazzi e le lunghezze dei mikado, che sono segreti. */
function pubblico(s) {
  const { mazzi, daFare, ...resto } = s;
  return {
    ...resto,
    mikado: s.mikado ? { quanti: s.mikado.bastoni.length, scelte: s.mikado.scelte } : null,
    mazzi: Object.fromEntries(Object.entries(mazzi).map(([k, v]) => [k, v.length])),
    // Affitto che si paga adesso su ogni casella posseduta; per le società è il moltiplicatore dei dadi.
    affitti: Object.fromEntries(Object.keys(s.proprieta).filter(i => s.proprieta[i].di).map(i => [i, affitto(s, Number(i), 1)])),
    patrimoni: Object.fromEntries(s.giocatori.map(g => [g.id, g.fallito ? 0 : patrimonio(s, g.id)]))
  };
}

/** Controlli di coerenza usati dai test. Restituisce la lista dei problemi. */
function verifica(s) {
  const guai = [];
  let casette = s.banca.casette, capannoni = s.banca.capannoni;
  if (casette < 0 || capannoni < 0) guai.push('banca in rosso di edifici');
  for (const g of s.giocatori) {
    if (!Number.isInteger(g.soldi) || g.soldi < 0) guai.push(`${g.nome} ha saldo ${g.soldi}`);
    if (g.fallito && (g.soldi || g.carte.length || proprietaDi(s, g.id).length)) guai.push(`${g.nome} è fallito ma possiede ancora qualcosa`);
    if (g.nebbia && g.pos !== NEBBIA) guai.push(`${g.nome} in nebbia fuori posto`);
  }
  if (Object.keys(s.proprieta).length !== caselle.filter((_, i) => comprabile(i)).length) guai.push('proprietà mancanti');
  for (const [k, p] of Object.entries(s.proprieta)) {
    const i = Number(k);
    if (p.di !== null && !giocatore(s, p.di)) guai.push(`padrone inesistente per ${caselle[i].nome}`);
    if (p.case < 0 || p.case > 5) guai.push('numero di edifici assurdo');
    if (p.case === 5) capannoni++; else casette += p.case;
    if (p.case) {
      if (!gruppoCompleto(s, p.di, i)) guai.push(`edifici senza gruppo a ${caselle[i].nome}`);
      if (GRUPPO[i].some(j => Math.abs(s.proprieta[j].case - p.case) > 1)) guai.push('costruzione non uniforme');
      if (GRUPPO[i].some(j => s.proprieta[j].ipotecata)) guai.push('edifici su gruppo ipotecato');
    }
    if (!p.di && (p.case || p.ipotecata)) guai.push(`${caselle[i].nome} della banca non è pulita`);
  }
  if (casette !== regole.casette || capannoni !== regole.capannoni) guai.push(`edifici non tornano: ${casette}/${capannoni}`);
  for (const m of Object.keys(carte)) {
    const tutte = [...s.mazzi[m], ...s.giocatori.flatMap(g => g.carte.filter(c => c.mazzo === m).map(c => c.id))];
    if (s.carta && s.carta.mazzo === m && carte[m][s.carta.id].esciDallaNebbia) tutte.push(s.carta.id);
    if (tutte.length !== carte[m].length || new Set(tutte).size !== tutte.length) guai.push(`mazzo ${m} non torna`);
  }
  if (s.fase !== 'finita' && s.fase !== 'debito' && s.debiti.length) guai.push('debito irrisolto');
  if ((s.fase === 'mikado') !== !!s.mikado) guai.push('mikado fuori posto');
  if (s.fase !== 'finita' && !attesi(s).length) guai.push('nessuno può muovere');
  return guai;
}

module.exports = {
  ErroreRegola, AZIONI_DI_PASSO, NEBBIA, GRUPPO, creaPartita, agisci, scadeAsta, scadeMikado, mikadoLiberi, possibili, pubblico, verifica,
  attesi, giocatore, corrente, vivi, proprietaDi, possiede, affitto, edifici, liquidabile, patrimonio, minimo,
  puoRilanciare, gruppoCompleto, gruppoEdificato, costoCasa, costoRiscatto, valoreIpoteca, comprabile,
  vietatoCostruire, vietatoRiscattare
};
