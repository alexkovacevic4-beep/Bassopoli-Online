class_name Partita
extends Control
## L'interfaccia durante la partita. Mostra solo i pulsanti che il server accetterebbe (m.puoi): qui non ci sono regole.
var main: Node
var m := {} # ultimo messaggio "stanza"
var inviato := -1 # passo per cui si è già mandata un'azione: evita i doppi clic
var scheda := -1 # casella aperta nel contratto
var di_chi := "" # giocatore di cui si guardano le proprietà
var toccava := ""
var da_solo := false # il contratto è stato aperto dal gioco, non dal giocatore
var torna := "" # elenco da cui si è aperto il contratto
var foglio: Control # il contratto intero, quando si vede
var di_chi_e: Label # la scritta in cima alla carta
var tasti: Control # i pulsanti sulla carta
var scambio := Scambio.new(self)
var mikado := Mikado.new(self)
var striscia := PanelContainer.new() # le proposte rimandate e la mia in attesa
var rimandati := {} # le proposte a cui si è detto "Ci penso"
var velo := ColorRect.new() # la richiesta di conferma, davanti a tutto
var vale := Callable() # finché è vera la domanda ha senso
var dorso: Control # la carta pescata, ancora coperta

var persone := VBoxContainer.new()
var azioni := PanelContainer.new()
var lato := PanelContainer.new()
var ventaglio := Ventaglio.new()
var banconote := Banconote.new()
var carta := PanelContainer.new()
var fine := PanelContainer.new()
var testata: Button # il menu ad hamburger
var tendina := PanelContainer.new()
var reazioni: Button # le frasi pronte
var frasi := PanelContainer.new()
var cartelle := {} # id giocatore -> pannello
var barra: ProgressBar
var scadenza := 0.0
var classifica_chiusa := false

func _init(principale: Node) -> void:
	main = principale
	visible = false; mouse_filter = MOUSE_FILTER_IGNORE; set_anchors_preset(PRESET_FULL_RECT)
	testata = _tondino("menu", _apri_tendina); reazioni = _tondino("chat", _apri_frasi)
	for c in [mikado, persone, banconote, reazioni, lato, striscia, azioni, ventaglio, carta, fine, testata, tendina, frasi, scambio, velo]: add_child(c)
	velo.color = Color(0.03, 0.08, 0.16, 0.55); velo.set_anchors_preset(PRESET_FULL_RECT); velo.visible = false; velo.z_index = 5
	ventaglio.scelta.connect(func(i): apri(-1 if scheda == i else i))
	persone.set_anchors_and_offsets_preset(PRESET_TOP_LEFT, PRESET_MODE_MINSIZE, 16); persone.add_theme_constant_override("separation", 8); persone.mouse_filter = MOUSE_FILTER_IGNORE
	testata.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_MINSIZE, 16); testata.grow_horizontal = GROW_DIRECTION_BEGIN
	azioni.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM, PRESET_MODE_MINSIZE, 18); azioni.grow_horizontal = GROW_DIRECTION_BOTH; azioni.grow_vertical = GROW_DIRECTION_BEGIN
	tendina.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_MINSIZE, 16); tendina.offset_top = 80; tendina.grow_horizontal = GROW_DIRECTION_BEGIN
	frasi.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT, PRESET_MODE_MINSIZE, 16); frasi.offset_bottom = -82; frasi.offset_top = -82; frasi.grow_horizontal = GROW_DIRECTION_BEGIN; frasi.grow_vertical = GROW_DIRECTION_BEGIN
	striscia.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM, PRESET_MODE_MINSIZE); striscia.grow_horizontal = GROW_DIRECTION_BOTH; striscia.add_theme_stylebox_override("panel", Stile.riquadro(Stile.CARTA, 0, Stile.K, 9, 12, 16)); striscia.visible = false
	for p in [tendina, frasi]: p.visible = false; p.add_theme_stylebox_override("panel", Stile.riquadro(Stile.CARTA, 0, Stile.K, 12, 18, 18))
	lato.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_MINSIZE, 16); lato.offset_top = 80; lato.add_theme_stylebox_override("panel", StyleBoxEmpty.new()); lato.mouse_filter = MOUSE_FILTER_IGNORE; lato.grow_horizontal = GROW_DIRECTION_BEGIN; lato.visible = false
	reazioni.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT, PRESET_MODE_MINSIZE, 16); reazioni.grow_horizontal = GROW_DIRECTION_BEGIN; reazioni.grow_vertical = GROW_DIRECTION_BEGIN
	for p in [carta, fine]: p.set_anchors_and_offsets_preset(PRESET_CENTER, PRESET_MODE_MINSIZE); p.grow_horizontal = GROW_DIRECTION_BOTH; p.grow_vertical = GROW_DIRECTION_BOTH; p.visible = false
	for p in [lato, tendina, frasi, azioni, striscia]: Stile.aderente(p)
	main.tavolo.casella_toccata.connect(func(i): apri(-1 if scheda == i else i))
	main.tavolo.timbrata.connect(_bolla)

func nascondi() -> void:
	if dorso: dorso.queue_free(); dorso = null
	visible = false; velo.visible = false; scambio.chiudi(); mikado.chiudi(); striscia.visible = false; rimandati = {}; m = {}; scheda = -1; di_chi = ""; torna = ""; inviato = -1; toccava = ""; classifica_chiusa = false
	ventaglio.svuota(); banconote.svuota()
	for p in [lato, carta, fine, tendina, frasi]: p.visible = false
	main.tavolo.scarto = 0.0; da_solo = false

# ---------- letture ----------

func _g(id: String) -> Dictionary: # nella partita
	for g in m.partita.giocatori: if g.id == id: return g
	return {}
func _p(id: String) -> Dictionary: # nella stanza
	for g in m.giocatori: if g.id == id: return g
	return {}
func _casella(i: int) -> Dictionary: return main.dati.caselle[i]
func _colore(id: String) -> Color: return main.tavolo.colore_di(_p(id).pedina)
func _nome(id: String) -> String: return "Tu" if id == m.tu else _g(id).nome
func _a_chi(id: String) -> String: var n: String = _g(id).nome; return ("ad " if n.to_lower().begins_with("a") else "a ") + n
func _sue(id: String) -> Array:
	var l := []
	for k in m.partita.proprieta: if m.partita.proprieta[k].di == id: l.append(int(k))
	l.sort()
	return l
func puo(cosa: String, i: int) -> bool: return m.puoi is Dictionary and m.puoi.get(cosa) is Array and m.puoi[cosa].has(i)

