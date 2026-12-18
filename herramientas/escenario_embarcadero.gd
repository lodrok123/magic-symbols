extends "res://herramientas/escenario_base.gd"

func _escenario() -> void:
	var previo := CoberturaVapor.activa
	await cargar("res://laboratorios/Embarcadero.tscn", true, 3000)
	if _fallos: return
	await avanzar(5)
	var lab = maqueta.get_node("Reglas")
	var b: Balsa3D = lab.balsa
	_ok("Montaje del embarcadero", b != null and lab.puzles.avisos.is_empty(), str(lab.puzles.avisos))
	if b == null: return
	_ok("Cobertura y arquero de puesto", CoberturaVapor.activa and get_nodes_in_group("combate3d").any(func(n): return n is Combate3D and n.arquero and n.fijo))
	_ok("Canal seco y cofre sellado", not b.flota and not b.cofre.call("sellado_cumplido"))
	_ok("Corriente favorable limitada", b.velocidad_tramo(Vector2.RIGHT, Vector2(50,0)) == b.vel * 1.5)
	_ok("Corriente lateral neutra", b.velocidad_tramo(Vector2.RIGHT, Vector2.DOWN) == b.vel)
	_ok("Contracorriente limitada", b.velocidad_tramo(Vector2.RIGHT, Vector2(-50,0)) == b.vel * 0.5)
	lanzador.tinta = null
	var arquero := get_nodes_in_group("combate3d").filter(func(n): return n is Combate3D and n.arquero)[0] as Combate3D
	colocar_jugador(Vector2i(6,2))
	_ok("Línea de tiro inicial libre", arquero._ve(20.0), arquero.motivo_no_ve)
	_ok("Fuego al cuenco", lanzar_a_celda("fuego", ["flecha"], Vector2i(5,4), Vector2i(5,3)))
	await avanzar_s(0.75)
	colocar_jugador(Vector2i(6,2))
	_ok("El arquero pierde la vista por el vapor", not arquero._ve(20.0) and arquero.motivo_no_ve == "vapor_intermedio", arquero.motivo_no_ve)
	_ok("Vapor intermedio", CoberturaVapor.oculta(arquero.position, jugador.global_position), str(Terreno3D.estados.celdas(EstadosSuelo3D.VAPOR)))
	await avanzar_s(1.0)
	_ok("Agua a la tinaja", lanzar_a_celda("agua", ["flecha"], Vector2i(4,2), Vector2i(6,2)))
	await avanzar_s(1.0)
	colocar_jugador(Vector2i(1,1))
	var inicio := reloj.t
	while not b.flota and reloj.t - inicio < 35:
		await avanzar(5)
	_ok("La balsa flota", b.flota, str(profundidades(b.ruta)))
	if b.flota:
		var celda := b.celda_actual()
		Terreno3D.agua_sim.helar_casilla(celda, true)
		await avanzar(3)
		_ok("El hielo detiene el avance", b.bloqueada_por_hielo and b.velocidad_actual == 0.0)
		Terreno3D.agua_sim.helar_casilla(celda, false)
		await avanzar(3)
		while b.varada and reloj.t - inicio < 45:
			await avanzar(1)
		_ok("Avance tras el deshielo y llenado del tramo", b.velocidad_actual > 0.0)
		var vela := b.get_children().filter(func(n): return n.is_in_group("reactivo3d"))[0] as Node3D
		lanzador._golpear(vela, preload("res://nucleo/wind_rune.tres"), Vector3.RIGHT, vela.global_position, 1, false, jugador.global_position)
		_ok("Viento transmitido", b.impulso.x > 0)
		await avanzar(1)
		_ok("El viento acelera la balsa", b.velocidad_actual > b.vel)
		while not b.atracada and reloj.t - inicio < 80:
			await avanzar(5)
		_ok("Atraca y libera el cofre", b.atracada and b.cofre.call("sellado_cumplido"))
		_ok("El viento se disipa", b.impulso.is_zero_approx())
	lab.free()
	_ok("Restauración de cobertura", CoberturaVapor.activa == previo)
