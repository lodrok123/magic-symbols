extends "res://herramientas/escenario_base.gd"
## 31/12/2026 (MS-1116) · «El peso tras la ventana» DENTRO de BosqueProto02 (piezas cat6_*, origen 46,22), con hechizos de verdad:
##   0 · las piezas están donde toca, el peso cuelga, la reja está cerrada y el camino de delante se anda.
##   1 · NO la abren: tres flechas rectas, el haz recto, el haz sostenido que gira (varios barridos) y andando no se cruza la ventana.
##   2 · B: Flecha + Rebote por la ventana (desde 54,27 al muro 57,23) abre la reja, se abre el cofre y, al recargar, sigue abierta.
##   3 · A: la roca, tres casillas al oeste y dos al norte, hasta la placa.
##   4 · una partida que ya había resuelto «La roca tras el seto» (flag cat6.hecho puesta) entra con la reja abierta.
## Los glifos de antes (haz, muro, rebote, buscar) se dan con sus flags `global.glifo.*`, como los deja la ruta.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_peso_ventana_bosque02.gd
## La partida va a una carpeta de prueba (no toca las ranuras de Pablo). Acaba con «FALLOS: n».

const ESCENA: String = "res://escenas/PruebaBosqueProto02.tscn"
const CARPETA: String = "user://prueba_peso_ventana_b2/"
const FLAG: String = "bosqueproto02.cat6.hecho"
const FLAG_COFRE: String = "bosqueproto02.cat6.cofre"
const TIRO: Vector2i = Vector2i(54, 27)        ## delante de la ventana
const REBOTE: Vector2i = Vector2i(57, 23)      ## el punto del muro de la derecha al que se apunta

var pz: Puzle3D


func _escenario() -> void:
	kit_de_pruebas = false
	Partida.carpeta = CARPETA
	Partida.ruta_flags_v1 = CARPETA + "flags.json"
	Partida.ruta_misiones_v1 = CARPETA + "misiones.json"

	await _montar(true)
	_piezas()
	await _no_la_abren()
	await _rebote()
	await _montar(false)
	_ok("2.6 al recargar, la reja sigue abierta", bool(_n("cat6_rj").get("abierta")))
	_ok("2.7 al recargar, el peso sigue abajo", float(_n("cat6_cp").get("bajada")) > 0.95, "bajada %.2f" % float(_n("cat6_cp").get("bajada")))
	_ok("2.8 al recargar, el cofre sigue abierto", bool(_n("cat6_cofre").get("es_abierto")))

	await _montar(true)
	await _roca()

	Flags.nuevo()
	Estado.nuevo()
	_con_el_libro()
	Flags.i().poner(FLAG)
	await _montar(false)
	await avanzar_s(4.0)
	_ok("4 con «La roca tras el seto» ya resuelta, la reja está abierta y el cofre sin abrir", bool(_n("cat6_rj").get("abierta")) and not bool(_n("cat6_cofre").get("es_abierto")))

	for f in DirAccess.get_files_at(CARPETA):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CARPETA + f))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CARPETA))
	Partida.carpeta = Partida.CARPETA_DEFECTO
	Partida.ruta_flags_v1 = Partida.RUTA_FLAGS_V1
	Partida.ruta_misiones_v1 = Partida.RUTA_MISIONES_V1


func _montar(de_cero: bool) -> void:
	if maqueta != null:
		maqueta.queue_free()
		maqueta = null
		await avanzar(10)
	if de_cero:
		Flags.nuevo()
		Estado.nuevo()
		_con_el_libro()
	await cargar(ESCENA, true)
	for e in get_nodes_in_group("combate3d"):
		e.queue_free()
	await avanzar_s(3.0)
	pz = maqueta.get_node("Puzles") as Puzle3D


## Lo que se trae al llegar al Bosque 02 y no sale de la ruta sola: los glifos ganados en niveles de antes (y Buscar, de la entrada de este).
func _con_el_libro() -> void:
	for g in ["haz", "muro", "rebote", "buscar"]:
		Flags.i().poner("global.glifo." + g)


