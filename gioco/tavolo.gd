class_name Tavolo
extends Node3D
## Il tavolo in 3D: mostra lo stato della partita e ne anima gli eventi. Non conosce le regole, decide tutto il server.
signal casella_toccata(i: int)
signal timbrata(i: int) # il timbro ha appena toccato la carta
const F := preload("res://forme.gd")
const P := preload("res://pezzi.gd")
const PANORAMA := {"mira": Vector3(0, 0, 1.75), "dist": 32.0, "alto": 56.0, "giro": 0.0}
const LIVELLI := ["alta", "media", "bassa"]

var dati: Dictionary # gioco.json
var mappa: Dictionary # mappa.json
var occhio := Camera3D.new()
var attributi := CameraAttributesPractical.new()
var amb := Environment.new()
var sole: DirectionalLight3D
var vista := PANORAMA.duplicate()
var voluta := PANORAMA.duplicate()
var mossa_giro := 0.0 # quanto il giocatore ha spostato la telecamera rispetto a quella automatica
var mossa_alto := 0.0
var zoom := 1.0
var scarto := 0.0 # sposta il tabellone a sinistra quando a destra è aperto un pannello
var vetrina := true # nel menu la telecamera gira piano intorno al tavolo
var tempo := 0.0

var pedine := {}
var pos := {}
var edifici := {}
var segni := {}
var dadi: Array[Node3D] = []
var lanci: Array = []
var anello: MeshInstance3D
var cornice: MeshInstance3D
var carrozze: Array = []
var corsa := -1.0
var linea: Array = []
var ponte_in := Vector2.ZERO
var fumo: GPUParticles3D
var nebbia: FogMaterial
var impronta: Texture2D # la scritta VENDUTO
var scossa := 0.0

func tavolo(p) -> Vector2: return Vector2(p[0], p[1]) * 9.0 / float(mappa.mappa) - Vector2(4.5, 4.5)
func _immagine(nome: String) -> Texture2D:
	var i: Image = load("res://dati/" + nome).get_image()
	if i.is_compressed(): i.decompress()
	i.generate_mipmaps()
	return ImageTexture.create_from_image(i)
func _metti(n: Node3D, x: float, z: float, giro := 0.0, y := 0.0, scala := 1.0) -> Node3D:
	n.position = Vector3(x, y, z); n.rotation.y = giro; n.scale = Vector3.ONE * scala
	add_child(n)
	return n
func _pausa(s: float) -> void: await get_tree().create_timer(s).timeout

func prepara(d: Dictionary, qualita: String) -> void:
	dati = d
	mappa = JSON.parse_string(FileAccess.get_file_as_string("res://dati/mappa.json"))
	impronta = _immagine("venduto.png")
	var f := FileAccess.open("res://dati/dadi.bin", FileAccess.READ)
	lanci = f.get_var(); f.close()
	_luci(); _piano(); _paesaggio(); _pezzi()
	occhio.fov = 25; occhio.near = 0.2; occhio.far = 200; occhio.attributes = attributi
	add_child(occhio)
	metti_qualita(qualita)
	get_window().size_changed.connect(_scala)

# ---------- luce e qualità ----------

func _luci() -> void:
	var cielo := Sky.new()
	var sm := ShaderMaterial.new(); sm.shader = load("res://stanza.gdshader")
	cielo.sky_material = sm; cielo.radiance_size = Sky.RADIANCE_SIZE_512
	amb.background_mode = Environment.BG_SKY; amb.sky = cielo
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	amb.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	amb.tonemap_mode = Environment.TONE_MAPPER_LINEAR # così i colori restano quelli disegnati, senza sbiadire
	amb.adjustment_enabled = true; amb.adjustment_saturation = 1.14
	amb.sdfgi_min_cell_size = 0.06; amb.sdfgi_cascades = 6; amb.sdfgi_use_occlusion = true; amb.sdfgi_energy = 0.55; amb.sdfgi_bounce_feedback = 0.3
	amb.ssao_radius = 0.5; amb.ssao_intensity = 2.2; amb.ssil_radius = 1.6
	amb.ssr_max_steps = 96; amb.ssr_fade_out = 4.0
	amb.glow_intensity = 0.35; amb.glow_bloom = 0.0; amb.glow_hdr_threshold = 1.6
	amb.volumetric_fog_density = 0.0; amb.volumetric_fog_length = 48; amb.volumetric_fog_ambient_inject = 0.6
	var e := WorldEnvironment.new(); e.environment = amb
	add_child(e)
	var lampada := SpotLight3D.new()
	lampada.position = Vector3(7.5, 11.5, -6.0); lampada.light_color = Color("#fff8ee"); lampada.light_energy = 9.0
	lampada.spot_range = 45; lampada.spot_angle = 48; lampada.spot_attenuation = 1.0; lampada.spot_angle_attenuation = 1.6
	lampada.light_size = 0.35; lampada.light_specular = 0.5; lampada.shadow_enabled = true; lampada.shadow_bias = 0.02; lampada.shadow_normal_bias = 0.6
	add_child(lampada); lampada.look_at(Vector3.ZERO, Vector3.FORWARD)
	sole = DirectionalLight3D.new()
	sole.light_color = Color("#cfe3ff"); sole.light_energy = 0.2; sole.light_angular_distance = 2.5
	sole.directional_shadow_max_distance = 60; sole.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sole); sole.position = Vector3(-10, 9, -5); sole.look_at(Vector3.ZERO)

