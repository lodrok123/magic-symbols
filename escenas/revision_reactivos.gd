extends Node

## REVISIÓN JUGABLE DE LOS REACTIVOS (12/12/2026, Pablo: «para los reactivos no vale una foto estática, tendría que ser interactuable»).
## Va en escenas/PruebaMuestrarioReactivos.tscn. Lleva a la jugadora de pieza en pieza por el muestrario, con el kit de pruebas, para que Pablo
## le lance lo que quiera y diga allí mismo qué le parece:
##   · AvPág / RePág      (o Alt+→ / Alt+←) pieza siguiente / anterior (en el orden de la tanda: primero las que Claude propone cambiar)
##   · Inicio             la siguiente pieza sin veredicto
##   · al llegar          DEMOSTRACIÓN AUTOMÁTICA: se le lanza solo el primer estímulo al que reacciona (Fin = el siguiente; Supr = apagarla)
##                        13/12: un sello puede traer SU demostración (`demo` en muestrario.json: empujar la roca, pisar, regar con agua sola, varios pasos
##                        seguidos…), SU libro (`libro`) y la línea «Qué probar» (`probar`); los escribe herramientas/matriz_reactivos/generar_muestrario.py
##   · F5                 reinicia el nivel y vuelve a esta pieza (para repetir una que ya se quemó o se rompió)
##   · las ACEPTADAS salen de la lista (al aceptarlas y al volver a abrir): solo quedan las pendientes y las marcadas «A cambiar» o «Rechazado»
##   · Intro              panel de veredicto: 1 Aceptado · 2 A cambiar · 3 Rechazado, comentario (Tab), Intro o Ctrl+Intro guarda, Esc cancela
## El panel de la derecha dice qué pieza es y lo que MIDIÓ la matriz con fuego, agua, tierra, E y pulso (docs/MATRIZ_REACTIVOS.md).
## Guarda en docs/conceptos/reactivos/revision.json, clave `puzles_juego` (el nivel 2 «en el juego» del laboratorio de conceptos, que lee el mismo archivo).

const INDICE: String = "res://herramientas/matriz_reactivos/muestrario.json"
const TANDA: String = "res://docs/conceptos/reactivos"
const FORMAS: String = "res://herramientas/matriz_reactivos/formas.json"      ## `-- formas` (docs/PLAN_INTERACCIONES_POR_FORMA_2026-12-21.md)
const DECISIONES: Dictionary = {"aceptado": "Aceptado", "cambiar": "A cambiar", "rechazado": "Rechazado"}
const MARCAS: Dictionary = {"aceptado": "✔", "cambiar": "✎", "rechazado": "✖", "": "○"}
const ELEMENTOS_LIBRO: Array = ["fuego", "agua", "tierra"]      ## páginas 1, 2 y 3
const NOMBRE_ESTIMULO: Dictionary = {"fuego": "Fuego", "agua": "Agua", "tierra": "Tierra", "E": "Tecla E", "pulso": "Pulso"}
const LIBRO_NORMAL: Array = ["fuego+flecha", "agua+flecha", "tierra+flecha"]      ## lo que llevan las páginas 1, 2 y 3 si el sello no pide otra cosa
## Cómo se cuenta en el panel cada paso de una demostración propia (los que no están aquí, `ir` y `esperar`, no se cuentan).
const NOMBRE_PASO: Dictionary = {"fuego": "flecha de fuego", "agua": "flecha de agua", "tierra": "flecha de tierra", "toque_agua": "agua sola (toque)",
	"toque_fuego": "fuego solo (toque)", "E": "tecla E", "pulso": "pulso", "empujar": "empujar la roca", "accion": "acción de la pieza"}
const PAUSA_PASO: float = 0.7            ## s entre dos pasos de una demostración propia
const DIRS: Dictionary = {"n": Vector2i(0, -1), "s": Vector2i(0, 1), "e": Vector2i(1, 0), "o": Vector2i(-1, 0)}
const CREMA :=Color(1.0, 0.93, 0.72)
const RUNAS_INSPECTOR: Array = [preload("res://nucleo/fire_rune.tres"), preload("res://nucleo/water_rune.tres"), preload("res://nucleo/earth_rune.tres")]

static var _volver_a: String = ""        ## id de la pieza a la que hay que volver tras F5

static var ruta_de_prueba: String = ""   ## la prueba pone aquí su archivo (vale también tras F5, que crea un nodo nuevo)

