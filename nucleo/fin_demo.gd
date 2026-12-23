class_name FinDemo
extends RefCounted
## 16/12/2026 · EL FINAL DE LA DEMO (`Niveles.RUTA_DEMO`). Lo llama el nivel que cierra la demo: pone la flag, emite el logro `nivel_completado`, enseña el rótulo
## grande y, a los `T_A_MENU` s, autoguarda y vuelve al menú principal. Una sola vez por partida (la flag `F_FIN`).
## 21/12/2026: el final ya no es la Cueva del Canouro (la ruta sigue por Ruinas 01). Lo llama `escenas/transito_pantano.gd` al llegar la jugadora al borde de la ciénaga,
## así que el texto habla de eso y no del jefe.
## Sin ventana (las pruebas, `--headless`) no vuelve al menú: la prueba sigue en el nivel y mira la flag y el rótulo.

## las flags se escriben nivel.sala.hecho (Flags.nombre_valido). 21/12/2026: era `demo.ruta.fin`, que las partidas anteriores ya tenían puesta al vencer al Canouro (el final de
## entonces); con ella el final del tránsito no habría salido nunca. Nombre nuevo = partida vieja sin el final de verdad.
const F_FIN: String = "demo.transito.fin"
const T_A_MENU: float = 12.0                ## s entre el rótulo y la vuelta al menú principal
const TITULO: String = "Fin de la demo"
const TEXTO: String = "Ante ti se abre la ciénaga. Gracias por jugar."
const MOTIVO_AUTOGUARDADO: String = "menu"
const CAPA: int = 50
const NOMBRE_CAPA: String = "FinDemo"

static var rotulo: Label = null            ## lo leen las pruebas


static func terminada() -> bool:
	return Flags.i().tiene(F_FIN)


## Cierra la demo desde `nodo` (cualquier nodo del nivel). `punto`: dónde sale el logro. Devuelve false si ya estaba cerrada.
static func terminar(nodo: Node, punto: Vector3 = Vector3.ZERO) -> bool:
	if nodo == null or not nodo.is_inside_tree() or terminada():
		return false
	Flags.i().poner(F_FIN)
	PlayLog.event("fin_demo", {"nivel": String(nodo.get_tree().current_scene.get("nivel")) if nodo.get_tree().current_scene != null else ""})
	Mundo3D.avisar_logro("nivel_completado", punto, null)
	var arbol: SceneTree = nodo.get_tree()
	_rotulo(arbol)
	if DisplayServer.get_name() != "headless":
		# 22/12/2026: el temporizador RESPETA LA PAUSA (`process_always` false: antes seguía contando con el juego pausado y te echaba al menú sin que lo vieras venir) y solo vale para ESTA
		# escena: si sales al menú a mano y empiezas otra partida antes de que venza, no te devuelve al menú ni deja el rótulo encima. El rótulo se quita al salir del nivel.
		var escena: Node = arbol.current_scene
		# Se ata el ID de la escena y no la escena: con ella ya liberada, Godot rechaza la llamada con un error antes de entrar en la función.
		arbol.create_timer(T_A_MENU, false).timeout.connect(_volver_al_menu.bind(arbol, escena.get_instance_id() if escena != null else 0))
		nodo.tree_exiting.connect(_quitar_rotulo.bind(arbol), CONNECT_ONE_SHOT)
	return true


static func _rotulo(arbol: SceneTree) -> void:
	var vieja: Node = arbol.root.get_node_or_null(NOMBRE_CAPA)
	if vieja != null:
		vieja.queue_free()
	var capa := CanvasLayer.new()
	capa.name = NOMBRE_CAPA
	capa.layer = CAPA
	var caja := VBoxContainer.new()
	caja.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	caja.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caja.grow_vertical = Control.GROW_DIRECTION_BOTH
	caja.alignment = BoxContainer.ALIGNMENT_CENTER
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var titulo := Label.new()
	titulo.text = TITULO
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 64)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.93, 0.78))
	titulo.add_theme_color_override("font_outline_color", Color.BLACK)
	titulo.add_theme_constant_override("outline_size", 12)
	var texto := Label.new()
	texto.text = TEXTO
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.add_theme_font_size_override("font_size", 26)
	texto.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8))
	texto.add_theme_color_override("font_outline_color", Color.BLACK)
	texto.add_theme_constant_override("outline_size", 8)
	caja.add_child(titulo)
	caja.add_child(texto)
	capa.add_child(caja)
	caja.modulate.a = 0.0
	arbol.root.add_child(capa)
	caja.create_tween().tween_property(caja, "modulate:a", 1.0, 1.5)
	rotulo = titulo


static func _quitar_rotulo(arbol: SceneTree) -> void:
	if arbol == null:
		return
	var capa: Node = arbol.root.get_node_or_null(NOMBRE_CAPA)
	if capa != null:
		capa.queue_free()
	rotulo = null


## `id_escena`: el id de la escena en la que se cerró la demo; si ya no es la actual (otro nivel o el menú) o si hay un viaje en marcha, no se hace nada.
static func _volver_al_menu(arbol: SceneTree, id_escena: int = 0) -> void:
	if arbol == null or Niveles.en_curso or Niveles.entrando:
		return
	if id_escena != 0 and (arbol.current_scene == null or arbol.current_scene.get_instance_id() != id_escena):
		return
	arbol.paused = false
	_quitar_rotulo(arbol)
	Partida.autoguardar(arbol, MOTIVO_AUTOGUARDADO)
	arbol.change_scene_to_file(MenuPausa.RUTA_MENU_PRINCIPAL)