var livello := "alta"
func metti_qualita(nome: String) -> void:
	livello = nome if nome in LIVELLI else "alta"
	var alta := livello == "alta"
	var bassa := livello == "bassa"
	amb.sdfgi_enabled = alta; amb.ssil_enabled = alta; amb.ssr_enabled = alta
	amb.ssao_enabled = not bassa; amb.glow_enabled = not bassa
	amb.ambient_light_energy = 0.3 if alta else 0.42 # senza luce rimbalzata serve un po' più di fondo
	sole.shadow_enabled = not bassa
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if bassa else Viewport.MSAA_4X
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if bassa else Viewport.SCREEN_SPACE_AA_DISABLED
	_scala()
## Sugli schermi grandi la scena si calcola più piccola e si ingrandisce: le scritte dell'interfaccia restano nitide.
func _scala() -> void:
	var v := get_viewport()
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	v.scaling_3d_scale = clampf({"alta": 1440.0, "media": 1080.0, "bassa": 720.0}[livello] / maxf(1.0, get_window().size.y), 0.3, 1.0)

# ---------- cose ferme ----------

func _piano() -> void:
	var piano := PlaneMesh.new(); piano.size = Vector2(90, 90)
	var legno := ShaderMaterial.new(); legno.shader = load("res://legno.gdshader")
	add_child(P.pezzo(piano, legno, Vector3(0, -0.42, 0)))
	add_child(P.pezzo(F.scatola(Vector3(12.36, 0.41, 12.36), 0.07, 5), P.mat("legno", Color("#141518")), Vector3(0, -0.215, 0)))
	var m := StandardMaterial3D.new()
	m.albedo_texture = _immagine("carta.png"); m.roughness = 0.62; m.metallic_specular = 0.22
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var foglio := PlaneMesh.new(); foglio.size = Vector2(12, 12)
	add_child(P.pezzo(foglio, m))