var ruta_revision: String = TANDA + "/revision.json"
var aceptadas: int = 0                   ## piezas ya aceptadas por Pablo: no se enseñan (Pablo, 13/12: «las aceptadas quítalas»)
var piezas: Array = []                   ## [{id, titulo, medido, propone, obj: Vector2i, desde: Vector2i}] en el orden de la tanda
var revision: Dictionary = {}            ## id -> {decision, comentario, fecha}
var actual: int = -1
var _hud: RichTextLabel = null
var _panel: PanelContainer = null
var _raiz: Control = null
var _caja: TextEdit = null
var _botones: Dictionary = {}
var _cab: Label = null
var _mensaje: Label = null
var _decision: String = ""
var _abierto: bool = false
var _t: float = 0.0
var _listo: bool = false
## DEMOSTRACIÓN AUTOMÁTICA (Pablo, 12/12: «simula un lanzamiento fantasma y el efecto para una revisión más rápida»): al llegar a una pieza con AvPág,
## RePág, Inicio o F5 se le aplica solo el primer estímulo al que reacciona según la matriz. `Fin` la repite con el siguiente estímulo; `Supr` la apaga.
var demo_activa: bool = true
var inspector_activo: bool = false       ## RF01 (14/12): Insert enseña en el panel el inspector de la pieza (papeles, material y quién decide)
var demo_ultima: String = ""             ## lo último que se lanzó solo ("" = nada): lo enseña el panel y lo lee la prueba
var demos_hechas: int = 0
var _demo_t: float = -1.0                ## s que faltan para lanzar (-1 = nada pendiente)
var _demo_intentos: int = 0
var _demo_turno: int = 0                 ## cuál de los estímulos de la pieza toca
var _demo_cola: Array = []               ## pasos que quedan de la demostración propia del sello (`demo` de muestrario.json)
var demo_pasos_hechos: Array = []        ## los pasos de la demostración propia ya dados en esta pieza (la prueba y el panel)


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	if ruta_de_prueba != "":
		ruta_revision = ruta_de_prueba
	_leer()
	_construir()
	_esperar_y_colocar.call_deferred()


func _leer() -> void:
	var sellos: Dictionary = {}
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(INDICE))
	if not (j is Dictionary):
		return
	for s in (j as Dictionary)["sellos"]:
		sellos[String(s["nombre"])] = s
	var fichas: Array = []
	var analisis: Dictionary = {}
	var c: Variant = JSON.parse_string(FileAccess.get_file_as_string(TANDA + "/conceptos.json")) if FileAccess.file_exists(TANDA + "/conceptos.json") else null
	if c is Dictionary:
		fichas = (c as Dictionary).get("puzzles", [])
	var a: Variant = JSON.parse_string(FileAccess.get_file_as_string(TANDA + "/analisis.json")) if FileAccess.file_exists(TANDA + "/analisis.json") else null
	if a is Dictionary:
		analisis = (a as Dictionary).get("puzles", {})
	# 21/12: `-- solo=q_` enseña solo los sellos que empiezan así (una entrega nueva), sin tener que buscarlos entre los demás.
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty() and Engine.has_meta("revision_solo"):          # lo pone la prueba cuando se lanza sin argumentos
		args = PackedStringArray(["solo=" + String(Engine.get_meta("revision_solo"))])
	for a_solo in args:
		if a_solo.begins_with("solo="):
			fichas = []
			analisis = {}
			for n in sellos:
				if String(n).begins_with(a_solo.trim_prefix("solo=")):
					fichas.append({"id": n, "titulo": String(n).trim_prefix("q_").replace("_", " ").capitalize(), "antes": ""})
		elif a_solo == "formas":          # 21/12: las variantes por FORMA del hechizo; sin demostración (hay que probar) y con veredicto propio (f_…)
			var fj: Variant = JSON.parse_string(FileAccess.get_file_as_string(FORMAS))
			if fj is Dictionary:
				fichas = (fj as Dictionary).get("piezas", [])
				analisis = {}
				demo_activa = false
	if fichas.is_empty():          # sin tanda generada: el orden del muestrario, sin textos
		for n in sellos:
			fichas.append({"id": n, "titulo": n, "antes": ""})
	for f in fichas:
		var id: String = String(f["id"])
		var sello: String = String(f.get("sello", id))
		if not sellos.has(sello):
			continue
		var s: Dictionary = sellos[sello]
		var an: Dictionary = analisis.get(id, {})
		var origen: Array = s.get("origen", [0, 0])
		piezas.append({"id": id, "titulo": String(f.get("titulo", id)), "medido": String(f.get("antes", "")), "propone": String(an.get("falta", "")),
			"obj": Vector2i(int(s["obj"][0]), int(s["obj"][1])), "desde": Vector2i(int(s["desde"][0]), int(s["desde"][1])),
			"origen": Vector2i(int(origen[0]), int(origen[1])), "probar": String(f.get("probar", s.get("probar", ""))), "demo": s.get("demo", []), "libro": f.get("libro", s.get("libro", []))})
	_leer_revision()
	# Lo aceptado está cerrado: sale de la lista. Quedan lo pendiente y lo marcado «A cambiar» o «Rechazado».
	var quedan: Array = []
	for pz in piezas:
		if decision_de(String(pz["id"])) == "aceptado":
			aceptadas += 1
		else:
			quedan.append(pz)
	piezas = quedan


func _leer_revision() -> void:
	revision = {}
	if FileAccess.file_exists(ruta_revision):
		var r: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta_revision))
		if r is Dictionary and (r as Dictionary).get("puzles_juego") is Dictionary:
			revision = (r as Dictionary)["puzles_juego"]


func _esperar_y_colocar() -> void:
	var n: int = 0
	while _jugador() == null and n < 1200:
		await get_tree().process_frame
		n += 1
	for i in 30:
		await get_tree().process_frame
	preparar_libro()
	_listo = true
	_poner_captador_el_primero()
	var destino: int = 0
	if _volver_a != "":
		for i in piezas.size():
			if String(piezas[i]["id"]) == _volver_a:
				destino = i
		_volver_a = ""
	ir_a(destino)


