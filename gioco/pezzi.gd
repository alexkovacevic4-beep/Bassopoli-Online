extends RefCounted
## Pedine, case, dadi, treno e bicchiere. Le misure sono in caselle, come nel gioco; le pedine guardano verso +x.
const F := preload("res://forme.gd")
const K := Color("#0f2742")
const CARTA := Color("#fffef8")
const GIALLO := Color("#ffd400")
const ROSSO := Color("#e4131f")
static var _mat := {}

static func mat(tipo: String, colore := Color.WHITE) -> StandardMaterial3D:
	var chiave := tipo + colore.to_html()
	if _mat.has(chiave): return _mat[chiave]
	var m := StandardMaterial3D.new()
	m.albedo_color = colore
	match tipo:
		"smalto":
			m.roughness = 0.32; m.clearcoat_enabled = true; m.clearcoat = 1.0; m.clearcoat_roughness = 0.06
		"metallo":
			m.metallic = 1.0; m.roughness = 0.24
		"gomma": m.roughness = 0.85
		"carta": m.roughness = 0.78
		"legno": m.roughness = 0.5
		"dado":
			m.roughness = 0.12; m.clearcoat_enabled = true; m.clearcoat_roughness = 0.03
			m.subsurf_scatter_enabled = true; m.subsurf_scatter_strength = 0.12
		"pelo": m.roughness = 0.6; m.rim_enabled = true; m.rim = 0.35; m.rim_tint = 0.6
		"vetro":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(0.92, 0.97, 1.0, 0.10)
			m.roughness = 0.08; m.metallic_specular = 0.6; m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.rim_enabled = true; m.rim = 0.6
		"bevanda":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(colore, 0.86); m.roughness = 0.05
			m.emission_enabled = true; m.emission = colore; m.emission_energy_multiplier = 0.22
		"ghiaccio":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(0.95, 0.98, 1.0, 0.45); m.roughness = 0.1
		"luce":
			m.emission_enabled = true; m.emission = colore; m.emission_energy_multiplier = 2.6
	_mat[chiave] = m
	return m

static func pezzo(mesh: Mesh, m: Material, pos := Vector3.ZERO, giro := Vector3.ZERO, scala := Vector3.ONE) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh; n.material_override = m
	n.position = pos; n.rotation = giro; n.scale = scala
	return n
static func gruppo(figli: Array) -> Node3D:
	var g := Node3D.new()
	for f in figli: g.add_child(f)
	return g
static func palla(r: float) -> SphereMesh:
	var s := SphereMesh.new(); s.radius = r; s.height = r * 2; s.radial_segments = 40; s.rings = 20
	return s
static func asta(a: Vector3, b: Vector3, r: float, m: Material) -> MeshInstance3D:
	var c := CapsuleMesh.new(); c.radius = r; c.height = a.distance_to(b) + r * 2; c.radial_segments = 14; c.rings = 4
	var n := pezzo(c, m, (a + b) / 2)
	n.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	return n
static func ruota(r: float, largo: float, p: Vector3) -> Node3D:
	return gruppo([pezzo(F.disco(r, largo, r * 0.28), mat("gomma", Color("#17191b")), p, Vector3(PI / 2, 0, 0)), pezzo(F.disco(r * 0.55, largo + 0.012, 0.008), mat("metallo", Color("#d5d9da")), p, Vector3(PI / 2, 0, 0))])

