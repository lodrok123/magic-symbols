extends SceneTree
## Medición y contacto visual de los modelos existentes antes de montarlos.

const DIR: String = "res://output/integracion_assets_mecanismos_2026-12-08/"
const RUTAS: Array = [
	"res://arte/meshy/trampas/piezas/pilar_guia.glb",
	"res://arte/meshy/trampas/piezas/poste_brazo.glb",
	"res://arte/meshy/activadores/piezas/campana_portico.glb",
	"res://arte/meshy/trampas/piezas/bloque_prensa.glb",
	"res://arte/meshy/trampas/piezas/bloque_encaje.glb",
	"res://arte/meshy/trampas/piezas/balsa.glb",
	"res://arte/meshy/activador_agua/piezas/embudo.glb",
	"res://arte/meshy/activador_agua/piezas/embudo_bosque.glb",
	"res://arte/meshy/activador_agua/piezas/polea.glb",
]

func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	root.size = Vector2i(1500, 1050)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.scale = Vector2(0.7, 0.7)
	root.add_child(grid)
	var mediciones: Dictionary = {}
	for ruta in RUTAS:
		var columna := VBoxContainer.new()
		grid.add_child(columna)
		var etiqueta := Label.new()
		etiqueta.text = ruta.get_file()
		columna.add_child(etiqueta)
		var cont := SubViewportContainer.new()
		cont.custom_minimum_size = Vector2(492, 312)
		columna.add_child(cont)
		var vp := SubViewport.new()
		vp.size = Vector2i(492, 312)
		vp.own_world_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		cont.add_child(vp)
		var m: Node3D = load(ruta).instantiate()
		vp.add_child(m)
		var caja: AABB = Pulsador3D.aabb_de(m)
		var nodos: Array = []
		for n in m.find_children("*", "Node3D", true, false):
			nodos.append(String(m.get_path_to(n)))
		mediciones[ruta] = {"min": _v(caja.position), "tam": _v(caja.size), "nodos": nodos}
		print(ruta.get_file(), " · ", caja)
		var k: float = 2.0 / maxf(caja.size.x, maxf(caja.size.y, caja.size.z))
		m.scale = Vector3.ONE * k
		m.position = -caja.get_center() * k
		var cam := Camera3D.new()
		vp.add_child(cam)
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = 3.2
		cam.position = Vector3(3, 2.3, 4)
		cam.look_at(Vector3.ZERO)
		cam.current = true
		var luz := DirectionalLight3D.new()
		luz.rotation_degrees = Vector3(-45, -25, 0)
		luz.light_energy = 0.9
		vp.add_child(luz)
		var entorno := WorldEnvironment.new()
		var e := Environment.new()
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color(0.08, 0.1, 0.12)
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_energy = 0.35
		entorno.environment = e
		vp.add_child(entorno)
	var f := FileAccess.open(DIR + "medidas_assets.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(mediciones, "\t"))
	f.close()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(DIR + "assets.png"))
	quit()


func _v(v: Vector3) -> Array:
	return [v.x, v.y, v.z]
