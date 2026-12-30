'use strict';
/*
 * BASSOPOLI: il bot. decidi(stato, id, casuale) restituisce un'azione valida, oppure null
 * se in questo momento non tocca a lui. Vede solo ciò che vedrebbe un giocatore.
 */
const { caselle, regole } = require('./data');
const M = require('./engine');

const RISERVA = 150;
const VALORE_STAZIONI = [0, 200, 460, 780, 1150];
const VALORE_SOCIETA = [0, 140, 340];
const VALORE_CARTA = 45;

/** Più affitti pericolosi ci sono in giro, più contanti conviene tenere. */
function riserva(s, id) {
  let peggio = 0;
  for (const [k, p] of Object.entries(s.proprieta)) {
    if (p.di && p.di !== id && caselle[k].tipo === 'paese') peggio = Math.max(peggio, M.affitto(s, Number(k), 7));
  }
  return Math.min(450, Math.max(RISERVA, Math.round(peggio * 0.45)));
}

/** Quanto vale, per il bot, un insieme di beni: i gruppi completi valgono molto di più della somma. */
function valore(s, mie, soldi, quanteCarte) {
  const insieme = new Set(mie);
  let v = soldi + quanteCarte * VALORE_CARTA;
  const visti = new Set();
  for (const i of mie) {
    const c = caselle[i], gruppo = M.GRUPPO[i];
    if (s.proprieta[i].ipotecata) v -= M.costoRiscatto(i);
    if (visti.has(gruppo[0])) continue;
    visti.add(gruppo[0]);
    const quante = gruppo.filter(j => insieme.has(j)).length;
    if (c.tipo === 'stazione') v += VALORE_STAZIONI[quante];
    else if (c.tipo === 'societa') v += VALORE_SOCIETA[quante];
    else {
      const somma = gruppo.reduce((t, j) => t + (insieme.has(j) ? caselle[j].prezzo : 0), 0);
      const mancano = gruppo.length - quante;
      v += somma * (mancano === 0 ? 2.1 : mancano === 1 ? 1.2 : 1);
    }
  }
  return v;
}
const valoreDi = (s, g, meno = [], piu = [], dSoldi = 0, dCarte = 0) =>
  valore(s, M.proprietaDi(s, g.id).filter(i => !meno.includes(i)).concat(piu), g.soldi + dSoldi, g.carte.length + dCarte);

/** Quanto ci guadagna `g` da uno scambio in cui dà `da` e riceve `prende`. */
const guadagno = (s, g, da, prende) =>
  valoreDi(s, g, da.caselle, prende.caselle, prende.soldi - da.soldi, prende.carte - da.carte) - valoreDi(s, g);

/** Quanto vale una singola casella per `g`, contando gruppi da completare o da bloccare agli altri. */
function valoreCasella(s, g, i) {
  let v = valoreDi(s, g, [], [i]) - valoreDi(s, g);
  const rivale = M.vivi(s).find(x => x.id !== g.id && caselle[i].tipo === 'paese' &&
    M.GRUPPO[i].every(j => j === i || M.possiede(s, x.id, j)));
  if (rivale) v = Math.max(v, caselle[i].prezzo * 1.4);
  return v;
}

function valutaScambio(s, g, t) {
  const altro = M.giocatore(s, t.da);
  if (t.chiede.soldi > g.soldi || t.offre.soldi > altro.soldi) return false;
  if (t.chiede.soldi > 0 && g.soldi - t.chiede.soldi + t.offre.soldi < RISERVA) return false;
  const mio = guadagno(s, g, t.chiede, t.offre), suo = guadagno(s, altro, t.offre, t.chiede);
  return mio >= 25 && suo <= mio * 2.5 + 120;
}

/** Cerca la casella che gli completa un gruppo e prepara un'offerta equilibrata. */
function cercaScambio(s, g, scorta) {
  const lato = (c, soldi) => ({ caselle: c, soldi, carte: 0 });
  let meglio = null;
  for (const mia of M.proprietaDi(s, g.id)) {
    const gruppo = M.GRUPPO[mia];
    if (caselle[mia].tipo !== 'paese') continue;
    const mancanti = gruppo.filter(j => !M.possiede(s, g.id, j));
    if (mancanti.length !== 1) continue;
    const voglio = mancanti[0], padrone = s.proprieta[voglio].di;
    if (!padrone) continue;
    const altro = M.giocatore(s, padrone);
    const merce = [null, ...M.proprietaDi(s, g.id).filter(i => !gruppo.includes(i) && !M.gruppoEdificato(s, i) &&
      !M.gruppoCompleto(s, g.id, i))];
    for (const m of merce) {
      const do_ = m === null ? [] : [m];
      const suo = guadagno(s, altro, lato([voglio], 0), lato(do_, 0));
      const mio = guadagno(s, g, lato(do_, 0), lato([voglio], 0));
      const totale = suo + mio;
      if (totale < 60) continue;
      // I soldi pareggiano: all'altro va circa il 45% del vantaggio comune.
      let soldi = Math.round((totale * 0.45 - suo) / 10) * 10;
      soldi = soldi > 0 ? Math.min(soldi, Math.floor(Math.max(0, g.soldi - scorta) / 10) * 10)
        : -Math.min(-soldi, Math.floor(Math.max(0, altro.soldi - RISERVA) / 10) * 10);
      const offre = lato(do_, Math.max(0, soldi)), chiede = lato([voglio], Math.max(0, -soldi));
      if (!offre.caselle.length && !offre.soldi) continue;
      const utile = guadagno(s, g, offre, chiede);
      if (utile < 25 || guadagno(s, altro, chiede, offre) < 25) continue;
      if (!meglio || utile > meglio.utile) meglio = { utile, azione: { tipo: 'proponi', a: altro.id, offre, chiede } };
    }
  }
  return meglio && meglio.azione;
}

