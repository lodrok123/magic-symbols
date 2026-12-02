extends SceneTree
## Muestrario de los cuatro mecanismos nuevos, sin cargar todo el nivel.
const T = preload("res://objetos/trampa_mecanica_ruinas.gd")

func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1500, 1000)
	var mundo := Node3D.new()
	root.add_child(mundo)
	var entorno := WorldEnvironment.new()
	entorno.environment = Environment.new()
	entorno.environment.background_mode = Environment.BG_COLOR
	entorno.environment.background_color = Color(0.13, 0.17, 0.19)
	entorno.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	entorno.environment.ambient_light_color = Color(0.8, 0.85, 0.9)
	entorno.environment.ambient_light_energy = 0.7
	mundo.add_child(entorno)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-55, -35, 0)
	luz.light_energy = 1.1
	luz.shadow_enabled = true
	mundo.add_child(luz)
	var tipos: Array = ["pinchos", "pendulo", "prensa", "roca"]
	for i in range(4):
		var trampa := T.new()
		trampa.preparar(tipos[i], Vector2i.ZERO, null)
		mundo.add_child(trampa)
		trampa.position = Vector3(-4 if i % 2 == 0 else 3, 0, -3 if i < 2 else 3)
		trampa.set_process(false)
		trampa.fase = "golpe"
		trampa.tiempo = 0.7 if tipos[i] == "pendulo" else (0.9 if tipos[i] == "roca" else 0.2)
		trampa._animar()
		var malla := MeshInstance3D.new()
		var suelo := BoxMesh.new()
		suelo.size = Vector3(6, 0.12, 4.5)
		malla.mesh = suelo
		malla.position = trampa.position + Vector3(0.6 if tipos[i] == "roca" else 0, -0.08, 0)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.31, 0.32, 0.3)
		malla.material_override = material
		mundo.add_child(malla)
	var camara := Camera3D.new()
	camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	camara.size = 17
	mundo.add_child(camara)
	camara.position = Vector3(9, 13, 17)
	camara.look_at(Vector3(0, 0.7, 0))
	camara.current = true
	for _i in range(20): await process_frame
	await RenderingServer.frame_post_draw
	var ruta: String = "res://output/ruinas_glifos_2026-12-01/capturas/trampas_mecanicas.jpg"
	root.get_texture().get_image().save_jpg(ruta, 0.92)
	print("CAPTURA: ", ruta)
	mundo.queue_free()
	for _i in range(3): await process_frame
	quit()
