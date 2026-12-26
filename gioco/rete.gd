class_name Rete
extends Node
## La connessione al server: messaggi JSON su websocket, con ricollegamento automatico.
signal aperta
signal caduta
signal messaggio(m: Dictionary)
const RIPROVA := 1.5
const SVEGLIO := 240.0 # ogni tanto si dà un segno di vita: il server gratuito si addormenta se nessuno scrive per 15 minuti
var pazienza := 6.0 # secondi concessi a un tentativo
var url := ""
var ws: WebSocketPeer
var voluta := false
var su := false
var orologio := 0.0
var silenzio := 0.0

static func url_di(indirizzo: String) -> String:
	var i := indirizzo.strip_edges().trim_suffix("/")
	if i.begins_with("ws://") or i.begins_with("wss://"): return i
	if i.begins_with("http://") or i.begins_with("https://"): return "ws" + i.trim_prefix("http")
	return "ws://" + (i if ":" in i else i + ":3100")

func connetti(indirizzo: String) -> void:
	chiudi()
	url = url_di(indirizzo); voluta = true
	_prova()
func chiudi() -> void:
	voluta = false; su = false
	if ws: ws.close(); ws.poll()
	ws = null
func _prova() -> void:
	ws = WebSocketPeer.new()
	ws.inbound_buffer_size = 1 << 20
	orologio = 0.0
	if ws.connect_to_url(url) != OK: ws = null
func manda(m: Dictionary) -> bool:
	if not su: return false
	silenzio = 0.0
	return ws.send_text(JSON.stringify(m)) == OK

## JSON in Godot dà solo numeri con la virgola: quelli interi tornano interi.
static func interi(v: Variant) -> Variant:
	match typeof(v):
		TYPE_FLOAT: return int(v) if v == floorf(v) else v
		TYPE_ARRAY: return v.map(interi)
		TYPE_DICTIONARY:
			for k in v: v[k] = interi(v[k])
	return v

func _process(dt: float) -> void:
	if not voluta: return
	orologio += dt
	if ws == null:
		if orologio > RIPROVA: _prova()
		return
	ws.poll()
	match ws.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			if not su: su = true; silenzio = 0.0; aperta.emit()
			silenzio += dt
			if silenzio > SVEGLIO: manda({"t": "ping"})
			while ws and ws.get_available_packet_count() > 0:
				var m = JSON.parse_string(ws.get_packet().get_string_from_utf8())
				if m is Dictionary: messaggio.emit(interi(m))
		WebSocketPeer.STATE_CONNECTING:
			if orologio > pazienza: ws = null; orologio = 0.0; caduta.emit()
		WebSocketPeer.STATE_CLOSED:
			ws = null; su = false; orologio = 0.0
			caduta.emit()