func agisci(azione: Dictionary) -> void:
	var a := azione.duplicate(); a.passo = m.partita.passo
	if not main.rete.manda({"t": "azione", "azione": a}): scambio.respinta(); rifai(); main.avviso("Sei scollegato: aspetta un attimo."); return
	inviato = m.partita.passo
	rifai()
	await get_tree().create_timer(3.0).timeout # se la risposta si è persa, i pulsanti tornano
	if inviato == a.passo and not m.is_empty() and m.partita.passo == a.passo: inviato = -1; rifai()
func _tasto(t: String, azione: Dictionary, tipo := "Button", acceso := true) -> Button: return Stile.tasto(t, func(): agisci(azione), tipo, acceso and inviato < 0)

# ---------- conferme ----------

## Prima di una mossa che non si può disfare: `si` è la scritta del pulsante, `fai` la mossa.
func chiedi(titolo: String, spiega: String, si: String, fai: Callable, finche := Callable()) -> void:
	Stile.vuota(velo); vale = finche
	var chiudi := func(): velo.visible = false
	var conferma := func():
		velo.visible = false
		while main.occupato: await get_tree().process_frame # si sta ancora mostrando una mossa
		if not m.is_empty() and (not finche.is_valid() or finche.call()): fai.call()
	var dice := Stile.centrato(spiega, 19, Color(Stile.K, 0.85), null, true); Stile.entro(dice, 440)
	var capo := Stile.centrato(titolo, 29, Stile.K, Stile.titoli, true); Stile.entro(capo, 440)
	var no := Stile.tasto("Annulla", chiudi)
	var p := Stile.pannello(Stile.colonna([capo, dice, _fila([Stile.tasto(si, conferma, "Primo"), no])], 16), Stile.CARTA, 28, 26, 24)
	velo.add_child(p); p.set_anchors_and_offsets_preset(PRESET_CENTER, PRESET_MODE_MINSIZE); p.grow_horizontal = GROW_DIRECTION_BOTH; p.grow_vertical = GROW_DIRECTION_BOTH
	velo.visible = true; no.grab_focus()
	await get_tree().process_frame # i testi che vanno a capo sanno quanto sono alti solo dopo un giro
	if is_instance_valid(p): p.reset_size(); p.set_anchors_and_offsets_preset(PRESET_CENTER, PRESET_MODE_MINSIZE)
## Un pulsante che prima chiede conferma.
func _delicato(t: String, tipo: String, titolo: String, spiega: String, si: String, azione: Dictionary, finche := Callable()) -> Button:
	return Stile.tasto(t, func(): chiedi(titolo, spiega, si, func(): agisci(azione), finche), tipo, inviato < 0)
func _elenca(l: Dictionary) -> String: # "Merlara, Urbana e 150 S"
	var v: Array = l.caselle.map(func(i): return _casella(i).nome)
	if l.soldi: v.append(Stile.schei(l.soldi))
	if l.carte: v.append("una carta nebbia" if l.carte == 1 else "%d carte nebbia" % l.carte)
	if v.is_empty(): return "niente"
	return v[0] if v.size() == 1 else ", ".join(v.slice(0, -1)) + " e " + v[-1]
func _esci() -> void:
	if m.partita.fase == "finita": main.esci(); return
	chiedi("Uscire dalla partita?", "Ospiti tu: la partita si ferma per tutti, ma resta salvata e la riprendi dal menu." if Ospite.acceso() else "Al tuo posto gioca il bot finché non rientri dal menu.", "Esci", main.esci)

# ---------- disegno ----------

## Appena parte l'animazione i vecchi pulsanti non valgono più.
func prima_degli_eventi(nuovo: Dictionary) -> void:
	for e in nuovo.partita.eventi:
		if e.tipo in ["dadi", "muovi", "nebbia", "acquisto"]: azioni.visible = false; carta.visible = false
		# a ogni acquisto tutti vedono il contratto che riceve il timbro
		if (e.tipo == "acquisto" or e.tipo == "aggiudicata" and e.chi != null) and (da_solo or scheda < 0 and di_chi == ""): scheda = int(e.casella); da_solo = true; _lato()

func mostra(nuovo: Dictionary) -> void:
	var prima := m
	m = nuovo; visible = true
	if prima.is_empty() or prima.partita.versioneStato != m.partita.versioneStato: inviato = -1
	scadenza = Time.get_ticks_msec() + m.astaMs if m.astaMs != null else 0.0
	if m.partita.fase != "finita": classifica_chiusa = false
	# quando puoi comprare, o c'è un'asta, il contratto si apre da solo, e poi si richiude
	if m.partita.fase == "compra" and m.puoi.tocca: scheda = _g(m.tu).pos; di_chi = ""; da_solo = true
	elif m.partita.asta != null: scheda = m.partita.asta.casella; di_chi = ""; da_solo = true
	elif da_solo: scheda = -1; da_solo = false
	rifai()
	if m.anima: _voli(m.partita.eventi); _racconta(m.partita.eventi)
	_avvisa()

func rifai() -> void:
	if m.is_empty(): return
	if velo.visible and vale.is_valid() and not vale.call(): velo.visible = false # nel frattempo è cambiato qualcosa
	_persone(); _azioni(); _striscia(); _mano(); _carta(); _lato(); _fine(); scambio.aggiorna(); mikado.aggiorna()
	if tendina.visible: _riempi_tendina()

## Le mie proprietà e i miei schei.
func _mano() -> void:
	var s: Dictionary = m.partita
	var sue := _sue(m.tu)
	# prima i paesi, un colore accanto all'altro, poi stazioni e bollette
	sue.sort_custom(func(a, b): var x: int = ["paese", "stazione", "societa"].find(_casella(a).tipo) * 100 + a; var y: int = ["paese", "stazione", "societa"].find(_casella(b).tipo) * 100 + b; return x < y)
	ventaglio.metti(sue, func(i): return str(s.proprieta[str(i)]) + str(s.affitti.get(str(i))), func(i): return _mini(i, int(Ventaglio.LARGA)))
	banconote.metti(maxi(0, _g(m.tu).soldi))

func _tondino(nome: String, fai: Callable) -> Button:
	var b := Button.new(); b.custom_minimum_size = Vector2(56, 56); b.pressed.connect(fai); b.focus_mode = FOCUS_NONE
	for q in [["normal", Stile.CARTA], ["hover", Stile.GIALLO], ["pressed", Stile.GIALLO]]: b.add_theme_stylebox_override(q[0], Stile.riquadro(q[1], 0, Stile.K, 0, 9, 18))
	var i := Stile.icona(nome, 32); b.add_child(i); i.set_anchors_and_offsets_preset(PRESET_CENTER, PRESET_MODE_MINSIZE)
	b.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT if nome == "menu" else PRESET_BOTTOM_RIGHT, PRESET_MODE_MINSIZE, 16)
	return b
