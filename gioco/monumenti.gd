extends RefCounted
## Accanto a ogni casella, fuori dal bordo, un modellino che la ricorda: il castello, la villa, la botte…
## Ogni modellino sta in circa 0,9 × 0,9, guarda verso +z e poggia su y = 0.
const F := preload("res://forme.gd")
const P := preload("res://pezzi.gd")

static func _crema() -> Material: return P.mat("carta", Color("#fff3dc"))
static func _pietra() -> Material: return P.mat("carta", Color("#d9c7a3"))
static func _mattone() -> Material: return P.mat("carta", Color("#d9744a"))
static func _tegole() -> Material: return P.mat("carta", Color("#e0402a"))
static func _buio() -> Material: return P.mat("legno", Color("#33251d"))
static func _legno() -> Material: return P.mat("legno", Color("#a4642e"))
static func _foglia() -> Material: return P.mat("pelo", Color("#2f9e3f"))
static func _prato() -> Material: return P.mat("carta", Color("#7cc653"))
static func _luce() -> Material: return P.mat("luce", Color("#ffb347"))
static func _oro() -> Material: return P.mat("metallo", Color("#e9b949"))
static func _ferro() -> Material: return P.mat("metallo", Color("#b9c4c6"))
static func _smalto(c: String) -> Material: return P.mat("smalto", Color(c))

## Scatola e cilindro appoggiati sulla quota y; r2 è il raggio in cima.
static func _b(w: float, h: float, d: float, x: float, y: float, z: float, m: Material, giro := 0.0) -> Node3D: return P.pezzo(F.scatola(Vector3(w, h, d), minf(0.012, minf(w, minf(h, d)) * 0.3), 1), m, Vector3(x, y + h / 2, z), Vector3(0, giro, 0))
static func _c(r: float, h: float, x: float, y: float, z: float, m: Material, r2 := -1.0, lati := 20) -> Node3D: return P.pezzo(F.tornio([Vector2(0.0001, 0), Vector2(r, 0), Vector2(maxf(0.0002, r if r2 < 0 else r2), h), Vector2(0.0001, h)], lati), m, Vector3(x, y, z))
static func _uovo(r: Vector3, p: Vector3, m: Material, giro := Vector3.ZERO) -> Node3D: var s := P.palla(1.0); s.radial_segments = 18; s.rings = 9; return P.pezzo(s, m, p, giro, r)
static func _tetto(w: float, h: float, d: float, x: float, y: float, z: float, m: Material, giro := 0.0) -> Node3D: return P.pezzo(F.tetto(w, h, d, 0.02), m, Vector3(x, y, z), Vector3(0, giro, 0))
static func _arco(w: float, h: float, x: float, y: float, z: float, m: Material = null) -> Node3D: # un'apertura ad arco sulla facciata
	if m == null: m = _buio()
	return P.gruppo([_b(w, h - w / 2, 0.02, x, y, z, m), P.pezzo(F.disco(w / 2, 0.02, 0.003, 18), m, Vector3(x, y + h - w / 2, z), Vector3(PI / 2, 0, 0))])
static func _occhio(r: float, x: float, y: float, z: float, m: Material) -> Node3D: return P.pezzo(F.disco(r, 0.02, 0.003, 16), m, Vector3(x, y, z), Vector3(PI / 2, 0, 0))
static func _merlata(w: float, h: float, d: float, x: float, y: float, z: float, m: Material) -> Array: # mura o torre con i merli
	var r := [_b(w, h, d, x, y, z, m)]
	var nx := maxi(2, roundi(w / 0.11))
	for k in nx:
		for s in ([-1.0, 1.0] if d > 0.12 else [0.0]): r.append(_b(w / nx * 0.55, 0.055, minf(d, 0.045), x + (k - (nx - 1) / 2.0) * (w - w / nx * 0.55) / (nx - 1), y + h, z + s * (d / 2 - 0.0225), m))
	if d > 0.25: for s in [-1.0, 1.0]: r.append(_b(0.045, 0.055, 0.06, x + s * (w / 2 - 0.0225), y + h, z, m))
	return r
static func _cipresso(x: float, y: float, z: float, h: float) -> Node3D: return P.gruppo([_c(0.012, 0.06, x, y, z, _buio()), _uovo(Vector3(0.055, h / 2, 0.055), Vector3(x, y + 0.04 + h / 2, z), P.mat("pelo", Color("#1f8a3f")))])
static func _uva(x: float, y: float, z: float, r: float, m: Material) -> Array:
	var g := []
	var fila := [4, 3, 3, 2, 1]
	for k in fila.size():
		for j in fila[k]: g.append(_uovo(Vector3.ONE * r, Vector3(x + (j - (fila[k] - 1) / 2.0) * r * 1.75, y - k * r * 1.5, z + (0.6 if j % 2 else -0.2) * r), m))
	return g
