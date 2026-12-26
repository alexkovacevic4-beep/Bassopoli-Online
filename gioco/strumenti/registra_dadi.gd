extends Node3D
## Registra i lanci di dadi con la fisica vera, da rivedere poi nel gioco (dati/dadi.bin). Si lancia dalla riga di comando:
##   godot --headless --path gioco res://strumenti/registra_dadi.tscn
const P := preload("res://pezzi.gd")
const QUANTI := 40
const MASSIMO := 1.6 # secondi
var dadi: Array[RigidBody3D] = []

func ostacolo(centro: Vector3, misura: Vector3) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var f := BoxShape3D.new(); f.size = misura
	c.shape = f; b.add_child(c); b.position = centro
	add_child(b)

func _ready() -> void:
	seed(20261226)
	Engine.physics_ticks_per_second = 120
	Engine.time_scale = 1.0
	ostacolo(Vector3(0, -0.5, 0), Vector3(12.36, 1.0, 12.36))
	for q in [[0, -4.6, 9.4, 0.2], [0, 4.6, 9.4, 0.2], [-4.6, 0, 0.2, 9.4], [4.6, 0, 0.2, 9.4]]: ostacolo(Vector3(q[0], 5, q[1]), Vector3(q[2], 10, q[3]))
	ostacolo(Vector3(1.33, 0.2, -2.4), Vector3(1.7, 0.4, 1.8)) # i colli
	ostacolo(Vector3(3.66, 0.4, 0.98), Vector3(0.9, 0.8, 0.7)) # la chiesa
	ostacolo(Vector3(3.53, 0.3, -1.88), Vector3(1.2, 0.6, 0.6)) # il casolare
	for x in [-3.55, 3.55]: ostacolo(Vector3(x, 0.12, 3.5), Vector3(1.1, 0.24, 1.45)) # i mazzi
	for i in 2:
		var d := P.dado(); add_child(d); dadi.append(d)
	var lanci := []
	var provati := 0
	while lanci.size() < QUANTI:
		provati += 1
		var l: Dictionary = await prova()
		if not l.is_empty(): lanci.append(l)
	var f := FileAccess.open("res://dati/dadi.bin", FileAccess.WRITE)
	f.store_var(lanci); f.close()
	print("Registrati ", lanci.size(), " lanci su ", provati, "; durata massima ", lanci.map(func(x): return x.fotogrammi.size() / 14 / 60.0).max())
	get_tree().quit()

func prova() -> Dictionary:
	for i in 2:
		var d := dadi[i]
		d.sleeping = false
		d.position = Vector3(randf_range(-1.0, 0.0) + i, randf_range(2.0, 2.7), 4.0)
		d.quaternion = Quaternion(Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized(), randf() * TAU)
		d.linear_velocity = Vector3(randf_range(-1.5, 1.5), 1.0, randf_range(-9, -6)); d.angular_velocity = Vector3(randf_range(-22, -12), randf_range(-9, 9), randf_range(-9, 9))
	var foto := PackedFloat32Array()
	var n := 0
	while n < MASSIMO * 120:
		await get_tree().physics_frame
		n += 1
		if n % 2 == 0:
			for d in dadi: foto.append_array([d.position.x, d.position.y, d.position.z, d.quaternion.x, d.quaternion.y, d.quaternion.z, d.quaternion.w])
		if n > 40 and dadi.all(func(d): return d.linear_velocity.length() < 0.03 and d.angular_velocity.length() < 0.03):
			var a := dadi[0].position
			var b := dadi[1].position
			for d in dadi: if (d.global_basis * P.VERSI[P.letto(d)]).y < 0.999 or d.position.z > 2.3 or absf(d.position.x) > 3.4 or d.position.y > 0.35: return {}
			return {} if a.distance_to(b) < 0.9 else {"facce": [P.letto(dadi[0]), P.letto(dadi[1])], "fotogrammi": foto}
	return {}
