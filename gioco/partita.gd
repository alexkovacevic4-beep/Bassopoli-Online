class_name Partita
extends Control
## L'interfaccia durante la partita. Mostra solo i pulsanti che il server accetterebbe (m.puoi): qui non ci sono regole.
var main: Node
var m := {} # ultimo messaggio "stanza"
var inviato := -1 # passo per cui si è già mandata un'azione: evita i doppi clic
var scheda := -1 # casella aperta nel contratto
var di_chi := "" # giocatore di cui si guardano le proprietà
var sicuro := false # conferma della bancarotta
var toccava := ""
var da_solo := false # il contratto è stato aperto dal gioco, non dal giocatore

var persone := VBoxContainer.new()
var azioni := PanelContainer.new()
var lato := PanelContainer.new()
var registro := PanelContainer.new()
var carta := PanelContainer.new()
var fine := PanelContainer.new()
var testata := HBoxContainer.new()
var reazioni := HBoxContainer.new()
var cartelle := {} # id giocatore -> pannello
var barra: ProgressBar
var scadenza := 0.0
var classifica_chiusa := false

func _init(principale: Node) -> void:
	main = principale
	visible = false; mouse_filter = MOUSE_FILTER_IGNORE; set_anchors_preset(PRESET_FULL_RECT)
	for c in [persone, azioni, lato, registro, carta, fine, testata, reazioni]: add_child(c)
	persone.set_anchors_and_offsets_preset(PRESET_TOP_LEFT, PRESET_MODE_MINSIZE, 16); persone.custom_minimum_size.x = 270; persone.mouse_filter = MOUSE_FILTER_IGNORE
	testata.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_MINSIZE, 16); testata.grow_horizontal = GROW_DIRECTION_BEGIN
	azioni.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM, PRESET_MODE_MINSIZE, 18); azioni.grow_horizontal = GROW_DIRECTION_BOTH; azioni.grow_vertical = GROW_DIRECTION_BEGIN
	registro.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT, PRESET_MODE_MINSIZE, 16); registro.grow_vertical = GROW_DIRECTION_BEGIN; registro.mouse_filter = MOUSE_FILTER_IGNORE
	registro.add_theme_stylebox_override("panel", Stile.riquadro(Color(Stile.CARTA, 0.86), 1, Stile.K, 10, 0))
	lato.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_MINSIZE, 16); lato.offset_top = 76; lato.grow_horizontal = GROW_DIRECTION_BEGIN; lato.visible = false
	reazioni.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT, PRESET_MODE_MINSIZE, 16); reazioni.grow_horizontal = GROW_DIRECTION_BEGIN; reazioni.grow_vertical = GROW_DIRECTION_BEGIN
	for p in [carta, fine]: p.set_anchors_and_offsets_preset(PRESET_CENTER, PRESET_MODE_MINSIZE); p.grow_horizontal = GROW_DIRECTION_BOTH; p.grow_vertical = GROW_DIRECTION_BOTH; p.visible = false
	main.tavolo.casella_toccata.connect(func(i): apri(-1 if scheda == i else i))

func nascondi() -> void:
	visible = false; m = {}; scheda = -1; di_chi = ""; inviato = -1; toccava = ""; classifica_chiusa = false
	for p in [lato, carta, fine]: p.visible = false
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
	if not main.rete.manda({"t": "azione", "azione": a}): main.avviso("Sei scollegato: aspetta un attimo."); return
	inviato = m.partita.passo
	rifai()
	await get_tree().create_timer(3.0).timeout # se la risposta si è persa, i pulsanti tornano
	if inviato == a.passo and not m.is_empty() and m.partita.passo == a.passo: inviato = -1; rifai()
func _tasto(t: String, azione: Dictionary, tipo := "Button", acceso := true) -> Button: return Stile.tasto(t, func(): agisci(azione), tipo, acceso and inviato < 0)

# ---------- disegno ----------

