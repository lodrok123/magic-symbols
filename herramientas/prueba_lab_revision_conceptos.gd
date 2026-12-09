extends SceneTree
## 8/12/2026 · PRUEBA del laboratorio de revisión de conceptos (laboratorios/lab_revision_conceptos.gd). Trabaja sobre una COPIA de la tanda en
## user://prueba_lab_conceptos (no toca la revisión de Pablo). Con ventana, guarda además una captura en res://output/lab_revision_conceptos.png.
##   godot --path . --script res://herramientas/prueba_lab_revision_conceptos.gd [--headless]

const TANDA: String = "res://docs/conceptos/fuego_agua_bosque_22_42"
const COPIA: String = "user://prueba_lab_conceptos"

var _fallos: int = 0


func _ok(texto: String, bien: bool, detalle: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + texto + ("  " + detalle if detalle != "" else ""))
	if not bien:
		_fallos += 1


func _initialize() -> void:
	_correr.call_deferred()


## Tanda «montados» (puzles ya en el catálogo): ids de plantilla, decisiones previas del catálogo y enlace con el registro de revisiones del juego
## (aquí uno falso en la copia, para no tocar el de verdad).
func _montados() -> void:
	const MONT: String = "res://docs/conceptos/montados"
	const COPIA_M: String = "user://prueba_lab_montados"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(COPIA_M))
	for f in DirAccess.get_files_at(MONT):
		if f.ends_with(".import") or f == "revision_historial.jsonl":
			continue
		DirAccess.copy_absolute(ProjectSettings.globalize_path(MONT + "/" + f), ProjectSettings.globalize_path(COPIA_M + "/" + f))
	for f in ["revision_historial.jsonl", "revisiones_juego.jsonl"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(COPIA_M + "/" + f))
	# Nivel 2: solo las fotos de una sala (las de verdad las hace captura_salas_montados.gd).
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(COPIA_M + "/juego"))
	for f in ["lf_secreto_sombras.jpg", "lf_secreto_sombras_cerca.jpg"]:
		DirAccess.copy_absolute(ProjectSettings.globalize_path(MONT + "/juego/" + f), ProjectSettings.globalize_path(COPIA_M + "/juego/" + f))
	var lab: Control = (load("res://laboratorios/LabRevisionConceptos.tscn") as PackedScene).instantiate()
	lab.set("carpeta", COPIA_M)
	lab.set("ruta_revisiones_juego", COPIA_M + "/revisiones_juego.jsonl")
	root.add_child(lab)
	for _i in range(4):
		await process_frame
	var ids: Array = lab.get("ids")
	_ok("montados: lee los puzles del catálogo con su id de plantilla", ids.size() > 100 and ids.has("lf_secreto_sombras"), str(ids.size()))
	_ok("montados: está enlazado con el juego", bool(lab.get("enlazar_juego")))
	var rev: Dictionary = lab.get("revision")
	_ok("montados: trae lo ya decidido en el catálogo", String((rev.get("lf_eje_resina", {}) as Dictionary).get("decision", "")) == "aceptado")
	_ok("montados: empieza en un pendiente", not rev.has(ids[int(lab.get("actual"))]))
	_ok("montados: la imagen (esquema) se carga", (lab.get("_imagen") as TextureRect).texture != null)
	var i: int = ids.find("lf_secreto_sombras")
	lab.call("mostrar", i)
	lab.call("elegir", "rechazado")
	(lab.get("_caja") as TextEdit).text = "prueba"
	var err: String = lab.call("guardar")
	var juego: String = FileAccess.get_file_as_string(COPIA_M + "/revisiones_juego.jsonl")
	var d: Variant = JSON.parse_string(juego.strip_edges().split("\n")[-1]) if juego != "" else null
	_ok("montados: la decisión va al registro del juego con nivel y sala", err == "" and d is Dictionary and String(d["puzle"]) == "lf_secreto_sombras"
		and String(d["decision"]) == "rechazado" and String(d["nivel"]).begins_with("Pt") and int(d["sala"]) > 0, err + " " + juego)
	# Nivel 2 · en el juego
	_ok("nivel 2: la tanda tiene capturas del juego", bool(lab.get("hay_juego")))
	lab.call("cambiar_nivel", 2)
	_ok("nivel 2: enseña la foto del juego", int(lab.get("nivel_revision")) == 2 and (lab.get("_imagen") as TextureRect).texture != null
		and (lab.get("_imagen") as TextureRect).texture.get_width() == 1600)
	_ok("nivel 2: empieza sin decidir aunque el nivel 1 esté decidido", String(lab.get("decision")) == "")
	_ok("nivel 2: recuerda lo decidido en el nivel 1", (lab.get("_analisis") as RichTextLabel).get_parsed_text().contains("Nivel 1 (concepto): Rechazado"))
	lab.call("_alternar_lamina")
	_ok("nivel 2: Z enseña la vista de cerca", (lab.get("_imagen") as TextureRect).texture != null)
	lab.call("_alternar_lamina")
	lab.call("elegir", "aceptado")
	(lab.get("_caja") as TextEdit).text = ""
	err = lab.call("guardar")
	var rev2: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(COPIA_M + "/revision.json"))
	_ok("nivel 2: se guarda aparte y no pisa el nivel 1", err == "" and String(rev2["puzles_juego"]["lf_secreto_sombras"]["decision"]) == "aceptado"
		and String(rev2["puzles"]["lf_secreto_sombras"]["decision"]) == "rechazado", err)
	juego = FileAccess.get_file_as_string(COPIA_M + "/revisiones_juego.jsonl")
	d = JSON.parse_string(juego.strip_edges().split("\n")[-1])
	_ok("nivel 2: va al registro del juego con su origen y la foto", String(d["origen"]) == "laboratorio_juego" and String(d["captura"]).ends_with("lf_secreto_sombras.jpg"))
	lab.call("cambiar_nivel", 1)
	_ok("nivel 2: al volver al nivel 1 sigue su decisión", String(lab.get("decision")) == "rechazado")
	lab.call("cambiar_nivel", 2)
	if DisplayServer.get_name() != "headless":
		for _i in range(6):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://output/lab_revision_montados.png"))
		print("captura: res://output/lab_revision_montados.png")
	lab.queue_free()


