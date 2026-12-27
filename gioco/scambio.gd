class_name Scambio
extends ColorRect
## La finestra per comporre uno scambio: a sinistra quello che dai, a destra quello che ricevi.
## Resta aperta mentre gli altri giocano; durante un'asta si nasconde e poi torna com'era.
var p: Partita
var aperto := false
var altro := "" # con chi
var sostituisce := 0 # la proposta a cui si risponde con un rilancio
var in_volo := false # mandata, ma il server non ha ancora risposto: se la respinge la finestra torna com'era
var dai := niente()
var prendi := niente()
var chiave := "" # cambia quando cambia quello che si può scambiare
var campi := []
var riassunto: Label
var gruppi: Label
var manda: Button

static func niente() -> Dictionary: return {"caselle": [], "soldi": 0, "carte": 0}

func _init(partita: Partita) -> void:
	p = partita; color = Color(0.03, 0.08, 0.16, 0.5); set_anchors_preset(PRESET_FULL_RECT); visible = false; z_index = 4

## `partenza` può avere già pronte le chiavi sostituisce, dai, prendi.
func apri(chi := "", partenza := {}) -> void:
	if not p.puo_scambiare(): p.main.avviso("Adesso non si può scambiare: aspetta un attimo."); return
	if not p.mia_proposta().is_empty(): p.main.avviso("Hai già una proposta in giro: ritirala o aspetta la risposta."); return
	var con := _altri()
	if con.is_empty(): return
	altro = chi
	if altro == "": # si parte da chi ha qualcosa da dare
		altro = con[0]
		for id in con: if not _sceglibili(id).is_empty(): altro = id; break
	sostituisce = partenza.get("sostituisce", 0)
	dai = partenza.get("dai", niente()).duplicate(true); prendi = partenza.get("prendi", niente()).duplicate(true)
	aperto = true; in_volo = false; chiave = ""; aggiorna()
func chiudi() -> void: aperto = false; in_volo = false; visible = false
func respinta() -> void: in_volo = false

func _altri() -> Array: return p.m.partita.giocatori.filter(func(g): return g.id != p.m.tu and not g.fallito).map(func(g): return g.id)
## Le proprietà dei gruppi con edifici non si scambiano.
func _sceglibili(id: String) -> Array: return p._sue(id).filter(func(i): return not p.edificata(i))

## Da chiamare a ogni nuovo stato della partita.
func aggiorna() -> void:
	if not aperto: return
	var s: Dictionary = p.m.partita
	if s.fase == "finita" or p._g(p.m.tu).fallito or not _altri().has(altro): chiudi(); return
	if not p.mia_proposta().is_empty(): chiudi(); return # è arrivata
	if in_volo: return
	if sostituisce and not s.scambi.any(func(t): return t.id == sostituisce): # scaduta o ritirata: quello che si è composto resta, e parte come proposta nuova
		sostituisce = 0; chiave = ""; p.main.avviso("La proposta di %s non vale più: la tua parte come proposta nuova." % p._g(altro).nome)
	visible = p.puo_scambiare()
	var k := altro
	for q in [[dai, p.m.tu], [prendi, altro]]:
		var g := p._g(q[1])
		var sue := _sceglibili(q[1])
		q[0].caselle = q[0].caselle.filter(func(i): return sue.has(i)); q[0].soldi = mini(q[0].soldi, g.soldi); q[0].carte = mini(q[0].carte, g.carte.size())
		k += str([sue.map(func(i): return [i, s.proprieta[str(i)].ipotecata, s.affitti.get(str(i))]), g.soldi, g.carte.size()])
	if k != chiave: chiave = k; _disegna()
	else: _riepiloga()

