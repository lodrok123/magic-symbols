extends "res://herramientas/escenario_base.gd"
## Diagnostico visual reproducible. Captura el estado existente sin modificar materiales ni escenas del juego.
## Ejecutar con ventana y --fixed-fps 60. Salida: docs/capturas/arte_entorno_2026-12-05.

const ArteBosque = preload("res://presentacion/arte_bosque.gd")
const DIR := "res://docs/capturas/arte_entorno_2026-12-05"
var fotos: Array = []

func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600, 900)
	var solo := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("grupo="):
			solo = a.substr(6)
	if solo == "" or solo == "lab":
		await _abrir("res://laboratorios/LabCamaraPerspectivaPruebaA3D.tscn")
		for s in [
			["01_claro", Vector2i(19, 17), 0.0],
			["02_pie_bosque", Vector2i(24, 4), 0.0],
			["03_talud", Vector2i(18, 7), 65.0],
			["04_escalera", Vector2i(12, 9), 0.0],
			["05_puente", Vector2i(12, 12), 0.0],
			["06_orilla", Vector2i(20, 12), 30.0],
			["07_recinto", Vector2i(4, 18), 0.0],
		]:
			await _foto(s[0] + "_actual_A4", s[1], s[2], 1, true)
		await _foto("08_claro_base_A4", Vector2i(19, 17), 0.0, 1, false)
		await _foto("09_claro_actual_ORTO", Vector2i(19, 17), 0.0, 0, true)
		await _cerrar()
	if solo == "" or solo == "bosque":
		await _abrir("res://laboratorios/LabCamaraPerspectiva3D.tscn")
		var inicio: Vector2i = celda_jugador()
		await _foto("10_bosque_generado_actual_A4", inicio, 0.0, 1, true)
		await _foto("11_bosque_generado_base_A4", inicio, 0.0, 1, false)
		await _foto("12_bosque_generado_actual_ORTO", inicio, 0.0, 0, true)
		await _cerrar()
	if solo == "" or solo == "ruinas":
		await _abrir("res://laboratorios/LabCamaraPerspectivaRuinas3D.tscn")
		await _foto("13_ruinas_puzle_A4", Vector2i(8, 7), 0.0, 1, true)
		await _foto("14_ruinas_acceso_A4", Vector2i(7, 24), 0.0, 1, true)
		await _cerrar()
	var f := FileAccess.open(DIR + "/capturas" + ("_" + solo if solo != "" else "") + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"fecha": "2026-12-05", "renderer": RenderingServer.get_current_rendering_method(), "gpu": RenderingServer.get_video_adapter_name(), "fotos": fotos}, "\t"))
	_ok("capturas terminadas", fotos.size() > 0)

func _abrir(ruta: String) -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(ruta, false)
	for enemigo in get_nodes_in_group("combate3d"):
		enemigo.process_mode = Node.PROCESS_MODE_DISABLED
	for g in (maqueta.get("_goblins") as Array):
		if is_instance_valid(g):
			(g as Node).process_mode = Node.PROCESS_MODE_DISABLED
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	await avanzar(12)

func _foto(nombre: String, c: Vector2i, yaw: float, modo: int, arte: bool) -> void:
	colocar_jugador(c)
	if String(maqueta.get("estilo")) == "bosque":
		ArteBosque.encender(maqueta, arte)
	maqueta.call("fijar_modo", modo, 3 if modo == 1 else 0)
	maqueta.set("_giro_cam", yaw)
	maqueta.set("_camara_salto", true)
	await avanzar(50)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	var destino := DIR + "/" + nombre + ".png"
	var err := img.save_png(destino)
	_ok(nombre, err == OK and img.get_width() == 1600 and img.get_height() == 900)
	var cam: Camera3D = maqueta.get("_camara")
	fotos.append({"archivo": nombre + ".png", "nivel": maqueta.get("nivel"), "celda": [c.x, c.y], "yaw": yaw, "modo": modo, "arte_bosque": arte, "fov": cam.fov, "camara_pos": [cam.global_position.x, cam.global_position.y, cam.global_position.z], "dimensiones": [img.get_width(), img.get_height()]})

func _cerrar() -> void:
	maqueta.call("fijar_modo", 0, 0)
	maqueta.get_parent().remove_child(maqueta)
	maqueta.queue_free()
	maqueta = null
	jugador = null
	lanzador = null
	await avanzar(6)
