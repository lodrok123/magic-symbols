extends "res://herramientas/escenario_base.gd"
## Integración del perfil continuo y conservación del comportamiento de V4 sin perfil.
const DIR := "res://docs/capturas/piloto_arte_v5_2026-12-05"
var contactos: Array[String] = []


func _escenario() -> void:
	if DisplayServer.get_name() == "headless":
		_saltar_prueba("prueba_relieve_v5 lee la imagen de la ventana: lanzarla con ventana")
		return
	Engine.set_meta("lab_sin_raton", true)
	root.size = Vector2i(1600, 900)
	await cargar("res://laboratorios/piloto_v5/PilotoArteV5.tscn", false)
	if maqueta == null or jugador == null:
		return
	_preparar_captura()
	if "solo_detalles" in OS.get_cmdline_user_args():
		await _detalles("v5")
		await _descargar()
		return
	await _detalles("v5")
	var enemigos := get_nodes_in_group("combate3d")
	if not enemigos.is_empty():
		var e := enemigos[0] as Node3D
		var previa := e.position
		e.position = Terreno3D.centro_de(Vector2i(18, 7), Terreno3D.y_pies(Vector2i(18, 7)))
		e.call("_ajustar_al_suelo", 1.0)
		_ok("los enemigos apoyan sobre el relieve de la terraza", absf(e.position.y - Terreno3D.y_superficie(e.position)) < 0.02, str(e.position))
		e.position = previa
	colocar_jugador(Vector2i(13, 25))
	await avanzar(80)
	var previos: Dictionary = {}
	for n in lanzador.get_children():
		if n is HechizoVivo:
			previos[n.get_instance_id()] = true
	_ok("la flecha de prueba sale", lanzar("fuego", ["flecha"], Vector3.RIGHT))
	var flecha: HechizoVivo
	for n in lanzador.get_children():
		if n is HechizoVivo and not previos.has(n.get_instance_id()):
			flecha = n as HechizoVivo
	if flecha != null:
		flecha.set_process(false)
		flecha.set_physics_process(false)
		flecha.p = jugador.position + Vector3(0.65, 0, 0)
		flecha.p.y = Terreno3D.y_superficie(flecha.p) - 0.025
		var normal := Terreno3D.normal_relieve_en(flecha.p)
		flecha.v = -Vector3(normal.x, 0, normal.z).normalized()
		var rebotes_previos := flecha.h.rebotes
		flecha.h.rebotes = 1
		var rebota: bool = flecha.call("_avanzar", 0.02)
		_ok("el rebote sigue la normal de la ladera", rebota and flecha.v.y > 0.01 and flecha.rebotes_usados == 1, str(flecha.v))
		flecha.h.rebotes = rebotes_previos
		flecha.p.y = Terreno3D.y_superficie(flecha.p) - 0.025
		flecha.v = Vector3.RIGHT
		flecha.terminado.connect(func(causa: String, _p: Vector3, _normal: Vector3, _material: String) -> void: contactos.append(causa))
		var sigue: bool = flecha.call("_avanzar", 0.02)
		_ok("una flecha horizontal se detiene contra la superficie de una loma", not sigue and contactos.has("suelo"), str(contactos))
	else:
		_ok("se localiza el proyectil real", false)
	await _descargar()
	_ok("el perfil se retira al descargar V5", not Terreno3D.perfil_relieve.is_valid())
	await cargar("res://laboratorios/piloto_v4/PilotoArteV4.tscn", false)
	if maqueta == null or jugador == null:
		return
	_preparar_captura()
	_ok("V4 no recibe el perfil continuo de V5", not Terreno3D.perfil_relieve.is_valid())
	var p := Vector3(5.3 * Terreno3D.casilla, 0, 23.6 * Terreno3D.casilla)
	_ok("los montículos de V4 conservan su altura", absf(Terreno3D.realce_en(p) - 0.90) < 0.02, "%.3f u" % Terreno3D.realce_en(p))
	_ok("V4 sigue lanzando fuego", lanzar("fuego", ["flecha"], Vector3.RIGHT))
	await avanzar(240)
	await _detalles("v4")
	await _descargar()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://output/piloto_arte_v5_2026-12-05"))
	var f := FileAccess.open("res://output/piloto_arte_v5_2026-12-05/compatibilidad.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"fallos": _fallos, "contactos_proyectil": contactos, "perfil_liberado": not Terreno3D.perfil_relieve.is_valid()}, "\t"))


func _preparar_captura() -> void:
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false


func _detalles(version: String) -> void:
	for v in [["15_loma_claro", Vector2i(13, 25), -25.0], ["16_loma_terraza", Vector2i(18, 7), 15.0]]:
		colocar_jugador(v[1])
		maqueta.call("fijar_modo", 1, 3)
		maqueta.set("_giro_cam", v[2])
		maqueta.set("_camara_salto", true)
		await avanzar(120)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		_ok("detalle %s %s" % [v[0], version], img.save_png("%s/%s_%s.png" % [DIR, v[0], version]) == OK)


func _descargar() -> void:
	maqueta.queue_free()
	maqueta = null
	jugador = null
	lanzador = null
	await avanzar(10)
