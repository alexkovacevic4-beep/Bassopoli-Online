class_name Mikado
extends Control
## Prima di cominciare ognuno pesca un mikado al cioccolato dal tovagliolo, che nasconde quanto è già stato mangiato:
## il più lungo gioca per primo, poi gli altri in ordine.
## Le lunghezze il server le dice solo quando hanno pescato tutti.
const SCENA := Vector2(780, 350)
const CIMA := 84.0 # dove cominciano i bastoncini
const ORLO := 188.0 # da qui in giù c'è il tovagliolo
const CORTO := 128.0
const LUNGO := 250.0
const NUDO := 60.0 # il pezzo senza cioccolato

var p: Partita
var foglio: PanelContainer
var titolo := Stile.centrato("", 34)
var sotto := Stile.centrato("", 19)
var stato := Stile.centrato("", 20)
var scena := Control.new()
var barra := ProgressBar.new()
var quanti := 0
var scelte := {} # bastoncino -> chi l'ha preso
var lunghi: Array = [] # si sa solo alla fine
var ordine: Array = []
var alza: Array = [] # di quanto è sollevato ogni bastoncino
var puntato := -1
var apre := 0.0: # 0 il tovagliolo copre, 1 è caduto
	set(v): apre = v; scena.queue_redraw()
var contati := 0 # quanti posti in classifica sono già stati mostrati
var scopre := false
var scadenza := 0.0

func _init(partita: Partita) -> void:
	p = partita; visible = false; set_anchors_preset(PRESET_FULL_RECT)
	var ombra := ColorRect.new(); ombra.color = Color(0.03, 0.08, 0.16, 0.45); ombra.set_anchors_preset(PRESET_FULL_RECT); add_child(ombra)
	scena.custom_minimum_size = SCENA; scena.clip_contents = true
	scena.draw.connect(_disegna); scena.gui_input.connect(_tocca); scena.mouse_exited.connect(func(): puntato = -1)
	barra.show_percentage = false; barra.custom_minimum_size = Vector2(440, 10); barra.size_flags_horizontal = SIZE_SHRINK_CENTER
	barra.add_theme_stylebox_override("background", Stile.riquadro(Stile.CAMPO, 0, Stile.K, 0, 0, 5)); barra.add_theme_stylebox_override("fill", Stile.riquadro(Stile.ROSSO, 0, Stile.K, 0, 0, 5))
	foglio = Stile.pannello(Stile.colonna([titolo, sotto, scena, stato, barra], 8), Stile.CARTA, 28, 28, 24); add_child(foglio)
	foglio.set_anchors_and_offsets_preset(PRESET_CENTER, PRESET_MODE_MINSIZE); foglio.grow_horizontal = GROW_DIRECTION_BOTH; foglio.grow_vertical = GROW_DIRECTION_BOTH

func chiudi() -> void: visible = false; scopre = false; modulate.a = 1.0

func aggiorna() -> void:
	var s: Dictionary = p.m.partita
	if s.fase != "mikado":
		if not scopre: visible = false
		return
	if not visible: # si comincia: tutto coperto
		visible = true; apre = 0.0; contati = 0; lunghi = []; ordine = []; puntato = -1; alza = []; modulate.a = 1.0
		for l in [titolo, stato]: l.add_theme_font_override("font", Stile.titoli)
	quanti = s.mikado.quanti; alza.resize(quanti)
	for i in quanti: if alza[i] == null: alza[i] = 0.0
	scelte = {}
	for id in s.mikado.scelte: scelte[int(s.mikado.scelte[id])] = id
	scadenza = Time.get_ticks_msec() + p.m.mikadoMs if p.m.get("mikadoMs") != null else 0.0
	barra.max_value = maxf(1.0, p.m.get("mikadoDurata", 1)); barra.modulate.a = 1.0 if scadenza > 0 else 0.0 # il posto lo tiene sempre
	titolo.text = "Pesca un mikado"; sotto.text = "Qualcuno li ha già assaggiati: chi ha il più lungo comincia, poi si va in ordine."
	var mancano: Array = s.giocatori.filter(func(g): return not s.mikado.scelte.has(g.id) and g.id != p.m.tu).map(func(g): return p._nome(g.id))
	stato.text = "Scegli il tuo: chi non decide ne prende uno a caso." if posso() else "Pescato! %s ancora %s." % ["Manca" if mancano.size() == 1 else "Mancano", _uniti(mancano)] if not mancano.is_empty() else ""
	scena.mouse_default_cursor_shape = CURSOR_POINTING_HAND if posso() else CURSOR_ARROW
	scena.queue_redraw()

