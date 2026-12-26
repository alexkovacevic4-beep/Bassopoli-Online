extends Node3D
## Costruisce il plastico della Bassa al centro del tabellone e lo salva già pronto (dati/plastico.scn e dati/terra.webp).
## Serve una finestra, perché il terreno si dipinge con la scheda video:
##   godot --path gioco res://strumenti/plastico.tscn     e poi     godot --headless --path gioco --import
## Le misure sono in caselle: x verso destra, z verso chi guarda, il plastico va da -4,46 a 4,46.
const F := preload("res://forme.gd")
const P := preload("res://pezzi.gd")
const M := preload("res://monumenti.gd")
const META := 4.46
const N := 280 # quadretti del terreno per lato
const SUOLO := 0.17
const ACQUA := 0.07
const PIXEL := 2048

# ---------- la mappa ----------

const ADIGE := [[-4.8, 1.5, 0.42], [-3.9, 1.7, 0.42], [-3.0, 2.2, 0.46], [-2.1, 2.75, 0.55], [-1.1, 2.85, 0.72], [-0.2, 2.45, 0.6], [0.6, 2.1, 0.5], [1.5, 2.1, 0.48], [2.4, 2.55, 0.5], [3.2, 3.15, 0.55], [3.9, 3.45, 0.65], [4.8, 3.6, 0.8]]
const CANALE := [[-0.1, -4.8, 0.08], [-0.2, -3.8, 0.085], [-0.15, -2.9, 0.08], [-0.35, -2.1, 0.08], [-0.55, -1.3, 0.08], [-0.75, -0.4, 0.08], [-0.6, 0.5, 0.08], [-0.55, 1.3, 0.09], [-0.3, 2.3, 0.12]]
const LAGO := [2.12, -1.08, 0.25]
const ISOLA := [-1.15, 2.92, 0.36, 0.15]
const COLLI := [[1.15, -2.95, 1.0, 0.72], [2.15, -2.8, 1.25, 1.15], [3.25, -2.85, 1.05, 0.8], [1.5, -2.2, 0.75, 0.42], [2.75, -2.2, 0.8, 0.45], [-1.5, -3.15, 0.95, 0.68], [-2.4, -3.35, 0.85, 0.5], [-0.95, -2.7, 0.65, 0.3], [-3.75, -3.3, 0.72, 0.38], [3.05, -0.95, 0.62, 0.72]]
const BINARI := [[-4.05, 2.6], [-4.05, 1.7], [-4.0, 1.0], [-3.6, 0.66], [-2.6, 0.6], [-1.5, 0.55], [-0.5, 0.38], [0.4, 0.42], [1.4, 0.48], [2.4, 0.28], [3.3, 0.24], [3.9, 0.6], [4.02, 1.3], [3.75, 2.4], [3.25, 3.15], [2.75, 3.8], [2.0, 4.12], [0.9, 3.98], [-0.4, 3.95], [-1.6, 4.1], [-2.8, 3.95], [-3.7, 3.45]]
const STRADE := [
	[[-4.6, -0.45], [-3.1, -0.45], [-2.3, -0.42], [-1.9, -0.1], [-1.0, 0.0], [-0.3, -0.12], [0.6, -0.25], [1.5, -0.35], [2.4, -0.32], [3.4, -0.25], [4.6, -0.9]],
	[[0.6, -0.25], [0.75, 0.5], [0.8, 1.15], [0.35, 1.45], [0.05, 1.65], [0.27, 2.2], [0.5, 2.75], [0.25, 3.4], [0.1, 4.6]],
	[[0.25, 3.45], [1.2, 3.68], [2.3, 3.62]],
	[[-1.9, -0.1], [-1.95, 0.6], [-1.95, 1.55], [-0.9, 1.3], [0.05, 1.65]],
	[[-1.95, 1.55], [-2.8, 1.62], [-3.7, 1.22]],
	[[-2.3, -0.42], [-2.52, -1.1], [-2.6, -1.9], [-2.4, -2.5], [-2.75, -3.05], [-3.3, -2.95]],
	[[-2.6, -1.8], [-1.5, -1.76], [-0.8, -1.8], [0.3, -1.7], [0.8, -1.1], [0.6, -0.25]],
	[[1.5, -0.35], [1.4, -1.1], [2.0, -1.6], [2.6, -1.72], [3.4, -1.65], [4.6, -1.35]],
	[[0.76, 0.75], [1.9, 0.84], [2.9, 0.72], [3.35, 0.2], [3.4, -0.25]]]
const STERRATE := [[[-1.5, 3.76], [-2.5, 3.6], [-3.3, 3.1], [-3.55, 2.5]], [[-3.1, -1.1], [-3.6, -1.7], [-3.4, -2.5], [-3.0, -3.0]], [[2.0, -1.6], [2.1, -2.1], [2.7, -2.5], [3.3, -2.3]]]
## casella: [x, z, giro, scala, raggio spianato]
const POSTI := {29: [-3.75, -3.3, 0.3, 0.8, 0.3], 26: [-0.5, -3.45, PI / 2, 0.8, 0.34], 18: [-1.05, -2.62, 0.15, 0.85, 0.36], 13: [-3.0, -2.68, 0.15, 0.85, 0.36], 14: [-1.85, -2.2, -0.1, 0.8, 0.34], 11: [-3.85, -2.35, 0.2, 0.8, 0.34], 19: [-3.15, -1.7, 0.1, 0.8, 0.36], 27: [-2.02, -1.3, 0.05, 0.85, 0.36], 16: [-1.2, -1.28, -0.05, 0.85, 0.38],
	31: [-3.1, 0.06, 0.0, 0.8, 0.25], 5: [-2.95, 0.36, 0.0, 0.72, 0.3], 23: [-1.4, -0.5, 0.1, 0.9, 0.36], 34: [0.15, -0.95, 0.0, 0.95, 0.42], 15: [0.25, 0.17, 0.02, 0.72, 0.3], 37: [1.5, -2.15, 0.0, 0.9, 0.24], 39: [2.72, -2.12, 0.0, 0.62, 0.26], 32: [3.05, -0.95, 0.0, 0.85, 0.17], 25: [2.4, 0.02, -0.12, 0.72, 0.3], 24: [3.95, -1.95, -0.25, 0.8, 0.34],
	21: [1.5, 1.25, 0.1, 0.95, 0.36], 35: [3.72, 1.38, PI / 2 + 0.05, 0.72, 0.3], 20: [0.42, 1.22, 0.3, 0.42, 0.14], 8: [-3.3, 1.08, 0.0, 0.8, 0.36], 6: [-2.45, 1.12, 0.0, 0.8, 0.36], 9: [-1.42, 1.03, 0.0, 0.8, 0.36], 3: [-1.35, 1.72, 0.2, 0.85, 0.3], 1: [-0.62, 2.62, -0.5, 0.6, 0.0], 38: [1.28, 1.62, 0.0, 0.8, 0.0], 30: [2.5, 1.18, 0.0, 0.8, 0.32], 12: [2.95, 2.12, PI / 2 + 0.1, 1.0, 0.16], 28: [4.02, -0.42, 0.0, 0.9, 0.24], 4: [1.32, 0.8, 0.08, 0.26, 0.0]}
## paese: [x, z, raggio, quante case, quanto alte al centro]
const BORGHI := [[-3.1, -0.45, 0.62, 62, 1.0], [0.35, -0.5, 1.05, 120, 1.35], [2.95, -0.55, 0.85, 62, 1.1], [1.45, 0.95, 0.7, 26, 0.8], [2.35, 0.9, 0.6, 16, 0.7], [-1.45, -0.35, 0.65, 24, 0.7], [-2.0, -1.45, 0.6, 18, 0.7], [-1.1, -1.4, 0.55, 12, 0.6], [-3.1, -1.8, 0.6, 14, 0.6], [-2.9, -2.8, 0.55, 12, 0.6], [-3.7, -3.4, 0.55, 12, 0.5], [2.6, -1.95, 0.6, 22, 0.6], [1.3, -1.85, 0.5, 9, 0.5], [3.9, -1.6, 0.5, 16, 0.6],
	[-1.5, 1.45, 0.65, 20, 0.7], [-2.9, 1.35, 0.7, 20, 0.6], [0.1, 1.15, 0.55, 26, 0.9], [3.5, 1.7, 0.55, 14, 0.6], [0.1, 3.3, 0.55, 14, 0.6], [-2.75, 3.3, 0.45, 7, 0.5], [-0.5, -3.0, 0.5, 8, 0.4]]
