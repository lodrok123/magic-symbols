class_name RevisionPuzles
extends Node

## REVISIÓN DE PUZLES EN EL JUEGO (8/12/2026, petición de Pablo: «dándole a intro pueda poner en un panel aceptado, rechazado o a cambiar + una caja de comentarios»).
## Lo crea `AtajosPlaytest` (que ya sabe qué salas tiene el nivel de playtest y dónde está la jugadora). Con Intro, si ningún otro menú tiene el juego
## pausado, hace una captura de la pantalla, pausa el árbol y enseña un panel sobre la sala donde está la jugadora (o la última en la que estuvo):
##   · 1 / 2 / 3 (con la caja de comentario sin foco) o los botones eligen Aceptado / A cambiar / Rechazado;
##   · la caja de comentario es de varias líneas (Intro = salto de línea); «A cambiar» exige comentario;
##   · Ctrl+Intro guarda, Esc cancela, Tab entra y sale de la caja.
## Guardar añade una línea a `user://playtest_logs/revisiones.jsonl` (y la captura a `user://playtest_logs/revisiones/`). De ahí la pasa a la hoja maestra
## `python tools/validacion_puzles.py importar` (tools\importar_revisiones.cmd), que marca lo importado en `revisiones_importadas.txt` junto al jsonl.

const CATALOGO: String = "res://herramientas/generador_mapas/catalogo/%s.txt"
const DECISIONES: Dictionary = {"aceptado": "Aceptado", "cambiar": "A cambiar", "rechazado": "Rechazado"}
const CREMA := Color(1.0, 0.93, 0.72)

## Redirigibles (la prueba headless los apunta a user://prueba_*).
var ruta_revisiones: String = "user://playtest_logs/revisiones.jsonl"
var carpeta_capturas: String = "user://playtest_logs/revisiones"

var atajos: Node = null            ## el AtajosPlaytest: `salas`, `nivel`, `sala_actual()`, `_jugador()`, `refrescar_estados()`

var _abierto: bool = false
var _abriendo: bool = false
var _sala: Dictionary = {}
var _decision: String = ""
var _captura: Image = null
var _capa: CanvasLayer = null
var _raiz: Control = null
var _cab: Label = null
var _estado: Label = null
var _botones: Dictionary = {}      ## decision -> Button
var _caja: TextEdit = null
var _mensaje: Label = null
var _capa_aviso: CanvasLayer = null
var _aviso_lbl: Label = null
var _aviso_n: int = 0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


# ---------------------------------------------------------------------------------------------------------------------
#  Lectura de plantillas y revisiones (las usa también la lista de salas)
# ---------------------------------------------------------------------------------------------------------------------

## {titulo, estado (pendiente|ajustes|aceptado|rechazado), notas: [String]} de la plantilla `id` del catálogo.
static func leer_plantilla(id: String) -> Dictionary:
	var res: Dictionary = {"titulo": id, "estado": "pendiente", "notas": []}
	var ruta: String = CATALOGO % id
	if not FileAccess.file_exists(ruta):
		return res
	for l in FileAccess.get_file_as_string(ruta).split("\n"):
		var t: String = String(l).strip_edges()
		if t.begins_with("; titulo "):
			res["titulo"] = t.substr(9).strip_edges()
		elif t.begins_with("; validacion "):
			res["estado"] = t.substr(13).strip_edges()
		elif t.begins_with("; nota_playtest "):
			(res["notas"] as Array).append(t.substr(16).strip_edges())
	return res


func revisiones() -> Array:
	var res: Array = []
	if not FileAccess.file_exists(ruta_revisiones):
		return res
	for l in FileAccess.get_file_as_string(ruta_revisiones).split("\n"):
		var t: String = String(l).strip_edges()
		if t == "":
			continue
		var j: Variant = JSON.parse_string(t)
		if j is Dictionary:
			res.append(j)
	return res


func _importadas() -> Dictionary:
	var res: Dictionary = {}
	var ruta: String = ruta_revisiones.get_base_dir().path_join("revisiones_importadas.txt")
	if FileAccess.file_exists(ruta):
		for l in FileAccess.get_file_as_string(ruta).split("\n"):
			var t: String = String(l).strip_edges()
			if t != "":
				res[t] = true
	return res


## puzle -> su última revisión que aún no se ha pasado a la hoja (las ya importadas están en el .txt de la plantilla).
func sin_importar() -> Dictionary:
	var imp: Dictionary = _importadas()
	var res: Dictionary = {}
	for r in revisiones():
		var d: Dictionary = r
		if imp.has("%s|%s" % [d.get("fecha", ""), d.get("puzle", "")]):
			continue
		res[String(d.get("puzle", ""))] = d
	return res