## 8/12 (Pablo: «revisa si hay más teclas que den error»): con la caja de comentario activa se escribe TODO (letras, la J que cambia de nivel, los números 1/2/3
## que eligen la decisión, la ñ, acentos y signos) y no cambia la decisión ni el nivel; borrar e Intro funcionan.
func _teclas() -> void:
	var lab: Control = (load("res://laboratorios/LabRevisionConceptos.tscn") as PackedScene).instantiate()
	lab.set("carpeta", COPIA)
	root.add_child(lab)
	for _i in range(4):
		await process_frame
	var caja: TextEdit = lab.get("_caja")
	var dec0: Variant = lab.get("_decision") if "_decision" in lab else null
	var nivel0: int = int(lab.get("nivel_revision"))
	caja.grab_focus()
	caja.text = ""
	await process_frame
	var muestra: String = "abcdefghijklmnopqrstuvwxyz ñ áéíóú ü 0123456789 ABCDEFGHIJKLMNOPQRSTUVWXYZ Ñ .,;:¿?¡!()-_'\"/+*=<>@#%&"
	for c in muestra:
		var tecla: Key = KEY_SPACE if c == " " else OS.find_keycode_from_string(c.to_upper())
		if tecla == KEY_NONE:
			tecla = c.to_upper().unicode_at(0) as Key
		_pulsa(tecla, c.unicode_at(0), c != c.to_lower())
	_pulsa(KEY_BACKSPACE, 0)
	_pulsa(KEY_ENTER, 0)
	await process_frame
	var esperado: String = muestra.left(-1) + "\n"
	var faltan: String = ""
	for ch in muestra:
		if not caja.text.contains(ch) and not faltan.contains(ch):
			faltan += ch
	_ok("teclas: en la caja del lab se escribe todo (y borrar e Intro funcionan)", caja.text == esperado, "faltan «%s» · «%s»" % [faltan, caja.text.replace("\n", "⏎")])
	_ok("teclas: escribir no cambia el nivel (J) ni la decisión (1/2/3)", int(lab.get("nivel_revision")) == nivel0 and (dec0 == null or lab.get("_decision") == dec0),
		"nivel %d → %d" % [nivel0, int(lab.get("nivel_revision"))])
	lab.queue_free()
	await process_frame