func _voce(t: String, fai: Callable, chiude := true) -> Button:
	var b := Stile.tasto(t, func(): fai.call(); if chiude: tendina.visible = false; frasi.visible = false, "Piano"); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_font_override("font", Stile.titoli); return b
func _apri_tendina() -> void:
	frasi.visible = false; tendina.visible = not tendina.visible
	if tendina.visible: _riempi_tendina()
func _riempi_tendina() -> void:
	Stile.vuota(tendina)
	var s: Dictionary = m.partita
	var q: Button = main._tasto_qualita()
	var f: Button = main._tasto_schermo()
	var r: Button = main._tasto_fps()
	var volumi: Array = main._tasti_volume()
	for b in [q, r, f] + volumi: b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_font_override("font", Stile.titoli)
	var figli := [Stile.riga([Stile.largo(Stile.testo("Giro %d%s" % [s.giro, " di %d" % s.opzioni.giri if s.opzioni.giri else ""], 20, Stile.K, Stile.titoli)), Stile.pannello(Stile.testo(m.codice, 20, Stile.K, Stile.titoli), Stile.GIALLO, 7, 10, 0)]), Stile.filo(),
		_voce("Copia il codice" if main._online() else "Copia l'invito", func(): DisplayServer.clipboard_set(main.invito()); main.avviso("Copiato: chi ha perso la linea rientra da solo dal suo gioco.")),
		q, r, f] + volumi + [_voce_bancarotta(), _voce("Esci", _esci), Stile.filo(), Stile.testo("Ultime mosse", 16, Color(Stile.K, 0.7), Stile.titoli)]
	for mossa in s.registro.slice(-5):
		var l := Stile.entro(Stile.testo(mossa.testo, 16, Stile.K, null, true), 310); figli.append(l)
	tendina.add_child(Stile.colonna(figli, 5)); tendina.reset_size()
## Arrendersi quando si vuole, anche se non è il proprio turno.
func _voce_bancarotta() -> Button:
	if not (m.puoi is Dictionary and m.puoi.get("arrenditi", false)): return null
	var a = m.partita.debiti[0].a if _indebitato() else null # chi deve pagare un giocatore lascia tutto a lui
	var altri: Array = m.partita.giocatori.filter(func(g): return g.id != m.tu and not g.fallito)
	var spiega := "Perdi tutti i tuoi schei e gli edifici, e le tue proprietà tornano libere." if a == null else "Perdi tutto: schei e proprietà vanno %s, che devi ancora pagare." % _a_chi(a)
	spiega += " Resta solo %s, che vince la partita." % altri[0].nome if altri.size() == 1 else " Resti a guardare fino alla fine."
	var b := _voce("Bancarotta", func(): chiedi("Dichiarare bancarotta?", spiega + " Non si torna indietro.", "Mi arrendo", func(): agisci({"tipo": "arrenditi"}),
		func(): return m.puoi is Dictionary and m.puoi.get("arrenditi", false) and a == (m.partita.debiti[0].a if _indebitato() else null)))
	for q in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: b.add_theme_color_override(q, Stile.ROSSO)
	return b
func _apri_frasi() -> void:
	tendina.visible = false; frasi.visible = not frasi.visible
	if frasi.get_child_count(): return
	frasi.add_child(Stile.colonna(range(main.dati.reazioni.size()).map(func(n): return _voce(main.dati.reazioni[n], func(): main.rete.manda({"t": "reazione", "n": n}))), 2)); frasi.reset_size()
## Un clic fuori chiude il menu e le frasi.
func _input(e: InputEvent) -> void:
	if visible and velo.visible:
		if e.is_action_pressed("ui_cancel"): velo.visible = false; get_viewport().set_input_as_handled()
		return
	if visible and scambio.visible:
		if e.is_action_pressed("ui_cancel"): scambio.chiudi(); get_viewport().set_input_as_handled()
		return
	if not visible or not (e is InputEventMouseButton) or not e.pressed: return
	for q in [[tendina, testata], [frasi, reazioni]]: if q[0].visible and not q.any(func(c): return c.get_global_rect().has_point(e.position)): q[0].visible = false

func _persone() -> void:
	Stile.vuota(persone); cartelle = {}
	var s: Dictionary = m.partita
	for k in s.giocatori.size():
		var g: Dictionary = s.giocatori[k]
		var p := _p(g.id)
		var tocca: bool = not s.mikado.scelte.has(g.id) if s.fase == "mikado" else k == s.turno and s.fase != "finita"
		# una targhetta del colore della pedina; quella di chi gioca è più lunga e bordata di bianco
		var colore := _colore(g.id)
		var su := Stile.sopra(colore, 0.5)
		var stati := ["fuori"] if g.fallito else [("bot al posto" if p.automatico else "scollegato" if not p.collegato else "bot" if p.bot else ""), "in nebbia" if g.nebbia else "", "carta nebbia" if not g.carte.is_empty() else ""].filter(func(x): return x != "")
		var nome := Stile.testo(_nome(g.id), 16, su, Stile.titoli); nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; nome.clip_text = true
		var chi := Stile.colonna([nome, Stile.testo("in bancarotta" if g.fallito else Stile.schei(g.soldi), 15 if g.fallito else 21, su, Stile.titoli)], -5); chi.alignment = BoxContainer.ALIGNMENT_CENTER
		var note := Stile.colonna(stati.map(func(t): var l := Stile.testo(t, 13, su); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; return l), -4); note.alignment = BoxContainer.ALIGNMENT_CENTER
		var aspetto := Stile.riquadro(colore, 4 if tocca else 0, Color.WHITE, 5, 14 if tocca else 6, 28); aspetto.content_margin_right = 18
		var c := Stile.incornicia(Stile.riga([Stile.tondo(Icone.di(p.pedina, 40), 46, Color.WHITE), Stile.largo(chi), note], 9), aspetto)
		c.custom_minimum_size.x = 236 if tocca else 206; c.size_flags_horizontal = SIZE_SHRINK_BEGIN; c.modulate.a = 0.55 if g.fallito else 1.0
		c.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		c.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: di_chi = "" if di_chi == g.id else g.id; scheda = -1; da_solo = false; _lato())
		persone.add_child(c); cartelle[g.id] = c

func reazione(id: String, t: String) -> void:
	if not cartelle.has(id): return
	Suoni.suona("messaggio")
	_vola(cartelle[id], t, Stile.K, Stile.GIALLO, 2.4)

