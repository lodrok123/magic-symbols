extends SceneTree
var fallos: int = 0

func _initialize() -> void:
	call_deferred("_probar")

func _probar() -> void:
	# La prueba valida y comenta clips: guarda las valoraciones de Pablo (user://revision_animaciones.json) y las devuelve al acabar.
	var archivo: String = "user://revision_animaciones.json"
	var respaldo: String = FileAccess.get_file_as_string(archivo) if FileAccess.file_exists(archivo) else ""
	var lab = load("res://laboratorios/revision_animaciones/RevisionAnimaciones.tscn").instantiate()
	root.add_child(lab)
	await process_frame
	if OS.get_cmdline_user_args().has("captura"):
		lab.reproduciendo = false
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://output/revision_lab.png")
	comprobar(not lab.datos.is_empty(), "catálogo disponible")
	var filtro_correcto: bool = true
	for personaje in lab.datos:
		filtro_correcto = filtro_correcto and not personaje.clips.is_empty()
		for clip in personaje.clips:
			filtro_correcto = filtro_correcto and (not clip.avisos.is_empty() or lab.revision_ojo.has(str(personaje.id) + "/" + str(clip.clip)))
			filtro_correcto = filtro_correcto and int(lab.revisiones.get(str(personaje.id) + "/" + str(clip.clip), {}).get("estado", 0)) != 1
	comprobar(filtro_correcto, "solo personajes y animaciones con avisos o revisadas a ojo, sin las validadas")
	if not lab.revision_ojo.is_empty():
		var primero: String = str(lab.datos[0].id) + "/" + str(lab.datos[0].clips[0].clip)
		var hay_arregladas: bool = lab.revision_ojo.values().any(func(v) -> bool: return str(v.veredicto) == "arreglada")
		var esperado: String = "arreglada" if hay_arregladas else "mal"
		comprobar(str(lab.revision_ojo[primero].veredicto) == esperado, "con el catálogo a ojo, van primero las «%s»" % esperado)
		comprobar(lab.texto_revision.visible and (lab.texto_revision.text.contains("Arreglo") or lab.texto_revision.text.contains("Qué se ha hecho")), "el panel enseña qué pasa y qué hacer (o qué se ha hecho)")
	var original: Array = [{"id": "mixto", "clips": [{"clip": "sin", "avisos": []}, {"clip": "con", "avisos": [{"aviso": "tirón"}]}]}, {"id": "limpio", "clips": [{"clip": "sin", "avisos": []}]}]
	var filtrado: Array = lab._solo_con_avisos(original)
	comprobar(filtrado.size() == 1 and filtrado[0].clips.size() == 1 and filtrado[0].clips[0].clip == "con", "el filtro elimina clips limpios y personajes sin incidencias")
	comprobar(original[0].clips.size() == 2 and lab._solo_con_avisos([]).is_empty() and lab._solo_con_avisos([original[1]]).is_empty(), "catálogo original intacto y casos sin avisos vacíos")
	comprobar(lab._solo_con_avisos(original, {"mixto/con": {"estado": 1}}).is_empty(), "aceptadas ocultas aunque tengan avisos")
	comprobar(lab._solo_con_avisos(original, {"mixto/con": {"estado": 3}}).is_empty(), "descartadas ocultas aunque tengan avisos")
	if OS.get_cmdline_user_args().has("goblin_pasada"):
		var corregidas_visibles: Dictionary = {}
		for personaje in lab.datos:
			if personaje.id != "goblin_warrior_chibi":
				continue
			for clip in personaje.clips:
				comprobar(int(lab.revisiones.get("goblin_warrior_chibi/" + str(clip.clip), {}).get("estado", 0)) not in [1, 3], "goblin sin aceptadas ni descartadas")
				corregidas_visibles[clip.clip] = true
		for nombre in lab.GOBLIN.CLIPS:
			var registro: Dictionary = lab.revisiones["goblin_warrior_chibi/" + nombre]
			comprobar(corregidas_visibles.has(nombre) and int(registro.estado) == 0 and registro.historial.size() == 1, "goblin corregida visible e historial conservado " + nombre)
	comprobar(lab.pj._ap != null, "personaje real cargado")
	if OS.get_cmdline_user_args().has("tercera_pasada"):
		comprobar(lab.datos[0].clips.size() == 4, "solo cuatro casos en la tercera pasada")
		var correcto: bool = true
		for nombre in lab.CORRECCIONES.TERCERA_PASADA:
			var registro: Dictionary = lab.revisiones["jugadora_intermedia/" + nombre]
			correcto = correcto and int(registro.estado) == 0 and registro.historial.size() == 2 and int(registro.revision_correccion) == 2
		comprobar(correcto, "segunda decisión y comentarios archivados sin perder la primera")
	if OS.get_cmdline_user_args().has("segunda_pasada"):
		var jugadora: Dictionary = lab.datos[0]
		comprobar(jugadora.id == "jugadora_intermedia" and jugadora.clips.size() == 11, "segunda pasada con diez corregidas y una pendiente")
		var preservadas: bool = true
		for nombre in lab.CORRECCIONES.CLIPS:
			var registro: Dictionary = lab.revisiones["jugadora_intermedia/" + nombre]
			preservadas = preservadas and int(registro.estado) == 0 and registro.historial.size() == 1 and int(registro.historial[0].estado) == 2
		comprobar(preservadas, "diez correcciones pendientes, respuestas anteriores archivadas")
	var vista_inicial: Transform3D = lab.camara.transform
	var pulsar := InputEventMouseButton.new()
	pulsar.button_index = MOUSE_BUTTON_RIGHT
	pulsar.pressed = true
	pulsar.position = Vector2(700, 300)
	Input.parse_input_event(pulsar)
	await process_frame
	var arrastrar := InputEventMouseMotion.new()
	arrastrar.relative = Vector2(120, -50)
	Input.parse_input_event(arrastrar)
	await process_frame
	comprobar(not lab.camara.transform.is_equal_approx(vista_inicial), "arrastre derecho cambia la cámara")
	var soltar := InputEventMouseButton.new()
	soltar.button_index = MOUSE_BUTTON_RIGHT
	Input.parse_input_event(soltar)
	await process_frame
	comprobar(not lab.girando_camara and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "soltar devuelve el cursor")
	# Medir los huesos: el reloj podía avanzar aunque el mezclador estuviera inactivo.
	lab._clip(0)
	lab.reproduciendo = false
	lab.tiempo.value = 0.0
	lab._pose()
	var esqueleto: Skeleton3D = lab.pj.find_children("*", "Skeleton3D", true, false)[0]
	esqueleto.force_update_all_bone_transforms()
	var inicial: Array[Transform3D] = []
	for i in esqueleto.get_bone_count():
		inicial.append(esqueleto.get_bone_global_pose(i))
	lab.velocidad = 1.0
	lab.reproduciendo = true
	lab._process(0.8)
	lab.reproduciendo = false
	esqueleto.force_update_all_bone_transforms()
	var movimiento: float = 0.0
	for i in esqueleto.get_bone_count():
		var actual := esqueleto.get_bone_global_pose(i)
		movimiento = maxf(movimiento, actual.origin.distance_to(inicial[i].origin))
	comprobar(movimiento > 0.01, "reproducción cambia la pose real del esqueleto")
	lab._clip(0)
	lab.reproduciendo = false
	lab.tiempo.value = 0.0
	lab._paso(0.1)
	comprobar(absf(lab.tiempo.value - 0.1) < 0.002, "avance y pausa")
	lab.comentario.text = "Observación de prueba"
	lab.cambio.text = "Propuesta de prueba"
	lab.estado.select(2)
	var clave: String = lab._clave()
	lab._guardar()
	lab._clip(1)
	lab._clip(0)
	comprobar(lab.comentario.text == "Observación de prueba" and lab.estado.selected == 2, "valoración conservada entre clips")
	var disco = JSON.parse_string(FileAccess.get_file_as_string(lab.ARCHIVO))
	comprobar(disco[clave].cambio == "Propuesta de prueba", "propuesta escrita en disco")
	lab.estado.select(1)
	lab._guardar_y_actualizar()
	var aceptada_visible: bool = false
	for personaje in lab.datos:
		for clip in personaje.clips:
			aceptada_visible = aceptada_visible or str(personaje.id) + "/" + str(clip.clip) == clave
	comprobar(not aceptada_visible and lab.revisiones[clave].comentario == "Observación de prueba", "validar y guardar oculta el clip y conserva su respuesta")
	for i in [4, 5]:
		lab._personaje(i)
		comprobar(lab.pj._ap != null and not lab.ficha.is_empty(), "carga de otro humanoide")
	print("TOTAL DE FALLOS: ", fallos)
	lab.queue_free()
	await process_frame
	if respaldo != "":
		var f := FileAccess.open(archivo, FileAccess.WRITE)
		f.store_string(respaldo)
		f.close()
	elif FileAccess.file_exists(archivo):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(archivo))
	quit(fallos)

func comprobar(ok: bool, texto: String) -> void:
	if not ok:
		fallos += 1
	print("OK " if ok else "FALLO ", texto)
