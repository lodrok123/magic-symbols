extends Node3D
## Laboratorio aislado: usa los modelos y clips cargados por el juego.
const MEDIDAS = "res://docs/revision_animaciones_2026-12-06/medidas.json"
const ARCHIVO = "user://revision_animaciones.json"
const CORRECCIONES = preload("res://jugador/correcciones_revision_jugadora.gd")
const GOBLIN = preload("res://jugador/correcciones_revision_goblin.gd")
const ARQUERO = preload("res://jugador/correcciones_revision_arquero.gd")     ## 6/12, noche: los cinco «Necesita cambios» del arquero
## 7/12: pasada de asesino, chamán, elemental y el disparo nuevo del arquero. "id/clip" -> qué se ha cambiado (sale en el reloj). Los que Pablo dejó en
## «Necesita cambios» vuelven a Pendiente con su respuesta en el historial (revision_correccion = PASADA_7_12_VERSION).
const PASADA_7_12_VERSION: int = 1
## Clips con más de una vuelta en esta pasada: "id/clip" -> versión (los demás, PASADA_7_12_VERSION).
const PASADA_7_12_VUELTAS: Dictionary = {"goblin_chaman/clavar": 2}
const PASADA_7_12: Dictionary = {
	"goblin_archer_chibi/TensarSostenido": "disparo nuevo: TensarArco hasta 0,91 s, sostiene apuntando 0,5 s y suelta",
	# Propuestas para «faltaría una animación de quemándose» (ManoQuemada descartada). Solo existen en el lab (ARQUERO.propuestas); el juego sigue con
	# ManoQuemada hasta que ARQUERO.QUEMANDOSE_CLIP diga cuál.
	"goblin_archer_chibi/QuemandoseSacudida": "PROPUESTA A de quemándose: ElectrocutionReaction 2,0–3,5 s, tirones al 55 %, manotazos de la mano derecha al pecho",
	"goblin_archer_chibi/QuemandoseFuego": "PROPUESTA B de quemándose: hit_fire del elemental 2,0–3,5 s pasado al arquero",
	"goblin_asesino/PunaladaDoble": "la carga (0,213–0,367 s) va el doble de lenta",
	"goblin_asesino/walk": "piernas abiertas 9°: los pies ya no se cruzan",
	"goblin_asesino/drowning": "sin dagas al ahogarse (en el juego; aquí no se ven las piezas)",
	"goblin_chaman/clavar": "2.ª vuelta: clavículas alzadas 40° y codos a los lados (hombros separados del cuerpo)",
	"goblin_chaman/lanzar": "rehecho: anticipación, empuje del tronco, bastón al lado de la cara",
	"goblin_chaman/death": "brazo derecho abierto 22°; el bastón desaparece al morir (en el juego)",
	"goblin_chaman/Mixamo_Rezar": "brazos abiertos 18°: fuera del cuerpo",
	"goblin_chaman/Empujado": "el bastón desaparece al ser empujado (en el juego)",
	"goblin_chaman/drowning": "el bastón desaparece al ahogarse (en el juego)",
	"elemental_bosque/Mixamo_ElemErguirse": "brazos alineados con Mixamo: ya no se cruzan",
	"elemental_bosque/Mixamo_ElemSentado": "brazos alineados con Mixamo: ya no se cruzan",
	"elemental_bosque/Mixamo_ElemSentado2": "brazos alineados con Mixamo: ya no se cruzan",
	"elemental_bosque/Mixamo_ElemIncorpora": "brazos alineados con Mixamo: ya no se cruzan",
	"elemental_bosque/Mixamo_ElemIncorpora2": "brazos alineados con Mixamo: ya no van al revés",
}
## 6/12: revisión a ojo de las tiras (herramientas/revision_animaciones/montar_catalogo.py). Con «Solo revisadas a ojo» la lista enseña solo estas,
## las «mal» primero, y el panel dice qué se ve mal y cómo arreglarlo. Lo que Pablo ya validó o descartó no entra en el catálogo.
const CATALOGO_OJO = "res://docs/revision_animaciones_2026-12-06/catalogo.json"
var revision_ojo: Dictionary = {}       ## "id/clip" -> {veredicto, instante, problema, arreglo, ...}
var usar_catalogo: bool = true
var texto_revision: Label
var catalogo: Array = []
var datos: Array = []
var medidas_disponibles: bool = false
var revisiones: Dictionary = {}
var pj: Pj3D
var camara: Camera3D
var personajes: OptionButton
var clips: OptionButton
var avisos: ItemList
var estado: OptionButton
var comentario: TextEdit
var cambio: TextEdit
var ver_libro: CheckBox
var tiempo: HSlider
var reloj: Label
var mensaje: Label
var ficha: Dictionary = {}
var indice_p: int = 0
var reproduciendo: bool = true
var velocidad: float = 1.0
var giro: float = 0.0
var inclinacion: float = 60.0
var interno: bool = false
var girando_camara: bool = false
var inicio_raton: Vector2
var modo_raton_anterior: Input.MouseMode = Input.MOUSE_MODE_VISIBLE

