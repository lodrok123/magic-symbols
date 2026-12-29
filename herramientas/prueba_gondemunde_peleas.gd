extends "res://herramientas/escenario_base.gd"
## 22/12/2026 · LAS DOS PELEAS DE LA PRISIÓN MOURA (Pablo: «Sí, dos peleas»): la nave del aljibe (dos guerreros y un arquero) y el último guardia (goblin ardiendo y limo de fuego).
## Con el vaso vacío, a medias y lleno: nacen los que tocan, no se ahogan solos ni tapan las tablas, al morir vuelve el encuentro entero, se gana con dos hechizos distintos y,
## vencido, no vuelve al recargar.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_gondemunde_peleas.gd [-- vacio | medias | lleno | propia | guardia]
const RUTA: String = "res://escenas/PruebaGondPrision.tscn"
const RAMALES: Array = ["gs_acequia", "gs_caneria", "gs_ronda"]
const F_NAVE: String = "gondprision.aljibe.limpio"
const F_GUARDIA: String = "gondprision.gs_calefactor.limpio"
var z: Puzle3D = null


func _escenario() -> void:
	var solo: PackedStringArray = OS.get_cmdline_user_args()
	for caso in [["vacio", 0], ["medias", 2], ["lleno", 3]]:
		if solo.is_empty() or solo.has(String(caso[0])):
			await _nave(String(caso[0]), int(caso[1]))
	if solo.is_empty() or solo.has("propia"):
		await _agua_propia()
	if solo.is_empty() or solo.has("guardia"):
		await _guardia()


func _montar(ramales: int, flags: Array = []) -> void:
	Flags.nuevo()
	Estado.nuevo()
	for i in ramales:
		Flags.i().poner("gondprision.%s.ramal" % RAMALES[i])
	for f in flags:
		Flags.i().poner(String(f))
	if maqueta != null:
		maqueta.queue_free()
		maqueta = null
		await avanzar(8)
	await cargar(RUTA, true)
	z = maqueta.get_node_or_null("Puzles") as Puzle3D
	jugador.set("vida", 1.0e6)
	await avanzar_s(1.0)


func _vivos(v: Node) -> Array:
	return (v.get("vistos") as Array).filter(func(e): return is_instance_valid(e) and not bool((e as Combate3D).muerto))


## Dispara al más cercano con el hechizo dado, desde donde está la jugadora, hasta vencer. Devuelve los segundos, o -1.
func _pelear(v: Node, flag: String, elem: String, glifos: Array, max_s: float) -> float:
	var t: float = 0.0
	while t < max_s:
		if Flags.i().tiene(flag):
			return t
		jugador.set("vida", 1.0e6)
		var cerca: Combate3D = null
		for e in _vivos(v):
			if cerca == null or (e as Node3D).global_position.distance_to(jugador.global_position) < cerca.global_position.distance_to(jugador.global_position):
				cerca = e as Combate3D
		if cerca != null and cerca.global_position.distance_to(jugador.global_position) > (2.2 if glifos.has("linea_x") else 4.5) * Terreno3D.casilla:
			var c: Vector2i = Terreno3D.celda_de(cerca.global_position) + Vector2i(0, 2 if glifos.has("linea_x") else 3)      # el arquero no se acerca: hay que ir a por él (29/12/2026: con el haz, a 2 casillas)
			if not Terreno3D.bloqueada(c) and Terreno3D.agua_sim.profundidad_casilla(c) < 0.2:
				colocar_jugador(c)
				await avanzar(3)
		if cerca != null and is_instance_valid(cerca):
			lanzar(elem, glifos, cerca.global_position - jugador.global_position)
		t += await avanzar_s(0.9)
	return -1.0


func _morir_y_volver() -> void:
	var j: Jugador3D = jugador as Jugador3D
	j.vida = 0.0
	j._morir()
	await avanzar(3)
	j.reaparecer()
	await avanzar_s(3.0)          # reaparece en la entrada del nivel un poco después: antes de eso no se la puede recolocar


