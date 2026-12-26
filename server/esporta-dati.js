'use strict';
/* Copia data.js nel gioco. Da rilanciare (npm run dati) ogni volta che cambiano paesi, prezzi o carte. */
const fs = require('fs'), path = require('path');
const dati = require('./data'), { IMPRONTA_DATI } = require('./server');
fs.writeFileSync(path.join(__dirname, '..', 'gioco', 'dati', 'gioco.json'), JSON.stringify({ impronta: IMPRONTA_DATI, ...dati }, null, 1) + '\n');
console.log('Scritto gioco/dati/gioco.json, impronta ' + IMPRONTA_DATI);
