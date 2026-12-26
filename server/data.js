'use strict';
/*
 * BASSOPOLI: paesi, carte e numeri del gioco.
 * Questo è l'unico file da toccare per cambiare paesi, prezzi e battute.
 * Dopo una modifica: salva, chiudi il server (Ctrl+C) e rilancia "npm start".
 * Se c'è un errore, il server si ferma e scrive qui sotto quale riga non gli piace.
 */

const regole = {
  soldiIniziali: 1500,
  stipendioVia: 200,
  uscitaNebbia: 50,
  tentativiNebbia: 3,
  casette: 32,
  capannoni: 12,
  affittiStazioni: [25, 50, 100, 200],
  moltiplicatoriSocieta: [4, 10],
  interesseIpoteca: 0.1,
  rilancioMinimo: 10
};

// colore = tinta della fascia sul tabellone; costoCasa = prezzo di una casetta (e del capannone)
const gruppi = {
  marrone:   { nome: 'Marrone',   colore: '#955436', costoCasa: 50 },
  azzurro:   { nome: 'Azzurro',   colore: '#8fd6f7', costoCasa: 50 },
  rosa:      { nome: 'Rosa',      colore: '#e0389a', costoCasa: 100 },
  arancione: { nome: 'Arancione', colore: '#f7941d', costoCasa: 100 },
  rosso:     { nome: 'Rosso',     colore: '#ed1b24', costoCasa: 150 },
  giallo:    { nome: 'Giallo',    colore: '#ffe100', costoCasa: 150 },
  verde:     { nome: 'Verde',     colore: '#1fb25a', costoCasa: 200 },
  blu:       { nome: 'Blu',       colore: '#0b6fc4', costoCasa: 200 }
};

/*
 * Le 40 caselle, in ordine a partire dal VIA.
 * affitti = [terreno, 1 casetta, 2, 3, 4, capannone]
 * sigla   = scritta corta che appare sul tabellone piccolo del telefono
 * mappa   = [latitudine, longitudine, lato della scritta] sulla mappa al centro del tabellone;
 *           il lato è 'destra', 'sinistra', 'sopra' o 'sotto'. Senza questa voce il paese non si vede sulla mappa.
 */
