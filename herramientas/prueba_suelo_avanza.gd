extends "res://herramientas/escenario_base.gd"
## 31/12/2026 · EL SUELO QUE AVANZA (magia/suelo_avanza.gd, `GlifoSuelo.SUELO_AVANZA`), en las salas nuevas de PtHechizos; lo del agua, en el Bosque.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_suelo_avanza.gd

const ESCENA: String = "res://escenas/PruebaPtHechizos.tscn"
const Casillas = preload("res://presentacion/ui/casillas_hechizo.gd")
const RUTA: String = "user://prueba_suelo_avanza.json"
const NORTE := Vector3(0, 0, -1)
const SUR := Vector3(0, 0, 1)
const ESTE := Vector3(1, 0, 0)
const OESTE := Vector3(-1, 0, 0)
const YO := Vector2i(9, 139)          ## sala «el suelo avanza»: vacía salvo su goblin en (9,135)
const AL_BORDE := Vector2i(9, 171)    ## sala de la losa: sima en y 168..170

var rev: Node = null


func _h(archivo: String, glifos: Dictionary = {"suelo": 1, "flecha": 1}) -> Hechizo:
	return Hechizo.construir(load("res://nucleo/%s_rune.tres" % archivo) as RuneData, glifos)


func _lanzar(h: Hechizo, desde: Vector2i, dir: Vector3) -> int:
	colocar_jugador(desde)
	await avanzar(2)
	return lanzador.lanzar_hechizo(h, jugador.position, dir)


func _trampas() -> Array:
	return lanzador.suelos_vivos().filter(func(s: Variant) -> bool: return (s as GlifoSuelo).caso == GlifoSuelo.Caso.TRAMPA)


func _celdas(caso: int = GlifoSuelo.Caso.TRAMPA) -> Array:
	var r: Array = lanzador.suelos_vivos().filter(func(s: Variant) -> bool: return (s as GlifoSuelo).caso == caso).map(func(s: Variant) -> Vector2i: return (s as GlifoSuelo).celda)
	r.sort()
	return r


func _losas() -> Array:
	var r: Array = Terreno3D.plataformas_tierra.keys()
	r.sort()
	return r


func _orden(l: Array) -> Array:
	var r: Array = l.duplicate()
	r.sort()
	return r


func _en_marcha() -> int:
	return lanzador._avances.size()


## Espera a que no quede nada en marcha (tope 8 s).
func _parar() -> void:
	var t: float = 0.0
	while (_en_marcha() > 0 or not lanzador._tramos.is_empty()) and t < 8.0:
		await avanzar_s(0.1)
		t += 0.1
	await avanzar_s(0.2)


func _limpiar() -> void:
	lanzador.retirar_avances()
	for s in lanzador.suelos_vivos():
		(s as GlifoSuelo).retirar("prueba")
	for e in lanzador._plataformas_tierra:
		(e as Dictionary)["resta"] = 0.0
	colocar_jugador(YO)
	await avanzar_s(1.6)


func _goblin(c: Vector2i) -> Array:
	var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	var modelo: Pj3D = maqueta.call("_personaje", ["goblin_warrior_chibi"], p)
	var g: Combate3D = Combate3D.equipar(modelo, maqueta, jugador as Jugador3D, lanzador)
	g.quieto = true
	g.position = p
	g.casa = p
	g.health = 100000.0
	g.vida_max = 100000.0
	await avanzar(2)
	g.position = p
	return [g, modelo]


func _quitar(par: Array) -> void:
	(par[0] as Node).queue_free()
	(par[1] as Node).queue_free()
	await avanzar(2)


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	Engine.set_meta("lab_sin_raton", true)
	Engine.set_meta("revision_solo", "suelo_avanza,suelo_ola,suelo_gira,losa_avanza")
	var guion: GDScript = load("res://escenas/revision_hechizos.gd")
	guion.set("ruta_de_prueba", RUTA)
	var antes_interruptor: bool = GlifoSuelo.SUELO_AVANZA
	_ok("0 el interruptor viene encendido de serie", antes_interruptor)
	await cargar(ESCENA)
	if lanzador == null:
		return
	rev = maqueta.get_node_or_null("RevisionHechizos")
	var n: int = 0
	while not rev._listo and n < 3000:
		await process_frame
		n += 1
	await avanzar_s(1.0)
	GlifoSuelo.SUELO_AVANZA = true
	# El goblin de la primera sala estorba a las pruebas sueltas: fuera.
	var fijo: Combate3D = rev._nodo_pieza("avanza_goblin")
	if fijo != null:
		fijo.queue_free()
	await avanzar(3)

	_alcances()
	await _apagado()
	await _clasificacion_y_quietas()
	await _avance()
	await _paradas()
	await _ola()
	await _enemigo()
	await _brasero()
	await _rebote()
	await _buscar()
	await _con_posicion()
	await _losa_finales()
	await _losa_resto()
	await _tope()
	_libro()
	await _agua_y_salida()
	GlifoSuelo.SUELO_AVANZA = antes_interruptor
	Engine.remove_meta("revision_solo")