## Appena parte l'animazione i vecchi pulsanti non valgono più.
func prima_degli_eventi(nuovo: Dictionary) -> void:
	for e in nuovo.partita.eventi:
		if e.tipo in ["dadi", "muovi", "nebbia", "acquisto"]: azioni.visible = false; carta.visible = false; return

func mostra(nuovo: Dictionary) -> void:
	var prima := m
	m = nuovo; visible = true
	if prima.is_empty() or prima.partita.versioneStato != m.partita.versioneStato: inviato = -1
	if m.partita.fase != "debito": sicuro = false
	scadenza = Time.get_ticks_msec() + m.astaMs if m.astaMs != null else 0.0
	if m.partita.fase != "finita": classifica_chiusa = false
	# quando puoi comprare, o c'è un'asta, il contratto si apre da solo, e poi si richiude
	if m.partita.fase == "compra" and m.puoi.tocca: scheda = _g(m.tu).pos; di_chi = ""; da_solo = true
	elif m.partita.asta != null: scheda = m.partita.asta.casella; di_chi = ""; da_solo = true
	elif da_solo: scheda = -1; da_solo = false
	rifai()
	if m.anima: _voli(m.partita.eventi)
	_avvisa()

func rifai() -> void:
	if m.is_empty(): return
	_testata(); _persone(); _azioni(); _registro(); _carta(); _lato(); _reazioni(); _fine()

func _testata() -> void:
	Stile.vuota(testata)
	var s: Dictionary = m.partita
	var giro := "Giro %d%s" % [s.giro, " di %d" % s.opzioni.giri if s.opzioni.giri else ""]
	testata.add_child(Stile.pannello(Stile.riga([Stile.testo(giro, 20), Stile.testo(m.codice, 20, Stile.ROSSO, Stile.numeri),
		Stile.tasto("Invito", func(): DisplayServer.clipboard_set(main.invito()); main.avviso("Invito copiato: chi ha perso la linea rientra da solo dal suo gioco."), "Piano"),
		Stile.tasto("Vista", func(): main.tavolo.vista_libera(); main.tavolo.panoramica(), "Piano"), main._tasto_qualita(),
		Stile.tasto("Esci", main.esci, "Piano")], 8), Stile.CARTA, 2, 6))

func _persone() -> void:
	Stile.vuota(persone); cartelle = {}
	var s: Dictionary = m.partita
	for k in s.giocatori.size():
		var g: Dictionary = s.giocatori[k]
		var p := _p(g.id)
		var tocca: bool = k == s.turno and s.fase != "finita"
		var stato := "in bancarotta" if g.fallito else ", ".join([("gioca il bot al suo posto" if p.automatico else "scollegato" if not p.collegato else "bot" if p.bot else ""), "in nebbia" if g.nebbia else "", "carta nebbia" if not g.carte.is_empty() else ""].filter(func(x): return x != ""))
		var nome := Stile.testo(_nome(g.id), 22); nome.clip_text = true
		var dentro := [Stile.riga([Icone.di(p.pedina, 50), Stile.largo(Stile.colonna([nome, Stile.testo(stato, 15, Color(Stile.K, 0.75)) if stato else null], 0)), Stile.testo("fuori" if g.fallito else Stile.schei(g.soldi), 22, Stile.K, Stile.numeri)], 8)]
		var sue := _sue(g.id)
		if not sue.is_empty():
			var punti := HFlowContainer.new(); punti.add_theme_constant_override("h_separation", 3); punti.add_theme_constant_override("v_separation", 3)
			for i in sue:
				var q := Panel.new(); q.custom_minimum_size = Vector2(17, 17); q.mouse_filter = MOUSE_FILTER_IGNORE
				q.add_theme_stylebox_override("panel", Stile.riquadro(_tinta(i) if not s.proprieta[str(i)].ipotecata else Color(0.75, 0.78, 0.78), 1, Stile.K, 0, 0)); punti.add_child(q)
			dentro.append(punti)
		var c := Stile.pannello(Stile.colonna(dentro, 5), Stile.GIALLO if tocca else Stile.CARTA, 3 if tocca else 1, 8)
		(c.get_theme_stylebox("panel") as StyleBoxFlat).border_width_left = 9; (c.get_theme_stylebox("panel") as StyleBoxFlat).border_color = _colore(g.id)
		c.custom_minimum_size.x = 270; c.modulate.a = 0.55 if g.fallito else 1.0
		c.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		c.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: di_chi = "" if di_chi == g.id else g.id; scheda = -1; _lato())
		persone.add_child(c); cartelle[g.id] = c
