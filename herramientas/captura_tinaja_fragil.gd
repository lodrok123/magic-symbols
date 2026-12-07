extends SceneTree
## Revisión visual aislada de la cerámica provisional. Ejecutar con render real.
const Tinaja = preload("res://objetos/tinaja_fragil_3d.gd")


func _initialize() -> void:
	call_deferred("_capturar")


func _capturar() -> void:
	Terreno3D.casilla = 1.0
	Terreno3D.cargar_datos(PackedStringArray([".......", ".......", ".......", ".......", ".......", ".......", "......."]), {})
	Terreno3D.fuente = Terreno3D.FuenteCasillas.new()
	var mundo := Node3D.new()
	root.add_child(mundo)
	var tinaja := Tinaja.new()
	tinaja.preparar(Vector2i(3, 3))
	mundo.add_child(tinaja)
	var suelo := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(6, 6)
	suelo.mesh = plano
	suelo.position = tinaja.position - Vector3(0, 0.02, 0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.35, 0.39, 0.32)
	suelo.material_override = material
	mundo.add_child(suelo)
	var ambiente := WorldEnvironment.new()
	var entorno := Environment.new()
	entorno.background_mode = Environment.BG_COLOR
	entorno.background_color = Color(0.09, 0.14, 0.17)
	entorno.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	entorno.ambient_light_color = Color(0.8, 0.86, 0.9)
	entorno.ambient_light_energy = 0.65
	ambiente.environment = entorno
	mundo.add_child(ambiente)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, -30, 0)
	sol.light_energy = 1.1
	sol.shadow_enabled = true
	mundo.add_child(sol)
	var camara := Camera3D.new()
	camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	camara.size = 2.6
	mundo.add_child(camara)
	camara.position = tinaja.position + Vector3(2.5, 2.5, 3)
	camara.look_at(tinaja.position + Vector3(0, 0.4, 0))
	camara.current = true
	for i in range(8):
		await process_frame
	await RenderingServer.frame_post_draw
	var imagen: Image = root.get_texture().get_image()
	var error: Error = imagen.save_png("res://output/salas_glifos_demo/tinaja.png")
	print("CAPTURA TINAJA: ", error)
	quit(0 if error == OK else 1)