## Com'è andata a finire con gli scambi, e i suoni di quello che è successo.
func _racconta(eventi: Array) -> void:
	for e in eventi:
		if e.tipo in ["asta", "offerta", "affare", "bancarotta", "vittoria"] or e.tipo == "proposta" and e.a == m.tu: Suoni.suona(e.tipo)
		if e.tipo == "rifiuto" and e.a == m.tu: main.avviso("%s ha rifiutato il tuo scambio." % _g(e.chi).nome)
		if e.tipo == "affare":
			for r in m.partita.registro.slice(-4): if r.testo.begins_with("Affare fatto"): main.avviso(r.testo)
func _voli(eventi: Array) -> void:
	var somme := {}
	for e in eventi: if e.tipo == "soldi": somme[e.chi] = somme.get(e.chi, 0) + e.quanto
	if somme.get(m.tu, 0) != 0: Suoni.suona("incasso" if somme[m.tu] > 0 else "pagamento")
	for id in somme: if somme[id] != 0 and cartelle.has(id): _vola(cartelle[id], ("+" if somme[id] > 0 else "") + Stile.schei(somme[id]), Color.WHITE, Stile.VERDE if somme[id] > 0 else Stile.ROSSO, 1.8)
func _vola(da: Control, t: String, colore: Color, sfondo: Color, dura: float) -> void:
	await get_tree().process_frame # le cartelle appena create non hanno ancora una posizione
	if not is_instance_valid(da): return
	var p := Stile.pannello(Stile.testo(t, 21, colore, Stile.titoli), sfondo, 11, 14, 8); p.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(p); p.global_position = da.global_position + Vector2(da.size.x + 10, 8)
	var w := create_tween(); w.tween_property(p, "position:x", p.position.x + 26, dura).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT); w.tween_property(p, "modulate:a", 0.0, 0.3); w.tween_callback(p.queue_free)

func _avvisa() -> void:
	var s: Dictionary = m.partita
	var adesso := ""
	if m.puoi is Dictionary and m.puoi.tocca: adesso = "asta%d" % s.asta.id if s.asta != null else s.fase if s.fase in ["debito", "mikado"] else "turno%d" % s.contaTurni
	if adesso and adesso != toccava and not get_window().has_focus(): get_window().request_attention()
	if adesso.begins_with("turno") and adesso != toccava: Suoni.suona("turno")
	toccava = adesso

# ---------- le azioni del momento ----------

func _blocco(titolo: String, sotto: String, tasti: Array, mio := false) -> void:
	var figli := [Stile.testo(titolo, 27, Stile.K, Stile.titoli)]
	if sotto: figli.append(Stile.testo(sotto, 18, Color(Stile.K, 0.8)))
	for f in figli: f.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not tasti.is_empty(): var r := Stile.riga(tasti, 12); r.alignment = BoxContainer.ALIGNMENT_CENTER; figli.append(r)
	_metti_azioni(figli, mio)
func _metti_azioni(figli: Array, mio: bool) -> void:
	azioni.add_theme_stylebox_override("panel", Stile.riquadro(Stile.CARTA, 5 if mio else 0, Stile.GIALLO, 18, 18, 22))
	azioni.add_child(Stile.colonna(figli, 8)); azioni.visible = true
	azioni.reset_size()

func _azioni() -> void:
	Stile.vuota(azioni); barra = null
	var s: Dictionary = m.partita
	var q = m.puoi
	var regole: Dictionary = main.dati.regole
	var io := _g(m.tu)
	var cor: Dictionary = s.giocatori[s.turno]
	var mio: bool = q.tocca
	if s.fase == "finita": _blocco("Vince %s!" % _g(s.vincitore).nome, "Paga da bere.", [Stile.tasto("Classifica", func(): classifica_chiusa = false; _fine(), "Primo")], true); return
	if s.fase == "mikado": azioni.visible = false; return # si sceglie dal tovagliolo
	if s.asta != null: _asta(s.asta, q, io); return
	for t in s.scambi:
		if t.a == m.tu and not rimandati.has(t.id) and s.carta == null:
			var chi: Dictionary = _g(t.da)
			var guai: String = "Non hai abbastanza schei per accettare." if t.chiede.soldi > io.soldi else "%s non ha più abbastanza schei." % chi.nome if t.offre.soldi > chi.soldi else ""
			var accetta := _delicato("Accetta", "Verde", "Accettare lo scambio?", "Dai %s. Ricevi %s." % [_elenca(t.chiede), _elenca(t.offre)], "Scambia", {"tipo": "accetta", "scambio": t.id}, func(): return m.partita.scambi.any(func(x): return x.id == t.id))
			if guai: accetta.disabled = true
			else: guai = gruppi_completati(t.da, t.offre.caselle, t.chiede.caselle)
			_metti_azioni([_centrato("%s ti propone uno scambio" % chi.nome, 26, Stile.titoli), _fila([_merce("Ti dà", t.offre), _merce("Vuole", t.chiede)], 34), _centrato(guai, 17) if guai else null,
				_fila([accetta, Stile.tasto("Rilancia", func(): scambio.apri(t.da, {"sostituisce": int(t.id), "dai": t.chiede, "prendi": t.offre}), "Button", inviato < 0), _tasto("Rifiuta", {"tipo": "rifiutaScambio", "scambio": t.id}), Stile.tasto("Ci penso", func(): rimandati[t.id] = true; rifai(), "Piano")])], true)
			return
	if s.fase == "debito":
		var d: Dictionary = s.debiti[0]
		var a: String = _a_chi(d.a) if d.a != null else "alla banca"
		if not mio: _blocco("%s deve %s" % [_g(d.da).nome, Stile.schei(d.quanto)], "Cerca schei per pagare", []); return
		if q.salvabile: _blocco("Devi %s %s" % [Stile.schei(d.quanto), a], "Ne hai %d: vendi o ipoteca per %s" % [io.soldi, Stile.schei(d.quanto - io.soldi)], [_delicato("Racimola per me", "Primo", "Racimolare %s?" % Stile.schei(d.quanto - io.soldi), "Il gioco ipoteca le tue proprietà, partendo dalle meno care, e se non basta vende anche gli edifici.", "Racimola", {"tipo": "racimola"}, _indebitato), Stile.tasto("Scelgo io", func(): di_chi = m.tu; scheda = -1; _lato()), _scambia()], true)
		else: _blocco("Devi %s %s" % [Stile.schei(d.quanto), a], "Neanche vendendo tutto ce la fai.", [_delicato("Dichiara bancarotta", "Primo", "Dichiarare bancarotta?", "Perdi tutto quello che hai e resti a guardare fino alla fine. Non si torna indietro.", "Mi arrendo", {"tipo": "bancarotta"}, _indebitato), _scambia()], true)
		return
	if not mio:
		var cosa: String = {"tira": "È in nebbia e cerca la strada" if cor.nebbia else "Sta per tirare i dadi", "compra": "Pensa se comprare " + _casella(cor.pos).nome, "carta": "Legge la carta", "fine": "Sistema i suoi affari"}.get(s.fase, "")
		if _p(cor.id).automatico: cosa = "Gioca il bot finché non rientra"
		_blocco(("Sei fuori. " if io.fallito else "") + "Tocca " + _a_chi(cor.id), cosa, []); return
	var cantieri = Stile.tasto("Costruisci", func(): di_chi = m.tu; scheda = -1; _lato(), "Verde") if not q.costruisci.is_empty() else null
	match s.fase:
		"tira":
			if io.nebbia: _blocco("Sei in nebbia", "Tentativo %d di %d" % [io.tentativi + 1, regole.tentativiNebbia], [_tasto("Tira: serve un doppio", {"tipo": "tira"}, "Primo"), _tasto("Usa la carta", {"tipo": "usaCarta"}) if q.usaCarta else null, _tasto("Paga " + Stile.schei(regole.uscitaNebbia), {"tipo": "pagaNebbia"}) if q.pagaNebbia else null], true)
			else: _blocco("Doppio: tocca ancora a te" if s.doppi else "Tocca a te", "Al terzo doppio vai in nebbia" if s.doppi == 2 else "", [_tasto("Tira i dadi", {"tipo": "tira"}, "Primo"), cantieri, _scambia()], true)
		"compra":
			if scheda == int(io.pos): azioni.visible = false # i pulsanti sono sulla carta
			else: _blocco("%s è libera" % _casella(io.pos).nome, "", _compra(), true)
		"carta": azioni.visible = false # il pulsante sta sulla carta
		_: _blocco("Hai finito?", "", [_tasto("Passa il turno", {"tipo": "passaTurno"}, "Primo"), cantieri, _scambia()], true)
