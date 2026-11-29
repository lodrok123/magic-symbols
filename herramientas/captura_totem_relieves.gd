extends "res://herramientas/escenario_base.gd"
## RELIEVES DEL TÓTEM ENCENDIDOS (28/11/2026, Pablo: «ilumina los símbolos marcados en amarillo brillante, uno por cada activación»).
## Carga un nivel con tótem, enciende los braseros uno a uno y saca el tótem de cerca: 0, 1, 2 y 3 (completo) para un contador de 3, y 2 de 2 para uno de 2.
## Comprueba además que son relieves (segundo pase presente), que no quedan símbolos pintados con 3, y qué zona se enciende en cada paso. Necesita ventana:
##   godot --path . --script res://herramientas/captura_totem_relieves.gd [-- escena=res://escenas/PruebaPtFuego.tscn dir=res://docs/capturas/totem_relieves_2026-11-28 sufijo=]
## Sin `escena`, PtFuego (cueva). Escribe en `dir`.

var ruta: String = "res://escenas/PruebaPtFuego.tscn"
var dir: String = "res://docs/capturas/totem_relieves_2026-11-28"
var sufijo: String = ""


func _escenario() -> void:
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("escena="):
			ruta = String(a).substr(7)
		if String(a).begins_with("dir="):
			dir = String(a).substr(4)
		if String(a).begins_with("sufijo="):
			sufijo = String(a).substr(7)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	root.get_window().size = Vector2i(1600, 900)
	Flags.nuevo()
	Estado.nuevo()
	await cargar(ruta, false)
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	var ct: ContadorReactivos3D = null
	var ct2: ContadorReactivos3D = null
	for n in maqueta.find_children("*", "", true, false):
		if n is ContadorReactivos3D and (n as ContadorReactivos3D).celda.x >= 0:
			if (n as ContadorReactivos3D).minimo == 3:
				ct = n
			elif (n as ContadorReactivos3D).minimo == 2:
				ct2 = n
	if ct == null and ct2 == null:      # otro nivel (p. ej. el bosque de día): el primer tótem que haya, con la cuenta que tenga
		for n in maqueta.find_children("*", "", true, false):
			if n is ContadorReactivos3D and (n as ContadorReactivos3D).celda.x >= 0 and ct2 == null:
				ct2 = n
	_ok("hay un contador (de 3 o de otra cuenta)", ct != null or ct2 != null)
	if ct != null:
		await _recorrer(ct, "totem_%s", true)
	if ct2 != null:
		await _recorrer(ct2, "totem_2de2", false)
	else:
		print("(no hay contador de 2 en este nivel)")
	if ct != null and sufijo == "":
		# Un contador de 5 (más de 3: símbolos pintados de apoyo + los 3 relieves), con todo encendido.
		var gs := GDScript.new()
		gs.source_code = "extends Node\nvar is_lit: bool = true\n"
		gs.reload()
		var lista: Array = []
		for i in 5:
			var d := Node.new()
			d.set_script(gs)
			maqueta.add_child(d)
			lista.append(d)
		var c5 := ContadorReactivos3D.new()
		c5.preparar(lista, 5, Terreno3D.celda_de(ct.global_position) + Vector2i(4, 0))
		maqueta.add_child(c5)
		await avanzar_s(1.2)
		await _foto(c5.global_position, "totem_5_con_apoyo.png")


func _recorrer(ct: ContadorReactivos3D, patron: String, tres: bool) -> void:
	_ok("es un tótem con relieves (segundo pase) y sin rótulo", ct.get("_totem") != null and ct.get("_rotulo") == null and ct.get("_relieve") != null)
	var p: Vector3 = ct.global_position
	colocar_jugador(Terreno3D.celda_de(p) + Vector2i(0, 3))
	await avanzar_s(1.0)
	if tres:
		_ok("3 zonas de relieve y 0 símbolos pintados", (ct.get("_zonas") as Array).size() == 3 and (ct.get("_simbolos") as Array).is_empty())
		await _foto(p, (patron % "0") + sufijo + ".png")
	for i in ct.lista.size():
		ct.lista[i].call("encender_llama")
		await avanzar_s(0.9)
		var niv: Array = ct.get("_niveles")
		print("  con %d encendidos: niveles hombro_izq=%.2f hombro_der=%.2f medallon=%.2f" % [i + 1, niv[0], niv[1], niv[2]])
		if tres:
			if i == 0:
				await _foto(p, (patron % "1") + sufijo + ".png")
			elif i == 1:
				await _foto(p, (patron % "2") + sufijo + ".png")
			else:
				_ok("completo (3 de 3): los tres indicadores Y el aro encendidos", ct.completo and niv[0] > 0.5 and niv[1] > 0.5 and niv[2] > 0.5 and niv[3] > 0.5)
				await _foto(p, (patron % "3") + sufijo + ".png")
				await _foto(p, (patron % "3_completo_cerca") + sufijo + ".png", true)      # 28/11 v2: primer plano, para ver el trazo
		elif i == ct.lista.size() - 1:
			_ok("completo: el aro encendido y, con 2, los dos hombros y la banda apagada", ct.completo and niv[3] > 0.5 and (ct.minimo != 2 or (niv[0] > 0.5 and niv[1] > 0.5 and niv[2] < 0.01)))
			await _foto(p, patron + sufijo + ".png")


func _foto(p: Vector3, nombre: String, cerca: bool = false) -> void:
	var cam_juego: Camera3D = root.get_viewport().get_camera_3d()
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false           # los rótulos del puzle («¡Puzle resuelto!») salen después de la carga
	var cam := Camera3D.new()
	cam.fov = 40.0
	maqueta.add_child(cam)
	# Más cerca que la cámara de captura de 24/11, con la inclinación de la del juego (mira a ~30° sobre el suelo).
	cam.global_position = p + (Vector3(0.0, 1.6, 1.9) if cerca else Vector3(0.0, 1.9, 3.6))
	cam.look_at(p + (Vector3(0.0, 1.1, -0.2) if cerca else Vector3(0.0, 0.95, -0.2)))
	cam.current = true
	await avanzar(8)
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(dir + "/" + nombre))
	print("captura: ", nombre)
	cam.current = false
	if cam_juego != null and is_instance_valid(cam_juego):
		cam_juego.current = true
	cam.queue_free()
