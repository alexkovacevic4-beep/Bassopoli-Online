class_name Stile
extends RefCounted
## Colori, caratteri e pezzi dell'interfaccia: carte bianche arrotondate, colori pieni, niente contorni.
const K := Color("#0f2742")
const CARTA := Color("#ffffff")
const CAMPO := Color("#e8eff7")
const GIALLO := Color("#ffd400")
const ROSSO := Color("#e4131f")
const VERDE := Color("#12a150")
const BLU := Color("#1479e0")
const ARANCIO := Color("#f7941d") # Imprevisti
const AZZURRO := Color("#35b4f0") # Probabilità
static var titoli: Font # grassetto
static var testi: Font
static var stretti: Font # per lo spazio poco: contratti, note
static var insegna: Font # il nome del gioco e le carte
static var icone := {}

static func riquadro(sfondo: Color, bordo := 0, colore := K, margine := 14, ombra := 14, raggio := 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = sfondo; s.border_color = colore; s.corner_detail = 10
	s.set_border_width_all(bordo); s.set_corner_radius_all(raggio); s.set_content_margin_all(margine)
	s.shadow_color = Color(0.03, 0.08, 0.16, 0.26); s.shadow_size = ombra; s.shadow_offset = Vector2(0, 5 if ombra else 0)
	return s
## Tasto pieno con il bordo sotto più scuro: si abbassa quando lo premi.
static func _tasto(sfondo: Color, giu := false) -> StyleBoxFlat:
	var s := riquadro(sfondo, 0, sfondo.darkened(0.24), 0, 0, 13)
	s.border_width_bottom = 0 if giu else 4
	s.content_margin_left = 22; s.content_margin_right = 22; s.content_margin_top = 13 if giu else 10; s.content_margin_bottom = 10 if giu else 13
	return s
static func _liscio(sfondo: Color, margine := 8) -> StyleBoxFlat:
	var s := riquadro(sfondo, 0, K, margine, 0, 10); s.content_margin_left = margine + 3; s.content_margin_right = margine + 3
	return s

## I nostri caratteri hanno solo maiuscole, numeri e i segni che servono: per il resto c'è Barlow.
static func _carattere(nome: String, riserva: String) -> Font:
	var f: FontFile = load("res://caratteri/bassopoli-%s.ttf" % nome); f.fallbacks = [load("res://caratteri/barlow-latin-%s-normal.woff2" % riserva)]; return f

static func tema() -> Theme:
	titoli = _carattere("nero", "700"); testi = _carattere("medio", "500"); stretti = _carattere("stretto", "500"); insegna = titoli
	var t := Theme.new()
	t.default_font = testi; t.default_font_size = 18
	t.set_color("font_color", "Label", K)
	t.set_stylebox("panel", "PanelContainer", riquadro(CARTA))
	for v in [["Button", CAMPO, K], ["Primo", ROSSO, Color.WHITE], ["Verde", VERDE, Color.WHITE], ["Giallo", GIALLO, K], ["Scuro", K, Color.WHITE]]:
		var tipo: String = v[0]
		if tipo != "Button": t.set_type_variation(tipo, "Button")
		t.set_stylebox("normal", tipo, _tasto(v[1])); t.set_stylebox("hover", tipo, _tasto(v[1].lightened(0.14) if tipo != "Button" else Color("#d3e3f5")))
		var giu := _tasto(v[1].darkened(0.1), true)
		t.set_stylebox("pressed", tipo, giu); t.set_stylebox("hover_pressed", tipo, giu)
		var spento := _tasto(Color("#e3e8ee")); spento.border_color = Color("#d3dae2"); t.set_stylebox("disabled", tipo, spento)
		var fuoco := StyleBoxFlat.new(); fuoco.draw_center = false; fuoco.border_color = BLU; fuoco.set_border_width_all(3); fuoco.set_expand_margin_all(4); fuoco.set_corner_radius_all(16)
		t.set_stylebox("focus", tipo, fuoco)
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: t.set_color(c, tipo, v[2])
		t.set_color("font_disabled_color", tipo, Color(K, 0.45))
		t.set_font_size("font_size", tipo, 19); t.set_font("font", tipo, titoli)
	for v in [["Piano", K, CAMPO], ["Chiaro", Color.WHITE, Color(1, 1, 1, 0.16)]]: # senza sfondo; Chiaro va sulle barre scure
		t.set_type_variation(v[0], "Button")
		for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]: t.set_stylebox(st, v[0], _liscio(v[2] if st != "normal" and st != "disabled" else Color(v[2], 0.0), 6))
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: t.set_color(c, v[0], v[1])
		t.set_font_size("font_size", v[0], 17)
	t.set_stylebox("normal", "LineEdit", riquadro(CAMPO, 0, K, 12, 0, 12))
	t.set_stylebox("focus", "LineEdit", riquadro(Color.WHITE, 3, BLU, 12, 0, 12))
	t.set_color("font_color", "LineEdit", K); t.set_color("caret_color", "LineEdit", K); t.set_color("font_placeholder_color", "LineEdit", Color(K, 0.6)); t.set_font_size("font_size", "LineEdit", 20)
	t.set_constant("separation", "VBoxContainer", 8); t.set_constant("separation", "HBoxContainer", 10)
	for st in ["grabber", "grabber_highlight", "grabber_pressed"]: var g := riquadro(Color(K, 0.3 if st == "grabber" else 0.5), 0, K, 3, 0, 4); t.set_stylebox(st, "VScrollBar", g)
	t.set_stylebox("scroll", "VScrollBar", riquadro(Color(K, 0.06), 0, K, 3, 0, 4))
	return t