func _paesaggio() -> void:
	var acqua := ShaderMaterial.new(); acqua.shader = load("res://acqua.gdshader")
	add_child(P.pezzo(F.nastro(mappa.adige.filter(func(p): return p[0] > 1 and p[0] < 771).map(tavolo), 0.175, 0.035, 0.002), acqua))
	# il ponte della ferrovia
	ponte_in = tavolo([539.3, 568])
	var ponte := P.gruppo([P.pezzo(F.scatola(Vector3(0.2, 0.025, 0.34), 0.008), P.mat("legno", Color("#6b7378")), Vector3(0, 0.055, 0))])
	for z in [-1.0, 1.0]: ponte.add_child(P.pezzo(F.scatola(Vector3(0.025, 0.08, 0.38), 0.008), P.mat("smalto", P.ROSSO), Vector3(z * 0.11, 0.08, 0)))
	for k in 5: ponte.add_child(P.pezzo(F.scatola(Vector3(0.17, 0.012, 0.03), 0.004), P.mat("carta", P.CARTA), Vector3(0, 0.072, (k - 2) * 0.07)))
	_metti(ponte, ponte_in.x, ponte_in.y, 0.12)
	# i Colli Euganei, a strati di cartone; la prima curva è già stampata sulla carta
	var livelli := [0, 0, 1, 2, 1, 2, 1]
	for i in range(1, mappa.colli.size()):
		var y0: float = livelli[i] * 0.12
		add_child(P.pezzo(F.sagoma(PackedVector2Array(mappa.colli[i].punti.map(tavolo)), y0 - 0.02, y0 + 0.12, 0.03), P.mat("carta", Color(mappa.colli[i].colore))))
	var mattone := P.mat("carta", Color("#f2a06c"))
	var tegole := P.mat("carta", Color("#e8301f"))
	var intonaco := P.mat("carta", P.CARTA)
	var luce := P.mat("luce", Color("#ffb347"))
	var porta := P.mat("legno", Color("#3c2415"))
	var ottone := P.mat("metallo", Color("#d8ae55"))
	var chiesa := P.gruppo([P.pezzo(F.scatola(Vector3(0.42, 1.25, 0.42), 0.02), mattone, Vector3(0, 0.625, 0)), P.pezzo(F.scatola(Vector3(0.5, 0.07, 0.5), 0.015), intonaco, Vector3(0, 1.28, 0)), P.pezzo(F.scatola(Vector3(0.36, 0.3, 0.36), 0.015), mattone, Vector3(0, 1.46, 0)), P.pezzo(F.scatola(Vector3(0.16, 0.2, 0.37), 0.01), luce, Vector3(0, 1.46, 0)),
		P.pezzo(F.tornio([Vector2(0.33, 0), Vector2(0.0001, 0.52)], 4), tegole, Vector3(0, 1.61, 0), Vector3(0, PI / 4, 0)), P.asta(Vector3(0, 2.1, 0), Vector3(0, 2.36, 0), 0.014, ottone), P.asta(Vector3(-0.07, 2.27, 0), Vector3(0.07, 2.27, 0), 0.014, ottone),
		P.pezzo(F.scatola(Vector3(0.62, 0.55, 0.9), 0.02), intonaco, Vector3(0.62, 0.275, 0.05)), P.pezzo(F.tetto(0.98, 0.32, 0.76, 0.05), tegole, Vector3(0.62, 0.58, 0.05), Vector3(0, PI / 2, 0)), P.pezzo(F.scatola(Vector3(0.16, 0.28, 0.02), 0.006), porta, Vector3(0.62, 0.14, 0.505)), P.pezzo(F.disco(0.07, 0.02, 0.004), luce, Vector3(0.62, 0.46, 0.505), Vector3(PI / 2, 0, 0))])
	var a := tavolo([690, 470]); _metti(chiesa, a.x, a.y, 0, 0, 0.5)
	var casolare := P.gruppo([P.pezzo(F.scatola(Vector3(0.8, 0.4, 0.45), 0.02), mattone, Vector3(0, 0.2, 0)), P.pezzo(F.tetto(0.9, 0.24, 0.58, 0.04), tegole, Vector3(0, 0.42, 0)), P.pezzo(F.scatola(Vector3(0.13, 0.22, 0.02), 0.006), porta, Vector3(0.1, 0.11, 0.23)), P.pezzo(F.scatola(Vector3(0.11, 0.11, 0.02), 0.006), luce, Vector3(-0.2, 0.22, 0.228)),
		P.pezzo(F.disco(0.16, 0.62, 0.02), P.mat("metallo", Color("#b9c4c6")), Vector3(0.64, 0.31, -0.05)), P.pezzo(F.tornio([Vector2(0.165, 0), Vector2(0.0001, 0.14)], 32), P.mat("metallo", Color("#8fa9b1")), Vector3(0.64, 0.62, -0.05))])
	var b := tavolo([680, 225]); _metti(casolare, b.x, b.y, 0, 0, 0.75)
	for i in 5:
		var h := 0.62 + (i * 7 % 5) * 0.06
		var t := tavolo([658 + i * 23, 120 - i * 3])
		add_child(P.pezzo(P.palla(0.09), P.mat("pelo", Color("#1f9a45")), Vector3(t.x, h * 0.38 + 0.04, t.y), Vector3.ZERO, Vector3(1, h * 4.0, 1))); add_child(P.asta(Vector3(t.x, 0, t.y), Vector3(t.x, 0.12, t.y), 0.014, porta))
	for q in [["imprevisti.png", -3.55, 0.05], ["probabilita.png", 3.55, -0.04]]:
		for k in 9: _metti(P.pezzo(F.scatola(Vector3(1.05, 0.024, 1.4), 0.008, 2), P.mat("carta", P.CARTA if k % 2 else Color("#f7941d") if q[1] < 0 else Color("#35b4f0"))), q[1] + sin(k * 2.3) * 0.012, 3.5 + cos(k * 1.7) * 0.012, q[2] + sin(k * 3.1) * 0.02, 0.014 + k * 0.026)
		var dm := StandardMaterial3D.new(); dm.albedo_texture = _immagine(q[0]); dm.roughness = 0.35
		var dp := PlaneMesh.new(); dp.size = Vector2(1.03, 1.38)
		_metti(P.pezzo(dp, dm), q[1] + sin(8 * 2.3) * 0.012, 3.5 + cos(8 * 1.7) * 0.012, q[2] + sin(8 * 3.1) * 0.02, 0.2355)

