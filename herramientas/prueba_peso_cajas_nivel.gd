extends "res://herramientas/escenario_base.gd"
## 22/12/2026 · PESO DE CAJAS Y JARRONES EN LOS NIVELES DE LA RUTA (regla 9, interruptor `peso_cajas`). La matriz de dominio solo lanza hechizos: no sabe llevar cosas en brazos, así que
## la vía que abre esta regla se mide aquí, apagada y encendida en la misma ejecución.
##   1 · en cada nivel con placas de peso, al cargar: ninguna pisada, y cada una pesa lo mismo apagada que encendida (nada se resuelve solo).
##   2 · BosqueProto02: la jugadora llena un jarrón con el toque de fuego, lo coge, lo deja en las placas de peso 1 (cat13, la verja; cat6, la seta del cofre) y en la de peso 3 (cat12).
##   3 · y cuánto hay que andar con él: casillas del jarrón más cercano a cada placa (búsqueda por casillas; no prueba los enemigos del camino).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_peso_cajas_nivel.gd [-- Cueva_Terrafina|Ruinas_01|GondCasas|BosqueProto02]
## Un nivel por ejecución; sin argumento, BosqueProto02 (las tres partes). En los demás, solo la parte 1.

const Peso = preload("res://nucleo/peso_3d.gd")
const Quimica = preload("res://mundo/quimica_entorno_3d.gd")
const REGLA: String = "peso_cajas"
const CON_PLACAS: Array = ["Cueva_Terrafina", "Ruinas_01", "GondCasas", "BosqueProto02"]     ## uno por proceso: con varios seguidos, la carga del siguiente se quedó parada (22/12)
const NIVEL_JARRON: String = "BosqueProto02"                                                  ## el único con jarrones y placas de peso 1: partes 2 y 3
const SALTO: float = 0.8                    ## u de desnivel que se anda (lo mismo que `CargarObjeto3D._casilla_libre`)
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


func _escenario() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var nivel: String = args[0] if not args.is_empty() else NIVEL_JARRON
	_ok("0 el nivel es uno de los de la ruta con placas de peso", CON_PLACAS.has(nivel), nivel)
	if not CON_PLACAS.has(nivel):
		return
	await _montar(nivel)
	_al_cargar(nivel)
	if nivel != NIVEL_JARRON:
		return
	var z: Puzle3D = maqueta.get_node("Puzles") as Puzle3D
	_distancias(z)
	await _con_jarron(z, "cat13_placa", "jarron_1", true)
	var verja: Node = z.nodo("cat13_verja")
	_ok("2.5 encendida, la verja de cat13 se abre", bool(verja.get("abierta")))
	Quimica.apagadas[REGLA] = true
	await avanzar_s(2.0)
	_ok("2.6 apagada, el mismo jarrón no pesa y la verja se cierra (lo de antes)", not bool(verja.get("abierta")))
	Quimica.apagadas.erase(REGLA)
	await avanzar_s(2.0)
	_ok("2.7 y encendida otra vez, vuelve a abrirse", bool(verja.get("abierta")))
	await _con_jarron(z, "cat6_placa", "jarron_2", true)
	await _con_jarron(z, "cat12_placa", "jarron_3", false)


func _montar(nivel: String) -> void:
	Flags.nuevo()
	Estado.nuevo()
	print("--- %s" % nivel)
	await cargar(Niveles.escena_de(nivel), true)
	await avanzar_s(3.0)


func _placas() -> Array:
	var r: Array = []
	for n in root.find_children("*", "", true, false):
		if n is Pulsador3D and (n as Pulsador3D).modo == "presencia":
			r.append(n)
	return r


func _al_cargar(nivel: String) -> void:
	_ok("1 %s: la regla vale en este nivel" % nivel, Quimica.vale(REGLA), "nivel «%s»" % Cartografia.nivel)
	var placas: Array = _placas()
	_ok("1 %s: tiene placas que mirar" % nivel, not placas.is_empty(), str(placas.size()))
	for p: Pulsador3D in placas:
		var con: int = p.peso_en_casilla()
		Quimica.apagadas[REGLA] = true
		var sin_regla: int = p.peso_en_casilla()
		Quimica.apagadas.erase(REGLA)
		_ok("1 %s: %s en %s no se pisa sola al cargar y pesa igual con la regla y sin ella" % [nivel, p.name, str(p.celda)], not p.activo and con == sin_regla, "%d y %d de %d" % [sin_regla, con, p.peso_min])
	var cajas: int = 0
	var jarrones: int = 0
	for r in get_nodes_in_group("rompible"):
		if r is Rompible3D:
			cajas += 1 if (r as Rompible3D).tipo == "caja" else 0
			jarrones += 1 if (r as Rompible3D).tipo == "jarron" else 0
	print("      %s: %d cajas y %d jarrones montados" % [nivel, cajas, jarrones])