static func _corpo(tipo: String, c: Color) -> Array:
	var s := mat("smalto", c)
	var cromo := mat("metallo", Color("#d5d9da"))
	var nero := mat("gomma", Color("#17191b"))
	var vetro := mat("smalto", Color("#1d2c34"))
	var r := []
	match tipo:
		"trattore":
			r = [pezzo(F.scatola(Vector3(0.36, 0.15, 0.17), 0.045), s, Vector3(0.1, 0.25, 0)), pezzo(F.scatola(Vector3(0.22, 0.1, 0.26), 0.03), s, Vector3(-0.13, 0.22, 0)),
				pezzo(F.scatola(Vector3(0.16, 0.2, 0.19), 0.02), vetro, Vector3(-0.12, 0.38, 0)), pezzo(F.scatola(Vector3(0.24, 0.035, 0.26), 0.016), s, Vector3(-0.12, 0.5, 0)),
				asta(Vector3(0.16, 0.3, 0.05), Vector3(0.16, 0.52, 0.05), 0.014, cromo), pezzo(F.scatola(Vector3(0.02, 0.09, 0.12), 0.008), cromo, Vector3(0.28, 0.25, 0))]
			for z in [-1.0, 1.0]:
				r.append(ruota(0.17, 0.09, Vector3(-0.13, 0.17, z * 0.17))); r.append(ruota(0.095, 0.07, Vector3(0.2, 0.095, z * 0.13)))
				r.append(pezzo(palla(0.02), mat("luce", Color("#ffe2a0")), Vector3(0.285, 0.29, z * 0.05)))
				for x in [-0.2, -0.04]: r.append(asta(Vector3(x, 0.28, z * 0.095), Vector3(x, 0.49, z * 0.095), 0.011, s))
		"panda":
			r = [pezzo(F.scatola(Vector3(0.62, 0.16, 0.3), 0.045), s, Vector3(0, 0.19, 0)), pezzo(F.scatola(Vector3(0.4, 0.17, 0.265), 0.04), vetro, Vector3(-0.06, 0.335, 0)), pezzo(F.scatola(Vector3(0.4, 0.03, 0.27), 0.014), s, Vector3(-0.06, 0.428, 0)),
				pezzo(F.scatola(Vector3(0.03, 0.05, 0.31), 0.012), nero, Vector3(0.31, 0.135, 0)), pezzo(F.scatola(Vector3(0.03, 0.05, 0.31), 0.012), nero, Vector3(-0.31, 0.135, 0)), pezzo(F.disco(0.09, 0.05, 0.02), nero, Vector3(-0.335, 0.25, 0), Vector3(0, 0, PI / 2))]
			for z in [-1.0, 1.0]:
				r.append(asta(Vector3(-0.22, 0.465, z * 0.1), Vector3(0.1, 0.465, z * 0.1), 0.01, cromo)); r.append(pezzo(palla(0.024), mat("luce", Color("#ffe2a0")), Vector3(0.3, 0.215, z * 0.1)))
				for x in [-0.245, -0.06, 0.125]: r.append(asta(Vector3(x, 0.26, z * 0.13), Vector3(x, 0.425, z * 0.13), 0.013, s))
				for x in [-0.19, 0.2]: r.append(ruota(0.092, 0.06, Vector3(x, 0.092, z * 0.135)))
		"nutria":
			var p := mat("pelo", Color("#6e4128"))
			var p2 := mat("pelo", Color("#8f5b39"))
			r = [pezzo(palla(0.2), p, Vector3(-0.05, 0.22, 0), Vector3.ZERO, Vector3(1.3, 0.95, 0.95)), pezzo(palla(0.135), p2, Vector3(0.21, 0.31, 0), Vector3.ZERO, Vector3(1.18, 1, 0.95)), pezzo(palla(0.07), p2, Vector3(0.33, 0.285, 0), Vector3.ZERO, Vector3(1, 0.8, 1)),
				pezzo(palla(0.026), mat("smalto", Color("#1a1210")), Vector3(0.395, 0.31, 0)), pezzo(F.scatola(Vector3(0.022, 0.07, 0.06), 0.008), mat("smalto", Color("#ff8c1a")), Vector3(0.375, 0.225, 0)), asta(Vector3(-0.27, 0.14, 0), Vector3(-0.46, 0.05, 0.1), 0.024, mat("pelo", Color("#4b2c1b")))]
			for z in [-1.0, 1.0]:
				r.append(pezzo(palla(0.042), p, Vector3(0.15, 0.435, z * 0.085))); r.append(pezzo(palla(0.022), mat("smalto", Color("#0b0b0c")), Vector3(0.31, 0.365, z * 0.075)))
				for x in [0.1, -0.16]: r.append(pezzo(F.scatola(Vector3(0.13, 0.05, 0.08), 0.022), mat("pelo", Color("#4b2c1b")), Vector3(x, 0.03, z * 0.12)))
		"bici":
			for x in [-0.22, 0.22]:
				var t := TorusMesh.new(); t.inner_radius = 0.142; t.outer_radius = 0.176; t.rings = 40; t.ring_segments = 12
				r.append(pezzo(t, nero, Vector3(x, 0.176, 0), Vector3(PI / 2, 0, 0)))
				for k in 6: r.append(asta(Vector3(x, 0.176, 0), Vector3(x + cos(k * PI / 3) * 0.15, 0.176 + sin(k * PI / 3) * 0.15, 0), 0.0035, cromo))
			for q in [[-0.22, 0.176, -0.02, 0.17], [-0.02, 0.17, -0.1, 0.42], [-0.02, 0.17, 0.17, 0.38], [-0.22, 0.176, -0.08, 0.36], [-0.09, 0.38, 0.16, 0.41], [0.22, 0.176, 0.15, 0.5]]: r.append(asta(Vector3(q[0], q[1], 0), Vector3(q[2], q[3], 0), 0.015, s))
			r.append(asta(Vector3(0.13, 0.5, -0.12), Vector3(0.13, 0.5, 0.12), 0.013, cromo)); r.append(pezzo(F.scatola(Vector3(0.16, 0.035, 0.085), 0.016), nero, Vector3(-0.11, 0.44, 0))); r.append(pezzo(F.scatola(Vector3(0.15, 0.12, 0.2), 0.014), mat("legno", Color("#b98343")), Vector3(0.28, 0.45, 0)))
		"zanzara":
			r = [pezzo(palla(0.09), s, Vector3(0.05, 0.4, 0), Vector3.ZERO, Vector3(1.1, 1, 0.9)), pezzo(palla(0.075), s, Vector3(-0.16, 0.33, 0), Vector3(0, 0, 0.35), Vector3(2.6, 0.9, 0.9)), pezzo(palla(0.065), mat("smalto", Color("#101418")), Vector3(0.18, 0.42, 0)), asta(Vector3(0.22, 0.4, 0), Vector3(0.42, 0.18, 0), 0.007, cromo)]
			for z in [-1.0, 1.0]:
				r.append(pezzo(palla(0.17), mat("ghiaccio"), Vector3(-0.08, 0.5, z * 0.13), Vector3(z * -0.5, z * 0.7, 0), Vector3(1.35, 0.05, 0.5)))
				for q in [[0.12, 0.2], [0.0, 0.02], [-0.08, -0.2]]:
					var g := Vector3((q[0] + q[1]) / 2, 0.45, z * 0.18)
					r.append(asta(Vector3(q[0], 0.38, z * 0.05), g, 0.008, nero)); r.append(asta(g, Vector3(q[1], 0, z * 0.24), 0.008, nero))
		"spritz": r = [bicchiere()]
	return r

