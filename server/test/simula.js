'use strict';
// Partite tra soli bot, divise su più thread: node test/simula.js [quante] [limite turni]
const { Worker, isMainThread, parentPort, workerData } = require('worker_threads');
const M = require('../engine');
const bot = require('../bot');
const { pedine, nomiBot } = require('../data');
const caso = require('./caso');

function gioca(n, limite, conti) {
  const rnd = caso(1000 + n), numero = 2 + n % 5, giri = n % 4 === 3 ? 20 : 0;
  let s = M.creaPartita(pedine.slice(0, numero).map((p, i) => ({ id: 'p' + i, nome: nomiBot[i], pedina: p.id })), { giri, senzaAste: n % 3 === 2, mikado: n % 2 === 0 }, rnd); // una su tre senza aste
  let mosse = 0;
  try {
    while (s.fase !== 'finita' && s.contaTurni < limite) {
      if (++mosse > limite * 60) throw new Error('troppe mosse: la partita gira a vuoto');
      // Ogni tanto l'asta scade da sola, come quando finisce il conto alla rovescia.
      if (s.asta && rnd(40) === 0) s = M.scadeAsta(s, s.asta.id);
      else if (s.mikado && rnd(10) === 0) s = M.scadeMikado(s, rnd);
      // In una partita su cinque ogni tanto qualcuno si arrende, nel momento più scomodo.
      else if (n % 5 === 4 && rnd(400) === 0) {
        const stufi = s.giocatori.filter(g => M.possibili(s, g.id).arrenditi);
        if (stufi.length) { conti.azioni.arrenditi = (conti.azioni.arrenditi || 0) + 1; s = M.agisci(s, stufi[rnd(stufi.length)].id, { tipo: 'arrenditi' }, rnd); }
      }
      else {
        // Si parte da un giocatore a caso: così le aste e gli scambi arrivano in ordine sparso.
        const inizio = rnd(numero);
        let chi, az = null;
        for (let k = 0; k < numero && !az; k++) {
          chi = s.giocatori[(inizio + k) % numero].id;
          az = bot.decidi(s, chi, rnd);
        }
        if (!az) throw new Error('nessun bot sa cosa fare in fase ' + s.fase);
        conti.azioni[az.tipo] = (conti.azioni[az.tipo] || 0) + 1;
        s = M.agisci(s, chi, az, rnd);
      }
      const guai = M.verifica(s);
      if (n % 3 === 2 && (s.asta || s.codaAste.length)) guai.push('asta in una partita senza aste');
      if (guai.length) throw new Error(guai.join('; '));
    }
  } catch (e) {
    conti.guasti.push(`Partita ${n} (${numero} giocatori, turno ${s.contaTurni}, fase ${s.fase}): ${e.stack}`);
    return;
  }
  conti.mosse += mosse;
  conti.fallimenti += s.giocatori.filter(g => g.fallito).length;
  if (s.fase !== 'finita') conti.alLimite++;
  else if (M.vivi(s).length > 1) conti.veloci++;
  else conti.turni.push(s.contaTurni);
}
const nuoviConti = () => ({ guasti: [], turni: [], veloci: 0, alLimite: 0, mosse: 0, fallimenti: 0, azioni: {} });

if (!isMainThread) {
  const conti = nuoviConti();
  for (let n = workerData.da; n < workerData.quante; n += workerData.salto) gioca(n, workerData.limite, conti);
  parentPort.postMessage(conti);
} else {
  const quante = Number(process.argv[2]) || 300, limite = Number(process.argv[3]) || 2000;
  const thread = Math.max(1, Math.min(6, Math.floor(require('os').cpus().length / 2)));
  Promise.all(Array.from({ length: thread }, (_, da) => new Promise((ok, ko) => {
    new Worker(__filename, { workerData: { da, salto: thread, quante, limite } }).once('message', ok).once('error', ko);
  }))).then(parti => {
    const t = nuoviConti();
    for (const p of parti) {
      t.guasti.push(...p.guasti); t.turni.push(...p.turni);
      for (const k of ['veloci', 'alLimite', 'mosse', 'fallimenti']) t[k] += p[k];
      for (const [k, v] of Object.entries(p.azioni)) t.azioni[k] = (t.azioni[k] || 0) + v;
    }
    t.turni.sort((a, b) => a - b);
    const somma = t.turni.length + t.veloci + t.alLimite + t.guasti.length;
    console.log(`Partite: ${somma} su ${quante}, guasti: ${t.guasti.length}`);
    console.log(`Finite per bancarotta: ${t.turni.length}, partite veloci chiuse ai giri: ${t.veloci}, ferme al limite di ${limite} turni: ${t.alLimite}`);
    console.log(`Turni (mediana delle finite): ${t.turni[t.turni.length >> 1]}, bancarotte: ${t.fallimenti}, mosse totali: ${t.mosse}`);
    console.log('Azioni:', JSON.stringify(t.azioni));
    t.guasti.slice(0, 5).forEach(g => console.error(g));
    process.exitCode = t.guasti.length || somma !== quante ? 1 : 0;
  });
}