func _pezzi() -> void:
	for i in 2:
		var d := P.dado_finto(); add_child(d); dadi.append(d)
	_ferma_dadi([3, 5])
	anello = MeshInstance3D.new()
	var t := TorusMesh.new(); t.inner_radius = 0.35; t.outer_radius = 0.41; t.rings = 48; t.ring_segments = 10
	anello.mesh = t; anello.material_override = P.mat("luce", Color("#ffb02e")); anello.visible = false; add_child(anello)
	cornice = MeshInstance3D.new(); cornice.visible = false; cornice.material_override = P.mat("luce", Color("#ffb02e")); add_child(cornice)
	carrozze = P.carrozze()
	for c in carrozze: _metti(c, 0, 0, 0, 0, 1.2); c.visible = false
	fumo = _sbuffi(60, 1.6, false); add_child(fumo)
	_metti(P.pezzo(F.disco(1.05, 0.12, 0.03, 64), P.mat("carta", Color("#c8141c"))), 8.3, -4.6, 0, -0.36)
	_metti(P.pezzo(F.disco(0.9, 0.13, 0.02, 64), P.mat("carta", Color("#fff3d6"))), 8.3, -4.6, 0, -0.36)
	_metti(P.bicchiere(), 8.3, -4.6, 0.9, -0.29, 5.6)
	var v := FogVolume.new(); v.size = Vector3(17, 1.5, 17); v.position.y = 0.35
	nebbia = FogMaterial.new(); nebbia.density = 0.0; nebbia.albedo = Color("#dfe8ea"); nebbia.edge_fade = 0.35; nebbia.height_falloff = 1.6
	var n3 := NoiseTexture3D.new(); n3.width = 64; n3.height = 32; n3.depth = 64; n3.seamless = true; var nn := FastNoiseLite.new(); nn.frequency = 0.035; n3.noise = nn; nebbia.density_texture = n3
	v.material = nebbia; add_child(v)

func _sbuffi(quanti: int, durata: float, colpo: bool) -> GPUParticles3D:
	var f := GPUParticles3D.new(); f.amount = quanti; f.lifetime = durata; f.emitting = false; f.one_shot = colpo; f.explosiveness = 0.9 if colpo else 0.0; f.local_coords = false
	var pm := ParticleProcessMaterial.new(); pm.direction = Vector3.UP; pm.spread = 80 if colpo else 14; pm.initial_velocity_min = 0.4; pm.initial_velocity_max = 0.9; pm.gravity = Vector3(0.15, 0.1, 0)
	if colpo: pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 0.2
	var cu := Curve.new(); cu.max_value = 3; cu.add_point(Vector2(0, 0.35)); cu.add_point(Vector2(1, 2.6)); var cs := CurveTexture.new(); cs.curve = cu; pm.scale_curve = cs
	var gr := Gradient.new(); gr.set_color(0, Color(0.95, 0.95, 0.95, 0.5)); gr.set_color(1, Color(0.9, 0.92, 0.95, 0)); var gt := GradientTexture1D.new(); gt.gradient = gr; pm.color_ramp = gt
	f.process_material = pm
	var qm := QuadMesh.new(); qm.size = Vector2(0.2, 0.2)
	var fm := StandardMaterial3D.new(); fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; fm.vertex_color_use_as_albedo = true
	var tg := GradientTexture2D.new(); tg.fill = GradientTexture2D.FILL_RADIAL; tg.fill_from = Vector2(0.5, 0.5); tg.fill_to = Vector2(1, 0.5); var gg := Gradient.new(); gg.set_color(0, Color.WHITE); gg.set_color(1, Color(1, 1, 1, 0)); tg.gradient = gg; fm.albedo_texture = tg
	qm.material = fm; f.draw_pass_1 = qm
	return f
func _nuvola(p: Vector3) -> void:
	var f := _sbuffi(26, 0.9, true); add_child(f); f.position = p; f.emitting = true
	get_tree().create_timer(2.0).timeout.connect(f.queue_free)

# ---------- stato della partita ----------

func svuota() -> void:
	for x in pedine.values(): x.queue_free()
	for e in edifici.values(): for x in e.pezzi: x.queue_free()
	for x in segni.values(): x.nodo.queue_free()
	pedine = {}; pos = {}; edifici = {}; segni = {}
	anello.visible = false; cornice.visible = false

