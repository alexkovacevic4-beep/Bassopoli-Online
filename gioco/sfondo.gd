extends RefCounted
## Quello che sta intorno al tabellone: il tavolo apparecchiato e la veranda di legno di una pizzeria, di sera.
## La veranda sta sullo strato 2 e ha le sue lampade, così la luce del tabellone non cambia.
const F := preload("res://forme.gd")
const P := preload("res://pezzi.gd")
const PIANO := -0.42 # dove poggia il tabellone
const TERRA := -6.6
const VERANDA := 2
const BRUNO := Color("#4a2c1c")
const TRAVE := Color("#b07a4a")
const LAMPADE := [Vector3(-7, 6.6, -25), Vector3(15, 7.4, -22), Vector3(-22, 6.6, -8)]

static func crea() -> Node3D:
	var g := Node3D.new(); g.name = "Sfondo"
	_tavolo(g); _apparecchia(g)
	var fuori := Node3D.new(); fuori.name = "Fuori"; g.add_child(fuori)
	_pavimento(fuori); _steccato(fuori); _parete(fuori); _arredo(fuori)
	var sopra := Node3D.new(); sopra.name = "Soffitto"; fuori.add_child(sopra); _soffitto(sopra)
	for n in fuori.find_children("*", "GeometryInstance3D", true, false): n.layers = VERANDA; n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	for n in sopra.find_children("*", "GeometryInstance3D", true, false): n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in LAMPADE.size(): _luce(g, LAMPADE[k], [7.0, 9.0, 5.0][k], "Lampada" if k == 1 else "")
	_luce(g, Vector3(0, 12, 8), 2.0) # quella sopra il nostro tavolo
	return g

static func _luce(g: Node3D, p: Vector3, forza: float, nome := "") -> void:
	var l := OmniLight3D.new(); l.position = p; l.light_color = Color("#ffcf9a"); l.light_energy = forza; l.omni_range = 52; l.omni_attenuation = 0.9
	l.light_cull_mask = VERANDA; l.light_specular = 0.4; l.light_size = 0.3
	if nome: l.name = nome; l.shadow_enabled = true; l.shadow_bias = 0.05
	g.add_child(l)
static func _sfumato(nome: String) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://%s.gdshader" % nome); return m
static func _colorato(ruvido := 0.7) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = ruvido; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m # a doppia faccia: altrimenti in grafica bassa escono macchie nere

static func _tavolo(g: Node3D) -> void: # quadrato, a doghe scure, con la gamba di ferro in mezzo
	g.add_child(P.pezzo(F.scatola(Vector3(24.6, 0.7, 20.4), 0.16), _sfumato("legno"), Vector3(0, PIANO - 0.35, 1.0)))
	g.add_child(P.pezzo(F.scatola(Vector3(14.2, 0.02, 14.2), 0.008, 2), _sfumato("tovaglia"), Vector3(0, PIANO + 0.004, 0)))
	g.add_child(P.pezzo(F.tornio([Vector2(4.5, 0), Vector2(4.4, 0.25), Vector2(0.6, 0.6), Vector2(0.6, 5.6)], 32), P.mat("legno", Color("#1d1b1a")), Vector3(0, TERRA, 1)))