const PRATI := [Color("#8fc256"), Color("#a9cf5f"), Color("#e6c65c"), Color("#d9b04c"), Color("#7fb648"), Color("#b98a58"), Color("#6ea43f"), Color("#c9d46a")]

var caso := RandomNumberGenerator.new()
var rumore := FastNoiseLite.new()
var adige: Array
var canale: Array
var binari: Array
var strade: Array
var sterrate: Array
var quote := PackedFloat32Array()
var rive := PackedFloat32Array()
var occupati := [] # [x, z, raggio]
var radice := Node3D.new()

## Curva morbida che passa per tutti i punti; il terzo numero, se c'è, è la mezza larghezza.
func _curva(punti: Array, chiusa := false, fitta := 0.05) -> Array:
	var r := []
	var n := punti.size()
	for i in (n if chiusa else n - 1):
		var q := func(k: int): var e = punti[posmod(k, n) if chiusa else clampi(k, 0, n - 1)]; return Vector3(e[0], e[1], e[2] if e.size() > 2 else 0.0)
		var a: Vector3 = q.call(i)
		var b: Vector3 = q.call(i + 1)
		var passi := maxi(1, roundi(Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y)) / fitta))
		for k in passi: r.append(a.cubic_interpolate(b, q.call(i - 1), q.call(i + 2), float(k) / passi))
	if chiusa: r.append(r[0])
	else: var e = punti[-1]; r.append(Vector3(e[0], e[1], e[2] if e.size() > 2 else 0.0))
	return r
## Distanza dal bordo di una curva: negativa quando ci si è dentro.
func _da(p: Vector2, c: Array, basta := INF) -> float:
	var m := INF
	for i in c.size() - 1:
		var a := Vector2(c[i].x, c[i].y)
		if absf(a.x - p.x) > basta or absf(a.y - p.y) > basta: continue
		var ab := Vector2(c[i + 1].x, c[i + 1].y) - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0, 1)
		m = minf(m, p.distance_to(a + ab * t) - lerpf(c[i].z, c[i + 1].z, t))
	return m
func _da_acqua(p: Vector2) -> float:
	var d := minf(_da(p, adige), _da(p, canale))
	d = minf(d, p.distance_to(Vector2(LAGO[0], LAGO[1])) - LAGO[2])
	d += rumore.get_noise_2d(p.x * 90, p.y * 90) * 0.05
	var i := (p - Vector2(ISOLA[0], ISOLA[1])) / Vector2(ISOLA[2], ISOLA[3])
	return maxf(d, (1.0 - i.length()) * ISOLA[3])
func _colle(p: Vector2) -> float:
	var s := 0.0
	for c: Array in COLLI:
		var t: float = p.distance_to(Vector2(c[0], c[1])) / c[2]
		if t < 1.0: s += pow(c[3] * pow(1.0 - t * t, 1.7), 3.0)
	var h := pow(s, 1.0 / 3.0)
	return h * (1.0 + rumore.get_noise_2d(p.x * 45 + 300, p.y * 45) * 0.28)
func _griglia(v: PackedFloat32Array, x: float, z: float) -> float:
	var a := clampf((x + META) / (2 * META) * N, 0, N - 0.001)
	var b := clampf((z + META) / (2 * META) * N, 0, N - 0.001)
	var i := int(a)
	var j := int(b)
	return lerpf(lerpf(v[j * (N + 1) + i], v[j * (N + 1) + i + 1], a - i), lerpf(v[(j + 1) * (N + 1) + i], v[(j + 1) * (N + 1) + i + 1], a - i), b - j)
func alto(x: float, z: float) -> float: return _griglia(quote, x, z)
func riva(x: float, z: float) -> float: return _griglia(rive, x, z)

func _ready() -> void:
	var inizio := Time.get_ticks_msec()
	caso.seed = 20261226; rumore.seed = 7; rumore.frequency = 0.02; rumore.fractal_octaves = 3
	adige = _curva(ADIGE); canale = _curva(CANALE); binari = _curva(BINARI, true)
	strade = STRADE.map(func(s): return _curva(s)); sterrate = STERRATE.map(func(s): return _curva(s))
	radice.name = "Plastico"; add_child(radice)
	_quote(); print("quote ", Time.get_ticks_msec() - inizio)
	for i in POSTI: if i != 4: occupati.append([POSTI[i][0], POSTI[i][1], 0.4 * POSTI[i][3]])
	_terreno(); _acqua(); _ferrovia(); _ponti(); _mura(); _luna_park(); _campagna()
	_monumenti(); _case(); _auto(); _scritta(); _alberi()
	print("solidi ", Time.get_ticks_msec() - inizio)
	await _dipingi()
	_salva(); print("fatto in ", Time.get_ticks_msec() - inizio)
	get_tree().quit()

func _quote() -> void:
	quote.resize((N + 1) * (N + 1)); rive.resize(quote.size())
	var piani := []
	for i in POSTI: if POSTI[i][4] > 0: var q: Array = POSTI[i]; piani.append([Vector2(q[0], q[1]), q[4], _colle(Vector2(q[0], q[1]))])
	for j in N + 1:
		for i in N + 1:
			var p := Vector2(i, j) / N * 2 * META - Vector2(META, META)
			var d := _da_acqua(p)
			var h := _colle(p)
			for q in piani:
				var l := p.distance_to(q[0])
				if l < q[1] * 1.5: h = lerpf(q[2], h, smoothstep(q[1] * 0.85, q[1] * 1.5, l))
			h += rumore.get_noise_2d(p.x * 30, p.y * 30 + 90) * 0.012
			h += 0.045 * smoothstep(0.05, 0.12, d) * smoothstep(0.26, 0.17, d) * smoothstep(0.35, 0.1, _da(p, adige, 0.9)) # l'argine
			var b := _da(p, binari, 0.4)
			h = lerpf(0.045, h, smoothstep(0.1, 0.2, b)) # il rilevato della ferrovia
			var fondo := smoothstep(-META, -3.85, p.y) # in fondo si abbassa, per non coprire le caselle
			h = lerpf(-0.075, h, fondo)
			var y := lerpf(0.012, SUOLO + h, smoothstep(-0.07, 0.05, d))
			quote[j * (N + 1) + i] = y; rive[j * (N + 1) + i] = d

# ---------- solidi piccoli, tutti in un pezzo solo con i colori nei vertici ----------

class Massa:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var k := PackedInt32Array()
	func faccia(p: Array, norma: Vector3, col: Color) -> void:
		var b := v.size()
		if (p[1] - p[0]).cross(p[2] - p[0]).dot(norma) > 0: p.reverse()
		for q in p: v.append(q); n.append(norma); c.append(col)
		for i in range(1, p.size() - 1): k.append_array([b, b + i, b + i + 1])
	## Scatola con la base in t.origin; sotto è un po' più scura, come se ci fosse ombra.
	func scatola(t: Transform3D, m: Vector3, col: Color, cima = null) -> void:
		var a := m * 0.5
		for q in [[Vector3.RIGHT, Vector3.BACK, a.x, a.z], [Vector3.LEFT, Vector3.BACK, a.x, a.z], [Vector3.BACK, Vector3.RIGHT, a.z, a.x], [Vector3.FORWARD, Vector3.RIGHT, a.z, a.x]]:
			var f: Vector3 = q[0] * q[2]
			var l: Vector3 = q[1] * q[3]
			faccia([t * (f - l), t * (f + l), t * (f + l + Vector3(0, m.y, 0)), t * (f - l + Vector3(0, m.y, 0))], (t.basis * q[0]).normalized(), col)
		faccia([t * Vector3(-a.x, m.y, -a.z), t * Vector3(a.x, m.y, -a.z), t * Vector3(a.x, m.y, a.z), t * Vector3(-a.x, m.y, a.z)], (t.basis * Vector3.UP).normalized(), col if cima == null else cima)
	## Tetto a due falde con il colmo lungo x e un po' di gronda.
	func tetto(t: Transform3D, x: float, y: float, z: float, col: Color, frontone: Color) -> void:
		var s := 0.012
		for v2 in [-1.0, 1.0]:
			var g := Vector3(0, z / 2, y * v2).normalized()
			faccia([t * Vector3(-x / 2, 0, v2 * z / 2), t * Vector3(x / 2, 0, v2 * z / 2), t * Vector3(x / 2, y, 0), t * Vector3(-x / 2, y, 0)], (t.basis * g).normalized(), col)
			faccia([t * Vector3(-x / 2, 0, v2 * z / 2), t * Vector3(x / 2, 0, v2 * z / 2), t * Vector3(x / 2, -s, v2 * z / 2), t * Vector3(-x / 2, -s, v2 * z / 2)], (t.basis * Vector3(0, 0, v2)).normalized(), col.darkened(0.25))
			faccia([t * Vector3(v2 * (x / 2 - 0.008), -s, -z / 2), t * Vector3(v2 * (x / 2 - 0.008), -s, z / 2), t * Vector3(v2 * (x / 2 - 0.008), y - 0.004, 0)], (t.basis * Vector3(v2, 0, 0)).normalized(), frontone)
	func trave(a: Vector3, b: Vector3, largo: float, col: Color) -> void:
		var d := (b - a).normalized()
		var l := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized()
		var su := l.cross(d)
		scatola(Transform3D(Basis(l, d, su), a), Vector3(largo, a.distance_to(b), largo), col)
	## Cilindro, o cono se r2 è diverso.
	func tubo(p: Vector3, r: float, h: float, col: Color, r2 := -1.0, lati := 10) -> void:
		if r2 < 0: r2 = r
		for i in lati:
			var a := Vector3(cos(TAU * i / lati), 0, sin(TAU * i / lati))
			var b := Vector3(cos(TAU * (i + 1) / lati), 0, sin(TAU * (i + 1) / lati))
			faccia([p + a * r, p + b * r, p + b * r2 + Vector3(0, h, 0), p + a * r2 + Vector3(0, h, 0)], ((a + b) / 2 + Vector3(0, (r - r2) / h, 0)).normalized(), col)
			if r2 > 0.002: faccia([p + Vector3(0, h, 0), p + a * r2 + Vector3(0, h, 0), p + b * r2 + Vector3(0, h, 0)], Vector3.UP, col.lightened(0.08))
	func mesh() -> ArrayMesh:
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = k
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m