func _alcances() -> void:
	var v: Array = []
	for g in [{"suelo": 1, "flecha": 1}, {"suelo": 1, "flecha": 2}, {"suelo": 1, "flecha": 3}, {"suelo": 1, "flecha": 1, "rebote": 1}, {"suelo": 1, "flecha": 1, "rebote": 2}]:
		var h: Hechizo = _h("fire", g)
		v.append([h.distancia_max, SueloAvanza.alcance(h)])
	print("MEDIDA [distancia_max, alcance] flecha x1, x2, x3, +1 rebote, +2 rebotes: ", v)
	_ok("A alcance = el de la flecha (4, 5, 6; rebote suma 1)", v.map(func(p: Array) -> int: return p[1]) == [4, 5, 6, 5, 6], str(v))


func _apagado() -> void:
	# Aquí se mira la regla ANTIGUA entera: sin suelo que avanza y sin la fila de la raya (`FILA_CON_RAYA`, de serie desde el 31/12).
	GlifoSuelo.SUELO_AVANZA = false
	var fila_antes: bool = GlifoSuelo.FILA_CON_RAYA
	GlifoSuelo.FILA_CON_RAYA = false
	var f: Hechizo = _h("fire")
	var t: Hechizo = _h("earth")
	_ok("B1 apagado: fuego+suelo+flecha es el reguero quieto y tierra el tramo", GlifoSuelo.es_reguero(f) and GlifoSuelo.es_tramo(t) and not GlifoSuelo.es_avance(f) and not GlifoSuelo.es_avance(t))
	_ok("B2 apagado: la raya sin flecha no hace fila ni tramo", not GlifoSuelo.es_fila(_h("fire", {"suelo": 1, "linea_x": 1})) and not GlifoSuelo.es_fila(_h("earth", {"suelo": 1, "linea_x": 1})) and not GlifoSuelo.es_de_traves(_h("fire", {"suelo": 1, "linea_z": 1})))
	var n: int = await _lanzar(f, YO, NORTE)
	await avanzar_s(0.8)
	_ok("B3 apagado: el reguero de siempre, sin nada en marcha", n == 2 and _en_marcha() == 0 and _celdas() == _orden([YO + Vector2i(0, -1), YO + Vector2i(0, -2)]), "%d %s" % [n, _celdas()])
	await _limpiar()
	_ok("B4 apagado: las notas de siempre", Lanzador3D.notas_de(f).has("Reguero: 2 casillas hacia donde apuntas"), str(Lanzador3D.notas_de(f)))
	GlifoSuelo.SUELO_AVANZA = true
	GlifoSuelo.FILA_CON_RAYA = fila_antes


