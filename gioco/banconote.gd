class_name Banconote
extends Control
## I miei schei in banconote, in basso a sinistra: arrivano e se ne vanno quando il conto cambia.
const TAGLI := [500, 100, 50, 20, 10, 5, 1]
const FOGLIO := Vector2(150, 79)
const PASSO := 47.0 # quanto resta scoperta ogni pila: ci sta il numero
var fogli := {} # "500-0" -> banconota
var soldi := -1
var contati := 0.0
var cifra := Label.new()
var conta: Tween

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE; set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)

func _ready() -> void:
	cifra = Stile.testo("", 30, Stile.K, Stile.titoli)
	var p := Stile.pannello(cifra, Stile.CARTA, 8, 14, 10); p.mouse_filter = MOUSE_FILTER_IGNORE; p.z_index = 1
	add_child(p); p.position = Vector2(16, -62)
static func _immagine(t: int) -> Texture2D: return load("res://dati/soldi/%d.png" % t)

func svuota() -> void:
	for f in fogli.values(): f.queue_free()
	fogli = {}; soldi = -1; contati = 0.0
	if conta: conta.kill()

func metti(n: int) -> void:
	if n == soldi: return
	var primo := soldi < 0
	soldi = n
	var servono := {}
	var pile: Array = []
	var resto := n
	for t in TAGLI:
		@warning_ignore("integer_division")
		var quante: int = resto / t
		resto -= quante * t
		if quante: pile.append(t); for k in mini(quante, 10): servono["%d-%d" % [t, k]] = [pile.size() - 1, k]
	var ritardo := 0.0
	for c in fogli.keys():
		if servono.has(c): continue
		var f: Control = fogli[c]; fogli.erase(c)
		var via := create_tween().set_parallel(); via.tween_property(f, "position", f.position + Vector2(60, -230), 0.4).set_delay(ritardo).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN); via.tween_property(f, "rotation", 0.5, 0.4).set_delay(ritardo); via.tween_property(f, "modulate:a", 0.0, 0.16).set_delay(ritardo + 0.24); via.chain().tween_callback(f.queue_free)
		ritardo += 0.05
	for c in servono:
		var g: int = servono[c][0]
		var k: int = servono[c][1]
		var caso := float(hash(c) % 100) / 100.0 - 0.5
		var dove := Vector2(18 + g * PASSO + k * 1.5, -66 - FOGLIO.y - k * 8.0)
		var giro := deg_to_rad((g - (pile.size() - 1) / 2.0) * 2.2 + caso * 3.0)
		var nuovo := not fogli.has(c)
		if nuovo:
			var f := TextureRect.new(); f.texture = _immagine(int(c.split("-")[0])); f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; f.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; f.mouse_filter = MOUSE_FILTER_IGNORE
			f.size = FOGLIO; f.pivot_offset = FOGLIO / 2; f.position = dove + Vector2(70, -260); f.rotation = -0.6; f.modulate.a = 0.0
			add_child(f); fogli[c] = f
		var f2: Control = fogli[c]
		move_child(f2, -1)
		var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		var d := ritardo if nuovo else 0.0
		t.tween_property(f2, "position", dove, 0.45).set_delay(d); t.tween_property(f2, "rotation", giro, 0.45).set_delay(d)
		if nuovo: t.tween_property(f2, "modulate:a", 1.0, 0.12).set_delay(d); ritardo += 0.045
	if conta: conta.kill()
	conta = create_tween(); conta.tween_method(func(v: float): contati = v; cifra.text = Stile.schei(roundi(v)); (cifra.get_parent() as Control).reset_size(), 0.0 if primo else contati, float(n), 0.6)
