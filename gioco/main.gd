extends Node
## Tiene insieme il tavolo, la connessione e le schermate: menu, sala d'attesa, partita.
const PROTOCOLLO := 1
var dati: Dictionary
var tavolo := Tavolo.new()
var rete := Rete.new()
var partita: Partita
var ui := Control.new()
var schermo := Control.new() # menu o sala
var avvisi := VBoxContainer.new()
var linea: PanelContainer
var preferenze := {"nome": "", "pedina": "spritz", "indirizzo": "127.0.0.1:3100", "qualita": "alta", "fps": 60, "intero": false, "suoni": 100, "musica": 100, "tunnel": "", "posti": {}}
var archivio := "user://preferenze.json"

var stanza := {} # ultimo stato mostrato
var coda: Array = []
var occupato := false
var intento := {} # cosa fare appena la connessione si apre
var codice := ""
var indirizzi: Array = []
var tentativi := 0
var partenza := 0 # quando si è cominciato a provare
var server := "" # quello su internet, sempre allo stesso indirizzo: per entrare basta il codice

func _ready() -> void:
	# con --posto=2 un secondo giocatore usa lo stesso PC con preferenze sue
	for a in OS.get_cmdline_user_args(): if a.begins_with("--posto="): archivio = "user://preferenze-%s.json" % a.trim_prefix("--posto=").validate_filename()
	if FileAccess.file_exists(archivio):
		var p = JSON.parse_string(FileAccess.get_file_as_string(archivio))
		if p is Dictionary: preferenze.merge(p, true)
	dati = Rete.interi(JSON.parse_string(FileAccess.get_file_as_string("res://dati/gioco.json")))
	if not dati.pedine.any(func(p): return p.id == preferenze.pedina): preferenze.pedina = "spritz" # scelta prima che le pedine cambiassero
	if preferenze.intero: metti_schermo(true)
	_ritmo()
	get_window().size_changed.connect(_segui_finestra, CONNECT_DEFERRED) # a passaggio finito: a metà la finestra dice altro
	add_child(Suoni.new()); Suoni.regola("Suoni", preferenze.suoni); Suoni.regola("Musica", preferenze.musica)
	add_child(tavolo); tavolo.prepara(dati, preferenze.qualita)
	add_child(rete)
	server = OS.get_environment("BASSOPOLI_SERVER") if OS.get_environment("BASSOPOLI_SERVER") else FileAccess.get_file_as_string("res://dati/server.txt").strip_edges()
	rete.aperta.connect(_aperta); rete.caduta.connect(_caduta); rete.messaggio.connect(_messaggio)
	var strato := CanvasLayer.new(); add_child(strato)
	ui.theme = Stile.tema(); ui.set_anchors_preset(Control.PRESET_FULL_RECT); ui.mouse_filter = Control.MOUSE_FILTER_IGNORE; strato.add_child(ui)
	schermo.set_anchors_preset(Control.PRESET_FULL_RECT); schermo.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(schermo)
	partita = Partita.new(self); ui.add_child(partita)
	linea = Stile.pannello(Stile.testo("Linea persa: mi ricollego da solo…", 18, Color.WHITE, Stile.titoli), Stile.ROSSO); linea.visible = false
	linea.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 14); linea.grow_horizontal = Control.GROW_DIRECTION_BOTH; ui.add_child(linea)
	avvisi.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 70); avvisi.grow_horizontal = Control.GROW_DIRECTION_BOTH; avvisi.alignment = BoxContainer.ALIGNMENT_BEGIN; avvisi.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(avvisi)
	var icone := Icone.new(); add_child(icone)
	await icone.scatta(dati.pedine)
	menu(); Suoni.continua("musica", 1.0)
	for f in Suoni.strani: avviso("Audio da controllare (nome o formato): " + f)
	for a in OS.get_cmdline_user_args(): if a.begins_with("--auto="): add_child(load("res://strumenti/automatico.gd").new(self, a.trim_prefix("--auto=")))

func _exit_tree() -> void: Ospite.spegni()
func salva() -> void:
	var f := FileAccess.open(archivio, FileAccess.WRITE)
	f.store_string(JSON.stringify(preferenze, "\t")); f.close()