## puzle -> estado (pendiente|ajustes|aceptado|rechazado) de las revisiones sin importar.
func estados_sin_importar() -> Dictionary:
	var res: Dictionary = {}
	var sin: Dictionary = sin_importar()
	for id in sin:
		var dec: String = String((sin[id] as Dictionary).get("decision", ""))
		res[id] = "ajustes" if dec == "cambiar" else dec
	return res


# ---------------------------------------------------------------------------------------------------------------------
#  Abrir, elegir, guardar, cancelar
# ---------------------------------------------------------------------------------------------------------------------

func esta_abierto() -> bool:
	return _abierto


## Abre el panel sobre la sala actual. false si no se abre (ya abierto, otro menú pausando, o ninguna sala visitada).
func abrir() -> bool:
	if _abierto or _abriendo or atajos == null or get_tree().paused:
		return false
	var s: Dictionary = atajos.call("sala_actual")
	if s.is_empty():
		aviso("Entra en una sala de puzle para revisarla")
		return false
	_abriendo = true
	_sala = s
	_captura = null
	# La captura se hace ANTES de pausar y de enseñar el panel, para que salga el juego y no la ventana de revisión. En headless no hay imagen.
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var tex: ViewportTexture = get_viewport().get_texture()
		var img: Image = tex.get_image() if tex != null else null
		if img != null and not img.is_empty():
			_captura = img
	if _raiz == null:
		_construir()
	_rellenar()
	if _captador != null and _captador.is_inside_tree():
		get_tree().root.move_child(_captador, get_tree().root.get_child_count() - 1)     # el primero en recibir las teclas
	get_tree().paused = true
	_raiz.visible = true
	_abierto = true
	_abriendo = false
	return true


func elegir(decision: String) -> void:
	if not DECISIONES.has(decision):
		return
	_decision = decision
	if _botones.has(decision):
		(_botones[decision] as Button).button_pressed = true
	_mensaje.text = ""


func poner_comentario(t: String) -> void:
	if _caja != null:
		_caja.text = t


func cancelar() -> void:
	if _abierto:
		_cerrar()


func guardar() -> bool:
	if not _abierto:
		return false
	if _decision == "":
		_error("Elige Aceptado, A cambiar o Rechazado.")
		return false
	var comentario: String = _caja.text.strip_edges()
	if _decision == "cambiar" and comentario == "":
		_error("«A cambiar» necesita un comentario: qué hay que cambiar.")
		return false
	var id: String = String(_sala["nombre"]).trim_prefix("pt_")
	var ahora: Dictionary = Time.get_datetime_dict_from_system()
	var fecha: String = "%04d-%02d-%02d %02d:%02d:%02d" % [ahora["year"], ahora["month"], ahora["day"], ahora["hour"], ahora["minute"], ahora["second"]]
	var sello: String = "%04d%02d%02d_%02d%02d%02d" % [ahora["year"], ahora["month"], ahora["day"], ahora["hour"], ahora["minute"], ahora["second"]]
	var ruta_png: String = ""
	if _captura != null:
		DirAccess.make_dir_recursive_absolute(carpeta_capturas)
		var destino: String = "%s/%s_%s.png" % [carpeta_capturas, sello, id]
		if _captura.save_png(destino) == OK:
			ruta_png = ProjectSettings.globalize_path(destino)
	var j: Node3D = atajos.call("_jugador") as Node3D
	var celda: Vector2i = Terreno3D.celda_de(j.global_position) if j != null else Vector2i(-1, -1)
	var linea: Dictionary = {"fecha": fecha, "nivel": String(atajos.get("nivel")), "sala": int(_sala["n"]), "puzle": id, "titulo": String(_sala["titulo"]),
		"decision": _decision, "comentario": comentario, "celda": [celda.x, celda.y], "captura": ruta_png}
	DirAccess.make_dir_recursive_absolute(ruta_revisiones.get_base_dir())
	var fa: FileAccess = FileAccess.open(ruta_revisiones, FileAccess.READ_WRITE if FileAccess.file_exists(ruta_revisiones) else FileAccess.WRITE)
	if fa == null:
		_error("No se pudo escribir %s" % ruta_revisiones)
		return false
	fa.seek_end()
	fa.store_line(JSON.stringify(linea))
	fa.close()
	PlayLog.event("revision_puzle", {"puzle": id, "decision": _decision, "comentario": comentario})
	var dec: String = _decision
	_cerrar()
	atajos.call("refrescar_estados")
	aviso("Guardado: %s → %s" % [id, DECISIONES[dec]])
	return true


