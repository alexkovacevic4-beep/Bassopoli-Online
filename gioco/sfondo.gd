extends RefCounted
## Quello che sta intorno al tabellone: il tavolo rotondo dell'osteria con la tovaglia a quadri, e il giardino dietro.
## Tutto ciò che è a terra sta sullo strato 2 e ha un sole suo, così la luce del tabellone non cambia.
const F := preload("res://forme.gd")
const P := preload("res://pezzi.gd")
const PIANO := -0.42 # dove poggia il tabellone
const RAGGIO := 13.6
const TERRA := -6.6
const GIARDINO := 2

static func crea(plastico: Node3D) -> Node3D:
	var g := Node3D.new(); g.name = "Sfondo"
	_tavolo(g); _apparecchia(g)
	var fuori := Node3D.new(); g.add_child(fuori)
	_prato(fuori); _staccionata(fuori); _alberi(fuori, plastico); _sedie(fuori)
	for n in fuori.find_children("*", "GeometryInstance3D", true, false): n.layers = GIARDINO; n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var sole := DirectionalLight3D.new(); sole.name = "Sole"; sole.light_color = Color("#fff0cf"); sole.light_energy = 1.5; sole.light_cull_mask = GIARDINO; sole.light_specular = 0.2
	sole.rotation = Vector3(-0.85, 0.65, 0); sole.shadow_enabled = true; sole.directional_shadow_max_distance = 90; sole.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	g.add_child(sole)
	var riflesso := DirectionalLight3D.new(); riflesso.light_color = Color("#dcecff"); riflesso.light_energy = 0.45; riflesso.light_cull_mask = GIARDINO; riflesso.light_specular = 0.0 # schiarisce le ombre
	riflesso.rotation = Vector3(-0.25, -0.4, 0); g.add_child(riflesso)
	return g

static func _sfumato(nome: String) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://%s.gdshader" % nome); return m
static func _colorato(ruvido := 0.8) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = ruvido; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m

static func _tavolo(g: Node3D) -> void:
	g.add_child(P.pezzo(F.disco(RAGGIO, 0.7, 0.16, 160), _sfumato("legno"), Vector3(0, PIANO - 0.35, 0)))
	var tela := P.pezzo(F.scatola(Vector3(14.2, 0.02, 14.2), 0.008, 2), _sfumato("tovaglia"), Vector3(0, PIANO + 0.004, 0)); g.add_child(tela)
	g.add_child(P.pezzo(F.tornio([Vector2(1.2, 0), Vector2(0.7, 1.2), Vector2(1.5, 5.6)], 24), P.mat("legno", Color("#4a2814")), Vector3(0, TERRA, 0)))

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
	var vino := P.gruppo(P._corpo("vino")); vino.position = Vector3(-4.6, PIANO, -9.3); vino.rotation.y = 0.6; vino.scale = Vector3.ONE * 5.2; g.add_child(vino)
	# le olive
	var o := P.gruppo([P.pezzo(F.tornio([Vector2(0.0001, 0), Vector2(0.45, 0), Vector2(0.85, 0.45), Vector2(0.8, 0.46), Vector2(0.42, 0.08), Vector2(0.0001, 0.08)], 40), P.mat("smalto", Color("#2f6fb0")))])
	for k in 22: var a := k * 2.4; o.add_child(P.pezzo(P.palla(0.13), P.mat("smalto", Color("#8a9a2f") if k % 3 else Color("#3d2a3a")), Vector3(cos(a) * 0.11 * sqrt(k), 0.34 + (0.12 if k < 8 else 0.0), sin(a) * 0.11 * sqrt(k)), Vector3.ZERO, Vector3(1.2, 1, 1)))
	o.position = Vector3(-10.6, PIANO, 3.6); g.add_child(o)

# ---------- fuori ----------

static func _molti(g: Node3D, mesh: Mesh, m: Material, dove: Array, ombra := true) -> void: # dove: [Transform3D, Color]
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = mesh; mm.instance_count = dove.size()
	for k in dove.size(): mm.set_instance_transform(k, dove[k][0]); mm.set_instance_color(k, dove[k][1])
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = m
	if not ombra: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(n)
static func _petali(lame: Array) -> ArrayMesh: # triangolini [a, b, c, colore sotto, colore in punta]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	for l in lame: # tutte e due le facce, con la luce sempre dall'alto: così l'erba non ha lati neri
		v.append_array([l[0], l[1], l[2], l[1], l[0], l[2]]); c.append_array([l[3], l[3], l[4], l[3], l[3], l[4]])
		for k in 6: n.append(Vector3.UP)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
static func _prato(g: Node3D) -> void:
	var r := RandomNumberGenerator.new(); r.seed = 11
	var p := PlaneMesh.new(); p.size = Vector2(220, 220)
	g.add_child(P.pezzo(p, _sfumato("prato"), Vector3(0, TERRA, 0)))
	var lame := []
	for k in 9:
		var a := k * 2.4
		var b := Vector3(cos(a), 0, sin(a)) * 0.05 * k
		var l := Vector3(-sin(a), 0, cos(a)) * 0.07
		lame.append([b - l, b + l, b * 2.0 + Vector3(0, 0.75 + (k % 4) * 0.2, 0), Color(0.8, 0.8, 0.8), Color.WHITE])
	var ciuffi := []
	var fiori := []
	for k in 9500:
		var a := r.randf() * TAU
		var d := 12.0 + 24.0 * sqrt(r.randf())
		var q := Vector3(cos(a) * d, TERRA, sin(a) * d)
		if q.z < -27.0: continue
		var b := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.8, 1.5))
		if k % 9: ciuffi.append([Transform3D(b, q), [Color("#6fae3a"), Color("#86c04a"), Color("#5a9a34"), Color("#9ccb55")][k % 4]])
		else: fiori.append([Transform3D(b, q), [Color("#ff4a2e"), Color("#ffffff"), Color("#ffd93b"), Color("#ffffff"), Color("#c98bff")][r.randi() % 5]])
	var erba := _colorato(0.9); erba.cull_mode = BaseMaterial3D.CULL_BACK
	_molti(g, _petali(lame), erba, ciuffi, false)
	var fiore := []
	for k in 6: var a := k * PI / 3; fiore.append([Vector3(0, 0.85, 0), Vector3(cos(a), 0, sin(a)) * 0.24 + Vector3(0, 0.93, 0), Vector3(cos(a + 0.9), 0, sin(a + 0.9)) * 0.24 + Vector3(0, 0.93, 0), Color.WHITE, Color.WHITE])
	_molti(g, _petali(fiore), erba, fiori, false)