# ---------------------------------------------------------------------------------------------------------------------
#  Moverse por las piezas
# ---------------------------------------------------------------------------------------------------------------------

func ir_a(i: int) -> bool:
	var j: Node3D = _jugador()
	if piezas.is_empty() or j == null:
		return false
	actual = posmod(i, piezas.size())
	var c: Vector2i = sitio_de(actual)
	var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	var pj: Node3D = j.get("pj") as Node3D
	if pj != null:
		pj.position = p
	j.position = p
	demo_ultima = ""
	_demo_turno = 0
	_demo_cola = []
	demo_pasos_hechos = []
	_demo_t = 0.9 if demo_activa else -1.0
	_demo_intentos = 0
	preparar_libro()          # cada sello puede pedir su libro (p. ej. agua sola en la página 2 para regar)
	_pintar()
	return true


## La demostración PROPIA del sello actual (pasos de `demo` en muestrario.json), o [] si se demuestra con lo que midió la matriz.
func demo_propia(i: int) -> Array:
	return (piezas[i]["demo"] as Array) if i >= 0 and i < piezas.size() else []


## Los estímulos de la demo a los que la pieza `i` reacciona según la matriz, en orden: fuego, agua, tierra, E, pulso.
func estimulos_de(i: int) -> Array:
	var res: Array = []
	for linea in String(piezas[i]["medido"]).split("\n"):
		for nombre in NOMBRE_ESTIMULO:
			var pre: String = String(NOMBRE_ESTIMULO[nombre]) + ": "
			if linea.begins_with(pre):
				var resto: String = linea.substr(pre.length())
				if not resto.begins_with("—") and not resto.begins_with("NO MEDIDO") and not resto.begins_with("sin medir"):
					res.append(nombre)
	return res


## Aplica SOLO un paso de demostración a la pieza actual, sin que Pablo toque nada. true si salió (una flecha puede no salir si la jugadora aún no pisa el suelo).
## `paso` = «nombre[:argumento[:argumento]]» (los de la cabecera de generar_muestrario.py): fuego | agua | tierra [:x,y] · toque_agua | toque_fuego [:x,y] ·
## E · pulso · ir:x,y · empujar:<id>:n|e|s|o · accion:<id>.<acción> · esperar:<s> · coger:<id> · lanzar:x,y (lo que lleva en brazos). Las casillas son relativas al sello.
func demostrar(paso: String) -> bool:
	var j: Node3D = _jugador()
	var lz: Node = get_tree().get_first_node_in_group("spellcaster")
	if actual < 0 or j == null or lz == null:
		return false
	var trozos: PackedStringArray = paso.split(":")
	var estimulo: String = trozos[0]
	var obj: Vector2i = piezas[actual]["obj"]
	if estimulo in ["fuego", "agua", "tierra", "toque_agua", "toque_fuego", "ir", "lanzar"] and trozos.size() > 1:
		var xy: PackedStringArray = trozos[1].split(",")
		obj = (piezas[actual]["origen"] as Vector2i) + Vector2i(int(xy[0]), int(xy[1]))
	var hacia: Vector3 = Terreno3D.centro_de(obj, 0.0) - j.global_position
	hacia.y = 0.0
	var elemento: String = estimulo.trim_prefix("toque_")
	var pagina: int = ELEMENTOS_LIBRO.find(elemento)
	if pagina >= 0:
		if j.has_method("puede_lanzar") and not bool(j.call("puede_lanzar")):
			return false
		# La página de ese elemento, con flecha o sola (toque básico: actúa en la casilla de delante). Después el libro vuelve a ser el del sello.
		_escribir_pagina(lz, pagina, elemento if estimulo.begins_with("toque_") else elemento + "+flecha")
		(lz.get("cooldown_left") as Array)[pagina] = 0.0
		var tinta: Variant = lz.get("tinta")
		if tinta != null:
			tinta.set("actual", tinta.get("maxima"))
		var salio: bool = hacia.length() >= 0.01 and bool(lz.call("lanzar_pagina_ya", pagina, j.position, hacia.normalized()))
		preparar_libro()
		if not salio:
			return false
	elif estimulo == "ir":
		var p: Vector3 = Terreno3D.centro_de(obj, Terreno3D.y_pies(obj))
		var pj: Node3D = j.get("pj") as Node3D
		if pj != null:
			pj.position = p
		j.position = p
	elif estimulo == "esperar":
		pass
	elif estimulo == "empujar":
		var roca: Node = _pieza_nodo(trozos[1] if trozos.size() > 1 else "")
		if roca == null or not roca.has_method("empujar") or not bool(roca.call("empujar", DIRS.get(trozos[2] if trozos.size() > 2 else "n", Vector2i(0, -1)))):
			return false
	elif estimulo == "accion":
		var pz: Node = get_parent().get_node_or_null("Puzles")
		var partes: PackedStringArray = (trozos[1] if trozos.size() > 1 else "").split(".")
		if pz == null or partes.size() != 2 or not pz.has_method("_ejecutar"):
			return false
		pz.call("_ejecutar", {"id": partes[0], "accion": partes[1], "args": []})
	elif estimulo == "E":
		for pulsada in [true, false]:
			var ev := InputEventKey.new()
			ev.keycode = KEY_E
			ev.physical_keycode = KEY_E
			ev.pressed = pulsada
			Input.parse_input_event(ev)
	elif estimulo in ["coger", "lanzar"]:
		var brazos: Node = lz.get_tree().root.find_children("*", "CargarObjeto3D", true, false).front() as Node
		if brazos == null:
			return false
		if estimulo == "coger":
			if not bool(brazos.call("coger", _pieza_nodo(trozos[1] if trozos.size() > 1 else ""))):
				return false
		else:
			j.call("mirar_hacia", hacia)
			if not bool(brazos.call("lanzar")):
				return false
	elif estimulo == "pulso":
		var origen: Vector2i = Terreno3D.celda_de(j.global_position)
		var solo_origen: Callable = func(celda: Vector2i) -> bool: return celda == origen
		Pulso3D.emitir(get_parent(), [origen], "", 2, null, solo_origen, true)
	else:
		return false
	demo_ultima = estimulo
	demos_hechas += 1
	_pintar()
	return true