static func pedina(tipo: String, colore: Color) -> Node3D:
	var corpo := gruppo(_corpo(tipo, colore))
	corpo.position.y = 0.095
	return gruppo([pezzo(F.disco(0.31, 0.07, 0.02), mat("metallo", Color("#c9a45c")), Vector3(0, 0.035, 0)), pezzo(F.disco(0.27, 0.03, 0.01), mat("smalto", colore), Vector3(0, 0.08, 0)), corpo])

## Lo spritz: vetro, ghiaccio, arancia e cannuccia. È alto 0,56 come pedina; sul tavolo si ingrandisce.
static func bicchiere() -> Node3D:
	var v := [[0.0001, 0.0], [0.125, 0.0], [0.13, 0.008], [0.06, 0.02], [0.014, 0.045], [0.012, 0.19], [0.03, 0.215], [0.10, 0.25], [0.155, 0.32], [0.172, 0.41], [0.165, 0.50], [0.15, 0.56], [0.146, 0.56], [0.160, 0.50], [0.166, 0.41], [0.149, 0.325], [0.096, 0.258], [0.0001, 0.225]].map(func(p): return Vector2(p[0], p[1]))
	var l := [[0.0001, 0.228], [0.093, 0.26], [0.146, 0.327], [0.162, 0.41], [0.158, 0.475], [0.0001, 0.475]].map(func(p): return Vector2(p[0], p[1]))
	var g := [pezzo(F.tornio(v, 56), mat("vetro")), pezzo(F.tornio(l, 56), mat("bevanda", Color("#ff5a0a"))), asta(Vector3(0.03, 0.27, -0.04), Vector3(-0.12, 0.74, -0.08), 0.009, mat("smalto", K)),
		pezzo(F.disco(0.095, 0.018, 0.005), mat("smalto", Color("#f08a1d")), Vector3(0.15, 0.55, 0), Vector3(PI / 2, 0, 0.3)), pezzo(F.disco(0.08, 0.021, 0.004), mat("carta", Color("#ffc163")), Vector3(0.15, 0.55, 0), Vector3(PI / 2, 0, 0.3))]
	for q in [[-0.05, 0.47, 0.05, 0.4], [0.055, 0.465, 0.045, 1.1], [0.0, 0.455, -0.07, 2.0]]: g.append(pezzo(F.scatola(Vector3.ONE * 0.075, 0.014), mat("ghiaccio"), Vector3(q[0], q[1], q[2]), Vector3(0.4, q[3], 0.2)))
	return gruppo(g)

