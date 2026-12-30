extends "res://herramientas/base_recorrido_ruta.gd"
## 30/12/2026 · RECORRIDO REAL, TRAMO 1 (I-6): de «Nueva partida» en el menú principal hasta aparecer en Bosque01Prototipo01, con teclas, ratón y hechizos de verdad.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/recorrido_ruta_tramo1.gd
## LÍMITE ACEPTADO (Pablo, 30/12: «Protegida medimso en playtest»): en los combates la VIDA DE LA JUGADORA ESTÁ PROTEGIDA. El daño que ella hace es el real; se imprime
## cuánta vida habría perdido. Que el combate sea justo se mide en los playtests, no aquí.
## Nada más se pone a mano (ni posición, ni flags, ni glifos, ni vida de enemigos, ni puertas). Las posiciones salen del id de cada pieza; el camino se busca solo.
## Deja la partida en user://recorrido_ruta/tramo1.json para el tramo 2. Acaba con «FALLOS: n».

const ARCHIVO: String = "user://recorrido_ruta/tramo1.json"
const BOSQUE: String = "Bosque01Prototipo01"
const TOPE_JEFE: float = 900.0

var _vida_antes_jefe: float = 0.0


func _escenario() -> void:
	var pared: int = Time.get_ticks_msec()
	preparar_entorno()
	await _recorrer()
	parar()
	soltar_proteccion()
	_ok("no ha muerto en ningún momento", _muertes == 0, "fotogramas muerta: %d" % _muertes)
	resumen_pasos()
	print("VIDA que habría perdido en todo el tramo: %.0f" % vida_perdida)
	print("TIEMPO: %.0f s de juego, %.0f s de pared" % [reloj.t, float(Time.get_ticks_msec() - pared) / 1000.0])


func _recorrer() -> void:
	empezar_paso("1 nueva partida desde el menú")
	if not await entrar_desde_menu("nueva"):
		return
	var sellos: Array = Array(Repertoire.active_sigils())
	if not fin_paso(String(mundo.get("nivel")) == "Cueva_Terrafina" and sellos == ["flecha"] and Array(Repertoire.active_elements()) == ["fuego"]
			and Repertoire.max_sigils_per_page == 2 and not _ganado("haz") and not _ganado("muro") and pz.avisos.is_empty(),
			"nivel %s · %s %s · huecos %d · avisos %s" % [mundo.get("nivel"), str(Repertoire.active_elements()), str(sellos), Repertoire.max_sigils_per_page, str(pz.avisos)]):
		return
	for id in ["cats2_vag", "cats2_placa", "puerta_1", "cats9_luz_a", "cats9_luz_b", "puerta_3", "haz_tintero", "haz_raiz_1", "haz_raiz_2", "cofre_m1",
			"muro_raiz_1", "muro_raiz_2", "jefe1", "jefe1_puerta", "jefe1_cofre", "a_salida_2"]:
		if pieza_de(id) == null:
			return

	# Los obstáculos, en el orden en que se vayan pudiendo alcanzar (así el trazado puede cambiar).
	var pendientes: Array = ["vagoneta", "braseros", "tintero", "raices_haz", "cofre_muro", "raices_muro"]
	while not pendientes.is_empty() and not abortado:
		var elegido: String = ""
		for p in pendientes:
			if _alcanzable(String(p)):
				elegido = p
				break
		if elegido == "":
			empezar_paso("2 siguiente obstáculo")
			falla("no se llega a ninguno de los que faltan: %s" % str(pendientes))
			return
		pendientes.erase(elegido)
		match elegido:
			"vagoneta": await _vagoneta()
			"braseros": await _braseros()
			"tintero": await _tintero()
			"raices_haz": await _raices_haz()
			"cofre_muro": await _cofre_muro()
			"raices_muro": await _raices_muro()
	if abortado:
		return
	await _xiganton()
	if abortado:
		return
	await _cofre_y_salida()
	if abortado:
		return
	await _bosque()


func _ganado(glifo: String) -> bool:
	return Flags.i().tiene(Puzle3D.FLAG_GLIFO_GANADO + glifo)