func _clasificacion_y_quietas() -> void:
	var f: Hechizo = _h("fire")
	var t: Hechizo = _h("earth")
	_ok("C1 con la flecha: avanza y no es tramo, reguero ni fila", GlifoSuelo.es_avance(f) and GlifoSuelo.es_avance(t) and not GlifoSuelo.es_fila(f) and not GlifoSuelo.es_fila(t))
	var esc: Hechizo = _h("earth", {"suelo": 1, "flecha": 1, "altura": 1})
	_ok("C2 la escalera sigue siendo tramo; el hielo y el suelo solo no avanzan", GlifoSuelo.es_escalera(esc) and GlifoSuelo.es_tramo(esc) and not GlifoSuelo.es_avance(esc)
		and not GlifoSuelo.es_avance(_h("ice")) and not GlifoSuelo.es_avance(_h("fire", {"suelo": 1})) and not GlifoSuelo.es_avance(_h("fire", {"suelo": 1, "posicion": 1})))
	_ok("C3 tierra+suelo+raya+altura sin flecha no es escalera", not GlifoSuelo.es_escalera(_h("earth", {"suelo": 1, "linea_x": 1, "altura": 1})))
	for caso in [["fire", {"suelo": 1, "linea_x": 1}, 3], ["water", {"suelo": 1, "linea_x": 2}, 4], ["fire", {"suelo": 1, "linea_x": 9}, 5]]:
		await _lanzar(_h(caso[0], caso[1]), YO, NORTE)
		await _parar()
		var quiere: Array = range(1, int(caso[2]) + 1).map(func(i: int) -> Vector2i: return YO + Vector2i(0, -i))
		_ok("C4 %s suelo+haz: fila quieta de %d hacia delante" % [caso[0], caso[2]], _celdas() == _orden(quiere) and _en_marcha() == 0, str(_celdas()))
		await _limpiar()
	await _lanzar(_h("fire", {"suelo": 1, "linea_z": 1}), YO, NORTE)
	await _parar()
	_ok("C5 fuego suelo+muro: fila quieta de través delante", _celdas() == [Vector2i(8, 138), Vector2i(9, 138), Vector2i(10, 138)], str(_celdas()))
	await _limpiar()
	await _lanzar(_h("earth", {"suelo": 1, "linea_x": 1}), YO, NORTE)
	await _parar()
	_ok("C6 tierra suelo+haz: tramo quieto de 3 hacia delante", _celdas(GlifoSuelo.Caso.CAPA_TIERRA) == _orden([Vector2i(9, 138), Vector2i(9, 137), Vector2i(9, 136)]) and _en_marcha() == 0, str(_celdas(GlifoSuelo.Caso.CAPA_TIERRA)))
	await _limpiar()
	await _lanzar(_h("earth", {"suelo": 1, "linea_z": 1}), YO, NORTE)
	await _parar()
	_ok("C7 tierra suelo+muro en firme: capa de través delante", _celdas(GlifoSuelo.Caso.CAPA_TIERRA) == [Vector2i(8, 138), Vector2i(9, 138), Vector2i(10, 138)], str(_celdas(GlifoSuelo.Caso.CAPA_TIERRA)))
	await _limpiar()
	await _lanzar(_h("earth", {"suelo": 1, "linea_z": 1}), AL_BORDE, NORTE)
	await _parar()
	await avanzar_s(0.5)          # la última losa del tramo tarda en asomar
	_ok("C8 tierra suelo+muro sobre la sima: tres losas de través", _losas() == [Vector2i(8, 170), Vector2i(9, 170), Vector2i(10, 170)], str(_losas()))
	await _limpiar()
	Terreno3D.bloquear_celda(Vector2i(8, 138))
	await _lanzar(_h("earth", {"suelo": 1, "linea_z": 2}), YO, NORTE)
	await _parar()
	_ok("C9 de través (4), una roca corta solo ese lado", _celdas(GlifoSuelo.Caso.CAPA_TIERRA) == [Vector2i(9, 138), Vector2i(10, 138), Vector2i(11, 138)], str(_celdas(GlifoSuelo.Caso.CAPA_TIERRA)))
	Terreno3D.liberar_celda(Vector2i(8, 138))
	await _limpiar()


