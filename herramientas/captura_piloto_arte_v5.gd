extends "res://herramientas/escenario_base.gd"
## Capturas y contratos del piloto de arte V5 (5/12/2026). Se juega la escena real; el agua ha de ser la misma con el piloto y sin él.
##
##   godot --path . --fixed-fps 60 --resolution 1600x900 -s res://herramientas/captura_piloto_arte_v5.gd [-- solo_fotos]
##
## Deja en docs/capturas/piloto_arte_v5_2026-12-05/ una pareja base / piloto por rincón, los controles (ORTO, estados del suelo, HUD, agua)
## y `capturas.json` con el manifiesto y la medida del agua.
const DIR := "res://docs/capturas/piloto_arte_v5_2026-12-05"
## [nombre, casilla, giro de cámara (°), preajuste de la cámara A]
const VISTAS: Array = [
	["01_entrada", Vector2i(8, 26), 0.0, 3],
	["02_sendero", Vector2i(10, 22), 10.0, 3],
	["03_bifurcacion", Vector2i(11, 20), -30.0, 3],
	["04_puente", Vector2i(12, 16), 0.0, 3],
	["05_poza", Vector2i(6, 18), 20.0, 3],
	["06_recodo", Vector2i(21, 15), 25.0, 3],
	["07_escalera", Vector2i(14, 11), 0.0, 3],
	["08_terraza", Vector2i(15, 8), 0.0, 3],
	["09_santuario", Vector2i(15, 6), 0.0, 3],
	["10_casa_castro", Vector2i(20, 21), 0.0, 3],
	["11_claro_brasero", Vector2i(19, 27), 10.0, 3],
	["12_bosque_norte", Vector2i(24, 7), -40.0, 3],
	["13_panoramica_claro", Vector2i(10, 23), 0.0, 0],
	["14_panoramica_rio", Vector2i(14, 12), 0.0, 0],
]
var fotos: Array = []
var medida_agua: Array = []


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600, 900)
	await cargar("res://laboratorios/piloto_v5/PilotoArteV5.tscn", false)
	if maqueta == null:
		return
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	var capas: Dictionary = {}
	for cl in root.find_children("*", "CanvasLayer", true, false):
		capas[cl] = (cl as CanvasLayer).visible
		(cl as CanvasLayer).visible = false
	await avanzar(240)       # que se apaguen los efectos del precalentado
	_comprobar_relieve_v5()
	if "solo_agua" in OS.get_cmdline_user_args():
		await _medir_agua()
		_guardar_manifiesto()
		return
	if "rapida" in OS.get_cmdline_user_args():
		for i in [1, 3, 6, 8, 11, 12]:
			var v: Array = VISTAS[i]
			colocar_jugador(v[1])
			maqueta.call("fijar_modo", 1, v[3])
			maqueta.set("_giro_cam", v[2])
			maqueta.set("_camara_salto", true)
			await avanzar(70)
			_ok(v[0], await _foto(v[0] + "_piloto.png"))
		return
	var agua: Node = maqueta.get("_agua_render")
	var agua_id := agua.get_instance_id()
	var rampas := JSON.stringify(Terreno3D.rampas_acotadas)
	var sol: DirectionalLight3D = maqueta.get("_sol")
	var sol_antes := [sol.light_color, sol.light_energy, sol.rotation_degrees]
	# --- Parejas base / piloto ---
	for v in VISTAS:
		for activo in [false, true]:
			var firma := _firma_agua()
			maqueta.call("poner_piloto", activo)
			_ok("materiales del agua intactos al alternar (%s)" % v[0], _firma_agua() == firma)
			colocar_jugador(v[1])
			maqueta.call("fijar_modo", 1, v[3])
			maqueta.set("_giro_cam", v[2])
			maqueta.set("_camara_salto", true)
			await avanzar(70)
			var nombre := "%s_%s.png" % [v[0], "piloto" if activo else "base"]
			_ok(nombre, await _foto(nombre))
			fotos.append({"archivo": nombre, "piloto": activo, "celda": [v[1].x, v[1].y], "giro": v[2], "preajuste": v[3]})
	_ok("el sol de siempre no cambia (lo usa el agua)", [sol.light_color, sol.light_energy, sol.rotation_degrees] == sol_antes)
	_ok("mismo renderer del agua al alternar", (maqueta.get("_agua_render") as Node).get_instance_id() == agua_id)
	_ok("rampas jugables conservadas", JSON.stringify(Terreno3D.rampas_acotadas) == rampas)
	_ok("agua existente", Terreno3D.agua_sim != null)
	await _medir_agua()
	if "solo_fotos" in OS.get_cmdline_user_args():
		_guardar_manifiesto()
		return
	# --- Juego ---
	maqueta.call("poner_piloto", true)
	await avanzar(10)
	var arbol := Vector3(6.4 * Terreno3D.casilla, Terreno3D.alto_suelo, 24.6 * Terreno3D.casilla)
	_ok("el tronco del roble de la entrada es sólido", not jugador.call("_puede_estar", arbol))
	var monte := Vector3(5.3 * Terreno3D.casilla, Terreno3D.alto_suelo, 22.4 * Terreno3D.casilla)
	_ok("relieve jugable registrado", Terreno3D.realce_en(monte) > 0.1, "%.2f u" % Terreno3D.realce_en(monte))
	colocar_jugador(Vector2i(14, 27))
	await avanzar(30)
	_ok("los pies apoyan sobre el relieve", absf(jugador.position.y - Terreno3D.alto_suelo - Terreno3D.realce_en(jugador.position)) < 0.08, str(jugador.position))
	# Cada cuerpo sólido del vestido cierra su casilla entera para goblins y hechizos: el sendero ha de quedar libre de ellos.
	var cerradas: Dictionary = maqueta.get("_bloqueos")
	var pisadas: Array = []
	for c in [Vector2i(8, 26), Vector2i(9, 25), Vector2i(9, 24), Vector2i(10, 23), Vector2i(10, 22), Vector2i(10, 21), Vector2i(11, 20), Vector2i(11, 19), Vector2i(11, 18), Vector2i(12, 17),
			Vector2i(12, 16), Vector2i(12, 15), Vector2i(12, 14), Vector2i(12, 13), Vector2i(12, 12), Vector2i(13, 11), Vector2i(14, 11), Vector2i(15, 11), Vector2i(15, 10), Vector2i(15, 9), Vector2i(15, 8), Vector2i(15, 7), Vector2i(15, 6)]:
		if cerradas.has(c):
			pisadas.append(c)
	_ok("el sendero no pasa por casillas cerradas por el vestido", pisadas.is_empty(), str(pisadas))
	colocar_jugador(Vector2i(15, 7))
	await avanzar(10)
	_ok("el altar del santuario se pisa", await mover_hacia(Vector2i(15, 6), 6.0, 0.35) and jugador.position.y > Terreno3D.y_pies(Vector2i(15, 6)) - 0.05, str(jugador.position))
	colocar_jugador(Vector2i(8, 26))
	maqueta.call("fijar_modo", 1, 3)
	await avanzar(20)
	var bien := true
	for c in [Vector2i(9, 24), Vector2i(10, 22), Vector2i(11, 20), Vector2i(12, 17), Vector2i(12, 15)]:
		bien = bien and await mover_hacia(c, 10.0, 0.6)
	_ok("recorrido por el sendero hasta el puente", bien, str(celda_jugador()))
	_ok("cruce del puente", await mover_hacia(Vector2i(12, 12), 12.0, 0.45), str(celda_jugador()))
	bien = await mover_hacia(Vector2i(14, 11), 8.0, 0.5)
	bien = bien and await mover_hacia(Vector2i(15, 11), 6.0, 0.4)
	_ok("llegada al pie de la escalera", bien, str(celda_jugador()))
	_ok("subida por los peldaños", await mover_hacia(Vector2i(15, 8), 14.0, 0.4), str(celda_jugador()))
	_ok("altura de la terraza al llegar", absf(jugador.position.y - Terreno3D.y_pies(Vector2i(15, 8))) < 0.15, str(jugador.position))
	var muro := Vector3(15.0 * Terreno3D.casilla, Terreno3D.y_pies(Vector2i(15, 5)), 6.4 * Terreno3D.casilla - 3.4)
	_ok("el muro del santuario es sólido", not jugador.call("_puede_estar", muro))
	# --- Teclas ---
	maqueta.call("fijar_modo", 0, 0)
	var tecla := InputEventKey.new()
	tecla.keycode = KEY_INSERT
	tecla.pressed = true
	maqueta.call("_unhandled_input", tecla)
	_ok("Ins cambia de cámara", maqueta.get("cp_modo") == 1)
	tecla.keycode = KEY_F1
	tecla.ctrl_pressed = true
	maqueta.call("_unhandled_input", tecla)
	_ok("Ctrl+F1 muestra la base", not maqueta.get("piloto_activo"))
	maqueta.call("_unhandled_input", tecla)
	_ok("Ctrl+F1 recupera el piloto", maqueta.get("piloto_activo"))
	var destinos: Array = maqueta.get("VISTAS")
	for i in destinos.size():
		tecla.keycode = KEY_1 + i
		maqueta.call("_unhandled_input", tecla)
		await avanzar(4)
		_ok("Ctrl+%d visita su rincón" % (i + 1), celda_jugador() == destinos[i][0])
	# --- Controles de lectura ---
	var estados := Terreno3D.estados.a_dic()
	for i in 3:
		for dx in 2:
			for dy in 2:
				Terreno3D.estados.poner(Vector2i(8 + i * 2 + dx, 23 + dy), ["quemada", "mojada", "helada"][i], true, 1.0, 60.0)
	colocar_jugador(Vector2i(10, 26))
	maqueta.call("fijar_modo", 1, 3)
	maqueta.set("_giro_cam", 0.0)
	maqueta.set("_camara_salto", true)
	await avanzar(180)
	_ok("control_estados.png", await _foto("control_estados.png"))
	Terreno3D.estados.desde_dic(estados)
	colocar_jugador(Vector2i(12, 16))
	maqueta.call("fijar_modo", 0, 0)
	maqueta.set("_camara_salto", true)
	await avanzar(70)
	_ok("control_orto.png", await _foto("control_orto.png"))
	for cl in capas:
		(cl as CanvasLayer).visible = capas[cl]
	maqueta.call("fijar_modo", 1, 3)
	maqueta.call("visitar", 0)
	await avanzar(120)
	_ok("control_hud.png", await _foto("control_hud.png"))
	# La luz del entorno ha de dejar leer los efectos existentes durante el juego.
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_INHERIT
	colocar_jugador(Vector2i(16, 8))
	maqueta.set("_giro_cam", 0.0)
	maqueta.set("_camara_salto", true)
	await avanzar(30)
	_ok("se puede lanzar fuego en el entorno V4", lanzar("fuego", ["flecha"], Vector3(1, 0, -0.5)))
	await avanzar(10)
	_ok("control_combate.png", await _foto("control_combate.png"))
	_comprobar_ejes_follaje()
	await _recorrer_relieve_v5()
	_guardar_manifiesto()
	# Liberar la escena antes de cerrar el dispositivo de render, también en las herramientas de captura.
	maqueta.queue_free()
	maqueta = null
	jugador = null
	lanzador = null
	await avanzar(5)
	_ok("el perfil del piloto se libera al salir de la escena", not Terreno3D.perfil_relieve.is_valid())
	_guardar_manifiesto()


