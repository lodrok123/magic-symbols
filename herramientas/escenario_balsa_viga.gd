extends "res://herramientas/escenario_base.gd"
## 15/12/2026 · Balsa cargada: la tierra la hunde y pasa bajo la viga; cargada encalla en el vado; el agua la descarga.
##   godot --headless --path . --script res://herramientas/escenario_balsa_viga.gd

const TIERRA := preload("res://nucleo/earth_rune.tres")
const AGUA := preload("res://nucleo/water_rune.tres")
const FUEGO := preload("res://nucleo/fire_rune.tres")


func _navegar(b: Balsa3D, hasta: Callable, pasos: int = 3000) -> void:
	for i in range(pasos):
		b._physics_process(1.0 / 60.0)
		if hasta.call():
			return


func _escenario() -> void:
	await cargar("res://laboratorios/BalsaViga.tscn", true, 3000)
	if _fallos: return
	await avanzar(5)
	var lab = maqueta.get_node("Reglas")
	var sala: Puzle3D = lab.puzles
	_ok("Montaje sin avisos", sala != null and sala.avisos.is_empty(), str(sala.avisos) if sala != null else "")
	var b: Balsa3D = lab.balsa
	var viga := sala.nodo("viga") as ObstaculoBalsa3D
	var vado := sala.nodo("vado") as ObstaculoBalsa3D
	var cofre = sala.nodo("cofre")
	_ok("Piezas", b != null and viga != null and vado != null and cofre != null)
	if _fallos: return
	var zona: Area3D = b.get_node("ZonaCarga")
	_ok("La balsa admite carga y empieza vacía", b.admite_carga and not b.cargada and is_equal_approx(b.calado_efectivo(), 0.2))
	_ok("Vacía: reacciona a la tierra, no al agua ni al fuego", zona.spell_reacts(TIERRA) and not zona.spell_reacts(AGUA) and not zona.spell_reacts(FUEGO))
	_ok("La viga frena a la vacía y el vado la deja", not viga.deja_pasar(b) and vado.deja_pasar(b))
	# Canal lleno (el llenado con la tinaja ya lo prueba el embarcadero).
	var sim := Terreno3D.agua_sim
	for c in b.ruta:
		sim.llenar_casilla(c, Terreno3D.y_pies(c) + 0.7)
	await _navegar(b, func(): return b.frenada_por != "")
	_ok("Vacía se para ante la viga", b.frenada_por == "viga" and b.varada and b.ruta[b.indice + 1] == viga.celda, "índice %d" % b.indice)
	# 27/12/2026: se compara `_y_actual` (altura sin el balanceo de ±0,03 de `Balsa3D`), que si no tapa el calado de 0,08.
	var y_vacia: float = b._y_actual
	zona.on_spell_hit(TIERRA)
	_ok("La tierra la carga: cala 0,28", b.cargada and is_equal_approx(b.calado_efectivo(), 0.28) and b.get_node("CargaTierra").visible)
	_ok("Cargada: reacciona al agua, no a más tierra", zona.spell_reacts(AGUA) and not zona.spell_reacts(TIERRA))
	_ok("La viga deja a la cargada y el vado no", viga.deja_pasar(b) and not vado.deja_pasar(b))
	await _navegar(b, func(): return b.frenada_por != "")
	_ok("Cargada pasa la viga y se para ante el vado", b.frenada_por == "vado" and b.ruta[b.indice + 1] == vado.celda, "índice %d" % b.indice)
	_ok("Cargada flota más baja", b._y_actual < y_vacia - 0.04, "%.3f frente a %.3f" % [b._y_actual, y_vacia])
	_ok("Todavía no ha atracado", not b.atracada and not cofre.call("sellado_cumplido"))
	zona.on_spell_hit(AGUA)
	_ok("El agua deshace la carga", not b.cargada and not b.get_node("CargaTierra").visible)
	await _navegar(b, func(): return b.atracada)
	_ok("Vacía pasa el vado y atraca", b.atracada and b.frenada_por == "")
	await avanzar(3)
	_ok("El cofre del muelle queda libre", cofre.call("sellado_cumplido"))
	# Las balsas de siempre no cambian.
	var normal := Balsa3D.new()
	_ok("Sin `carga=si` no hay zona de carga ni cala más", not normal.admite_carga and is_equal_approx(normal.calado_efectivo(), Balsa3D.CALADO_DEFECTO))
	normal.free()
	# Un hechizo de tierra lanzado de verdad a la balsa.
	b.descargar()
	colocar_jugador(Vector2i(5, 3))
	var lanzado := lanzar_a_celda("tierra", ["flecha"], b.celda_actual(), Vector2i(5, 3))
	await avanzar_s(1.5)
	if lanzado and b.cargada:
		_ok("Tierra con flecha lanzada desde la orilla carga la balsa", true)
	else:
		_aviso("Tierra con flecha lanzada desde la orilla no cargó la balsa (comprobar jugando)", "lanzado %s cargada %s" % [lanzado, b.cargada])