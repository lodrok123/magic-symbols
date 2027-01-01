class_name FinDemo
extends RefCounted
## 16/12/2026 · EL FINAL DE LA DEMO (`Niveles.RUTA_DEMO`). Lo llama el nivel que cierra la demo: pone la flag, emite el logro `nivel_completado`, enseña el rótulo
## grande y, a los `T_A_MENU` s, autoguarda y vuelve al menú principal.
## 21/12/2026: el final ya no es la Cueva del Canouro (la ruta sigue por Ruinas 01). Lo llama `escenas/transito_pantano.gd` al llegar la jugadora al borde de la ciénaga.
## 22/12/2026: HAY TRES FINALES y la build elige uno (`HiloDemo.FIN_DE_LA_BUILD`, con su flag y su texto en `HiloDemo.FINALES`): «Ruinas_01» (cruzar la última reja del patio de Gondemunde),
## «MonteSumicio» (tomar el camino de Gondemunde; el de la primera ronda, 31/12) y «TransitoPantano» (el borde de la ciénaga, aparcado). El que llama dice cuál es (`terminar(..., fin)`; sin decirlo, el del pantano,
## que es como lo llama `transito_pantano.gd`). Para convertir una salida en final: `sustituir_salida` (no viaja, enseña el final).
## SE PUEDE REPETIR (22/12): ya no se bloquea por la flag sino por «hay un final en pantalla» (`en_marcha`). «Continuar» deja a la jugadora donde dice `FINALES[..].casilla` (el patio, delante de la reja),
## no en la salida: así no se vuelve a disparar sola. La flag se queda puesta (guardada) para saber que se llegó.
## Sin ventana (las pruebas, `--headless`) no vuelve al menú: la prueba sigue en el nivel y mira la flag y el rótulo.

const FinSalida = preload("res://objetos/fin_salida_demo.gd")

## las flags se escriben nivel.sala.hecho (Flags.nombre_valido). 21/12/2026: era `demo.ruta.fin`, que las partidas anteriores ya tenían puesta al vencer al Canouro (el final de
## entonces); con ella el final del tránsito no habría salido nunca. Nombre nuevo = partida vieja sin el final de verdad. 22/12: es la flag del final del PANTANO (`FINALES`).
const F_FIN: String = "demo.transito.fin"
const T_A_MENU: float = 12.0                ## s entre el rótulo y la vuelta al menú principal
const TITULO: String = "Fin de la demo"
const TEXTO: String = "Ante ti se abre la ciénaga. Gracias por jugar."     ## el del pantano (el de cada final está en `HiloDemo.FINALES`)
const MOTIVO_AUTOGUARDADO: String = "menu"
const CAPA: int = 25                        ## por debajo de la bolsa (30) y del menú de pausa (31): con 50 el rótulo le tapaba las opciones (22/12/2026)
const ALTO_ROTULO: float = 0.32             ## fracción de la pantalla: en el centro está la jugadora y las letras le caían encima (22/12/2026)
const NOMBRE_CAPA: String = "FinDemo"

static var rotulo: Label = null            ## lo leen las pruebas
static var en_marcha: bool = false         ## hay un final en pantalla: no se enseña otro encima; se baja al quitar el rótulo (o al salir del nivel)
static var fin_actual: String = ""         ## cuál (`HiloDemo.FIN_…`) mientras `en_marcha`
static var _auto_antes: bool = true         ## `Partida.AUTOGUARDADO` antes del final
static var _guardar: Dictionary = {}       ## lo que se pasa a `Partida.autoguardar` para que «Continuar» deje a la jugadora fuera de la salida


## ¿Se ha llegado a algún final (`fin` vacío) o a ese en concreto? Lee la flag: sobrevive al guardado.
static func terminada(fin: String = "") -> bool:
	if fin != "":
		return Flags.i().tiene(_flag_de(fin))
	for k in HiloDemo.FINALES:
		if Flags.i().tiene(String((HiloDemo.FINALES[k] as Dictionary)["flag"])):
			return true
	return false


static func _flag_de(fin: String) -> String:
	return String((HiloDemo.FINALES.get(fin, {}) as Dictionary).get("flag", F_FIN))