func _tinta(i: int) -> Color:
	var c := _casella(i)
	return Color(main.dati.gruppi[c.gruppo].colore) if c.tipo == "paese" else Stile.K if c.tipo == "stazione" else Color("#7fb2c4")

func _registro() -> void:
	Stile.vuota(registro)
	var c := VBoxContainer.new(); c.add_theme_constant_override("separation", 3); c.custom_minimum_size.x = 330
	for r in m.partita.registro.slice(-4):
		var l := Stile.testo(r.testo, 16, Stile.K, null, true); l.custom_minimum_size.x = 330; c.add_child(l)
	registro.add_child(c)

func _reazioni() -> void:
	if reazioni.get_child_count(): return
	for n in main.dati.reazioni.size():
		var b := Stile.tasto(main.dati.reazioni[n], func(): main.rete.manda({"t": "reazione", "n": n}), "Piano")
		b.add_theme_stylebox_override("normal", Stile.riquadro(Color(Stile.CARTA, 0.9), 1, Stile.K, 8, 0)); b.add_theme_stylebox_override("hover", Stile.riquadro(Stile.GIALLO, 1, Stile.K, 8, 0)); reazioni.add_child(b)
func reazione(id: String, t: String) -> void:
	if not cartelle.has(id): return
	_vola(cartelle[id], t, Stile.K, Stile.CARTA, 2.4)

func _voli(eventi: Array) -> void:
	var somme := {}
	for e in eventi: if e.tipo == "soldi": somme[e.chi] = somme.get(e.chi, 0) + e.quanto
	for id in somme: if somme[id] != 0 and cartelle.has(id): _vola(cartelle[id], ("+" if somme[id] > 0 else "") + Stile.schei(somme[id]), Color.WHITE, Stile.VERDE if somme[id] > 0 else Stile.ROSSO, 1.8)
func _vola(da: Control, t: String, colore: Color, sfondo: Color, dura: float) -> void:
	await get_tree().process_frame # le cartelle appena create non hanno ancora una posizione
	if not is_instance_valid(da): return
	var p := Stile.pannello(Stile.testo(t, 21, colore), sfondo, 1, 7); p.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(p); p.global_position = da.global_position + Vector2(da.size.x + 10, 8)
	var w := create_tween(); w.tween_property(p, "position:x", p.position.x + 26, dura).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT); w.tween_property(p, "modulate:a", 0.0, 0.3); w.tween_callback(p.queue_free)

func _avvisa() -> void:
	var s: Dictionary = m.partita
	var adesso := ""
	if m.puoi is Dictionary and m.puoi.tocca: adesso = "asta%d" % s.asta.id if s.asta != null else "debito" if s.fase == "debito" else "turno%d" % s.contaTurni
	if adesso and adesso != toccava and not get_window().has_focus(): get_window().request_attention()
	toccava = adesso

# ---------- le azioni del momento ----------

func _blocco(titolo: String, sotto: String, tasti: Array, mio := false) -> void:
	var figli := [Stile.testo(titolo, 30, Stile.K, Stile.titoli)]
	if sotto: figli.append(Stile.testo(sotto, 19))
	for f in figli: f.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not tasti.is_empty(): var r := Stile.riga(tasti, 12); r.alignment = BoxContainer.ALIGNMENT_CENTER; figli.append(r)
	_metti_azioni(figli, mio)