var _dipinto: StandardMaterial3D
func dipinto() -> StandardMaterial3D: # prende il colore dai vertici
	if _dipinto == null: _dipinto = StandardMaterial3D.new(); _dipinto.vertex_color_use_as_albedo = true; _dipinto.vertex_color_is_srgb = true; _dipinto.roughness = 0.75; _dipinto.metallic_specular = 0.3
	return _dipinto
func _posa(m: Massa, nome: String) -> void:
	var p := P.pezzo(m.mesh(), dipinto()); p.name = nome; radice.add_child(p); print(nome, " ", m.k.size() / 3, " triangoli")
func _qui(x: float, z: float, giro := 0.0, y := INF) -> Transform3D: return Transform3D(Basis(Vector3.UP, giro), Vector3(x, alto(x, z) if y == INF else y, z))

# ---------- terreno, acqua, ferrovia ----------

func _terreno() -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var k := PackedInt32Array()
	var l := N + 1
	var passo := 2 * META / N
	for j in l:
		for i in l:
			v.append(Vector3(i * passo - META, quote[j * l + i], j * passo - META)); uv.append(Vector2(i, j) / N)
			n.append(Vector3(quote[j * l + maxi(i - 1, 0)] - quote[j * l + mini(i + 1, N)], 2 * passo, quote[maxi(j - 1, 0) * l + i] - quote[mini(j + 1, N) * l + i]).normalized())
	for j in N:
		for i in N:
			var a := j * l + i
			k.append_array([a, a + 1, a + l + 1, a, a + l + 1, a + l])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = k
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var t := P.pezzo(m, StandardMaterial3D.new()); t.name = "Terreno"; radice.add_child(t)
	# lo spessore che si vede di lato: terra, e una cornice scura che contiene l'acqua
	var b := Massa.new()
	for i in N:
		for q in [[i, 0, i + 1, 0, Vector3.FORWARD], [i, N, i + 1, N, Vector3.BACK], [0, i, 0, i + 1, Vector3.LEFT], [N, i, N, i + 1, Vector3.RIGHT]]:
			var a: Vector3 = v[q[1] * l + q[0]]
			var c: Vector3 = v[q[3] * l + q[2]]
			b.faccia([a, c, Vector3(c.x, 0, c.z), Vector3(a.x, 0, a.z)], q[4], Color("#7a5534"))
	for s in [-1.0, 1.0]:
		b.scatola(Transform3D(Basis.IDENTITY, Vector3(0, 0, s * (META + 0.015))), Vector3(2 * META + 0.06, ACQUA + 0.012, 0.03), Color("#1b1c1f")); b.scatola(Transform3D(Basis.IDENTITY, Vector3(s * (META + 0.015), 0, 0)), Vector3(0.03, ACQUA + 0.012, 2 * META + 0.06), Color("#1b1c1f"))
	_posa(b, "Bordo")
func _acqua() -> void:
	var img := Image.create_empty(N + 1, N + 1, false, Image.FORMAT_R8)
	for j in N + 1: for i in N + 1: img.set_pixel(i, j, Color(clampf(0.5 + rive[j * (N + 1) + i] / 1.4, 0, 1), 0, 0))
	var m := ShaderMaterial.new(); m.shader = load("res://acqua.gdshader"); m.set_shader_parameter("rive", ImageTexture.create_from_image(img))
	var p := PlaneMesh.new(); p.size = Vector2(2 * META, 2 * META)
	var a := P.pezzo(p, m, Vector3(0, ACQUA, 0)); a.name = "Acqua"; a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; radice.add_child(a)

const BINARIO := SUOLO + 0.045
func _ferrovia() -> void:
	var m := Massa.new()
	var ferro := Color("#8d9499")
	var s := 0.0
	var prima := 0.0
	var tralicci := []
	for i in binari.size() - 1:
		var a := Vector3(binari[i].x, BINARIO, binari[i].y)
		var b := Vector3(binari[i + 1].x, BINARIO, binari[i + 1].y)
		var d := (b - a).normalized()
		var l := Vector3(-d.z, 0, d.x)
		for v in [-0.052, 0.052]: m.trave(a + l * v + Vector3(0, 0.022, 0), b + l * v + d * 0.004 + Vector3(0, 0.022, 0), 0.011, ferro)
		s += a.distance_to(b)
		while prima < s: prima += 0.062; m.scatola(Transform3D(Basis(Vector3.UP, atan2(-d.z, d.x)), b - d * (s - prima + 0.0) + Vector3(0, 0.001, 0)), Vector3(0.026, 0.014, 0.17), Color("#5b4030"))
		if riva(a.x, a.z) < 0.1: tralicci.append([a, b, l])
	# i ponti di ferro sull'Adige; sul canale basta la massicciata
	var rosso := Color("#c8321f")
	for q in tralicci:
		var a: Vector3 = q[0]
		var b: Vector3 = q[1]
		var grande := _da(Vector2(a.x, a.z), adige) < 0.14
		m.scatola(Transform3D(Basis(Vector3.UP, atan2(-(b - a).z, (b - a).x)), (a + b) / 2 - Vector3(0, 0.03, 0)), Vector3(a.distance_to(b) + 0.01, 0.03, 0.2), Color("#6b7378") if grande else Color("#b8a98c"))
		if not grande: continue
		for v in [-0.115, 0.115]:
			var p: Vector3 = a + q[2] * v
			var r: Vector3 = b + q[2] * v
			for y in [0.0, 0.3]: m.trave(p + Vector3(0, y, 0), r + (r - p) * 0.1 + Vector3(0, y, 0), 0.018, rosso)
			m.trave(p, p + Vector3(0, 0.3, 0), 0.011, rosso); m.trave(p, r + Vector3(0, 0.3, 0), 0.009, rosso)
		m.trave(a - q[2] * 0.115 + Vector3(0, 0.3, 0), a + q[2] * 0.115 + Vector3(0, 0.3, 0), 0.009, rosso)
	for q in [[-4.05, 1.68], [3.27, 3.12]]: m.tubo(Vector3(q[0], 0, q[1]), 0.09, BINARIO - 0.03, Color("#cfc4ae"))
	_posa(m, "Ferrovia")
	radice.set_meta("linea", PackedVector3Array(binari.map(func(p): return Vector3(p.x, BINARIO + 0.03, p.y))))