func _n(id: String) -> Node:
	return pz.nodo(id)


func _abierta() -> bool:
	return bool(_n("cat6_rj").get("abierta"))


## Segundos hasta que la reja se abre (-1 si no se abre en `tope`).
func _esperar_reja(tope: float) -> float:
	var t0: float = reloj.t
	while not _abierta():
		if reloj.t - t0 >= tope:
			return -1.0
		await process_frame
	return reloj.t - t0


func _piezas() -> void:
	for p in [["cat6_rj", Vector2i(48, 24)], ["cat6_cofre", Vector2i(48, 23)], ["cat6_placa", Vector2i(47, 25)], ["cat6_roca", Vector2i(50, 27)], ["cat6_cp", Vector2i(52, 23)]]:
		var n: Node = _n(p[0])
		_ok("0 %s en %s" % [p[0], str(p[1])], n != null and Terreno3D.celda_de((n as Node3D).global_position) == p[1],
			"" if n == null else str(Terreno3D.celda_de((n as Node3D).global_position)))
	_ok("0 ya no quedan el seto ni su regla", _n("cat6_seto") == null)
	_ok("0 la reja está cerrada y el peso arriba", not _abierta() and float(_n("cat6_cp").get("bajada")) < 0.05)
	_ok("0 la reja cierra su casilla", Terreno3D.bloqueada(Vector2i(48, 24)))
	var cortadas: Array = []
	for x in range(44, 55):
		if Terreno3D.bloqueada(Vector2i(x, 29)):
			cortadas.append(x)
	_ok("0 el camino de delante (fila 29) se anda sin resolver la sala", cortadas.is_empty(), str(cortadas))


func _no_la_abren() -> void:
	_ok("1.1 salen tres flechas rectas al peso", lanzar_a_celda("fuego", ["flecha", "flecha", "flecha"], Vector2i(52, 23), TIRO))
	_ok("1.1 tres flechas rectas no abren", await _esperar_reja(7.0) < 0.0)
	_ok("1.2 sale el haz recto", lanzar_a_celda("fuego", ["linea_x"], Vector2i(52, 23), TIRO))
	_ok("1.2 el haz recto no abre", await _esperar_reja(7.0) < 0.0)
	# [rótulo, glifos, desde dónde, hacia dónde sale, hacia dónde gira]
	var barridos: Array = [
		["haz", ["linea_x"], TIRO, Vector2i(54, 25), Vector2i(50, 25)],
		["haz", ["linea_x"], TIRO, Vector2i(50, 27), Vector2i(57, 23)],
		["haz+rebote", ["linea_x", "rebote"], TIRO, Vector2i(54, 25), REBOTE],
		["haz+rebote", ["linea_x", "rebote"], TIRO, REBOTE, Vector2i(54, 23)],
		["haz+rebote", ["linea_x", "rebote"], Vector2i(54, 28), Vector2i(54, 25), Vector2i(57, 24)],
	]
	for b in barridos:
		var salio: bool = await _barrer(b[1], b[2], b[3], b[4], 5.0)
		var abre: bool = await _esperar_reja(5.0) >= 0.0
		_ok("1.3 %s desde %s de %s a %s: sale y no abre" % [b[0], str(b[2]), str(b[3]), str(b[4])], salio and not abre)
	colocar_jugador(TIRO)
	await avanzar(5)
	await mover_hacia(Vector2i(54, 25), 4.0, 0.2)
	_ok("1.4 andando no se cruza la ventana", celda_jugador().y >= 27, str(celda_jugador()))