func avviso(t: String) -> void:
	var p := Stile.pannello(Stile.testo(t, 18, Color.WHITE, Stile.titoli), Stile.K, 14); p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avvisi.add_child(p)
	if avvisi.get_child_count() > 3: avvisi.get_child(0).queue_free()
	await get_tree().create_timer(4.0).timeout
	if is_instance_valid(p): p.queue_free()

# ---------- connessione ----------

func _vai(indirizzo: String, cosa: Dictionary) -> void:
	intento = cosa; tentativi = 0; partenza = Time.get_ticks_msec()
	rete.pazienza = 20.0 if indirizzo == server else 6.0
	preferenze.indirizzo = indirizzo; salva()
	rete.connetti(indirizzo)
	attesa("Accendo la partita…" if Ospite.acceso() else "Mi collego…")
	if indirizzo == server: _risveglio(partenza)
## Il server gratuito dorme quando nessuno gioca, e a svegliarsi ci mette circa un minuto.
func _risveglio(chi: int) -> void:
	await get_tree().create_timer(4.0).timeout
	if chi == partenza and rete.voluta and stanza.is_empty(): attesa("Sveglio il server…", "Dormiva perché non giocava nessuno. Ci mette circa un minuto, poi va veloce.")
func _online() -> bool: return server != "" and preferenze.indirizzo == server
func _copia(c: String) -> String: return "user://copie/%s.txt" % c.validate_filename()
func _dimentica(c: String) -> void:
	preferenze.posti.erase(c); salva()
	if FileAccess.file_exists(_copia(c)): DirAccess.remove_absolute(_copia(c))
## Si rientra portando la propria copia della partita: il server potrebbe averla dimenticata dormendo.
func _rientro(c: String) -> Dictionary:
	var r := {"t": "rientra", "codice": c, "token": preferenze.posti.get(c, {}).get("token", "")}
	if _online() and FileAccess.file_exists(_copia(c)): r.copia = FileAccess.get_file_as_string(_copia(c))
	return r
func _aperta() -> void:
	linea.visible = false
	if not stanza.is_empty(): intento = _rientro(codice)
	if not intento.is_empty():
		rete.manda({"t": "sbircia", "codice": intento.codice} if intento.t == "entra" else intento)
func _caduta() -> void:
	partita.inviato = -1; partita.scambio.respinta()
	if not stanza.is_empty(): linea.visible = true; return
	tentativi += 1
	# il server appena acceso ci mette un attimo; un indirizzo sbagliato invece non risponderà mai
	if (Time.get_ticks_msec() - partenza > 150000) if _online() else (tentativi >= 5):
		rete.chiudi(); Ospite.spegni(); menu()
		avviso("Il server non risponde: controlla la connessione o riprova tra qualche minuto." if _online() else "Il server non risponde. Controlla l'indirizzo e che chi ospita abbia il gioco aperto.")

func _messaggio(m: Dictionary) -> void:
	match m.t:
		"ciao":
			indirizzi = m.indirizzi
			if m.protocollo != PROTOCOLLO or m.dati != dati.impronta:
				rete.chiudi(); fuori("Il tuo gioco è una versione diversa da quella del server: serve quella nuova." if _online() else "Il tuo gioco e quello di chi ospita sono versioni diverse: aggiornateli tutti e due.")
		"sbirciata":
			if intento.get("t") != "entra": return
			if m.prese.has(intento.pedina):
				for p in dati.pedine: if not m.prese.has(p.id): intento.pedina = p.id; break
			rete.manda(intento)
		"benvenuto":
			intento = {}; codice = m.codice
			preferenze.posti[codice] = {"token": m.token, "indirizzo": preferenze.indirizzo, "ospite": Ospite.acceso(), "online": _online(), "quando": Time.get_unix_time_from_system()}
			salva()
		"copia":
			DirAccess.make_dir_absolute("user://copie")
			var f := FileAccess.open(_copia(m.codice), FileAccess.WRITE)
			if f: f.store_string(m.copia); f.close()
		"stanza":
			intento = {}; codice = m.codice
			coda.append(m); _svolgi()
		"reazione": partita.reazione(m.chi, dati.reazioni[m.n])
		"errore":
			partita.inviato = -1; partita.scambio.respinta()
			if m.codice == "token": _dimentica(codice if codice else intento.get("codice", ""))
			if stanza.is_empty(): rete.chiudi(); Ospite.spegni(); menu()
			elif m.codice == "token": fuori(m.messaggio); return
			else: partita.rifai()
			if m.codice != "vecchia": avviso(m.messaggio)
		"fuori":
			if not m.get("altrove", false): _dimentica(codice)
			fuori(m.motivo)
		"uscito": fuori("")