static func _staccionata(g: Node3D) -> void:
	var assi := []
	var lunghe := []
	for q in [[Vector3(-46, TERRA, -28), Vector3(46, TERRA, -28)], [Vector3(-46, TERRA, -28), Vector3(-46, TERRA, 50)], [Vector3(46, TERRA, -28), Vector3(46, TERRA, 50)]]:
		var d: Vector3 = (q[1] - q[0]).normalized()
		var l: float = q[0].distance_to(q[1])
		var b := Basis(d, Vector3.UP, d.cross(Vector3.UP))
		for k in int(l / 1.7): assi.append([Transform3D(b, q[0] + d * (k + 0.5) * 1.7 + Vector3(0, 2.5 + sin(k * 7.7) * 0.06, 0)), Color("#fbf6ea").darkened(0.05 * (k % 3))])
		for y in [1.5, 3.7]: lunghe.append([Transform3D(b.scaled_local(Vector3(l, 1, 1)), (q[0] + q[1]) / 2 + Vector3(0, y, 0) - b.z * 0.2), Color("#efe6d2")])
	var m := _colorato(0.7)
	var punta := PackedVector2Array([Vector2(-0.5, 2.5), Vector2(-0.5, -1.9), Vector2(0, -2.6), Vector2(0.5, -1.9), Vector2(0.5, 2.5)])
	for a in assi: a[0] = a[0].rotated_local(Vector3.RIGHT, PI / 2)
	_molti(g, F.sagoma(punta, -0.09, 0.09, 0.03), m, assi); _molti(g, F.scatola(Vector3(1, 0.4, 0.16), 0.02, 1), m, lunghe)
static func _alberi(g: Node3D, plastico: Node3D) -> void: # gli stessi del plastico, ma grandi
	var r := RandomNumberGenerator.new(); r.seed = 4
	var tondi := []
	var alti := []
	for k in 46:
		var x := -80.0 + k * 3.5 + r.randf_range(-1, 1)
		tondi.append([Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(7, 11)), Vector3(x, TERRA, r.randf_range(-52, -40))), [Color("#4f9e3a"), Color("#6bb345"), Color("#3f8a3c"), Color("#f0a92e"), Color("#86bf4a")][r.randi() % 5]])
		if k % 3 == 0: alti.append([Transform3D(Basis.from_scale(Vector3.ONE * r.randf_range(7, 9)), Vector3(x, TERRA, -60)), Color("#3f8a3c")])
	for k in 40: # i cespugli contro la staccionata
		var s: float = [-1.0, 1.0][k % 2]
		tondi.append([Transform3D(Basis(Vector3.UP, k).scaled(Vector3.ONE * r.randf_range(2.6, 4.2)), Vector3(-44 + k * 2.3, TERRA - 1.2, -25.5) if k < 28 else Vector3(s * 43, TERRA - 1.2, -20 + (k - 28) * 5)), [Color("#58a84a"), Color("#6bb345"), Color("#e86a8a"), Color("#f7f0f2")][r.randi() % 4]])
	var m := _colorato(0.9)
	_molti(g, plastico.get_node("Alberi_tondo0").multimesh.mesh, m, tondi); _molti(g, plastico.get_node("Alberi_pioppo0").multimesh.mesh, m, alti)
static func _sedie(g: Node3D) -> void: # impagliate, come in osteria
	var legno := P.mat("legno", Color("#8a4f25"))
	var paglia := P.mat("carta", Color("#b98d45"))
	for q in [0.62, 2.5, -2.55, -0.55]:
		var s := P.gruppo([P.pezzo(F.scatola(Vector3(4.6, 0.35, 4.4), 0.15), paglia, Vector3(0, 3.6, 0))])
		for x in [-2.1, 2.1]: s.add_child(P.asta(Vector3(x, 0, -2), Vector3(x, 3.6, -2), 0.2, legno)); s.add_child(P.asta(Vector3(x, 0, 2.1), Vector3(x * 0.96, 7.6, 2.7), 0.2, legno))
		for y in [4.9, 5.9, 6.9]: s.add_child(P.pezzo(F.scatola(Vector3(4.0, 0.55, 0.16), 0.07), legno, Vector3(0, y, 2.42 + (y - 4.9) * 0.08)))
		for k in 9: s.add_child(P.pezzo(F.scatola(Vector3(0.03, 0.02, 4.2), 0.005, 1), P.mat("carta", Color("#8f6a30")), Vector3((k - 4) * 0.48, 3.79, 0)))
		s.position = Vector3(cos(q), 0, -sin(q)) * (RAGGIO + 1.2) + Vector3(0, TERRA, 0); s.rotation.y = q + PI / 2; g.add_child(s)
