extends "res://herramientas/escenario_matriz_formas.gd"

## PRUEBA de «la forma cambia lo que pasa» (docs/PLAN_INTERACCIONES_POR_FORMA_2026-12-21.md, F1 y F2). Todo se lanza por el camino real, desde la casilla de al lado.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_formas_interaccion.gd


func _escenario() -> void:
	await _preparar_banco()
	await avanzar_s(1.0)
	_gestos()
	await _llegan()
	await _jarron()
	await _barril()
	await _brasero()
	await _lena()
	await _seta_y_caja()
	await _colmena()
	await _prevision()


## Pone la pieza delante de la jugadora, recién hecha.
func _poner_pieza(pieza: String) -> Node3D:
	_apagar_zonas()
	_limpiar_suelo()
	colocar_jugador(DESDE)
	jugador.set("vida", 9999.0)
	var n: Node3D = _crear(pieza)
	await avanzar(4)
	return n


func _quitar(n: Variant) -> void:
	_apagar_zonas()
	if is_instance_valid(n):
		(n as Node).queue_free()
	Terreno3D.liberar_celda(OBJ)
	await avanzar_s(1.2)


func _tirar(elemento: String, forma: String) -> bool:
	for intento in 3:
		lanzador.tinta.actual = lanzador.tinta.maxima
		var ok: bool = _lanzar_sostenible(elemento) if forma == "haz_sostenido" else lanzar(elemento, FORMAS[forma], Vector3.RIGHT)
		if ok:
			if forma == "haz_sostenido":
				var k: int = 0
				while lanzador._haz_sost.is_empty() and k < 30:
					await process_frame
					k += 1
				if lanzador._haz_sost.is_empty():
					return false
				lanzador._empezar_haz_sostenido()
				if not process_frame.is_connected(_apuntar_a_la_pieza):
					process_frame.connect(_apuntar_a_la_pieza)
			return true
		await avanzar(15)
	print("     · no sale %s (%s): «%s»" % [elemento, forma, lanzador.feedback_text])
	return false


## 01/01/2027: desde el 31/12 el chorro sostenido gira hacia el ratón (`Hechizo.HAZ_GIRA`). Sin nadie que apunte, el ratón se queda donde estuviera y el chorro se
## iba girando fuera de la pieza: las cinco comprobaciones del haz sostenido fallaban sin que el juego hubiera cambiado lo que miden. Mientras hay un chorro
## sostenido, el ratón se lleva cada fotograma a la casilla de la pieza (`OBJ`), como quien apunta.
func _apuntar_a_la_pieza() -> void:
	if lanzador == null or not is_instance_valid(lanzador) or lanzador._haz_sost.is_empty() or lanzador.camara == null:
		return
	var p: Vector3 = Terreno3D.centro_de(OBJ, 0.0)
	var ev := InputEventMouseMotion.new()
	ev.position = root.get_final_transform() * lanzador.camara.unproject_position(Vector3(p.x, float(jugador.call("y_pies_actual")), p.z))
	ev.global_position = ev.position
	Input.parse_input_event(ev)


func _gestos() -> void:
	print("--- 0 · la lectura única de la forma")
	var quiere: Dictionary = {"toque": "toque", "flecha": "flecha", "haz": "haz", "muro": "muro", "muro_avanza": "muro_avanza"}
	for forma in quiere:
		var cuenta: Dictionary = {}
		for g in FORMAS[forma]:
			cuenta[g] = int(cuenta.get(g, 0)) + 1
		var h: Hechizo = Hechizo.construir(load(String(Lanzables.RUNAS["fuego"])) as RuneData, cuenta)
		if forma == "toque":
			h = h.como_toque()
		_ok("0 Materia.gesto(%s) = %s" % [forma, quiere[forma]], Materia.gesto(h) == String(quiere[forma]), Materia.gesto(h))
	_ok("0 sin hechizo no hay gesto", Materia.gesto(null) == "")


func _llegan() -> void:
	print("--- 1 · el toque y el muro quieto llegan a lo que no es Reactivo3D")
	for pieza in ["barril", "jarron", "caja", "seta", "ramas", "colmena", "nido"]:
		for forma in ["toque", "muro", "muro_avanza"]:
			var n: Node3D = await _poner_pieza(pieza)
			var antes: Dictionary = _foto(n)
			await _tirar("fuego", forma)
			await avanzar_s(0.7)
			var bien: bool = not _cambios(antes, _foto(n)).is_empty()
			_ok("1 fuego · %s → %s responde" % [forma, pieza], bien)
			if not bien:
				print("     · jugadora %s · pieza %s · último disparo %s · tinta %.0f · «%s» · zonas %d" % [Terreno3D.celda_de(jugador.global_position), Terreno3D.celda_de(n.global_position), lanzador.ultimo_disparo, lanzador.tinta.actual, lanzador.feedback_text, lanzador._zonas_v2.size()])
			await _quitar(n)