# ---------- scambi ----------

func puo_scambiare() -> bool: return not m.is_empty() and m.puoi is Dictionary and m.puoi.get("scambia", false)
func mia_proposta() -> Dictionary:
	for t in m.partita.scambi: if t.da == m.tu: return t
	return {}
func edificata(i: int) -> bool: # nel gruppo c'è almeno una casetta
	var g = _casella(i).get("gruppo")
	return g != null and range(40).any(func(j): return _casella(j).get("gruppo") == g and m.partita.proprieta[str(j)].case > 0)
## "Scambia", quando c'è almeno una proprietà da mettere sul piatto.
func _scambia() -> Button:
	if not puo_scambiare() or not mia_proposta().is_empty() or not m.partita.proprieta.values().any(func(p): return p.di != null): return null
	return Stile.tasto("Scambia", func(): scambio.apri())
func _completa(id: String, prende: Array, da: Array) -> Array: # i gruppi che uno si ritrova completi dopo lo scambio
	var r := []
	for i in prende:
		var g = _casella(i).get("gruppo")
		if g == null or r.has(g): continue
		if range(40).all(func(j): return _casella(j).get("gruppo") != g or prende.has(j) or m.partita.proprieta[str(j)].di == id and not da.has(j)): r.append(g)
	return r
func gruppi_completati(altro: String, ricevo: Array, do: Array) -> String:
	var nomi := func(l: Array) -> String: return " e ".join(l.map(func(g): return main.dati.gruppi[g].nome.to_lower()))
	var mio := _completa(m.tu, ricevo, do)
	var suo := _completa(altro, do, ricevo)
	return " ".join([("Con questo completi il gruppo %s." % nomi.call(mio)) if mio else "", ("Occhio: %s completa il gruppo %s." % [_g(altro).nome, nomi.call(suo)]) if suo else ""]).strip_edges()
## Sopra i pulsanti: le proposte a cui devo ancora rispondere e la mia in attesa.
func _striscia() -> void:
	Stile.vuota(striscia)
	var s: Dictionary = m.partita
	var righe := []
	var riga := func(t: String, b: Button): b.add_theme_font_override("font", Stile.titoli); righe.append(Stile.riga([Stile.largo(Stile.testo(t, 18)), b], 12))
	if s.asta == null and s.fase != "finita":
		for t in s.scambi:
			if t.a == m.tu and rimandati.has(t.id): riga.call("%s aspetta una risposta allo scambio" % _g(t.da).nome, Stile.tasto("Guarda", func(): rimandati.erase(t.id); rifai(), "Piano"))
			if t.da == m.tu: riga.call("La tua proposta %s è in attesa" % _a_chi(t.a), _tasto("Ritira", {"tipo": "rifiutaScambio", "scambio": t.id}, "Piano"))
	striscia.visible = not righe.is_empty()
	if striscia.visible: striscia.add_child(Stile.colonna(righe, 2)); striscia.reset_size()

func _indebitato() -> bool: return m.partita.fase == "debito" and m.puoi.tocca
func _senza_aste() -> bool: return m.partita.opzioni.get("senzaAste", false) # manca nelle partite salvate prima
func _compra() -> Array:
	var i := int(_g(m.tu).pos)
	var c := _casella(i)
	var compra := _tasto("Compra per " + Stile.schei(c.prezzo), {"tipo": "compra"}, "Primo", m.puoi.compra)
	if _senza_aste(): return [compra, _tasto("Non comprare", {"tipo": "rifiuta"})]
	return [compra,
		_delicato("Lascia all'asta", "Button", "Lasciare %s all'asta?" % c.nome, "Se la porta via chi offre di più, anche per molto meno di %s. Puoi fare un'offerta anche tu." % Stile.schei(c.prezzo), "All'asta", {"tipo": "rifiuta"}, func(): return m.partita.fase == "compra" and m.puoi.tocca and int(_g(m.tu).pos) == i)]
func _centrato(t: String, grande: int, carattere: Font = null) -> Label: return Stile.centrato(t, grande, Stile.K, carattere)
func _fila(tasti: Array, spazio := 12) -> HBoxContainer: var r := Stile.riga(tasti, spazio); r.alignment = BoxContainer.ALIGNMENT_CENTER; return r
## Una parte dello scambio: i contratti in piccolo, poi schei e carte nebbia.
func _merce(titolo: String, l: Dictionary) -> Control:
	var r: Array = l.caselle.map(func(i): return _mini(i, 132))
	var resto := []
	if l.soldi: resto.append(Stile.schei(l.soldi))
	if l.carte: resto.append("una carta nebbia" if l.carte == 1 else "%d carte nebbia" % l.carte)
	for t in resto: r.append(Stile.in_mezzo(Stile.pannello(Stile.testo(("+ " if not l.caselle.is_empty() else "") + t, 21, Stile.K, Stile.titoli), Stile.CAMPO, 12, 12, 0)))
	return Stile.colonna([_centrato(titolo, 17), _fila(r, 8)], 5)