func _comprobar_relieve_v5() -> void:
	var mallas: Array = maqueta.get("_mallas_relieve")
	var rng := RandomNumberGenerator.new()
	rng.seed = 512205
	var error_max := 0.0
	var muestras := 0
	var relieve_max_bajo := 0.0
	var relieve_max_alto := 0.0
	for obj in mallas:
		var mi := obj as MeshInstance3D
		var a := mi.mesh.surface_get_arrays(0)
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ids: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in ceili(600.0 / float(mallas.size())):
			var t := rng.randi_range(0, ids.size() / 3 - 1) * 3
			var p: Vector3 = mi.global_transform * (vs[ids[t]] * 0.23 + vs[ids[t + 1]] * 0.31 + vs[ids[t + 2]] * 0.46)
			var terreno := Terreno3D.relieve_terreno_en(p)
			var base := Terreno3D.y_pies(Terreno3D.celda_de(p))
			error_max = maxf(error_max, absf(p.y - base - terreno))
			if Terreno3D.altura_en(Terreno3D.celda_de(p)) == 2:
				relieve_max_alto = maxf(relieve_max_alto, terreno)
			else:
				relieve_max_bajo = maxf(relieve_max_bajo, terreno)
			muestras += 1
	_ok("la malla coincide con la altura física en interior de triángulos", muestras >= 600 and error_max < 0.015, "error máximo %.4f u, %d puntos" % [error_max, muestras])
	_ok("relieve visible en el suelo bajo", relieve_max_bajo > 1.2, "%.2f u" % relieve_max_bajo)
	_ok("las terrazas tienen relieve propio", relieve_max_alto > 0.7, "%.2f u" % relieve_max_alto)
	var agua_correcta := true
	for c in [Vector2i(12, 13), Vector2i(12, 14), Vector2i(26, 13), Vector2i(27, 12)]:
		agua_correcta = agua_correcta and is_zero_approx(Terreno3D.relieve_terreno_en(Terreno3D.centro_de(c, 0.0)))
	_ok("agua y puente excluidos del perfil", agua_correcta)
	var c_bloque := Vector2i(13, 25)
	var p_bloque := Terreno3D.centro_de(c_bloque, 0.0)
	var altura_previa := Terreno3D.relieve_terreno_en(p_bloque)
	var nivel_previo := Terreno3D.altura_en(c_bloque)
	Terreno3D.fijar_altura(c_bloque, 2)
	_ok("levantar un bloque no cambia el perfil del terreno original", is_equal_approx(Terreno3D.relieve_terreno_en(p_bloque), altura_previa))
	Terreno3D.fijar_altura(c_bloque, nivel_previo)
	maqueta.call("poner_piloto", false)
	_ok("el laboratorio base conserva su perfil anterior", not Terreno3D.perfil_relieve.is_valid())
	maqueta.call("poner_piloto", true)