func _metti_azioni(figli: Array, mio: bool) -> void:
	azioni.add_theme_stylebox_override("panel", Stile.riquadro(Stile.GIALLO if mio else Stile.CARTA, 3 if mio else 1, Stile.K, 14))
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
	if s.asta != null: _asta(s.asta, q, io); return
	for t in s.scambi:
		if t.a == m.tu:
			_metti_azioni([_centrato("%s ti propone uno scambio" % _g(t.da).nome, 28, Stile.titoli), _centrato("Ti dà: " + _descrivi(t.offre), 20), _centrato("Vuole: " + _descrivi(t.chiede), 20),
				_fila([_tasto("Accetta", {"tipo": "accetta", "scambio": t.id}, "Verde"), _tasto("Rifiuta", {"tipo": "rifiutaScambio", "scambio": t.id})])], true)
			return
	if s.fase == "debito":
		var d: Dictionary = s.debiti[0]
		var a: String = _a_chi(d.a) if d.a != null else "alla banca"
		if not mio: _blocco("%s deve %s" % [_g(d.da).nome, Stile.schei(d.quanto)], "Cerca schei per pagare", []); return
		if q.salvabile: _blocco("Devi %s %s" % [Stile.schei(d.quanto), a], "Ne hai %d: vendi o ipoteca per %s" % [io.soldi, Stile.schei(d.quanto - io.soldi)], [_tasto("Racimola per me", {"tipo": "racimola"}, "Primo"), Stile.tasto("Scelgo io", func(): di_chi = m.tu; scheda = -1; _lato())], true)
		else: _blocco("Devi %s %s" % [Stile.schei(d.quanto), a], "Neanche vendendo tutto ce la fai.", [Stile.tasto("Sicuro? Premi ancora" if sicuro else "Dichiara bancarotta", func():
			if sicuro: agisci({"tipo": "bancarotta"})
			else: sicuro = true; _azioni(), "Primo", inviato < 0)], true)
		return
	if not mio:
		var cosa: String = {"tira": "È in nebbia e cerca la strada" if cor.nebbia else "Sta per tirare i dadi", "compra": "Pensa se comprare " + _casella(cor.pos).nome, "carta": "Legge la carta", "fine": "Sistema i suoi affari"}.get(s.fase, "")
		if _p(cor.id).automatico: cosa = "Gioca il bot finché non rientra"
		_blocco(("Sei fuori. " if io.fallito else "") + "Tocca " + _a_chi(cor.id), cosa, []); return
	var cantieri = Stile.tasto("Costruisci", func(): di_chi = m.tu; scheda = -1; _lato(), "Verde") if not q.costruisci.is_empty() else null
	match s.fase:
		"tira":
			if io.nebbia: _blocco("Sei in nebbia", "Tentativo %d di %d" % [io.tentativi + 1, regole.tentativiNebbia], [_tasto("Tira: serve un doppio", {"tipo": "tira"}, "Primo"), _tasto("Usa la carta", {"tipo": "usaCarta"}) if q.usaCarta else null, _tasto("Paga " + Stile.schei(regole.uscitaNebbia), {"tipo": "pagaNebbia"}) if q.pagaNebbia else null], true)
			else: _blocco("Doppio: tocca ancora a te" if s.doppi else "Tocca a te", "Al terzo doppio vai in nebbia" if s.doppi == 2 else "", [_tasto("Tira i dadi", {"tipo": "tira"}, "Primo"), cantieri], true)
		"compra":
			var qui := _casella(io.pos)
			_blocco("%s è libera" % qui.nome, "Hai " + Stile.schei(io.soldi) if q.compra else "Ti mancano %s: ipoteca qualcosa o lasciala all'asta" % Stile.schei(qui.prezzo - io.soldi), [_tasto("Compra per " + Stile.schei(qui.prezzo), {"tipo": "compra"}, "Primo", q.compra), _tasto("Lascia all'asta", {"tipo": "rifiuta"})], true)
		"carta": azioni.visible = false # il pulsante sta sulla carta
		_: _blocco("Hai finito?", "", [_tasto("Passa il turno", {"tipo": "passaTurno"}, "Primo"), cantieri], true)