func posso() -> bool: return not scopre and p.inviato < 0 and p.m.partita.fase == "mikado" and p.m.puoi is Dictionary and p.m.puoi.tocca
func _uniti(l: Array) -> String: return "" if l.is_empty() else l[0] if l.size() == 1 else ", ".join(l.slice(0, -1)) + " e " + l[-1]

## Il tovagliolo cade, si vedono le lunghezze e si assegnano i posti, dall'ultimo al primo.
func scopri(eventi: Array) -> void:
	var trovati := eventi.filter(func(e): return e.tipo == "mikado")
	if trovati.is_empty() or not visible: return
	scopre = true; puntato = -1; lunghi = trovati[0].bastoni; ordine = trovati[0].ordine
	for o in ordine: scelte[int(o.bastone)] = o.chi
	stato.text = " "; barra.modulate.a = 0.0; scena.mouse_default_cursor_shape = CURSOR_ARROW; scena.queue_redraw()
	await _pausa(0.35)
	var t := create_tween(); t.tween_property(self, "apre", 1.0, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await _pausa(0.7)
	for k in ordine.size():
		if not scopre: return
		contati = k + 1; Suoni.suona("offerta"); scena.queue_redraw(); await _pausa(0.4)
	if not scopre: return
	var nomi := ordine.map(func(o): return p._nome(o.chi))
	titolo.text = "Cominci tu!" if ordine[0].chi == p.m.tu else "Comincia %s!" % nomi[0]
	sotto.text = "Poi " + ", poi ".join(nomi.slice(1).map(func(n): return "tu" if n == "Tu" else n)) + "."
	Suoni.suona("affare")
	await _pausa(1.7)
	if not scopre: return
	create_tween().tween_property(self, "modulate:a", 0.0, 0.25)
	await _pausa(0.25); chiudi()
func _pausa(s: float) -> void: await get_tree().create_timer(s).timeout

# ---------- mouse ----------

func _passo() -> float: return minf(92.0, (SCENA.x - 90.0) / maxf(1, quanti))
func _lato(i: int) -> float: return i - (quanti - 1) / 2.0
func _x(i: int) -> float: return SCENA.x / 2 + _lato(i) * _passo()
func _quale(dove: Vector2) -> int:
	if not posso() or dove.y < 40: return -1
	for i in quanti: if absf(dove.x - _x(i)) < _passo() * 0.46 and not scelte.has(i): return i
	return -1
func _tocca(e: InputEvent) -> void:
	if e is InputEventMouseMotion: puntato = _quale(e.position)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var i := _quale(e.position)
		if i < 0: return
		puntato = -1; Suoni.suona("carta"); p.agisci({"tipo": "mikado", "bastone": i})
## Dove cliccare per prendere un bastoncino: serve alle prove.
func posto(i: int) -> Vector2: return scena.get_global_transform() * Vector2(_x(i), CIMA + 60)
func _process(dt: float) -> void:
	if not visible: return
	barra.value = maxf(0.0, scadenza - Time.get_ticks_msec())
	for i in quanti:
		var voglio := 12.0 if scelte.has(i) else 18.0 if i == puntato else 0.0
		if alza[i] != voglio: alza[i] = move_toward(alza[i], voglio, dt * 130.0); scena.queue_redraw()

# ---------- disegno ----------

func _lungo(i: int) -> float: return lerpf(CORTO, LUNGO, (lunghi[i] - 1.0) / maxf(1, lunghi.size() - 1)) if i < lunghi.size() else 170.0
func _disegna() -> void:
	for i in quanti:
		var chiaro := 1.0 if scelte.has(i) else lerpf(1.0, 0.28, apre)
		_bastone(Vector2(_x(i), CIMA - alza[i]), _lato(i) * 0.012, _lungo(i), i, i < lunghi.size() and int(lunghi[i]) < lunghi.size(), chiaro)
	scena.draw_set_transform(Vector2.ZERO)
	if apre < 1.0: _tovagliolo(apre * apre * 210.0, 1.0 - apre * apre)
	for i in scelte: # di chi è
		var c := Vector2(_x(i), CIMA - alza[i] - 32)
		var ped: String = p._p(scelte[i]).pedina
		scena.draw_circle(c, 29, Stile.GIALLO if scelte[i] == p.m.tu else Color.WHITE, true, -1, true)
		scena.draw_circle(c, 25, p._colore(scelte[i]).lerp(Color.WHITE, 0.72), true, -1, true)
		if Icone.foto.get(ped): scena.draw_texture_rect(Icone.foto[ped], Rect2(c - Vector2(22, 22), Vector2(44, 44)), false)
	for k in contati: # il posto in classifica, accanto alla punta
		var n := ordine.size() - 1 - k
		var i := int(ordine[n].bastone)
		var c := Vector2(_x(i) + 33, CIMA - alza[i] + _lungo(i) - 16)
		scena.draw_circle(c, 17, Stile.GIALLO if n == 0 else Stile.K, true, -1, true)
		var t := "%d" % (n + 1)
		var w := Stile.titoli.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
		scena.draw_string(Stile.titoli, c + Vector2(-w / 2, Stile.titoli.get_ascent(21) - Stile.titoli.get_height(21) / 2), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Stile.K if n == 0 else Color.WHITE)
## Un mikado: biscotto in alto, cioccolato in basso. `morso` è vero per quelli assaggiati, cioè tutti tranne il più lungo.
func _bastone(cima: Vector2, giro: float, lungo: float, seme: int, morso: bool, chiaro: float) -> void:
	const M := 8.0
	var tondo := func(y: float, m: float, su: bool) -> PackedVector2Array: # la punta arrotondata
		var r := PackedVector2Array()
		for k in 9: var a := PI * k / 8.0; r.append(Vector2(-cos(a) * m, y - sin(a) * m) if su else Vector2(cos(a) * m, y + sin(a) * m))
		return r
	# il segno dei denti: due mezzelune, diverse per ogni mikado
	var dente := 0.42 + 0.16 * ((seme * 7) % 5) / 4.0
	var denti := func(y: float, m: float, fondo: float) -> PackedVector2Array:
		var r := PackedVector2Array(); var meta: float = lerpf(m, -m, dente)
		for k in 7: r.append(Vector2(lerpf(m, meta, k / 6.0), y - sin(PI * k / 6.0) * fondo + (3.0 if seme % 2 else 0.0) * (1.0 - k / 6.0)))
		for k in range(1, 7): r.append(Vector2(lerpf(meta, -m, k / 6.0), y - sin(PI * k / 6.0) * fondo * 0.8 + (0.0 if seme % 2 else 3.0) * k / 6.0))
		return r
	var biscotto: PackedVector2Array = tondo.call(M - 1.0, M - 1.0, true)
	biscotto.append_array(denti.call(lungo, M - 2.0, 5.0) if morso else tondo.call(lungo - M, M - 1.0, false))
	var bordo := PackedVector2Array() # il cioccolato comincia con un orlo un po' storto
	for k in 9: bordo.append(Vector2(lerpf(-M, M, k / 8.0), NUDO + sin(k * 0.9 + seme * 1.7) * 2.6))
	var guscio := bordo.duplicate()
	guscio.append_array(denti.call(lungo - 8.0, M, 4.0) if morso else tondo.call(lungo - M, M, false))
	scena.draw_set_transform(cima + Vector2(7, 5), giro)
	scena.draw_colored_polygon(biscotto, Color(0.03, 0.08, 0.16, 0.13 * chiaro))
	scena.draw_set_transform(cima, giro)
	_pieno(biscotto, Color("#dd9f56"), Color("#9a5f26"), chiaro)
	_striscia(-M + 2.5, 3.0, M, NUDO, Color(1, 0.93, 0.76, 0.55 * chiaro)); _striscia(M - 4.5, 3.5, M, NUDO, Color(0.45, 0.22, 0.05, 0.3 * chiaro))
	for k in 6: scena.draw_circle(Vector2(sin(seme * 2.3 + k * 2.1) * 3.6, 13.0 + k * 8.5), 0.9, Color(0.5, 0.27, 0.08, 0.5 * chiaro), true, -1, true) # la cottura
	_pieno(guscio, Color("#4b2513"), Color("#2b1208"), chiaro)
	var fine := lungo - (16.0 if morso else 10.0)
	_striscia(-M + 3.0, 2.6, NUDO + 6, fine, Color(1, 0.85, 0.72, 0.42 * chiaro)); _striscia(M - 5.0, 3.6, NUDO + 5, fine, Color(0.08, 0.02, 0.0, 0.4 * chiaro))
	if morso and apre > 0.6: # le briciole
		for k in 3: scena.draw_circle(Vector2(sin(seme * 1.3 + k * 2.4) * 10.0, lungo + 6.0 + k * 4.0), 1.8 - k * 0.35, Color(Color("#c98642") if k != 1 else Color("#4b2513"), chiaro * (apre - 0.6) / 0.4), true, -1, true)
func _pieno(forma: PackedVector2Array, colore: Color, contorno: Color, chiaro: float) -> void:
	scena.draw_colored_polygon(forma, Color(colore, chiaro))
	var giro := forma.duplicate(); giro.append(forma[0]); scena.draw_polyline(giro, Color(contorno, 0.85 * chiaro), 1.3, true)
func _striscia(x: float, largo: float, da: float, a: float, colore: Color) -> void:
	if a > da: scena.draw_rect(Rect2(x, da, largo, a - da), colore)
## Lo stesso tovagliolo a quadretti che c'è sotto al tabellone.
func _tovagliolo(giu: float, chiaro: float) -> void:
	const Q := 23.0
	var r := Rect2(44, ORLO + giu, SCENA.x - 88, SCENA.y - ORLO)
	for k in 5: scena.draw_rect(Rect2(r.position.x, r.position.y - k * 1.6, r.size.x, 2), Color(0.03, 0.08, 0.16, 0.05 * chiaro)) # l'ombra sui bastoncini
	scena.draw_rect(r, Color(Color("#fdf6ea"), chiaro))
	var rosso := Color(Stile.ROSSO, 0.5 * chiaro)
	for k in range(0, ceili(r.size.x / Q), 2): scena.draw_rect(Rect2(r.position.x + k * Q, r.position.y + 12, minf(Q, r.size.x - k * Q), r.size.y), rosso)
	for k in range(0, ceili(r.size.y / Q), 2): scena.draw_rect(Rect2(r.position.x, r.position.y + 12 + k * Q, r.size.x, Q), rosso)
	scena.draw_rect(Rect2(r.position, Vector2(r.size.x, 12)), Color(Stile.ROSSO, chiaro)); scena.draw_rect(Rect2(r.position + Vector2(0, 12), Vector2(r.size.x, 2)), Color(0.03, 0.08, 0.16, 0.18 * chiaro))
	for k in 7: # qualche piega
		var x := r.position.x + r.size.x * (k + 0.5) / 7
		scena.draw_polygon(PackedVector2Array([Vector2(x, r.position.y), Vector2(x + 26, r.position.y), Vector2(x + 34, r.end.y), Vector2(x + 6, r.end.y)]), PackedColorArray([Color(0.03, 0.08, 0.16, 0.1 * chiaro), Color(0.03, 0.08, 0.16, 0), Color(0.03, 0.08, 0.16, 0), Color(0.03, 0.08, 0.16, 0.14 * chiaro)]))