## El nodo de una pieza del mapa por su id (la roca de un sello, su placa…), o null.
func _pieza_nodo(id: String) -> Node:
	var pz: Node = get_parent().get_node_or_null("Puzles") if get_parent() != null else null
	return pz.call("nodo", id) as Node if pz != null and id != "" and pz.has_method("nodo") else null


func _demo_pendiente(delta: float) -> void:
	if _demo_t < 0.0:
		return
	_demo_t -= delta
	if _demo_t > 0.0:
		return
	var propia: Array = demo_propia(actual)
	if not propia.is_empty():
		# Demostración propia del sello: sus pasos, uno detrás de otro.
		if _demo_cola.is_empty() and demo_pasos_hechos.is_empty():
			_demo_cola = propia.duplicate()
		if _demo_cola.is_empty():
			_demo_t = -1.0
			return
		var paso: String = String(_demo_cola[0])
		if demostrar(paso) or _demo_intentos >= 12:
			_demo_cola.pop_front()
			demo_pasos_hechos.append(paso)
			_demo_intentos = 0
			_demo_t = -1.0 if _demo_cola.is_empty() else (float(paso.get_slice(":", 1)) if paso.begins_with("esperar:") else PAUSA_PASO)
			_pintar()
		else:
			_demo_intentos += 1
			_demo_t = 0.25
		return
	var lista: Array = estimulos_de(actual)
	if lista.is_empty():
		_demo_t = -1.0
		return
	if demostrar(String(lista[_demo_turno % lista.size()])) or _demo_intentos >= 12:
		_demo_t = -1.0
	else:
		_demo_intentos += 1
		_demo_t = 0.25


## Deja escritas las páginas 1, 2 y 3 del libro con una flecha de fuego, de agua y de tierra (Pablo, 12/12: «haz que tenga los elementos para hacer
## la prueba directamente»): se entra y se lanza con 1, 2 y 3, sin escribir nada. Devuelve cuántas páginas quedaron escritas.
## 13/12: si el sello actual trae `libro` (p. ej. «agua» sola en la página 2, que es lo que riega un bancal), se escribe ése.
func preparar_libro() -> int:
	var lz: Node = get_tree().get_first_node_in_group("spellcaster") if is_inside_tree() else null
	if lz == null or not lz.has_method("select_page") or not lz.has_method("place_element"):
		return 0
	var recetas: Array = libro_de(actual)
	var hechas: int = 0
	for i in recetas.size():
		_escribir_pagina(lz, i, String(recetas[i]))
		hechas += 1
	lz.call("select_page", 0)
	return hechas


## Las tres recetas («elemento[+glifo…]») del libro en el sello `i`.
func libro_de(i: int) -> Array:
	if i >= 0 and i < piezas.size() and (piezas[i]["libro"] as Array).size() == LIBRO_NORMAL.size():
		return piezas[i]["libro"]
	return LIBRO_NORMAL


func _escribir_pagina(lz: Node, pagina: int, receta: String) -> void:
	var partes: PackedStringArray = receta.split("+")
	lz.call("select_page", pagina)
	lz.call("clear_sequence")
	lz.call("place_element", partes[0])
	for k in range(1, partes.size()):
		lz.call("place_sigil", partes[k])


## «1 fuego (flecha) · 2 agua sola · 3 tierra (flecha)»: lo que lleva el libro en el sello actual, para el panel.
func _texto_libro() -> String:
	var res: Array = []
	var recetas: Array = libro_de(actual)
	for i in recetas.size():
		var partes: PackedStringArray = String(recetas[i]).split("+")
		res.append("%d %s %s" % [i + 1, partes[0], "SIN GLIFO (toque)" if partes.size() == 1 else "+".join(partes.slice(1))])
	return " · ".join(res)


## Dónde se deja a la jugadora: pegada a la pieza por el lado desde el que se le lanza (así la pieza queda en pantalla); si esa casilla no se pisa, en `desde`.
func sitio_de(i: int) -> Vector2i:
	var obj: Vector2i = piezas[i]["obj"]
	var desde: Vector2i = piezas[i]["desde"]
	var cerca: Vector2i = obj + Vector2i(signi(desde.x - obj.x), signi(desde.y - obj.y))
	if cerca != obj and not Terreno3D.bloqueada(cerca) and Terreno3D.pisable(cerca, 0, true, 1, false):
		return cerca
	return desde


