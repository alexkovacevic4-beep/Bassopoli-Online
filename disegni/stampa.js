'use strict';
/* Ridisegna le immagini stampate del gioco (tabellone, mazzi, timbro, icone) partendo da server/data.js.
 * Da rilanciare quando cambiano nomi, prezzi o colori: node disegni/stampa.js
 * Usa un browser già installato, senza finestra: Brave, Chrome o Edge. */
const { spawn } = require('child_process'), fs = require('fs'), os = require('os'), path = require('path');
const WebSocket = require('../server/node_modules/ws'), dati = require('../server/data');
const dormi = ms => new Promise(r => setTimeout(r, ms)), DATI = path.join(__dirname, '../gioco/dati'), CAR = path.join(__dirname, '../gioco/caratteri');
const browser = ['BraveSoftware/Brave-Browser/Application/brave.exe', 'Google/Chrome/Application/chrome.exe', 'Microsoft/Edge/Application/msedge.exe']
  .flatMap(p => ['C:/Program Files/', 'C:/Program Files (x86)/'].map(d => d + p)).find(p => fs.existsSync(p));
(async () => {
  if (!browser) throw new Error('Non trovo Brave, Chrome o Edge.');
  const cartella = fs.mkdtempSync(path.join(os.tmpdir(), 'bassopoli-'));
  const font = (nome, file) => `@font-face{font-family:${nome};src:url(data:font/woff2;base64,${fs.readFileSync(path.join(CAR, file)).toString('base64')})}`;
  fs.writeFileSync(cartella + '/p.html', `<!doctype html><meta charset=utf-8><style>${font('Condensato', 'barlow-condensed-latin-600-normal.woff2')}${font('Barlow', 'barlow-latin-700-normal.woff2')}${font('Bowlby', 'bowlby-one-latin-400-normal.woff2')}</style><script>const DATI=${JSON.stringify(dati)};${fs.readFileSync(__dirname + '/tavole.js', 'utf8')}</script>`);
  const c = spawn(browser, ['--headless=new', '--remote-debugging-port=9341', '--user-data-dir=' + cartella + '/profilo', '--no-first-run', 'file:///' + cartella.replace(/\\/g, '/') + '/p.html'], { stdio: 'ignore' });
  try {
    let t; for (let i = 0; i < 40 && !t; i++) { await dormi(250); try { t = (await (await fetch('http://127.0.0.1:9341/json')).json()).find(x => x.type === 'page' && x.url.includes('p.html')); } catch {} }
    if (!t) throw new Error('Il browser non risponde.');
    const ws = new WebSocket(t.webSocketDebuggerUrl, { maxPayload: 3e8 }); await new Promise(r => ws.on('open', r)); await dormi(500);
    const r = await new Promise(ok => { ws.on('message', m => { m = JSON.parse(m); if (m.id === 1) ok(m.result); }); ws.send(JSON.stringify({ id: 1, method: 'Runtime.evaluate', params: { expression: 'tutto()', awaitPromise: true, returnByValue: true } })); });
    if (!r.result.value) throw new Error(JSON.stringify(r).slice(0, 700));
    const { file, colli } = r.result.value;
    fs.mkdirSync(DATI + '/icone', { recursive: true });
    for (const [n, d] of Object.entries(file)) fs.writeFileSync(path.join(DATI, n), Buffer.from(d.split(',')[1], 'base64'));
    const m = JSON.parse(fs.readFileSync(DATI + '/mappa.json', 'utf8')); m.colli.forEach((q, i) => { q.colore = colli[i]; });
    fs.writeFileSync(DATI + '/mappa.json', JSON.stringify(m));
    console.log('Disegnati', Object.keys(file).length, 'file in gioco/dati');
    ws.send(JSON.stringify({ id: 2, method: 'Browser.close' })); await dormi(800);
  } finally { c.kill(); try { fs.rmSync(cartella, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 }); } catch {} }
})().catch(e => { console.error(e.message); process.exitCode = 1; });
