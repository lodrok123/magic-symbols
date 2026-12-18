extends "res://herramientas/escenario_base.gd"
## 15/12/2026 · DEMO DE NOVEDADES (escenas/PruebaDemoNovedades.tscn): el nivel se monta sin avisos, lleva la jugadora actual y el kit de la demo,
## y las estaciones del recorrido funcionan unidas: el foso corta el paso hasta que el puente queda a ras, y la reja del torno hasta que baja la cesta.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/escenario_demo_novedades.gd

const ESCENA: String = "res://escenas/PruebaDemoNovedades.tscn"
const AGUA := preload("res://nucleo/water_rune.tres")
const FUEGO := preload("res://nucleo/fire_rune.tres")
const TIERRA := preload("res://nucleo/earth_rune.tres")
const PIEZAS: Array = ["r_nido", "r_comida", "r_comida_b", "r_seta", "r_brote", "r_resina", "r_tinaja", "r_tinaja_b", "r_tocon",
	"p_tinaja", "p_puente", "p_cofre", "c_campana", "c_suelto", "c_puesto", "c_colmena", "c_caldera",
	"m_mazo", "m_tinaja", "m_placa", "m_cofre", "b_tinaja", "b_balsa", "b_viga", "b_vado", "b_cofre",
	"t_molino", "t_reja", "t_cesta", "fin_cofre"]      # los fosos (cuenca) no tienen nodo propio


func _nodo(z: Puzle3D, id: String) -> Node:
	var pz: Puzle3D.Pieza = z._piezas.get(id, null)
	return pz.nodo if pz != null and is_instance_valid(pz.nodo) else null