func siguiente_pendiente() -> bool:
	for paso in range(1, piezas.size() + 1):
		var i: int = posmod(actual + paso, piezas.size())
		if decision_de(String(piezas[i]["id"])) == "":
			return ir_a(i)
	return false


func decision_de(id: String) -> String:
	return String((revision.get(id, {}) as Dictionary).get("decision", ""))


func reiniciar() -> void:
	if actual >= 0:
		_volver_a = String(piezas[actual]["id"])
	Flags.nuevo()
	Estado.nuevo()
	get_tree().paused = false
	get_tree().reload_current_scene()


## La pieza más cercana a la jugadora pasa a ser la actual (por si llega andando a otro sello).
func _seguir() -> void:
	var j: Node3D = _jugador()
	if j == null or piezas.is_empty():
		return
	var aqui: Vector2i = Terreno3D.celda_de(j.global_position)
	var mejor: int = actual
	var md: int = 999999
	for i in piezas.size():
		var d: Vector2i = (piezas[i]["obj"] as Vector2i) - aqui
		var dist: int = maxi(absi(d.x), absi(d.y))
		if dist < md:
			md = dist
			mejor = i
	if md <= 3 and mejor != actual:
		actual = mejor
		_pintar()


func _process(delta: float) -> void:
	if not _listo or _abierto:
		return
	_demo_pendiente(delta)
	_t -= delta
	if _t <= 0.0:
		_t = 0.4
		_poner_captador_el_primero()
		_seguir()
		var jg: Node3D = _jugador()
		if jg != null and jg.get("vida") != null and float(jg.get("vida")) < 100.0 and not bool(jg.get("muerto")):
			jg.set("vida", 100.0)          # las demostraciones (fuego al lado, trampas) no deben matar a quien revisa


## Las teclas no se leen en el `_input` de este nodo: el libro, el HUD y el menú de pausa se crean después, reciben antes el evento y se lo quedaban
## (Pablo, 12/12: «algunas ni van»). Las recibe `_Captador`, un nodo que va el último de la raíz y por eso es el primero en verlas.
class _Captador extends Node:
	var rev: Node = null

	func _init() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _input(ev: InputEvent) -> void:
		if rev != null and is_instance_valid(rev) and ev is InputEventKey and rev.call("tecla", ev):
			get_viewport().set_input_as_handled()


var _captador: _Captador = null


func _exit_tree() -> void:
	if _captador != null and is_instance_valid(_captador):
		_captador.queue_free()


func _poner_captador_el_primero() -> void:
	if not is_inside_tree():
		return
	var raiz: Window = get_tree().root
	if _captador == null:
		_captador = _Captador.new()
		_captador.rev = self
		_captador.name = "CaptadorRevisionReactivos"
		raiz.add_child(_captador)
	elif _captador.get_index() != raiz.get_child_count() - 1:
		raiz.move_child(_captador, raiz.get_child_count() - 1)


## Escribe la tecla en la caja de comentario A MANO. No se puede dejar pasar el evento para que lo reciba la caja: antes que ella lo ven el libro, el
## mapa y el HUD, que se quedaban la M y los números (Pablo, 13/12: «teclas que no funcionan cuando le doy a intro»). Así que el juego no ve ninguna.
func _escribir(k: InputEventKey) -> void:
	var linea: int = _caja.get_caret_line()
	var col: int = _caja.get_caret_column()
	if k.ctrl_pressed and not k.alt_pressed:
		match k.keycode:
			KEY_V:
				_caja.paste()
			KEY_C:
				_caja.copy()
			KEY_X:
				_caja.cut()
			KEY_A:
				_caja.select_all()
			KEY_Z:
				_caja.undo()
			KEY_Y:
				_caja.redo()
		return
	match k.keycode:
		KEY_BACKSPACE:
			_caja.backspace()
		KEY_DELETE:
			if _caja.has_selection():
				_caja.delete_selection()
			elif col < _caja.get_line(linea).length():
				_caja.set_caret_column(col + 1)
				_caja.backspace()
			elif linea < _caja.get_line_count() - 1:
				_caja.set_caret_line(linea + 1)
				_caja.set_caret_column(0)
				_caja.backspace()
		KEY_ENTER, KEY_KP_ENTER:
			_caja.insert_text_at_caret("\n")
		KEY_LEFT:
			_caja.deselect()
			if col > 0:
				_caja.set_caret_column(col - 1)
			elif linea > 0:
				_caja.set_caret_line(linea - 1)
				_caja.set_caret_column(_caja.get_line(linea - 1).length())
		KEY_RIGHT:
			_caja.deselect()
			if col < _caja.get_line(linea).length():
				_caja.set_caret_column(col + 1)
			elif linea < _caja.get_line_count() - 1:
				_caja.set_caret_line(linea + 1)
				_caja.set_caret_column(0)
		KEY_UP:
			_caja.deselect()
			_caja.set_caret_line(maxi(0, linea - 1))
		KEY_DOWN:
			_caja.deselect()
			_caja.set_caret_line(mini(_caja.get_line_count() - 1, linea + 1))
		KEY_HOME:
			_caja.deselect()
			_caja.set_caret_column(0)
		KEY_END:
			_caja.deselect()
			_caja.set_caret_column(_caja.get_line(linea).length())
		_:
			if k.unicode >= 32 and k.unicode != 127:
				_caja.insert_text_at_caret(String.chr(k.unicode))


