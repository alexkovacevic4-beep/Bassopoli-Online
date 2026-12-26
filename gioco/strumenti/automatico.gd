extends Node
## Solo per le prove: gioca da solo premendo i pulsanti veri dell'interfaccia.
##   --auto=ospita,<umani>,<bot>,<cartella foto>     --auto=entra,<cartella foto>
var main: Node
var voci: PackedStringArray
var cartella := ""
var foto := 0
var viste := {}
var mosse := 0

func _init(m: Node, comando: String) -> void: main = m; voci = comando.split(",")
func _ready() -> void:
	cartella = voci[-1]; get_window().mouse_passthrough = true # il mouse vero di chi usa il PC non deve disturbare la prova
	if OS.get_environment("BASSOPOLI_FRETTA"): Engine.time_scale = float(OS.get_environment("BASSOPOLI_FRETTA"))
	if voci[0] == "riprendi":
		if voci.size() > 2: main.preferenze.posti = {voci[1]: {"token": "prova", "indirizzo": "127.0.0.1:%d" % Ospite.PORTA, "ospite": false, "quando": 0}}; main.menu()
		await _un_po(0.5); _premi(main.schermo, "Riprendi la partita")
		if voci.size() > 2: # si guarda e basta
			while not main.partita.visible: await _un_po(0.1)
			if voci[1] in ["CASE", "DUEP"]: main.partita.di_chi = main.partita.m.tu; main.partita._lato()
			await _un_po(3.0); print(voci[1], " fps ", Engine.get_frames_per_second()); await _scatta(voci[1])
			if voci[1] == "CASE": await _mouse()
			get_tree().quit(); return
		while main.stanza.get("partita") == null: await _un_po(0.1)
		print("riprendi: rientrato in ", main.codice, ", giro ", main.stanza.partita.giro, ", io sono ", main.stanza.tu)
		_gioca(); return
	main.preferenze.nome = "Ada" if voci[0] == "ospita" else "Bruno"
	main.preferenze.pedina = "jack"; main.preferenze.posti = {}
	await _scatta("menu")
	var campi := _tutti(main.schermo, "LineEdit")
	if voci[0] == "ospita": main.menu(); await _un_po(0.5); _premi(main.schermo, "Ospita una partita")
	else:
		main.menu(); campi = _tutti(main.schermo, "LineEdit")
		while not FileAccess.file_exists(cartella + "/codice.txt"): await _un_po(0.3)
		await _un_po(0.3)
		campi[1].text = FileAccess.get_file_as_string(cartella + "/codice.txt")
		_premi(main.schermo, "Entra")
	while main.stanza.is_empty(): await _un_po(0.1)
	print(voci[0], ": in sala, codice ", main.codice)
	if voci[0] == "ospita":
		var f := FileAccess.open(cartella + "/codice.txt", FileAccess.WRITE); f.store_string(main.codice + "@127.0.0.1:%d" % Ospite.PORTA); f.close()
		for i in int(voci[2]): _premi(main.schermo, "Aggiungi un bot"); await _un_po(0.4)
		while main.stanza.giocatori.size() < int(voci[1]) + int(voci[2]): await _un_po(0.2)
		_premi(main.schermo, "A oltranza" if OS.get_environment("BASSOPOLI_LUNGA") else "10 giri"); _premi(main.schermo, "Svelto"); await _un_po(0.4)
		if OS.get_environment("BASSOPOLI_SENZA"): _premi(main.schermo, "Senza aste"); await _un_po(0.4)
		await _scatta("sala"); _premi(main.schermo, "Comincia la partita")
	while main.stanza.get("partita") == null: await _un_po(0.2)
	print(voci[0], ": partita cominciata")
	if OS.get_environment("BASSOPOLI_FILM"): _film()
	_gioca()
## Muove un mouse finto sul ventaglio, sul menu e sulle frasi, e controlla che rispondano.
func _punta(p: Vector2, clic := false) -> void:
	var v := get_viewport()
	var e := InputEventMouseMotion.new(); e.position = p; e.global_position = p; v.push_input(e, true)
	if clic: for giu in [true, false]: var b := InputEventMouseButton.new(); b.position = p; b.global_position = p; b.button_index = MOUSE_BUTTON_LEFT; b.pressed = giu; v.push_input(b, true); await _un_po(0.05)
	await _un_po(0.1)
## Un provino della telecamera: un fotogramma ogni mezzo secondo, venticinque per foglio.
func _film() -> void:
	for f in 4:
		var foglio := Image.create_empty(2000, 1125, false, Image.FORMAT_RGB8)
		for k in 25:
			await _un_po(0.45); await RenderingServer.frame_post_draw
			var i := get_viewport().get_texture().get_image(); i.convert(Image.FORMAT_RGB8); i.resize(400, 225, Image.INTERPOLATE_BILINEAR)
			@warning_ignore("integer_division")
			foglio.blit_rect(i, Rect2i(0, 0, 400, 225), Vector2i(k % 5 * 400, k / 5 * 225))
		foglio.save_png("%s/film%d.png" % [cartella, f])
	get_tree().quit()
