class_name Suoni
extends Node
## I suoni del gioco sono file nella cartella `audio`: basta il nome giusto (l'elenco è in audio/LEGGIMI.txt).
## Si leggono all'avvio, senza importarli in Godot. Un suono che manca semplicemente non si sente.
const CARTELLA := "res://audio/"
## Quanto forte è ogni suono, da 0 a 1.
const VOLUMI := {
	"dadi": 0.9, "dado": 0.8, "passo": 0.6, "treno": 0.6, "fischio": 0.7, "timbro": 1.0, "cantiere": 0.8, "nebbia": 0.7,
	"carta": 0.8, "incasso": 0.7, "pagamento": 0.7, "turno": 0.8, "asta": 0.8, "offerta": 0.6, "proposta": 0.8, "affare": 0.8, "bancarotta": 0.9, "vittoria": 1.0,
	"messaggio": 0.7, "clic": 0.4, "musica": 0.5}
const VARIA := ["dado", "passo", "clic"] # si ripetono spesso: ogni volta un po' più acuti o più gravi
static var file := {} # nome -> le sue varianti
static var strani: Array = [] # file con un nome sconosciuto o che non si aprono
static var io: Suoni
var continui := {} # nome -> {"voce": AudioStreamPlayer, "voglio": volume da raggiungere}

func _init() -> void:
	io = self; process_mode = PROCESS_MODE_ALWAYS
	for canale in ["Suoni", "Musica"]: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, canale)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new()) # tanti suoni insieme non devono gracchiare
	file = {}; strani = []
	for f in DirAccess.get_files_at(CARTELLA):
		var tipo := f.get_extension().to_lower()
		if not tipo in ["ogg", "mp3", "wav"]: continue
		# "passo-2.wav" è un'altra versione di "passo.wav": se ne sceglie una a caso ogni volta
		var nome := f.get_basename().to_lower()
		if nome.get_slice("-", 1).is_valid_int(): nome = nome.get_slice("-", 0)
		var s: AudioStream = null
		if VOLUMI.has(nome): s = AudioStreamOggVorbis.load_from_file(CARTELLA + f) if tipo == "ogg" else AudioStreamMP3.load_from_file(CARTELLA + f) if tipo == "mp3" else AudioStreamWAV.load_from_file(CARTELLA + f)
		if s == null or s.get_length() <= 0: strani.append(f); continue
		file.get_or_add(nome, []).append(s)
	# un suono continuo con una versione sola gira senza stacchi; con più versioni si alternano
	if file.get("treno", []).size() == 1:
		var t: AudioStream = file.treno[0]
		if t is AudioStreamWAV: t.loop_mode = AudioStreamWAV.LOOP_FORWARD; t.loop_end = roundi(t.get_length() * t.mix_rate)
		else: t.loop = true
func _ready() -> void:
	if file.has("clic"): get_tree().node_added.connect(func(n): if n is Button and not n.pressed.is_connected(_clic): n.pressed.connect(_clic))
static func _clic() -> void: suona("clic")

## `quanto` va da 0 a 100.
static func regola(canale: String, quanto: int) -> void: AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(canale), quanto / 100.0)
static func ha_musica() -> bool: return file.has("musica")
static func ha_suoni() -> bool: return file.keys().any(func(n): return n != "musica")

func _voce(nome: String) -> AudioStreamPlayer:
	var v := AudioStreamPlayer.new(); v.stream = file[nome].pick_random(); v.bus = "Musica" if nome == "musica" else "Suoni"
	add_child(v); return v
static func suona(nome: String, forza := 1.0) -> void:
	if io == null or not file.has(nome): return
	var v := io._voce(nome); v.volume_linear = VOLUMI[nome] * forza
	if nome in VARIA: v.pitch_scale = randf_range(0.93, 1.07)
	v.finished.connect(v.queue_free); v.play()
## Un suono che va avanti finché serve: sale e scende piano fino a `forza`, a zero si ferma.
static func continua(nome: String, forza: float) -> void:
	if io == null or not file.has(nome): return
	if not io.continui.has(nome):
		if forza <= 0: return
		var v := io._voce(nome); v.volume_linear = 0.0; io.continui[nome] = {"voce": v, "voglio": 0.0}
		v.finished.connect(func(): v.stream = file[nome].pick_random(); v.play()); v.play()
	io.continui[nome].voglio = VOLUMI[nome] * forza
func _process(dt: float) -> void:
	for nome in continui.keys():
		var c: Dictionary = continui[nome]
		c.voce.volume_linear = move_toward(c.voce.volume_linear, c.voglio, dt * 1.2)
		if c.voglio <= 0 and c.voce.volume_linear <= 0: c.voce.queue_free(); continui.erase(nome)