func _centrato(t: String, grande: int, carattere: Font = null) -> Label: var l := Stile.testo(t, grande, Stile.K, carattere); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; return l
func _fila(tasti: Array) -> HBoxContainer: var r := Stile.riga(tasti, 12); r.alignment = BoxContainer.ALIGNMENT_CENTER; return r
func _descrivi(l: Dictionary) -> String:
	var r: Array = l.caselle.map(func(i): return _casella(i).nome)
	if l.soldi: r.append(Stile.schei(l.soldi))
	if l.carte: r.append("una carta nebbia" if l.carte == 1 else "%d carte nebbia" % l.carte)
	return " + ".join(r)

func _asta(a: Dictionary, q: Dictionary, io: Dictionary) -> void:
	var c := _casella(a.casella)
	barra = ProgressBar.new(); barra.show_percentage = false; barra.custom_minimum_size = Vector2(420, 12); barra.max_value = m.astaDurata if m.astaDurata else 1
	barra.add_theme_stylebox_override("background", Stile.riquadro(Color.WHITE, 1, Stile.K, 0, 0)); barra.add_theme_stylebox_override("fill", Stile.riquadro(Stile.ROSSO, 1, Stile.K, 0, 0))
	var figli := [_centrato("Asta: " + c.nome, 30, Stile.titoli), _centrato("%s: %s" % [_nome(a.leader), Stile.schei(a.offerta)] if a.leader != null else "Nessuna offerta (vale %s)" % Stile.schei(c.prezzo), 22), barra]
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
	carta.add_theme_stylebox_override("panel", Stile.riquadro(Stile.GIALLO if c.mazzo == "imprevisti" else Color("#bfe0ea"), 3, Stile.K, 26, 26))
	var figli := [_centrato("Imprevisti" if c.mazzo == "imprevisti" else "Probabilità", 38, Stile.titoli), Stile.filo()]
	for t in [[d.testo, 26], [d.effetto, 20]]: var l := Stile.testo(t[0], t[1], Stile.K, null, true); l.custom_minimum_size.x = 430; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; figli.append(l)
	if c.chi == m.tu: figli.append(_fila([_tasto("Va ben", {"tipo": "leggiCarta"}, "Primo")]))
	else: figli.append(_centrato("Legge " + _g(c.chi).nome, 18))
	carta.add_child(Stile.colonna(figli, 16)); carta.visible = true; carta.reset_size()
	if nuova:
		await get_tree().process_frame
		carta.pivot_offset = carta.size / 2; carta.scale = Vector2(0.05, 1)
		create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(carta, "scale", Vector2.ONE, 0.35)

# ---------- contratto e proprietà ----------

func apri(i: int) -> void:
	if m.is_empty(): return
	scheda = i; di_chi = ""; da_solo = false; _lato()
func _lato() -> void:
	Stile.vuota(lato)
	main.tavolo.scarto = 0.0 if scheda < 0 and di_chi == "" else 1.0
	if scheda < 0 and di_chi == "": lato.visible = false; return
	var c := _contratto(scheda) if scheda >= 0 else _elenco(di_chi)
	c.custom_minimum_size.x = 350
	lato.add_child(c); lato.visible = true; lato.reset_size()
	await get_tree().process_frame # i testi che vanno a capo sanno quanto sono alti solo dopo un giro
	lato.reset_size()
func _chiudi() -> Button: return Stile.tasto("×", func(): scheda = -1; di_chi = ""; _lato(), "Piano")