func _cerrar() -> void:
	_abierto = false
	_abriendo = false
	_captura = null
	if _raiz != null:
		_raiz.visible = false
	get_tree().paused = false


func _error(t: String) -> void:
	if _mensaje != null:
		_mensaje.text = t


## Aviso breve arriba en el centro (2 s).
func aviso(t: String) -> void:
	if _capa_aviso == null:
		_capa_aviso = CanvasLayer.new()
		_capa_aviso.layer = 31
		add_child(_capa_aviso)
		var pan := PanelContainer.new()
		pan.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 24)
		pan.grow_horizontal = Control.GROW_DIRECTION_BOTH
		pan.add_theme_stylebox_override("panel", _fondo(0.85))
		pan.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_capa_aviso.add_child(pan)
		_aviso_lbl = Label.new()
		_aviso_lbl.add_theme_font_size_override("font_size", 17)
		_aviso_lbl.add_theme_color_override("font_color", CREMA)
		pan.add_child(_aviso_lbl)
	_aviso_lbl.text = t
	_aviso_lbl.get_parent().visible = true
	_aviso_n += 1
	var mio: int = _aviso_n
	await get_tree().create_timer(2.0, true).timeout
	if mio == _aviso_n and _aviso_lbl != null:
		_aviso_lbl.get_parent().visible = false


# ---------------------------------------------------------------------------------------------------------------------
#  Teclado
# ---------------------------------------------------------------------------------------------------------------------

## Con el panel CERRADO: Intro lo abre. (Con el abierto, las teclas las lleva el `_Captador`, que va el primero.)
func _input(ev: InputEvent) -> void:
	if _abierto or not (ev is InputEventKey) or not ev.pressed or ev.echo:
		return
	var k: InputEventKey = ev
	if (k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER) and not _abriendo and not get_tree().paused and not k.ctrl_pressed and not k.alt_pressed:
		get_viewport().set_input_as_handled()
		abrir()


## Un nodo hijo de la raíz y el ÚLTIMO de ella: `_input` se reparte del último nodo del árbol al primero, y el Spellbook (siempre activo, con 1/2/3 = lanzar
## hechizos) está después de este nodo en la escena y se las quedaba antes que el panel. Solo actúa con el panel abierto.
class _Captador extends Node:
	var rev: RevisionPuzles = null

	func _init() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _input(ev: InputEvent) -> void:
		if rev != null and rev._abierto and ev is InputEventKey:
			if rev._escribir_tecla_del_juego(ev as InputEventKey):
				get_viewport().set_input_as_handled()
				return
			rev._tecla_abierto(ev as InputEventKey)
			if (ev as InputEventKey).keycode in [KEY_1, KEY_2, KEY_3, KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_ESCAPE, KEY_TAB]:
				get_viewport().set_input_as_handled()      # aunque no cambie nada (p. ej. la suelta de la tecla), que no llegue al juego


var _captador: _Captador = null


func _ready() -> void:
	_captador = _Captador.new()
	_captador.rev = self
	_captador.name = "CaptadorRevision"
	get_tree().root.add_child.call_deferred(_captador)


func _exit_tree() -> void:
	if _captador != null and is_instance_valid(_captador):
		_captador.queue_free()


## 8/12 (Pablo: «algunas teclas no escriben, M e I»; «revisa si hay más»): con la caja de comentario escribiendo, las letras que además son teclas del juego (M = mapa,
## I = mochila, J = misiones, también en mayúscula) y los números 1/2/3 (hechizos, y la decisión del propio panel) se los quedaban los `_input` del juego, que van ANTES
## que la caja (Godot reparte `_input` y luego la interfaz). Aquí, que va el primero, TODO carácter escribible se escribe en la caja a mano y no sigue: así no depende de
## qué teclas tenga hoy el juego. Lo que no es un carácter (flechas, borrar, Intro, Inicio/Fin, Ctrl+C/V/Z) sigue su camino normal hasta la caja. AltGr (Ctrl+Alt a la
## vez en Windows: @, #, €) sí escribe. true si lo ha escrito.
func _escribir_tecla_del_juego(k: InputEventKey) -> bool:
	if _caja == null or not _caja.has_focus() or not k.pressed or k.unicode < 32 or k.unicode == 127 or k.meta_pressed:
		return false
	if k.ctrl_pressed != k.alt_pressed:
		return false                                    # Ctrl+letra (atajos de la caja) o Alt+letra: no es escribir
	_caja.insert_text_at_caret(char(k.unicode))
	return true