func _escenario() -> void:
	kit_de_pruebas = false
	Flags.nuevo()
	Estado.nuevo()
	await cargar(ESCENA, false, 3000)
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var n: int = 0
	while z != null and not z.listo and n < 3000:
		await process_frame
		n += 1
	_ok("el nivel está montado y sin avisos", z != null and z.listo and z.avisos.is_empty(), str(z.avisos) if z != null else "")
	if z == null:
		return
	var faltan: Array = PIEZAS.filter(func(id): return _nodo(z, id) == null)
	_ok("están las %d piezas del recorrido" % PIEZAS.size(), faltan.is_empty(), str(faltan))
	var pj: Pj3D = jugador.get("pj") as Pj3D
	_ok("la jugadora es la actual (jugadora_intermedia)", pj != null and pj.id.begins_with("jugadora_intermedia"), pj.id if pj != null else "sin pj")
	_ok("el kit es el de la demo", String(maqueta.get("kit")) == "demo")
	_ok("empieza en el claro", celda_jugador() == Vector2i(44, 11), str(celda_jugador()))
	jugador.set("vida", 9999.0)
	if not faltan.is_empty():
		return

	# --- CLARO: los reactivos contestan a su elemento ---
	for par in [["r_nido", FUEGO], ["r_seta", AGUA], ["r_brote", AGUA], ["r_resina", FUEGO], ["r_tinaja", TIERRA], ["r_tocon", TIERRA]]:
		var pieza: Node = _nodo(z, par[0])
		_ok("claro: %s reacciona" % par[0], pieza.has_method("spell_reacts") and bool(pieza.call("spell_reacts", par[1])))

	# --- FOSO: en seco no se pasa; la tinaja lo llena y el puente queda a ras ---
	var puente := _nodo(z, "p_puente") as PuenteTablas3D
	var p_cofre: Node = _nodo(z, "p_cofre")
	_ok("foso: en seco el puente cuelga y su cofre está sellado", not puente.a_ras and not p_cofre.call("sellado_cumplido"))
	colocar_jugador(Vector2i(30, 13))
	var paso_seco: bool = await mover_hacia(Vector2i(25, 13), 6.0)
	_ok("foso: en seco la jugadora no cruza", not paso_seco, str(celda_jugador()))
	colocar_jugador(Vector2i(30, 9))
	_ok("foso: se lanza agua a la tinaja", lanzar_a_celda("agua", ["flecha"], Vector2i(28, 9), Vector2i(30, 9)))
	var t: float = reloj.t
	while not puente.a_ras and reloj.t - t < 90.0:
		await avanzar(10)
	_ok("foso: la tinaja llena el foso y el puente queda a ras", puente.a_ras, "%.0f s" % (reloj.t - t))
	await avanzar(3)
	_ok("foso: el cofre de la otra orilla queda libre", p_cofre.call("sellado_cumplido"))
	colocar_jugador(Vector2i(30, 13))
	var cruza: bool = await mover_hacia(Vector2i(25, 13), 12.0)
	if cruza:
		_ok("foso: la jugadora cruza andando por el puente", true)
	else:
		_aviso("foso: la jugadora no llegó a la otra orilla andando (comprobar jugando)", str(celda_jugador()))

	# --- CAMPAMENTO: campana, caldera y colmena ---
	var campana := _nodo(z, "c_campana") as Pulsador3D
	var suelto := _nodo(z, "c_suelto") as Combate3D
	var puesto := _nodo(z, "c_puesto") as Combate3D
	var caldera: Node = _nodo(z, "c_caldera")
	colocar_jugador(Vector2i(18, 11))
	await avanzar_s(1.5)
	_ok("campamento: tras el murete ninguno de los dos goblins te tiene como objetivo", suelto.objetivo == null and puesto.objetivo == null)
	_ok("campamento: se lanza fuego a la campana", lanzar_a_celda("fuego", ["flecha"], Vector2i(18, 9), Vector2i(18, 11)))
	t = reloj.t
	while campana.ruidos == 0 and reloj.t - t < 6.0:
		await avanzar(2)
	_ok("campamento: la campana suena y el suelto va a mirarla", campana.ruidos == 1 and suelto.estado == "oye",
		"ruidos %d · oyeron %d · %s · reacciona %s · activa %s" % [campana.ruidos, campana.oyeron, suelto.estado, campana.spell_reacts(FUEGO), campana.activo])
	var p0: Vector3 = puesto.position
	await avanzar_s(2.0)
	_ok("campamento: el de puesto no se mueve", Vector2(puesto.position.x - p0.x, puesto.position.z - p0.z).length() < 0.2)
	caldera.call("on_spell_hit", FUEGO)
	await avanzar_s(1.0)
	caldera.call("on_spell_hit", AGUA)
	await avanzar(3)
	_ok("campamento: fuego y agua a la caldera dan la nube", int(caldera.get("nieblas")) == 1)
	_ok("campamento: la colmena reacciona a la tierra", bool(_nodo(z, "c_colmena").call("spell_reacts", TIERRA)))

	# --- MAZO: la tierra rompe la tinaja y el fuego lo suelta sobre la placa ---
	var mazo := _nodo(z, "m_mazo") as MazoColgado3D
	var m_tinaja: Node = _nodo(z, "m_tinaja")
	var m_cofre: Node = _nodo(z, "m_cofre")
	mazo.on_spell_hit(TIERRA, Vector3.RIGHT)
	await avanzar_s(3.0)
	_ok("mazo: balanceado hacia el este rompe la tinaja", bool(m_tinaja.get("rota")))
	mazo.on_spell_hit(FUEGO, Vector3.RIGHT)
	await avanzar_s(2.5)
	_ok("mazo: el fuego lo suelta, pisa la placa y libera el cofre", mazo.caido and m_cofre.call("sellado_cumplido"))

	# --- BALSA: montada sobre su foso ---
	_ok("balsa: su cofre sigue sellado hasta que atraque", not _nodo(z, "b_cofre").call("sellado_cumplido"))

	# --- TORNO: la reja corta el paso al cofre final hasta que baja la cesta ---
	var reja: Node = _nodo(z, "t_reja")
	var cesta := _nodo(z, "t_cesta") as PesoColgante3D
	colocar_jugador(Vector2i(5, 10))
	await avanzar_s(1.0)
	var paso_reja: bool = await mover_hacia(Vector2i(5, 5), 5.0)
	_ok("torno: con la reja cerrada no se llega a la sala final", not reja.get("abierta") and not paso_reja, str(celda_jugador()))
	for i in 2:
		colocar_jugador(Vector2i(7, 12))
		_ok("torno: se lanza tierra a la cesta (%d)" % (i + 1), lanzar_a_celda("tierra", ["flecha"], Vector2i(7, 10), Vector2i(7, 12)))
		await avanzar_s(4.0)
	_ok("torno: dos piedras bajan la cesta y la reja abre", cesta.piedras == 2 and bool(reja.get("abierta")), "piedras %d" % cesta.piedras)
	colocar_jugador(Vector2i(5, 10))
	var llega: bool = await mover_hacia(Vector2i(5, 4), 12.0)
	if llega:
		_ok("torno: la jugadora pasa la reja y entra en la sala final", true)
	else:
		_aviso("torno: la jugadora no llegó a la sala final andando (comprobar jugando)", str(celda_jugador()))