func _mouse() -> void:
	var p: Partita = main.partita
	var s: Vector2 = main.ui.size
	p.di_chi = ""; p._lato()
	await _scatta("ventaglio-chiuso")
	await _punta(Vector2(s.x / 2 + 30, s.y - 20)); await _un_po(0.6); await _punta(Vector2(s.x / 2 + 150, s.y - 60))
	if not p.ventaglio.aperto: push_error("il ventaglio non si apre")
	await _scatta("ventaglio-aperto")
	await _punta(Vector2(s.x / 2 + 150, s.y - 60), true); await _un_po(0.3)
	if p.scheda < 0: push_error("la carta del ventaglio non apre il contratto")
	await _punta(Vector2(s.x / 2, s.y / 2)); await _un_po(0.3)
	if p.ventaglio.aperto: push_error("il ventaglio non si chiude")
	await _scatta("ventaglio-contratto"); p.apri(-1)
	await _punta(p.testata.get_global_rect().get_center(), true); await _un_po(0.2)
	if not p.tendina.visible: push_error("il menu non si apre")
	await _punta(p.reazioni.get_global_rect().get_center(), true); await _un_po(0.2)
	if p.tendina.visible or not p.frasi.visible: push_error("menu e frasi non si danno il cambio")
	await _scatta("frasi")
	await _punta(p.testata.get_global_rect().get_center(), true); await _scatta("menu-partita")
	await _punta(Vector2(s.x / 2, s.y / 2), true)
	if p.tendina.visible: push_error("il menu non si chiude")
	# le conferme: annullare non cambia niente, confermare sì
	p.apri(5); await _un_po(0.2)
	_premi(p.lato, "Ipoteca"); await _un_po(0.2)
	if not p.velo.visible: push_error("l'ipoteca non chiede conferma")
	await _scatta("conferma")
	var esc := InputEventAction.new(); esc.action = "ui_cancel"; esc.pressed = true; get_viewport().push_input(esc); await _un_po(0.4)
	if p.velo.visible or p.m.partita.proprieta["5"].ipotecata: push_error("Esc non annulla l'ipoteca")
	_premi(p.lato, "Ipoteca"); await _un_po(0.2); _premi(p.velo, "Annulla"); await _un_po(0.4)
	if p.velo.visible or p.m.partita.proprieta["5"].ipotecata: push_error("Annulla non annulla l'ipoteca")
	_premi(p.lato, "Ipoteca"); await _un_po(0.2); _premi(p.velo, "Ipoteca"); await _un_po(1.0)
	if not p.m.partita.proprieta["5"].ipotecata: push_error("la conferma non ipoteca")
	await _scatta("ipotecata"); p.apri(6); await _scatta("carta-mia"); p.apri(37); await _scatta("carta-altrui"); p.apri(-1)
	p._esci(); await _un_po(0.2)
	if not p.velo.visible: push_error("uscire non chiede conferma")
	_premi(p.velo, "Annulla")
func _un_po(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
func _tutti(n: Node, tipo: String) -> Array: return n.find_children("*", tipo, true, false)
func _premi(dove: Node, testo: String) -> bool:
	for b in _tutti(dove, "Button"):
		if b.text.begins_with(testo) and not b.disabled and b.is_visible_in_tree(): b.pressed.emit(); return true
	push_error("Pulsante non trovato: " + testo)
	return false
func _scatta(nome: String) -> void:
	if viste.has(nome) or DisplayServer.get_name() == "headless": return
	viste[nome] = true; await _un_po(1.2); await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s-%s.png" % [cartella, voci[0], nome])
func _process(_dt: float) -> void:
	if DisplayServer.get_name() != "headless" and not viste.has("timbro") and main.tavolo.scossa > 0.0:
		
		viste["timbro"] = true
		for k in 4:
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%s-timbro%d.png" % [cartella, voci[0], k]); await _un_po(0.2)
	if voci[0] == "ospita" and main.occupato and main.partita.visible and main.tavolo.scena == "dadi" and not viste.has("dadi"): _scatta("dadi")
func _gioca() -> void:
	var p: Partita = main.partita
	while main.stanza.get("partita") != null:
		await _un_po(0.25 if Engine.time_scale == 1 else 0.02)
		if main.occupato or p.m.is_empty(): continue
		var s: Dictionary = p.m.partita
		if s.asta != null and p._senza_aste(): push_error("asta in una partita senza aste")
		if s.fase == "finita":
			await _scatta("fine")
			print(voci[0], ": FINITA dopo ", mosse, " mosse, giro ", s.giro, ", vince ", p._g(s.vincitore).nome, ", soldi ", s.giocatori.map(func(g): return g.soldi)); get_tree().quit(); return
		if p.m.puoi.tocca == false and s.scambi.any(func(t): return t.a == p.m.tu): await _scatta("scambio")
		if p.m.puoi.get("salvabile") == false: await _scatta("rovina")
		await _scatta("fase-" + s.fase if p.m.puoi.tocca else "attesa-" + s.fase)
		if main.occupato or p.m.is_empty(): continue
		if not p.m.puoi.costruisci.is_empty() if p.m.puoi.get("costruisci") is Array else false:
			p.di_chi = p.m.tu; p._lato(); await _scatta("cantiere")
			var i: int = p.m.puoi.costruisci[0] if not main.occupato and not p.m.puoi.costruisci.is_empty() else -1
			if i >= 0 and p._g(p.m.tu).soldi > 400: p.agisci({"tipo": "costruisci", "casella": i, "case": s.proprieta[str(i)].case}); mosse += 1; continue
		if mosse == 12: p.apri(39); await _scatta("contratto"); p.apri(-1)
		if p.velo.visible: await _scatta("chiede"); _premi(p.velo, _tutti(p.velo, "Button")[0].text); await _un_po(0.05); continue
		var b := (_tutti(p.carta, "Button") + _tutti(p.azioni, "Button") + (_tutti(p.lato, "Button") if s.fase == "compra" and p.m.puoi.tocca else [])).filter(func(x): return x.is_visible_in_tree() and not x.disabled and x.text not in ["Scelgo io", "Costruisci", "Classifica", "Tutte", "×"])
		if b.is_empty() or p.inviato >= 0: continue
		var quale: Button = b[0] if randf() < 0.75 else b.pick_random()
		mosse += 1; if quale.text in ["Non comprare", "Lascia all'asta"]: print(voci[0], ": preme ", quale.text)
		quale.pressed.emit()
