class_name Contratto
extends RefCounted
## I contratti delle proprietà, come carte: interi (affitti e costi) o piccoli, per gli elenchi e gli scambi.
const INTERO := 312

static func tinta(dati: Dictionary, c: Dictionary) -> Color:
	return Color(dati.gruppi[c.gruppo].colore) if c.tipo == "paese" else Stile.K if c.tipo == "stazione" else Color("#0b8fe0") if c.nome.contains("acqua") else Color("#f2b200")
static func icona(c: Dictionary) -> String: return "stazione" if c.tipo == "stazione" else "acqua" if c.nome.contains("acqua") else "luce"

static func _testa(sfondo: Color, figli: Array, margine: int, raggio: int) -> PanelContainer:
	var s := Stile.riquadro(sfondo, 0, Stile.K, margine, 0, 0); s.corner_radius_top_left = raggio; s.corner_radius_top_right = raggio
	var p := Stile.incornicia(Stile.colonna(figli, 0), s); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; return p
static func _bordata(figli: Array, bordo: int, raggio: int) -> PanelContainer:
	var p := Stile.incornicia(Stile.colonna(figli, 0), Stile.riquadro(Stile.CARTA, bordo, Stile.K, bordo, 0, raggio)); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; return p
static func _margini(c: Control, lati: int, sopra: int) -> MarginContainer:
	var m := MarginContainer.new(); m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for l in ["left", "right"]: m.add_theme_constant_override("margin_" + l, lati)
	for l in ["top", "bottom"]: m.add_theme_constant_override("margin_" + l, sopra)
	m.add_child(c); return m

## Una carta sola: in cima di chi è (`striscia`, su `sfondo`), poi il contratto, sotto i pulsanti.
## `p` è lo stato della proprietà (di, case, ipotecata), `affitto` quello che si paga adesso.
static func intero(dati: Dictionary, i: int, p: Dictionary, affitto: int, striscia: Control, sfondo: Color, sotto: Array) -> Control:
	var c: Dictionary = dati.caselle[i]
	var colore := tinta(dati, c)
	var righe := []
	var riga := func(a: String, b: String, ora: bool):
		var r := Stile.riga([Stile.largo(Stile.testo(a, 18, Stile.K, Stile.titoli if ora else null)), Stile.testo(b, 18, Stile.K, Stile.titoli)])
		var s := Stile.riquadro(Stile.GIALLO if ora else Color(1, 1, 1, 0), 0, Stile.K, 2, 0, 7); s.content_margin_left = 9; s.content_margin_right = 9
		righe.append(Stile.incornicia(r, s))
	var sua: bool = p.di != null and not p.ipotecata
	var testa: Control
	if c.tipo == "paese":
		var su := Stile.sopra(colore)
		testa = _testa(colore, [Stile.centrato("CONTRATTO", 14, su, Stile.titoli), Stile.entro(Stile.centrato(c.nome.to_upper(), 27, su, Stile.titoli, true), INTERO - 60)], 10, 7)
		var doppio: bool = sua and p.case == 0 and affitto == c.affitti[0] * 2
		riga.call("Affitto", Stile.schei(c.affitti[0]), sua and p.case == 0 and not doppio)
		riga.call("Con il gruppo completo", Stile.schei(c.affitti[0] * 2), doppio)
		for k in range(1, 6): riga.call("Con il capannone" if k == 5 else "Con 1 casetta" if k == 1 else "Con %d casette" % k, Stile.schei(c.affitti[k]), sua and p.case == k)
	else:
		testa = _margini(Stile.colonna([Stile.in_mezzo(Stile.icona(icona(c), 78, colore)), Stile.entro(Stile.centrato(c.nome.to_upper(), 25, Stile.K, Stile.titoli, true), INTERO - 60)], 2), 10, 8)
		if c.tipo == "stazione":
			for k in 4: riga.call("Affitto" if k == 0 else "Con %d stazioni" % (k + 1), Stile.schei(dati.regole.affittiStazioni[k]), sua and affitto == dati.regole.affittiStazioni[k])
		else:
			for k in 2: riga.call("Con 1 bolletta" if k == 0 else "Con tutte e due", "%d volte i dadi" % dati.regole.moltiplicatoriSocieta[k], sua and affitto == dati.regole.moltiplicatoriSocieta[k])
	righe.append(_margini(Stile.filo(), 6, 5))
	if c.tipo == "paese": righe.append(Stile.centrato("Ogni casetta costa %s" % Stile.schei(dati.gruppi[c.gruppo].costoCasa), 16))
	righe.append(Stile.centrato("Valore ipotecario %s" % Stile.schei(floori(c.prezzo / 2.0)), 16))
	var dentro := _bordata([testa, Stile.filo(Stile.K, 3), _margini(Stile.colonna(righe, 1), 8, 9)], 3, 10)
	var corpo := Stile.incornicia(dentro, StyleBoxEmpty.new()); corpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if p.ipotecata: _sbarra(corpo, "IPOTECATA", 38)
	var carta := Stile.incornicia(Stile.colonna([_testa(sfondo, [striscia], 9, 18), _margini(Stile.colonna([corpo] + sotto, 9), 11, 11)], 0), Stile.riquadro(Stile.CARTA, 0, Stile.K, 0, 18, 18))
	carta.custom_minimum_size.x = INTERO; carta.set_meta("corpo", corpo)
	return carta