func fuori(motivo: String) -> void:
	stanza = {}; coda = []; codice = ""
	rete.chiudi(); Ospite.spegni()
	tavolo.svuota(); linea.visible = false
	menu()
	if motivo: avviso(motivo)
func esci() -> void:
	if stanza.get("partita") == null: _dimentica(codice)
	if not rete.manda({"t": "esci"}): fuori("")

## Gli stati arrivano anche mentre si sta ancora mostrando il precedente: si mettono in fila.
func _svolgi() -> void:
	if occupato: return
	occupato = true
	while not coda.is_empty():
		var m: Dictionary = coda.pop_front()
		var prima := stanza
		if m.partita == null:
			stanza = m; partita.nascondi(); tavolo.svuota(); tavolo.vetrina = true; sala(); continue
		if tavolo.vetrina or not partita.visible:
			Stile.vuota(schermo); tavolo.vetrina = false; tavolo.panoramica()
		if prima.get("partita") == null: # si entra adesso: prima si apparecchia, poi si gioca
			var ferma := m.duplicate(); ferma.anima = false
			stanza = m; tavolo.aggiorna(ferma); partita.mostra(m); continue
		if m.anima and coda.size() < 4:
			partita.prima_degli_eventi(m)
			await partita.mikado.scopri(m.partita.eventi)
			if stanza.is_empty(): break
			await tavolo.anima(m)
			if stanza.is_empty(): break # nel frattempo si è usciti
		elif m.partita.dadi != null: tavolo._ferma_dadi(m.partita.dadi)
		stanza = m
		tavolo.aggiorna(m); partita.mostra(m)
	occupato = false

# ---------- schermate ----------

func _foglio(figli: Array, largo := 520, alto := 56) -> void:
	Stile.vuota(schermo)
	var margine := MarginContainer.new(); margine.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE); margine.custom_minimum_size.x = largo + 120
	for l in ["left", "top", "bottom"]: margine.add_theme_constant_override("margin_" + l, alto)
	margine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c := Stile.colonna(figli, 14 if alto > 40 else 9); c.custom_minimum_size.x = largo
	var scorri := ScrollContainer.new(); scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; scorri.add_child(Stile.largo(c))
	var p := Stile.pannello(scorri, Stile.CARTA, 30 if alto > 40 else 22, 28, 30); p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; p.custom_minimum_size.x = largo + 60
	p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; margine.add_child(p); schermo.add_child(margine)
	# il pannello è alto quanto serve, ma mai più della finestra
	var misura := func(): scorri.custom_minimum_size.y = minf(c.get_combined_minimum_size().y, ui.size.y - alto * 2 - 62)
	c.minimum_size_changed.connect(misura); margine.resized.connect(misura); misura.call()

func attesa(t: String, sotto := "") -> void:
	_foglio([Stile.logo(56), Stile.testo(t, 22), Stile.entro(Stile.testo(sotto, 18, Color(Stile.K, 0.75), null, true), 480) if sotto else null, Stile.tasto("Annulla", func(): rete.chiudi(); Ospite.spegni(); menu())])