const caselle = [
  { tipo: 'via', nome: 'VIA', sigla: 'VIA', motto: 'Pronti, partenza, ombra' },
  { tipo: 'paese', nome: 'Masi', sigla: 'MAS', gruppo: 'marrone', prezzo: 60, affitti: [4, 20, 60, 160, 280, 420], mappa: [45.117, 11.492, 'destra'] },
  { tipo: 'probabilita', nome: 'Probabilità', sigla: 'P' },
  { tipo: 'paese', nome: 'Castelbaldo', sigla: 'CBL', gruppo: 'marrone', prezzo: 60, affitti: [5, 25, 70, 190, 330, 480], mappa: [45.127, 11.456, 'sopra'] },
  { tipo: 'tassa', nome: 'Rata del SUV', sigla: 'SUV', importo: 200 },
  { tipo: 'stazione', nome: 'Stazione di Montagnana', sigla: 'ST.M', prezzo: 200 },
  { tipo: 'paese', nome: 'Merlara', sigla: 'MER', gruppo: 'azzurro', prezzo: 100, affitti: [7, 35, 95, 270, 400, 550], mappa: [45.165, 11.441, 'sinistra'] },
  { tipo: 'imprevisti', nome: 'Imprevisti', sigla: '!' },
  { tipo: 'paese', nome: 'Urbana', sigla: 'URB', gruppo: 'azzurro', prezzo: 100, affitti: [7, 35, 95, 270, 400, 550], mappa: [45.19, 11.445, 'sinistra'] },
  { tipo: 'paese', nome: 'Casale di Scodosia', sigla: 'CAS', gruppo: 'azzurro', prezzo: 120, affitti: [9, 45, 110, 300, 450, 620], mappa: [45.187, 11.474, 'destra'] },

  { tipo: 'prigione', nome: 'Nebbia', sigla: 'NEBBIA', motto: 'Bloccato in nebbia', transito: 'Solo de passajo' },
  { tipo: 'paese', nome: 'Asigliano Veneto', sigla: 'ASI', gruppo: 'rosa', prezzo: 140, affitti: [11, 55, 160, 450, 620, 760], mappa: [45.306, 11.449, 'sinistra'] },
  { tipo: 'societa', nome: 'Bolletta della luce', sigla: 'LUCE', prezzo: 150 },
  { tipo: 'paese', nome: 'Orgiano', sigla: 'ORG', gruppo: 'rosa', prezzo: 140, affitti: [11, 55, 160, 450, 620, 760], mappa: [45.349, 11.466, 'sinistra'] },
  { tipo: 'paese', nome: 'Sossano', sigla: 'SOS', gruppo: 'rosa', prezzo: 160, affitti: [13, 65, 190, 500, 700, 880], mappa: [45.362, 11.511, 'destra'] },
  { tipo: 'stazione', nome: 'Stazione di Este', sigla: 'ST.E', prezzo: 200 },
  { tipo: 'paese', nome: 'Agugliaro', sigla: 'AGU', gruppo: 'arancione', prezzo: 180, affitti: [15, 75, 210, 550, 750, 950], mappa: [45.327, 11.587, 'sotto'] },
  { tipo: 'probabilita', nome: 'Probabilità', sigla: 'P' },
  { tipo: 'paese', nome: 'Campiglia dei Berici', sigla: 'CAM', gruppo: 'arancione', prezzo: 180, affitti: [15, 75, 210, 550, 750, 950], mappa: [45.334, 11.543, 'sinistra'] },
  { tipo: 'paese', nome: 'Pojana Maggiore', sigla: 'POJ', gruppo: 'arancione', prezzo: 200, affitti: [17, 85, 230, 600, 800, 1000], mappa: [45.288, 11.502, 'sinistra'] },

  { tipo: 'parcheggio', nome: 'Parcheggio gratuito', sigla: 'BAR', motto: 'Parcheggio in doppia fila davanti al bar' },
  { tipo: 'paese', nome: 'Solesino', sigla: 'SOL', gruppo: 'rosso', prezzo: 220, affitti: [19, 95, 260, 700, 870, 1050], mappa: [45.181, 11.748, 'sinistra'] },
  { tipo: 'imprevisti', nome: 'Imprevisti', sigla: '!' },
  { tipo: 'paese', nome: 'Ospedaletto Euganeo', sigla: 'OSP', gruppo: 'rosso', prezzo: 220, affitti: [19, 95, 260, 700, 870, 1050], mappa: [45.223, 11.611, 'sinistra'] },
  { tipo: 'paese', nome: 'Conselve', sigla: 'CON', gruppo: 'rosso', prezzo: 240, affitti: [21, 105, 300, 750, 930, 1120], mappa: [45.234, 11.874, 'sotto'] },
  { tipo: 'stazione', nome: 'Stazione di Monselice', sigla: 'ST.C', prezzo: 200 },
  { tipo: 'paese', nome: 'Barbarano Mossano', sigla: 'BAR', gruppo: 'giallo', prezzo: 260, affitti: [23, 115, 330, 800, 980, 1160], mappa: [45.405, 11.54, 'destra'] },
  { tipo: 'paese', nome: 'Noventa Vicentina', sigla: 'NOV', gruppo: 'giallo', prezzo: 260, affitti: [23, 115, 330, 800, 980, 1160], mappa: [45.29, 11.541, 'destra'] },
  { tipo: 'societa', nome: "Bolletta dell'acqua", sigla: 'ACQ', prezzo: 150 },
  { tipo: 'paese', nome: 'Lonigo', sigla: 'LON', gruppo: 'giallo', prezzo: 280, affitti: [25, 125, 360, 850, 1030, 1220], mappa: [45.388, 11.386, 'destra'] },

  { tipo: 'vaiInNebbia', nome: 'Vai in prigione', sigla: 'CAÌGO', motto: 'Xe calà el caìgo: vai in nebbia' },
  { tipo: 'paese', nome: 'Montagnana', sigla: 'MTG', gruppo: 'verde', prezzo: 300, affitti: [27, 135, 390, 900, 1100, 1280], mappa: [45.233, 11.466, 'sopra'] },
  { tipo: 'paese', nome: 'Monselice', sigla: 'MSL', gruppo: 'verde', prezzo: 300, affitti: [27, 135, 390, 900, 1100, 1280], mappa: [45.241, 11.75, 'destra'] },
  { tipo: 'probabilita', nome: 'Probabilità', sigla: 'P' },
  { tipo: 'paese', nome: 'Este', sigla: 'EST', gruppo: 'verde', prezzo: 320, affitti: [29, 150, 440, 980, 1180, 1380], mappa: [45.228, 11.657, 'sotto'] },
  { tipo: 'stazione', nome: 'Stazione di Stanghella', sigla: 'ST.S', prezzo: 200 },
  { tipo: 'imprevisti', nome: 'Imprevisti', sigla: '!' },
  { tipo: 'paese', nome: 'Baone', sigla: 'BAO', gruppo: 'blu', prezzo: 350, affitti: [36, 180, 500, 1100, 1300, 1500], mappa: [45.246, 11.687, 'sinistra'] },
  { tipo: 'tassa', nome: 'Conto della cena di pesce', sigla: 'PESCE', importo: 100 },
  { tipo: 'paese', nome: 'Arquà Petrarca', sigla: 'ARQ', gruppo: 'blu', prezzo: 400, affitti: [50, 210, 600, 1400, 1700, 2000], mappa: [45.266, 11.718, 'sinistra'] }
];