func _disegna() -> void:
	var scriveva := -1 # se si stava scrivendo una cifra, si continua
	for n in campi.size(): if is_instance_valid(campi[n]) and campi[n].has_focus(): scriveva = n
	Stile.vuota(self); campi = []
	var su := Stile.sopra(p._colore(altro), 0.5)
	var titolo := Stile.testo(("Rilancia %s" % p._a_chi(altro)) if sostituisce else "Scambio con " + p._g(altro).nome, 30, Stile.K, Stile.titoli)
	var figli := [Stile.riga([Stile.largo(titolo), p._x(chiudi)])]
	if not sostituisce and _altri().size() > 1: # con chi
		figli.append(Stile.riga(_altri().map(func(id): return _persona(id)), 8))
	figli.append(Stile.riga([_lato("Tu dai", p.m.tu, dai), _lato("Tu ricevi", altro, prendi)], 18))
	riassunto = Stile.entro(Stile.centrato("", 19, Stile.K, Stile.titoli, true), 900); figli.append(riassunto)
	gruppi = Stile.entro(Stile.centrato("", 17, Color(Stile.K, 0.85), null, true), 900); figli.append(gruppi)
	manda = Stile.tasto("Manda il rilancio" if sostituisce else "Manda la proposta", _manda, "Primo")
	figli.append(p._fila([manda, Stile.tasto("Annulla", chiudi)]))
	var foglio := Stile.pannello(Stile.colonna(figli, 12), Stile.CARTA, 24, 24, 24)
	add_child(foglio); foglio.grow_horizontal = GROW_DIRECTION_BOTH; foglio.grow_vertical = GROW_DIRECTION_BOTH
	foglio.set_anchors_and_offsets_preset(PRESET_CENTER, PRESET_MODE_MINSIZE)
	if scriveva >= 0: campi[scriveva].grab_focus(); campi[scriveva].caret_column = campi[scriveva].text.length()
	_riepiloga()
	await get_tree().process_frame
	if is_instance_valid(foglio): foglio.reset_size(); foglio.set_anchors_and_offsets_preset(PRESET_CENTER, PRESET_MODE_MINSIZE)

func _persona(id: String) -> Button:
	var colore := p._colore(id)
	var b := Stile.tasto(p._g(id).nome, func(): if id != altro: altro = id; prendi = niente(); chiave = ""; aggiorna(), "Piano")
	for st in ["normal", "hover", "pressed", "hover_pressed"]: b.add_theme_stylebox_override(st, Stile._liscio(colore if id == altro else Stile.CAMPO if st == "normal" else colore.lerp(Color.WHITE, 0.7), 8))
	for q in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: b.add_theme_color_override(q, Stile.sopra(colore, 0.5) if id == altro else Stile.K)
	b.add_theme_font_override("font", Stile.titoli); return b

func _lato(titolo: String, id: String, l: Dictionary) -> Control:
	var g := p._g(id)
	var colore := p._colore(id)
	var testa := Stile.pannello(Stile.riga([Stile.tondo(Icone.di(p._p(id).pedina, 32), 38, Color.WHITE), Stile.testo(titolo, 21, Stile.sopra(colore, 0.5), Stile.titoli)]), colore, 7, 14, 0)
	var sue := _sceglibili(id)
	var griglia := GridContainer.new(); griglia.columns = 3; griglia.add_theme_constant_override("h_separation", 4); griglia.add_theme_constant_override("v_separation", 4)
	for i in sue: griglia.add_child(_carta(i, l))
	var dentro: Control = griglia
	if sue.is_empty(): dentro = Stile.entro(Stile.testo("Nessuna proprietà da scambiare." if p._sue(id).is_empty() else "Ha solo gruppi con edifici: prima vanno venduti." if id != p.m.tu else "Hai solo gruppi con edifici: prima vanno venduti.", 17, Color(Stile.K, 0.75), null, true), 420)
	var scorri := ScrollContainer.new(); scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; scorri.add_child(dentro); scorri.custom_minimum_size = Vector2(462, 296)
	# gli schei: si scrivono o si aggiungono con i pulsanti
	var campo := LineEdit.new(); campo.text = str(l.soldi); campo.max_length = 6; campo.alignment = HORIZONTAL_ALIGNMENT_CENTER; campo.custom_minimum_size.x = 92; campo.select_all_on_focus = true; campi.append(campo)
	campo.text_changed.connect(func(t): l.soldi = clampi(int(t), 0, int(g.soldi)); _riepiloga())
	campo.focus_exited.connect(func(): campo.text = str(l.soldi))
	var piu := func(d: int): var b := Stile.tasto(("+%d" if d > 0 else "%d") % d, func(): l.soldi = clampi(l.soldi + d, 0, int(g.soldi)); campo.text = str(l.soldi); _riepiloga()); _stretto(b); return b
	var soldi := Stile.riga([piu.call(-50), campo, Stile.testo("S su %s" % Stile.schei(g.soldi).trim_suffix(" S"), 16), piu.call(10), piu.call(50), piu.call(100)], 6)
	var nebbia: Button = null
	if not g.carte.is_empty():
		nebbia = Stile.tasto("", func(): pass)
		nebbia.pressed.connect(func(): l.carte = (l.carte + 1) % (g.carte.size() + 1); _scrivi_nebbia(nebbia, l); _riepiloga()); _scrivi_nebbia(nebbia, l)
	return Stile.colonna([testa, scorri, soldi, nebbia], 9)