func _cel(id: String) -> Vector2i:
	return pz.pieza(id).celda


func _nodo(id: String) -> Node:
	return pz.nodo(id)


# ------------------------------------------------------------------------------------------------- alcanzabilidad

func _alcanzable(que: String) -> bool:
	match que:
		"vagoneta":
			var s: Vector2i = _sitio_empuje()
			return camino(func(q: Vector2i) -> bool: return q == s) != null
		"braseros":
			return camino(a_tiro(centro(_cel("cats9_luz_a")), 1.5, 3.5)) != null or camino(a_tiro(centro(_cel("cats9_luz_b")), 1.5, 3.5)) != null
		"tintero":
			return camino(junto_a(_cel("haz_tintero"))) != null
		"raices_haz":
			return Repertoire.sigil_active("haz") and not _puestos_haz().is_empty()
		"cofre_muro":
			return camino(junto_a(_cel("cofre_m1"))) != null
		"raices_muro":
			return Repertoire.sigil_active("muro") and not _puestos_muro().is_empty()
	return false


# ------------------------------------------------------------------------------------------------- vagoneta

func _dir_empuje_vagoneta() -> Vector2i:
	var v: Vector2i = (_nodo("cats2_vag").get("celda") as Vector2i)
	var d: Vector2i = _cel("cats2_placa") - v
	return Vector2i(signi(d.x), 0) if absi(d.x) > absi(d.y) else Vector2i(0, signi(d.y))


func _sitio_empuje() -> Vector2i:
	return (_nodo("cats2_vag").get("celda") as Vector2i) - _dir_empuje_vagoneta()


func _vagoneta() -> void:
	empezar_paso("2 la vagoneta a su placa (puerta_1)")
	var puerta: Node = _nodo("puerta_1")
	for intento in 4:
		if bool(puerta.get("abierta")):
			break
		if not await ir_a_celda(_sitio_empuje(), "detrás de la vagoneta"):
			return
		var d: Vector2i = _dir_empuje_vagoneta()
		var t0: float = reloj.t
		while reloj.t - t0 < 15.0 and not bool(puerta.get("abierta")):
			teclas_hacia(Vector3(d.x, 0, d.y), false)
			await process_frame
		parar()
		await avanzar_s(2.0)
	fin_paso(bool(puerta.get("abierta")) and Flags.i().tiene("cueva_terrafina.puerta_1.abierta"), "vagoneta en %s, placa en %s" % [str(_nodo("cats2_vag").get("celda")), str(_cel("cats2_placa"))])


# ------------------------------------------------------------------------------------------------- braseros

func _braseros() -> void:
	empezar_paso("3 los dos braseros (puerta_3)")
	var puerta: Node = _nodo("puerta_3")
	for id in ["cats9_luz_a", "cats9_luz_b"]:
		var b: Node = _nodo(id)
		for intento in 6:
			if bool(b.get("is_lit")) or bool(puerta.get("abierta")):
				break
			var obj: Vector3 = centro(_cel(id))
			var lejos: float = [2.0, 1.5, 2.5, 1.5, 2.0, 1.0][intento]
			if not await ir(a_tiro(obj, lejos, lejos + 0.8), "tiro a " + id, 60.0):
				return
			var salio: bool = await lanzar_real(["flecha"], obj)
			await avanzar_s(2.0)
			print("      flecha a %s desde %s: salió %s, encendido %s" % [id, str(celda_jugador()), salio, b.get("is_lit")])
		if not (bool(b.get("is_lit")) or bool(puerta.get("abierta"))):
			fin_paso(false, "%s no se enciende" % id)
			return
	await avanzar_s(2.0)
	fin_paso(bool(puerta.get("abierta")) and Flags.i().tiene("cueva_terrafina.puerta_3.abierta"))


# ------------------------------------------------------------------------------------------------- haz

func _ceremonia_acabada(n: Node) -> bool:
	var s: Variant = n.get("secuencia")
	return not sin_control() and (s == null or not is_instance_valid(s) or bool(s.get("hecha")))