func _recorrer_relieve_v5() -> void:
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	for c in [Vector2i(13, 25), Vector2i(18, 7)]:
		colocar_jugador(c)
		await avanzar(100)
		var esperado := Terreno3D.y_superficie(jugador.position)
		_ok("los pies apoyan en el relieve de %s" % str(c), absf(jugador.position.y - esperado) < 0.08, "pies %.3f, suelo %.3f" % [jugador.position.y, esperado])
	colocar_jugador(Vector2i(11, 25))
	await avanzar(80)
	_ok("se camina por la loma del claro", await mover_hacia(Vector2i(13, 25), 12.0, 0.4), str(jugador.position))
	colocar_jugador(Vector2i(17, 8))
	await avanzar(80)
	_ok("se camina por el relieve de la terraza", await mover_hacia(Vector2i(18, 7), 12.0, 0.4), str(jugador.position))


func _comprobar_ejes_follaje() -> void:
	var comprobados := 0
	var correctos := true
	var vestido: Node3D = maqueta.get("_v4")
	for obj in vestido.get_children():
		if not obj is MultiMeshInstance3D:
			continue
		var mm: MultiMesh = (obj as MultiMeshInstance3D).multimesh
		for i in mm.mesh.get_surface_count():
			var mat := mm.mesh.surface_get_material(i) as ShaderMaterial
			if mat == null or not mat.shader.resource_path.ends_with("v4_follaje.gdshader"):
				continue
			var eje: Vector3 = mat.get_shader_parameter("arriba_local")
			for k in mm.instance_count:
				var real := (mm.get_instance_transform(k).basis * eje).normalized()
				correctos = correctos and real.dot(Vector3.UP) > 0.999
				comprobados += 1
	_ok("el gradiente del follaje sigue la vertical real de los assets", correctos and comprobados > 100, "%d instancias" % comprobados)