## Allinea il tavolo allo stato. `m` è il messaggio "stanza" del server.
func aggiorna(m: Dictionary) -> void:
	var s = m.partita
	if s == null: svuota(); return
	var persona := {}
	for g in m.giocatori: persona[g.id] = g
	for k in s.proprieta:
		var i := int(k)
		var p: Dictionary = s.proprieta[k]
		_segna(i, p, colore_di(persona[p.di].pedina) if p.di != null else null)
		_costruisci(i, p.case)
	for g in s.giocatori:
		if g.fallito:
			if pedine.has(g.id):
				var via: Node3D = pedine[g.id]
				var t := create_tween(); t.tween_property(via, "scale", Vector3.ONE * 0.01, 0.8); t.tween_callback(via.queue_free)
				pedine.erase(g.id); pos.erase(g.id)
			continue
		pos[g.id] = g.pos
		if not pedine.has(g.id):
			pedine[g.id] = P.pedina(persona[g.id].pedina, colore_di(persona[g.id].pedina)); add_child(pedine[g.id])
			pedine[g.id].position.y = -1 # appena creata: si posa senza animazione
	if s.dadi != null and not m.get("anima", false): _ferma_dadi(s.dadi)
	_schiera()
	var chi: Dictionary = s.giocatori[s.turno]
	var c: Dictionary = mappa.caselle[int(chi.pos)]
	cornice.visible = s.fase != "finita"
	cornice.position = Vector3(c.x, 0, c.z); cornice.mesh = F.cornice(c.w, c.d, 0.05, 0.03)
	anello.visible = pedine.has(chi.id) and s.fase != "finita"
	anello.set_meta("di", chi.id)
func colore_di(pedina: String) -> Color:
	for p in dati.pedine: if p.id == pedina: return Color(p.colore)
	return Color.GRAY

func _posto(id: String) -> Dictionary:
	var i: int = pos[id]
	var qui := pos.keys().filter(func(x): return pos[x] == i)
	var k := qui.find(id)
	var n := qui.size()
	var c: Dictionary = mappa.caselle[i]
	var righe := ceili(n / 2.0)
	var a := 0.0 if n == 1 else (k % 2 - 0.5) * 0.5
	@warning_ignore("integer_division")
	var b := (k / 2 - (righe - 1) / 2.0) * 0.46
	var fuori := 0.0 if c.angolo else 0.12 if righe > 1 else 0.24
	var di_lato: bool = c.fuori[0] != 0
	return {"p": Vector3(c.x + (b if di_lato else a) + c.fuori[0] * fuori, 0, c.z + (a if di_lato else b) + c.fuori[1] * fuori), "giro": [2.9, 0.35, -0.3, -2.8][int(c.lato)], "scala": 1.12 if n == 1 else 0.86 if n == 2 else 0.76}
func _schiera() -> void:
	for id in pos:
		var q := _posto(id)
		var n: Node3D = pedine[id]
		if n.position.y < 0: n.position = q.p; n.rotation.y = q.giro; n.scale = Vector3.ONE * q.scala; continue
		var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		t.tween_property(n, "position", q.p, 0.25); t.tween_property(n, "scale", Vector3.ONE * q.scala, 0.25)
		t.tween_property(n, "rotation:y", n.rotation.y + angle_difference(n.rotation.y, q.giro), 0.25)

func _segna(i: int, p: Dictionary, colore) -> void:
	var chiave: String = "" if colore == null else colore.to_html() + str(p.ipotecata)
	if segni.has(i):
		if segni[i].chiave == chiave: return
		segni[i].nodo.queue_free(); segni.erase(i)
	if colore == null: return
	var c: Dictionary = mappa.caselle[i]
	var n := Node3D.new(); n.position = Vector3(c.x, 0, c.z)
	var di_lato: bool = c.fuori[0] != 0
	n.add_child(P.pezzo(F.scatola(Vector3(0.12, 0.09, c.d * 0.9) if di_lato else Vector3(c.w * 0.9, 0.09, 0.12), 0.025), P.mat("smalto", colore), Vector3(c.fuori[0], 0, c.fuori[1]) * 0.68 + Vector3(0, 0.045, 0)))
	if p.ipotecata:
		var velo := PlaneMesh.new(); velo.size = Vector2(c.w * 0.95, c.d * 0.95)
		var m := StandardMaterial3D.new(); m.albedo_color = Color(0.05, 0.12, 0.16, 0.78); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 0.8
		n.add_child(P.pezzo(velo, m, Vector3(0, 0.006, 0)))
		var l := _scritta("IPOTECATA", 52, P.CARTA, Vector3(0, 0.04, 0), 0.45); l.render_priority = 3; n.add_child(l)
	add_child(n)
	segni[i] = {"chiave": chiave, "nodo": n}