func _gestione(i: int) -> Array:
	var p: Dictionary = m.partita.proprieta[str(i)]
	var c := _casella(i)
	var g: Dictionary = main.dati.gruppi.get(c.get("gruppo", ""), {})
	@warning_ignore("integer_division")
	var mezza: int = c.prezzo / 2
	var r := []
	if puo("costruisci", i): r.append(_tasto("%s -%s" % ["Capannone" if p.case == 4 else "Casetta", Stile.schei(g.costoCasa)], {"tipo": "costruisci", "casella": i, "case": p.case}, "Verde"))
	@warning_ignore("integer_division")
	if puo("vendi", i): r.append(_tasto("Vendi %s +%s" % ["capannone" if p.case == 5 else "casetta", Stile.schei(g.costoCasa / 2)], {"tipo": "vendi", "casella": i, "case": p.case}))
	elif puo("svuota", i) and p.case == 5: r.append(_tasto("Vendi tutto il gruppo", {"tipo": "svuotaGruppo", "casella": i}))
	if puo("ipoteca", i): r.append(_tasto("Ipoteca +" + Stile.schei(mezza), {"tipo": "ipoteca", "casella": i}))
	if puo("riscatta", i): r.append(_tasto("Riscatta -" + Stile.schei(mezza + ceili(mezza * main.dati.regole.interesseIpoteca - 0.0001)), {"tipo": "riscatta", "casella": i}, "Verde"))
	for b in r: b.add_theme_font_size_override("font_size", 17)
	return r

func _contratto(i: int) -> Control:
	var c := _casella(i)
	var figli := [Stile.riga([Stile.largo(Stile.testo(c.nome, 28, Stile.K, Stile.titoli, true)), _chiudi()])]
	if c.has("motto"): figli.append(Stile.testo(c.motto, 18, Stile.K, null, true))
	if c.tipo == "tassa": figli.append(Stile.testo("Chi si ferma qui paga %s." % Stile.schei(c.importo), 20))
	var p = m.partita.proprieta.get(str(i))
	if p != null:
		var fascia := ColorRect.new(); fascia.color = _tinta(i); fascia.custom_minimum_size.y = 16; figli.push_front(fascia)
		var riga := func(a: String, b: String, ora: bool):
			var r := Stile.riga([Stile.largo(Stile.testo(a, 18)), Stile.testo(b, 18, Stile.K, Stile.numeri)])
			figli.append(Stile.pannello(r, Stile.GIALLO, 1, 3) if ora else r)
		var sua: bool = p.di != null and not p.ipotecata
		if c.tipo == "paese":
			var intero: bool = sua and p.case == 0 and m.partita.affitti.get(str(i), 0) == c.affitti[0] * 2
			riga.call("Affitto", Stile.schei(c.affitti[0]), sua and p.case == 0 and not intero)
			riga.call("con il gruppo completo", Stile.schei(c.affitti[0] * 2), intero)
			for k in range(1, 6): riga.call("con il capannone" if k == 5 else "con 1 casetta" if k == 1 else "con %d casette" % k, Stile.schei(c.affitti[k]), sua and p.case == k)
			figli.append(Stile.testo("Ogni casetta costa %s." % Stile.schei(main.dati.gruppi[c.gruppo].costoCasa), 17))
		elif c.tipo == "stazione":
			for k in 4: riga.call("con 1 stazione" if k == 0 else "con %d stazioni" % (k + 1), Stile.schei(main.dati.regole.affittiStazioni[k]), sua and m.partita.affitti.get(str(i)) == main.dati.regole.affittiStazioni[k])
		else:
			for k in 2: riga.call("con 1 bolletta" if k == 0 else "con tutte e due", "%d volte i dadi" % main.dati.regole.moltiplicatoriSocieta[k], sua and m.partita.affitti.get(str(i)) == main.dati.regole.moltiplicatoriSocieta[k])
		figli.append(Stile.filo())
		figli.append(Stile.testo("Della banca: vale %s" % Stile.schei(c.prezzo) if p.di == null else ("È tua" if p.di == m.tu else "È di " + _g(p.di).nome) + (", ipotecata" if p.ipotecata else ""), 20))
		if p.di == m.tu: figli.append_array(_gestione(i))
	return Stile.colonna(figli, 7)