/*
 * CARTE. "testo" è la battuta, "effetto" la spiegazione che si legge sotto.
 * Quello che la carta fa davvero dipende dalle altre voci:
 *   soldi: 100              ritira 100 (con il meno davanti, paga)
 *   soldi: [100, -50]       ritira 100 e poi paga 50
 *   daOgnuno: 10            ogni altro giocatore ti dà 10
 *   aOgnuno: 20             dai 20 a ogni altro giocatore
 *   perCasetta: 25, perCapannone: 100     paghi per quello che hai costruito
 *   vaiA: 'Montagnana'      avanza fino a quella casella (dal VIA si ritira)
 *   indietro: 3             torna indietro di 3 caselle
 *   prossimaStazione: 2     vai alla prossima stazione, affitto moltiplicato per 2
 *   nebbia: true            vai in nebbia
 *   esciDallaNebbia: true   carta da conservare
 */
const imprevisti = [
  { testo: 'POV: hai preso la statale alle 7:45.', effetto: 'Torna indietro di 3 caselle.', indietro: 3 },
  { testo: 'Autovelox nuovo. Lo sapevano tutti nel gruppo WhatsApp tranne te.', effetto: 'Paga 50 S.', soldi: -50 },
  { testo: 'Caìgo che no se vede gnanca el cofano.', effetto: 'Vai in nebbia, senza passare dal VIA.', nebbia: true },
  { testo: '"Bevemo solo uno." Erano le 18. Ora sono le 3.', effetto: 'Paga 60 S.', soldi: -60 },
  { testo: 'Una nutria ti ha attraversato la strada con più sicurezza di te.', effetto: 'Paga 40 S al carrozziere.', soldi: -40 },
  { testo: 'Il navigatore dice "svolta a destra". A destra c\'è un fosso.', effetto: 'Paga 80 S per il trattore che ti tira fuori.', soldi: -80 },
  { testo: 'Hai scritto "chi c\'è c\'è" nel gruppo. C\'erano tutti.', effetto: 'Paga 20 S a ogni giocatore.', aOgnuno: 20 },
  { testo: 'Superbonus: il geometra non risponde più.', effetto: 'Paga 25 S per casetta e 100 S per capannone.', perCasetta: 25, perCapannone: 100 },
  { testo: 'Ti è venuta voglia di prosciutto.', effetto: 'Vai a Montagnana; se passi dal VIA ritira 200 S.', vaiA: 'Montagnana' },
  { testo: 'Gita romantica ai Colli, insieme ad altre 4000 persone.', effetto: 'Vai ad Arquà Petrarca.', vaiA: 'Arquà Petrarca' },
  { testo: 'Treno soppresso. Autobus sostitutivo: leggenda metropolitana.', effetto: 'Vai alla prossima stazione; se è di un altro paga affitto doppio.', prossimaStazione: 2 },
  { testo: 'Red flag: dice che la Bassa è "tutta uguale".', effetto: 'Ritira 50 S per danni morali.', soldi: 50 },
  { testo: 'Main character energy: entri in piazza col trattore lavato.', effetto: 'Ritira 100 S.', soldi: 100 },
  { testo: 'Tuo cugino conosce uno.', effetto: 'Esci gratis dalla nebbia. Conserva la carta.', esciDallaNebbia: true },
  { testo: 'Hai venduto su Vinted la tuta della cresima. Vintage.', effetto: 'Ritira 70 S.', soldi: 70 },
  { testo: 'Plot twist: hai trovato parcheggio al primo colpo.', effetto: 'Vai al VIA e ritira 200 S.', vaiA: 'VIA' }
];

