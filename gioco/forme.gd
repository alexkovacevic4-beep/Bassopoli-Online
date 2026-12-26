extends RefCounted
## Solidi costruiti dal codice, con gli spigoli smussati: è lì che la luce fa vedere il materiale.

static func tri(st: SurfaceTool, v: Array, n: Array, uv: Array = []) -> void:
	var ordine := [0, 1, 2]
	if (v[1] - v[0]).cross(v[2] - v[0]).dot(n[0] + n[1] + n[2]) > 0.0: ordine = [0, 2, 1]
	for i in ordine:
		st.set_normal(n[i])
		st.set_uv(uv[i] if uv.size() == 3 else Vector2.ZERO)
		st.add_vertex(v[i])

static func quad(st: SurfaceTool, v: Array, n: Array, uv: Array = []) -> void:
	tri(st, [v[0], v[1], v[2]], [n[0], n[1], n[2]], [uv[0], uv[1], uv[2]] if uv.size() == 4 else [])
	tri(st, [v[0], v[2], v[3]], [n[0], n[2], n[3]], [uv[0], uv[2], uv[3]] if uv.size() == 4 else [])

static func _inizio() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

static func _fine(st: SurfaceTool) -> ArrayMesh:
	st.index()
	return st.commit()

## Scatola con gli spigoli arrotondati.
static func scatola(m: Vector3, r := 0.02, passi := 3) -> ArrayMesh:
	var st := _inizio()
	var h := m * 0.5
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.98)
	for asse in 3:
		var a := (asse + 1) % 3
		var b := (asse + 2) % 3
		var ca: Array[float] = []
		var cb: Array[float] = []
		for k in passi + 1:
			ca.append(-h[a] + r * k / passi); cb.append(-h[b] + r * k / passi)
		for k in passi + 1:
			ca.append(h[a] - r + r * k / passi); cb.append(h[b] - r + r * k / passi)
		for verso in [-1.0, 1.0]:
			var pv := []
			var pn := []
			for i in ca.size():
				for j in cb.size():
					var p := Vector3.ZERO
					p[asse] = h[asse] * verso; p[a] = ca[i]; p[b] = cb[j]
					var dentro := p.clamp(-(h - Vector3.ONE * r), h - Vector3.ONE * r)
					var n := (p - dentro).normalized()
					pv.append(dentro + n * r); pn.append(n)
			var w := cb.size()
			for i in ca.size() - 1:
				for j in w - 1:
					var q := [i * w + j, (i + 1) * w + j, (i + 1) * w + j + 1, i * w + j + 1]
					quad(st, q.map(func(k): return pv[k]), q.map(func(k): return pn[k]))
	return _fine(st)

## Solido di rotazione da un profilo (raggio, altezza). Gli angoli stretti restano vivi.
static func tornio(profilo: Array, lati := 40) -> ArrayMesh:
	var st := _inizio()
	var ns: Array[Vector2] = []
	for i in profilo.size() - 1:
		var d: Vector2 = profilo[i + 1] - profilo[i]
		ns.append(Vector2(d.y, -d.x).normalized())
	for i in ns.size():
		var n0 := ns[i]
		var n1 := ns[i]
		if i > 0 and ns[i - 1].dot(ns[i]) > 0.6: n0 = (ns[i - 1] + ns[i]).normalized()
		if i < ns.size() - 1 and ns[i + 1].dot(ns[i]) > 0.6: n1 = (ns[i + 1] + ns[i]).normalized()
		for k in lati:
			var a := TAU * k / lati
			var b := TAU * (k + 1) / lati
			var f := func(p: Vector2, ang: float): return Vector3(p.x * cos(ang), p.y, p.x * sin(ang))
			quad(st, [f.call(profilo[i], a), f.call(profilo[i], b), f.call(profilo[i + 1], b), f.call(profilo[i + 1], a)], [f.call(n0, a), f.call(n0, b), f.call(n1, b), f.call(n1, a)])
	return _fine(st)

static func disco(r: float, alto: float, smusso := 0.012, lati := 40) -> ArrayMesh:
	return tornio([Vector2(0.0001, -alto / 2), Vector2(r - smusso, -alto / 2), Vector2(r - smusso * 0.3, -alto / 2 + smusso * 0.3), Vector2(r, -alto / 2 + smusso), Vector2(r, alto / 2 - smusso), Vector2(r - smusso * 0.3, alto / 2 - smusso * 0.3), Vector2(r - smusso, alto / 2), Vector2(0.0001, alto / 2)], lati)