## Cierra la demo desde `nodo` (cualquier nodo del nivel). `punto`: dónde sale el logro. `fin`: cuál de los tres. Devuelve false si ya hay un final en pantalla.
static func terminar(nodo: Node, punto: Vector3 = Vector3.ZERO, fin: String = HiloDemo.FIN_PANTANO) -> bool:
	if nodo == null or not nodo.is_inside_tree() or en_marcha:
		return false
	var datos: Dictionary = HiloDemo.FINALES.get(fin, HiloDemo.FINALES[HiloDemo.FIN_PANTANO])
	en_marcha = true
	fin_actual = fin
	Flags.i().poner(String(datos["flag"]))
	PlayLog.event("fin_demo", {"nivel": String(nodo.get_tree().current_scene.get("nivel")) if nodo.get_tree().current_scene != null else "", "fin": fin})
	Mundo3D.avisar_logro("nivel_completado", punto, null)
	var arbol: SceneTree = nodo.get_tree()
	_rotulo(arbol, String(datos["texto"]))
	_guardar = _donde_continuar(arbol, datos)
	# La misión del nivel se cierra YA y no en el siguiente sondeo del hilo: completarla autoguarda donde esté la jugadora (encima de la salida) y pisaba el guardado de abajo.
	if arbol.current_scene != null:
		HiloDemo.sincronizar(String(arbol.current_scene.get("nivel")))
	# Se ata a ESTE nodo (el del nivel que cierra la demo): al salir de la escena, por la razón que sea, el rótulo se quita y el final queda libre para otra partida.
	if not nodo.tree_exiting.is_connected(_quitar_rotulo.bind(arbol)):       # repetir el final sin salir del nivel daba un error rojo
		nodo.tree_exiting.connect(_quitar_rotulo.bind(arbol), CONNECT_ONE_SHOT)
	_auto_antes = Partida.AUTOGUARDADO
	if not _guardar.is_empty():
		Partida.autoguardar(arbol, MOTIVO_AUTOGUARDADO, _guardar)     # ya: si se cierra la ventana en mitad del rótulo, «Continuar» también cae en el patio
		Partida.AUTOGUARDADO = false       # …y nada lo pisa mientras dura el final (la flag de la reja recién abierta autoguarda a los 2 s, y cerrar la ventana también); vuelve en `_quitar_rotulo`
	if DisplayServer.get_name() != "headless":
		# 22/12/2026: el temporizador RESPETA LA PAUSA (`process_always` false: antes seguía contando con el juego pausado y te echaba al menú sin que lo vieras venir) y solo vale para ESTA
		# escena: si sales al menú a mano y empiezas otra partida antes de que venza, no te devuelve al menú ni deja el rótulo encima. El rótulo se quita al salir del nivel.
		var escena: Node = arbol.current_scene
		# Se ata el ID de la escena y no la escena: con ella ya liberada, Godot rechaza la llamada con un error antes de entrar en la función.
		arbol.create_timer(T_A_MENU, false).timeout.connect(_volver_al_menu.bind(arbol, escena.get_instance_id() if escena != null else 0))
	return true


## Dónde deja el guardado a la jugadora para «Continuar»: la casilla de `FINALES[fin].casilla` si el nivel en pantalla es el suyo (en el patio, delante de la reja). {} = donde esté.
static func _donde_continuar(arbol: SceneTree, datos: Dictionary) -> Dictionary:
	var c: Vector2i = datos.get("casilla", Vector2i(-1, -1))
	var escena: Node = arbol.current_scene
	if c.x < 0 or escena == null or String(escena.get("nivel")) != String(datos.get("nivel", "")):
		return {}
	var r: Dictionary = {"posicion": Terreno3D.centro_de(c, Terreno3D.y_pies(c))}
	if String(datos.get("entrada", "")) != "":
		r["entrada"] = String(datos["entrada"])
	return r


## Cambia la salida que montó el mapa por una que es el final, si la build acaba en `fin` (`HiloDemo.acaba_en`). Si no, la deja como está y la devuelve.
## Mantiene el nombre, las casillas, el modo, el rótulo y el alcance, y avisa a la pieza del puzle de que el nodo es otro (`Puzle3D.nodo(id)` sigue valiendo).
static func sustituir_salida(salida: Node, fin: String) -> Node:
	var vieja: SalidaNivel3D = salida as SalidaNivel3D
	if vieja == null or not is_instance_valid(vieja) or not HiloDemo.acaba_en(fin) or vieja.get_script() == FinSalida:
		return salida
	var padre: Node = vieja.get_parent()
	if padre == null:
		return salida
	var mundo: Node = vieja.get("_mundo") as Node
	var nueva: SalidaNivel3D = FinSalida.new() as SalidaNivel3D
	nueva.set("fin", fin)
	nueva.rotulo = vieja.rotulo
	nueva.alcance = vieja.alcance
	nueva.preparar(vieja.celdas, vieja.destino, vieja.modo, bool(vieja.get("_marca")), mundo)
	var nombre: StringName = vieja.name
	padre.remove_child(vieja)
	vieja.queue_free()
	nueva.name = nombre
	padre.add_child(nueva)
	var puzles: Node = mundo.get_node_or_null("Puzles") if mundo != null else null
	var pieza: Object = puzles.call("pieza", String(nombre)) as Object if puzles != null and puzles.has_method("pieza") else null
	if pieza != null:
		pieza.set("nodo", nueva)
		var lista: Array = pieza.get("nodos") as Array
		var i: int = lista.find(vieja)
		if i >= 0:
			lista[i] = nueva
	return nueva


static func _rotulo(arbol: SceneTree, texto_final: String = TEXTO) -> void:
	var vieja: Node = arbol.root.get_node_or_null(NOMBRE_CAPA)
	if vieja != null:
		vieja.queue_free()
	var capa := CanvasLayer.new()
	capa.name = NOMBRE_CAPA
	capa.layer = CAPA
	var caja := VBoxContainer.new()
	caja.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	for lado in [SIDE_TOP, SIDE_BOTTOM]:
		caja.set_anchor(lado, ALTO_ROTULO, true)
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
	texto.text = texto_final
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
	if en_marcha:
		Partida.AUTOGUARDADO = _auto_antes
	en_marcha = false
	fin_actual = ""
	_guardar = {}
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
	var donde: Dictionary = _guardar.duplicate()
	arbol.paused = false
	_quitar_rotulo(arbol)
	Partida.autoguardar(arbol, MOTIVO_AUTOGUARDADO, donde)
	arbol.change_scene_to_file(MenuPausa.RUTA_MENU_PRINCIPAL)