func _avance() -> void:
	var n: int = await _lanzar(_h("fire"), YO, NORTE)
	_ok("D1 al lanzar: una pieza en marcha y ninguna trampa todavía", n == 1 and _en_marcha() == 1 and _trampas().is_empty(), "%d %d" % [n, _en_marcha()])
	await avanzar_s(0.6)
	var a: SueloAvanza = lanzador._avances[0] if _en_marcha() == 1 else null
	var nodo: Node3D = a.carriles[0].piezas[0]["nodo"] if a != null else null
	var z1: float = nodo.global_position.z if nodo != null else 0.0
	await avanzar(1)
	var paso_u: float = absf(nodo.global_position.z - z1) if nodo != null else 0.0
	_ok("D2 se mueve de forma continua (menos de media casilla por fotograma, y algo)", paso_u > 0.01 and paso_u < Terreno3D.casilla * 0.5, "%.3f u" % paso_u)
	await _parar()
	var meta: Vector2i = YO + Vector2i(0, -4)
	_ok("D3 recorre 4 casillas y se queda como una trampa", _celdas() == [meta] and _en_marcha() == 0, str(_celdas()))
	_ok("D4 la trampa lleva el mismo dibujo que venía andando", not _trampas().is_empty() and (_trampas()[0] as GlifoSuelo)._vfx == nodo and is_instance_valid(nodo))
	_ok("D5 el fuego no se queda pegado por el camino", _celdas().size() == 1)
	await _limpiar()
	await _lanzar(_h("water"), YO, NORTE)
	await _parar()
	var mojadas: Array = [1, 2, 3].filter(func(i: int) -> bool: return Terreno3D.estados.tiene(YO + Vector2i(0, -i), EstadosSuelo3D.MOJADA))
	var charcos: Array = Pulso3D.charcos.keys()
	_ok("D6 el agua moja lo que pisa, sin charco de Pulso salvo donde se queda", mojadas.size() == 3 and charcos == [YO + Vector2i(0, -4)], "mojadas %s, charcos %s" % [mojadas, charcos])
	await _limpiar()
	n = await _lanzar(_h("fire", {"suelo": 1, "flecha": 1, "linea_x": 1}), YO, NORTE)
	await _parar()
	_ok("D7 con Haz avanza la fila entera en columna", n == 3 and _celdas() == _orden([Vector2i(9, 135), Vector2i(9, 136), Vector2i(9, 137)]), "%d %s" % [n, _celdas()])
	var grupos: Array = _trampas().map(func(s: GlifoSuelo) -> int: return s.grupo)
	_ok("D8 cuentan como UN suelo", lanzador._suelos_contados() == 1, str(grupos))
	await _limpiar()
	await _lanzar(_h("fire", {"suelo": 1, "flecha": 2}), YO, NORTE)
	await _parar()
	_ok("D9 con dos flechas llega a 5", _celdas() == [YO + Vector2i(0, -5)], str(_celdas()))
	await _limpiar()


func _motivos() -> Array:
	return eventos("suelo_avanza_para").map(func(e: Dictionary) -> String: return String(e.get("motivo", "")))


func _paradas() -> void:
	await _lanzar(_h("fire"), Vector2i(4, 139), OESTE)
	await _parar()
	_ok("E1 pared / borde: se queda pegada", _celdas() == [Vector2i(2, 139)] and _motivos().back() == "la casilla está ocupada", "%s %s" % [_celdas(), _motivos().back()])
	await _limpiar()
	var h: Hechizo = _h("fire")
	colocar_jugador(Vector2i(2, 139))
	var tinta: float = lanzador.tinta.actual
	_ok("E2 pegada a la pared se rechaza antes de cobrar", GlifoSuelo.rechazo(lanzador, h, jugador.position, OESTE) != "" and lanzador.lanzar_hechizo(h, jugador.position, OESTE) == 0
		and _en_marcha() == 0 and lanzador.tinta.actual == tinta)
	await _lanzar(h, Vector2i(9, 173), NORTE)
	await _parar()
	_ok("E3 vacío: se queda en la orilla", _celdas() == [Vector2i(9, 171)] and _motivos().back() == "no hay suelo", "%s %s" % [_celdas(), _motivos().back()])
	await _limpiar()
	await _lanzar(h, Vector2i(9, 161), NORTE)
	await _parar()
	_ok("E4 altura: se queda ante el muro", _celdas() == [Vector2i(9, 159)], "%s %s" % [_celdas(), _motivos().back()])
	await _limpiar()
	Terreno3D.bloquear_celda(Vector2i(9, 137))
	await _lanzar(h, YO, NORTE)
	await _parar()
	_ok("E5 casilla ocupada", _celdas() == [Vector2i(9, 138)] and _motivos().back() == "la casilla está ocupada", str(_celdas()))
	Terreno3D.liberar_celda(Vector2i(9, 137))
	await _limpiar()
	colocar_jugador(YO)
	var puesta: Vector2i = Vector2i(9, 137)
	lanzador.lanzar_hechizo(_h("earth", {"suelo": 1, "posicion": 1}), Terreno3D.centro_de(puesta, Terreno3D.y_pies(puesta)), NORTE)
	await avanzar_s(1.0)
	await _lanzar(h, YO, NORTE)
	await _parar()
	_ok("E6 plataforma: se queda antes", _celdas() == [Vector2i(9, 138)], "%s %s" % [_celdas(), _motivos().back()])
	await _limpiar()