## Atiende una tecla. true = es nuestra y nadie más debe verla.
func tecla(k: InputEventKey) -> bool:
	if not _listo:
		return false
	if _abierto:
		# Con el veredicto abierto el juego no ve NINGUNA tecla (ni al soltarla); solo pasan las de escribir cuando la caja tiene el foco.
		var escribiendo: bool = _caja.has_focus()
		var intro: bool = k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER
		if escribiendo and k.pressed and k.keycode != KEY_ESCAPE and k.keycode != KEY_TAB and not (intro and k.ctrl_pressed):
			_escribir(k)          # con repetición incluida (dejar pulsada una letra o el retroceso)
			return true
		if not k.pressed or k.echo:
			return true
		if k.keycode == KEY_ESCAPE:
			_cerrar()
		elif intro and k.ctrl_pressed:
			guardar()
		elif k.keycode == KEY_TAB:
			if escribiendo:
				_caja.release_focus()
			else:
				_caja.grab_focus()
		elif k.keycode in [KEY_1, KEY_2, KEY_3]:
			elegir(["aceptado", "cambiar", "rechazado"][k.keycode - KEY_1])
		elif k.keycode in [KEY_KP_1, KEY_KP_2, KEY_KP_3]:
			elegir(["aceptado", "cambiar", "rechazado"][k.keycode - KEY_KP_1])
		elif intro:
			guardar()
		return true
	if not k.pressed or k.echo or get_tree().paused:
		return false
	match k.keycode:
		KEY_PAGEDOWN:
			ir_a(actual + 1)
		KEY_PAGEUP:
			ir_a(actual - 1)
		KEY_RIGHT:
			if not k.alt_pressed:
				return false
			ir_a(actual + 1)
		KEY_LEFT:
			if not k.alt_pressed:
				return false
			ir_a(actual - 1)
		KEY_HOME:
			siguiente_pendiente()
		KEY_END:
			# Repite la demostración con el siguiente estímulo al que reacciona (si la pieza ya se gastó, F5 la repone y la repite).
			if demo_ultima != "":
				_demo_turno += 1
			_demo_cola = []
			demo_pasos_hechos = []          # una demostración propia se repite entera
			_demo_t = 0.05
			_demo_intentos = 0
		KEY_DELETE:
			demo_activa = not demo_activa
			if not demo_activa:
				_demo_t = -1.0
			_pintar()
		KEY_INSERT:
			inspector_activo = not inspector_activo
			_pintar()
		KEY_F5:
			reiniciar.call_deferred()          # diferido: recargar la escena dentro del reparto de la tecla dejaba este nodo sin árbol a media función
		KEY_ENTER, KEY_KP_ENTER:
			if k.ctrl_pressed or k.alt_pressed:
				return false
			abrir()
		_:
			return false
	return true


# ---------------------------------------------------------------------------------------------------------------------
#  Veredicto
# ---------------------------------------------------------------------------------------------------------------------

func abrir() -> bool:
	if _abierto or actual < 0:
		return false
	var id: String = String(piezas[actual]["id"])
	var r: Dictionary = revision.get(id, {})
	_cab.text = "%d / %d · %s" % [actual + 1, piezas.size(), String(piezas[actual]["titulo"])]
	_caja.text = String(r.get("comentario", ""))
	_decision = ""
	for b in _botones.values():
		(b as Button).button_pressed = false
	elegir(String(r.get("decision", "")))
	_mensaje.text = ""
	_caja.release_focus()
	_poner_captador_el_primero()
	get_tree().paused = true
	_raiz.visible = true
	_abierto = true
	return true


func elegir(decision: String) -> void:
	if not DECISIONES.has(decision):
		return
	_decision = decision
	for d in _botones:
		(_botones[d] as Button).button_pressed = d == decision
	_mensaje.text = ""


func poner_comentario(t: String) -> void:
	_caja.text = t


func guardar() -> bool:
	if not _abierto:
		return false
	if _decision == "":
		_mensaje.text = "Elige Aceptado, A cambiar o Rechazado."
		return false
	var comentario: String = _caja.text.strip_edges()
	if _decision == "cambiar" and comentario == "":
		_mensaje.text = "«A cambiar» necesita un comentario: qué hay que cambiar."
		return false
	var fecha: String = Time.get_datetime_string_from_system(false, true)
	# Se relee el archivo antes de escribir: el laboratorio de conceptos guarda en el mismo (clave `puzles`).
	var todo: Dictionary = {}
	if FileAccess.file_exists(ruta_revision):
		var r: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta_revision))
		if r is Dictionary:
			todo = r
	if not (todo.get("puzles") is Dictionary):
		todo["puzles"] = {}
	if not (todo.get("puzles_juego") is Dictionary):
		todo["puzles_juego"] = {}
	todo["tanda"] = "Elementos reactivos (muestrario medido)"
	todo["actualizado"] = fecha
	(todo["puzles_juego"] as Dictionary)[String(piezas[actual]["id"])] = {"decision": _decision, "comentario": comentario, "fecha": fecha, "origen": "muestrario jugable"}
	var fa: FileAccess = FileAccess.open(ruta_revision, FileAccess.WRITE)
	if fa == null:
		_mensaje.text = "No se pudo escribir %s" % ruta_revision
		return false
	fa.store_string(JSON.stringify(todo, " "))
	fa.close()
	revision = todo["puzles_juego"]
	var aceptada: bool = _decision == "aceptado"
	_cerrar()
	if aceptada and piezas.size() > 1:
		piezas.remove_at(actual)          # aceptada: sale de la lista y se pasa a la que ocupa su sitio
		aceptadas += 1
		ir_a(actual)
	_pintar()
	return true