func _ready() -> void:
	Pj3D.validar_al_cargar = false
	ARQUERO.propuestas = true      # 7/12: las dos propuestas de «quemándose» del arquero (QuemandoseSacudida y QuemandoseFuego) solo se construyen aquí
	if FileAccess.file_exists(MEDIDAS):
		var fuente = JSON.parse_string(FileAccess.get_file_as_string(MEDIDAS))
		if fuente is Dictionary:
			medidas_disponibles = true
			catalogo = fuente.get("personajes", [])
	if FileAccess.file_exists(ARCHIVO):
		var guardado = JSON.parse_string(FileAccess.get_file_as_string(ARCHIVO))
		if guardado is Dictionary:
			revisiones = guardado
	_preparar_pasada("jugadora_intermedia", CORRECCIONES)
	_preparar_pasada("goblin_warrior_chibi", GOBLIN)
	_preparar_pasada("goblin_archer_chibi", ARQUERO)
	_preparar_pasada_7_12()
	if FileAccess.file_exists(CATALOGO_OJO):
		var ojo = JSON.parse_string(FileAccess.get_file_as_string(CATALOGO_OJO))
		if ojo is Dictionary:
			for e in ojo.get("clips", []):
				revision_ojo[str(e.id) + "/" + str(e.clip)] = e
	datos = _lista()
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-50, -30, 0)
	luz.shadow_enabled = true
	add_child(luz)
	var ambiente := WorldEnvironment.new()
	ambiente.environment = Environment.new()
	ambiente.environment.background_mode = Environment.BG_COLOR
	ambiente.environment.background_color = Color("18232e")
	ambiente.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.environment.ambient_light_color = Color.WHITE
	ambiente.environment.ambient_light_energy = 0.65
	add_child(ambiente)
	var suelo := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(8, 8)
	suelo.mesh = plano
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("46555e")
	suelo.material_override = material
	add_child(suelo)
	camara = Camera3D.new()
	camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	camara.size = 4.5
	add_child(camara)
	_vista()
	_interfaz()
	if datos.is_empty():
		mensaje.text = "No hay animaciones con avisos para revisar." if medidas_disponibles else "Faltan medidas. Ejecuta herramientas/revision_animaciones_medir.gd."
		personajes.disabled = true
		clips.disabled = true
	else:
		for p in datos:
			personajes.add_item(p.id)
		_personaje(0)

## La lista que se ve: o los clips del catálogo revisado a ojo (sin los que Pablo validó), las «mal» primero, o todos los que tienen avisos.
func _lista() -> Array:
	if not usar_catalogo or revision_ojo.is_empty():
		return _solo_con_avisos(catalogo, revisiones)
	var resultado: Array = []
	for personaje in catalogo:
		var elegidos: Array = []
		for clip in personaje.get("clips", []):
			var clave: String = str(personaje.id) + "/" + str(clip.clip)
			var respuesta: Dictionary = revisiones.get(clave, {})
			var reevaluar: bool = int(respuesta.get("revision_correccion", 0)) > 0 or int(respuesta.get("estado", 0)) == 2
			if (revision_ojo.has(clave) or reevaluar) and int(respuesta.get("estado", 0)) not in [1, 3]:
				elegidos.append(clip)
		elegidos.sort_custom(func(a, b): return _gravedad(str(personaje.id), a) < _gravedad(str(personaje.id), b))
		if not elegidos.is_empty():
			var entrada: Dictionary = personaje.duplicate()
			entrada["clips"] = elegidos
			resultado.append(entrada)
	resultado.sort_custom(func(a, b): return _gravedad(str(a.id), a.clips[0]) < _gravedad(str(b.id), b.clips[0]))
	return resultado