static func testo(t: String, grande := 18, colore := K, carattere: Font = null, a_capo := false) -> Label:
	var l := Label.new(); l.text = t
	l.add_theme_font_size_override("font_size", grande); l.add_theme_color_override("font_color", colore)
	if carattere: l.add_theme_font_override("font", carattere)
	if a_capo: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
static func centrato(t: String, grande := 18, colore := K, carattere: Font = null, a_capo := false) -> Label:
	var l := testo(t, grande, colore, carattere, a_capo); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; return l
## Una scritta che va a capo in `w` punti: saperlo subito evita che per un attimo diventi altissima.
static func entro(l: Label, w: float) -> Label: l.custom_minimum_size.x = w; l.size.x = w; return l
static func tasto(t: String, fai: Callable, tipo := "Button", acceso := true) -> Button:
	var b := Button.new(); b.text = t; b.theme_type_variation = tipo; b.disabled = not acceso
	b.pressed.connect(fai)
	return b
static func colonna(figli: Array, spazio := 8) -> VBoxContainer: return _metti(VBoxContainer.new(), figli, spazio)
static func riga(figli: Array, spazio := 10) -> HBoxContainer: return _metti(HBoxContainer.new(), figli, spazio)
static func _metti(c: BoxContainer, figli: Array, spazio: int) -> BoxContainer:
	c.add_theme_constant_override("separation", spazio); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for f in figli: if f: c.add_child(f)
	return c
static func pannello(figlio: Control, sfondo := CARTA, margine := 14, raggio := 16, ombra := 14) -> PanelContainer: return incornicia(figlio, riquadro(sfondo, 0, K, margine, ombra, raggio))
static func incornicia(figlio: Control, stile: StyleBox) -> PanelContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", stile)
	if figlio: p.add_child(figlio)
	return p
static func largo(c: Control) -> Control: c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return c
static func in_mezzo(c: Control) -> Control: c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; c.size_flags_vertical = Control.SIZE_SHRINK_CENTER; return c
static func filo(colore := Color(K, 0.14), alto := 2) -> ColorRect: var r := ColorRect.new(); r.color = colore; r.custom_minimum_size.y = alto; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; return r
## Un pannello che segue sempre il suo contenuto: da solo Godot lo allarga, ma non lo restringe più.
static func aderente(p: Control) -> void: p.minimum_size_changed.connect(func(): p.reset_size.call_deferred())
static func vuota(c: Node) -> void:
	for f in c.get_children(): c.remove_child(f); f.queue_free()
static func schei(n: int) -> String:
	var t := str(absi(n)); var r := ""
	while t.length() > 3: r = "." + t.right(3) + r; t = t.left(-3)
	return ("-" if n < 0 else "") + t + r + " S"
## Il colore delle scritte che si legge meglio su uno sfondo.
static func sopra(sfondo: Color, soglia := 0.56) -> Color: return K if sfondo.r * 0.3 + sfondo.g * 0.59 + sfondo.b * 0.11 > soglia else Color.WHITE

static func icona(nome: String, lato: int, colore := K) -> TextureRect:
	if not icone.has(nome): var i: Image = load("res://dati/icone/%s.png" % nome).get_image(); i.generate_mipmaps(); icone[nome] = ImageTexture.create_from_image(i)
	var t := TextureRect.new(); t.texture = icone[nome]; t.modulate = colore; t.custom_minimum_size = Vector2(lato, lato)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t
## Un tondo colorato con dentro qualcosa.
static func tondo(dentro: Control, lato: int, sfondo: Color) -> PanelContainer:
	var p := incornicia(in_mezzo(dentro), riquadro(sfondo, 0, K, 0, 0, floori(lato / 2.0))); p.custom_minimum_size = Vector2(lato, lato); p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return in_mezzo(p)
## L'insegna rossa, la stessa stampata sul tabellone.
static func logo(grande: int) -> Control:
	var r := riquadro(ROSSO, 4, Color.WHITE, 0, 0, floori(grande * 0.3)); r.content_margin_left = grande * 0.5; r.content_margin_right = grande * 0.5; r.content_margin_top = grande * 0.12; r.content_margin_bottom = 0
	var fuori := riquadro(K, 0, K, 5, 0, floori(grande * 0.3) + 5); fuori.content_margin_bottom = 11
	var p := incornicia(incornicia(testo("BASSOPOLI", grande, Color.WHITE, insegna), r), fuori); p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return p