func _cerrar() -> void:
	_abierto = false
	_raiz.visible = false
	get_tree().paused = false


# ---------------------------------------------------------------------------------------------------------------------
#  Pantalla
# ---------------------------------------------------------------------------------------------------------------------

func _construir() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 6
	add_child(capa)
	_panel = PanelContainer.new()
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.05, 0.04, 0.04, 0.78)
	fondo.set_corner_radius_all(6)
	fondo.set_content_margin_all(10)
	_panel.add_theme_stylebox_override("panel", fondo)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_panel)
	_hud = RichTextLabel.new()
	_hud.bbcode_enabled = true
	_hud.fit_content = true
	_hud.scroll_active = false
	_hud.custom_minimum_size = Vector2(430, 0)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_theme_font_size_override("normal_font_size", 14)
	_hud.add_theme_font_size_override("bold_font_size", 16)
	_hud.add_theme_color_override("default_color", CREMA)
	_panel.add_child(_hud)
	# Panel de veredicto
	var capa2 := CanvasLayer.new()
	capa2.layer = 20
	add_child(capa2)
	_raiz = ColorRect.new()
	(_raiz as ColorRect).color = Color(0, 0, 0, 0.45)
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.visible = false
	capa2.add_child(_raiz)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.add_child(centro)
	var marco := PanelContainer.new()
	var f2 := StyleBoxFlat.new()
	f2.bg_color = Color(0.13, 0.11, 0.09, 0.97)
	f2.set_corner_radius_all(8)
	f2.set_content_margin_all(18)
	marco.add_theme_stylebox_override("panel", f2)
	centro.add_child(marco)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.custom_minimum_size = Vector2(560, 0)
	marco.add_child(col)
	_cab = Label.new()
	_cab.add_theme_font_size_override("font_size", 19)
	_cab.add_theme_color_override("font_color", CREMA)
	col.add_child(_cab)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	col.add_child(fila)
	var grupo := ButtonGroup.new()
	var n: int = 1
	for d in DECISIONES:
		var b := Button.new()
		b.text = "%d · %s" % [n, DECISIONES[d]]
		b.toggle_mode = true
		b.button_group = grupo
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(elegir.bind(d))
		fila.add_child(b)
		_botones[d] = b
		n += 1
	_caja = TextEdit.new()
	_caja.placeholder_text = "Comentario (Tab para escribir; obligatorio en «A cambiar»)"
	_caja.custom_minimum_size = Vector2(0, 130)
	_caja.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	col.add_child(_caja)
	_mensaje = Label.new()
	_mensaje.add_theme_color_override("font_color", Color(0.95, 0.5, 0.4))
	col.add_child(_mensaje)
	var pie := Label.new()
	pie.text = "1 / 2 / 3 eligen · Tab = ir a / salir del comentario · Intro o Ctrl+Intro guarda · Esc cancela"
	pie.add_theme_color_override("font_color", Color(0.75, 0.7, 0.6))
	col.add_child(pie)
	var acciones := HBoxContainer.new()
	acciones.alignment = BoxContainer.ALIGNMENT_END
	acciones.add_theme_constant_override("separation", 8)
	col.add_child(acciones)
	var cancelar := Button.new()
	cancelar.text = "Cancelar"
	cancelar.focus_mode = Control.FOCUS_NONE
	cancelar.pressed.connect(_cerrar)
	acciones.add_child(cancelar)
	var boton_guardar := Button.new()
	boton_guardar.text = "Guardar"
	boton_guardar.focus_mode = Control.FOCUS_NONE
	boton_guardar.pressed.connect(guardar)
	acciones.add_child(boton_guardar)