func _foto(nombre: String) -> bool:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	return img.save_png(DIR + "/" + nombre) == OK and img.get_width() == 1600


## El agua, con la base y con el piloto, desde la misma cámara y SIN sombras (los árboles nuevos sí dan sombra sobre ella, como cualquier objeto):
## media del color de los píxeles que son agua en las dos fotos. Contrato: menos de 8 niveles de 255 por canal.
func _medir_agua() -> void:
	var luces: Array = maqueta.find_children("*", "DirectionalLight3D", true, false)
	var env: Environment = maqueta.get("_env")
	# La altura del relieve cambia los pies y con ellos la cámara de persecución. Una cámara
	# independiente y TIME detenido permiten comparar los mismos píxeles y la misma fase de ondas.
	var escala_anterior := Engine.time_scale
	Engine.time_scale = 0.0
	for celda in [Vector2i(17, 16), Vector2i(26, 14)]:
		maqueta.call("poner_piloto", false)
		colocar_jugador(celda)
		maqueta.call("fijar_modo", 1, 1)
		maqueta.set("_giro_cam", 0.0)
		maqueta.set("_camara_salto", true)
		await avanzar(90)
		var original := root.get_camera_3d()
		var fija := Camera3D.new()
		maqueta.add_child(fija)
		fija.projection = original.projection
		fija.fov = original.fov
		fija.size = original.size
		fija.near = original.near
		fija.far = original.far
		fija.keep_aspect = original.keep_aspect
		fija.global_transform = original.global_transform
		var imagenes: Array = []
		for activo in [false, true]:
			maqueta.call("poner_piloto", activo)
			env.fog_enabled = false
			for l in luces:
				(l as DirectionalLight3D).shadow_enabled = false
			colocar_jugador(celda)
			maqueta.call("fijar_modo", 1, 1)
			maqueta.set("_giro_cam", 0.0)
			maqueta.set("_camara_salto", true)
			await avanzar(90)
			fija.make_current()
			await avanzar(2)
			await RenderingServer.frame_post_draw
			var img := root.get_viewport().get_texture().get_image()
			img.save_png("%s/control_agua_%d_%s.png" % [DIR, celda.x, "piloto" if activo else "base"])
			imagenes.append(img)
		var a: Image = imagenes[0]
		var b: Image = imagenes[1]
		var suma_a := Vector3.ZERO
		var suma_b := Vector3.ZERO
		var n := 0
		for y in range(0, a.get_height(), 2):
			for x in range(0, a.get_width(), 2):
				var ca := a.get_pixel(x, y)
				var cb := b.get_pixel(x, y)
				if ca.b > ca.r * 1.3 and ca.b > 0.47 and ca.g > ca.r * 1.1 and cb.b > cb.r * 1.3 and cb.b > 0.47:
					suma_a += Vector3(ca.r, ca.g, ca.b)
					suma_b += Vector3(cb.r, cb.g, cb.b)
					n += 1
		var dif := (suma_b - suma_a) / maxf(n, 1) * 255.0
		medida_agua.append({"celda": [celda.x, celda.y], "pixeles": n, "base": _v4(suma_a / maxf(n, 1) * 255.0), "piloto": _v4(suma_b / maxf(n, 1) * 255.0), "diferencia": _v4(dif)})
		_ok("el agua conserva su color en (%d, %d)" % [celda.x, celda.y], n > 2000 and absf(dif.x) < 8.0 and absf(dif.y) < 8.0 and absf(dif.z) < 8.0, "diferencia media RGB %s sobre 255, %d píxeles" % [_v4(dif), n])
		original.make_current()
		fija.queue_free()
	for l in luces:
		(l as DirectionalLight3D).shadow_enabled = true
	Engine.time_scale = escala_anterior
	maqueta.call("poner_piloto", true)


func _v4(v: Vector3) -> Array:
	return [snappedf(v.x, 0.1), snappedf(v.y, 0.1), snappedf(v.z, 0.1)]


func _guardar_manifiesto() -> void:
	var f := FileAccess.open(DIR + "/capturas.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"fotos": fotos, "agua": medida_agua, "fallos": _fallos, "renderer": RenderingServer.get_current_rendering_method(),
		"gpu": RenderingServer.get_video_adapter_name(), "resolucion": [1600, 900]}, "\t"))


func _firma_agua() -> Dictionary:
	var firma: Dictionary = {}
	for nombre in ["_mat_agua", "_mat_lecho_agua", "_mat_pared_cauce"]:
		var mat: Material = maqueta.get(nombre)
		if mat == null:
			continue
		firma[nombre] = mat.get_instance_id()
		if mat is ShaderMaterial:
			firma[nombre + "/shader"] = (mat as ShaderMaterial).shader.get_instance_id()
			for uniforme in (mat as ShaderMaterial).shader.get_shader_uniform_list():
				var clave := String(uniforme["name"])
				firma[nombre + "/" + clave] = (mat as ShaderMaterial).get_shader_parameter(clave)
	return firma