func _ola() -> void:
	var n: int = await _lanzar(_h("fire", {"suelo": 1, "flecha": 1, "linea_z": 1}), YO, NORTE)
	await _parar()
	_ok("F1 con Muro avanza una ola de 3 de ancho", n == 3 and _celdas() == [Vector2i(8, 135), Vector2i(9, 135), Vector2i(10, 135)], "%d %s" % [n, _celdas()])
	await _limpiar()
	Terreno3D.bloquear_celda(Vector2i(8, 137))
	await _lanzar(_h("fire", {"suelo": 1, "flecha": 1, "linea_z": 1}), YO, NORTE)
	await _parar()
	_ok("F2 la ola se rompe contra una roca y sigue por los demás carriles", _celdas() == [Vector2i(8, 138), Vector2i(9, 135), Vector2i(10, 135)], str(_celdas()))
	Terreno3D.liberar_celda(Vector2i(8, 137))
	await _limpiar()


func _enemigo() -> void:
	var par: Array = await _goblin(Vector2i(10, 137))
	var g: Combate3D = par[0]
	var saltos: int = eventos("suelo_trampa").size()
	await _lanzar(_h("fire", {"suelo": 1, "flecha": 1, "linea_z": 1}), YO, NORTE)
	await _parar()
	_ok("G1 el enemigo hace saltar solo su pieza; las otras siguen", eventos("suelo_trampa").size() == saltos + 1 and _celdas() == [Vector2i(8, 135), Vector2i(9, 135)] and g.health < 100000.0,
		"saltos %d, %s, vida %.0f" % [eventos("suelo_trampa").size() - saltos, _celdas(), g.health])
	await _quitar(par)
	await _limpiar()


func _brasero() -> void:
	var b: Reactivo3D = rev._pieza_nodo("gira_brasero") as Reactivo3D
	_ok("H0 el brasero está apagado", b != null and not b.is_lit)
	await _lanzar(_h("fire"), Vector2i(9, 161), ESTE)
	await _parar()
	_ok("H1 el fuego que avanza enciende el brasero", b.is_lit and _motivos().back() == "objeto", "%s %s" % [b.is_lit, _motivos().back()])
	_ok("H2 …y no deja trampa al otro lado", _celdas().is_empty(), str(_celdas()))
	b.apagar_llama()
	await _limpiar()
	var rebotes: int = eventos("suelo_avanza_rebota").size()
	await _lanzar(_h("fire", {"suelo": 1, "flecha": 1, "rebote": 1}), Vector2i(9, 161), ESTE)
	await _parar()
	_ok("H3 con Rebote también golpea el brasero y ahí acaba", b.is_lit and eventos("suelo_avanza_rebota").size() == rebotes, str(_motivos().back()))
	b.apagar_llama()
	await _limpiar()


func _rebote() -> void:
	var rebotes: int = eventos("suelo_avanza_rebota").size()
	await _lanzar(_h("fire", {"suelo": 1, "flecha": 1, "rebote": 1}), Vector2i(9, 161), NORTE)
	await _parar()
	_ok("I1 rebota en el muro y vuelve por donde venía", eventos("suelo_avanza_rebota").size() == rebotes + 1 and _celdas() == [Vector2i(9, 162)], str(_celdas()))
	await _limpiar()
	rebotes = eventos("suelo_avanza_rebota").size()
	await _lanzar(_h("fire", {"suelo": 1, "flecha": 1, "rebote": 1}), Vector2i(9, 173), NORTE)
	await _parar()
	_ok("I2 en el vacío no rebota", eventos("suelo_avanza_rebota").size() == rebotes and _celdas() == [Vector2i(9, 171)], str(_celdas()))
	await _limpiar()