func _pintar() -> void:
	if _hud == null or actual < 0 or piezas.is_empty():
		return
	var p: Dictionary = piezas[actual]
	var hechas: int = 0
	for q in piezas:
		hechas += int(decision_de(String(q["id"])) != "")
	var dec: String = decision_de(String(p["id"]))
	var t: String = "[b]REACTIVOS %d / %d[/b]   (a cambiar %d · aceptadas y quitadas %d)\n" % [actual + 1, piezas.size(), hechas, aceptadas]
	t += "[b]%s[/b]  %s %s\n" % [String(p["titulo"]), String(MARCAS.get(dec, "○")), String(DECISIONES.get(dec, "sin veredicto"))]
	var com: String = String((revision.get(String(p["id"]), {}) as Dictionary).get("comentario", ""))
	if com != "":
		t += "[i]%s[/i]\n" % com
	if String(p["probar"]) != "":
		t += "\n[color=#ffe9a8][b]Qué probar:[/b] %s[/color]\n" % String(p["probar"])
	if String(p["medido"]) != "":
		var medido: String = String(p["medido"])
		medido = "MEDIDO con una flecha, una E o un pulso:\n" + medido.substr(medido.find("\n") + 1)      # la primera línea de la ficha habla de las fotos del lab
		t += "\n[color=#c8b890]%s[/color]\n" % medido.replace("[", "(").replace("]", ")")
	# Con «Qué probar» sobra el aviso de la medida («No reacciona a nada de lo medido…»): la medida no conoce la demostración propia del sello.
	if String(p["propone"]) != "" and not (String(p["probar"]) != "" and String(p["propone"]).begins_with("No reacciona")):
		t += "\n[color=#e8c070]Claude: %s[/color]\n" % String(p["propone"])
	var lista: Array = estimulos_de(actual)
	var propia: Array = demo_propia(actual)
	if not demo_activa:
		t += "\n[color=#e8c070]Demostración automática apagada (Supr la enciende)[/color]"
	elif not propia.is_empty():
		var cuenta: Array = []
		for paso in propia:
			var nombre_paso: String = String(NOMBRE_PASO.get(String(paso).get_slice(":", 0), ""))
			if nombre_paso != "" and not cuenta.has(nombre_paso):
				cuenta.append(nombre_paso)
		lista = []          # la demostración propia no rota entre estímulos: Fin la repite entera
		t += "\n[color=#9fd27a]▶ %s: %s[/color][color=#a09880]  (Fin la repite)[/color]" % [
			"Hecho solo" if _demo_cola.is_empty() and not demo_pasos_hechos.is_empty() else "Se hace solo", ", ".join(cuenta)]
	elif lista.is_empty():
		t += "\n[color=#e8c070]Sin demostración: no reacciona a nada de lo medido[/color]"
	elif demo_ultima != "":
		t += "\n[color=#9fd27a]▶ Lanzado solo: %s[/color]" % String(NOMBRE_ESTIMULO[demo_ultima])
	else:
		t += "\n[color=#9fd27a]▶ Se lanza solo: %s[/color]" % String(NOMBRE_ESTIMULO[lista[_demo_turno % lista.size()]])
	if lista.size() > 1:
		var nombres: Array = []
		for e in lista:
			nombres.append(String(NOMBRE_ESTIMULO[e]))
		t += "[color=#a09880]  (Fin = el siguiente de: %s)[/color]" % ", ".join(nombres)
	if inspector_activo:
		t += "\n\n[color=#9ec8e8][b]INSPECTOR[/b] (Insert lo quita)\n%s[/color]" % texto_inspector(actual).replace("[", "(").replace("]", ")")
	t += "\n[color=#a09880]Libro: %s · E usar · Insert inspector[/color]" % _texto_libro()
	t += "\n[color=#a09880]AvPág/RePág (o Alt+→ / Alt+←) pieza · Inicio siguiente sin veredicto\nF5 reponer la pieza y repetir · Fin repetir · Supr sin demostración\nIntro veredicto[/color]"
	_hud.text = t
	var vp: Vector2 = get_viewport().get_visible_rect().size
	_panel.reset_size()
	_panel.position = Vector2(vp.x - _panel.size.x - 16.0, 90.0)


## RF01: el `Reactivo3D` del sello `i` (el más cercano a su casilla objetivo, a menos de una casilla y media), o null si la pieza es de otra clase.
func reactivo_de(i: int) -> Reactivo3D:
	if i < 0 or i >= piezas.size() or get_parent() == null:
		return null
	var centro: Vector3 = Terreno3D.centro_de((piezas[i] as Dictionary)["obj"] as Vector2i, 0.0)
	var mejor: Reactivo3D = null
	var d_mejor: float = Terreno3D.casilla * 1.5
	for n in get_parent().find_children("*", "Reactivo3D", true, false):
		var r: Reactivo3D = n as Reactivo3D
		if r == null or r.is_queued_for_deletion():
			continue
		var d: Vector3 = r.global_position - centro
		d.y = 0.0
		if d.length() < d_mejor:
			d_mejor = d.length()
			mejor = r
	return mejor


## RF01: lo que el inspector dice de la pieza `i`, con lo que pasaría con fuego, agua y tierra.
func texto_inspector(i: int) -> String:
	var r: Reactivo3D = reactivo_de(i)
	if r == null:
		return "Esta pieza tiene código propio: no usa papeles ni material."
	var lineas: PackedStringArray = r.inspeccion_texto(RUNAS_INSPECTOR[0]).split("\n")
	for k in range(1, RUNAS_INSPECTOR.size()):
		var otras: PackedStringArray = r.inspeccion_texto(RUNAS_INSPECTOR[k]).split("\n")
		lineas.append(otras[otras.size() - 1])
	return "\n".join(lineas)


func _jugador() -> Node3D:
	var lz: Node = get_tree().get_first_node_in_group("spellcaster") if is_inside_tree() else null
	return lz.get("jugador") as Node3D if lz != null and lz.get("jugador") != null else null