func _scrivi_nebbia(b: Button, l: Dictionary) -> void:
	b.text = "Aggiungi la carta nebbia" if l.carte == 0 else "Carta nebbia: sì" if l.carte == 1 else "Carte nebbia: %d" % l.carte
	b.theme_type_variation = "Verde" if l.carte else "Button"; _stretto(b)
func _stretto(b: Button) -> void:
	b.add_theme_font_size_override("font_size", 16)
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		var q: StyleBoxFlat = p.main.ui.theme.get_stylebox(st, b.theme_type_variation if b.theme_type_variation else &"Button").duplicate(); q.content_margin_left = 11; q.content_margin_right = 11; q.content_margin_top = 7; q.content_margin_bottom = 9; b.add_theme_stylebox_override(st, q)
## Una proprietà che si mette e si toglie dal piatto con un clic: sul piatto ha la cornice verde.
func _carta(i: int, l: Dictionary) -> Control:
	var mini := p._mini(i, 134)
	var c := PanelContainer.new(); c.add_child(mini); c.mouse_default_cursor_shape = CURSOR_POINTING_HAND; c.set_meta("casella", i)
	var vesti := func(): var dentro: bool = l.caselle.has(i); c.add_theme_stylebox_override("panel", Stile.riquadro(Stile.VERDE if dentro else Color(1, 1, 1, 0), 0, Stile.K, 7, 0, 17)); mini.modulate = Color.WHITE if dentro else Color(1, 1, 1, 0.82)
	vesti.call(); p.ventaglio._sorda(mini); c.mouse_filter = MOUSE_FILTER_PASS
	c.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
			if l.caselle.has(i): l.caselle.erase(i)
			else: l.caselle.append(i)
			vesti.call(); _riepiloga())
	return c

func _vuoto(l: Dictionary) -> bool: return l.caselle.is_empty() and not l.soldi and not l.carte
func _riepiloga() -> void:
	if not is_instance_valid(riassunto): return
	var s: Dictionary = p.m.partita
	var perche := ""
	if _vuoto(dai) or _vuoto(prendi): perche = "Ognuno deve mettere qualcosa sul piatto: scegli cosa dai e cosa ricevi."
	elif s.fase == "debito": # chi ha un debito può scambiare solo se ci guadagna schei
		var netto: int = prendi.soldi - dai.soldi
		if s.debiti[0].da == p.m.tu and netto <= 0: perche = "Hai un debito: nello scambio devi ricevere schei."
		elif s.debiti[0].da == altro and netto >= 0: perche = "%s ha un debito: nello scambio deve ricevere schei." % p._g(altro).nome
	riassunto.text = perche if perche else "Dai %s. Ricevi %s." % [p._elenca(dai), p._elenca(prendi)]
	riassunto.add_theme_color_override("font_color", Color(Stile.K, 0.7) if perche else Stile.K)
	gruppi.text = p.gruppi_completati(altro, prendi.caselle, dai.caselle); gruppi.visible = gruppi.text != ""
	manda.disabled = perche != "" or p.inviato >= 0
func _manda() -> void:
	var a := {"tipo": "controproponi", "scambio": sostituisce, "a": altro} if sostituisce else {"tipo": "proponi", "a": altro}
	a.offre = dai.duplicate(true); a.chiede = prendi.duplicate(true)
	in_volo = true; visible = false; p.agisci(a)