func _elenco(id: String) -> Control:
	var g := _g(id)
	var s: Dictionary = m.partita
	var sue := _sue(id)
	var figli := [Stile.riga([Stile.largo(Stile.testo("Le tue proprietà" if id == m.tu else g.nome, 28, Stile.K, Stile.titoli)), _chiudi()]), Stile.testo("In tutto vale " + Stile.schei(s.patrimoni[id]), 18)]
	var lista := VBoxContainer.new(); lista.add_theme_constant_override("separation", 6)
	for i in sue:
		var c := _casella(i)
		var p: Dictionary = s.proprieta[str(i)]
		var nota: String = "ipotecata" if p.ipotecata else "%d volte i dadi" % s.affitti[str(i)] if c.tipo == "societa" else "affitto " + Stile.schei(s.affitti[str(i)])
		if p.case: nota = ("capannone" if p.case == 5 else "1 casetta" if p.case == 1 else "%d casette" % p.case) + ", " + nota
		var fascia := ColorRect.new(); fascia.color = _tinta(i); fascia.custom_minimum_size = Vector2(12, 40)
		var nome := Stile.tasto(c.nome, func(): apri(i), "Piano"); nome.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var righe := [nome, Stile.testo("  " + nota, 16, Color(Stile.K, 0.8))]
		if id == m.tu:
			var b := _gestione(i)
			if not b.is_empty():
				var f := HFlowContainer.new()
				for x in b: f.add_child(x)
				righe.append(f)
		lista.add_child(Stile.riga([fascia, Stile.largo(Stile.colonna(righe, 1))]))
	if sue.is_empty(): figli.append(Stile.testo("Non ha ancora niente." if id != m.tu else "Non hai ancora niente: fermati su un paese libero e compralo.", 18, Stile.K, null, true))
	else:
		var scorri := ScrollContainer.new(); scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; scorri.custom_minimum_size.y = minf(520, sue.size() * 100); scorri.add_child(Stile.largo(lista)); figli.append(scorri)
	return Stile.colonna(figli, 8)

# ---------- fine ----------

func _fine() -> void:
	var s: Dictionary = m.partita
	fine.visible = s.fase == "finita" and not classifica_chiusa
	if not fine.visible: return
	Stile.vuota(fine)
	fine.add_theme_stylebox_override("panel", Stile.riquadro(Stile.CARTA, 3, Stile.K, 30, 30))
	var figli := [_centrato("Vince %s!" % _g(s.vincitore).nome, 46, Stile.titoli), Stile.filo()]
	for k in s.classifica.size():
		var c: Dictionary = s.classifica[k]
		var r := Stile.riga([Stile.testo("%d" % (k + 1), 26, Stile.K, Stile.numeri), Icone.di(_p(c.id).pedina, 54), Stile.largo(Stile.testo(_g(c.id).nome, 24)), Stile.testo(Stile.schei(c.patrimonio) if c.patrimonio else "in bancarotta", 22, Stile.K, Stile.numeri)], 14)
		r.custom_minimum_size.x = 460; figli.append(r)
	figli.append(_fila([Stile.tasto("Rivincita", func(): main.rete.manda({"t": "rivincita"}), "Primo") if m.capo == m.tu else null, Stile.tasto("Guarda il tavolo", func(): classifica_chiusa = true; _fine()), Stile.tasto("Esci", main.esci, "Piano")]))
	if m.capo != m.tu: figli.append(_centrato("La rivincita la fa partire chi ospita.", 17))
	fine.add_child(Stile.colonna(figli, 12)); fine.reset_size()