static func casetta(k: int) -> Node3D:
	var muro := mat("carta", [CARTA, GIALLO, Color("#ff9d6e"), CARTA][k % 4])
	var g := [pezzo(F.scatola(Vector3(0.2, 0.22, 0.27), 0.012), muro, Vector3(0, 0.11, 0)), pezzo(F.tetto(0.225, 0.13, 0.33), mat("smalto", Color("#12a150")), Vector3(0, 0.235, 0)), pezzo(F.scatola(Vector3(0.035, 0.09, 0.035), 0.006), muro, Vector3(0.05, 0.34, -0.06)),
		pezzo(F.scatola(Vector3(0.055, 0.11, 0.012), 0.004), mat("legno", Color("#3c2415")), Vector3(-0.04, 0.055, 0.136)), pezzo(F.scatola(Vector3(0.045, 0.05, 0.01), 0.003), mat("luce", Color("#ffb347")), Vector3(0.045, 0.13, 0.136))]
	return gruppo(g)
## Il timbro di gomma con cui si vende: la base è larga quanto l'impronta, il manico è tornito.
static func timbro() -> Node3D:
	var punti := [Vector2(0.115, 0.0), Vector2(0.10, 0.05), Vector2(0.062, 0.12), Vector2(0.052, 0.22), Vector2(0.066, 0.33), Vector2(0.115, 0.43), Vector2(0.142, 0.52), Vector2(0.128, 0.61), Vector2(0.07, 0.67), Vector2(0.0001, 0.685)]
	var fini: Array = []
	for i in punti.size() - 1:
		for k in 5: fini.append(punti[i].cubic_interpolate(punti[i + 1], punti[maxi(i - 1, 0)], punti[mini(i + 2, punti.size() - 1)], k / 5.0))
	fini.append(punti[-1])
	var noce := mat("smalto", Color("#a4501c"))
	return gruppo([pezzo(F.scatola(Vector3(0.96, 0.05, 0.4), 0.012), mat("gomma", ROSSO), Vector3(0, 0.025, 0)), pezzo(F.scatola(Vector3(1.0, 0.15, 0.44), 0.035), noce, Vector3(0, 0.125, 0)),
		pezzo(F.disco(0.15, 0.035, 0.01), mat("metallo", Color("#e9b949")), Vector3(0, 0.215, 0)), pezzo(F.tornio(fini, 44), mat("smalto", Color("#c1121c")), Vector3(0, 0.23, 0))])
static func capannone() -> Node3D:
	var g := [pezzo(F.scatola(Vector3(0.84, 0.24, 0.3), 0.014), mat("carta", Color("#ffe9dc")), Vector3(0, 0.12, 0))]
	for x in [-0.28, 0.0, 0.28]:
		g.append(pezzo(F.tetto(0.3, 0.13, 0.27, 0.01), mat("smalto", ROSSO), Vector3(x, 0.25, 0), Vector3(0, PI / 2, 0)))
		g.append(pezzo(F.scatola(Vector3(0.18, 0.07, 0.012), 0.004), mat("luce", Color("#ffb347")), Vector3(x, 0.14, 0.151)))
	return gruppo(g)

const VERSI := {3: Vector3.RIGHT, 4: Vector3.LEFT, 2: Vector3.UP, 5: Vector3.DOWN, 1: Vector3.BACK, 6: Vector3.FORWARD}
const PUNTI := {1: [[0, 0]], 2: [[-1, -1], [1, 1]], 3: [[-1, -1], [0, 0], [1, 1]], 4: [[-1, -1], [1, -1], [-1, 1], [1, 1]], 5: [[-1, -1], [1, -1], [0, 0], [-1, 1], [1, 1]], 6: [[-1, -1], [-1, 0], [-1, 1], [1, -1], [1, 0], [1, 1]]}
const LATO := 0.66
static func _facce_dado(b: Node3D) -> void:
	b.add_child(pezzo(F.scatola(Vector3.ONE * LATO, 0.085, 6), mat("dado", Color("#f6efe0"))))
	for n in VERSI:
		var su: Vector3 = VERSI[n]
		var u := su.cross(Vector3.UP if absf(su.y) < 0.5 else Vector3.RIGHT)
		var v := su.cross(u)
		for p in PUNTI[n]:
			var d := pezzo(palla(0.058), mat("smalto", Color("#e4131f") if n == 1 else K), su * (LATO / 2 - 0.004) + (u * p[0] + v * p[1]) * 0.17)
			d.quaternion = Quaternion(Vector3.UP, su) if su != Vector3.DOWN else Quaternion(Vector3.RIGHT, PI)
			d.scale = Vector3(1, 0.16, 1)
			b.add_child(d)