func _ponti() -> void: # le strade sopra l'acqua: un ponte lungo ad archi e i ponticelli del canale
	var m := Massa.new()
	var pietra := Color("#d9c8a6")
	for st in strade:
		var n := 0
		for i in st.size() - 1:
			var a := Vector3(st[i].x, SUOLO + 0.015, st[i].y)
			var b := Vector3(st[i + 1].x, SUOLO + 0.015, st[i + 1].y)
			if riva(a.x, a.z) > 0.035: continue
			var t := Transform3D(Basis(Vector3.UP, atan2(-(b - a).z, (b - a).x)), (a + b) / 2)
			var l := a.distance_to(b) + 0.012
			m.scatola(t.translated_local(Vector3(0, -0.035, 0)), Vector3(l, 0.045, 0.17), pietra, Color("#6d7278"))
			for v in [-0.08, 0.08]: m.scatola(t.translated_local(Vector3(0, 0, v)), Vector3(l, 0.035, 0.016), pietra.lightened(0.15))
			if n % 4 == 1 and _da(Vector2(a.x, a.z), adige) < 0.0: m.scatola(t.translated_local(Vector3(0, -a.y, 0)), Vector3(0.07, a.y - 0.03, 0.2), pietra.darkened(0.1))
			n += 1
	_posa(m, "Ponti")

# ---------- paesi ----------

func _mura() -> void: # Montagnana: l'anello di mura con le torri
	var m := Massa.new()
	var cotto := Color("#cf7a4e")
	var c := Vector2(-3.1, -0.45)
	var giro := []
	for k in 14: giro.append(c + Vector2(cos(TAU * (k + 0.5) / 14) * 0.74, sin(TAU * (k + 0.5) / 14) * 0.5))
	for k in 14:
		var a: Vector2 = giro[k]
		var b: Vector2 = giro[(k + 1) % 14]
		var d := (b - a).normalized()
		var g := atan2(-d.y, d.x)
		var tondo := k in [6, 13] # le porte, dove entra la strada
		var q := (a + b) / 2
		if not tondo and k != 3:
			m.scatola(_qui(q.x, q.y, g, SUOLO), Vector3(a.distance_to(b), 0.17, 0.045), cotto)
			for j in 6: var p := a.lerp(b, (j + 0.5) / 6); m.scatola(_qui(p.x, p.y, g, SUOLO + 0.17), Vector3(0.022, 0.028, 0.045), cotto)
		elif tondo:
			m.scatola(_qui(q.x, q.y, g, SUOLO + 0.13), Vector3(a.distance_to(b), 0.1, 0.07), cotto.lightened(0.06))
			for v in [-1.0, 1.0]: var p: Vector2 = q + d * v * 0.1; m.scatola(_qui(p.x, p.y, g, SUOLO), Vector3(0.07, 0.36, 0.1), cotto.lightened(0.06)); m.tetto(_qui(p.x, p.y, g, SUOLO + 0.36), 0.1, 0.05, 0.13, Color("#c4452c"), cotto)
		m.scatola(_qui(a.x, a.y, g + 0.2, SUOLO), Vector3(0.09, 0.27, 0.09), cotto.darkened(0.06))
		for j in 4: m.scatola(_qui(a.x, a.y, g + 0.2, SUOLO + 0.27).translated_local(Vector3([-0.032, 0.032][j % 2], 0, [-0.032, 0.032][j >> 1])), Vector3(0.026, 0.03, 0.026), cotto.darkened(0.06))
	# il Duomo e la piazza
	m.scatola(_qui(-3.02, -0.62, 0, SUOLO), Vector3(0.3, 0.2, 0.15), Color("#d98a5c")); m.tetto(_qui(-3.02, -0.62, 0, SUOLO + 0.2), 0.32, 0.08, 0.18, Color("#c4452c"), Color("#d98a5c")); m.tubo(Vector3(-2.88, SUOLO + 0.2, -0.62), 0.06, 0.1, Color("#d98a5c")); m.tubo(Vector3(-2.88, SUOLO + 0.3, -0.62), 0.065, 0.07, Color("#c4452c"), 0.004)
	m.scatola(_qui(-3.22, -0.66, 0, SUOLO), Vector3(0.07, 0.5, 0.07), Color("#d98a5c")); m.tubo(Vector3(-3.22, SUOLO + 0.5, -0.66), 0.055, 0.14, Color("#c4452c"), 0.001, 4)
	occupati.append([-3.05, -0.62, 0.17]); occupati.append([-3.22, -0.66, 0.06])
	_posa(m, "Mura")

const INTONACI := [Color("#fff6e4"), Color("#ffe6b0"), Color("#fbd0a0"), Color("#f6b596"), Color("#fff1d8"), Color("#f7db8a"), Color("#f0d3c4"), Color("#ffffff"), Color("#eab08c"), Color("#dfe9ee")]
const COPPI := [Color("#c9553a"), Color("#b34a34"), Color("#d8693f"), Color("#9c4a38"), Color("#cf7a50"), Color("#b8644a")]
func _libero(x: float, z: float, r: float, case_: Array, stacco := 0.0) -> bool:
	if absf(x) > META - r or absf(z) > META - r: return false
	if riva(x, z) < r + 0.05 + stacco: return false
	var p := Vector2(x, z)
	if _da(p, binari, 0.6) < r + 0.13: return false
	for s in strade: if _da(p, s, 0.5) < r + 0.05: return false
	for o in occupati: if p.distance_to(Vector2(o[0], o[1])) < o[2] + r: return false
	for o in case_: if absf(o[0] - x) < 0.3 and p.distance_to(Vector2(o[0], o[1])) < (o[2] + r) * 0.8: return false
	return true
func _verso_strada(x: float, z: float) -> float: # l'angolo della strada più vicina
	var m := 1e9
	var g := 0.0
	for s in strade:
		for i in range(0, s.size() - 1, 2):
			var d := Vector2(s[i].x - x, s[i].y - z).length_squared()
			if d < m: m = d; g = atan2(-(s[i + 1].y - s[i].y), s[i + 1].x - s[i].x)
	return g
var case_fatte := []
func _case() -> void:
	var m := Massa.new()
	for b in BORGHI:
		var fatte := 0
		for prova in b[3] * 160:
			if fatte >= b[3]: break
			var r: float = b[2] * pow(caso.randf(), 0.62)
			var a := caso.randf() * TAU
			var x: float = b[0] + cos(a) * r * (1.0 if b != BORGHI[0] else 0.95)
			var z: float = b[1] + sin(a) * r * (0.8 if b != BORGHI[0] else 0.62)
			var w := caso.randf_range(0.11, 0.18)
			var d := caso.randf_range(0.095, 0.125)
			if not _libero(x, z, maxf(w, d) * 0.56, case_fatte): continue
			var y := alto(x, z)
			if absf(alto(x + 0.08, z) - alto(x - 0.08, z)) + absf(alto(x, z + 0.08) - alto(x, z - 0.08)) > 0.09: continue
			case_fatte.append([x, z, maxf(w, d) * 0.56]); fatte += 1
			var piani := 1 + int(caso.randf() < 0.75) + int(caso.randf() < (1.0 - r / b[2]) * b[4]) + int(caso.randf() < (0.75 - r / b[2]) * b[4])
			_casa(m, _qui(x, z, _verso_strada(x, z) + (PI / 2 if caso.randf() < 0.2 else 0.0) + caso.randf_range(-0.05, 0.05), y - 0.02), w, d, piani)
	# le torri e i campanili che spuntano in mezzo ai paesi
	for q in [[0.82, -0.62, 0.62], [-0.15, -0.35, 0.5], [2.45, -0.78, 0.55], [3.5, -0.6, 0.45], [0.08, 1.28, 0.5], [-2.2, 1.45, 0.42], [3.4, 1.95, 0.4], [-0.1, 3.15, 0.42], [-1.05, -0.2, 0.0]]:
		if q[2] == 0.0 or not _libero(q[0], q[1], 0.05, []): continue
		var t := _qui(q[0], q[1], 0.1)
		var col: Color = INTONACI[int(absf(q[0]) * 10) % 4]
		m.scatola(t, Vector3(0.085, q[2], 0.085), col); m.scatola(t.translated_local(Vector3(0, q[2], 0)), Vector3(0.105, 0.012, 0.105), Color("#fff6e4")); m.tubo(t.origin + Vector3(0, q[2] + 0.012, 0), 0.06, 0.13, COPPI[0], 0.001, 4)
		for g in 4: m.scatola(t.rotated_local(Vector3.UP, g * PI / 2).translated_local(Vector3(0, q[2] - 0.09, 0.036)), Vector3(0.03, 0.06, 0.016), Color("#3a2c28"))
	print("case ", case_fatte.size()); _posa(m, "Case")