func menu() -> void:
	partita.nascondi(); tavolo.vetrina = true; stanza = {}; codice = ""
	var nome := LineEdit.new(); nome.text = preferenze.nome; nome.max_length = 14; nome.placeholder_text = "Come ti chiamano al bar"
	nome.text_changed.connect(func(t): preferenze.nome = t.strip_edges())
	var campo := LineEdit.new(); campo.placeholder_text = "Codice della partita" if server else "Codice o invito"; campo.max_length = 80
	var scelte := HFlowContainer.new(); scelte.add_theme_constant_override("h_separation", 6); scelte.add_theme_constant_override("v_separation", 6)
	var gruppo := ButtonGroup.new()
	for p in dati.pedine: scelte.add_child(_scelta_pedina(p, gruppo, preferenze.pedina == p.id, true, func(): preferenze.pedina = p.id; salva()))
	var pronto := func() -> bool:
		if preferenze.nome == "": avviso("Scrivi il tuo nome."); nome.grab_focus(); return false
		salva(); return true
	var crea := func():
		if pronto.call(): _vai(server, {"t": "crea", "nome": preferenze.nome, "pedina": preferenze.pedina})
	var ospita := func():
		if not pronto.call(): return
		var guaio := Ospite.accendi()
		if guaio: avviso(guaio); return
		_vai("127.0.0.1:%d" % Ospite.PORTA, {"t": "crea", "nome": preferenze.nome, "pedina": preferenze.pedina})
	var entra := func():
		if not pronto.call(): return
		# il codice da solo vale sul server; un invito "ABCD@indirizzo" porta sul PC di chi ospita
		var pezzi: PackedStringArray = campo.text.strip_edges().split("@", true, 1)
		var c := pezzi[0].strip_edges().to_upper()
		if c.length() != 4: avviso("Il codice ha 4 lettere."); campo.grab_focus(); return
		var dove: String = pezzi[1].strip_edges() if pezzi.size() > 1 else server if server else preferenze.indirizzo
		if preferenze.posti.has(c): _riprendi(c)
		else: _vai(dove, {"t": "entra", "codice": c, "nome": preferenze.nome, "pedina": preferenze.pedina})
	campo.text_submitted.connect(func(_t): entra.call())
	var salvati: Array = preferenze.posti.keys(); salvati.sort_custom(func(a, b): return preferenze.posti[a].quando > preferenze.posti[b].quando)
	var figli := [Stile.logo(56), Stile.testo("Il gioco della Bassa padovana e vicentina", 18, Color(Stile.K, 0.75)), Stile.filo(),
		Stile.testo("Il tuo nome", 17, Stile.K, Stile.titoli), nome, Stile.testo("La tua pedina", 17, Stile.K, Stile.titoli), scelte]
	for c in salvati.slice(0, 2): figli.append(Stile.tasto("Riprendi la partita " + c, func(): _riprendi(c), "Giallo"))
	if server: figli.append(Stile.tasto("Crea una partita", crea, "Primo"))
	figli.append(Stile.riga([Stile.largo(campo), Stile.tasto("Entra", entra)]))
	if Ospite.possibile() or not server: figli.append(Stile.tasto("Ospita dal tuo PC", ospita, "Button" if server else "Primo"))
	figli.append_array([
		Stile.riga(_tasti_volume() + [_tasto_fps()]),
		Stile.riga([_tasto_qualita(), _tasto_schermo(), Stile.tasto("Esci dal gioco", func(): get_tree().quit(), "Piano")])])
	_foglio(figli)

func _riprendi(c: String) -> void:
	var p: Dictionary = preferenze.posti[c]
	if p.ospite:
		var guaio := Ospite.accendi()
		if guaio: avviso(guaio); return
	codice = c
	preferenze.indirizzo = server if p.get("online", false) and server else p.indirizzo # il server può aver cambiato casa
	_vai(preferenze.indirizzo, _rientro(c))

func _tasto_qualita() -> Button:
	var b := Button.new(); b.theme_type_variation = "Piano"
	var scrivi := func(): b.text = "Grafica: " + preferenze.qualita
	b.pressed.connect(func():
		preferenze.qualita = Tavolo.LIVELLI[(Tavolo.LIVELLI.find(preferenze.qualita) + 1) % 3]
		tavolo.metti_qualita(preferenze.qualita); salva(); scrivi.call())
	scrivi.call()
	return b

## Senza un limite la scheda video lavora sempre al massimo, anche a tavolo fermo. Quando si guarda un'altra finestra ne bastano 30.
const RITMI := [60, 90, 0] # 0: nessun limite, comanda lo schermo
var dietro := false # il gioco è in secondo piano
func _ritmo() -> void:
	if DisplayServer.get_name() == "headless": return
	if not int(preferenze.fps) in RITMI: preferenze.fps = 60
	Engine.max_fps = 30 if dietro else int(preferenze.fps)
func _notification(cosa: int) -> void:
	if cosa in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_IN]: dietro = cosa == NOTIFICATION_APPLICATION_FOCUS_OUT; _ritmo()
func _tasto_fps() -> Button:
	var b := Button.new(); b.theme_type_variation = "Piano"; b.tooltip_text = "Fotogrammi al secondo: meno sono, meno lavora la scheda video"
	var scrivi := func(): b.text = "Fps: " + (str(int(preferenze.fps)) if preferenze.fps else "senza limite")
	b.pressed.connect(func():
		preferenze.fps = RITMI[(RITMI.find(int(preferenze.fps)) + 1) % RITMI.size()]
		_ritmo(); salva(); scrivi.call())
	scrivi.call()
	return b