func _jarron() -> void:
	print("--- 2 · jarrón: el toque llena, la flecha rompe")
	for par in [["fuego", "brasas"], ["agua", "agua"]]:
		var j: Rompible3D = await _poner_pieza("jarron") as Rompible3D
		await _tirar(par[0], "toque")
		await avanzar_s(0.7)
		_ok("2 toque de %s: lleno de %s y entero" % par, j.contenido == par[1] and not j.roto_ya and j.get_node_or_null("marca_contenido") != null, "«%s»" % j.contenido)
		_ok("2 y se nombra «%s» en la pista" % par[1], j.nombre_contenido() == par[1])
		await _tirar(par[0], "flecha")
		await avanzar_s(0.8)
		_ok("2 la flecha lo rompe y suelta lo que lleva, una vez", j.roto_ya and j.efecto_aplicado == 1, str(j.efecto_ultimo))
		await _quitar(j)
	for par in [["fuego", "agua"], ["agua", "fuego"]]:
		var j2: Rompible3D = await _poner_pieza("jarron") as Rompible3D
		await _tirar(par[0], "toque")
		await avanzar_s(0.7)
		await _tirar(par[1], "toque")
		await avanzar_s(0.7)
		_ok("2 %s y luego %s se anulan: vuelve a estar vacío y entero" % par, j2.contenido == "" and not j2.roto_ya and j2.get_node_or_null("marca_contenido") == null, "«%s»" % j2.contenido)
		await _tirar(par[1], "flecha")
		await avanzar_s(0.7)
		_ok("2 vacío otra vez, se rompe sin efecto", j2.roto_ya and j2.efecto_aplicado == 0)
		await _quitar(j2)
	# Los jarrones que YA vienen cargados del mapa: el humo y la baba no cambian con un toque; la resina con fuego revienta.
	for par in [["humo", false], ["baba", false], ["resina", true]]:
		_apagar_zonas()
		_limpiar_suelo()
		colocar_jugador(DESDE)
		var j3 := Rompible3D.new()
		j3.preparar(OBJ, "jarron", "nada", 0, false, "", maqueta)
		j3.contenido = par[0]
		j3.name = "jarron_%s" % par[0]
		maqueta.add_child(j3)
		await avanzar(4)
		await _tirar("fuego", "toque")
		await avanzar_s(0.7)
		_ok("2 jarrón de %s + toque de fuego: %s" % [par[0], "revienta" if par[1] else "sigue igual"], j3.roto_ya == bool(par[1]) and j3.contenido == par[0])
		await _quitar(j3)
	# Lanzado con brasas, prende lo que haya donde cae.
	_limpiar_suelo()
	var seto: Reactivo3D = await _poner_pieza("seto") as Reactivo3D
	JarronCargado.romper_en(self, "brasas", seto.global_position, jugador, "lanzado")
	await avanzar_s(0.3)
	_ok("2 las brasas prenden el seto de la casilla donde caen", seto.estado == Reactivo3D.EstadoObj.ARDIENDO)
	await _quitar(seto)


func _cuanto(pieza: String, forma: String, elemento: String = "fuego") -> float:
	var n: Node3D = await _poner_pieza(pieza)
	if not await _tirar(elemento, forma):
		await _quitar(n)
		return -1.0
	var t0: float = reloj.t
	while not _acabado(n) and reloj.t - t0 < 14.0:
		await process_frame
	var t: float = reloj.t - t0
	await _quitar(n)
	# Que se apague este fuego antes de la pieza siguiente: el haz sostenido (nadie lo suelta aquí) seguía vivo y la prendía antes de que le llegara su toque.
	var fin: float = reloj.t + 12.0
	while reloj.t < fin and lanzador.get_children().any(func(h: Node) -> bool: return h is HechizoVivo and not h.is_queued_for_deletion()):
		await avanzar_s(0.2)
	return t


func _barril() -> void:
	print("--- 3 · barril: toque = mecha larga, flecha = mecha, haz sostenido = mecha corta")
	for pieza in ["barril", "barril_pequeno"]:
		var toque: float = await _cuanto(pieza, "toque")
		var flecha: float = await _cuanto(pieza, "flecha")
		var haz: float = await _cuanto(pieza, "haz_sostenido")
		_ok("3 %s: toque %.1f s > flecha %.1f s > haz sostenido %.1f s" % [pieza, toque, flecha, haz], haz > 0.0 and haz < flecha - 0.25 and flecha < toque - 0.8)
	var b: Barril3D = await _poner_pieza("barril") as Barril3D
	await _tirar("fuego", "toque")
	await avanzar_s(0.8)
	await _tirar("agua", "toque")
	await avanzar_s(3.5)
	_ok("3 el toque de agua apaga la mecha larga", not b.explotado and not b.encendido)
	b.encender()
	await avanzar_s(Barril3D.T_MECHA + 0.3)
	_ok("3 y vuelto a encender sin toque arde la mecha de siempre", b.explotado)
	await _quitar(b)