## Tetto a due falde, colmo lungo x, appoggiato su y = 0.
static func tetto(x: float, y: float, z: float, spesso := 0.03) -> ArrayMesh:
	var st := _inizio()
	var s := [Vector2(-z / 2, 0), Vector2(0, y), Vector2(z / 2, 0), Vector2(z / 2, -spesso), Vector2(-z / 2, -spesso)]
	for i in s.size():
		var a: Vector2 = s[i]
		var b: Vector2 = s[(i + 1) % s.size()]
		var d := (b - a).normalized()
		var n := Vector3(0, d.x, -d.y)
		quad(st, [Vector3(-x / 2, a.y, a.x), Vector3(x / 2, a.y, a.x), Vector3(x / 2, b.y, b.x), Vector3(-x / 2, b.y, b.x)], [n, n, n, n])
	for v in [-1.0, 1.0]:
		var n := Vector3(v, 0, 0)
		for i in range(1, s.size() - 1):
			tri(st, [Vector3(v * x / 2, s[0].y, s[0].x), Vector3(v * x / 2, s[i].y, s[i].x), Vector3(v * x / 2, s[i + 1].y, s[i + 1].x)], [n, n, n])
	return _fine(st)

## Un foglio spesso ritagliato lungo una curva chiusa (x, z), con il bordo smussato.
static func sagoma(punti: PackedVector2Array, y0: float, y1: float, smusso: float) -> ArrayMesh:
	var st := _inizio()
	if Geometry2D.is_polygon_clockwise(punti): punti.reverse()
	var n := punti.size()
	var norm := []
	for i in n:
		var d := (punti[(i + 1) % n] - punti[(i - 1 + n) % n]).normalized()
		norm.append(Vector2(d.y, -d.x))
	var c := Vector2.ZERO
	for p in punti: c += p / n
	if (punti[0] - c).dot(norm[0]) < 0: norm = norm.map(func(v): return -v)
	var cima := PackedVector2Array()
	for i in n: cima.append(punti[i] - norm[i] * smusso)
	var in3 := func(p: Vector2, y: float): return Vector3(p.x, y, p.y)
	var su := Vector3.UP
	for i in n:
		var j := (i + 1) % n
		var a: Vector3 = in3.call(norm[i], 0.0)
		var b: Vector3 = in3.call(norm[j], 0.0)
		quad(st, [in3.call(punti[i], y0), in3.call(punti[j], y0), in3.call(punti[j], y1 - smusso), in3.call(punti[i], y1 - smusso)], [a, b, b, a])
		quad(st, [in3.call(punti[i], y1 - smusso), in3.call(punti[j], y1 - smusso), in3.call(cima[j], y1), in3.call(cima[i], y1)], [a, b, su, su])
	var idx := Geometry2D.triangulate_polygon(cima)
	for i in range(0, idx.size(), 3):
		tri(st, [in3.call(cima[idx[i]], y1), in3.call(cima[idx[i + 1]], y1), in3.call(cima[idx[i + 2]], y1)], [su, su, su])
	return _fine(st)

## Un nastro bombato lungo una linea: il fiume.
static func nastro(p: Array, largo: float, alto: float, y: float) -> ArrayMesh:
	var st := _inizio()
	var righe := []
	var s := 0.0
	for i in p.size():
		var t: Vector2 = (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
		var l := Vector2(t.y, -t.x)
		if i > 0: s += p[i].distance_to(p[i - 1])
		var riga := []
		for k in 7:
			var u := k / 6.0
			var x := u * 2.0 - 1.0
			var q: Vector2 = p[i] + l * x * largo / 2
			var n := Vector3(l.x * x * 0.5, 1.0, l.y * x * 0.5).normalized()
			riga.append([Vector3(q.x, y + alto * (1.0 - x * x), q.y), n, Vector2(u, s)])
		righe.append(riga)
	for i in righe.size() - 1:
		for k in 6:
			var q := [righe[i][k], righe[i][k + 1], righe[i + 1][k + 1], righe[i + 1][k]]
			quad(st, q.map(func(e): return e[0]), q.map(func(e): return e[1]), q.map(func(e): return e[2]))
	return _fine(st)

## Un bordo rettangolare sottile: evidenzia una casella.
static func cornice(w: float, d: float, largo: float, alto: float) -> ArrayMesh:
	var st := _inizio()
	for q in [[0.0, -(d - largo) / 2, w, largo], [0.0, (d - largo) / 2, w, largo], [-(w - largo) / 2, 0.0, largo, d - largo * 2], [(w - largo) / 2, 0.0, largo, d - largo * 2]]:
		var b := BoxMesh.new(); b.size = Vector3(q[2], alto, q[3])
		st.append_from(b, 0, Transform3D(Basis.IDENTITY, Vector3(q[0], alto / 2, q[1])))
	return st.commit()

## Un pezzo di cilindro con l'immagine distesa sopra: le etichette. `giro` è quanto gira attorno, 0 guarda verso +z.
static func etichetta(r: float, y0: float, y1: float, giro := TAU, passi := 40) -> ArrayMesh:
	var st := _inizio()
	for k in passi:
		var v := []
		var n := []
		var uv := []
		for q in [[k, y0], [k + 1, y0], [k + 1, y1], [k, y1]]:
			var a: float = (float(q[0]) / passi - 0.5) * giro
			n.append(Vector3(sin(a), 0, cos(a))); v.append(Vector3(sin(a) * r, q[1], cos(a) * r)); uv.append(Vector2(float(q[0]) / passi, 1.0 if q[1] == y0 else 0.0))
		quad(st, v, n, uv)
	return _fine(st)