var timbri: FontFile
func _scritta(testo: String, grande: int, colore: Color, dove: Vector3, storta := 0.0) -> Label3D:
	if timbri == null: # copia del carattere con le mipmap, se no da lontano sgrana
		timbri = Stile.titoli.duplicate(); timbri.generate_mipmaps = true
	var l := Label3D.new(); l.text = testo; l.font = timbri; l.font_size = grande; l.pixel_size = 0.0048; l.modulate = colore; l.outline_size = 0
	l.position = dove; l.rotation = Vector3(-PI / 2, storta, 0); l.shaded = false
	return l

func _costruisci(i: int, quante: int) -> void:
	var nuovo := not edifici.has(i)
	if nuovo: edifici[i] = {"quante": 0, "pezzi": []}
	var e: Dictionary = edifici[i]
	if e.quante == quante: return
	var c: Dictionary = mappa.caselle[i]
	if quante == 5 or e.quante == 5:
		for x in e.pezzi: x.queue_free()
		e.pezzi = []
	while quante != 5 and e.pezzi.size() > quante: e.pezzi.pop_back().queue_free()
	while e.pezzi.size() < (1 if quante == 5 else quante):
		var k: int = e.pezzi.size()
		var l := 0.0 if quante == 5 else (k - 1.5) * 0.235
		var n := P.capannone() if quante == 5 else P.casetta(k)
		_metti(n, c.x - c.fuori[0] * 0.57 + (0.0 if c.fuori[0] else l), c.z - c.fuori[1] * 0.57 + (l if c.fuori[0] else 0.0), -PI / 2 * c.fuori[0])
		e.pezzi.append(n)
		if not nuovo:
			n.scale.y = 0.01
			create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT).tween_property(n, "scale:y", 1.0, 0.8)
			_nuvola(n.position)
	e.quante = quante

# ---------- eventi ----------

## Mostra gli eventi uno alla volta. I tempi sono gli stessi di durataAnimazione() in server.js.
func anima(m: Dictionary) -> void:
	for e in m.partita.eventi:
		match e.tipo:
			"dadi": await _tira(e.dadi, int(m.partita.contaRegistro))
			"muovi": await _cammina(e.chi, int(e.da), int(e.passi))
			"nebbia": await _caigo(e.chi)
			"acquisto": await _timbra(int(e.casella))
			"aggiudicata": if e.chi != null: await _timbra(int(e.casella))
			"turno": panoramica()

func _ferma_dadi(facce: Array) -> void:
	for i in 2:
		dadi[i].position = [Vector3(-0.62, P.LATO / 2, 1.75), Vector3(0.62, P.LATO / 2, 1.95)][i]
		dadi[i].quaternion = Quaternion(Vector3.UP, [0.25, -0.3][i])
		dadi[i].get_child(0).quaternion = P.giro_faccia(int(facce[i]), 2)
## `seme` è uguale per tutti: così ogni giocatore vede lo stesso lancio.
func _tira(facce: Array, seme: int) -> void:
	inquadra(Vector3(0, 0, 0.6), 19.0, 47.0)
	var l: Dictionary = lanci[hash(seme) % lanci.size()]
	var foto: PackedFloat32Array = l.fotogrammi
	# il lancio è registrato: si gira il dado dentro la sua traiettoria perché alla fine mostri il numero del server
	for i in 2: dadi[i].get_child(0).quaternion = P.giro_faccia(int(facce[i]), int(l.facce[i]))
	@warning_ignore("integer_division")
	var ultimo := foto.size() / 14 - 1
	var t := 0.0
	while true:
		var x := minf(t * 60.0, ultimo)
		var k := mini(int(x), ultimo - 1)
		for i in 2:
			var a := k * 14 + i * 7
			var b := a + 14
			dadi[i].position = Vector3(foto[a], foto[a + 1], foto[a + 2]).lerp(Vector3(foto[b], foto[b + 1], foto[b + 2]), x - k)
			dadi[i].quaternion = Quaternion(foto[a + 3], foto[a + 4], foto[a + 5], foto[a + 6]).normalized().slerp(Quaternion(foto[b + 3], foto[b + 4], foto[b + 5], foto[b + 6]).normalized(), x - k)
		if x >= ultimo: break
		await get_tree().process_frame
		t += get_process_delta_time()
	await _pausa(maxf(0.1, 1.9 - t))