## Compaiono solo se nella cartella `audio` c'è qualcosa da sentire.
func _tasti_volume() -> Array:
	var tasti := []
	for canale in (["Suoni"] if Suoni.ha_suoni() else []) + (["Musica"] if Suoni.ha_musica() else []):
		var chiave: String = canale.to_lower()
		var b := Button.new(); b.theme_type_variation = "Piano"; tasti.append(b)
		var scrivi := func(): b.text = "%s: %s" % [canale, "%d%%" % preferenze[chiave] if preferenze[chiave] else "no"]
		b.pressed.connect(func():
			preferenze[chiave] = {100: 60, 60: 30, 30: 0}.get(int(preferenze[chiave]), 100)
			Suoni.regola(canale, preferenze[chiave]); salva(); scrivi.call())
		scrivi.call()
	return tasti

## Finestra normale o schermo intero in finestra: la seconda copre tutto senza bordi, e con Alt+Tab si passa subito ad altro.
var modo_finestra := Window.MODE_WINDOWED # normale o ingrandita: ci si torna quando si esce dallo schermo intero
func metti_schermo(intero: bool) -> void: get_window().mode = Window.MODE_FULLSCREEN if intero else modo_finestra
func cambia_schermo() -> void: metti_schermo(not preferenze.intero); _segui_finestra()
## La finestra può cambiare anche da sola (Alt+Invio lo gestisce Godot): preferenza e tasti seguono quello che è davvero.
func _segui_finestra() -> void:
	var modo := get_window().mode
	if modo in [Window.MODE_WINDOWED, Window.MODE_MAXIMIZED]: modo_finestra = modo
	elif modo == Window.MODE_MINIMIZED: return
	var intero := modo in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	if intero == preferenze.intero: return
	preferenze.intero = intero; salva()
	for b in get_tree().get_nodes_in_group("tasto_schermo"): b.text = _nome_schermo()
func _nome_schermo() -> String: return "Schermo: " + ("intero" if preferenze.intero else "finestra")
func _tasto_schermo() -> Button:
	var b := Button.new(); b.theme_type_variation = "Piano"; b.text = _nome_schermo(); b.tooltip_text = "Anche con F11"; b.add_to_group("tasto_schermo")
	b.pressed.connect(cambia_schermo)
	return b
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F11: cambia_schermo(); get_viewport().set_input_as_handled()

func _scelta_pedina(p: Dictionary, gruppo: ButtonGroup, scelta: bool, libera: bool, fai: Callable) -> Button:
	var b := Button.new(); b.toggle_mode = true; b.button_group = gruppo; b.set_pressed_no_signal(scelta); b.disabled = not libera
	b.custom_minimum_size = Vector2(78, 84); b.tooltip_text = p.nome if libera else p.nome + ": già presa"
	b.icon = Icone.foto.get(p.id); b.expand_icon = true; b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var suo := Color(p.colore)
	for q in [["normal", Stile.CAMPO, 0], ["hover", suo.lerp(Color.WHITE, 0.72), 0], ["pressed", suo.lerp(Color.WHITE, 0.72), 4], ["hover_pressed", suo.lerp(Color.WHITE, 0.72), 4], ["disabled", Color(Stile.CAMPO, 0.5), 0]]: b.add_theme_stylebox_override(q[0], Stile.riquadro(q[1], q[2], suo, 5, 0, 16))
	b.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.25))
	b.pressed.connect(fai)
	return b

func invito() -> String:
	if _online(): return codice
	var dove: String = preferenze.indirizzo
	if dove.begins_with("127.") and preferenze.tunnel: dove = preferenze.tunnel
	elif dove.begins_with("127.") and not indirizzi.is_empty(): dove = "%s:%d" % [indirizzi[0], Ospite.PORTA]
	return codice + "@" + dove