func _casa(m: Massa, t: Transform3D, w: float, d: float, piani: int) -> void:
	var muro: Color = INTONACI[caso.randi() % INTONACI.size()]
	var coppo: Color = COPPI[caso.randi() % COPPI.size()]
	var h := 0.028 + piani * 0.058
	m.scatola(t, Vector3(w, h, d), muro)
	m.tetto(t.translated_local(Vector3(0, h, 0)), w + 0.022, d * 0.36, d + 0.034, coppo, muro)
	if caso.randf() < 0.6: m.scatola(t.translated_local(Vector3(w * 0.24, h + d * 0.12, d * 0.16)), Vector3(0.016, 0.055, 0.016), muro.darkened(0.12))
	var persiane: Color = [Color("#3f7a4a"), Color("#6b4a32"), Color("#4a6f8f"), Color("#3f7a4a")][caso.randi() % 4]
	var quante := maxi(2, roundi(w / 0.055))
	for s in [-1.0, 1.0]:
		for p: int in piani:
			for k in quante:
				var q := Vector3((k - (quante - 1) / 2.0) * w / quante, 0.032 + p * 0.058, s * d / 2)
				var porta: bool = p == 0 and k == quante / 2
				_finestra(m, t, q - Vector3(0, 0.012 if porta else 0.0, 0), Vector3(0, 0, s), 0.018, 0.04 if porta else 0.028, Color("#5b3a24") if porta else Color("#2f4352"), persiane if not porta else Color.TRANSPARENT)
	for s in [-1.0, 1.0]: for p: int in piani: _finestra(m, t, Vector3(s * w / 2, 0.032 + p * 0.058, 0), Vector3(s, 0, 0), 0.018, 0.028, Color("#2f4352"), persiane)
func _finestra(m: Massa, t: Transform3D, q: Vector3, n: Vector3, w: float, h: float, col: Color, anta: Color) -> void:
	var l := Vector3(n.z, 0, -n.x)
	var f := q + n * 0.0022
	m.faccia([t * (f - l * w / 2), t * (f + l * w / 2), t * (f + l * w / 2 + Vector3(0, h, 0)), t * (f - l * w / 2 + Vector3(0, h, 0))], t.basis * n, col)
	if anta.a > 0: for s in [-1.0, 1.0]: var g: Vector3 = f + l * s * (w * 0.5 + 0.0045) + n * 0.001; m.faccia([t * (g - l * 0.0042), t * (g + l * 0.0042), t * (g + l * 0.0042 + Vector3(0, h, 0)), t * (g - l * 0.0042 + Vector3(0, h, 0))], t.basis * n, anta)

func _monumenti() -> void:
	var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/gioco.json"))
	for i in POSTI:
		var q: Array = POSTI[i]
		var n := M.modello(dati.caselle[i]); n.name = "m%d" % i
		var y := ACQUA - 0.02 if i == 1 else SUOLO if i == 38 else alto(q[0], q[1]) - 0.004
		n.position = Vector3(q[0], y, q[1]); n.rotation.y = q[2]; n.scale = Vector3.ONE * q[3]; radice.add_child(n)

func _auto() -> void: # auto, trattori e barche
	var m := Massa.new()
	var colori := [Color("#e4131f"), Color("#ffffff"), Color("#1479e0"), Color("#ffd400"), Color("#1b2b3a"), Color("#9aa4ab"), Color("#12a150")]
	for s in strade:
		var i := 4
		while i < s.size() - 3:
			var d := Vector2(s[i + 1].x - s[i].x, s[i + 1].y - s[i].y).normalized()
			var v := -1.0 if caso.randf() < 0.5 else 1.0
			var p := Vector2(s[i].x, s[i].y) + Vector2(-d.y, d.x) * 0.026 * v
			if absf(p.x) < META - 0.1 and absf(p.y) < META - 0.1 and _da(p, binari, 0.5) > 0.16 and p.distance_to(Vector2(1.32, 0.8)) > 0.25:
				var y := maxf(alto(p.x, p.y), SUOLO + 0.012 if riva(p.x, p.y) < 0.09 else 0.0)
				var t := _qui(p.x, p.y, atan2(-d.y, d.x) + (PI if v > 0 else 0.0), y + 0.006)
				var c: Color = colori[caso.randi() % colori.size()]
				m.scatola(t.translated_local(Vector3(0, 0.004, 0)), Vector3(0.07, 0.016, 0.032), c); m.scatola(t.translated_local(Vector3(-0.004, 0.02, 0)), Vector3(0.04, 0.013, 0.028), Color("#2a3a48"), c)
				for w in [-0.021, 0.021]: m.scatola(t.translated_local(Vector3(w, 0, 0)), Vector3(0.014, 0.012, 0.035), Color("#17191b"))
			i += caso.randi_range(7, 17)
	# le barche: scafo a punta, qualcuna con la vela
	for q in [[-2.9, 2.2, 0.5, 1], [-1.9, 2.55, 0.2, 0], [-1.55, 2.5, 0.35, 0], [-0.75, 3.15, -0.3, 1], [-0.1, 2.75, -0.5, 0], [0.75, 2.25, 0.1, 0], [1.65, 2.3, 0.3, 1], [2.35, 2.45, 0.6, 0], [3.75, 3.6, 0.3, 1], [4.1, 3.2, 0.1, 0], [-3.4, 1.85, 0.4, 0], [2.12, -1.05, 0.4, 0]]:
		var t := _qui(q[0], q[1], -q[2], ACQUA)
		var c := Color("#8a4a22") if q[3] == 0 else Color("#ffffff")
		for y in [[0.0, 0.8], [0.018, 1.0]]:
			var e: float = y[1]
			m.scatola(t.translated_local(Vector3(0, y[0] - 0.004, 0)), Vector3(0.11 * e, 0.018, 0.045 * e), c, Color("#d9a566")); m.faccia([t * Vector3(0.055 * e, y[0] + 0.014, -0.0225 * e), t * Vector3(0.055 * e, y[0] + 0.014, 0.0225 * e), t * Vector3(0.09 * e, y[0] + 0.014, 0)], Vector3.UP, Color("#d9a566"))
			for v in [-1.0, 1.0]: m.faccia([t * Vector3(0.055 * e, y[0] - 0.004, v * 0.0225 * e), t * Vector3(0.055 * e, y[0] + 0.014, v * 0.0225 * e), t * Vector3(0.09 * e, y[0] + 0.014, 0)], (t.basis * Vector3(0.5, 0, v)).normalized(), c)
		if q[3]:
			m.trave(t * Vector3(0.01, 0.02, 0), t * Vector3(0.01, 0.21, 0), 0.006, Color("#a4642e"))
			for v in [-1.0, 1.0]: m.faccia([t * Vector3(0.004, 0.05, 0), t * Vector3(-0.075, 0.05, 0.012), t * Vector3(0.004, 0.2, 0)], t.basis * Vector3(0, 0, v), Color("#fffef8")); m.faccia([t * Vector3(0.016, 0.045, 0), t * Vector3(0.075, 0.045, 0.008), t * Vector3(0.016, 0.17, 0)], t.basis * Vector3(0, 0, v), Color("#ff7a3d"))
	_posa(m, "Auto")