function gestisci(s, g) {
  const scorta = riserva(s, g.id);
  // 1. Costruire: prima dove si può arrivare a 3 casette, il punto in cui gli affitti fanno male.
  const cantieri = M.proprietaDi(s, g.id)
    .filter(i => !M.vietatoCostruire(s, g, i) && g.soldi - M.costoCasa(i) >= scorta)
    .sort((a, b) => (s.proprieta[a].case >= 3) - (s.proprieta[b].case >= 3) || caselle[b].prezzo - caselle[a].prezzo);
  if (cantieri.length) return { tipo: 'costruisci', casella: cantieri[0], case: s.proprieta[cantieri[0]].case };
  // 2. Riscattare: prima i gruppi completi, che bloccano i cantieri.
  const ipoteche = M.proprietaDi(s, g.id)
    .filter(i => !M.vietatoRiscattare(s, g, i))
    .sort((a, b) => M.gruppoCompleto(s, g.id, b) - M.gruppoCompleto(s, g.id, a) || caselle[b].prezzo - caselle[a].prezzo);
  for (const i of ipoteche) {
    const margine = M.gruppoCompleto(s, g.id, i) ? 0 : 150;
    if (g.soldi - M.costoRiscatto(i) >= scorta + margine) return { tipo: 'riscatta', casella: i };
  }
  return null;
}

function decidi(s, id, casuale) {
  const g = M.giocatore(s, id);
  if (!g || g.fallito || s.fase === 'finita') return null;

  if (s.fase === 'mikado') {
    if (!M.attesi(s).includes(id)) return null;
    const liberi = M.mikadoLiberi(s);
    return { tipo: 'mikado', bastone: liberi[casuale(liberi.length)] };
  }
  if (s.fase === 'asta') {
    if (!M.puoRilanciare(s, g)) return null;
    const minimo = M.minimo(s.asta), asta = s.asta.id;
    const tetto = Math.min(valoreCasella(s, g, s.asta.casella) * 0.95, g.soldi - 60);
    if (minimo > tetto) return { tipo: 'fermati', asta };
    const slancio = [0, 0, 10, 20][casuale(4)];
    return { tipo: 'offri', asta, quanto: Math.min(minimo + slancio, Math.max(minimo, Math.floor(tetto))) };
  }

  // Le proposte ricevute non bloccano nessuno, ma è buona educazione rispondere.
  const proposta = s.scambi.find(t => t.a === id);
  if (proposta) {
    const inDebito = s.fase === 'debito' && [proposta.da, proposta.a].includes(s.debiti[0].da);
    return { tipo: !inDebito && valutaScambio(s, g, proposta) ? 'accetta' : 'rifiutaScambio', scambio: proposta.id };
  }
  if (!M.attesi(s).includes(id)) return null;

  switch (s.fase) {
    case 'debito':
      return { tipo: M.liquidabile(s, id) >= s.debiti[0].quanto ? 'racimola' : 'bancarotta' };
    case 'carta':
      return { tipo: 'leggiCarta' };
    case 'compra': {
      const c = caselle[g.pos], resta = g.soldi - c.prezzo;
      const speciale = valoreCasella(s, g, g.pos) >= c.prezzo * 1.35;
      return { tipo: resta >= (speciale ? 20 : Math.min(riserva(s, id), 200)) ? 'compra' : 'rifiuta' };
    }
    case 'tira': {
      const lavoro = gestisci(s, g);
      if (lavoro) return lavoro;
      if (g.nebbia) {
        // All'inizio conviene uscire e comprare; quando la Bassa è piena di capannoni si sta bene in nebbia.
        const libere = Object.values(s.proprieta).filter(p => !p.di).length;
        if (libere > 4 || riserva(s, id) <= RISERVA) {
          if (g.carte.length) return { tipo: 'usaCarta' };
          if (g.soldi >= regole.uscitaNebbia + RISERVA) return { tipo: 'pagaNebbia' };
        }
      }
      return { tipo: 'tira' };
    }
    case 'fine': {
      const lavoro = gestisci(s, g);
      if (lavoro) return lavoro;
      if (s.contaTurni - g.ultimoScambio >= 3 * s.giocatori.length && !s.scambi.some(t => t.da === id)) {
        const idea = cercaScambio(s, g, riserva(s, id));
        if (idea) return idea;
      }
      return { tipo: 'passaTurno' };
    }
  }
  return null;
}

/** Mossa sicura, nel caso la decisione venga respinta: così la partita non si ferma mai. */
function ripiego(s, id) {
  const g = M.giocatore(s, id);
  if (!g || g.fallito) return null;
  if (s.fase === 'asta') return M.puoRilanciare(s, g) ? { tipo: 'fermati', asta: s.asta.id } : null;
  if (!M.attesi(s).includes(id)) return null;
  switch (s.fase) {
    case 'mikado': return { tipo: 'mikado', bastone: M.mikadoLiberi(s)[0] };
    case 'debito': return { tipo: M.liquidabile(s, id) >= s.debiti[0].quanto ? 'racimola' : 'bancarotta' };
    case 'carta': return { tipo: 'leggiCarta' };
    case 'compra': return { tipo: 'rifiuta' };
    case 'tira': return { tipo: 'tira' };
    case 'fine': return { tipo: 'passaTurno' };
  }
  return null;
}

module.exports = { decidi, ripiego };