func _cammina(id: String, da: int, passi: int) -> void:
	if not pedine.has(id) or passi == 0: return
	var n: Node3D = pedine[id]
	var verso := signi(passi)
	var dura := minf(0.2, 2.6 / absi(passi))
	pos.erase(id)
	n.scale = Vector3.ONE
	for k in absi(passi):
		var c: Dictionary = mappa.caselle[posmod(da + verso * (k + 1), 40)]
		var meta := Vector3(c.x + c.fuori[0] * 0.2, 0, c.z + c.fuori[1] * 0.2)
		var via := n.position
		if k % 3 == 0 or k == absi(passi) - 1:
			var f: Dictionary = mappa.caselle[posmod(da + verso * mini(absi(passi), k + 3), 40)]
			inquadra(Vector3(f.x * 0.72, 0, f.z * 0.72), 15.5, 44.0, -signf(f.x) * 8.0 * absf(f.x) / 5.25)
		var giro := n.rotation.y
		var g2 := giro + angle_difference(giro, atan2(-(meta.z - via.z), meta.x - via.x) + (0.0 if verso > 0 else PI))
		var t := create_tween()
		t.tween_method(func(q: float):
			n.position = via.lerp(meta, q) + Vector3(0, sin(q * PI) * 0.42, 0)
			n.rotation.y = lerpf(giro, g2, minf(1.0, q * 1.6)), 0.0, 1.0, dura)
		await t.finished
	pos[id] = posmod(da + passi, 40)
	_schiera()
	var casella: Dictionary = dati.caselle[pos[id]]
	if casella.tipo == "stazione": treno(pos[id])
	await _pausa(0.3)

func _caigo(id: String) -> void:
	if not pedine.has(id): return
	var n: Node3D = pedine[id]
	inquadra(Vector3(-0.6, 0, 1.2), 25.0, 45.0)
	if livello != "bassa":
		amb.volumetric_fog_enabled = true
		create_tween().tween_property(nebbia, "density", 0.75, 0.8)
	_nuvola(n.position)
	await _pausa(0.9)
	for i in 40: if dati.caselle[i].tipo == "prigione": pos[id] = i
	n.position = _posto(id).p
	_schiera(); _nuvola(n.position)
	inquadra(Vector3(n.position.x * 0.8, 0, n.position.z * 0.8), 14.0, 40.0)
	await _pausa(1.3)
	var t := create_tween(); t.tween_property(nebbia, "density", 0.0, 1.6); t.tween_callback(func(): amb.volumetric_fog_enabled = false)