func _mini(i: int, largo := 158) -> Control:
	var c := _casella(i)
	var s: Dictionary = m.partita
	var a = s.affitti.get(str(i))
	return Contratto.piccolo(main.dati, i, s.proprieta[str(i)], ("dadi × %d" % a if c.tipo == "societa" else Stile.schei(a)) if a else Stile.schei(c.prezzo), largo)

func _asta(a: Dictionary, q: Dictionary, io: Dictionary) -> void:
	var c := _casella(a.casella)
	barra = ProgressBar.new(); barra.show_percentage = false; barra.custom_minimum_size = Vector2(440, 12); barra.max_value = m.astaDurata if m.astaDurata else 1
	barra.add_theme_stylebox_override("background", Stile.riquadro(Stile.CAMPO, 0, Stile.K, 0, 0, 6)); barra.add_theme_stylebox_override("fill", Stile.riquadro(Stile.ROSSO, 0, Stile.K, 0, 0, 6))
	var figli := [_centrato("Asta: " + c.nome, 27, Stile.titoli), _centrato("%s: %s" % [_nome(a.leader), Stile.schei(a.offerta)] if a.leader != null else "Nessuna offerta (vale %s)" % Stile.schei(c.prezzo), 22), barra]
	var minimo: int = q.get("offri", 0)
	if minimo > 0:
		var base: int = minimo - main.dati.regole.rilancioMinimo
		var tasti := []
		for x in [10, 50, 100]: if base + x >= minimo and base + x <= io.soldi: tasti.append(_tasto(Stile.schei(base + x), {"tipo": "offri", "quanto": base + x, "asta": a.id}, "Primo" if tasti.is_empty() else "Button"))
		tasti.append(_tasto("Mi fermo", {"tipo": "fermati", "asta": a.id}, "Piano"))
		figli.append(_fila(tasti))
	else: figli.append(_centrato("L'offerta più alta è la tua." if a.leader == m.tu else "Sei fuori: guarda e commenta." if io.fallito else "Ti sei fermato." if a.fermi.has(m.tu) else "Non hai abbastanza schei per rilanciare.", 19))
	_metti_azioni(figli, minimo > 0)
func _process(_dt: float) -> void:
	azioni.position.y = size.y - 18 - ventaglio.alto - azioni.size.y # sopra il ventaglio, e si sposta con lui
	striscia.position.y = (azioni.position.y - 10 if azioni.visible else size.y - 18 - ventaglio.alto) - striscia.size.y
	if barra: barra.value = maxf(0.0, scadenza - Time.get_ticks_msec())

# ---------- carta pescata ----------

func _carta() -> void:
	var s: Dictionary = m.partita
	var c = s.carta
	if c == null: carta.visible = false; carta.set_meta("chi", ""); return
	var chiave := "%s%d%d%d" % [c.mazzo, c.id, s.passo, inviato]
	if carta.visible and carta.get_meta("chi", "") == chiave: return
	var nuova: bool = not carta.visible
	carta.set_meta("chi", chiave)
	Stile.vuota(carta)
	var d: Dictionary = main.dati.carte[c.mazzo][c.id]
	var colore := Stile.ARANCIO if c.mazzo == "imprevisti" else Stile.AZZURRO
	var nome := "Imprevisti" if c.mazzo == "imprevisti" else "Probabilità"
	var battuta := Stile.centrato(d.testo, 28, Stile.K, Stile.titoli, true); Stile.entro(battuta, 340); battuta.size_flags_vertical = SIZE_EXPAND_FILL; battuta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var effetto := Stile.centrato(d.effetto, 20, Stile.K, Stile.titoli, true); Stile.entro(effetto, 310)
	var figli := [Stile.tondo(Stile.icona(c.mazzo, 52, colore), 78, Color.WHITE), _centrato(nome, 33, Stile.insegna), battuta, Stile.pannello(effetto, Color.WHITE, 13, 12, 0),
		_fila([_tasto("Va ben", {"tipo": "leggiCarta"}, "Scuro")]) if c.chi == m.tu else _centrato("Legge " + _g(c.chi).nome, 18)]
	_vesti_carta(carta, colore)
	var dentro := Stile.colonna(figli, 12); dentro.custom_minimum_size = Vector2(340, 430)
	carta.add_child(Stile.incornicia(dentro, Stile.riquadro(Color(1, 1, 1, 0), 5, Color.WHITE, 20, 0, 16))); carta.visible = true; carta.reset_size()
	if nuova: _gira(colore, c.mazzo, nome)