func _tintero() -> void:
	empezar_paso("4 el tintero del haz")
	if not await ir(junto_a(_cel("haz_tintero")), "el tintero"):
		return
	var t: Node = _nodo("haz_tintero")
	var listo: Callable = func() -> bool: return Repertoire.sigil_active("haz") and _ganado("haz") and _ceremonia_acabada(t)
	var bien: bool = await usar_con_e(listo)
	fin_paso(bien, "%s · haz ganado %s" % [str(Repertoire.active_sigils()), _ganado("haz")])


## Desde dónde un haz coge las dos raíces en fila: [[casilla, objetivo]] alcanzables.
func _puestos_haz() -> Array:
	var a: Vector2i = _cel("haz_raiz_1")
	var b: Vector2i = _cel("haz_raiz_2")
	var d: Vector2i = b - a
	var r: Array = []
	for caso in [[a - d, b], [b + d, a]]:
		var s: Vector2i = caso[0]
		if libre(s) and camino(func(q: Vector2i) -> bool: return q == s) != null:
			r.append(caso)
	return r


func _raices_libres(ids: Array) -> bool:
	return ids.all(func(id: String) -> bool: return not Terreno3D.bloqueada(_cel(id)))


func _quemar(ids: Array, puestos: Callable, glifos: Array) -> bool:
	for intento in 4:
		if _raices_libres(ids):
			return true
		var ps: Array = puestos.call()
		if ps.is_empty():
			return _raices_libres(ids)
		var caso: Array = ps[intento % ps.size()]
		if not await ir_a_celda(caso[0], "frente a las raíces"):
			return false
		var salio: bool = await lanzar_real(glifos, centro(caso[1]))
		var t0: float = reloj.t
		while reloj.t - t0 < 9.0 and not _raices_libres(ids):
			await process_frame
		print("      %s desde %s: salió %s, raíces libres %s" % [str(glifos), str(celda_jugador()), salio, _raices_libres(ids)])
	return _raices_libres(ids)


func _raices_haz() -> void:
	empezar_paso("5 las raíces del haz")
	fin_paso(await _quemar(["haz_raiz_1", "haz_raiz_2"], _puestos_haz, ["linea_x"]))


# ------------------------------------------------------------------------------------------------- muro

func _cofre_muro() -> void:
	empezar_paso("6 el cofre del muro (cofre_m1)")
	if not await ir(junto_a(_cel("cofre_m1")), "cofre_m1"):
		return
	var c: Node = _nodo("cofre_m1")
	var listo: Callable = func() -> bool: return bool(c.get("es_abierto")) and Repertoire.sigil_active("muro") and _ceremonia_acabada(c)
	var bien: bool = await usar_con_e(listo)
	fin_paso(bien and _ganado("muro"), "%s · muro ganado %s" % [str(Repertoire.active_sigils()), _ganado("muro")])


## Raíces una al lado de la otra: se tira de frente, desde delante de cualquiera de las dos, hacia la arena.
func _puestos_muro() -> Array:
	var a: Vector2i = _cel("muro_raiz_1")
	var b: Vector2i = _cel("muro_raiz_2")
	var lado: Vector2i = b - a
	var frente := Vector2i(absi(lado.y), absi(lado.x))
	var jefe: Vector2i = _cel("jefe1")
	if (jefe.x - a.x) * frente.x + (jefe.y - a.y) * frente.y < 0:
		frente = -frente
	var r: Array = []
	for raiz in [a, b]:
		var s: Vector2i = (raiz as Vector2i) - frente
		if libre(s) and camino(func(q: Vector2i) -> bool: return q == s) != null:
			r.append([s, s + frente * 2])
	return r


func _raices_muro() -> void:
	empezar_paso("7 las raíces del muro")
	fin_paso(await _quemar(["muro_raiz_1", "muro_raiz_2"], _puestos_muro, ["linea_z", "linea_z"]))


# ------------------------------------------------------------------------------------------------- Xigantón

func _jefe() -> Combate3D:
	for e in enemigos_vivos():
		if e.get("_jefe_elem") != null:
			return e
	return null