func _brasero() -> void:
	print("--- 4 · brasero: el haz sostenido lo aviva")
	var r: Reactivo3D = await _poner_pieza("brasero") as Reactivo3D
	await _tirar("fuego", "flecha")
	await avanzar_s(1.5)
	_ok("4 la flecha solo lo enciende", r.is_lit and not r.avivado)
	var rango: float = r._luz.omni_range
	_ok("4 el haz sale", await _tirar("fuego", "haz_sostenido"))
	await avanzar_s(2.5)
	_ok("4 sostener el haz lo aviva: alumbra más lejos (%.1f → %.1f u)" % [rango, r._luz.omni_range], r.avivado and r._luz.omni_range > rango * 1.3)
	await avanzar_s(Reactivo3D.AVIVADO_S + 1.5)
	_ok("4 y a los %.0f s vuelve a su llama de siempre, encendido" % Reactivo3D.AVIVADO_S, r.is_lit and not r.avivado and absf(r._luz.omni_range - rango) < 0.05)
	r._avivar()
	r._apagar_fuente()
	await avanzar_s(0.6)
	_ok("4 apagarlo avivado lo apaga del todo", not r.is_lit and not r.avivado)
	await _quitar(r)


func _lena() -> void:
	print("--- 5 · seto y tronco: el haz sostenido seca y consume antes")
	for pieza in ["seto", "tronco"]:
		var flecha: float = await _cuanto(pieza, "flecha")
		var haz: float = await _cuanto(pieza, "haz_sostenido")
		_ok("5 %s: con flecha %.1f s, con haz sostenido %.1f s" % [pieza, flecha, haz], haz > 0.0 and haz < flecha - 1.0)
	var m: Reactivo3D = await _poner_pieza("seto_mojado") as Reactivo3D
	await _tirar("fuego", "flecha")
	await avanzar_s(1.5)
	_ok("5 seto mojado: una flecha solo lo seca", m.estado == Reactivo3D.EstadoObj.SANO and not m.esta_mojado())
	await _quitar(m)
	m = await _poner_pieza("seto_mojado") as Reactivo3D
	await _tirar("fuego", "haz_sostenido")
	await avanzar_s(2.5)
	_ok("5 seto mojado: sosteniendo el haz se seca y prende", not is_instance_valid(m) or m.estado != Reactivo3D.EstadoObj.SANO)
	await _quitar(m)


func _seta_y_caja() -> void:
	print("--- 6 · seta y caja")
	for par in [["toque", "seta_asada"], ["flecha", "seta_asada"], ["haz_sostenido", "carbon"]]:
		var s: Recolectable3D = await _poner_pieza("seta") as Recolectable3D
		await _tirar("fuego", par[0])
		await avanzar_s(3.0)
		_ok("6 seta + fuego (%s) = %s" % par, s.objeto == par[1], s.objeto)
		await _quitar(s)
	var flecha: float = await _cuanto("caja", "flecha")
	var haz: float = await _cuanto("caja", "haz_sostenido")
	_ok("6 caja: con flecha %.1f s, con haz sostenido %.1f s" % [flecha, haz], haz > 0.0 and haz < flecha - 0.5)


func _colmena() -> void:
	print("--- 7 · colmena: el toque la ahúma, la flecha la quema")
	var c: Colmena3D = await _poner_pieza("colmena") as Colmena3D
	await _tirar("fuego", "toque")
	await avanzar_s(1.0)
	_ok("7 toque de fuego: cae el panal, sin enjambre ni veneno", c.estado == "vacia" and c.via_caida == "humo" and not c.soltado.is_empty() and c.enjambres == 0 and c._nube == null)
	await _quitar(c)
	c = await _poner_pieza("colmena") as Colmena3D
	await _tirar("fuego", "flecha")
	await avanzar_s(1.0)
	_ok("7 flecha de fuego: arde, veneno y nada de panal", c.estado == "ardiendo" and c.soltado.is_empty() and c._nube != null)
	await avanzar_s(3.0)
	await _quitar(c)


func _prevision() -> void:
	print("--- 8 · la previsión dice lo mismo que pasa")
	var casos: Array = [["jarron", "fuego", "toque", "llena_brasas"], ["jarron", "agua", "toque", "llena_agua"], ["jarron", "fuego", "flecha", "rompe"], ["barril", "fuego", "toque", "mecha_larga"],
		["barril", "fuego", "flecha", "prende"], ["colmena", "fuego", "toque", "ahuma"], ["colmena", "fuego", "flecha", "arde"], ["caja", "fuego", "flecha", "arde"]]
	for c in casos:
		var n: Node3D = await _poner_pieza(c[0])
		lanzador.select_page(0)
		lanzador.clear_sequence()
		lanzador.place_element(c[1])
		for g in FORMAS[c[2]]:
			lanzador.place_sigil(g)
		lanzador.cooldown_left[0] = 0.0
		lanzador.tinta.actual = lanzador.tinta.maxima
		lanzador.cast_page(0)
		PrevisionHechizo.olvidar()
		var visto: String = "(nada)"
		for e in PrevisionHechizo.prever(lanzador, lanzador._preparado, jugador.position, Vector3.RIGHT):
			if e["nodo"] == n:
				visto = String(e["reaccion"])
		lanzador._salir_modo(true)
		lanzador._preparado = {}
		_ok("8 %s + %s (%s) avisa «%s»" % c, visto == c[3] and PrevisionReaccion3D.ESTILO.has(visto), visto)
		await _quitar(n)
