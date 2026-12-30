# Bassopoli Online

Il gioco da tavolo della Bassa padovana e vicentina, in 3D, con ognuno sul proprio PC. È un progetto separato da Bassopoli per telefoni e TV: ne riusa le regole, non lo modifica.

## Giocare

1. Apri `Gioca.bat`, scrivi il nome, scegli la pedina e premi **Crea una partita**.
2. Dai agli amici il codice di 4 lettere: loro lo scrivono nel campo "Codice della partita" e premono **Entra**.

Le partite interrotte si ritrovano con **Riprendi la partita**.

### Il server su internet

Gira su [Render](https://render.com), nel piano gratuito, e si crea da `render.yaml` (New > Blueprint). Il suo indirizzo sta in `gioco/dati/server.txt`, per esempio `https://nome.onrender.com`; se il file è vuoto il gioco funziona solo ospitando dal proprio PC.

- Dopo 15 minuti senza nessuno si addormenta: il primo che si collega aspetta circa un minuto.
- Dormendo dimentica i file, quindi ogni giocatore tiene sul suo PC una copia della partita e la riporta quando rientra. È cifrata con la variabile `CHIAVE` del server: se la cambi, le partite in sospeso si perdono.
- A ogni push che tocca `server` Render lo aggiorna da solo. Se cambiano prezzi o carte (`data.js`), tutti devono avere il gioco nuovo.

### Ospitare dal proprio PC

Serve [Node.js](https://nodejs.org) (dalla 18 in su). La prima volta, nella cartella `server`: `npm install`. Poi **Ospita dal tuo PC** e **Copia l'invito**: gli amici in casa lo incollano al posto del codice. Via internet serve un tunnel TCP o HTTPS verso la porta 3100, da scrivere nella sala d'attesa. Si gioca finché chi ospita tiene aperto il gioco. Per provare in due sullo stesso PC apri anche `Gioca - secondo giocatore.bat`.

### Con o senza aste

Nella sala d'attesa chi ospita sceglie quanto durano le aste, oppure **Senza aste**: chi non compra passa oltre e la casella resta libera per il prossimo.

### Chi comincia

Prima della partita ognuno pesca un mikado (quelli al cioccolato) dal tovagliolo, che copre la parte mangiucchiata: chi ha il più lungo gioca per primo, poi si va in ordine di lunghezza. Chi non sceglie entro 25 secondi ne prende uno a caso. Le lunghezze le sa solo il server finché non hanno pescato tutti.

### Case

Servono tutti i paesi del colore, senza ipoteche, e si costruisce in modo uniforme. In ogni paese si costruisce **una volta per turno**, anche se si fa doppio.

### Arrendersi

"Bancarotta", nel menu della partita, si può premere in qualsiasi momento tranne durante un'asta: si perde tutto e le proprietà tornano libere, senza aste. Chi in quel momento deve pagare un altro giocatore lascia tutto a lui.

## Comandi

La telecamera si muove da sola: segue dadi, pedine, acquisti, cantieri e treni. Clic su una casella (o sul suo edificio nel plastico) per la carta, clic su un giocatore per le sue proprietà. Per scambiare: "Scambia" quando tocca a te, oppure "Proponi uno scambio" dal pannello o dalla carta di un altro giocatore, anche fuori dal tuo turno; chi riceve può accettare, rilanciare, rifiutare o pensarci. Ipoteche, vendite, scambi e altre mosse senza ritorno chiedono conferma. "Grafica", nel menu, cambia qualità (alta, media, bassa); "Fps" mette un limite ai fotogrammi (60, 90, senza limite) per non far lavorare la scheda video più del necessario, e in secondo piano il gioco scende da solo a 30; "Schermo", o F11, passa dalla finestra allo schermo intero in finestra e viceversa.

## Suoni

Stanno in `gioco/audio` e il gioco li riconosce dal nome (`dado.wav`, `treno.wav`, `musica.mp3`): l'elenco, e come cambiarli, è in `gioco/audio/LEGGIMI.txt`. Quelli di serie non sono registrazioni: li calcola `disegni/suoni.py` (serve Python con numpy; `python disegni/suoni.py dado` rifà solo quello), e `disegni/suoni-mp3.ps1` comprime la musica. Il volume si regola dal menu con "Suoni" e "Musica"; `gioco/audio/i-miei` è una cartella da parte, che il gioco e git non guardano.

## Com'è fatto

- `server/`: `engine.js` ha le regole, `bot.js` i bot, `server.js` stanze, orologio e salvataggi, `data.js` paesi, prezzi e carte. Decide tutto il server, dadi compresi. Prove: `npm test`.
- `gioco/`: il progetto Godot 4.8. `main.gd` schermate e connessione, `partita.gd` interfaccia di gioco, `contratto.gd` le carte delle proprietà, `ventaglio.gd` le proprietà in mano, `banconote.gd` gli schei, `scambio.gd` la finestra degli scambi, `pezzi.gd` pedine e modelli 3D, `monumenti.gd` gli edifici della Bassa, `stile.gd` colori e pulsanti, `tavolo.gd` il tabellone 3D e le animazioni, `suoni.gd` l'audio, `sfondo.gd` il tavolo apparecchiato e la veranda intorno, `ospite.gd` accende il server.
- Se cambi `data.js` lancia `npm run dati`, che aggiorna la copia nel gioco. Tabellone, mazzi, icone, timbro, banconote ed etichette sono immagini: si rifanno con `node disegni/stampa.js` (serve Chrome, Edge o Brave) e poi aprendo il progetto in Godot.
- Il plastico al centro del tabellone lo costruisce `gioco/strumenti/plastico.gd` (paesi, strade, colli, binari, alberi): se lo cambi, i comandi per rifarlo sono in cima al file.
- I lanci dei dadi sono registrati con la fisica vera (`gioco/strumenti/registra_dadi.gd`) e girati in modo da mostrare il numero deciso dal server.
- `motore/` contiene Godot e non sta nel repository: si scarica da [godotengine.org](https://godotengine.org), versione 4.8, e si mettono lì i due `.exe`.

Il carattere del gioco (`bassopoli-*.ttf`, solo maiuscole) è disegnato da `disegni/carattere.js`. Barlow, usato per i segni che mancano, è distribuito con licenza SIL Open Font (testo in `gioco/caratteri`).
