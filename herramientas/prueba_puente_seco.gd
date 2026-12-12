extends "res://herramientas/escenario_base.gd"
## 10/12/2026 (Pablo: «cuando paso por el puente me está tomando como si anduviera en el agua»). Desde el 5/12 el río corre BAJO los puentes «b»
## (`Terreno3D.agua_bajo_puentes`). Comprueba que, de pie sobre el puente, la jugadora no pisa agua, no tiene los pies mojados y no deja gotas al andar,
## y que la corriente sigue pasando por debajo (conduce).
## godot --path . --fixed-fps 60 -s res://herramientas/prueba_puente_seco.gd

func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	var packed := load("res://laboratorios/piloto_v8/PilotoArteV8.tscn") as PackedScene
	maqueta = packed.instantiate()
	maqueta.set("precalentar_al_inicio", false)
	root.add_child(maqueta)
	await avanzar(15)
	lanzador = get_first_node_in_group("spellcaster") as Lanzador3D
	jugador = lanzador.jugador if lanzador != null else null
	_ok("jugadora", jugador != null and Terreno3D.agua_sim != null)
	if jugador == null:
		return
	# 10/12 (Pablo: «siempre usa el libro más reciente, el verde»): el piloto también.
	_ok("libro nuevo verde montado", lanzador.libro_rojo != null and lanzador.libro_rojo.estilo == "verde")
	_ok("grimorio verde (nivel 1)", Equipo3D.nivel_grimorio == 1)
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	await avanzar(120)
	# Casillas de puente con agua de la simulación debajo.
	var puentes: Array[Vector2i] = []
	for y in 80:
		for x in 80:
			var c := Vector2i(x, y)
			if Terreno3D.en_mapa(c) and Terreno3D.letra_de(c) == "b" and Terreno3D.agua_sim.es_agua_casilla(c):
				puentes.append(c)
	print("puentes con río debajo: ", puentes)
	_ok("hay puente con agua debajo (si no, la prueba no prueba nada)", puentes.size() > 0)
	if puentes.is_empty():
		return
	for c in puentes:
		colocar_jugador(c)
		await avanzar(20)
		var pie: Vector3 = jugador.global_position
		print("  %s prof_sim=%.2f mojada_sim=%s" % [c, Terreno3D.agua_sim.profundidad_en(pie), Terreno3D.agua_sim.casilla_mojada(c)])
		_ok("%s: no es agua para andar" % c, not Terreno3D.es_agua(c))
		_ok("%s: la jugadora no pisa agua" % c, not jugador.call("pisa_agua"))
		_ok("%s: pies secos (humedad_pie 0)" % c, Caminar3D.humedad_pie(pie) == 0)
		_ok("%s: la corriente sigue pasando por debajo" % c, Terreno3D.conduce(c))
	# Pasos sobre cada casilla del puente (lo que hace Jugador3D._sonar_pasos al andar): ni gotas de vadeo ni salpicaduras.
	var gotas0: int = int(Caminar3D.cuenta["gotas"])
	var salp0: int = int(Caminar3D.cuenta["salpica_paso"])
	for c in puentes:
		colocar_jugador(c)
		await avanzar(3)
		for i in 4:
			Caminar3D.paso(jugador, i % 2 == 0)
			await avanzar(2)
	print("gotas %d→%d, salpica_paso %d→%d" % [gotas0, int(Caminar3D.cuenta["gotas"]), salp0, int(Caminar3D.cuenta["salpica_paso"])])
	_ok("cruzando: sin gotas de vadeo", int(Caminar3D.cuenta["gotas"]) == gotas0)
	_ok("cruzando: sin salpicaduras de paso", int(Caminar3D.cuenta["salpica_paso"]) == salp0)
	# Contraprueba: una casilla de río al lado del puente sí es agua.
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var v: Vector2i = puentes[0] + d
		if Terreno3D.letra_de(v) == "~":
			_ok("contraprueba: el río de al lado %s sí es agua" % v, Terreno3D.es_agua(v))
			break