static func _botte(x: float, y: float, z: float, l: float, r: float) -> Node3D: # sdraiata, il fondo guarda davanti
	var g := P.gruppo([P.pezzo(F.tornio([Vector2(0.0001, -l / 2), Vector2(r * 0.82, -l / 2), Vector2(r, -l * 0.15), Vector2(r, l * 0.15), Vector2(r * 0.82, l / 2), Vector2(0.0001, l / 2)], 24), _legno())])
	for q in [-0.33, 0.33]: g.add_child(P.pezzo(F.disco(r * 0.98, 0.022, 0.004, 24), _ferro(), Vector3(0, q * l, 0)))
	g.rotation.x = PI / 2; g.position = Vector3(x, y + r, z); return g
static func _colle(alto: float) -> Array:
	var g := []
	for k in 3: g.append(_c(0.42 - k * 0.1, alto / 3 + 0.005, 0, alto / 3 * k, 0, P.mat("carta", Color(["#7cc653", "#63b545", "#4da33a"][k])), 0.38 - k * 0.1))
	return g
static func _chiesa(muro: Material, campanile: float) -> Array:
	return [_b(0.36, 0.34, 0.5, -0.1, 0, 0, muro), _tetto(0.56, 0.17, 0.42, -0.1, 0.35, 0, _tegole(), PI / 2), _arco(0.1, 0.18, -0.1, 0, 0.255), _occhio(0.045, -0.1, 0.29, 0.255, _luce()),
		_b(0.17, campanile, 0.17, 0.25, 0, -0.08, muro), _arco(0.07, 0.12, 0.25, campanile - 0.17, 0.008), _b(0.21, 0.03, 0.21, 0.25, campanile, -0.08, _crema()), _c(0.13, 0.2, 0.25, campanile + 0.03, -0.08, _tegole(), 0.0, 4), P.pezzo(P.palla(0.022), _oro(), Vector3(0.25, campanile + 0.24, -0.08))]
static func _stazione(tinta: String) -> Array:
	var g := [_b(0.82, 0.3, 0.3, 0, 0.04, -0.12, P.mat("carta", Color(tinta))), _tetto(0.88, 0.13, 0.38, 0, 0.35, -0.12, _tegole()), _b(0.88, 0.04, 0.8, 0, 0, 0, _pietra()), _b(0.8, 0.02, 0.2, 0, 0.25, 0.1, _smalto("#0f2742")),
		_occhio(0.065, 0, 0.41, 0.075, P.mat("carta", P.CARTA)), P.asta(Vector3(0, 0.41, 0.09), Vector3(0, 0.45, 0.09), 0.006, _buio()), P.asta(Vector3(0, 0.41, 0.09), Vector3(0.03, 0.41, 0.09), 0.006, _buio())]
	for x in [-0.28, 0.0, 0.28]: g.append(_arco(0.11, 0.18, x, 0.04, 0.035))
	for x in [-0.37, 0.37]: g.append(_c(0.014, 0.23, x, 0.04, 0.18, _smalto("#0f2742")))
	for z in [0.27, 0.37]: g.append(_b(0.9, 0.025, 0.018, 0, 0.055, z, _ferro()))
	for k in 7: g.append(_b(0.04, 0.02, 0.17, (k - 3) * 0.13, 0.04, 0.32, _buio()))
	return g