## Sulla carta ipotecata una striscia scura, storta.
static func _sbarra(carta: Control, t: String, grande: int) -> void:
	var strato := Control.new(); strato.mouse_filter = Control.MOUSE_FILTER_IGNORE; carta.add_child(strato)
	carta.get_child(0).modulate = Color(1, 1, 1, 0.45)
	var s := Stile.pannello(Stile.centrato(t, grande, Color.WHITE, Stile.titoli), Stile.K, floori(grande * 0.2), 8, 0); s.mouse_filter = Control.MOUSE_FILTER_IGNORE; s.rotation = -0.2
	strato.add_child(s); s.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE); s.grow_horizontal = Control.GROW_DIRECTION_BOTH; s.grow_vertical = Control.GROW_DIRECTION_BOTH
	s.resized.connect(func(): s.pivot_offset = s.size / 2)

static func piccolo(dati: Dictionary, i: int, p: Dictionary, nota: String, largo := 158) -> Control:
	var c: Dictionary = dati.caselle[i]
	var colore := tinta(dati, c)
	var nome := Stile.centrato(c.nome, 18, Stile.sopra(colore), Stile.stretti, true); nome.custom_minimum_size = Vector2(largo - 30, 42); nome.size.x = largo - 30; nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; nome.max_lines_visible = 2
	nome.add_theme_constant_override("line_spacing", -4)
	var sotto: Control
	if p.case: # le casette verdi e il capannone rosso, come i segnalini
		sotto = Stile.riga([], 4); sotto.alignment = BoxContainer.ALIGNMENT_CENTER; sotto.custom_minimum_size.y = 24
		for k in (1 if p.case == 5 else int(p.case)):
			var q := Panel.new(); q.custom_minimum_size = Vector2(38 if p.case == 5 else 17, 17); q.size_flags_vertical = Control.SIZE_SHRINK_CENTER; q.mouse_filter = Control.MOUSE_FILTER_IGNORE
			q.add_theme_stylebox_override("panel", Stile.riquadro(Stile.ROSSO if p.case == 5 else Stile.VERDE, 0, Stile.K, 0, 0, 4)); sotto.add_child(q)
	elif c.tipo != "paese": sotto = Stile.in_mezzo(Stile.icona(icona(c), 24, colore))
	else: sotto = Stile.centrato("Affitto", 15, Color(Stile.K, 0.7)); sotto.custom_minimum_size.y = 24
	var dentro := _bordata([_testa(colore, [nome], 5, 6), Stile.filo(Stile.K, 2), _margini(Stile.colonna([sotto, Stile.centrato(nota, 18, Stile.K, Stile.titoli)], 0), 4, 5)], 2, 8)
	var carta := Stile.incornicia(dentro, Stile.riquadro(Stile.CARTA, 0, Stile.K, 5, 7, 12)); carta.custom_minimum_size.x = largo
	if p.ipotecata: _sbarra(carta, "IPOTECATA", 19)
	return carta
