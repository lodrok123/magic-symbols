extends SceneTree
const C = preload("res://jugador/correcciones_revision_jugadora.gd")
var fallos: int = 0
var directorio: String = "res://output/revision_jugadora_r" + str(C.VERSION + 1)
var nombres_captura: Array = C.CLIPS
var tiempos_captura: Array = [1.33, 0.27, 0.37, 0.43, 0.33, 2.2, 0.77, 0.0, 0.27, 0.8]
var titulo_antes: String = "ANTES"
var titulo_despues: String = "SEGUNDA PASADA"

func _initialize() -> void:
	call_deferred("_probar")

func _probar() -> void:
	# 27/12/2026: `output/` no está en git; sin la carpeta no se podía escribir el informe y la prueba se cortaba.
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directorio))
	Pj3D.validar_al_cargar = false
	C.activo = false
	var antes := Pj3D.new()
	root.add_child(antes)
	antes.cargar("jugadora_intermedia")
	C.activo = true
	var despues := Pj3D.new()
	root.add_child(despues)
	despues.cargar("jugadora_intermedia")
	var sk: Skeleton3D = despues.find_children("*", "Skeleton3D", true, false)[0]
	var informe: Dictionary = {}
	for nombre in antes.lista_clips():
		var a := antes._ap.get_animation(nombre)
		var b := despues._ap.get_animation(nombre)
		if not C.CLIPS.has(nombre):
			# 27/12/2026: se compara el CONTENIDO (los clips `Mid_` se construyen de nuevo para cada modelo, así que no son el mismo objeto).
			comprobar(mismo_contenido(a, b), "sin alterar " + nombre)
			continue
		comprobar(is_equal_approx(a.length, b.length), "duración conservada " + nombre)
		var limites: Dictionary = {}
		for t in b.get_track_count():
			if b.track_get_type(t) != Animation.TYPE_ROTATION_3D:
				continue
			var hueso := String(b.track_get_path(t)).get_slice(":", 1)
			var idx := sk.find_bone(hueso)
			var rest := sk.get_bone_rest(idx).basis.get_rotation_quaternion()
			var maximo: float = 0
			for k in b.track_get_key_count(t):
				var q: Quaternion = b.track_get_key_value(t, k)
				comprobar(q.is_finite() and absf(q.length() - 1) < 0.002, "quaternion válido", false)
				maximo = maxf(maximo, rad_to_deg(rest.angle_to(q)))
			if hueso.ends_with("Hand"):
				limites[hueso] = maximo
				if nombre != "coger_lanzar":
					comprobar(maximo <= (65.1 if nombre == "ChargedGroundSlam" else 55.1), "muñeca sin giro excesivo " + nombre + " " + hueso)
		informe[nombre] = {"duracion": b.length, "munecas_grados": limites}
	# Cambio real de muñeca, tirón y amplitud del cuerpo, sin tocar las marcas de acción.
	var pista := -1
	var a := antes._ap.get_animation("CastOneHandFront")
	var b := despues._ap.get_animation("CastOneHandFront")
	for t in a.get_track_count():
		if a.track_get_type(t) == Animation.TYPE_ROTATION_3D and String(a.track_get_path(t)).ends_with(":mixamorig_RightForeArm"):
			pista = t
	var salto_antes: float = 0
	var salto_despues: float = 0
	for k in range(1, int(a.length * 30)):
		salto_antes = maxf(salto_antes, rad_to_deg(a.rotation_track_interpolate(pista, (k - 1) / 30.0).angle_to(a.rotation_track_interpolate(pista, k / 30.0))))
		salto_despues = maxf(salto_despues, rad_to_deg(b.rotation_track_interpolate(pista, (k - 1) / 30.0).angle_to(b.rotation_track_interpolate(pista, k / 30.0))))
	comprobar(salto_despues < salto_antes * 0.5, "tirón reducido a menos de la mitad")
	informe["tiron"] = {"antes": salto_antes, "despues": salto_despues}
	for pj in [antes, despues]:
		pj.set_process(false)
		pj.arbol().active = false
		pj.arbol().set_process(false)
		pj._ap.active = true
		pj._ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var pies_antes: Skeleton3D = antes.find_children("*", "Skeleton3D", true, false)[0]
	var deriva: float = 0.0
	for k in range(121):
		var tiempo: float = antes._ap.get_animation("coger_lanzar").length * k / 120.0
		for pj in [antes, despues]:
			pj._ap.play("coger_lanzar")
			pj._ap.seek(tiempo, true)
			pj._ap.pause()
		pies_antes.force_update_all_bone_transforms()
		sk.force_update_all_bone_transforms()
		for lado in ["Left", "Right"]:
			var idx := sk.find_bone("mixamorig_" + lado + "Foot")
			deriva = maxf(deriva, sk.get_bone_global_pose(idx).origin.distance_to(pies_antes.get_bone_global_pose(idx).origin))
	comprobar(deriva < 0.005, "pies conservados al reducir sentadilla (<5 mm)")
	informe["deriva_pies_m"] = deriva
	var f := FileAccess.open(directorio.path_join("medidas_correccion.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(informe, "\t"))
	if OS.get_cmdline_user_args().has("captura"):
		await _capturas(antes, despues)
	print("TOTAL DE FALLOS: ", fallos)
	antes.queue_free()
	despues.queue_free()
	await process_frame
	quit(fallos)

## Misma duración, mismo bucle y las mismas pistas con las mismas claves (tiempo, valor y transición).
func mismo_contenido(a: Animation, b: Animation) -> bool:
	if a == null or b == null:
		return false
	if a.length != b.length or a.loop_mode != b.loop_mode or a.get_track_count() != b.get_track_count():
		return false
	for t in a.get_track_count():
		if a.track_get_type(t) != b.track_get_type(t) or a.track_get_path(t) != b.track_get_path(t) or a.track_get_key_count(t) != b.track_get_key_count(t):
			return false
		for k in a.track_get_key_count(t):
			if a.track_get_key_time(t, k) != b.track_get_key_time(t, k) or a.track_get_key_transition(t, k) != b.track_get_key_transition(t, k) or a.track_get_key_value(t, k) != b.track_get_key_value(t, k):
				return false
	return true

func comprobar(ok: bool, texto: String, mostrar: bool = true) -> void:
	if not ok:
		fallos += 1
	if mostrar or not ok:
		print("OK " if ok else "FALLO ", texto)

func _capturas(antes: Pj3D, despues: Pj3D) -> void:
	root.size = Vector2i(1200, 800)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-40, -30, 0)
	root.add_child(luz)
	var mundo := WorldEnvironment.new()
	mundo.environment = Environment.new()
	mundo.environment.background_mode = Environment.BG_COLOR
	mundo.environment.background_color = Color("26303c")
	mundo.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	mundo.environment.ambient_light_color = Color.WHITE
	mundo.environment.ambient_light_energy = 0.7
	root.add_child(mundo)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.4
	cam.position = Vector3(0, 1.8, 4)
	root.add_child(cam)
	cam.look_at(Vector3(0, 0.85, 0))
	antes.position.x = -0.65
	despues.position.x = 0.65
	for pj in [antes, despues]:
		pj.set_process(false)
		pj.arbol().active = false
		pj.arbol().set_process(false)
		pj._ap.active = true
		pj._ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var capa := CanvasLayer.new()
	root.add_child(capa)
	var etiqueta := Label.new()
	etiqueta.position = Vector2(30, 25)
	etiqueta.add_theme_font_size_override("font_size", 26)
	capa.add_child(etiqueta)
	for i in nombres_captura.size():
		var nombre: String = nombres_captura[i]
		for pj in [antes, despues]:
			pj.libro_en_manos(nombre.begins_with("CastOneHand"), 0.0, "izquierda", true)
			pj.libro_asentar()
			for particulas in pj.find_children("*", "GPUParticles3D", true, false):
				particulas.visible = false
			pj._ap.play(nombre)
			pj._ap.seek(tiempos_captura[i], true)
			pj._ap.pause()
		etiqueta.text = nombre + "   %.2f s\n%s                         %s" % [tiempos_captura[i], titulo_antes, titulo_despues]
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(directorio.path_join(nombre + ".png"))