func _nave(nombre: String, ramales: int) -> void:
	for modo in [["fuego", ["flecha"]], ["agua", ["flecha"]]]:
		var que: String = "%s/%s" % [nombre, modo[0]]
		await _montar(ramales)
		if ramales > 0:
			await avanzar_s(20.0)                       # que el ramal llene su parte
		var v: Node = z.nodo("vg_nave")
		var todos: Array = _vivos(v)
		var arq: int = todos.filter(func(e): return (e as Combate3D).arquero).size()
		_ok("%s: dos guerreros y un arquero" % que, todos.size() == 3 and arq == 1, "%d, arqueros %d, hondo %.2f" % [todos.size(), arq, Terreno3D.agua_sim.profundidad_casilla(Vector2i(24, 7))])
		if modo[0] == "fuego":
			# Se queda al borde del vaso, delante de las tablas, sin atacar: es donde más fácil sería que alguno cayera.
			colocar_jugador(Vector2i(26, 9))
			var en_vaso: int = 0
			for _i in 15:
				jugador.set("vida", 1.0e6)
				await avanzar_s(1.0)
				for e in _vivos(v):
					var c: Vector2i = Terreno3D.celda_de((e as Node3D).global_position)
					if c.y <= 7 and c.x >= 22 and c.x <= 30:
						en_vaso += 1
			_ok("%s: 15 s de acoso junto al vaso y no se ahoga ninguno" % que, _vivos(v).size() == 3, "quedan %d; veces dentro del vaso %d; estados %s" % [_vivos(v).size(), en_vaso, str(_vivos(v).map(func(e): return (e as Combate3D).estado))])
			var uno: Node = _vivos(v)[0]
			uno.call("receive_damage", 9999.0)
			await avanzar_s(0.5)
			await _morir_y_volver()
			_ok("%s: al morir vuelven los tres" % que, _vivos(v).size() == 3 and int(v.get("reinicios")) == 1 and not Flags.i().tiene(F_NAVE), "%d" % _vivos(v).size())
		colocar_jugador(Vector2i(26, 17))
		var t: float = await _pelear(v, F_NAVE, String(modo[0]), modo[1] as Array, 90.0)
		_ok("%s: se gana" % que, t >= 0.0, "%.0f s, quedan %d" % [t, _vivos(v).size()])
	await _montar(ramales, [F_NAVE])
	_ok("%s: vencida, no vuelve al cargar" % nombre, _vivos(z.nodo("vg_nave")).is_empty())


## 23/12/2026 (playtest de Pablo: «una forma de resolver esto podría ser usar tu agua para llenar la piscina»): haces de agua desde la orilla sur, sin ningún ramal y con dos.
func _agua_propia() -> void:
	for ramales in [0, 2]:
		await _montar(ramales, [F_NAVE])
		if ramales > 0:
			await avanzar_s(20.0)
		colocar_jugador(Vector2i(26, 8))
		await avanzar(5)
		var n: int = 0
		while n < 14 and not Flags.i().tiene("gondprision.aljibe.lleno"):
			await _haz_agua(2.4)
			n += 1
			await avanzar_s(1.5)
			print("   %d ramales, haz %d: %.2f u" % [ramales, n, Terreno3D.agua_sim.profundidad_casilla(Vector2i(24, 7))])
		_ok("propia: con %d ramales se llena con haces de agua" % ramales, Flags.i().tiene("gondprision.aljibe.lleno"), "%d haces" % n)


func _haz_agua(seg: float) -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("agua")
	lanzador.place_sigil("linea_x")
	lanzador.cooldown_left[0] = 0.0
	lanzador.set("tinta", 100.0)
	lanzador.cast_page(0)
	if not lanzador.modo_lanzar:
		return
	var datos: Dictionary = lanzador._preparado
	datos["haz_sostenible"] = true
	lanzador._salir_modo(true)
	lanzador._preparado = {}
	if not lanzador.lanzar_ahora(datos, jugador.position, Vector3(0, 0, -1), false):
		return
	for _i in 60:
		if not lanzador._haz_sost.is_empty() and lanzador._empezar_haz_sostenido():
			break
		await avanzar(1)
	await avanzar_s(seg)
	lanzador._terminar_haz_sostenido("suelta")


func _guardia() -> void:
	for modo in [["agua", ["flecha"]], ["agua", ["linea_x"]], ["fuego", ["flecha"]]]:
		var que: String = "guardia/%s+%s" % [modo[0], "+".join(modo[1])]
		await _montar(0)
		var v: Node = z.nodo("cat5_vg")
		_ok("%s: el goblin y un limo" % que, _vivos(v).size() == 2, str(_vivos(v).size()))
		colocar_jugador(Vector2i(36, 17))
		await avanzar_s(1.0)
		if modo[0] == "agua" and (modo[1] as Array).has("flecha"):
			await _morir_y_volver()
			await avanzar_s(0.5)
			_ok("%s: al morir vuelven los dos" % que, _vivos(v).size() == 2, str(_vivos(v).size()))
			var ca: Combate3D = z.nodo("cat5_ca") as Combate3D
			_ok("%s: el goblin repuesto vuelve ardiendo" % que, ca != null and is_instance_valid(ca) and ca.quemando > 0.0)
			colocar_jugador(Vector2i(36, 17))
		var t: float = await _pelear(v, F_GUARDIA, String(modo[0]), modo[1] as Array, 90.0)
		if modo[0] == "fuego":
			print("   dato: solo con fuego %s (%.0f s, quedan %d)" % ["se gana" if t >= 0.0 else "no se gana", t, _vivos(v).size()])
		else:
			_ok("%s: se gana y se abre la reja" % que, t >= 0.0 and await _abre(), "%.0f s, quedan %d" % [t, _vivos(v).size()])
	await _montar(0, [F_GUARDIA])
	_ok("guardia: vencido, no vuelve al cargar", _vivos(z.nodo("cat5_vg")).is_empty())


func _abre() -> bool:
	for _i in 10:
		if bool(z.nodo("cat5_rj").get("abierta")):
			return true
		await avanzar_s(0.5)
	return false
