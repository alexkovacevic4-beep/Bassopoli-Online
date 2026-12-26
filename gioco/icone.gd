class_name Icone
extends Node
## Fotografa ogni pedina 3D una volta sola: le foto servono da icone nell'interfaccia.
const P := preload("res://pezzi.gd")
static var foto := {}

func scatta(pedine: Array) -> void:
	if DisplayServer.get_name() == "headless": return
	var stanze := {}
	for p in pedine:
		var v := SubViewport.new(); v.size = Vector2i(224, 224); v.transparent_bg = true; v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_8X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var amb := Environment.new(); amb.background_mode = Environment.BG_COLOR; amb.background_color = Color(0, 0, 0, 0); amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; amb.ambient_light_color = Color("#dfe8ea"); amb.ambient_light_energy = 0.7
		var cam := Camera3D.new(); cam.fov = 22; cam.environment = amb
		var luce := DirectionalLight3D.new(); luce.rotation = Vector3(-0.9, 0.7, 0); luce.light_energy = 1.3
		v.add_child(P.pedina(p.id, Color(p.colore))); v.add_child(luce); v.add_child(cam)
		(v.get_child(0) as Node3D).rotation.y = -0.25
		add_child(v)
		cam.look_at_from_position(Vector3(0, 1.05, 2.5), Vector3(0, 0.36, 0))
		stanze[p.id] = v
	for i in 3: await RenderingServer.frame_post_draw
	for id in stanze:
		foto[id] = ImageTexture.create_from_image(stanze[id].get_texture().get_image())
		stanze[id].queue_free()
static func di(id: String, lato: int) -> TextureRect:
	var t := TextureRect.new(); t.texture = foto.get(id); t.custom_minimum_size = Vector2(lato, lato)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t