func _buscar() -> void:
	var g: Combate3D = rev._nodo_pieza("gira_goblin")
	for caso in ["fire", "water"]:
		g.health = g.vida_max
		var giros: int = eventos("suelo_avanza_gira").size()
		var vida: float = g.health
		await _lanzar(_h(caso, {"suelo": 1, "flecha": 1, "buscar": 1}), Vector2i(9, 161), NORTE)
		await _parar()
		await avanzar_s(0.5)
		_ok("J %s: Buscar gira hasta el goblin" % caso, eventos("suelo_avanza_gira").size() > giros and g.health < vida, "giros %d, vida %.1f → %.1f, %s" % [eventos("suelo_avanza_gira").size() - giros, vida, g.health, _celdas()])
		await _limpiar()
	var antes: int = eventos("suelo_avanza_gira").size()
	await _lanzar(_h("earth", {"suelo": 1, "flecha": 1, "buscar": 1}), Vector2i(9, 161), NORTE)
	await _parar()
	_ok("J3 la tierra no busca", eventos("suelo_avanza_gira").size() == antes)
	await _limpiar()
	g.health = g.vida_max


func _con_posicion() -> void:
	colocar_jugador(YO)
	var c0: Vector2i = YO + Vector2i(3, -1)
	lanzador.lanzar_hechizo(_h("fire", {"suelo": 1, "flecha": 1, "posicion": 1}), Terreno3D.centro_de(c0, Terreno3D.y_pies(c0)), NORTE)
	await _parar()
	_ok("K con Posición el avance empieza en la casilla apuntada", _celdas() == [c0 + Vector2i(0, -4)], str(_celdas()))
	await _limpiar()


func _sin_restos(nombre: String) -> void:
	lanzador.retirar_avances()
	for e in lanzador._plataformas_tierra:
		(e as Dictionary)["resta"] = 0.0
	colocar_jugador(YO)
	await avanzar_s(0.8)
	_ok(nombre + ": sin restos en plataformas_tierra", Terreno3D.plataformas_tierra.is_empty() and SueloAvanza._marcas.is_empty(), "%s %s" % [_losas(), SueloAvanza._marcas.keys()])


func _losa_finales() -> void:
	var t: Hechizo = _h("earth")
	# 1 · cruza y llega a firme
	var n: int = await _lanzar(t, AL_BORDE, NORTE)
	await avanzar_s(0.9)
	_ok("L1 a mitad de camino va encima de la losa, sobre la sima", n == 1 and celda_jugador().y in [168, 169, 170] and Terreno3D.plataformas_tierra.has(celda_jugador()), "%s %s" % [celda_jugador(), _losas()])
	await _parar()
	await avanzar_s(0.5)
	_ok("L2 llega al otro lado, se para y se deshace", celda_jugador() == Vector2i(9, 167) and _losas().is_empty() and _celdas(GlifoSuelo.Caso.CAPA_TIERRA).is_empty(), "%s %s" % [celda_jugador(), _losas()])
	await _sin_restos("L3 (llega)")
	# 2 · el alcance se acaba sobre el vacío
	await _lanzar(t, Vector2i(9, 172), NORTE)
	await _parar()
	await avanzar_s(0.5)
	_ok("L4 el alcance se acaba sobre la sima: queda una losa normal y sigue encima", _en_marcha() == 0 and celda_jugador() == Vector2i(9, 168) and _losas() == [Vector2i(9, 168)] and jugador.position.y > -0.1,
		"%s %s y=%.2f" % [celda_jugador(), _losas(), jugador.position.y])
	await _sin_restos("L5 (sobre el vacío)")
	# 3 · firme sin cruzar nada
	await _lanzar(t, YO, NORTE)
	await _parar()
	await avanzar_s(0.5)
	_ok("L6 en firme sin cruzar nada deja la capa de tierra", _celdas(GlifoSuelo.Caso.CAPA_TIERRA) == [Vector2i(9, 135)] and _losas().is_empty() and celda_jugador() == Vector2i(9, 135), "%s %s" % [_celdas(GlifoSuelo.Caso.CAPA_TIERRA), celda_jugador()])
	await _limpiar()
	# 4 · pared
	await _lanzar(t, Vector2i(4, 139), OESTE)
	await _parar()
	_ok("L7 contra la pared se para", celda_jugador() == Vector2i(2, 139) and _celdas(GlifoSuelo.Caso.CAPA_TIERRA) == [Vector2i(2, 139)], "%s %s" % [celda_jugador(), _celdas(GlifoSuelo.Caso.CAPA_TIERRA)])
	await _limpiar()
	await _lanzar(_h("earth", {"suelo": 1, "flecha": 1, "rebote": 1}), Vector2i(4, 139), OESTE)
	await _parar()
	_ok("L8 con Rebote vuelve", celda_jugador() == Vector2i(5, 139), str(celda_jugador()))
	await _limpiar()