func _gravedad(id: String, clip: Dictionary) -> int:
	# Primero las arregladas (falta comprobarlas), luego las que están mal y al final las mejorables.
	return {"arreglada": 0, "mal": 1}.get(str(revision_ojo.get(id + "/" + str(clip.clip), {}).get("veredicto", "")), 2)

func _preparar_pasada(id: String, correcciones: Script) -> void:
	for nombre in correcciones.CLIPS:
		var clave := id + "/" + str(nombre)
		if not revisiones.has(clave):
			continue
		var anterior: Dictionary = revisiones[clave]
		if int(anterior.get("revision_correccion", 0)) < correcciones.version_de(str(nombre)) and int(anterior.get("estado", 0)) == 2:
			var historial: Array = anterior.get("historial", [])
			var decision_anterior: Dictionary = anterior.duplicate(true)
			decision_anterior.erase("historial")
			historial.append(decision_anterior)
			anterior["historial"] = historial
			anterior["estado"] = 0
			anterior["revision_correccion"] = correcciones.version_de(str(nombre))

## Como `_preparar_pasada`, para los clips de PASADA_7_12.
func _preparar_pasada_7_12() -> void:
	for clave in PASADA_7_12:
		if not revisiones.has(clave):
			continue
		var anterior: Dictionary = revisiones[clave]
		var version: int = int(PASADA_7_12_VUELTAS.get(clave, PASADA_7_12_VERSION))
		if int(anterior.get("revision_correccion", 0)) < version and int(anterior.get("estado", 0)) == 2:
			var historial: Array = anterior.get("historial", [])
			var decision_anterior: Dictionary = anterior.duplicate(true)
			decision_anterior.erase("historial")
			historial.append(decision_anterior)
			anterior["historial"] = historial
			anterior["estado"] = 0
			anterior["revision_correccion"] = version

static func _solo_con_avisos(fuente: Array, respuestas: Dictionary = {}) -> Array:
	var resultado: Array = []
	for personaje in fuente:
		var pendientes: Array = []
		for clip in personaje.get("clips", []):
			var clave: String = str(personaje.id) + "/" + str(clip.clip)
			if not clip.get("avisos", []).is_empty() and int(respuestas.get(clave, {}).get("estado", 0)) not in [1, 3]:
				pendientes.append(clip)
		if not pendientes.is_empty():
			var entrada: Dictionary = personaje.duplicate()
			entrada["clips"] = pendientes
			resultado.append(entrada)
	return resultado

func _texto(caja: Container, texto: String) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.custom_minimum_size.x = 380
	caja.add_child(etiqueta)
	return etiqueta

func _boton(caja: Container, texto: String, accion: Callable) -> void:
	var b := Button.new()
	b.text = texto
	b.pressed.connect(accion)
	caja.add_child(b)

