extends SceneTree
## 8/12/2026 · REVISIÓN del modelo de rueda de molino (prov_watermill_wheel.tscn) solo, de frente, de canto y en perspectiva. NECESITA VENTANA.
##   godot --path . --resolution 800x800 --script res://herramientas/captura_modelo_rueda.gd -- [ruta del png]

var _sal: String = "C:/Users/pablo/Documents/magic-symbols/revision_resina_2026-12-08/molino/modelo_rueda.png"


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.size() > 0:
		_sal = a[0]
	DirAccess.make_dir_recursive_absolute(_sal.get_base_dir())
	root.size = Vector2i(800, 800)
	_montar.call_deferred()


func _montar() -> void:
	var ps: PackedScene = load("res://arte/piezas/prov_watermill_wheel.tscn")
	var m: Node3D = ps.instantiate()
	m.get_node("cuerpo").queue_free()
	root.add_child(m)
	var mi: MeshInstance3D = m.get_node("modelo/malla")
	var raw: AABB = mi.mesh.get_aabb()
	var caja: AABB = mi.global_transform * raw
	print("AABB malla cruda: pos=", raw.position, " size=", raw.size)
	print("AABB en la escena: pos=", caja.position, " size=", caja.size, " centro=", caja.get_center())
	print("superficies=", mi.mesh.get_surface_count(), " material=", mi.get_surface_override_material(0))
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
	root.add_child(luz)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.65, 0.7)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.8)
	root.add_child(env)
	var c := caja.get_center()
	var d: float = maxf(caja.size.x, maxf(caja.size.y, caja.size.z)) * 1.6
	var vistas: Array = [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0.7, 0.4, 0.8)]
	var imgs: Array = []
	for v in vistas:
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = d
		root.add_child(cam)
		cam.global_position = c + (v as Vector3).normalized() * 10.0
		cam.look_at(c, Vector3.UP)
		cam.current = true
		for _i in range(10):
			await process_frame
		imgs.append(root.get_viewport().get_texture().get_image())
		cam.queue_free()
	var out := Image.create(600 * imgs.size(), 600, false, Image.FORMAT_RGBA8)
	for i in range(imgs.size()):
		var im: Image = imgs[i]
		im.convert(Image.FORMAT_RGBA8)
		im.resize(600, 600)
		out.blit_rect(im, Rect2i(0, 0, 600, 600), Vector2i(600 * i, 0))
	out.save_png(_sal)
	print("[foto] ", _sal)
	quit()