func _tecla_abierto(k: InputEventKey) -> void:
	if not k.pressed or k.echo:
		return
	var intro: bool = k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER
	if k.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		cancelar()
	elif intro and (k.ctrl_pressed or k.meta_pressed):
		get_viewport().set_input_as_handled()
		guardar()
	elif k.keycode == KEY_TAB:
		get_viewport().set_input_as_handled()
		if _caja.has_focus():
			_caja.release_focus()
		else:
			_caja.grab_focus()
	elif not _caja.has_focus():
		var n: int = -1
		if k.keycode >= KEY_1 and k.keycode <= KEY_3:
			n = k.keycode - KEY_0
		elif k.keycode >= KEY_KP_1 and k.keycode <= KEY_KP_3:
			n = k.keycode - KEY_KP_0
		if n > 0:
			get_viewport().set_input_as_handled()
			elegir(["aceptado", "cambiar", "rechazado"][n - 1])
			_caja.grab_focus()


# ---------------------------------------------------------------------------------------------------------------------
#  Panel
# ---------------------------------------------------------------------------------------------------------------------

func _fondo(alfa: float) -> StyleBoxFlat:
	var f := StyleBoxFlat.new()
	f.bg_color = Color(0.05, 0.04, 0.04, alfa)
	f.set_corner_radius_all(6)
	f.set_content_margin_all(14)
	return f


func _etiqueta(tam: int, color: Color = CREMA) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(620, 0)
	return l


func _construir() -> void:
	_capa = CanvasLayer.new()
	_capa.layer = 30
	_capa.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_capa)
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.mouse_filter = Control.MOUSE_FILTER_STOP
	_raiz.visible = false
	_capa.add_child(_raiz)
	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, 0.45)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(velo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(centro)
	var pan := PanelContainer.new()
	pan.add_theme_stylebox_override("panel", _fondo(0.94))
	centro.add_child(pan)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pan.add_child(v)
	_cab = _etiqueta(20)
	v.add_child(_cab)
	_estado = _etiqueta(14, Color(0.85, 0.8, 0.65))
	v.add_child(_estado)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	v.add_child(fila)
	var grupo := ButtonGroup.new()
	grupo.allow_unpress = true      # para poder dejar los tres sin marcar al abrir
	var i: int = 1
	for d in ["aceptado", "cambiar", "rechazado"]:
		var b := Button.new()
		b.text = "%d · %s" % [i, DECISIONES[d]]
		b.toggle_mode = true
		b.button_group = grupo
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(func() -> void:
			_decision = d if b.button_pressed else ""
			_mensaje.text = "")
		fila.add_child(b)
		_botones[d] = b
		i += 1
	_caja = TextEdit.new()
	_caja.custom_minimum_size = Vector2(620, 130)
	_caja.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_caja.placeholder_text = "Comentario (obligatorio si es «A cambiar»)"
	_caja.add_theme_font_size_override("font_size", 15)
	v.add_child(_caja)
	_mensaje = _etiqueta(15, Color(1.0, 0.35, 0.3))
	v.add_child(_mensaje)
	var pie := _etiqueta(13, Color(0.75, 0.7, 0.58))
	pie.text = "Ctrl+Intro guardar · Esc cancelar · Tab = ir a/salir del comentario"
	v.add_child(pie)
	var acciones := HBoxContainer.new()
	acciones.alignment = BoxContainer.ALIGNMENT_END
	acciones.add_theme_constant_override("separation", 8)
	v.add_child(acciones)
	var cancel := Button.new()
	cancel.text = "Cancelar"
	cancel.focus_mode = Control.FOCUS_NONE
	cancel.pressed.connect(cancelar)
	acciones.add_child(cancel)
	var gu := Button.new()
	gu.text = "Guardar"
	gu.focus_mode = Control.FOCUS_NONE
	gu.pressed.connect(guardar)
	acciones.add_child(gu)


func _rellenar() -> void:
	var id: String = String(_sala["nombre"]).trim_prefix("pt_")
	_cab.text = "%d. %s · %s" % [int(_sala["n"]), String(_sala["titulo"]), id]
	var p: Dictionary = leer_plantilla(id)
	var t: String = "Estado actual: %s" % String(p["estado"])
	for n in (p["notas"] as Array):
		t += "\n  · " + String(n)
	var sin: Dictionary = sin_importar()
	if sin.has(id):
		var r: Dictionary = sin[id]
		t += "\nRevisión sin pasar a la hoja: %s · %s" % [DECISIONES.get(String(r.get("decision", "")), String(r.get("decision", ""))), String(r.get("comentario", ""))]
	_estado.text = t
	_decision = ""
	for d in _botones:
		(_botones[d] as Button).button_pressed = false
	_caja.text = ""
	_caja.release_focus()
	_mensaje.text = ""