func _interfaz() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 16)
	panel.custom_minimum_size = Vector2(380, 0)
	capa.add_child(panel)
	var caja := VBoxContainer.new()
	panel.add_child(caja)
	_texto(caja, "LABORATORIO · ANIMACIONES")
	_texto(caja, "Solo avisos pendientes · aceptadas y descartadas ocultas")
	_texto(caja, "Avisos automáticos: pendientes de confirmar mirando")
	var solo_ojo := CheckBox.new()
	solo_ojo.text = "Solo revisadas a ojo (%d: verde = arreglada, rojo = mal, ámbar = mejorable)" % revision_ojo.size()
	solo_ojo.button_pressed = usar_catalogo
	solo_ojo.disabled = revision_ojo.is_empty()
	solo_ojo.toggled.connect(func(v):
		usar_catalogo = v
		_guardar_y_actualizar())
	caja.add_child(solo_ojo)
	personajes = OptionButton.new()
	caja.add_child(personajes)
	personajes.item_selected.connect(_personaje)
	clips = OptionButton.new()
	caja.add_child(clips)
	clips.item_selected.connect(_clip)
	var fila := HBoxContainer.new()
	caja.add_child(fila)
	_boton(fila, "▶ / Pausa", func(): reproduciendo = not reproduciendo)
	_boton(fila, "−1 fot.", func(): _paso(-1.0 / 30.0))
	_boton(fila, "+1 fot.", func(): _paso(1.0 / 30.0))
	var ritmo := OptionButton.new()
	for v in ["0.25×", "0.5×", "1×", "1.5×"]:
		ritmo.add_item(v)
	ritmo.select(2)
	ritmo.item_selected.connect(func(i): velocidad = [0.25, 0.5, 1.0, 1.5][i])
	fila.add_child(ritmo)
	tiempo = HSlider.new()
	tiempo.step = 0.001
	caja.add_child(tiempo)
	tiempo.value_changed.connect(func(_v):
		if not interno:
			reproduciendo = false
			_pose())
	reloj = _texto(caja, "")
	texto_revision = _texto(caja, "")
	var vistas := HBoxContainer.new()
	caja.add_child(vistas)
	_boton(vistas, "Girar −45°", func(): giro -= 45; _vista())
	_boton(vistas, "Girar +45°", func(): giro += 45; _vista())
	_boton(vistas, "Juego / lateral", func(): inclinacion = 10 if inclinacion == 60 else 60; _vista())
	var zoom := HBoxContainer.new()
	caja.add_child(zoom)
	_boton(zoom, "Acercar", func(): camara.size = maxf(2.4, camara.size - 0.4))
	_boton(zoom, "Alejar", func(): camara.size = minf(8.0, camara.size + 0.4))
	_texto(caja, "Botón derecho + arrastrar sobre la escena: giro libre")
	ver_libro = CheckBox.new()
	ver_libro.text = "Mostrar libro en conjuros a una mano"
	ver_libro.button_pressed = true
	ver_libro.toggled.connect(func(_v): _actualizar_libro())
	caja.add_child(ver_libro)
	_texto(caja, "Avisos de la medición inicial · pulsa para ir al instante")
	avisos = ItemList.new()
	avisos.custom_minimum_size = Vector2(380, 120)
	caja.add_child(avisos)
	avisos.item_selected.connect(func(i):
		reproduciendo = false
		tiempo.value = float(ficha.avisos[i].t)
		_pose())
	estado = OptionButton.new()
	for s in ["Pendiente", "Validada", "Necesita cambios", "Descartada"]:
		estado.add_item(s)
	caja.add_child(estado)
	_texto(caja, "Observación (postura, peso, apoyos, continuidad)")
	comentario = TextEdit.new()
	comentario.custom_minimum_size.y = 58
	caja.add_child(comentario)
	_texto(caja, "Qué cambiaría")
	cambio = TextEdit.new()
	cambio.custom_minimum_size.y = 58
	caja.add_child(cambio)
	_boton(caja, "Guardar valoración y actualizar lista", _guardar_y_actualizar)
	mensaje = _texto(caja, "Las valoraciones se conservan al cambiar de clip.")
	# Panel adaptable a ventanas pequeñas sin esconder los campos de revisión.
	var scroll := ScrollContainer.new()
	scroll.position = panel.position
	scroll.size = Vector2(410, get_viewport().get_visible_rect().size.y - 32)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.position = Vector2.ZERO
	capa.remove_child(panel)
	capa.add_child(scroll)
	scroll.add_child(panel)
	get_viewport().size_changed.connect(func(): scroll.size.y = get_viewport().get_visible_rect().size.y - 32)

func _unhandled_input(evento: InputEvent) -> void:
	# Los controles del panel consumen primero el clic: escribir comentarios
	# y abrir sus menús no debe iniciar una órbita.
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_RIGHT and evento.pressed:
		inicio_raton = evento.position
		modo_raton_anterior = Input.mouse_mode
		girando_camara = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()

func _input(evento: InputEvent) -> void:
	if not girando_camara:
		return
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_RIGHT and not evento.pressed:
		_terminar_giro()
		get_viewport().set_input_as_handled()
	elif evento is InputEventMouseMotion:
		giro = wrapf(giro - evento.relative.x * 0.3, -180.0, 180.0)
		# Evita los polos, donde la dirección de la cámara no define su vertical.
		inclinacion = clampf(inclinacion + evento.relative.y * 0.3, -85.0, 85.0)
		_vista()
		get_viewport().set_input_as_handled()