func _luna_park() -> void: # la sagra in riva al fiume: la ruota gira davvero, la muove il tavolo
	var m := Massa.new()
	var c := Vector3(1.05, SUOLO, 3.12)
	for v in [-0.07, 0.07]: for s in [-0.17, 0.17]: m.trave(c + Vector3(s, 0, v), c + Vector3(0, 0.46, v), 0.016, Color("#ffffff"))
	m.scatola(Transform3D(Basis.IDENTITY, c), Vector3(0.46, 0.025, 0.26), Color("#b5793f"))
	var tende := [Color("#e4131f"), Color("#1479e0"), Color("#ffd400"), Color("#12a150")]
	for k in 5:
		var p := Vector3(1.45 + (k % 2) * 0.17, SUOLO, 2.95 + k * 0.11)
		if k == 4: p = Vector3(0.68, SUOLO, 3.32)
		m.scatola(Transform3D(Basis.IDENTITY, p), Vector3(0.12, 0.06, 0.09), Color("#fffef8")); m.tubo(p + Vector3(0, 0.06, 0), 0.085, 0.055, tende[k % 4], 0.001, 4)
	m.tubo(Vector3(0.7, SUOLO, 3.1), 0.11, 0.02, Color("#ffd400"), -1.0, 16); m.tubo(Vector3(0.7, SUOLO, 3.1), 0.018, 0.15, Color("#ffffff")); m.tubo(Vector3(0.7, SUOLO + 0.13, 3.1), 0.13, 0.07, Color("#e4131f"), 0.001, 16) # la giostra
	for k in 8: m.trave(Vector3(0.7 + cos(k * PI / 4) * 0.09, SUOLO + 0.02, 3.1 + sin(k * PI / 4) * 0.09), Vector3(0.7 + cos(k * PI / 4) * 0.09, SUOLO + 0.13, 3.1 + sin(k * PI / 4) * 0.09), 0.007, [Color("#ffffff"), Color("#1479e0")][k % 2])
	occupati.append([1.05, 3.12, 0.3]); occupati.append([1.53, 3.12, 0.24]); occupati.append([0.7, 3.2, 0.18]); _posa(m, "Sagra")
	var r := Massa.new()
	for k in 16:
		var a := Vector3(cos(TAU * k / 16), sin(TAU * k / 16), 0) * 0.38
		var b := Vector3(cos(TAU * (k + 1) / 16), sin(TAU * (k + 1) / 16), 0) * 0.38
		for v in [-0.045, 0.045]: r.trave(a + Vector3(0, 0, v), b + Vector3(0, 0, v), 0.012, Color("#e4131f")); if k % 2 == 0: r.trave(Vector3(0, 0, v), a + Vector3(0, 0, v), 0.007, Color("#ffffff"))
		if k % 2 == 0: r.trave(a - Vector3(0, 0, 0.045), a + Vector3(0, 0, 0.045), 0.007, Color("#ffffff"))
	var ruota := P.pezzo(r.mesh(), dipinto(), c + Vector3(0, 0.46, 0)); ruota.name = "Ruota"; radice.add_child(ruota)
	var g := Massa.new()
	g.scatola(Transform3D(Basis.IDENTITY, Vector3(0, -0.075, 0)), Vector3(0.055, 0.04, 0.05), Color("#ffffff")); g.tubo(Vector3(0, -0.02, 0), 0.042, 0.022, Color("#ffffff"), 0.002, 8); g.trave(Vector3(0, -0.075, 0), Vector3(0, 0, 0), 0.006, Color("#ffffff"))
	for k in 8:
		var mat := dipinto().duplicate(); mat.albedo_color = tende[k % 4]
		var cab := P.pezzo(g.mesh(), mat); cab.name = "Cabina%d" % k; cab.position = ruota.position + Vector3(cos(TAU * k / 8), sin(TAU * k / 8), 0) * 0.38; radice.add_child(cab)
	radice.set_meta("ruota", ruota.position)

func _campagna() -> void: # capannoni, silos, filari, casolari
	var m := Massa.new()
	for q in [[1.95, 3.22, 0.0, 0.42, 0.24], [2.4, 3.42, 0.3, 0.3, 0.2], [-0.75, 3.72, 0.0, 0.0, 0.0], [3.35, 0.72, -0.4, 0.0, 0.0], [-3.55, 0.28, 0.1, 0.0, 0.0], [-3.75, 2.75, 1.2, 0.0, 0.0]]:
		if q[3] == 0.0: continue
		for v in 3: # il capannone prefabbricato
			var t := _qui(q[0], q[1], q[2]).translated_local(Vector3((v - 1) * q[3] / 3, 0, 0))
			m.scatola(t, Vector3(q[3] / 3, 0.13, q[4]), Color("#e9e4da") if v != 1 else Color("#dcd5c8")); m.tetto(t.translated_local(Vector3(0, 0.13, 0)).rotated_local(Vector3.UP, PI / 2), q[4] + 0.01, 0.035, q[3] / 3, Color("#b9c4c6"), Color("#e9e4da"))
			m.scatola(t.translated_local(Vector3(0, 0, q[4] / 2)), Vector3(0.07, 0.08, 0.006), [Color("#1479e0"), Color("#e4131f"), Color("#1479e0")][v])
		occupati.append([q[0], q[1], q[3] * 0.6])
	for q in [[-3.45, -2.12, 0.05, 0.3], [-3.33, -2.14, 0.05, 0.3], [2.72, 3.3, 0.045, 0.32], [2.62, 3.24, 0.045, 0.32], [-2.35, 3.2, 0.05, 0.24]]: # silos
		m.tubo(Vector3(q[0], alto(q[0], q[1]), q[1]), q[2], q[3], Color("#c9d2d6"), -1.0, 14); m.tubo(Vector3(q[0], alto(q[0], q[1]) + q[3], q[1]), q[2] * 1.05, 0.05, Color("#9fb0b8"), 0.002, 14); occupati.append([q[0], q[1], q[2] + 0.02])
	# lo zuccherificio con la ciminiera
	m.scatola(_qui(-2.7, 3.12, 0.1), Vector3(0.34, 0.17, 0.17), Color("#c96f4a")); m.tetto(_qui(-2.7, 3.12, 0.1).translated_local(Vector3(0, 0.17, 0)), 0.36, 0.06, 0.19, Color("#8f9aa0"), Color("#c96f4a")); m.tubo(_qui(-2.95, 3.1).origin, 0.034, 0.62, Color("#c96f4a"), 0.022, 12); m.tubo(_qui(-2.95, 3.1).origin + Vector3(0, 0.56, 0), 0.026, 0.03, Color("#ffffff"), 0.025, 12)
	for k in 4: m.scatola(_qui(-2.7, 3.12, 0.1).translated_local(Vector3((k - 1.5) * 0.075, 0.05, 0.085)), Vector3(0.035, 0.07, 0.006), Color("#2f4352"))
	occupati.append([-2.75, 3.12, 0.3])
	# le vigne sui colli, a filari
	for q in [[-1.55, -2.72, 0.42, 7, 0.1], [0.75, -2.55, 0.45, 7, -0.25], [-2.1, -2.95, 0.4, 6, 0.2], [3.45, -2.35, 0.42, 6, 0.3], [2.1, -2.18, 0.3, 4, 0.0], [-0.8, 0.95, 0.32, 5, 0.0], [3.3, 2.45, 0.0, 0, 0.0]]:
		for r in q[3]:
			for k in 9:
				var p := Vector2(q[0], q[1]) + Vector2((k / 8.0 - 0.5) * q[2], (r - q[3] / 2.0) * 0.066).rotated(q[4])
				if not _libero(p.x, p.y, 0.02, []): continue
				var t := _qui(p.x, p.y, -q[4])
				m.scatola(t, Vector3(0.006, 0.05, 0.006), Color("#8a5a30")); m.scatola(t.translated_local(Vector3(0, 0.026, 0)), Vector3(q[2] / 8.6, 0.03, 0.02), Color("#4f9a35") if (k + r) % 5 else Color("#8f3f7a"))
		if q[3]: occupati.append([q[0], q[1], q[2] * 0.42])
	# mais: tante piantine in fila
	for q in [[-3.72, 3.95, 0.42, 0.2], [-4.1, -1.35, 0.3, 0.34], [2.0, 1.55, 0.3, 0.14]]:
		for i in int(q[2] / 0.035):
			for j in int(q[3] / 0.05):
				var x: float = q[0] + i * 0.035 - q[2] / 2
				var z: float = q[1] + j * 0.05 - q[3] / 2
				if _libero(x, z, 0.02, []): m.tubo(_qui(x, z).origin, 0.013, 0.075 + caso.randf() * 0.02, Color("#5da43a").lightened(caso.randf() * 0.15), 0.002, 4)
		occupati.append([q[0], q[1], maxf(q[2], q[3]) * 0.5])
	# balle di fieno
	for q in [[-1.5, -2.38], [-2.2, -2.05], [-1.45, -2.15], [-0.95, -0.85], [-1.0, -0.75], [-2.1, 3.35], [-1.95, 3.42], [-3.2, 3.55], [2.75, 1.65], [2.6, 1.72], [3.0, 1.45], [4.2, 0.2], [-3.9, 0.35]]:
		var o := _qui(q[0], q[1]).origin
		if _libero(q[0], q[1], 0.03, []): m.tubo(o, 0.035, 0.045, Color("#f0c64a"), -1.0, 12)
	# altri due tralicci e i fili
	var tr := [Vector3(1.88, 0, 1.66), Vector3(2.95, 0, 2.12), Vector3(4.25, 0, 2.3)]
	for i in 3: tr[i].y = alto(tr[i].x, tr[i].z)
	for i in [0, 2]:
		for k in 4: m.trave(tr[i] + Vector3([-0.1, 0.1][k % 2], 0, [-0.1, 0.1][k >> 1]), tr[i] + Vector3(0, 0.8, 0), 0.012, Color("#aab4b8"))
		for y in [0.56, 0.7]: m.trave(tr[i] + Vector3(-0.07, y, -0.2), tr[i] + Vector3(0.07, y, 0.2), 0.014, Color("#aab4b8"))
	for i in 2: for y in [0.54, 0.68]: for v in [-0.17, 0.17]: for k in 6:
		var f := func(u: float) -> Vector3: return tr[i].lerp(tr[i + 1], u) + Vector3(0.05 * signf(v), y - 0.09 * 4 * u * (1 - u), v)
		m.trave(f.call(k / 6.0), f.call((k + 1) / 6.0), 0.004, Color("#3a4248"))
	_posa(m, "Campagna")