## Llena `id` con el toque de fuego, lo coge y lo deja sobre la placa. `pisa`: si con peso 1 basta.
func _con_jarron(z: Puzle3D, id_placa: String, id: String, pisa: bool) -> void:
	var placa: Pulsador3D = z.nodo(id_placa) as Pulsador3D
	var j: Rompible3D = z.nodo(id) as Rompible3D
	var manos: CargarObjeto3D = (jugador as Jugador3D).carga
	print("--- 2. %s con %s" % [id_placa, id])
	if placa == null or j == null or manos == null:
		_ok("2 %s: hay placa, jarrón y manos" % id_placa, false)
		return
	var antes: bool = placa.activo
	var desde: Vector2i = _al_lado(j.celda)
	lanzar_a_celda("fuego", [], j.celda, desde)
	await avanzar_s(1.5)
	_ok("2.1 %s: el toque de fuego llena el jarrón sin romperlo" % id, j.contenido == "brasas" and not j.roto_ya, "«%s»" % j.contenido)
	colocar_jugador(desde)
	await avanzar_s(0.3)
	var t0: float = reloj.t
	while not manos.coger(j) and reloj.t - t0 < 3.0:
		await avanzar(1)
	while manos.estado != CargarObjeto3D.Estado.CARGANDO and reloj.t - t0 < 6.0:
		await avanzar(1)
	_ok("2.2 lo coge", manos.estado == CargarObjeto3D.Estado.CARGANDO)
	var pie: Vector2i = _al_lado(placa.celda)
	colocar_jugador(placa.celda)                    # encima de la placa con el jarrón en brazos: no pesa ni ella ni lo que lleva
	await avanzar_s(0.6)
	_ok("2.3 encima de la placa y con él en brazos no pesa", placa.peso_en_casilla() == 0 and placa.activo == antes, "peso %d" % placa.peso_en_casilla())
	colocar_jugador(pie)
	await avanzar_s(0.3)
	(jugador as Jugador3D).mirar_hacia(Terreno3D.centro_de(placa.celda, 0.0) - Terreno3D.centro_de(pie, 0.0))
	await avanzar(2)
	var suelta: bool = manos.soltar()
	await avanzar_s(3.0)
	_ok("2.4 %s: lo deja encima (Q) y la placa %s" % [id_placa, "se pisa" if pisa else "de peso 3 NO se pisa"],
		suelta and Terreno3D.celda_de(j.global_position) == placa.celda and placa.peso_en_casilla() == 1 and placa.activo == pisa, "peso %d de %d, jarrón en %s" % [placa.peso_en_casilla(), placa.peso_min, str(j.celda)])


func _al_lado(c: Vector2i) -> Vector2i:
	for d in DIRS:
		if _pasa(c + d) and absf(Terreno3D.y_pies(c + d) - Terreno3D.y_pies(c)) <= SALTO:
			return c + d
	return c + DIRS[0]


func _pasa(c: Vector2i) -> bool:
	if not Terreno3D.en_mapa(c) or Terreno3D.es_agua(c) or Terreno3D.bloqueada(c):
		return false
	var n: int = Terreno3D.altura_en(c)
	return Terreno3D.pisable(c, n, false, n, false)


func _distancias(z: Puzle3D) -> void:
	for p: Pulsador3D in _placas():
		var pasos: Dictionary = {p.celda: 0}
		var cola: Array[Vector2i] = [p.celda]
		var i: int = 0
		while i < cola.size():
			var c: Vector2i = cola[i]
			i += 1
			for d in DIRS:
				var v: Vector2i = c + d
				if not pasos.has(v) and _pasa(v) and absf(Terreno3D.y_pies(v) - Terreno3D.y_pies(c)) <= SALTO:
					pasos[v] = int(pasos[c]) + 1
					cola.append(v)
		var mejor: int = -1
		var cual: String = ""
		for r in get_nodes_in_group("rompible"):
			if not r is Rompible3D or (r as Rompible3D).roto_ya:
				continue
			for d in DIRS:
				var n: int = int(pasos.get((r as Rompible3D).celda + d, -1))
				if n >= 0 and (mejor < 0 or n < mejor):
					mejor = n
					cual = String(r.name)
		print("      3 %s: %s" % [p.name, "ningún jarrón llega por casillas con el nivel como carga" if mejor < 0 else "el más cercano es %s, a %d casillas andando" % [cual, mejor]])