func _terminar_giro() -> void:
	if not girando_camara:
		return
	girando_camara = false
	Input.mouse_mode = modo_raton_anterior
	if modo_raton_anterior == Input.MOUSE_MODE_VISIBLE:
		get_viewport().warp_mouse(inicio_raton)

func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_terminar_giro()

func _vista() -> void:
	var centro := Vector3(0, 0.9, 0)
	var a := deg_to_rad(giro)
	var b := deg_to_rad(inclinacion)
	camara.position = centro + Vector3(sin(a) * cos(b), sin(b), cos(a) * cos(b)) * 8
	camara.look_at(centro)
	# Desplaza el modelo al espacio libre a la derecha del panel.
	camara.h_offset = -0.85

func _clave() -> String:
	return str(datos[indice_p].id) + "/" + str(ficha.get("clip", ""))

func _guardar() -> void:
	if ficha.is_empty():
		return
	var registro: Dictionary = revisiones.get(_clave(), {}).duplicate(true)
	registro.merge({"estado": estado.selected, "comentario": comentario.text, "cambio": cambio.text, "instante": tiempo.value, "giro": giro, "inclinacion": inclinacion}, true)
	revisiones[_clave()] = registro
	var archivo := FileAccess.open(ARCHIVO, FileAccess.WRITE)
	if archivo == null:
		mensaje.text = "No se pudo guardar: " + error_string(FileAccess.get_open_error())
		return
	archivo.store_string(JSON.stringify(revisiones, "\t"))
	mensaje.text = "Guardado · " + ProjectSettings.globalize_path(ARCHIVO)

func _guardar_y_actualizar() -> void:
	_guardar()
	var id_anterior: String = str(datos[indice_p].id) if not datos.is_empty() else ""
	var clip_anterior: String = str(ficha.get("clip", ""))
	ficha = {}
	datos = _lista()
	personajes.clear()
	clips.clear()
	if datos.is_empty():
		if is_instance_valid(pj):
			remove_child(pj)
			pj.queue_free()
		avisos.clear()
		mensaje.text = "Revisión terminada: no quedan animaciones con avisos sin aceptar."
		return
	var elegido := 0
	for i in datos.size():
		personajes.add_item(datos[i].id)
		if str(datos[i].id) == id_anterior:
			elegido = i
	personajes.select(elegido)
	_personaje(elegido)
	for i in datos[elegido].clips.size():
		if str(datos[elegido].clips[i].clip) == clip_anterior:
			clips.select(i)
			_clip(i)
			break

func _personaje(i: int) -> void:
	_guardar()
	ficha = {}
	indice_p = i
	if is_instance_valid(pj):
		remove_child(pj)
		pj.queue_free()
	pj = Pj3D.new()
	add_child(pj)
	clips.clear()
	if not pj.cargar(str(datos[i].id)):
		mensaje.text = "No se pudo cargar el personaje"
		return
	pj.set_process(false)
	if pj.arbol() != null:
		pj.arbol().active = false
		pj.arbol().set_process(false)
	# El juego desactiva este mezclador al montar su AnimationTree. Aquí el
	# laboratorio toma el control y evalúa cada pose sin avance automático.
	pj._ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	pj._ap.active = true
	for c in datos[i].clips:
		var ojo: Dictionary = revision_ojo.get(str(datos[i].id) + "/" + str(c.clip), {})
		clips.add_item(("%s · " % str(ojo.veredicto).to_upper() if not ojo.is_empty() else "") + str(c.clip) + " · " + str(c.avisos.size()) + " avisos")
	_clip(0)