func _scritta() -> void: # BASSOPOLI sul colle più alto, come a Hollywood
	var g := Node3D.new()
	var x := 0.0
	var lettere := []
	for c in "BASSOPOLI":
		var t := TextMesh.new(); t.font = load("res://caratteri/%s" % FONT); t.font_size = 96; t.pixel_size = 0.0042; t.depth = 0.05; t.text = c; t.curve_step = 1.5
		var w := t.get_aabb().size.x
		lettere.append([t, x + w / 2]); x += w + 0.035
	for l in lettere:
		var px: float = 2.12 + l[1] - x / 2
		var pz := -2.32
		var terra := alto(px, pz)
		var y := 0.98
		var h: float = l[0].get_aabb().size.y
		g.add_child(P.pezzo(l[0], P.mat("carta", Color("#ffffff")), Vector3(px, y + h / 2 + 0.05, pz), Vector3(-0.1, 0, 0)))
		for s in [-0.05, 0.05]: g.add_child(P.asta(Vector3(px + s, terra - 0.05, pz - 0.05), Vector3(px + s, y + h * 0.7, pz - 0.04), 0.009, P.mat("legno", Color("#5b4030"))))
		occupati.append([px, pz + 0.05, 0.13])
	var f := M.fondi(g); f.name = "Scritta"; radice.add_child(f)
const FONT := "bassopoli-nero.ttf"

# ---------- alberi ----------

func _chioma(seme: int, tipo: String) -> ArrayMesh:
	var m := Massa.new()
	var r := RandomNumberGenerator.new(); r.seed = seme
	var no := FastNoiseLite.new(); no.seed = seme; no.frequency = 1.6
	m.tubo(Vector3.ZERO, 0.09, 0.5, Color("#8a6040"), 0.07, 5)
	var palle: Array = {"tondo": [[Vector3(0, 0.95, 0), 0.52], [Vector3(0.36, 0.72, 0.1), 0.36], [Vector3(-0.28, 0.78, 0.24), 0.36], [Vector3(-0.05, 0.75, -0.33), 0.36]], "pioppo": [[Vector3(0, 0.55, 0), 0.24], [Vector3(0, 1.05, 0), 0.3], [Vector3(0, 1.6, 0), 0.23], [Vector3(0, 2.05, 0), 0.12]], "cespuglio": [[Vector3(0, 0.25, 0), 0.4], [Vector3(0.35, 0.18, 0.1), 0.28]]}[tipo]
	for b in palle:
		var s := SphereMesh.new(); s.radius = 1; s.height = 2; s.radial_segments = 9; s.rings = 5
		var a := s.surface_get_arrays(0)
		var base := m.v.size()
		for i in a[Mesh.ARRAY_VERTEX].size():
			var d: Vector3 = a[Mesh.ARRAY_VERTEX][i]
			var q: Vector3 = b[0] + d * b[1] * (1.0 + no.get_noise_3dv(d * 1.3 + b[0] * 5) * 0.55) * (Vector3(1, 1.5, 1) if tipo == "pioppo" else Vector3(1, 0.92, 1))
			var luce := clampf(0.62 + d.y * 0.3 + no.get_noise_3dv(d * 3.0) * 0.25, 0.35, 1.0)
			m.v.append(q); m.n.append((d + Vector3(0, 0.25, 0)).normalized()); m.c.append(Color(luce, luce, luce))
		for k in a[Mesh.ARRAY_INDEX]: m.k.append(base + k)
	return m.mesh()
func _alberi() -> void:
	var verdi := [Color("#4f9e3a"), Color("#3f8a3c"), Color("#6bb345"), Color("#2f7d46"), Color("#58a84a"), Color("#86bf4a")]
	var autunno := [Color("#f0a92e"), Color("#e8842a"), Color("#f2c53d"), Color("#d9542b")]
	var gruppi := {"tondo": [], "pioppo": [], "cespuglio": []}
	var pianta := func(tipo: String, x: float, z: float, s: float, col: Color, r: float) -> bool:
		if not _libero(x, z, r, case_fatte): return false
		var b := Basis(Vector3.UP, caso.randf() * TAU).scaled(Vector3(s, s * caso.randf_range(0.9, 1.15), s))
		gruppi[tipo].append([Transform3D(b, Vector3(x, alto(x, z) - 0.01, z)), col.darkened(caso.randf() * 0.12)]); return true
	var tinta := func(q: float) -> Color: return autunno[caso.randi() % 4] if caso.randf() < q else verdi[caso.randi() % 6]
	for k in 9000: # boschi sui colli
		var x := caso.randf_range(-META, META)
		var z := caso.randf_range(-META, META)
		var h := _colle(Vector2(x, z))
		if h < 0.08 or z < -4.15 or caso.randf() > 0.6 + h * 0.4 or rumore.get_noise_2d(x * 60, z * 60 + 500) < -0.12: continue
		pianta.call("tondo", x, z, caso.randf_range(0.075, 0.13), tinta.call(0.2), 0.035)
	for s in strade: # alberi e cespugli lungo le strade
		for i in range(2, s.size() - 2, 3):
			if caso.randf() < 0.5: continue
			var d := Vector2(s[i + 1].x - s[i].x, s[i + 1].y - s[i].y).normalized()
			var p := Vector2(s[i].x, s[i].y) + Vector2(-d.y, d.x) * 0.125 * (-1.0 if caso.randf() < 0.5 else 1.0)
			pianta.call("tondo", p.x, p.y, caso.randf_range(0.07, 0.1), tinta.call(0.3), 0.03)
	for k in 3600: # le rive e i paesi
		var x := caso.randf_range(-META, META)
		var z := caso.randf_range(-META, META)
		var d := riva(x, z)
		if z < -4.2: continue
		if d > 0.09 and d < 0.3: pianta.call("tondo" if caso.randf() < 0.55 else "cespuglio", x, z, caso.randf_range(0.07, 0.13), tinta.call(0.18), 0.03)
		elif caso.randf() < 0.2: pianta.call("tondo", x, z, caso.randf_range(0.08, 0.12), tinta.call(0.25), 0.04)
	for q in [[-3.45, 2.75, 5, 5, 0.12, 0.3], [2.1, 1.75, 8, 1, 0.11, 0.4], [-4.3, -0.05, 1, 7, 0.12, 0.0], [-1.6, 3.62, 11, 1, 0.12, -0.02], [3.55, 4.2, 9, 2, 0.13, 0.0], [-2.2, 4.33, 16, 1, 0.13, 0.0], [1.5, 4.36, 13, 1, 0.13, 0.0], [-0.75, -0.95, 1, 7, 0.11, 0.0], [-4.33, -2.9, 1, 9, 0.13, 0.0], [0.15, -2.1, 1, 6, 0.12, 0.3], [4.32, 0.9, 1, 9, 0.13, 0.0], [-0.55, 1.75, 4, 1, 0.12, 0.2]]: # pioppi in fila
		for i in q[2]: for j in q[3]:
			var p := Vector2(q[0], q[1]) + Vector2((i - (q[2] - 1) / 2.0) * q[4], (j - (q[3] - 1) / 2.0) * q[4]).rotated(q[5])
			pianta.call("pioppo", p.x, p.y, 0.115, [Color("#5aa63e"), Color("#74b548"), Color("#c9c24a")][caso.randi() % 3], 0.028)
	for q in [[1.5, -2.15], [2.72, -2.12], [3.05, -0.95], [-3.75, -3.3], [0.15, -0.95], [-2.98, -2.68]]: # cipressi attorno a ville e castelli
		for k in 14: var a := TAU * k / 14; pianta.call("pioppo", q[0] + cos(a) * 0.42, q[1] + sin(a) * 0.38, 0.085, Color("#2c6b3c"), 0.025)
	for k in 14: # l'isola
		var a := caso.randf() * TAU
		var p := Vector2(ISOLA[0], ISOLA[1]) + Vector2(cos(a) * ISOLA[2], sin(a) * ISOLA[3]) * 0.62 * sqrt(caso.randf())
		if riva(p.x, p.y) > 0.02: gruppi.tondo.append([Transform3D(Basis.from_scale(Vector3.ONE * caso.randf_range(0.08, 0.12)), Vector3(p.x, alto(p.x, p.y) - 0.01, p.y)), tinta.call(0.3)])
	var fogliame: StandardMaterial3D = dipinto().duplicate(); fogliame.roughness = 0.9; fogliame.metallic_specular = 0.15
	for tipo in gruppi:
		for forma in 2: # due forme per tipo, così non sembrano timbri
			var l: Array = gruppi[tipo]
			var miei := range(forma, l.size(), 2)
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = _chioma(forma * 7 + 3, tipo); mm.instance_count = miei.size()
			for k in miei.size(): mm.set_instance_transform(k, l[miei[k]][0]); mm.set_instance_color(k, l[miei[k]][1])
			var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = fogliame; n.name = "Alberi_%s%d" % [tipo, forma]; radice.add_child(n)
		print(tipo, " ", gruppi[tipo].size())

