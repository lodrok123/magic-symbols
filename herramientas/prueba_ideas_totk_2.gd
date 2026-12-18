extends SceneTree
## 15/12/2026: segunda tanda de ideas de TOTK aceptadas por Pablo en el chat («ok aceptado»): setas que rebrotan con riego, la tinaja que al verter apaga
## y moja, la comida suelta que se asa junto al fuego y el tronco talado que flota. (El enjambre contra enemigos y la tinaja que moja a un goblin se
## prueban con goblins de verdad en prueba_senuelos.gd.) Sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_ideas_totk_2.gd

const TIERRA := preload("res://nucleo/earth_rune.tres")
const FUEGO := preload("res://nucleo/fire_rune.tres")
const AGUA := preload("res://nucleo/water_rune.tres")
const C_AGUA := Vector2i(30, 20)

var _fallos: int = 0
var _fx: Vfx3D = null
var _mundo: Node3D = null
var _x: int = 2


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _celda() -> Vector2i:
	_x += 5
	return Vector2i(_x, 10)


func _s(seg: float) -> void:
	for i in range(int(seg * 30.0)):
		await process_frame


func _reactivo(tipo: String, c: Vector2i, visual: Node3D = null) -> Reactivo3D:
	var r := Reactivo3D.new()
	var vis: Node3D = visual if visual != null else Node3D.new()
	r.add_child(vis)
	r.preparar(tipo, c, "", _fx, vis)
	r.position = Terreno3D.centro_de(c, 0.0)
	_mundo.add_child(r)
	return r


func _arbol(nombre: String, c: Vector2i) -> ArbolTalable3D:
	var ar := ArbolTalable3D.new()
	ar.name = nombre
	ar.nivel = "ideas2"
	var vis := Node3D.new()
	ar.add_child(vis)
	ar.preparar("arbol", c, "", _fx, vis)
	ar.position = Terreno3D.centro_de(c, 0.0)
	_mundo.add_child(ar)
	Terreno3D.bloquear_celda(c)
	return ar


