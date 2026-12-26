class_name Stile
extends RefCounted
## Colori, caratteri e pezzi dell'interfaccia: la "mappa del catasto".
const K := Color("#16303c")
const CARTA := Color("#f4f8f5")
const CAMPO := Color("#e3ecdf")
const GIALLO := Color("#ecd36a")
const ROSSO := Color("#a52a24")
const VERDE := Color("#2f6b45")
static var titoli: Font
static var testi: Font
static var numeri: Font

static func riquadro(sfondo: Color, bordo := 2, colore := K, margine := 14, ombra := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = sfondo; s.border_color = colore
	s.set_border_width_all(bordo); s.set_corner_radius_all(4); s.set_content_margin_all(margine)
	s.shadow_color = Color(0, 0, 0, 0.28); s.shadow_size = ombra; s.shadow_offset = Vector2(0, 3 if ombra else 0)
	return s
static func _tasto(sfondo: Color, scuro: Color) -> StyleBoxFlat:
	var s := riquadro(sfondo, 2, scuro, 0, 0)
	s.border_width_bottom = 5
	s.content_margin_left = 20; s.content_margin_right = 20; s.content_margin_top = 9; s.content_margin_bottom = 11
	return s

static func tema() -> Theme:
	titoli = load("res://caratteri/bodoni-moda-latin-700-normal.woff2")
	testi = load("res://caratteri/archivo-narrow-latin.woff2")
	numeri = load("res://caratteri/courier-prime-latin-700-normal.woff2")
	var t := Theme.new()
	t.default_font = testi; t.default_font_size = 20
	t.set_color("font_color", "Label", K)
	t.set_stylebox("panel", "PanelContainer", riquadro(CARTA))
	for v in [["Button", CARTA, K, K], ["Primo", ROSSO, Color("#5f1512"), Color.WHITE], ["Verde", VERDE, Color("#173a25"), Color.WHITE], ["Giallo", GIALLO, K, K]]:
		var tipo: String = v[0]
		if tipo != "Button": t.set_type_variation(tipo, "Button")
		t.set_stylebox("normal", tipo, _tasto(v[1], v[2])); t.set_stylebox("hover", tipo, _tasto(v[1].lightened(0.12) if tipo != "Button" else GIALLO.lightened(0.45), v[2]))
		var giu := _tasto(v[1].darkened(0.12), v[2]); giu.border_width_bottom = 2; giu.content_margin_top = 12; giu.content_margin_bottom = 8
		t.set_stylebox("pressed", tipo, giu); t.set_stylebox("hover_pressed", tipo, giu)
		var spento := _tasto(Color(v[1], 0.45), Color(v[2], 0.3)); t.set_stylebox("disabled", tipo, spento)
		var fuoco := StyleBoxFlat.new(); fuoco.draw_center = false; fuoco.border_color = GIALLO; fuoco.set_border_width_all(3); fuoco.set_expand_margin_all(3); fuoco.set_corner_radius_all(6)
		t.set_stylebox("focus", tipo, fuoco)
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: t.set_color(c, tipo, v[3])
		t.set_color("font_disabled_color", tipo, Color(v[3], 0.5))
		t.set_font_size("font_size", tipo, 21)
	t.set_type_variation("Piano", "Button")
	for st in ["normal", "hover", "pressed", "disabled"]:
		var p := StyleBoxFlat.new(); p.bg_color = Color(GIALLO, 0.6 if st == "hover" else 0.0); p.set_corner_radius_all(4); p.set_content_margin_all(6)
		t.set_stylebox(st, "Piano", p)
	t.set_font_size("font_size", "Piano", 18)
	var campo := riquadro(Color.WHITE, 2, K, 10, 0)
	t.set_stylebox("normal", "LineEdit", campo)
	var campo2 := riquadro(Color.WHITE, 3, ROSSO, 9, 0); t.set_stylebox("focus", "LineEdit", campo2)
	t.set_color("font_color", "LineEdit", K); t.set_color("caret_color", "LineEdit", K); t.set_color("font_placeholder_color", "LineEdit", Color(K, 0.45)); t.set_font_size("font_size", "LineEdit", 22)
	t.set_constant("separation", "VBoxContainer", 8); t.set_constant("separation", "HBoxContainer", 10)
	return t

static func testo(t: String, grande := 20, colore := K, carattere: Font = null, a_capo := false) -> Label:
	var l := Label.new(); l.text = t
	l.add_theme_font_size_override("font_size", grande); l.add_theme_color_override("font_color", colore)
	if carattere: l.add_theme_font_override("font", carattere)
	if a_capo: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
static func tasto(t: String, fai: Callable, tipo := "Button", acceso := true) -> Button:
	var b := Button.new(); b.text = t; b.theme_type_variation = tipo; b.disabled = not acceso
	b.pressed.connect(fai)
	return b
static func colonna(figli: Array, spazio := 8) -> VBoxContainer: return _metti(VBoxContainer.new(), figli, spazio)
static func riga(figli: Array, spazio := 10) -> HBoxContainer: return _metti(HBoxContainer.new(), figli, spazio)
static func _metti(c: BoxContainer, figli: Array, spazio: int) -> BoxContainer:
	c.add_theme_constant_override("separation", spazio)
	for f in figli: if f: c.add_child(f)
	return c
static func pannello(figlio: Control, sfondo := CARTA, bordo := 2, margine := 14) -> PanelContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", riquadro(sfondo, bordo, K, margine))
	p.add_child(figlio)
	return p
static func largo(c: Control) -> Control: c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return c
static func filo() -> ColorRect: var r := ColorRect.new(); r.color = Color(K, 0.35); r.custom_minimum_size.y = 1; return r
static func vuota(c: Node) -> void:
	for f in c.get_children(): c.remove_child(f); f.queue_free()
static func schei(n: int) -> String:
	var t := str(absi(n)); var r := ""
	while t.length() > 3: r = "." + t.right(3) + r; t = t.left(-3)
	return ("-" if n < 0 else "") + t + r + " S"