func sala() -> void:
	var capo: bool = stanza.capo == stanza.tu
	var n: int = stanza.giocatori.size()
	var o: Dictionary = stanza.opzioni
	var figli := [Stile.testo("Chi gioca?", 34, Stile.K, Stile.titoli),
		Stile.riga([Stile.testo("Codice", 18), Stile.pannello(Stile.testo(stanza.codice, 32, Stile.K, Stile.titoli), Stile.GIALLO, 10, 12, 0), Stile.tasto("Copia il codice" if _online() else "Copia l'invito", func(): DisplayServer.clipboard_set(invito()); avviso("Copiato: mandalo ai tuoi amici."))], 16)]
	if _online(): figli.append(Stile.entro(Stile.testo("Per entrare agli amici basta il codice.", 17, Color(Stile.K, 0.8), null, true), 560))
	elif capo:
		var tunnel := LineEdit.new(); tunnel.text = preferenze.tunnel; tunnel.placeholder_text = "vuoto: solo in casa"; tunnel.add_theme_font_size_override("font_size", 17)
		tunnel.text_changed.connect(func(t): preferenze.tunnel = t.strip_edges(); salva())
		figli.append(Stile.riga([Stile.testo("Indirizzo del tunnel, per internet", 17, Color(Stile.K, 0.8)), Stile.largo(tunnel)]))
	figli.append(Stile.filo())
	for g in stanza.giocatori:
		var note: Array = []
		if g.bot: note.append("bot")
		if g.id == stanza.tu: note.append("tu")
		if g.id == stanza.capo: note.append("ospita")
		if not g.collegato: note.append("scollegato")
		figli.append(Stile.riga([Stile.tondo(Icone.di(g.pedina, 36), 42, tavolo.colore_di(g.pedina).lerp(Color.WHITE, 0.72)), Stile.largo(Stile.testo(g.nome, 20, Stile.K, Stile.titoli)), Stile.testo(", ".join(note), 16, Color(Stile.K, 0.7)),
			Stile.tasto("Togli", func(): rete.manda({"t": "togli", "id": g.id}), "Piano") if capo and g.id != stanza.tu else null]))
	if capo and n < 6: figli.append(Stile.tasto("Aggiungi un bot", func(): rete.manda({"t": "aggiungiBot"})))
	var scelte := HBoxContainer.new(); scelte.add_theme_constant_override("separation", 5)
	var gruppo := ButtonGroup.new()
	for p in dati.pedine:
		var di = null
		for g in stanza.giocatori: if g.pedina == p.id: di = g.id
		var b := _scelta_pedina(p, gruppo, di == stanza.tu, di == null or di == stanza.tu, func(): preferenze.pedina = p.id; salva(); rete.manda({"t": "cambia", "pedina": p.id}))
		b.custom_minimum_size = Vector2(62, 62); scelte.add_child(b)
	figli.append_array([Stile.testo("La tua pedina", 17, Stile.K, Stile.titoli), scelte, Stile.filo()])
	for v in [["Quanto si gioca", "giri", [[0, "A oltranza"], [10, "10 giri"], [20, "20 giri"], [30, "30 giri"]]], ["Aste", "asta", [[0, "Senza aste"], [8, "8 s"], [15, "15 s"], [25, "25 s"]]], ["Passo dei bot", "velocita", [["calma", "Calmo"], ["normale", "Normale"], ["svelta", "Svelto"]]]]:
		var r := Stile.riga([Stile.largo(Stile.testo(v[0], 18))], 4)
		for x in v[2]:
			var b := Stile.tasto(x[1], func(): rete.manda({"t": "opzioni", "opzioni": {v[1]: x[0]}}), "Piano", capo)
			if o[v[1]] == x[0]: 
				for st in ["normal", "hover", "disabled"]: b.add_theme_stylebox_override(st, Stile._liscio(Stile.K, 6))
				for q in ["font_color", "font_hover_color", "font_disabled_color"]: b.add_theme_color_override(q, Color.WHITE)
			else: b.add_theme_color_override("font_disabled_color", Color(Stile.K, 0.6))
			r.add_child(b)
		figli.append(r)
	if capo: figli.append(Stile.tasto("Comincia la partita" if n > 1 else "Aspetta qualcuno o aggiungi un bot", func(): rete.manda({"t": "avvia"}), "Primo", n > 1))
	else: figli.append(Stile.testo("Quando ci siete tutti, chi ospita fa partire la partita.", 18, Stile.K, null, true))
	figli.append(Stile.tasto("Esci dalla stanza", esci, "Piano"))
	_foglio(figli, 600, 20)