func _clip(i: int) -> void:
	_guardar()
	ficha = datos[indice_p].clips[i]
	avisos.clear()
	for aviso in ficha.avisos:
		avisos.add_item("%.2fs · %s · %s%s" % [aviso.t, aviso.aviso, aviso.valor, aviso.unidad])
	var anterior: Dictionary = revisiones.get(_clave(), {})
	estado.select(int(anterior.get("estado", 0)))
	comentario.text = anterior.get("comentario", "")
	cambio.text = anterior.get("cambio", "")
	interno = true
	tiempo.max_value = ficha.dur
	var ojo: Dictionary = revision_ojo.get(_clave(), {})
	tiempo.value = anterior.get("instante", float(ojo.get("instante", 0.0)))
	texto_revision.visible = not ojo.is_empty()
	if not ojo.is_empty() and str(ojo.veredicto) == "arreglada":
		texto_revision.text = "ARREGLADA · compruébala (antes mal, peor instante %.2f s)\nQué pasaba: %s\nQué se ha hecho: %s" % [float(ojo.instante), ojo.problema, ojo.get("hecho", "")]
		texto_revision.add_theme_color_override("font_color", Color(0.55, 0.95, 0.6))
	elif not ojo.is_empty():
		texto_revision.text = "REVISIÓN A OJO · %s · peor instante %.2f s\nQué pasa: %s\nArreglo: %s" % [str(ojo.veredicto).to_upper(), float(ojo.instante), ojo.problema, ojo.arreglo]
		texto_revision.add_theme_color_override("font_color", Color(1.0, 0.5, 0.45) if ojo.veredicto == "mal" else Color(1.0, 0.8, 0.4))
	interno = false
	giro = float(anterior.get("giro", giro))
	inclinacion = float(anterior.get("inclinacion", inclinacion))
	_vista()
	_actualizar_libro()
	reproduciendo = true
	_pose()

func _actualizar_libro() -> void:
	if not is_instance_valid(pj) or ficha.is_empty():
		return
	var mostrar: bool = ver_libro.button_pressed and str(ficha.clip).begins_with("CastOneHand")
	pj.libro_en_manos(mostrar, 0.0, "izquierda", true)
	pj.libro_asentar()
	# La aparición del libro en juego incluye partículas; aquí interesa ver dedos
	# y contacto con el objeto sin que las motas oculten la postura.
	for particulas in pj.find_children("*", "GPUParticles3D", true, false):
		particulas.visible = false

func _paso(delta: float) -> void:
	reproduciendo = false
	tiempo.value = clampf(tiempo.value + delta, 0, tiempo.max_value)
	_pose()

func _pose() -> void:
	if ficha.is_empty() or pj._ap == null:
		return
	pj._ap.play(str(ficha.clip))
	pj._ap.seek(tiempo.value, true)
	pj._ap.pause()
	reloj.text = "%.3f / %.3f s · roles: %s" % [tiempo.value, tiempo.max_value, ", ".join(ficha.roles)]
	if str(datos[indice_p].id) == "jugadora_intermedia" and CORRECCIONES.CLIPS.has(str(ficha.clip)):
		var pasada := "tercera" if CORRECCIONES.version_de(str(ficha.clip)) == 2 else "segunda"
		reloj.text += "\nCORREGIDA · " + pasada + " pasada pendiente de tu validación"
	elif str(datos[indice_p].id) == "goblin_warrior_chibi" and GOBLIN.CLIPS.has(str(ficha.clip)):
		reloj.text += "\nCORREGIDA · segunda pasada del goblin"
	elif str(datos[indice_p].id) == "goblin_archer_chibi" and ARQUERO.CLIPS.has(str(ficha.clip)):
		reloj.text += "\nCORREGIDA · pasada del arquero: " + {"ArcheryShot": "arco al centro del puño", "Mixamo_TensarArco": "arco en el puño y muñeca suavizada",
			"Mixamo_Disparar": "muñeca del arco suavizada", "Levantarse": "×1,5 más lenta", "ManoQuemada": "desde Idle002, mano derecha, sin temblor"}.get(str(ficha.clip), "")
	var clave_7_12: String = str(datos[indice_p].id) + "/" + str(ficha.clip)
	if PASADA_7_12.has(clave_7_12):
		reloj.text += "\nCORREGIDA · 7/12: " + str(PASADA_7_12[clave_7_12])

func _process(delta: float) -> void:
	if reproduciendo and not ficha.is_empty():
		interno = true
		tiempo.value = fmod(tiempo.value + delta * velocidad, maxf(tiempo.max_value, 0.001))
		interno = false
		_pose()

func _exit_tree() -> void:
	_terminar_giro()
	if is_instance_valid(estado):
		_guardar()