func _vesti_carta(p: PanelContainer, colore: Color) -> void: p.add_theme_stylebox_override("panel", Stile.riquadro(colore, 0, Stile.K, 13, 30, 26))
## La carta arriva coperta dal mazzo e si gira.
func _gira(colore: Color, mazzo: String, nome: String) -> void:
	Suoni.suona("carta")
	if dorso: dorso.queue_free()
	carta.scale = Vector2(0.001, 1)
	var mia := PanelContainer.new(); dorso = mia; mia.mouse_filter = MOUSE_FILTER_IGNORE; mia.modulate.a = 0; _vesti_carta(mia, colore)
	var sotto := Stile.colonna([Stile.tondo(Stile.icona(mazzo, 130, colore), 190, Color.WHITE), _centrato(nome, 40, Stile.insegna)], 26); sotto.alignment = BoxContainer.ALIGNMENT_CENTER
	mia.add_child(Stile.incornicia(sotto, Stile.riquadro(Color(1, 1, 1, 0), 5, Color.WHITE, 20, 0, 16))); add_child(mia)
	await get_tree().process_frame
	if not is_instance_valid(mia): return
	carta.pivot_offset = carta.size / 2
	mia.size = carta.size; mia.position = carta.position; mia.pivot_offset = mia.size / 2
	mia.scale = Vector2.ONE * 0.35; mia.modulate.a = 1; mia.rotation = -0.35; mia.position.y += 260
	var t := create_tween()
	t.tween_property(mia, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(mia, "position", carta.position, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); t.parallel().tween_property(mia, "rotation", 0.0, 0.34)
	t.tween_interval(0.16); t.tween_property(mia, "scale:x", 0.001, 0.13).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	t.tween_callback(mia.queue_free)
	t.tween_property(carta, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# ---------- contratto e proprietà ----------

func apri(i: int, da := "") -> void:
	if m.is_empty(): return
	scheda = i; di_chi = ""; torna = da; da_solo = false; _lato()
func _lato() -> void:
	Stile.vuota(lato); foglio = null
	main.tavolo.sguardo = scheda if not da_solo else -1 # se la carta l'ha aperta qualcuno, la telecamera va a vedere
	if m.partita.fase == "compra" and m.puoi.tocca: _azioni() # i pulsanti stanno sulla carta o, se è chiusa, in basso
	main.tavolo.scarto = 0.0 if scheda < 0 and di_chi == "" else 1.0
	if scheda < 0 and di_chi == "": lato.visible = false; return
	lato.add_child(_contratto(scheda) if scheda >= 0 else _elenco(di_chi)); lato.visible = true; lato.reset_size()
	await get_tree().process_frame # i testi che vanno a capo sanno quanto sono alti solo dopo un giro
	lato.reset_size()
func _chiudi(colore := Stile.K) -> Button: return _x(func(): scheda = -1; di_chi = ""; _lato(), colore)
func _x(fai: Callable, colore := Stile.K) -> Button:
	var b := Stile.tasto("×", fai, "Piano"); b.add_theme_font_size_override("font_size", 28); b.custom_minimum_size.x = 40
	for st in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(st, Stile._liscio(Color(colore, 0.16 if st != "normal" else 0.0), 0))
	for q in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: b.add_theme_color_override(q, colore)
	return b
## Il timbro è appena caduto sul tabellone: la stessa impronta va sul contratto aperto.
func _bolla(i: int) -> void:
	if scheda != i or not is_instance_valid(foglio): return
	di_chi_e.text = "Venduta!"; tasti.modulate.a = 0 # non è più libera
	var strato := Control.new(); strato.mouse_filter = MOUSE_FILTER_IGNORE; foglio.add_child(strato)
	var b := TextureRect.new(); b.texture = main.tavolo.impronta; b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; b.mouse_filter = MOUSE_FILTER_IGNORE; b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	strato.add_child(b); b.size = Vector2(280, 112); b.pivot_offset = b.size / 2; b.position = foglio.size * Vector2(0.5, 0.56) - b.size / 2; b.rotation = -0.24
	b.scale = Vector2.ONE * 1.5; b.modulate.a = 0.0
	var t := create_tween().set_parallel(); t.tween_property(b, "scale", Vector2.ONE, 0.12).set_ease(Tween.EASE_IN); t.tween_property(b, "modulate:a", 1.0, 0.08)

func _gestione(i: int) -> Array:
	var p: Dictionary = m.partita.proprieta[str(i)]
	var c := _casella(i)
	var g: Dictionary = main.dati.gruppi.get(c.get("gruppo", ""), {})
	@warning_ignore("integer_division")
	var mezza: int = c.prezzo / 2
	var r := []
	var affitto: int = m.partita.affitti[str(i)] if m.partita.affitti.get(str(i)) != null else 0
	var ancora := func(cosa: String): return func(): return puo(cosa, i) and m.partita.proprieta[str(i)].case == p.case
	if puo("costruisci", i): r.append(_tasto("%s -%s" % ["Capannone" if p.case == 4 else "Casetta", Stile.schei(g.costoCasa)], {"tipo": "costruisci", "casella": i, "case": p.case}, "Verde"))
	elif p.case < 5 and m.partita.get("costruite", []).has(i) and m.partita.giocatori[m.partita.turno].id == m.tu:
		r.append(Stile.tasto("Al prossimo turno", func(): pass, "Button", false)); r[-1].tooltip_text = "Si costruisce una volta per paese a ogni turno"
	@warning_ignore("integer_division")
	if puo("vendi", i): r.append(_delicato("Vendi %s +%s" % ["capannone" if p.case == 5 else "casetta", Stile.schei(g.costoCasa / 2)], "Button", "Vendere %s a %s?" % ["il capannone" if p.case == 5 else "una casetta", c.nome], "Ricevi %s, la metà di quanto costa. L'affitto scende da %s a %s." % [Stile.schei(g.costoCasa / 2), Stile.schei(affitto), Stile.schei(c.affitti[p.case - 1] * (2 if p.case == 1 else 1))], "Vendi", {"tipo": "vendi", "casella": i, "case": p.case}, ancora.call("vendi")))
	elif puo("svuota", i) and p.case == 5: r.append(_delicato("Vendi tutto il gruppo", "Button", "Vendere tutti gli edifici?", "La banca non ha casette da darti in cambio del capannone: puoi solo vendere tutti gli edifici del gruppo %s, a metà prezzo." % g.nome.to_lower(), "Vendi tutto", {"tipo": "svuotaGruppo", "casella": i}, ancora.call("svuota")))
	var riscatto: int = mezza + ceili(mezza * main.dati.regole.interesseIpoteca - 0.0001)
	if puo("ipoteca", i): r.append(_delicato("Ipoteca +" + Stile.schei(mezza), "Button", "Ipotecare %s?" % c.nome, "Ricevi %s, ma finché è ipotecata non incassi l'affitto. Per riscattarla ci vorranno %s." % [Stile.schei(mezza), Stile.schei(riscatto)], "Ipoteca", {"tipo": "ipoteca", "casella": i}, ancora.call("ipoteca")))
	if puo("riscatta", i): r.append(_delicato("Riscatta -" + Stile.schei(riscatto), "Verde", "Riscattare %s?" % c.nome, "Paghi %s, ne hai %s, e torni a incassare l'affitto." % [Stile.schei(riscatto), Stile.schei(_g(m.tu).soldi)], "Riscatta", {"tipo": "riscatta", "casella": i}, ancora.call("riscatta")))
	for b in r: b.add_theme_font_size_override("font_size", 16)
	return r

func _contratto(i: int) -> Control:
	var c := _casella(i)
	var p = m.partita.proprieta.get(str(i))
	if p == null: # caselle che non si comprano
		var dentro := Contratto.INTERO - 36.0 # quanto resta tra i margini
		var figli := [Stile.riga([Stile.largo(Stile.entro(Stile.testo(c.nome, 24, Stile.K, Stile.titoli, true), dentro - 60)), _chiudi()])]
		if c.has("motto"): figli.append(Stile.entro(Stile.testo(c.motto, 18, Stile.K, null, true), dentro))
		if c.tipo == "tassa": figli.append(Stile.entro(Stile.testo("Chi si ferma qui paga %s." % Stile.schei(c.importo), 18, Stile.K, null, true), dentro))
		if c.tipo in ["imprevisti", "probabilita"]: figli.append(Stile.entro(Stile.testo("Chi si ferma qui pesca una carta.", 18, Stile.K, null, true), dentro))
		var q := Stile.pannello(Stile.colonna(figli, 8), Stile.CARTA, 18, 18, 18); q.custom_minimum_size.x = Contratto.INTERO; return q
	# in cima di chi è, con il colore della sua pedina
	var sfondo := Stile.CAMPO if p.di == null else _colore(p.di)
	var su := Stile.sopra(sfondo, 0.5)
	di_chi_e = Stile.testo("Libera: costa " + Stile.schei(c.prezzo) if p.di == null else "È tua" if p.di == m.tu else "È di " + _g(p.di).nome, 20, su, Stile.titoli); di_chi_e.clip_text = true; di_chi_e.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var striscia := Stile.riga([Stile.tondo(Icone.di(_p(p.di).pedina, 34), 40, Color.WHITE) if p.di != null else null, Stile.largo(di_chi_e), _chiudi(su)], 9)
	var bottoni := []
	if m.partita.fase == "compra" and m.puoi.tocca and int(_g(m.tu).pos) == i:
		bottoni = _compra()
		if not m.puoi.compra: bottoni.push_front(Stile.entro(Stile.centrato("Ti mancano %s: ipoteca qualcosa o %s." % [Stile.schei(c.prezzo - _g(m.tu).soldi), "vai avanti" if _senza_aste() else "lasciala all'asta"], 17, Stile.K, null, true), Contratto.INTERO - 30))
	elif p.di == m.tu: bottoni = _gestione(i)
	if p.di != null and puo_scambiare() and not edificata(i) and not _g(m.tu).fallito:
		bottoni.append(Stile.tasto("Scambiala" if p.di == m.tu else "Proponi uno scambio", func(): scambio.apri("" if p.di == m.tu else p.di, {"dai" if p.di == m.tu else "prendi": {"caselle": [i], "soldi": 0, "carte": 0}})))
	if torna: bottoni.append(Stile.tasto("Tutte le tue" if torna == m.tu else "Tutte le sue", func(): di_chi = torna; scheda = -1; _lato(), "Piano"))
	tasti = Stile.colonna(bottoni, 7)
	var tutta := Contratto.intero(main.dati, i, p, m.partita.affitti.get(str(i), 0) if m.partita.affitti.get(str(i)) != null else 0, striscia, sfondo, [tasti] if not bottoni.is_empty() else [])
	if bottoni.is_empty(): tutta.add_child(tasti); tasti.visible = false
	foglio = tutta.get_meta("corpo"); return tutta

func _elenco(id: String) -> Control:
	var g := _g(id)
	var s: Dictionary = m.partita
	var sue := _sue(id)
	var figli := [Stile.riga([Stile.largo(Stile.testo("Le tue proprietà" if id == m.tu else g.nome, 24, Stile.K, Stile.titoli)), _chiudi()]), Stile.testo("In tutto vale " + Stile.schei(s.patrimoni[id]), 17, Color(Stile.K, 0.75))]
	if sue.is_empty():
		figli.append(Stile.entro(Stile.testo("Non ha ancora niente." if id != m.tu else "Non hai ancora niente: fermati su un paese libero e compralo.", 18, Stile.K, null, true), 344))
	else:
		var griglia := GridContainer.new(); griglia.columns = 2; griglia.add_theme_constant_override("h_separation", 12); griglia.add_theme_constant_override("v_separation", 14)
		for i in sue:
			var mini := _mini(i, 168); mini.mouse_default_cursor_shape = CURSOR_POINTING_HAND; mini.mouse_filter = MOUSE_FILTER_PASS
			mini.gui_input.connect(func(e): if e is InputEventMouseButton and not e.pressed and e.button_index == MOUSE_BUTTON_LEFT: apri(i, id))
			var tasti: Array = _gestione(i) if id == m.tu else []
			for b in tasti: # sotto le carte piccole ci stanno solo tasti stretti
				for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]: var q: StyleBoxFlat = b.get_theme_stylebox(st, b.theme_type_variation).duplicate() if b.is_inside_tree() else main.ui.theme.get_stylebox(st, b.theme_type_variation if b.theme_type_variation else &"Button").duplicate(); q.content_margin_left = 6; q.content_margin_right = 6; q.content_margin_top = 6; q.content_margin_bottom = 8; b.add_theme_stylebox_override(st, q)
				b.add_theme_font_size_override("font_size", 15)
			griglia.add_child(Stile.colonna([mini] + tasti, 6))
		var bordo := MarginContainer.new(); for l in ["left", "right", "top", "bottom"]: bordo.add_theme_constant_override("margin_" + l, 7)
		bordo.add_child(griglia)
		var scorri := ScrollContainer.new(); scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; scorri.add_child(bordo); figli.append(scorri)
		var righe := ceili(sue.size() / 2.0); scorri.custom_minimum_size = Vector2(352, minf(560, righe * (224 if id == m.tu else 152)))
	if id != m.tu and not g.fallito and puo_scambiare(): figli.append(Stile.tasto("Proponi uno scambio", func(): scambio.apri(id), "Primo"))
	var p := Stile.pannello(Stile.colonna(figli, 8), Stile.CARTA, 18, 20, 18); p.custom_minimum_size.x = 380; return p

# ---------- fine ----------

func _fine() -> void:
	var s: Dictionary = m.partita
	fine.visible = s.fase == "finita" and not classifica_chiusa
	if s.fase == "finita": azioni.visible = classifica_chiusa
	if not fine.visible: return
	Stile.vuota(fine)
	fine.add_theme_stylebox_override("panel", Stile.riquadro(Stile.CARTA, 0, Stile.K, 32, 34, 28))
	var figli := [_centrato("Vince %s!" % _g(s.vincitore).nome, 40, Stile.insegna)]
	for k in s.classifica.size():
		var c: Dictionary = s.classifica[k]
		var r := Stile.riga([Stile.centrato("%d" % (k + 1), 24, Stile.K, Stile.titoli), Stile.tondo(Icone.di(_p(c.id).pedina, 46), 54, _colore(c.id).lerp(Color.WHITE, 0.72)), Stile.largo(Stile.testo(_g(c.id).nome, 22, Stile.K, Stile.titoli)), Stile.testo(Stile.schei(c.patrimonio) if c.patrimonio else "in bancarotta", 22, Stile.K, Stile.titoli)], 14)
		var riga := Stile.pannello(r, Stile.GIALLO if k == 0 else Stile.CAMPO, 11, 16, 0); riga.custom_minimum_size.x = 480; figli.append(riga)
	figli.append(_fila([Stile.tasto("Rivincita", func(): main.rete.manda({"t": "rivincita"}), "Primo") if m.capo == m.tu else null, Stile.tasto("Guarda il tavolo", func(): classifica_chiusa = true; _fine()), Stile.tasto("Esci", main.esci, "Piano")]))
	if m.capo != m.tu: figli.append(_centrato("La rivincita la fa partire chi ospita.", 17))
	fine.add_child(Stile.colonna(figli, 12)); fine.reset_size()