## Il dado che si vede nel gioco: il figlio 0 si può girare per scegliere la faccia che resta sopra.
static func dado_finto() -> Node3D:
	var dentro := Node3D.new()
	_facce_dado(dentro)
	return gruppo([dentro])
## Rotazione che porta la faccia `voglio` dove nel lancio registrato finisce la faccia `esce`.
static func giro_faccia(voglio: int, esce: int) -> Quaternion:
	if voglio == esce: return Quaternion.IDENTITY
	if voglio + esce == 7: return Quaternion(VERSI[1] if absf(VERSI[voglio].z) < 0.5 else VERSI[3], PI)
	return Quaternion(VERSI[voglio], VERSI[esce])
## Il dado con la fisica: serve solo a registrare i lanci.
static func dado() -> RigidBody3D:
	var b := RigidBody3D.new()
	_facce_dado(b)
	var c := CollisionShape3D.new()
	var f := BoxShape3D.new(); f.size = Vector3.ONE * LATO
	c.shape = f; b.add_child(c)
	b.mass = 1.0; b.continuous_cd = true
	var pm := PhysicsMaterial.new(); pm.bounce = 0.38; pm.friction = 0.55
	b.physics_material_override = pm
	b.angular_damp = 0.4
	return b
static func letto(d: Node3D) -> int:
	var meglio := 1
	for n in VERSI:
		if (d.global_basis * VERSI[n]).y > (d.global_basis * VERSI[meglio]).y: meglio = n
	return meglio

static func carrozze() -> Array:
	var rosso := mat("smalto", ROSSO)
	var nero := mat("smalto", Color("#14181a"))
	var ottone := mat("metallo", Color("#d8ae55"))
	var loco := [pezzo(F.scatola(Vector3(0.48, 0.05, 0.19), 0.012), nero, Vector3(0, 0.085, 0)), pezzo(F.disco(0.085, 0.28, 0.02), rosso, Vector3(0.09, 0.2, 0), Vector3(0, 0, PI / 2)), pezzo(F.scatola(Vector3(0.17, 0.22, 0.2), 0.015), rosso, Vector3(-0.13, 0.22, 0)), pezzo(F.scatola(Vector3(0.21, 0.025, 0.24), 0.01), nero, Vector3(-0.13, 0.34, 0)),
		pezzo(F.scatola(Vector3(0.08, 0.075, 0.208), 0.006), mat("luce", Color("#ffb347")), Vector3(-0.13, 0.265, 0)), pezzo(F.tornio([Vector2(0.0001, 0), Vector2(0.026, 0), Vector2(0.024, 0.08), Vector2(0.042, 0.12), Vector2(0.034, 0.12), Vector2(0.0001, 0.1)], 24), nero, Vector3(0.17, 0.27, 0)), pezzo(palla(0.036), ottone, Vector3(0.05, 0.285, 0)), pezzo(palla(0.024), mat("luce", Color("#ffe2a0")), Vector3(0.235, 0.21, 0))]
	for x in [0.0, 0.16]: loco.append(pezzo(F.disco(0.0875, 0.012, 0.003), ottone, Vector3(x, 0.2, 0), Vector3(0, 0, PI / 2)))
	for x in [-0.15, 0.02, 0.16]:
		for z in [-1.0, 1.0]: loco.append(ruota(0.048, 0.025, Vector3(x, 0.048, z * 0.095)))
	var tutte := [gruppo(loco)]
	for k in 2:
		var v := [pezzo(F.scatola(Vector3(0.47, 0.19, 0.2), 0.02), mat("smalto", Color("#efe6cf")), Vector3(0, 0.185, 0)), pezzo(F.scatola(Vector3(0.475, 0.07, 0.205), 0.02), mat("smalto", Color("#138a42")), Vector3(0, 0.125, 0)), pezzo(F.scatola(Vector3(0.49, 0.045, 0.22), 0.022), mat("smalto", Color("#138a42")), Vector3(0, 0.29, 0))]
		for x in [-0.15, 0.0, 0.15]: v.append(pezzo(F.scatola(Vector3(0.085, 0.07, 0.206), 0.006), mat("luce", Color("#ffb347")), Vector3(x, 0.215, 0)))
		for x in [-0.15, 0.15]:
			for z in [-1.0, 1.0]: v.append(ruota(0.045, 0.025, Vector3(x, 0.045, z * 0.095)))
		tutte.append(gruppo(v))
	return tutte