## Il tagliere col salame, il pane, la bottiglia: stanno ai bordi, dove non si gioca.
static func _apparecchia(g: Node3D) -> void:
	var legno := P.mat("legno", Color("#c98a4b"))
	var t := P.gruppo([P.pezzo(F.scatola(Vector3(3.4, 0.16, 2.0), 0.07), legno, Vector3(0, 0.08, 0)), P.pezzo(F.scatola(Vector3(0.9, 0.16, 0.5), 0.07), legno, Vector3(2.0, 0.08, 0)), P.pezzo(F.disco(0.1, 0.17, 0.01, 20), P.mat("legno", Color("#4a2814")), Vector3(2.2, 0.081, 0))])
	var pelle := P.mat("carta", Color("#c79a86"))
	var fetta := P.mat("carta", Color("#b8392e"))
	var grasso := P.mat("carta", Color("#f6d9cc"))
	t.add_child(P.pezzo(F.tornio([Vector2(0.0001, -0.85), Vector2(0.2, -0.78), Vector2(0.33, -0.5), Vector2(0.36, 0.5), Vector2(0.0001, 0.5)], 28), pelle, Vector3(-0.7, 0.5, -0.35), Vector3(0, 0.25, PI / 2)))
	for k in 7: # le fette, una sull'altra
		var f := P.gruppo([P.pezzo(F.disco(0.35, 0.045, 0.01, 26), fetta), P.pezzo(F.disco(0.355, 0.03, 0.005, 26), pelle)])
		for j in 7: f.add_child(P.pezzo(F.disco(0.035 + (j % 3) * 0.012, 0.05, 0.004, 9), grasso, Vector3(cos(j * 2.4) * (0.08 + j * 0.03), 0, sin(j * 2.4) * (0.08 + j * 0.03))))
		f.position = Vector3(-0.2 + k * 0.24, 0.2 + (k % 2) * 0.03, 0.45 + sin(k * 1.9) * 0.08); f.rotation = Vector3(0.05, k * 0.8, 0.13); t.add_child(f)
	for k in 3: # il pane
		var pane := P.palla(1.0); pane.radial_segments = 24; pane.rings = 12
		t.add_child(P.pezzo(pane, P.mat("carta", Color("#d79a4e")), Vector3(0.75 + k * 0.42, 0.4, -0.45 + (k % 2) * 0.16), Vector3(0, 0.5, 0), Vector3(0.27, 0.22, 0.5)))
	t.position = Vector3(-8.9, PIANO, -5.6); t.rotation.y = 0.5; g.add_child(t)
	var vino := P.gruppo(P._corpo("vino")); vino.position = Vector3(-4.4, PIANO, -8.2); vino.rotation.y = 0.6; vino.scale = Vector3.ONE * 5.2; g.add_child(vino)
	# le olive
	var o := P.gruppo([P.pezzo(F.tornio([Vector2(0.0001, 0), Vector2(0.45, 0), Vector2(0.85, 0.45), Vector2(0.8, 0.46), Vector2(0.42, 0.08), Vector2(0.0001, 0.08)], 40), P.mat("smalto", Color("#2f6fb0")))])
	for k in 22: var a := k * 2.4; o.add_child(P.pezzo(P.palla(0.13), P.mat("smalto", Color("#8a9a2f") if k % 3 else Color("#3d2a3a")), Vector3(cos(a) * 0.11 * sqrt(k), 0.34 + (0.12 if k < 8 else 0.0), sin(a) * 0.11 * sqrt(k)), Vector3.ZERO, Vector3(1.2, 1, 1)))
	o.position = Vector3(-10.6, PIANO, 3.6); g.add_child(o)

# ---------- la veranda ----------

## Fonde tanti pezzi [forma, posto, colore] in una forma sola.
static func _unisci(parti: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	for q in parti:
		var a: Array = q[0].surface_get_arrays(0)
		var t: Transform3D = q[1]
		var iv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var inn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var quali: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(iv.size()))
		for i in quali: v.append(t * iv[i]); n.append((t.basis * inn[i]).normalized()); c.append(q[2])
	var r := []; r.resize(Mesh.ARRAY_MAX); r[Mesh.ARRAY_VERTEX] = v; r[Mesh.ARRAY_NORMAL] = n; r[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r); return m
static func _asse(misura: Vector3, p: Vector3, c: Color, giro := Vector3.ZERO) -> Array: return [F.scatola(misura, minf(0.06, misura[misura.min_axis_index()] * 0.3), 1), Transform3D(Basis.from_euler(giro), p), c]
static func _trave(a: Vector3, b: Vector3, largo: float, c: Color) -> Array: # un travetto da un punto all'altro
	var y := (b - a).normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	return [F.scatola(Vector3(largo, a.distance_to(b), largo), largo * 0.12, 1), Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2), c]
static func _molti(g: Node3D, mesh: Mesh, m: Material, dove: Array) -> void:
	for t in dove: var n := P.pezzo(mesh, m); n.transform = t; g.add_child(n)

static func _pavimento(g: Node3D) -> void:
	var p := PlaneMesh.new(); p.size = Vector2(72, 84)
	g.add_child(P.pezzo(p, _sfumato("pavimento"), Vector3(0, TERRA, -4)))