static func _cartello(figli: Array) -> Array: return [_c(0.13, 0.03, 0, 0, 0, _smalto("#0f2742")), _c(0.022, 0.3, 0, 0, 0, _ferro())] + figli
static func _stella(r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in 12: p.append(Vector2.from_angle(k * PI / 6 + PI / 2) * (r if k % 2 == 0 else r * 0.52))
	return p

static func _di(c: Dictionary) -> Array:
	var g := []
	match c.tipo:
		"imprevisti": return [_c(0.2, 0.05, 0, 0, 0, _smalto("#0f2742")), _uovo(Vector3.ONE * 0.095, Vector3(0, 0.14, 0), _smalto("#f7941d")), _c(0.055, 0.44, 0, 0.27, 0, _smalto("#f7941d"), 0.115)]
		"probabilita": return [_c(0.2, 0.05, 0, 0, 0, _smalto("#0f2742")), _c(0.025, 0.16, 0, 0.05, 0, _oro()), P.pezzo(F.sagoma(_stella(0.3), -0.05, 0.05, 0.015), _smalto("#35b4f0"), Vector3(0, 0.44, 0), Vector3(PI / 2, 0, 0))]
		"stazione": return _stazione({"Stazione di Montagnana": "#ffd98a", "Stazione di Este": "#f7b58c", "Stazione di Monselice": "#fff3dc"}.get(c.nome, "#ffe9b8"))
		"societa":
			if c.nome.contains("acqua"): # la torre dell'acquedotto
				for k in 4: g.append(P.asta(Vector3([-0.2, 0.2][k % 2], 0, [-0.2, 0.2][k >> 1]), Vector3([-0.12, 0.12][k % 2], 0.46, [-0.12, 0.12][k >> 1]), 0.02, _crema()))
				return g + [_c(0.035, 0.46, 0, 0, 0, _ferro()), _c(0.16, 0.06, 0, 0.44, 0, _crema(), 0.25), _c(0.25, 0.2, 0, 0.5, 0, _smalto("#1c9be8")), _c(0.27, 0.12, 0, 0.7, 0, _crema(), 0.0)]
			for k in 4: g.append(P.asta(Vector3([-0.17, 0.17][k % 2], 0, [-0.17, 0.17][k >> 1]), Vector3(0, 0.86, 0), 0.013, _ferro())) # un traliccio
			for y in [0.2, 0.4]:
				var l: float = 0.17 * (1 - y / 0.86)
				for q in [[-l, -l, l, l], [-l, l, l, -l], [-l, l, l, l], [-l, -l, l, -l]]: g.append(P.asta(Vector3(q[0], y, q[1]), Vector3(q[2], y, q[3]), 0.008, _ferro()))
			for q in [[0.56, 0.28], [0.7, 0.2]]:
				g.append(_b(q[1] * 2, 0.022, 0.03, 0, q[0], 0, _ferro()))
				for s in [-1.0, 1.0]: g.append(_uovo(Vector3(0.028, 0.045, 0.028), Vector3(s * q[1] * 0.92, q[0] - 0.04, 0), _luce()))
			return g
		"via": # l'arco della partenza
			for x in [-0.36, 0.36]: g.append(_c(0.035, 0.66, x, 0, 0, P.mat("carta", P.CARTA))); g.append(P.pezzo(P.palla(0.05), _oro(), Vector3(x, 0.7, 0)))
			var f := PackedVector2Array([Vector2(-0.27, 0), Vector2(-0.08, -0.12), Vector2(-0.08, -0.045), Vector2(0.27, -0.045), Vector2(0.27, 0.045), Vector2(-0.08, 0.045), Vector2(-0.08, 0.12)])
			return g + [_b(0.76, 0.3, 0.05, 0, 0.36, 0, _smalto("#ffffff")), P.pezzo(F.sagoma(f, 0.0, 0.04, 0.008), _smalto("#e4131f"), Vector3(0, 0.51, 0.02), Vector3(PI / 2, 0, 0))]
		"prigione": # un lampione che non serve a niente, in mezzo al caìgo
			g = [_c(0.06, 0.04, 0, 0, 0, _smalto("#0f2742")), _c(0.02, 0.68, 0, 0, 0, _smalto("#0f2742")), _uovo(Vector3.ONE * 0.075, Vector3(0, 0.74, 0), _luce()), _c(0.1, 0.05, 0, 0.79, 0, _smalto("#0f2742"), 0.02)]
			for q in [[-0.24, 0.13, 0.1, 0.17], [-0.05, 0.12, 0.2, 0.15], [0.2, 0.14, 0.08, 0.18], [0.02, 0.2, -0.12, 0.2], [0.33, 0.1, 0.2, 0.11], [-0.36, 0.1, -0.05, 0.12], [0.2, 0.42, 0.0, 0.1], [0.3, 0.4, 0.04, 0.08]]: g.append(_uovo(Vector3(q[3], q[3] * 0.72, q[3]), Vector3(q[0], q[1], q[2]), P.mat("carta", Color("#eef4f7"))))
			return g
		"parcheggio": # il tavolino del bar e il cartello
			for k in 8: g.append(P.pezzo(F.sagoma(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(k * PI / 4) * 0.34, Vector2.from_angle((k + 1) * PI / 4) * 0.34]), 0.0, 0.03, 0.002), P.mat("carta", P.CARTA) if k % 2 else _smalto("#ffd400"), Vector3(-0.13, 0.62 - 0.0, 0)))
			return g + [_c(0.35, 0.02, -0.13, 0.6, 0, _smalto("#ffd400")), _c(0.12, 0.03, -0.13, 0, 0, _ferro()), _c(0.014, 0.72, -0.13, 0, 0, P.mat("carta", P.CARTA)), _c(0.17, 0.02, -0.13, 0.24, 0, _smalto("#e4131f")), _c(0.035, 0.09, -0.06, 0.26, 0.07, _smalto("#ff6a13"), 0.045), _c(0.035, 0.09, -0.2, 0.26, 0.05, _smalto("#ff6a13"), 0.045),
				_c(0.016, 0.5, 0.33, 0, 0.1, _ferro()), _b(0.24, 0.24, 0.03, 0.33, 0.46, 0.1, _smalto("#1479e0")), _b(0.035, 0.16, 0.02, 0.29, 0.5, 0.118, P.mat("carta", P.CARTA)), _occhio(0.052, 0.335, 0.608, 0.118, P.mat("carta", P.CARTA)), _occhio(0.022, 0.338, 0.608, 0.122, _smalto("#1479e0"))]
		"vaiInNebbia": # la caserma con le sbarre
			g = [_b(0.62, 0.42, 0.42, 0, 0, -0.05, P.mat("carta", Color("#9fb4c4"))), _b(0.68, 0.05, 0.48, 0, 0.42, -0.05, _smalto("#0f2742")), _b(0.3, 0.2, 0.02, -0.12, 0.13, 0.165, _buio()), _arco(0.13, 0.26, 0.2, 0, 0.165, _smalto("#0f2742")), _c(0.05, 0.07, 0, 0.47, -0.05, P.mat("luce", Color("#2f8dff")))]
			for k in 5: g.append(_c(0.01, 0.2, -0.24 + k * 0.06, 0.13, 0.182, _ferro()))
			return g
		"tassa":
			if c.nome.contains("SUV"):
				g = [_b(0.8, 0.17, 0.36, 0, 0.09, 0, _smalto("#e4131f")), _b(0.5, 0.16, 0.32, -0.06, 0.25, 0, _smalto("#e4131f")), _b(0.44, 0.1, 0.33, -0.06, 0.28, 0, P.mat("smalto", Color("#1b2b3a"))), _b(0.04, 0.1, 0.335, -0.06, 0.28, 0, _smalto("#e4131f")), _b(0.03, 0.05, 0.08, 0.395, 0.16, 0.11, _luce()), _b(0.03, 0.05, 0.08, 0.395, 0.16, -0.11, _luce()), _b(0.42, 0.018, 0.02, -0.06, 0.42, 0.12, _ferro()), _b(0.42, 0.018, 0.02, -0.06, 0.42, -0.12, _ferro())]
				for x in [-0.25, 0.25]: for z in [-0.17, 0.17]: g.append(P.ruota(0.095, 0.07, Vector3(x, 0.095, z)))
				return g
			var blu := _smalto("#3f86c6")
			return [_c(0.3, 0.03, 0, 0, 0.05, P.mat("smalto", P.CARTA), 0.42), _uovo(Vector3(0.26, 0.07, 0.1), Vector3(-0.03, 0.1, 0.05), blu), _uovo(Vector3(0.2, 0.05, 0.085), Vector3(-0.03, 0.12, 0.08), P.mat("smalto", Color("#d8e8f2"))), P.pezzo(F.sagoma(PackedVector2Array([Vector2(0, 0), Vector2(0.15, -0.12), Vector2(0.11, 0), Vector2(0.15, 0.12)]), 0.0, 0.03, 0.005), blu, Vector3(0.2, 0.09, 0.05)),
				P.pezzo(P.palla(0.022), P.mat("smalto", P.K), Vector3(-0.2, 0.145, 0.1)), P.pezzo(F.disco(0.085, 0.025, 0.004, 20), _smalto("#ffd400"), Vector3(0.05, 0.07, 0.29), Vector3(0.4, 0, 0)), _c(0.05, 0.24, 0.3, 0, -0.3, _smalto("#173a22")), _c(0.018, 0.14, 0.3, 0.27, -0.3, _smalto("#173a22")), _c(0.05, 0.03, 0.3, 0.24, -0.3, _smalto("#173a22"), 0.018)]
	match c.nome:
		"Masi": # la barca sull'Adige
			var scafo := PackedVector2Array([Vector2(-0.36, 0), Vector2(-0.24, -0.12), Vector2(0.2, -0.13), Vector2(0.32, -0.08), Vector2(0.32, 0.08), Vector2(0.2, 0.13), Vector2(-0.24, 0.12)])
			return [_c(0.44, 0.03, 0, 0, 0, _smalto("#2f86d6")), P.pezzo(F.sagoma(scafo, 0.02, 0.15, 0.02), _smalto("#7a3f1c"), Vector3.ZERO), P.pezzo(F.sagoma(PackedVector2Array(Array(scafo).map(func(p): return p * 0.8)), 0.14, 0.155, 0.002), P.mat("legno", Color("#d59a5c"))), _b(0.05, 0.03, 0.22, 0.02, 0.155, 0, _legno()), _c(0.014, 0.62, -0.06, 0.1, 0, _legno()), P.pezzo(F.sagoma(PackedVector2Array([Vector2(0, -0.5), Vector2(0.3, -0.06), Vector2(0, -0.02)]), -0.008, 0.008, 0.002), P.mat("carta", P.CARTA), Vector3(-0.04, 0.19, 0), Vector3(PI / 2, 0, 0)), P.asta(Vector3(0.1, 0.17, 0.1), Vector3(0.34, 0.04, 0.3), 0.012, _legno())]
		"Castelbaldo": # la torre del castello che non c'è più
			g = [_c(0.19, 0.6, -0.08, 0, -0.05, _mattone(), 0.17), _c(0.21, 0.07, -0.08, 0.6, -0.05, _mattone()), _arco(0.1, 0.17, -0.08, 0, 0.135), _arco(0.05, 0.1, -0.08, 0.36, 0.125), _b(0.3, 0.16, 0.1, 0.27, 0, 0, _mattone()), _b(0.12, 0.09, 0.1, 0.17, 0.16, 0, _mattone())]
			for k in 8: g.append(_b(0.07, 0.07, 0.04, -0.08 + sin(k * PI / 4) * 0.18, 0.67, -0.05 + cos(k * PI / 4) * 0.18, _mattone(), k * PI / 4))
			return g
		"Merlara": return [_botte(-0.17, 0, 0, 0.42, 0.16), _botte(0.17, 0, 0, 0.42, 0.16), _botte(0, 0.28, 0, 0.42, 0.16)] + _uva(0.33, 0.62, 0.05, 0.038, _smalto("#7b2a8f")) + [_uovo(Vector3(0.1, 0.02, 0.07), Vector3(0.32, 0.67, 0.05), _foglia())]
		"Urbana": # il prosciutto sul tagliere
			return [_b(0.7, 0.05, 0.4, 0, 0, 0, _legno()), _uovo(Vector3(0.24, 0.17, 0.15), Vector3(-0.08, 0.21, 0), _smalto("#b5432f")), _uovo(Vector3(0.12, 0.08, 0.075), Vector3(0.15, 0.27, 0), _smalto("#c65a3c"), Vector3(0, 0, 0.4)), P.asta(Vector3(0.2, 0.3, 0), Vector3(0.36, 0.38, 0), 0.026, P.mat("smalto", P.CARTA)), P.pezzo(P.palla(0.04), P.mat("smalto", P.CARTA), Vector3(0.37, 0.385, 0)), _uovo(Vector3(0.12, 0.12, 0.03), Vector3(-0.12, 0.21, 0.135), P.mat("smalto", Color("#f3a49a"))), _uovo(Vector3(0.03, 0.03, 0.02), Vector3(-0.12, 0.21, 0.165), P.mat("smalto", P.CARTA))]
		"Casale di Scodosia": # il paese dei mobilieri
			for q in [[-0.17, 0.17], [0.17, 0.17]]: g.append(_c(0.022, 0.3, q[0], 0, q[1], _legno(), 0.03))
			for x in [-0.17, 0.17]: g.append(_b(0.045, 0.8, 0.045, x, 0, -0.15, _legno())); g.append(P.pezzo(P.palla(0.034), _oro(), Vector3(x, 0.82, -0.15)))
			for y in [0.48, 0.6, 0.71]: g.append(_b(0.32, 0.06, 0.025, 0, y, -0.15, _legno()))
			return g + [_b(0.42, 0.04, 0.42, 0, 0.3, 0.01, _legno()), _b(0.36, 0.05, 0.35, 0, 0.335, 0.01, _smalto("#c8141c"))]
		"Asigliano Veneto": # le pannocchie
			for q in [[-0.2, -0.35, 0.05], [0.02, 0.0, -0.02], [0.23, 0.35, 0.06]]:
				g.append(_uovo(Vector3(0.085, 0.27, 0.085), Vector3(q[0], 0.42, q[2]), _smalto("#ffc21f"), Vector3(0, 0, -q[1] * 0.6)))
				for s in [-1.0, 1.0]: g.append(_uovo(Vector3(0.055, 0.24, 0.08), Vector3(q[0] * 0.8 + s * 0.075, 0.27, q[2]), _foglia(), Vector3(0, 0, -q[1] * 0.6 - s * 0.3)))
				g.append(_c(0.02, 0.16, q[0] * 0.8, 0, q[2], _foglia()))
			return g
		"Orgiano": # la villa con le barchesse
			g = [_b(0.34, 0.42, 0.3, 0, 0, -0.08, _crema()), _tetto(0.36, 0.13, 0.38, 0, 0.43, -0.08, _tegole()), _b(0.86, 0.2, 0.2, 0, 0, -0.1, P.mat("carta", Color("#ffe0a8"))), _tetto(0.9, 0.09, 0.27, 0, 0.21, -0.1, _tegole()), _arco(0.09, 0.17, 0, 0, 0.08)]
			for k in 6: g.append(_arco(0.07, 0.13, [-0.37, -0.29, -0.21, 0.21, 0.29, 0.37][k], 0, 0.005))
			for x in [-0.1, 0.0, 0.1]: g.append(_b(0.05, 0.08, 0.02, x, 0.28, 0.075, _buio()))
			return g + [_cipresso(-0.33, 0, 0.22, 0.4), _cipresso(0.33, 0, 0.22, 0.4)]
		"Sossano": # le balle di fieno
			for q in [[-0.17, 0.15, 0.1], [0.19, 0.15, 0.05], [0.0, 0.41, 0.05]]:
				g.append(P.pezzo(F.disco(0.155, 0.28, 0.02, 24), P.mat("carta", Color("#f0c64a")), Vector3(q[0], q[1], q[2]), Vector3(PI / 2, 0, 0)))
				for r in [0.11, 0.05]: g.append(P.pezzo(F.disco(r, 0.29 + (0.11 - r) * 0.2, 0.002, 20), P.mat("carta", Color("#c99a2a") if r > 0.1 else Color("#f0c64a")), Vector3(q[0], q[1], q[2]), Vector3(PI / 2, 0, 0)))
			return g + [P.asta(Vector3(0.36, 0, 0.12), Vector3(0.3, 0.66, -0.02), 0.013, _legno())]
		"Agugliaro": # villa Saraceno: tre archi sotto il timpano
			g = [_b(0.76, 0.38, 0.36, 0, 0.04, -0.08, _crema()), _b(0.86, 0.04, 0.6, 0, 0, 0, _pietra()), _tetto(0.8, 0.17, 0.44, 0, 0.43, -0.08, _tegole()), _tetto(0.12, 0.13, 0.36, 0, 0.42, 0.1, _crema(), PI / 2), _b(0.3, 0.02, 0.14, 0, 0.04, 0.17, _pietra())]
			for x in [-0.1, 0.0, 0.1]: g.append(_arco(0.07, 0.25, x, 0.06, 0.105))
			for x in [-0.27, 0.27]: g.append(_b(0.07, 0.12, 0.02, x, 0.15, 0.105, _buio())); g.append(_b(0.07, 0.05, 0.02, x, 0.33, 0.105, _buio()))
			return g
		"Campiglia dei Berici": # i filari
			g = [_c(0.43, 0.05, 0, 0, 0, _prato())]
			for z in [-0.2, 0.0, 0.2]:
				for x in [-0.28, 0.0, 0.28]: g.append(_b(0.025, 0.36, 0.025, x, 0.04, z, _legno()))
				g.append(_uovo(Vector3(0.32, 0.075, 0.055), Vector3(0, 0.36, z), _foglia()))
				for x in [-0.2, -0.08, 0.08, 0.2]: g.append(_uovo(Vector3(0.028, 0.055, 0.028), Vector3(x, 0.26, z + 0.03), _smalto("#7b2a8f")))
			return g
		"Pojana Maggiore": # villa Pojana: l'arco con i cinque occhi
			g = [_b(0.74, 0.44, 0.36, 0, 0.03, -0.08, _crema()), _b(0.84, 0.03, 0.6, 0, 0, 0, _pietra()), _tetto(0.8, 0.14, 0.44, 0, 0.48, -0.08, _tegole()), _b(0.36, 0.5, 0.06, 0, 0.03, 0.12, _crema()), _tetto(0.08, 0.11, 0.42, 0, 0.53, 0.12, _tegole(), PI / 2), _arco(0.13, 0.27, 0, 0.03, 0.155)]
			for x in [-0.115, 0.115]: g.append(_b(0.05, 0.17, 0.02, x, 0.03, 0.155, _buio()))
			for k in 5: var a := PI * (0.14 + k * 0.18); g.append(_occhio(0.021, cos(a) * 0.125, 0.25 + sin(a) * 0.135, 0.155, _buio()))
			for x in [-0.27, 0.27]: g.append(_b(0.07, 0.12, 0.02, x, 0.2, 0.105, _buio()))
			return g
		"Solesino": return _chiesa(_mattone(), 0.62)
		"Ospedaletto Euganeo": # il santuario del Tresto, con il portico
			g = _chiesa(_crema(), 0.55) + [_b(0.44, 0.03, 0.16, -0.1, 0.2, 0.32, _tegole())]
			for x in [-0.28, -0.16, -0.04, 0.08]: g.append(_c(0.016, 0.2, x, 0, 0.38, _pietra()))
			return g
		"Conselve": # un grappolo grande così
			return [_c(0.2, 0.04, 0, 0, 0, _legno()), _b(0.035, 0.84, 0.035, -0.2, 0.0, -0.05, _legno()), _b(0.36, 0.03, 0.03, -0.04, 0.8, -0.05, _legno())] + _uva(0.03, 0.62, 0, 0.075, _smalto("#5d2391")) + [_c(0.014, 0.14, 0.03, 0.66, 0, _foglia()), _uovo(Vector3(0.14, 0.03, 0.1), Vector3(0.12, 0.75, 0.03), _foglia(), Vector3(0.5, 0, -0.3)), _uovo(Vector3(0.12, 0.03, 0.09), Vector3(-0.07, 0.75, 0.04), _foglia(), Vector3(0.5, 0, 0.3))]
		"Barbarano Mossano": # un mulino della valle dei mulini
			g = [_b(0.42, 0.42, 0.4, -0.14, 0, -0.05, _pietra()), _tetto(0.48, 0.19, 0.5, -0.14, 0.43, -0.05, _tegole()), _arco(0.11, 0.2, -0.2, 0, 0.155), _b(0.07, 0.08, 0.02, -0.04, 0.25, 0.155, _luce()), _b(0.86, 0.03, 0.24, 0, 0, 0.29, _smalto("#2f86d6"))]
			var ruota := P.gruppo([P.pezzo(F.disco(0.04, 0.16, 0.005, 14), _buio())])
			for k in 10: var a := k * TAU / 10; ruota.add_child(P.pezzo(F.scatola(Vector3(0.022, 0.12, 0.24), 0.004, 1), _legno(), Vector3(cos(a), 0, sin(a)) * 0.13, Vector3(0, -a + PI / 2, 0))); ruota.add_child(P.pezzo(F.scatola(Vector3(0.09, 0.14, 0.02), 0.004, 1), _legno(), Vector3(cos(a), 0, sin(a)) * 0.24, Vector3(0, -a, 0)))
			ruota.position = Vector3(0.16, 0.28, 0.25); ruota.rotation.x = PI / 2; g.append(ruota)
			return g
		"Noventa Vicentina": # villa Barbarigo, alta e con le logge
			g = [_b(0.46, 0.66, 0.34, 0, 0, -0.1, _crema()), _tetto(0.52, 0.14, 0.42, 0, 0.67, -0.1, _tegole()), _b(0.84, 0.24, 0.26, 0, 0, -0.12, P.mat("carta", Color("#ffe0a8"))), _b(0.88, 0.025, 0.3, 0, 0.24, -0.12, _tegole())]
			for y in [0.0, 0.25]:
				g.append(_b(0.4, 0.02, 0.14, 0, y + 0.22, 0.13, _pietra())); g.append(_b(0.36, 0.2, 0.02, 0, y + 0.01, 0.075, _buio()))
				for k in 5: g.append(_c(0.014, 0.2, (k - 2) * 0.092, y + 0.02, 0.18, _crema()))
			for x in [-0.13, 0.0, 0.13]: g.append(_b(0.05, 0.08, 0.02, x, 0.54, 0.075, _buio()))
			return g
		"Lonigo": # la Rocca Pisana: un cubo con la cupola
			g = [_c(0.43, 0.09, 0, 0, 0, _prato(), 0.38), _b(0.5, 0.32, 0.46, 0, 0.09, -0.02, _crema()), _b(0.54, 0.03, 0.5, 0, 0.41, -0.02, _pietra()), _c(0.19, 0.09, 0, 0.44, -0.02, _crema(), -1.0, 8), _uovo(Vector3(0.18, 0.13, 0.18), Vector3(0, 0.53, -0.02), _tegole()), _c(0.03, 0.06, 0, 0.65, -0.02, _crema()), _tetto(0.05, 0.09, 0.28, 0, 0.36, 0.22, _pietra(), PI / 2), _b(0.24, 0.24, 0.02, 0, 0.11, 0.21, _buio()), _b(0.34, 0.04, 0.12, 0, 0.09, 0.27, _pietra())]
			for k in 4: g.append(_c(0.015, 0.23, (k - 1.5) * 0.075, 0.12, 0.23, _crema()))
			return g
		"Montagnana": # le mura
			g = _merlata(0.8, 0.26, 0.1, 0, 0, 0, _mattone()) + [_arco(0.15, 0.22, 0, 0, 0.055)]
			for x in [-0.34, 0.34]: g += _merlata(0.2, 0.44, 0.2, x, 0, 0, _mattone())
			return g + _merlata(0.22, 0.62, 0.2, 0.0, 0, -0.14, _mattone()) + [_uovo(Vector3(0.42, 0.02, 0.13), Vector3(0, 0.005, 0.24), _prato())]
		"Monselice": # il mastio in cima alla rocca
			return _colle(0.36) + _merlata(0.2, 0.34, 0.2, 0, 0.34, -0.02, _pietra()) + [_arco(0.06, 0.12, 0, 0.36, 0.085), _b(0.13, 0.07, 0.1, 0.24, 0.12, 0.2, _crema()), _tetto(0.15, 0.05, 0.13, 0.24, 0.19, 0.2, _tegole()), _cipresso(-0.24, 0.12, 0.17, 0.22), _cipresso(-0.31, 0.1, 0.02, 0.2)]
		"Este": # il castello carrarese
			g = _merlata(0.84, 0.2, 0.08, 0, 0, 0.16, _mattone()) + _merlata(0.26, 0.5, 0.24, 0, 0, -0.14, _mattone()) + [_arco(0.14, 0.17, 0, 0, 0.205), _arco(0.06, 0.12, 0, 0.32, -0.015), _uovo(Vector3(0.4, 0.05, 0.16), Vector3(0, 0, -0.12), _prato())]
			for x in [-0.36, 0.36]: g += _merlata(0.14, 0.34, 0.14, x, 0, 0.16, _mattone())
			return g
		"Baone": # villa Beatrice sul monte Gemola
			return _colle(0.34) + [_b(0.3, 0.18, 0.16, 0, 0.34, 0, _crema()), _tetto(0.33, 0.08, 0.21, 0, 0.53, 0, _tegole()), _arco(0.05, 0.1, 0, 0.34, 0.085), _b(0.035, 0.05, 0.02, -0.09, 0.42, 0.083, _buio()), _b(0.035, 0.05, 0.02, 0.09, 0.42, 0.083, _buio()), _cipresso(-0.21, 0.23, 0.06, 0.3), _cipresso(0.21, 0.23, 0.06, 0.3), _cipresso(-0.28, 0.1, 0.18, 0.2), _uovo(Vector3(0.08, 0.07, 0.08), Vector3(0.26, 0.16, 0.2), P.mat("pelo", Color("#9db86a")))]
		"Arquà Petrarca": # la tomba del Petrarca, di marmo rosso
			var marmo := P.mat("carta", Color("#d98a78"))
			for x in [-0.22, 0.22]: for z in [-0.1, 0.1]: g.append(_b(0.07, 0.24, 0.07, x, 0.1, z, marmo))
			return g + [_b(0.8, 0.05, 0.56, 0, 0, 0, _pietra()), _b(0.68, 0.05, 0.44, 0, 0.05, 0, _pietra()), _b(0.64, 0.2, 0.32, 0, 0.34, 0, marmo), _b(0.7, 0.035, 0.38, 0, 0.54, 0, marmo), _tetto(0.7, 0.13, 0.36, 0, 0.59, 0, marmo), P.pezzo(P.palla(0.045), _oro(), Vector3(0, 0.75, 0))]
	return [_b(0.4, 0.3, 0.34, 0, 0, 0, _crema()), _tetto(0.46, 0.16, 0.42, 0, 0.31, 0, _tegole()), _arco(0.1, 0.18, 0, 0, 0.175)] # un paese nuovo in data.js: una casa qualunque