## Un timbro vero: scende sulla casella, preme, si rialza e lascia l'inchiostro. Dura 2 secondi.
func _timbra(i: int) -> void:
	var c: Dictionary = mappa.caselle[i]
	# verso il centro del tabellone, così non schiaccia la pedina di chi compra
	var dove := Vector3(c.x - c.fuori[0] * 0.52, 0, c.z - c.fuori[1] * 0.4)
	inquadra(Vector3(c.x * 0.9, 0.2, c.z * 0.9), 9.8, 63.0)
	var n := P.timbro(); add_child(n)
	n.position = dove + Vector3(0.5, 3.4, 0.5); n.rotation = Vector3(0.25, 0.5, -0.2)
	var t := create_tween()
	t.tween_property(n, "position", dove + Vector3(0, 0.95, 0), 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); t.parallel().tween_property(n, "rotation", Vector3(0, 0.14, 0), 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(n, "position", dove, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t.finished
	var foglio := PlaneMesh.new(); foglio.size = Vector2(0.96, 0.384)
	var m := StandardMaterial3D.new(); m.albedo_texture = impronta; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(0.96, 0.94, 0.94); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.render_priority = 2; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var segno := P.pezzo(foglio, m, dove + Vector3(0, 0.014, 0), Vector3(0, 0.14, 0)); segno.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(segno)
	scossa = 1.0; timbrata.emit(i)
	for k in [-1.0, 1.0]: _nuvola(dove + Vector3(k * 0.5, 0.05, 0.1))
	var su := create_tween()
	su.tween_property(n, "scale", Vector3(1.04, 0.86, 1.04), 0.05); su.tween_property(n, "scale", Vector3.ONE, 0.12)
	su.tween_property(n, "position", dove + Vector3(0.5, 3.6, 0.7), 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN); su.parallel().tween_property(n, "rotation", Vector3(0.3, 0.5, -0.25), 0.42)
	su.tween_callback(n.queue_free)
	var via := create_tween(); via.tween_interval(7.0); via.tween_property(m, "albedo_color:a", 0.0, 1.0); via.tween_callback(segno.queue_free)
	await _pausa(1.39)

func treno(i: int) -> void:
	if corsa >= 0: return
	linea = mappa.rami["ovest" if i in [5, 15] else "nord"].map(tavolo); corsa = 0.0
func _punto(s: float) -> Vector2:
	for i in range(1, linea.size()):
		var l: float = linea[i].distance_to(linea[i - 1])
		if s <= l or i == linea.size() - 1: return linea[i - 1].lerp(linea[i], s / l)
		s -= l
	return linea[-1]
func _muovi_treno(dt: float) -> void:
	if corsa < 0: return
	corsa += dt * 1.9
	var lunga := 0.0
	for i in range(1, linea.size()): lunga += linea[i].distance_to(linea[i - 1])
	for i in 3:
		var s := corsa - (i + 0.5) * 0.64
		var c: Node3D = carrozze[i]
		var pres := clampf(minf(s - 0.2, lunga - 0.2 - s) / 0.35, 0.0, 1.0)
		c.visible = pres > 0.02
		if c.visible:
			var a := _punto(s - 0.18)
			var b := _punto(s + 0.18)
			var qui := (a + b) / 2
			c.position = Vector3(qui.x, 0.004 + 0.075 * smoothstep(0.75, 0.35, qui.distance_to(ponte_in)), qui.y); c.rotation.y = -atan2(b.y - a.y, b.x - a.x); c.scale = Vector3.ONE * 1.2 * pres
		if i == 0:
			fumo.emitting = pres > 0.5
			if pres > 0.5: fumo.global_position = c.to_global(Vector3(0.17, 0.4, 0))
	if corsa > lunga + 2.2: corsa = -1.0

# ---------- telecamera ----------

func inquadra(mira: Vector3, dist: float, alto: float, giro := 0.0) -> void: voluta = {"mira": mira, "dist": dist, "alto": alto, "giro": giro}
func panoramica() -> void: voluta = PANORAMA.duplicate()
func vista_libera() -> void: mossa_giro = 0; mossa_alto = 0; zoom = 1

func _process(dt: float) -> void:
	tempo += dt
	if vetrina: voluta = {"mira": Vector3(1.6, 0, 0.6), "dist": 21.0, "alto": 24.0, "giro": -24.0 + sin(tempo * 0.09) * 26.0}
	var k := 1.0 - exp(-dt * 3.2)
	for q in ["mira", "dist", "alto", "giro"]: vista[q] = lerp(vista[q], voluta[q], k)
	var al := deg_to_rad(clampf(vista.alto + (0.0 if vetrina else mossa_alto), 10, 88))
	var gi := deg_to_rad(vista.giro + (0.0 if vetrina else mossa_giro))
	var di: float = vista.dist * (1.0 if vetrina else zoom)
	occhio.position = vista.mira + Vector3(sin(gi) * cos(al), sin(al), cos(gi) * cos(al)) * di
	occhio.look_at(vista.mira)
	if scossa > 0.01: # il colpo del timbro
		occhio.position += Vector3(sin(tempo * 71.0), sin(tempo * 93.0), 0) * 0.05 * scossa; scossa *= exp(-dt * 9.0)
	occhio.h_offset = lerpf(occhio.h_offset, 0.0 if vetrina else scarto * di * 0.052, k)
	attributi.dof_blur_far_enabled = vetrina and livello == "alta"
	attributi.dof_blur_amount = 0.07; attributi.dof_blur_far_distance = di * 1.25; attributi.dof_blur_far_transition = di * 0.8
	_muovi_treno(dt)
	if anello.visible:
		var id = anello.get_meta("di")
		if pedine.has(id): anello.position = Vector3(pedine[id].position.x, 0.05, pedine[id].position.z); anello.scale = Vector3.ONE * (1.0 + sin(tempo * 4.0) * 0.05) * pedine[id].scale.x
		else: anello.visible = false

func casella_sotto(p: Vector2) -> int:
	var da := occhio.project_ray_origin(p)
	var verso := occhio.project_ray_normal(p)
	if verso.y >= -0.001: return -1
	var q := da + verso * (-da.y / verso.y)
	for i in 40:
		var c: Dictionary = mappa.caselle[i]
		if absf(q.x - c.x) <= c.w / 2 and absf(q.z - c.z) <= c.d / 2: return i
	return -1
var _premuto := Vector2.INF
func _unhandled_input(e: InputEvent) -> void:
	if vetrina: return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: _premuto = e.position
			elif _premuto.distance_to(e.position) < 6:
				var i := casella_sotto(e.position)
				if i >= 0: casella_toccata.emit(i)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = maxf(0.4, zoom * 0.92)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(1.5, zoom * 1.08)
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT and _premuto.distance_to(e.position) >= 6:
		mossa_giro -= e.relative.x * 0.2; mossa_alto = clampf(mossa_alto + e.relative.y * 0.15, -45, 35)
