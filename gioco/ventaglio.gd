class_name Ventaglio
extends Control
## Le mie proprietà in mano, in basso al centro. Chiuse spuntano appena; col mouse sopra si aprono a ventaglio.
signal scelta(i: int)
const LARGA := 134.0
const SPUNTA := 66.0 # quanto si vede da chiuso
var zona := Control.new() # la parte che sente il mouse: cresce quando il ventaglio si apre
var carte := {} # casella -> carta
var chiavi := {}
var ordine: Array = []
var aperto := false
var puntata := -1
var alto := 0.0 # quanto occupa adesso, dal fondo: i pulsanti ci stanno sopra

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE; set_anchors_preset(PRESET_FULL_RECT)
	add_child(zona); zona.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	zona.mouse_entered.connect(func(): aperto = true)
	zona.mouse_exited.connect(func(): aperto = false; puntata = -1)
	zona.gui_input.connect(_tocco)

## `disegna` crea la carta di una casella; `chiave` cambia quando la carta va ridisegnata.
func metti(caselle: Array, chiave: Callable, disegna: Callable) -> void:
	for i in carte.keys():
		if not caselle.has(i): _butta(carte[i]); carte.erase(i); chiavi.erase(i)
	ordine = caselle
	for i in caselle:
		var k: String = chiave.call(i)
		if chiavi.get(i) == k: continue
		var c: Control = disegna.call(i); _sorda(c)
		add_child(c); c.reset_size()
		if carte.has(i): c.position = carte[i].position; c.rotation = carte[i].rotation; c.scale = carte[i].scale; carte[i].queue_free()
		else: c.position = Vector2(size.x / 2 - LARGA / 2, size.y - 420); c.modulate.a = 0.0; create_tween().tween_property(c, "modulate:a", 1.0, 0.25)
		carte[i] = c; chiavi[i] = k
	for i in caselle: move_child(carte[i], -1)
	zona.visible = not caselle.is_empty()
	if caselle.is_empty(): aperto = false; puntata = -1
func svuota() -> void: metti([], Callable(), Callable())
func _butta(c: Control) -> void:
	var t := create_tween().set_parallel(); t.tween_property(c, "position:y", c.position.y - 160, 0.3); t.tween_property(c, "modulate:a", 0.0, 0.3); t.chain().tween_callback(c.queue_free)
func _sorda(c: Node) -> void: # il mouse lo sente solo la zona
	if c is Control: c.mouse_filter = MOUSE_FILTER_IGNORE
	for f in c.get_children(): _sorda(f)

func _passo() -> float:
	var n := ordine.size()
	return 0.0 if n < 2 else minf(LARGA * 0.9, (minf(1080.0, size.x - 120) - LARGA) / (n - 1)) if aperto else minf(38.0, 330.0 / (n - 1))
func _process(dt: float) -> void:
	var n := ordine.size()
	var passo := _passo()
	var meta := 0.0
	if n:
		var carta_alta: float = carte[ordine[0]].size.y
		var largo := (n - 1) * passo + LARGA + (70.0 if aperto else 24.0)
		meta = carta_alta + 64 if aperto else SPUNTA + 8
		zona.size = Vector2(largo, meta); zona.position = Vector2((size.x - largo) / 2, size.y - meta)
		var stretta := minf(1.0, passo / (LARGA * 0.9))
		for k in n:
			var c: Control = carte[ordine[k]]
			var u := k - (n - 1) / 2.0
			var v := u / maxf(1.0, (n - 1) / 2.0) # da -1 a 1
			var dove := Vector2(size.x / 2 + u * passo, size.y - (carta_alta + 14.0 if aperto else SPUNTA) + v * v * (minf(26.0, n * 3.0) if aperto else minf(14.0, n * 2.0)))
			var giro := v * deg_to_rad(minf(11.0, n * 1.6))
			var grande := 1.0
			if aperto and puntata >= 0:
				if k == puntata: dove.y = size.y - carta_alta - 52; giro = 0.0; grande = 1.2
				else: dove.x += signf(k - puntata) * (1.0 - stretta * 0.75) * LARGA * 0.62 / absf(k - puntata)
			c.pivot_offset = Vector2(LARGA / 2, c.size.y * 0.5); c.z_index = 1 if aperto and k == puntata else 0
			var q := 1.0 - exp(-dt * 15.0)
			c.position = c.position.lerp(dove - Vector2(LARGA / 2, 0), q); c.rotation = lerpf(c.rotation, giro, q); c.scale = c.scale.lerp(Vector2.ONE * grande, q)
	alto = lerpf(alto, meta, 1.0 - exp(-dt * 13.0))

func _tocco(e: InputEvent) -> void:
	if not (e is InputEventMouse) or ordine.is_empty(): return
	var x: float = e.position.x + zona.position.x - size.x / 2
	puntata = clampi(roundi(x / maxf(1.0, _passo()) + (ordine.size() - 1) / 2.0), 0, ordine.size() - 1)
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed: scelta.emit(ordine[puntata])