func _xiganton() -> void:
	empezar_paso("8 la arena del Xigantón (presentación)")
	var jefe: Combate3D = _jefe()
	if jefe == null:
		falla("no hay jefe montado")
		return
	var t0: float = reloj.t
	while reloj.t - t0 < 90.0 and (bool(jefe.get("quieto")) or sin_control()):
		if sin_control():
			parar()
			await avanzar(5)
		elif bool(jefe.get("quieto")):
			await ir(a_tiro(jefe.global_position, 0.0, 3.5), "el jefe", 1.0, true)
			await avanzar(2)
	parar()
	if not fin_paso(not bool(jefe.get("quieto")) and not sin_control(), "jefe en %s" % str(Terreno3D.celda_de(jefe.global_position))):
		return
	await _pelea(jefe)


func _enredaderas(jefe: Combate3D) -> Array:
	var r: Array = []
	for v in jefe.get("_vides"):
		if is_instance_valid(v) and (v as Enredadera3D).fase in [Enredadera3D.Fase.VIVA, Enredadera3D.Fase.BROTANDO]:
			r.append(v)
	return r


func _pelea(jefe: Combate3D) -> void:
	empezar_paso("9 vencer al Xigantón")
	var t0: float = reloj.t
	var t_log: float = reloj.t
	var perdida0: float = vida_perdida
	var tiros: Dictionary = {"flecha": 0, "haz": 0, "nucleo": 0, "sin salir": 0}
	while is_instance_valid(jefe) and not jefe.muerto and reloj.t - t0 < TOPE_JEFE:
		if bool(jugador.get("muerto")):
			falla("ha muerto ante el jefe")
			return
		if sin_control():
			parar()
			await pulsar_e()
			continue
		if reloj.t - t_log >= 30.0:
			t_log = reloj.t
			var je0: ElementalJefe = jefe.get("_jefe_elem")
			print("      jefe %.0f/%.0f fase %d · raíces quemadas %d · enredaderas %d · ella %s, él %s · %s · tinta %.0f" % [jefe.health, jefe.vida_max, je0.fase, je0.raices_quemadas,
				_enredaderas(jefe).size(), str(celda_jugador()), str(Terreno3D.celda_de(jefe.global_position)), str(tiros), lanzador.tinta.actual])
		var je: ElementalJefe = jefe.get("_jefe_elem")
		var vides: Array = _enredaderas(jefe)
		var salio: bool = true
		var tipo: String = "flecha"
		if je.de_rodillas():
			# El núcleo solo se hiere con flecha de fuego desde delante.
			var frente: Vector3 = jefe.mirada.normalized()
			var obj: Vector3 = jefe.global_position
			var base_tiro: Callable = a_tiro(obj, 1.5, 4.5)
			var delante: Callable = func(q: Vector2i) -> bool:
				var v: Vector3 = centro(q) - obj
				v.y = 0.0
				return v.normalized().dot(frente) > 0.75 and bool(base_tiro.call(q))
			if not bool(delante.call(celda_jugador())):
				if not await ir(delante, "delante del jefe", 1.2, true):
					await avanzar(3)
				continue
			if not is_instance_valid(je.get("_nucleo")):
				await avanzar(3)
				continue
			tipo = "nucleo"
			salio = await lanzar_real(["flecha"], jefe.global_position)
		elif not vides.is_empty() and Repertoire.sigil_active("haz"):
			vides.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(jugador.global_position) < b.global_position.distance_to(jugador.global_position))
			var v: Node3D = vides[0]
			var tiro: Callable = a_tiro(v.global_position, 0.6, 1.7)
			if not bool(tiro.call(celda_jugador())):
				if not await ir(tiro, "junto a la enredadera", 1.0, true):
					await avanzar(3)
				continue
			tipo = "haz"
			salio = await lanzar_real(["linea_x"], v.global_position)
		else:
			var tiro_j: Callable = a_tiro(jefe.global_position, 1.8, 4.0)
			if not bool(tiro_j.call(celda_jugador())):
				if not await ir(tiro_j, "a tiro del jefe", 1.0, true):
					await avanzar(3)
				continue
			salio = await lanzar_real(["flecha"], jefe.global_position)
		tiros[tipo if salio else "sin salir"] += 1
		await avanzar(2)
	parar()
	var caido: bool = not is_instance_valid(jefe) or jefe.muerto
	print("      XIGANTÓN: %.1f s peleando · tiros %s · vida que habría perdido %.0f" % [reloj.t - t0, str(tiros), vida_perdida - perdida0])
	await avanzar_s(5.0)
	soltar_proteccion()
	var puerta: Node = _nodo("jefe1_puerta")
	fin_paso(caido and Flags.i().tiene("cueva_terrafina.jefe1.limpio") and bool(puerta.get("abierta")),
		"caído %s, vida %.0f · puerta %s · huecos %d" % [caido, 0.0 if caido else jefe.health, puerta.get("abierta"), Repertoire.max_sigils_per_page])