## Tutti i pezzi dello stesso materiale diventano un solido solo: quaranta modellini costano poco alla scheda video.
static func fondi(radice: Node3D) -> Node3D:
	var per := {}
	_raccogli(radice, Transform3D.IDENTITY, per)
	var n := Node3D.new()
	for m in per:
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = per[m][0]; a[Mesh.ARRAY_NORMAL] = per[m][1]; a[Mesh.ARRAY_INDEX] = per[m][2]
		var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); n.add_child(P.pezzo(mesh, m))
	radice.free()
	return n
static func _raccogli(n: Node3D, da: Transform3D, per: Dictionary) -> void:
	var t := da * n.transform
	if n is MeshInstance3D:
		if not per.has(n.material_override): per[n.material_override] = [PackedVector3Array(), PackedVector3Array(), PackedInt32Array()]
		var q: Array = per[n.material_override]
		var a: Array = n.mesh.surface_get_arrays(0)
		var base: int = q[0].size()
		q[0].append_array(t * a[Mesh.ARRAY_VERTEX])
		var b := t.basis.inverse().transposed()
		for v in a[Mesh.ARRAY_NORMAL]: q[1].append((b * v).normalized())
		for k in a[Mesh.ARRAY_INDEX]: q[2].append(base + k)
	for f in n.get_children(): _raccogli(f, t, per)

## Il modellino della casella `c`, sulla sua basetta del colore del gruppo.
static func modello(c: Dictionary, tinta: Color) -> Node3D:
	return fondi(P.gruppo([P.pezzo(F.scatola(Vector3(0.96, 0.1, 0.96), 0.03, 2), P.mat("gomma", Color("#141518")), Vector3(0, -0.07, 0)), P.pezzo(F.scatola(Vector3(0.88, 0.04, 0.88), 0.012, 1), P.mat("carta", tinta), Vector3(0, -0.018, 0)), P.gruppo(_di(c))]))