## Haz sostenido que sale hacia `blanco` y gira hacia `meta` (`Hechizo.HAZ_GIRA`); el mismo camino que `comprobar_puzles_agua` (`barre`).
func _barrer(glifos: Array, desde: Vector2i, blanco: Vector2i, meta: Vector2i, seg: float) -> bool:
	var m: Vector3 = Terreno3D.centro_de(meta, 0.0)
	var antes: Callable = lanzador.puntero_externo
	lanzador.puntero_externo = func() -> Vector2:
		return lanzador.camara.unproject_position(Vector3(m.x, float(jugador.call("y_pies_actual")), m.z))
	colocar_jugador(desde)
	var dir: Vector3 = Terreno3D.centro_de(blanco, 0.0) - Terreno3D.centro_de(desde, 0.0)
	dir = Vector3(dir.x, 0.0, dir.z).normalized()
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	for g in glifos:
		lanzador.place_sigil(String(g))
	lanzador.cooldown_left[0] = 0.0
	lanzador.cast_page(0)
	var salio: bool = false
	if lanzador.modo_lanzar:
		var datos: Dictionary = lanzador._preparado
		datos["haz_sostenible"] = true
		lanzador._salir_modo(true)
		lanzador._preparado = {}
		salio = lanzador.lanzar_ahora(datos, jugador.position, dir, false)
	if salio:
		var n: int = 0
		while lanzador._haz_sost.is_empty() and n < 120:
			await process_frame
			n += 1
		salio = not lanzador._haz_sost.is_empty() and lanzador._empezar_haz_sostenido()
		if salio:
			await avanzar_s(seg)
			lanzador._terminar_haz_sostenido("suelta")
	lanzador.puntero_externo = antes
	return salio


func _rebote() -> void:
	_ok("2.1 sale Flecha + Rebote", lanzar_a_celda("fuego", ["flecha", "rebote"], REBOTE, TIRO))
	var t: float = await _esperar_reja(7.0)
	_ok("2.2 B: Flecha + Rebote por la ventana abre la reja", t >= 0.0, "%.1f s" % t)
	await avanzar_s(2.0)
	_ok("2.3 queda apuntado en la partida", Flags.i().tiene(FLAG))
	_ok("2.4 se entra andando por la reja", await _andar_hasta(Vector2i(48, 26), Vector2i(48, 24)), str(celda_jugador()))
	var cofre: Node = _n("cat6_cofre")
	var t0: float = reloj.t
	while reloj.t - t0 < 6.0 and not bool(cofre.get("es_abierto")):
		_tecla(KEY_E, true)
		await avanzar(2)
		_tecla(KEY_E, false)
		await avanzar_s(0.3)
	_ok("2.5 el cofre se abre y deja su marca", bool(cofre.get("es_abierto")) and Flags.i().tiene(FLAG_COFRE),
		"a %.1f u, cerrado %s, sin sello %s, cabe %s, pausa %s" % [(jugador.global_position - (cofre as Node3D).global_position).length(), str(cofre.get("es_cerrado")),
		str(cofre.call("sellado_cumplido")), str(cofre.call("_cabe_premio")), str(paused)])
	await avanzar_s(4.0)


func _andar_hasta(desde: Vector2i, hasta: Vector2i) -> bool:
	colocar_jugador(desde)
	await avanzar_s(0.5)
	return await mover_hacia(hasta, 8.0, 0.1)          # más ancho se queda a 2,9 u del cofre (su alcance es 2,7)


func _roca() -> void:
	var roca: Node = _n("cat6_roca")
	var t0: float = reloj.t
	for paso in [[Vector2i.LEFT, 3], [Vector2i.UP, 2]]:
		for i in range(int(paso[1])):
			var dir: Vector2i = paso[0]
			colocar_jugador((roca.get("celda") as Vector2i) - dir)
			await avanzar(3)
			var salio: bool = bool(roca.call("empujar", dir, true))
			_ok("3 empuje %s %d desde %s" % [str(dir), i + 1, str(roca.get("celda"))], salio)
			if not salio:
				return
			for k in range(220):
				await process_frame
				if not bool(roca.get("moviendo")):
					break
			await avanzar(4)
	var t: float = await _esperar_reja(10.0)
	_ok("3 A: la roca en la placa abre la reja", t >= 0.0 and bool(_n("cat6_placa").get("activo")), "%.1f s desde el primer empujón" % (reloj.t - t0))