# ------------------------------------------------------------------------------------------------- salida

func _cofre_y_salida() -> void:
	empezar_paso("10 el cofre del jefe (jefe1_cofre)")
	if not await ir(junto_a(_cel("jefe1_cofre")), "jefe1_cofre"):
		return
	var c: Node = _nodo("jefe1_cofre")
	var bien: bool = await usar_con_e(func() -> bool: return bool(c.get("es_abierto")) and not paused and not sin_control())
	if not fin_paso(bien and Flags.i().tiene("cueva_terrafina.jefe1.cofre"), "botín %s" % str(c.get("botin_dado"))):
		return
	empezar_paso("11 con haz, muro y tercer hueco ganados")
	if not fin_paso(_ganado("haz") and _ganado("muro") and Repertoire.sigil_active("haz") and Repertoire.sigil_active("muro") and Repertoire.max_sigils_per_page == 3 and Mejoras.nivel("huecos_glifo") == 1,
			"%s · huecos %d" % [str(Repertoire.active_sigils()), Repertoire.max_sigils_per_page]):
		return
	empezar_paso("12 la salida (a_salida_2)")
	var s: Vector2i = _cel("a_salida_2")
	var t0: float = reloj.t
	while not Niveles.en_curso and reloj.t - t0 < 60.0:
		if not await ir_a_celda(s, "la salida", 60.0):
			return
		await avanzar(15)
	fin_paso(Niveles.en_curso, "casilla %s" % str(s))


func _bosque() -> void:
	empezar_paso("13 aparecer en el Bosque 01")
	if not await esperar_nivel():
		return
	var entrada: Node3D = null
	for e in get_nodes_in_group("entrada_nivel"):
		if mundo.is_ancestor_of(e) and String(e.get("nombre")) == "inicio":
			entrada = e
	var dist: float = -1.0 if entrada == null else Vector2(jugador.position.x - entrada.global_position.x, jugador.position.z - entrada.global_position.z).length() / Terreno3D.casilla
	if not fin_paso(String(mundo.get("nivel")) == BOSQUE and dist >= 0.0 and dist < 1.5 and _ganado("haz") and _ganado("muro") and Repertoire.max_sigils_per_page == 3,
			"nivel %s a %.1f casillas de «inicio» · %s · huecos %d" % [mundo.get("nivel"), dist, str(Repertoire.active_sigils()), Repertoire.max_sigils_per_page]):
		return

	empezar_paso("14 guardar, «Continuar» y que siga todo")
	var antes: Dictionary = instantanea()
	var celda_antes: Vector2i = celda_jugador()
	if not guardar_tramo(ARCHIVO):
		return
	if not await arrancar_desde(ARCHIVO):
		return
	var despues: Dictionary = instantanea()
	var distinto: Array = []
	for k in antes:
		if str(antes[k]) != str(despues.get(k)):
			distinto.append("%s: %s -> %s" % [k, str(antes[k]), str(despues.get(k))])
	print("      guardado: ", antes)
	fin_paso(distinto.is_empty() and (celda_jugador() - celda_antes).length() <= 2.0, "casilla %s -> %s %s" % [str(celda_antes), str(celda_jugador()), str(distinto)])