static func _steccato(g: Node3D) -> void: # basso, scuro, a griglia
	var q := [_asse(Vector3(6, 0.5, 0.8), Vector3(0, 7.4, 0), BRUNO), _asse(Vector3(6, 0.4, 0.5), Vector3(0, 0.7, 0), BRUNO)]
	for k in 6: q.append(_asse(Vector3(0.28, 6.6, 0.2), Vector3(k - 2.5, 4.0, 0.1), BRUNO))
	for k in 5: q.append(_asse(Vector3(6, 0.28, 0.2), Vector3(0, 1.9 + k * 1.05, -0.1), BRUNO.darkened(0.15)))
	var dove := []
	for k in 12: dove.append(Transform3D(Basis(), Vector3(-33 + k * 6, TERRA, -42)))
	for k in 13: dove.append(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-36, TERRA, -39 + k * 6)))
	_molti(g, _unisci(q), _colorato(), dove)
	# la tapparella rossa, a sinistra
	var rossa := [_asse(Vector3(0.5, 9, 13), Vector3(-35.6, 2.5, -14), Color("#5a3322"))]
	for k in 14: rossa.append(_asse(Vector3(0.5, 0.5, 12), Vector3(-35.2, -1.4 + k * 0.6, -14), Color("#b3392a"), Vector3(0, 0, 0.35)))
	g.add_child(P.pezzo(_unisci(rossa), _colorato()))
static func _parete(g: Node3D) -> void: # a destra: perline chiare, finestre e una fascia di griglia in alto
	var chiaro := Color("#d9b98c")
	var q := []
	for k in 32: q.append(_asse(Vector3(0.5, 20, 2.5), Vector3(35.6, TERRA + 10, -40.8 + k * 2.55), chiaro.darkened(0.05 * (k % 3))))
	for z in [-33.0, -19.0, -5.0, 9.0]:
		q.append(_asse(Vector3(0.6, 8.6, 6.4), Vector3(35.2, 1.4, z), Color("#6b4128"))); q.append(_asse(Vector3(0.6, 7.6, 5.4), Vector3(35.0, 1.4, z), Color("#191d24")))
		q.append(_asse(Vector3(0.3, 7.6, 0.35), Vector3(34.7, 1.4, z), Color("#6b4128")))
	for k in 62: q.append(_asse(Vector3(0.2, 3.4, 0.25), Vector3(34.4, 8.4, -40 + k * 1.2), BRUNO))
	for y in [6.7, 7.8, 9.0, 10.1]: q.append(_asse(Vector3(0.25, 0.28, 75), Vector3(34.5, y, -3.5), BRUNO))
	q.append(_asse(Vector3(0.8, 0.9, 76), Vector3(35.0, TERRA + 0.45, -4), Color("#6b4128")))
	g.add_child(P.pezzo(_unisci(q), _colorato(0.8)))
static func _soffitto(g: Node3D) -> void: # le capriate: si vedono solo dal menu, dove si guarda dal basso
	var q := []
	for z in [-16.0, -29.0, -41.0]:
		q.append(_asse(Vector3(72, 0.9, 0.9), Vector3(0, 8.2, z), TRAVE))
		for x in [-24.0, 0.0, 24.0]:
			if z < -20: q.append(_asse(Vector3(1.0, 15, 1.0), Vector3(x, TERRA + 7.5, z), TRAVE.darkened(0.1)))
			for lato in [-1.0, 1.0]: q.append(_trave(Vector3(x, 4.2 if z < -20 else 8.4, z), Vector3(x + lato * 4.2, 8.2 if z < -20 else 12.0, z), 0.55, TRAVE.lightened(0.08)))
		for k in 7: q.append(_trave(Vector3(-36 + k * 12, 8.4, z), Vector3(-30 + k * 12, 12.6, z), 0.5, TRAVE)); q.append(_trave(Vector3(-30 + k * 12, 12.6, z), Vector3(-24 + k * 12, 8.4, z), 0.5, TRAVE))
	for x in [-24.0, -8.0, 8.0, 24.0]: q.append(_asse(Vector3(0.8, 0.8, 80), Vector3(x, 12.4, -4), TRAVE.darkened(0.08)))
	for k in 32: q.append(_asse(Vector3(72, 0.2, 2.45), Vector3(0, 13.0, -42 + k * 2.5), Color("#c79a68").darkened(0.06 * (k % 3))))
	g.add_child(P.pezzo(_unisci(q), _colorato(0.85)))
	for p in LAMPADE: # il faretto e il suo bagliore a stella
		g.add_child(P.pezzo(P.palla(0.42), P.mat("luce", Color("#ffe2b0")), p))
		g.add_child(P.pezzo(F.scatola(Vector3(0.12, 1.6, 0.12), 0.02, 1), P.mat("legno", Color("#1d1b1a")), p + Vector3(0, 1.1, 0)))
		var stella := QuadMesh.new(); stella.size = Vector2(17, 17)
		g.add_child(P.pezzo(stella, _sfumato("bagliore"), p))
