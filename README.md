# Bassopoli Online

Il gioco da tavolo della Bassa padovana e vicentina, in 3D, con ognuno sul proprio PC. È un progetto separato da Bassopoli per telefoni e TV: ne riusa le regole, non lo modifica.

## Giocare

Serve [Node.js](https://nodejs.org) (dalla 18 in su) sul PC di chi ospita. La prima volta, nella cartella `server`: `npm install`.

1. Apri `Gioca.bat`, scrivi il nome, scegli la pedina e premi **Ospita una partita**.
2. Premi **Copia l'invito** e mandalo agli amici: loro lo incollano nel campo "Codice o invito" e premono **Entra**.
3. Per provare in due sullo stesso PC apri anche `Gioca - secondo giocatore.bat`.

Si gioca finché chi ospita tiene aperto il gioco. Se lo chiude, la partita è salvata e si continua con **Riprendi la partita**.

### Via internet, con playit.gg

1. In playit.gg crea un tunnel **TCP** verso la porta locale **3100**.
2. Nella sala d'attesa scrivi l'indirizzo del tunnel (per esempio `nome.gl.at.ply.gg:12345`) nel campo apposito. Resta salvato e finisce da solo negli inviti.

### Con o senza aste

Nella sala d'attesa chi ospita sceglie quanto durano le aste, oppure **Senza aste**: chi non compra passa oltre e la casella resta libera per il prossimo.

## Comandi

La telecamera si muove da sola: segue dadi, pedine, acquisti, cantieri e treni. Clic su una casella (o sul suo edificio nel plastico) per la carta, clic su un giocatore per le sue proprietà. Per scambiare: "Scambia" quando tocca a te, oppure "Proponi uno scambio" dal pannello o dalla carta di un altro giocatore, anche fuori dal tuo turno; chi riceve può accettare, rilanciare, rifiutare o pensarci. Ipoteche, vendite, scambi e altre mosse senza ritorno chiedono conferma. "Grafica", nel menu, cambia qualità (alta, media, bassa); "Schermo", o F11, passa dalla finestra allo schermo intero in finestra e viceversa.

## Com'è fatto

- `server/`: `engine.js` ha le regole, `bot.js` i bot, `server.js` stanze, orologio e salvataggi, `data.js` paesi, prezzi e carte. Decide tutto il server, dadi compresi. Prove: `npm test`.
- `gioco/`: il progetto Godot 4.8. `main.gd` schermate e connessione, `partita.gd` interfaccia di gioco, `contratto.gd` le carte delle proprietà, `ventaglio.gd` le proprietà in mano, `banconote.gd` gli schei, `scambio.gd` la finestra degli scambi, `pezzi.gd` pedine e modelli 3D, `monumenti.gd` gli edifici della Bassa, `stile.gd` colori e pulsanti, `tavolo.gd` il tabellone 3D e le animazioni, `sfondo.gd` il tavolo apparecchiato e la veranda intorno, `ospite.gd` accende il server.
- Se cambi `data.js` lancia `npm run dati`, che aggiorna la copia nel gioco. Tabellone, mazzi, icone, timbro, banconote ed etichette sono immagini: si rifanno con `node disegni/stampa.js` (serve Chrome, Edge o Brave) e poi aprendo il progetto in Godot.
- Il plastico al centro del tabellone lo costruisce `gioco/strumenti/plastico.gd` (paesi, strade, colli, binari, alberi): se lo cambi, i comandi per rifarlo sono in cima al file.
- I lanci dei dadi sono registrati con la fisica vera (`gioco/strumenti/registra_dadi.gd`) e girati in modo da mostrare il numero deciso dal server.
- `motore/` contiene Godot e non sta nel repository: si scarica da [godotengine.org](https://godotengine.org), versione 4.8, e si mettono lì i due `.exe`.

Il carattere del gioco (`bassopoli-*.ttf`, solo maiuscole) è disegnato da `disegni/carattere.js`. Barlow, usato per i segni che mancano, è distribuito con licenza SIL Open Font (testo in `gioco/caratteri`).