# ---------- il disegno sul terreno ----------

class Tela extends Node2D:
	var f: Callable
	func _draw() -> void: f.call(self)
func _dipingi() -> void:
	var vp := SubViewport.new(); vp.size = Vector2i(PIXEL, PIXEL); vp.msaa_2d = Viewport.MSAA_8X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.transparent_bg = false
	var t := Tela.new(); t.f = _disegna; t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; vp.add_child(t); add_child(vp)
	for k in 4: await RenderingServer.frame_post_draw
	var i := vp.get_texture().get_image(); i.convert(Image.FORMAT_RGB8); i.save_webp("res://dati/terra.webp", true, 0.92)
var _tele := [] # tenute vive finché il disegno non è finito
func _tessuto(fai: Callable, lato := N + 1) -> ImageTexture:
	var g := Image.create_empty(lato, lato, false, Image.FORMAT_RGBA8)
	for j in lato: for i in lato: g.set_pixel(i, j, fai.call(float(i) / (lato - 1) * 2 * META - META, float(j) / (lato - 1) * 2 * META - META))
	var x := ImageTexture.create_from_image(g); _tele.append(x); return x
func _linea(t: Node2D, c: Array, largo: float, col: Color) -> void: t.draw_polyline(PackedVector2Array(c.map(func(p): return Vector2(p.x, p.y))), col, largo)
func _disegna(t: Node2D) -> void:
	var tutto := Rect2(-META, -META, 2 * META, 2 * META)
	t.draw_set_transform(Vector2.ONE * PIXEL / 2, 0, Vector2.ONE * PIXEL / (2 * META))
	t.draw_rect(tutto, Color("#86bb4e"))
	# i campi: strisce lunghe e strette, ognuna con i suoi solchi
	var c2 := RandomNumberGenerator.new(); c2.seed = 5
	for giro in [0.16]:
		for i in range(-12, 13):
			for j in range(-20, 21):
				var w := 0.62
				var h := 0.27
				var o := Vector2(i * w + (j % 2) * 0.2, j * h).rotated(giro)
				if absf(o.x) > 5 or absf(o.y) > 5: continue
				var angoli := [Vector2(-w, -h), Vector2(w, -h), Vector2(w, h), Vector2(-w, h)].map(func(q): return o + (q * 0.475).rotated(giro))
				var col: Color = PRATI[c2.randi() % PRATI.size()]
				t.draw_colored_polygon(PackedVector2Array(angoli), col)
				for k in 11: var u := (k + 0.5) / 11; t.draw_line(angoli[0].lerp(angoli[3], u), angoli[1].lerp(angoli[2], u), col.darkened(0.13), 0.007)
	# colli, paesi e rive prendono il posto dei campi
	for b in BORGHI:
		var g := PackedVector2Array()
		for k in 28: var a := TAU * k / 28; g.append(Vector2(b[0], b[1]) + Vector2(cos(a), sin(a) * 0.8) * b[2] * (0.62 + rumore.get_noise_2d(cos(a) * 60 + b[0] * 50, sin(a) * 60) * 0.35))
		if b == BORGHI[0]: g = PackedVector2Array(range(28).map(func(k): return Vector2(b[0], b[1]) + Vector2(cos(TAU * k / 28) * 0.72, sin(TAU * k / 28) * 0.49)))
		t.draw_colored_polygon(g, Color("#dccfb2") if b[3] > 40 else Color("#c9cf92"))
	t.draw_texture_rect(_tessuto(func(x, z):
		var h := _colle(Vector2(x, z)) + rumore.get_noise_2d(x * 80, z * 80) * 0.05
		var c := Color("#7db648").lerp(Color("#5f9a3e"), smoothstep(0.15, 0.6, h)).lerp(Color("#8fae58"), smoothstep(0.8, 1.2, h))
		return Color(c, smoothstep(0.03, 0.09, h))), tutto, false)
	for k in 40: var a := TAU * k / 40; t.draw_line(Vector2(-3.1, -0.45) + Vector2(cos(a) * 0.82, sin(a) * 0.58), Vector2(-3.1, -0.45) + Vector2(cos(a + 0.17) * 0.82, sin(a + 0.17) * 0.58), Color("#79bb48"), 0.09) # il vallo
	t.draw_texture_rect(_tessuto(func(x, z):
		var d := riva(x, z)
		var spiaggia := maxf(smoothstep(1.0, 0.3, Vector2(x + 2.55, z - 3.0).length()), maxf(smoothstep(0.9, 0.2, Vector2(x - 2.2, z - 1.95).length()), smoothstep(0.8, 0.2, Vector2(x - 0.9, z - 2.75).length())))
		var largo := 0.05 + 0.16 * spiaggia
		var grande := smoothstep(0.35, 0.2, _da(Vector2(x, z), adige, 1.4))
		return Color(Color("#d9bf86").lerp(Color("#f3dda6"), spiaggia), smoothstep(largo + 0.04, largo - 0.02, d) * lerpf(0.55, 1.0, grande))), tutto, false)
	for s in sterrate: _linea(t, s, 0.075, Color("#c7ab78")); _linea(t, s, 0.02, Color("#9fb565"))
	_linea(t, binari, 0.27, Color("#a8a08f")); _linea(t, binari, 0.2, Color("#8f887b"))
	for s in strade: _linea(t, s, 0.15, Color("#e4dcc6"))
	for s in strade: _linea(t, s, 0.115, Color("#6d7278"))
	for s in strade:
		for i in range(0, s.size() - 1, 2): t.draw_line(Vector2(s[i].x, s[i].y), Vector2(s[i + 1].x, s[i + 1].y), Color("#f4f1e6"), 0.008)
	# le piazze
	for q in [[-3.1, -0.45, 0.15], [0.6, -0.25, 0.13], [0.42, 1.22, 0.14], [3.4, -0.25, 0.11], [-1.95, 1.55, 0.1]]:
		t.draw_circle(Vector2(q[0], q[1]), q[2], Color("#eadfc4"))
		for k in 3: t.draw_arc(Vector2(q[0], q[1]), q[2] * (0.35 + k * 0.28), 0, TAU, 40, Color("#cdbd97"), 0.008)
	for q in [Rect2(0.5, 2.9, 1.25, 0.6), Rect2(1.7, 3.05, 1.05, 0.5)]: t.draw_rect(q, Color("#cfc4a8"))
	# una grana leggera su tutto
	var g1 := FastNoiseLite.new(); g1.frequency = 0.035; g1.fractal_octaves = 5
	var gr := g1.get_image(1024, 1024); gr.convert(Image.FORMAT_RGBA8)
	for j in 1024: for i in 1024: var v := gr.get_pixel(i, j).r; gr.set_pixel(i, j, Color(0, 0.08, 0, clampf((0.5 - v) * 0.7, 0, 0.3)) if v < 0.5 else Color(1, 1, 0.8, clampf((v - 0.5) * 0.45, 0, 0.2)))
	var x := ImageTexture.create_from_image(gr); _tele.append(x); t.draw_texture_rect(x, tutto, false)

func _salva() -> void:
	var tutti := func(n: Node, f: Callable) -> void:
		for c in n.get_children(): c.owner = radice; f.call(c, f)
	tutti.call(radice, tutti)
	remove_child(radice)
	var s := PackedScene.new(); print("impacchetto ", s.pack(radice)); print("salvo ", ResourceSaver.save(s, "res://dati/plastico.scn", ResourceSaver.FLAG_COMPRESS))
	radice.free()
