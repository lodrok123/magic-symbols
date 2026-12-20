extends "res://herramientas/escenario_base.gd"
## 20/12/2026 · F6 DE LA TIERRA: LA TIERRA NO CRUZA EL AGUA, LA SUBE (tanda tierra_identidad, lámina 9, aceptada por Pablo). Sala `tierra_sube_agua` de PtTierra:
##   1 · cada piedra de la tierra sola que se hunde en el estanque sube el nivel (TierraHundida.DESPLAZA_U3) y el nivel subido se queda;
##   2 · con una el agua no llega al canal; con dos rebosa y el sensor del canal abre la reja;
##   3 · las rocas empujadas que se hunden no echan agua (vuelven a su sitio).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_tierra_agua.gd

const RUTA: String = "res://escenas/PruebaPtTierra.tscn"


func _todos(n: Node, clase: String, out: Array) -> void:
	if n.get_script() != null and (n.get_script() as Script).get_global_name() == clase:
		out.append(n)
	for h in n.get_children():
		_todos(h, clase, out)


func _piedra_en(c: Vector2i) -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("tierra")
	lanzador.cooldown_left[0] = 0.0
	lanzador.tinta.actual = 100.0
	lanzador.lanzar_pagina_ya(0, jugador.position, Vector3(0, 0, -1))
	await avanzar(2)
	var p: PiedraTierra = lanzador.piedra_tierra()
	if p == null:
		return
	p.global_position = Terreno3D.centro_de(c, Terreno3D.y_pies(c) + 1.0)
	p.jugador = null
	p.soltar()
	await avanzar_s(0.6)


func _sup(c: Vector2i) -> float:
	return Terreno3D.agua_sim.superficie_en(Terreno3D.centro_de(c, 0.0))


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA)
	Repertoire.unlock_element("tierra")
	Repertoire.activate_all()
	if lanzador == null or jugador == null or Terreno3D.agua_sim == null:
		_ok("escena preparada", false)
		return
	lanzador.lanzamiento_inteligente = false
	(jugador as Jugador3D).vida = 100000.0
	await avanzar_s(4.0)
	var nvs: Array = []
	_todos(get_root(), "NivelAgua3D", nvs)
	var nv: NivelAgua3D = null
	for n in nvs:
		if Terreno3D.es_agua((n as NivelAgua3D).celda + Vector2i(0, 1)):
			nv = n
	_ok("0 PtTierra trae el estanque con su canal", nv != null, "%d sensores" % nvs.size())
	if nv == null:
		return
	var est: Vector2i = nv.celda + Vector2i(0, 2)
	colocar_jugador(est + Vector2i(0, 1))
	await avanzar_s(0.5)
	var s0: float = _sup(est)
	var v0: float = Terreno3D.agua_sim.volumen_total()
	var canal0: float = Terreno3D.agua_sim.profundidad_casilla(nv.celda)
	_ok("0.1 en reposo el canal está seco y la reja cerrada", canal0 < 0.02 and not nv.alcanzado, "canal %.3f" % canal0)

	# --- 1 · una piedra sube el nivel y se queda ---
	await _piedra_en(est)
	await avanzar_s(3.0)
	var s1: float = _sup(est)
	var v1: float = Terreno3D.agua_sim.volumen_total()
	_ok("1.1 una piedra hundida sube el estanque", s1 - s0 > 0.08, "sube %.3f u (%.2f u³)" % [s1 - s0, v1 - v0])
	await avanzar_s(5.0)
	var sup_otra: float = _sup(est + Vector2i(1, -1))
	_ok("1.2 el nivel subido se queda (no se pierde agua)", absf(Terreno3D.agua_sim.volumen_total() - v1) < 0.3 and _sup(est) - s0 > 0.08, "sup %.3f → %.3f (otra casilla %.3f) · vol %.2f → %.2f · absorbido %.2f" % [s1, _sup(est), sup_otra, v1, Terreno3D.agua_sim.volumen_total(), Terreno3D.agua_sim.bal_absorbido])
	_ok("2.1 con una, el agua no llega al canal", not nv.alcanzado, "canal %.3f" % Terreno3D.agua_sim.profundidad_casilla(nv.celda))

	# --- 2 · con dos rebosa ---
	await _piedra_en(est)
	var t: float = 0.0
	while t < 6.0 and not nv.alcanzado:
		await avanzar(3)
		t += 0.1
	_ok("2.2 con dos rebosa al canal y el sensor lo nota", nv.alcanzado, "%.1f s · canal %.3f · estanque +%.3f" % [t, Terreno3D.agua_sim.profundidad_casilla(nv.celda), _sup(est) - s0])

	# --- 3 · las rocas empujadas no echan agua ---
	var d0: float = TierraHundida.desplazado
	TierraHundida.hundir(lanzador, est, 1.0, "roca", false, false)
	_ok("3.1 una roca empujada que se hunde no echa agua", is_equal_approx(TierraHundida.desplazado, d0))