func _losa_resto() -> void:
	# la jugadora se baja en marcha
	await _lanzar(_h("earth"), YO, NORTE)
	await avanzar_s(0.8)
	colocar_jugador(Vector2i(12, 139))
	await _parar()
	_ok("L9 si se baja, la losa sigue sin llevársela", celda_jugador() == Vector2i(12, 139) and _celdas(GlifoSuelo.Caso.CAPA_TIERRA) == [Vector2i(9, 135)], "%s %s" % [celda_jugador(), _celdas(GlifoSuelo.Caso.CAPA_TIERRA)])
	await _limpiar()
	# columna: la cabeza llega, el resto se queda como puente
	await _lanzar(_h("earth", {"suelo": 1, "flecha": 1, "linea_x": 1}), AL_BORDE, NORTE)
	await _parar()
	await avanzar_s(0.5)
	_ok("L10 en columna, la cabeza llega y el resto queda de puente", celda_jugador() == Vector2i(9, 167) and _losas() == [Vector2i(9, 168), Vector2i(9, 169)], "%s %s" % [celda_jugador(), _losas()])
	await _sin_restos("L11 (columna)")
	# balsa de tres
	await _lanzar(_h("earth", {"suelo": 1, "flecha": 1, "linea_z": 1}), AL_BORDE, NORTE)
	await avanzar_s(0.9)
	var y: int = celda_jugador().y
	_ok("L12 la balsa son tres losas en paralelo con ella en la central", y in [168, 169, 170] and _losas() == [Vector2i(8, y), Vector2i(9, y), Vector2i(10, y)], "%s %s" % [celda_jugador(), _losas()])
	await _parar()
	_ok("L13 la balsa cruza", celda_jugador() == Vector2i(9, 167), str(celda_jugador()))
	await _sin_restos("L14 (balsa)")
	# empujón
	var par: Array = await _goblin(Vector2i(9, 137))
	var g: Combate3D = par[0]
	var golpes: int = eventos("golpe_objeto").size()
	await _lanzar(_h("earth"), YO, NORTE)
	await avanzar_s(1.0)
	var v1: float = g.health
	g.position = Terreno3D.centro_de(Vector2i(9, 137), Terreno3D.y_pies(Vector2i(9, 137)))
	await _parar()
	_ok("L15 la losa golpea una sola vez al enemigo de delante y sigue", v1 < 100000.0 and g.health == v1 and _celdas(GlifoSuelo.Caso.CAPA_TIERRA) == [Vector2i(9, 135)],
		"vida %.1f, luego %.1f, %s (golpes %d)" % [v1, g.health, _celdas(GlifoSuelo.Caso.CAPA_TIERRA), eventos("golpe_objeto").size() - golpes])
	await _quitar(par)
	await _limpiar()
	# liberar el nodo en marcha
	await _lanzar(_h("earth"), AL_BORDE, NORTE)
	await avanzar_s(0.8)
	var habia: bool = not Terreno3D.plataformas_tierra.is_empty()
	(lanzador._avances[0] as Node).free()
	await avanzar(3)
	_ok("L16 si se libera el nodo no queda nada pisable", habia and Terreno3D.plataformas_tierra.is_empty() and SueloAvanza._marcas.is_empty(), str(_losas()))
	lanzador._avances.clear()
	await _limpiar()
	# la ventana de «montar la losa» no se abre
	rev.ir_a(3)
	await avanzar_s(0.5)
	rev.piezas[3]["demo_sitio"] = [null, NORTE]
	var salio: bool = rev.demostrar("receta:0")
	await avanzar_s(1.5)
	_ok("L17 con el suelo que avanza no se abre la ventana de montar la losa", salio and lanzador._losa_ventana.is_empty() and lanzador.losa_montada == null)
	await _limpiar()