static func _arredo(g: Node3D) -> void:
	var ferro := Color("#8f9196")
	var bianco := Color("#f3ece0")
	var nero := Color("#1d1b1a")
	# il tavolo: doghe scure e gamba centrale
	var t := [_asse(Vector3(0.7, 5.6, 0.7), Vector3(0, 2.9, 0), nero), _asse(Vector3(5, 0.25, 0.7), Vector3(0, 0.15, 0), nero), _asse(Vector3(0.7, 0.25, 5), Vector3(0, 0.15, 0), nero)]
	for k in 7: t.append(_asse(Vector3(9.4, 0.45, 1.28), Vector3(0, 6.0, (k - 3) * 1.33), Color("#6a4228").darkened(0.07 * (k % 3))))
	# la poltroncina di plastica: schienale avvolgente con le punte in alto
	var spalle := PackedVector2Array([Vector2(-1.7, 0), Vector2(-2.3, -2.6), Vector2(-2.25, -4.2), Vector2(-1.1, -3.75), Vector2(0, -3.6), Vector2(1.1, -3.75), Vector2(2.25, -4.2), Vector2(2.3, -2.6), Vector2(1.7, 0)])
	var a := [[F.sagoma(spalle, -0.12, 0.12, 0.05), Transform3D(Basis(Vector3.RIGHT, PI / 2 + 0.2), Vector3(0, 3.6, 1.9)), bianco], _asse(Vector3(4.2, 0.35, 4.2), Vector3(0, 3.6, 0), bianco, Vector3(-0.05, 0, 0))]
	for x in [-1.0, 1.0]:
		a.append(_asse(Vector3(0.5, 0.28, 3.6), Vector3(x * 2.35, 5.4, 0.3), bianco)); a.append(_trave(Vector3(x * 2.35, 5.3, -1.3), Vector3(x * 2.0, 3.6, -1.7), 0.4, bianco))
		a.append(_trave(Vector3(x * 1.9, 3.5, -1.7), Vector3(x * 2.1, 0, -2.1), 0.22, ferro)); a.append(_trave(Vector3(x * 1.9, 3.5, 1.7), Vector3(x * 2.1, 0, 2.3), 0.22, ferro))
	# la sedia di legno bianca, a stecche
	var l := []
	for k in 5: l.append(_asse(Vector3(4.0, 0.25, 0.72), Vector3(0, 3.65, (k - 2) * 0.82), bianco))
	for k in 6: l.append(_asse(Vector3(0.36, 3.5, 0.16), Vector3((k - 2.5) * 0.6, 5.9, 2.2), bianco, Vector3(0.12, 0, 0)))
	l.append(_asse(Vector3(4.2, 0.7, 0.3), Vector3(0, 7.8, 2.45), bianco)); l.append(_asse(Vector3(4.0, 0.4, 0.25), Vector3(0, 4.3, 2.05), bianco))
	for x in [-1.9, 1.9]: l.append(_asse(Vector3(0.4, 3.6, 0.4), Vector3(x, 1.8, -1.8), bianco)); l.append(_trave(Vector3(x, 0, 1.9), Vector3(x, 8.0, 2.45), 0.4, bianco))
	var tavoli := []
	var plastica := []
	var legno := []
	for q in [[-21, -17, 0], [-5, -27, 0], [-24, -34, 0], [10, -37, 0], [-25, 5, 0], [21, -17, 1], [25, -33, 1], [25, 4, 1]]:
		var c := Vector3(q[0], TERRA, q[1])
		tavoli.append(Transform3D(Basis(Vector3.UP, sin(q[0]) * 0.12), c))
		for k in 4:
			var d := Vector3(sin(k * PI / 2 + sin(k * 5.0 + q[0]) * 0.25), 0, cos(k * PI / 2 + sin(k * 5.0 + q[0]) * 0.25))
			(legno if q[2] else plastica).append(Transform3D(Basis(Vector3.UP, atan2(d.x, d.z) + sin(k * 3.0 + q[1]) * 0.2), c + d * (6.0 + sin(k + q[1]) * 0.7)))
	# quelle del nostro tavolo
	for q in [[-6.2, -12.6, PI + 0.1], [-15.4, -5.6, -PI / 2 - 0.2]]: plastica.append(Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], TERRA, q[1])))
	for q in [[6.4, -12.4, PI - 0.15], [15.6, -5.2, PI / 2 + 0.25]]: legno.append(Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], TERRA, q[1])))
	_molti(g, _unisci(t), _colorato(0.55), tavoli); _molti(g, _unisci(a), _colorato(0.4), plastica); _molti(g, _unisci(l), _colorato(0.6), legno)