func _initialize() -> void:
	await process_frame
	_fx = Vfx3D.new()
	root.add_child(_fx)
	_mundo = Node3D.new()
	root.add_child(_mundo)
	var filas: PackedStringArray = []
	for y in range(80):
		var f: String = "................................................................................"
		if y == C_AGUA.y:
			f = f.substr(0, C_AGUA.x) + "~" + f.substr(C_AGUA.x + 1)
		filas.append(f)
	Terreno3D.mapa = filas
	Terreno3D.datos_propios = true
	Terreno3D.fuente = Terreno3D.FuenteCasillas.new()
	Terreno3D.estados.limpiar()
	Flags.nuevo()
	Estado.nuevo()

	# ------------------------------------------------------------ 1 · setas que rebrotan con riego
	var se := Recolectable3D.new()
	se.riego = 2.0
	se.preparar(_celda(), "", 0.0, null)
	_mundo.add_child(se)
	await process_frame
	_ok("1 seta con riego: en el suelo, el agua hace lo de siempre (la transforma), no la riega", se.spell_reacts(AGUA) and not se.regar())
	_ok("1 se recoge y da su seta", se.recoger() and se.recogido_ya and Estado.i().cuenta("seta") == 1)
	_ok("1 recogida queda viva: acepta agua y nada más", se.spell_reacts(AGUA) and not se.spell_reacts(FUEGO) and not se.spell_reacts(TIERRA) and se.collision_layer != 0)
	await _s(3.0)
	_ok("1 sin regar no vuelve sola", se.recogido_ya and not se.regada)
	se.on_spell_hit(AGUA)
	_ok("1 el agua la riega una vez", se.regada and se.riegos == 1 and not se.spell_reacts(AGUA))
	await _s(1.0)
	_ok("1 al segundo aún no ha vuelto", se.recogido_ya)
	await _s(1.6)
	_ok("1 a los 2 s vuelve a salir y se puede coger otra vez", not se.recogido_ya and not se.regada and se.recoger() and Estado.i().cuenta("seta") == 2, "setas %d" % Estado.i().cuenta("seta"))
	var se2 := Recolectable3D.new()
	se2.preparar(_celda(), "", 0.0, null)
	_mundo.add_child(se2)
	await process_frame
	se2.recoger()
	_ok("1 sin riego= la seta recogida no acepta agua (contrato anterior)", se2.recogido_ya and not se2.spell_reacts(AGUA) and se2.collision_layer == 0)

	# ------------------------------------------------------------ 2 · la tinaja que vuelca apaga y moja al verter
	var ct: Vector2i = _celda()
	var vt := Node3D.new()
	vt.name = "tinaja_ruina"
	var ti: Reactivo3D = _reactivo("surtidor", ct, vt)
	var br: Reactivo3D = _reactivo("brasero", ct + Vector2i(1, 0))
	await process_frame
	ti.fijar_lado()
	ti.vuelca = true
	br.on_spell_hit(FUEGO)
	await _s(0.3)
	_ok("2 hay un brasero encendido en la casilla a la que mira la tinaja", ti.lado == "e" and br.is_lit, ti.lado)
	ti.on_spell_hit(AGUA)
	await _s(8.0)
	_ok("2 al verter apaga el brasero y deja la casilla mojada", ti.usado and not br.is_lit and ti.apagados == 1 and Terreno3D.estados.tiene(ct + Vector2i(1, 0), EstadosSuelo3D.MOJADA),
		"usado %s · encendido %s · apagados %d" % [ti.usado, br.is_lit, ti.apagados])
	var ct2: Vector2i = _celda()
	var vt2 := Node3D.new()
	vt2.name = "tinaja_ruina"
	var ti2: Reactivo3D = _reactivo("surtidor", ct2, vt2)
	var br2: Reactivo3D = _reactivo("brasero", ct2 + Vector2i(1, 0))
	await process_frame
	br2.on_spell_hit(FUEGO)
	await _s(0.3)
	ti2.on_spell_hit(AGUA)
	await _s(8.0)
	_ok("2 la tinaja normal (sin vuelca=si) no apaga nada: contrato anterior", ti2.usado and br2.is_lit and ti2.apagados == 0)

	# ------------------------------------------------------------ 3 · la comida suelta se asa junto al fuego
	_ok("3 tabla: seta → seta asada, huevo → huevo asado, pluma → nada", BotinObjeto3D.asado_de("seta") == "seta_asada" and BotinObjeto3D.asado_de("huevo") == "huevo_asado"
		and BotinObjeto3D.asado_de("pluma") == "" and BotinObjeto3D.asado_de("seta_asada") == "")
	var cf: Vector2i = _celda()
	Terreno3D.estados.poner(cf, EstadosSuelo3D.QUEMADA, true, 1.0, 30.0)
	Combate3D.olvidar_fuego()
	var b1: BotinObjeto3D = BotinObjeto3D.soltar(_mundo, null, "seta", 2, Terreno3D.centro_de(cf + Vector2i(1, 0), 0.0) - Vector3(0.0, 0.0, 0.4))
	var b2: BotinObjeto3D = BotinObjeto3D.soltar(_mundo, null, "pluma", 1, Terreno3D.centro_de(cf + Vector2i(-1, 0), 0.0) - Vector3(0.0, 0.0, 0.4))
	var b3: BotinObjeto3D = BotinObjeto3D.soltar(_mundo, null, "seta", 1, Terreno3D.centro_de(cf + Vector2i(4, 3), 0.0) - Vector3(0.0, 0.0, 0.4))
	await _s(1.5)
	_ok("3 al segundo y medio aún está cruda", b1.objeto == "seta" and not b1.asado)
	await _s(3.0)
	_ok("3 pegada al fuego unos 2,5 s: las dos setas pasan a asadas", b1.objeto == "seta_asada" and b1.asado and b1.cantidad == 2, b1.objeto)
	_ok("3 la pluma junto al fuego y la seta lejos del fuego siguen igual", b2.objeto == "pluma" and not b2.asado and b3.objeto == "seta" and not b3.asado)
	await _s(4.0)
	_ok("3 una pieza se asa una sola vez", b1.objeto == "seta_asada")

	# ------------------------------------------------------------ 4 · el tronco talado que cae al agua flota
	var ar: ArbolTalable3D = _arbol("flota", C_AGUA + Vector2i(-1, 0))
	await process_frame
	_ok("4 hacia el sur (tierra) no elige el agua; hacia el este (agua) sí", ar.casilla_de_caida(Vector3(0, 0, 1)) == C_AGUA + Vector2i(-1, 1) and ar.casilla_de_caida(Vector3(1, 0, 0)) == C_AGUA
		and ar.casilla_de_caida() != C_AGUA)
	for i in range(3):
		ar.on_spell_hit(TIERRA, Vector3(1, 0, 0))
	_ok("4 talado hacia el agua: el tronco flota y la casilla pasa a ser paso", ar.esta_talado and ar.flota and ar.pasos_tendidos == 1 and ar.celda_tronco == C_AGUA
		and not Terreno3D.es_agua(C_AGUA) and ar.tronco == null, "flota %s · agua %s" % [ar.flota, Terreno3D.es_agua(C_AGUA)])
	_ok("4 flotando no arde, así que su tocón no se riega", not ar.puede_regarse() and not ar.spell_reacts(AGUA))
	await _s(1.5)
	var flot: Node3D = _mundo.get_node_or_null("flota_tronco_flotante") as Node3D
	_ok("4 el tronco está en el agua, a la vista y por debajo de la orilla", flot != null and flot.visible and flot.position.y < Terreno3D.y_pies(C_AGUA + Vector2i(-1, 0)),
		str(flot.position) if flot != null else "sin nodo")
	# recarga: el mapa vuelve a tener agua y el árbol, con su bandera, vuelve a tender el paso sin contar una tala nueva
	_mundo.remove_child(ar)
	ar.free()
	if flot != null:
		flot.free()
	Terreno3D.poner_letra(C_AGUA, "~")
	var ar_b: ArbolTalable3D = _arbol("flota", C_AGUA + Vector2i(-1, 0))
	await _s(0.2)
	_ok("4 al recargar sigue flotando y el paso está tendido, sin tala nueva", ar_b.esta_talado and ar_b.flota and ar_b.pasos_tendidos == 0 and ar_b.talas == 0 and not Terreno3D.es_agua(C_AGUA))

	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