func _pulsa(tecla: Key, uni: int, mayus: bool = false) -> void:
	for p in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = tecla
		ev.physical_keycode = tecla
		ev.unicode = uni if p else 0
		ev.shift_pressed = mayus
		ev.pressed = p
		Input.parse_input_event(ev)
		Input.flush_buffered_events()


func _correr() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(COPIA))
	for f in DirAccess.get_files_at(TANDA):
		if f.begins_with("revision"):
			continue
		DirAccess.copy_absolute(ProjectSettings.globalize_path(TANDA + "/" + f), ProjectSettings.globalize_path(COPIA + "/" + f))
	for f in ["revision.json", "revision_historial.jsonl"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(COPIA + "/" + f))
	root.get_window().size = Vector2i(1600, 900)
	var lab: Control = (load("res://laboratorios/LabRevisionConceptos.tscn") as PackedScene).instantiate()
	lab.set("carpeta", COPIA)
	root.add_child(lab)
	for _i in range(4):
		await process_frame
	var ids: Array = lab.get("ids")
	_ok("lee los 21 conceptos (22-42)", ids.size() == 21 and ids[0] == "22" and ids[20] == "42", str(ids.size()))
	var an: Dictionary = lab.get("analisis")
	var faltan: Array = ids.filter(func(i: String) -> bool: return not an.has(i))
	_ok("cada concepto tiene análisis", faltan.is_empty(), str(faltan))
	var sin_img: Array = ids.filter(func(i: String) -> bool: return not FileAccess.file_exists(COPIA + "/%s.jpg" % i))
	_ok("cada concepto tiene su fila de lámina", sin_img.is_empty(), str(sin_img))
	_ok("empieza en el primer pendiente (22)", int(lab.get("actual")) == 0)
	_ok("la imagen se carga", (lab.get("_imagen") as TextureRect).texture != null)
	lab.call("elegir", "cambiar")
	var err: String = lab.call("guardar")
	_ok("«A cambiar» sin comentario no se guarda", err != "", err)
	(lab.get("_caja") as TextEdit).text = "prueba: más pequeño"
	lab.call("_guardar_y_seguir")
	var rev: Variant = JSON.parse_string(FileAccess.get_file_as_string(COPIA + "/revision.json"))
	var p: Dictionary = (rev as Dictionary).get("puzles", {}) if rev is Dictionary else {}
	_ok("guarda la decisión y el comentario en revision.json", p.has("22") and String(p["22"]["decision"]) == "cambiar" and String(p["22"]["comentario"]) == "prueba: más pequeño", str(p))
	_ok("pasa al siguiente pendiente (23)", int(lab.get("actual")) == 1)
	_ok("deja historial", FileAccess.get_file_as_string(COPIA + "/revision_historial.jsonl").contains("\"22\""))
	lab.call("elegir", "aceptado")
	lab.call("_guardar_y_seguir")
	lab.call("mostrar", 0)
	_ok("al volver al 22 recupera su decisión y comentario", String(lab.get("decision")) == "cambiar" and (lab.get("_caja") as TextEdit).text == "prueba: más pequeño")
	lab.call("_alternar_lamina")
	var con_lamina: bool = (lab.get("_imagen") as TextureRect).texture != null
	lab.call("_alternar_lamina")
	_ok("Z enseña la lámina entera", con_lamina)
	if DisplayServer.get_name() != "headless":
		lab.call("mostrar", 3)
		for _i in range(6):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://output/lab_revision_conceptos.png"))
		print("captura: res://output/lab_revision_conceptos.png")
	lab.queue_free()
	await _montados()
	await _teclas()
	print("FALLOS: ", _fallos)
	quit(0 if _fallos == 0 else 1)