const probabilita = [
  { testo: 'Hai vinto il prosciutto alla lotteria della sagra.', effetto: 'Ritira 100 S.', soldi: 100 },
  { testo: 'La nonna ti allunga la busta: "No sta dirghe gnente a to mama".', effetto: 'Ritira 50 S.', soldi: 50 },
  { testo: 'È il tuo compleanno e offrono gli altri. Evento storico.', effetto: 'Ritira 10 S da ogni giocatore.', daOgnuno: 10 },
  { testo: 'Hai chiesto lo sconto e ha funzionato.', effetto: 'Ritira 20 S.', soldi: 20 },
  { testo: 'Turno ai fritti in sagra: puzzi, ma sei un eroe.', effetto: 'Ritira 45 S.', soldi: 45 },
  { testo: 'Il dentista: "Vediamo cosa si può fare".', effetto: 'Paga 100 S.', soldi: -100 },
  { testo: '"In nero o con fattura?" Hai scelto la fattura. Rispetto.', effetto: 'Paga 50 S.', soldi: -50 },
  { testo: 'Tredicesima arrivata. Tredicesima finita.', effetto: 'Ritira 100 S, poi paga 50 S.', soldi: [100, -50] },
  { testo: 'Un pensionato approva il tuo cantiere con un cenno.', effetto: 'Ritira 25 S.', soldi: 25 },
  { testo: 'Zanzare: 1. Tu: 0.', effetto: 'Paga 30 S di spray.', soldi: -30 },
  { testo: 'Un padovano ha chiesto a un vicentino la ricetta del gatto.', effetto: 'Paga 15 S a ogni giocatore per fare pace.', aOgnuno: 15 },
  { testo: '"Ghe penso mi." E stavolta ci ha pensato davvero.', effetto: 'Esci gratis dalla nebbia. Conserva la carta.', esciDallaNebbia: true },
  { testo: 'Consorzio di bonifica: non sai cosa sia, ma devi pagarlo.', effetto: 'Paga 40 S per casetta e 115 S per capannone.', perCasetta: 40, perCapannone: 115 },
  { testo: 'Hai detto "ndemo" alle 22 e sei uscito davvero alle 22.', effetto: 'Vai al VIA e ritira 200 S.', vaiA: 'VIA' },
  { testo: 'Il vicino ti lascia 14 zucchine. Le rivendi a km zero.', effetto: 'Ritira 10 S.', soldi: 10 },
  { testo: 'Hai detto che lo spritz si fa solo in un modo.', effetto: 'Vai in nebbia, senza passare dal VIA.', nebbia: true }
];

// Il colore segna le proprietà di chi usa la pedina. I modelli 3D sono in gioco/pezzi.gd.
const pedine = [
  { id: 'birra', nome: 'Birra in lattina', colore: '#1e9e46' },
  { id: 'vino', nome: 'Bottiglia di vino', colore: '#8a1c5a' },
  { id: 'spritz', nome: 'Spritz', colore: '#ff6a13' },
  { id: 'disaronno', nome: 'Disaronno', colore: '#d99a00' },
  { id: 'vodka', nome: 'Vodka alla fragola', colore: '#ff4d8d' },
  { id: 'jack', nome: 'Jack Daniel\'s', colore: '#2b2f36' }
];
// Le partite salvate prima del cambio usano ancora questi nomi.
const pedineVecchie = { trattore: 'birra', nutria: 'jack', bici: 'vodka', panda: 'vino', zanzara: 'disaronno' };

const nomiBot = ['Bepi', 'Toni', 'Marisa', 'Gigi', 'Nane', 'Rosetta', 'Ciano', 'Wilma'];

const reazioni = ['Ostia!', 'Che cul!', 'Ghe sboro!', 'Paga e tasi'];

module.exports = { regole, gruppi, caselle, carte: { imprevisti, probabilita }, pedine, pedineVecchie, nomiBot, reazioni };
