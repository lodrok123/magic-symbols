extends SceneTree
## Inspección de los GLB existentes, no de sus conceptos ni de las primitivas antiguas.
const MECANISMO = preload("res://objetos/trampa_mecanica_ruinas.gd")
const NOMBRES: Array = ["placa_pinchos", "pincho", "pilar_guia", "bloque_prensa", "poste_brazo", "mango_horquilla", "bloque_encaje", "balsa", "poste_muescas"]
const DIR: String = "res://output/propuesta_ruinas_assets_2026-12-06"


func _initialize() -> void:
	call_deferred("_capturar")


func _capturar() -> void:
	root.size = Vector2i(1800, 1150)
	DirAccess.make_dir_recursive_absolute(DIR)
	var mundo := Node3D.new()
	root.add_child(mundo)
	var entorno := WorldEnvironment.new()
	entorno.environment = Environment.new()
	entorno.environment.background_mode = Environment.BG_COLOR
	entorno.environment.background_color = Color(0.10, 0.14, 0.17)
	entorno.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	entorno.environment.ambient_light_color = Color(0.82, 0.88, 0.96)
	entorno.environment.ambient_light_energy = 0.8
	mundo.add_child(entorno)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-55, -25, 0)
	luz.light_energy = 1.15
	luz.shadow_enabled = true
	mundo.add_child(luz)
	var fallos: int = 0
	for i in NOMBRES.size():
		var nombre: String = NOMBRES[i]
		var pieza: Node3D = MECANISMO.modelo(nombre)
		if pieza == null:
			fallos += 1
			continue
		var base := Node3D.new()
		base.position = Vector3(float(i % 3) * 4.5 - 4.5, 0, float(i / 3) * 4.2 - 4.2)
		mundo.add_child(base)
		base.add_child(pieza)
		var caja: AABB = Pulsador3D.aabb_de(pieza)
		var escala: float = minf(2.6 / maxf(maxf(caja.size.x, caja.size.z), 0.001), 2.2 / maxf(caja.size.y, 0.001))
		pieza.scale = Vector3.ONE * escala
		pieza.position = Vector3(-caja.get_center().x * escala, -caja.position.y * escala, -caja.get_center().z * escala)
		var suelo := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = Vector3(3.5, 0.12, 3.5)
		suelo.mesh = m
		suelo.position.y = -0.07
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.30, 0.34, 0.35)
		suelo.material_override = material
		base.add_child(suelo)
		var etiqueta := Label3D.new()
		etiqueta.text = nombre
		etiqueta.font_size = 34
		etiqueta.outline_size = 8
		etiqueta.pixel_size = 0.007
		etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		etiqueta.position = Vector3(0, 0.1, 1.7)
		base.add_child(etiqueta)
	var camara := Camera3D.new()
	camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	camara.size = 18.5
	camara.position = Vector3(6, 15, 17)
	mundo.add_child(camara)
	camara.look_at(Vector3(0, 0.6, 0))
	camara.current = true
	for _i in range(35): await process_frame
	await RenderingServer.frame_post_draw
	var imagen: Image = root.get_texture().get_image()
	var err: Error = imagen.save_png(DIR + "/assets_reales.png")
	print("ASSETS: ", NOMBRES.size() - fallos)
	print("TOTAL DE FALLOS: ", fallos + (1 if err != OK else 0))
	quit(0 if fallos == 0 and err == OK else 1)
