extends "res://herramientas/escenario_base.gd"
## Capturas y contratos del piloto. La escena real se juega; el agua debe ser la misma al alternar.
const DIR := "res://docs/capturas/piloto_bosque_antiguo_2026-12-05"
var fotos: Array = []

func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600, 900)
	await cargar("res://laboratorios/PilotoArteEntorno.tscn", false)
	if maqueta == null:
		return
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	if "solo_hud" in OS.get_cmdline_user_args():
		await avanzar(180)
		await _capturar_hud()
		return
	var capas_originales: Dictionary = {}
	for cl in root.find_children("*", "CanvasLayer", true, false):
		capas_originales[cl] = cl.visible
		(cl as CanvasLayer).visible = false
	var agua: Node = maqueta.get("_agua_render")
	var agua_id := agua.get_instance_id()
	var antes := JSON.stringify(Terreno3D.rampas_acotadas)
	for v in [
		["claro", Vector2i(8, 17), 0.0],
		["talud", Vector2i(18, 7), 65.0],
		["escalera", Vector2i(12, 9), 0.0],
		["puente", Vector2i(12, 12), 0.0],
		["bosque", Vector2i(24, 4), 0.0],
		["santuario", Vector2i(12, 4), 180.0],
		["hito", Vector2i(12, 5), 0.0],
	]:
		for activo in [false, true]:
			var agua_previa := _firma_agua()
			maqueta.call("poner_piloto", activo)
			_ok("materiales del agua intactos al alternar", _firma_agua() == agua_previa)
			colocar_jugador(v[1])
			maqueta.call("fijar_modo", 1, 3)
			maqueta.set("_giro_cam", v[2])
			maqueta.set("_camara_salto", true)
			await avanzar(65)
			await RenderingServer.frame_post_draw
			var img := root.get_viewport().get_texture().get_image()
			var nombre := "%s_%s.png" % [v[0], "piloto" if activo else "base"]
			_ok(nombre, img.save_png(DIR + "/" + nombre) == OK and img.get_width() == 1600)
			fotos.append({"archivo": nombre, "piloto": activo, "celda": [v[1].x, v[1].y], "yaw": v[2]})
	_ok("mismo renderer del agua al alternar", (maqueta.get("_agua_render") as Node).get_instance_id() == agua_id)
	_ok("rampas jugables conservadas", JSON.stringify(Terreno3D.rampas_acotadas) == antes)
	_ok("agua existente", Terreno3D.agua_sim != null)
	maqueta.call("poner_piloto", true)
	colocar_jugador(Vector2i(10, 14))
	await avanzar(8)
	var tronco := Vector3(5.2 * Terreno3D.casilla, Terreno3D.alto_suelo, 16.3 * Terreno3D.casilla)
	_ok("el nuevo tronco tiene colisión", not jugador.call("_puede_estar", tronco))
	var relieve := Terreno3D.centro_de(Vector2i(23, 15), Terreno3D.alto_suelo)
	_ok("relieve físico registrado", Terreno3D.realce_en(relieve) > 0.1)
	colocar_jugador(Vector2i(23, 15))
	await avanzar(30)
	_ok("los pies apoyan sobre el nuevo relieve", absf(jugador.position.y - Terreno3D.alto_suelo - Terreno3D.realce_en(jugador.position)) < 0.08)
	colocar_jugador(Vector2i(10, 14))
	maqueta.call("fijar_modo", 1, 3)
	await avanzar(20)
	_ok("recorrido hasta el acceso al puente", await mover_hacia(Vector2i(12, 12), 9.0, 0.55))
	_ok("cruce del puente", await mover_hacia(Vector2i(12, 9), 12.0, 0.40))
	_ok("subida por los peldaños", await mover_hacia(Vector2i(12, 6), 14.0, 0.40))
	_ok("altura correcta al llegar a la terraza", absf(jugador.position.y - Terreno3D.y_pies(Vector2i(12, 6))) < 0.15, str(jugador.position))
	colocar_jugador(Vector2i(12, 9))
	maqueta.call("fijar_modo", 0, 0)
	await avanzar(65)
	await RenderingServer.frame_post_draw
	var orto := root.get_viewport().get_texture().get_image()
	_ok("control_orto.png", orto.save_png(DIR + "/control_orto.png") == OK)
	colocar_jugador(Vector2i(8, 17))
	maqueta.call("fijar_modo", 1, 1)
	await avanzar(90)
	await RenderingServer.frame_post_draw
	_ok("panoramica.png", root.get_viewport().get_texture().get_image().save_png(DIR + "/panoramica.png") == OK)
	maqueta.call("fijar_modo", 0, 0)
	# Las teclas heredadas deben seguir llegando al laboratorio.
	var tecla := InputEventKey.new()
	tecla.keycode = KEY_INSERT
	tecla.pressed = true
	maqueta.call("_unhandled_input", tecla)
	_ok("se conserva el cambio de cámara con Ins", maqueta.get("cp_modo") == 1)
	tecla.keycode = KEY_F1
	tecla.ctrl_pressed = true
	maqueta.call("_unhandled_input", tecla)
	_ok("Ctrl+F1 muestra la base", not maqueta.get("piloto_activo"))
	maqueta.call("_unhandled_input", tecla)
	_ok("Ctrl+F1 recupera el piloto", maqueta.get("piloto_activo"))
	for i in 5:
		tecla.keycode = KEY_1 + i
		maqueta.call("_unhandled_input", tecla)
		await avanzar(4)
		var destinos := [Vector2i(8, 17), Vector2i(12, 12), Vector2i(12, 9), Vector2i(24, 4), Vector2i(12, 5)]
		_ok("Ctrl+%d visita su punto" % (i + 1), celda_jugador() == destinos[i])
	# Control de legibilidad de estados sobre la nueva mezcla de tierra y césped.
	var estados_antes := Terreno3D.estados.a_dic()
	for i in 3:
		for dx in 2:
			for dy in 2:
				Terreno3D.estados.poner(Vector2i(8 + i * 2 + dx, 14 + dy), ["quemada", "mojada", "helada"][i], true, 1.0, 60.0)
	colocar_jugador(Vector2i(10, 17))
	maqueta.call("fijar_modo", 1, 3)
	await avanzar(180)
	await RenderingServer.frame_post_draw
	var estados := root.get_viewport().get_texture().get_image()
	_ok("control_estados.png", estados.save_png(DIR + "/control_estados.png") == OK)
	Terreno3D.estados.desde_dic(estados_antes)
	# HUD al final, cuando ya han desaparecido los efectos del precalentado original.
	for cl in capas_originales:
		(cl as CanvasLayer).visible = capas_originales[cl]
	await _capturar_hud()
	var f := FileAccess.open(DIR + "/capturas.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"fotos": fotos, "fallos": _fallos, "renderer": RenderingServer.get_current_rendering_method()}, "\t"))

func _capturar_hud() -> void:
	maqueta.call("visitar", 0)
	await avanzar(120)
	await RenderingServer.frame_post_draw
	_ok("control_hud.png", root.get_viewport().get_texture().get_image().save_png(DIR + "/control_hud.png") == OK)

func _firma_agua() -> Dictionary:
	var firma: Dictionary = {}
	for nombre in ["_mat_agua", "_mat_lecho_agua", "_mat_pared_cauce"]:
		var mat: Material = maqueta.get(nombre)
		if mat == null:
			continue
		firma[nombre] = mat.get_instance_id()
		if mat is ShaderMaterial:
			firma[nombre + "/shader"] = mat.shader.get_instance_id()
			for uniforme in mat.shader.get_shader_uniform_list():
				var clave := String(uniforme["name"])
				firma[nombre + "/" + clave] = mat.get_shader_parameter(clave)
	return firma