func _tope() -> void:
	var grupos: Dictionary = {}
	for i in 7:
		await _lanzar(_h("fire"), Vector2i(3 + i, 139), NORTE)
		await _parar()
	for s in _trampas():
		grupos[(s as GlifoSuelo).grupo] = true
	_ok("M siete avances: quedan %d suelos" % GlifoSuelo.MAX_VIVOS, grupos.size() == GlifoSuelo.MAX_VIVOS and lanzador._suelos_contados() == GlifoSuelo.MAX_VIVOS, "%d" % grupos.size())
	await _limpiar()


func _libro() -> void:
	var f: Hechizo = _h("fire", {"suelo": 1, "flecha": 1, "linea_z": 1, "rebote": 1, "buscar": 1})
	var notas: Array[String] = Lanzador3D.notas_de(f)
	_ok("N1 las notas dicen el avance, la ola, el rebote y buscar", notas.has("El suelo avanza 5 casillas y se queda esperando") and notas.has("Avanza como una ola de 3 de ancho")
		and notas.has("Contra una pared, da media vuelta") and notas.has("Gira hacia el enemigo cercano") and not notas.has("Se planta a tus pies"), str(notas))
	var r: Dictionary = Casillas.calcular(_h("fire"))
	_ok("N2 el libro pinta el recorrido como paso y el final como golpe", (r["golpe"] as Dictionary).keys() == [Vector2i(4, 0)] and (r["paso"] as Dictionary).size() == 3, str(r["golpe"]) + str(r["paso"]))
	_ok("N3 Rebote y Buscar no salen «sin efecto»", Casillas.sin_efecto(f).is_empty(), str(Casillas.sin_efecto(f)))
	colocar_jugador(YO)
	var rec: Dictionary = SueloAvanza.recorrido(lanzador, _h("fire"), jugador.position, NORTE)
	_ok("N4 la previsión pinta por donde pasará", rec["pasan"] == [Vector2i(9, 138), Vector2i(9, 137), Vector2i(9, 136), Vector2i(9, 135)] and rec["paran"] == [Vector2i(9, 135)], str(rec))


## El agua está en el Bosque: fuego, lo que para; la losa, se hunde. Y al cambiar de nivel en marcha no queda nada.
func _agua_y_salida() -> void:
	await _lanzar(_h("earth"), AL_BORDE, NORTE)
	await avanzar_s(0.8)
	maqueta.queue_free()
	await avanzar(10)
	_ok("P al cambiar de nivel en marcha no quedan marcas", SueloAvanza._marcas.is_empty(), str(SueloAvanza._marcas.keys()))
	Terreno3D.agua_sim = null
	await cargar(RUTA_BOSQUE)
	if lanzador == null:
		return
	GlifoSuelo.SUELO_AVANZA = true
	for y in range(1, 79):
		for x in range(1, 79):
			var agua := Vector2i(x, y)
			var orilla: Vector2i = agua + Vector2i(0, 1)
			var yo: Vector2i = agua + Vector2i(0, 2)
			if not Terreno3D.en_mapa(yo) or not Terreno3D.es_agua(agua):
				continue
			var firme: bool = true
			for c in [orilla, yo]:
				firme = firme and SueloAvanza.que_hay(c, yo) == "firme"
			if not firme or not is_equal_approx(Terreno3D.y_pies(orilla), Terreno3D.y_pies(yo)):
				continue
			await _lanzar(_h("fire"), yo, NORTE)
			await _parar()
			_ok("Q1 el fuego se para en la orilla", _celdas() == [orilla], "%s desde %s" % [_celdas(), yo])
			for s in lanzador.suelos_vivos():
				(s as GlifoSuelo).retirar("prueba")
			var hundidas: int = TierraHundida.hundidas
			await _lanzar(_h("earth"), yo, NORTE)
			await _parar()
			await avanzar_s(3.0)
			_ok("Q2 la losa se hunde en el agua y ella vuelve a la orilla", TierraHundida.hundidas == hundidas + 1 and SueloAvanza._marcas.is_empty() and Terreno3D.plataformas_tierra.is_empty()
				and not Terreno3D.es_agua(celda_jugador()), "%s, hundidas %d, %s" % [celda_jugador(), TierraHundida.hundidas - hundidas, _losas()])
			return
	_aviso("Q el Bosque no tiene una orilla recta donde medir el agua")
