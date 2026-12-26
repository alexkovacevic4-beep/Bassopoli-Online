class_name Ospite
extends RefCounted
## "Ospita partita": accende il server su questo PC. Il server si spegne da solo quando il gioco si chiude, anche se si blocca.
static var PORTA := int(OS.get_environment("BASSOPOLI_PORTA")) if OS.get_environment("BASSOPOLI_PORTA") else 3100 # la variabile serve per le prove
static var processo := {}

static func _cartella_server() -> String:
	var accanto := OS.get_executable_path().get_base_dir().path_join("server")
	return accanto if FileAccess.file_exists(accanto.path_join("server.js")) else ProjectSettings.globalize_path("res://").path_join("../server").simplify_path()
## Chi riceve solo il gioco, senza la cartella del server, non può ospitare dal suo PC.
static func possibile() -> bool: return FileAccess.file_exists(_cartella_server().path_join("server.js"))
static func acceso() -> bool: return not processo.is_empty() and OS.is_process_running(processo.pid)
## Restituisce "" se è partito, altrimenti il motivo in parole semplici.
static func accendi() -> String:
	if acceso(): return ""
	var cartella := _cartella_server()
	if not FileAccess.file_exists(cartella.path_join("server.js")): return "Non trovo la cartella del server accanto al gioco."
	var suo := cartella.path_join("node.exe")
	processo = OS.execute_with_pipe(suo if FileAccess.file_exists(suo) else "node", [cartella.path_join("server.js"), "--figlio", "--porta", str(PORTA), "--cartella", ProjectSettings.globalize_path("user://partite")], false)
	return "" if not processo.is_empty() else "Per ospitare serve Node.js: si scarica gratis da nodejs.org."
static func spegni() -> void:
	if processo.is_empty(): return
	processo.stdio.close(); processo.stderr.close()
	processo = {}
