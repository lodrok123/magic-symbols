extends "res://herramientas/escenario_base.gd"
## DRUIDA GOBLIN (27/12/2026; enemigos/druida_3d.gd, escenas/PruebaSalaDruida.tscn, mapas/SalaDruida.txt). Sobre la sala real, con sus pilares, sus dos guerreros (quietos) y su charco:
##   1 · sin rituales: con un goblin herido y sin escudo no cura ni escuda;
##   2 · «rodea y acércate»: acaba tapado (línea cortada) a 4–9 u; desde ahí lobea la bola por encima del muro; flanqueado tira una flecha y se cambia; a menos de 3 u huye andando;
##   3 · «muévete y lávate»: nube de 6 s, pilas de 30 s (las del chamán siguen en 10), el agua las quita;
##   4 · «limpia el terreno»: la bola siembra una seta; tope de 3; el fuego la mata, el agua la atasca; al morir él se van;
##   5 · receta/recrear devuelven un Druida3D y el vigía no cuenta las setas.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_druida.gd

const RUTA_SALA: String = "res://escenas/PruebaSalaDruida.tscn"
const ALTO_PARED: float = 1.72          ## PAREDES_STYLESCAPE.ALTO_MURO: lo que la bola tiene que salvar
var _dr: Druida3D = null
var _j: Jugador3D = null


func _pos(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))


func _plano(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func _dist_dr() -> float:
	return _plano(_dr.position - _j.position).length()


func _tapado() -> bool:
	return not Terreno3D.linea_libre(_dr.position, _j.position)


func _sanar() -> void:
	_j.vida = 100000.0
	_j._t_inv = 0.0
	_j._empuje = Vector3.ZERO
	_j.curar_estado("veneno")


func _jugadora(p: Vector3) -> void:
	_j.pj.position = p
	_j.position = p
	_sanar()


## Espera (como mucho `max_s`) a que se cumpla `cond`; true si se cumplió.
func _hasta(cond: Callable, max_s: float) -> bool:
	var t0: float = reloj.t
	while reloj.t - t0 < max_s:
		if bool(cond.call()):
			return true
		await process_frame
	return bool(cond.call())


func _setas_del_mundo() -> Array:
	return get_nodes_in_group("respiradero")


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA_SALA, true)
	if maqueta == null or jugador == null or lanzador == null:
		return
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("0 la sala tiene sus puzles", z != null)
	if z == null:
		return
	await avanzar(10)
	_j = jugador as Jugador3D
	_dr = z.nodo("druida_a") as Druida3D
	_ok("0 la pieza `druida` monta un Druida3D con el modelo del chamán", _dr != null and _dr.pj != null and _dr.pj.id == "goblin_chaman")
	if _dr == null:
		return
	var gs: Array = []
	for n in get_nodes_in_group("combate3d"):
		if n is Combate3D and not (n is Chaman3D):
			gs.append(n)
			(n as Combate3D).quieto = true
	_ok("0 hay dos guerreros goblin", gs.size() == 2, "(%d)" % gs.size())
	_ok("0 nombre, vida 30, masa 0,9, sin defensa, inmune al veneno, tabla `druida`", _dr.nombre == "Druida goblin" and is_equal_approx(_dr.health, 30.0) and is_equal_approx(_dr.masa, 0.9)
		and _dr.defensa == 0.0 and _dr.inmune_a("veneno") and _dr.tabla_botin == "druida")

	# ---- 1 y 2 · sin rituales y cobertura ------------------------------------------------------------------------------
	print("--- 1 · se cubre y no hace rituales")
	var g0: Combate3D = gs[0]
	g0.health = g0.vida_max * 0.2
	_jugadora(_pos(Vector2i(13, 5)))		# a 9 u: dentro del alcance de la flecha
	_ok("1.0 de partida se ven (línea libre)", not _tapado(), "(%.1f u)" % _dist_dr())
	var llego: bool = await _hasta(func() -> bool: return _dr.c_estado == "cubierto", 30.0)
	_ok("1.1 acaba cubierto: algo sólido corta la línea recta con ella", llego and _tapado() and _dr.esta_cubierto(), "(estado %s, celda %s)" % [_dr.c_estado, str(Terreno3D.celda_de(_dr.position))])
	# Su flecha de entrada la empuja (~0,6 u): el sitio se eligió respecto a donde estaba ella entonces, y es ahí donde se mide.
	var d_sitio: float = _plano(_dr.sitio - _pos(Vector2i(13, 5))).length()
	_ok("1.2 el sitio está a 4–9 u de donde estaba ella, y él está en el sitio", d_sitio >= 4.0 and d_sitio <= 9.0 and _plano(_dr.position - _dr.sitio).length() <= 0.45, "(sitio a %.2f u; ahora, empujada por la flecha, %.2f u)" % [d_sitio, _dist_dr()])
	_ok("1.3 al verla le tiró una flecha antes de cubrirse", _dr.flechas >= 1, "(%d)" % _dr.flechas)

	print("--- 2 · la bola por encima del muro")
	_sanar()
	var b0: int = _dr.bolas
	var salio: bool = await _hasta(func() -> bool: return _dr.bolas > b0, 12.0)
	var b: BolaVeneno3D = _dr.ultima_bola
	_ok("2.1 cubierto y sin verla, lanza la bola", salio and b != null and _tapado(), "(bolas %d, estado %s)" % [_dr.bolas, _dr.c_estado])
	if not salio:
		return
	var sobre_muro: int = 0
	var choca: int = 0
	for i in range(1, 100):
		var p: Vector3 = b.punto_en(float(i) / 100.0)
		var c: Vector2i = Terreno3D.celda_de(p)
		if c != Terreno3D.celda_de(b.origen) and Terreno3D.bloqueada(c):
			sobre_muro += 1
			if p.y < Terreno3D.alto_suelo + ALTO_PARED:
				choca += 1
	_ok("2.2 el arco pasa sobre lo sólido sin atravesarlo (muestras sobre muro %d, por debajo de su alto %d)" % [sobre_muro, choca], sobre_muro > 0 and choca == 0)
	_ok("2.3 el aviso en el suelo está donde va a caer", b.aviso != null and is_instance_valid(b.aviso))
	var nubes_antes: Array = NubeVeneno3D.vivas.duplicate()
	var b_destino: Vector3 = b.destino
	var cayo: bool = await _hasta(func() -> bool: return not is_instance_valid(b) or b.llego, 6.0)
	_ok("2.4 la bola llega al otro lado del muro y le da (quieta donde estaba)", cayo and b.acerto, "(destino %s)" % str(Terreno3D.celda_de(b.destino)))
	var nube: NubeVeneno3D = null
	for n in NubeVeneno3D.vivas:
		if not nubes_antes.has(n) and (n as NubeVeneno3D).respiradero == null:
			nube = n
	_ok("2.5 su nube dura 6 s (la bola de siempre, %.0f)" % BolaVeneno3D.T_NUBE, nube != null and is_equal_approx(nube.vida_max, 6.0), "(%.1f)" % (nube.vida_max if nube != null else -1.0))
	_ok("2.6 y donde cae hay una seta suya (nueva, o la que ya sembró ahí una bola anterior)", _dr.setas.any(func(s: Variant) -> bool: return is_instance_valid(s) and _plano((s as Node3D).position - b_destino).length() < Terreno3D.casilla), "(sembradas %d)" % _dr.setas_sembradas)
	var mayor: float = 0.0
	for s in _j._pilas_veneno:
		mayor = maxf(mayor, float(s))
	_ok("2.7 la pila de su veneno dura 30 s (quedan %.1f)" % mayor, mayor > 28.0 and mayor <= 30.0)

	print("--- 3 · flanqueado")
	var flanco: Vector3 = _sitio_que_lo_ve(4.5, 8.0)
	_ok("3.0 hay una casilla desde la que verlo", flanco != Vector3.INF)
	await _hasta(func() -> bool: return _dr.c_estado == "cubierto", 8.0)
	await avanzar_s(Druida3D.T_MIN_RECOLOCA)
	flanco = _sitio_que_lo_ve(4.5, 8.0)
	_dr._cd_flecha = 0.0
	var f0: int = _dr.flechas
	var cob0: int = _dr.coberturas
	_jugadora(flanco)
	var tiro: bool = await _hasta(func() -> bool: return _dr.flechas > f0, 4.0)
	_ok("3.1 al verlo (línea libre) tira una flecha de veneno", tiro, "(estado %s)" % _dr.c_estado)
	var cambio: bool = await _hasta(func() -> bool: return _dr.coberturas > cob0, 5.0)
	_ok("3.2 y luego elige otra cobertura respecto a donde está ella ahora", cambio and _dr.c_estado == "cubriendose" and not Terreno3D.linea_libre(_dr.sitio, _j.position), "(estado %s)" % _dr.c_estado)
	_ok("3.3 solo una flecha por esa vez", _dr.flechas == f0 + 1, "(%d)" % (_dr.flechas - f0))
	_sanar()
	var otra_vez: bool = await _hasta(func() -> bool: return _dr.c_estado == "cubierto", 25.0)
	_ok("3.4 llega y vuelve a estar tapado", otra_vez and _tapado(), "(estado %s, %.1f u)" % [_dr.c_estado, _dist_dr()])

	print("--- 4 · huye")
	await _hasta(func() -> bool: return _dr.c_estado != "lanzando", 5.0)
	_dr.position = _pos(Vector2i(10, 5))
	_dr.sitio = Vector3.INF
	_dr.objetivo = null
	_dr.c_estado = "vigila"
	_jugadora(_dr.position + Vector3(-2.0, 0.0, 0.0))
	_dr._cd_flecha = 0.0
	_dr._cd_bola = 0.0
	await avanzar(3)
	var d0: float = _dist_dr()
	var tiros0: int = _dr.flechas + _dr.bolas
	await avanzar_s(2.0)
	_ok("4.1 con ella a %.1f u huye (estado %s), andando" % [d0, _dr.c_estado], _dr.c_estado == "huyendo" and is_equal_approx(_dr._v_avance, _dr.v_base("walk")))
	_ok("4.2 se aleja (%.2f → %.2f u)" % [d0, _dist_dr()], _dist_dr() > d0 + 0.3)
	_ok("4.3 y mientras huye no ataca", _dr.flechas + _dr.bolas == tiros0)

	print("--- 4b · sin cobertura que valga")
	var min_antes: float = Druida3D.DIST_CUB_MIN
	var max_antes: float = Druida3D.DIST_CUB_MAX
	Druida3D.DIST_CUB_MIN = 500.0
	Druida3D.DIST_CUB_MAX = 501.0
	_dr.position = _pos(Vector2i(17, 6))
	_dr.sitio = Vector3.INF
	_dr.c_estado = "vigila"
	_dr._cd_flecha = 0.0
	_jugadora(_pos(Vector2i(14, 6)))
	var f1: int = _dr.flechas
	var pelea: bool = await _hasta(func() -> bool: return _dr.flechas > f1, 6.0)
	_ok("4b pelea a distancia como el chamán de antes (estado %s)" % _dr.c_estado, pelea)
	Druida3D.DIST_CUB_MIN = min_antes
	Druida3D.DIST_CUB_MAX = max_antes
	_ok("1.4 en todo este rato: ni un ritual, ni escudos, ni curas", _dr.rituales == 0 and _dr.escudos_dados == 0 and _dr.curas_dadas == 0 and g0.escudo_natural == null
		and is_equal_approx(g0.health, g0.vida_max * 0.2))

	# ---- 5 · pilas -----------------------------------------------------------------------------------------------------
	print("--- 5 · pilas y agua")
	_dr.quieto = true
	await avanzar_s(3.0)
	_sanar()
	_j.envenenar_pila()
	_ok("5.1 la pila normal (chamán v2) sigue en 10 s", _j._pilas_veneno.size() == 1 and is_equal_approx(float(_j._pilas_veneno[0]), 10.0))
	_sanar()
	_j.envenenar_pila(Druida3D.PILA_DRUIDA_S)
	await avanzar_s(11.0)
	_ok("5.2 la del druida sigue a los 11 s", _j.pilas_veneno() >= 1)
	_ok("5.3 lavarse la quita", _j.lavar_veneno() and _j.pilas_veneno() == 0)
	_dr._cd_flecha = 0.0
	_jugadora(_pos(Vector2i(11, 2)))
	_dr.position = _pos(Vector2i(17, 2))
	_dr.quieto = false
	_dr.c_estado = "vigila"
	_dr._empezar_lanzar("flecha")
	var dio: bool = await _hasta(func() -> bool: return _j.pilas_veneno() > 0, 6.0)
	_dr.quieto = true
	var dura: float = float(_j._pilas_veneno[0]) if not _j._pilas_veneno.is_empty() else -1.0
	_ok("5.4 su flecha de verdad también deja la pila de 30 s", dio and dura > 28.0, "(%.1f)" % dura)
	var charco: Vector2i = Vector2i(4, 8)
	_j.envenenar_pila(Druida3D.PILA_DRUIDA_S)
	colocar_jugador(charco)
	var limpio: bool = await _hasta(func() -> bool: return _j.pilas_veneno() == 0, 2.0)
	_ok("5.5 pisar el charco de la sala la lava", limpio and Terreno3D.estados.tiene(charco, EstadosSuelo3D.MOJADA))

	# ---- 6 · setas -----------------------------------------------------------------------------------------------------
	print("--- 6 · setas")
	(gs[0] as Combate3D).position = _pos(Vector2i(18, 10))		# fuera del gas y del fuego de esta sección
	(gs[1] as Combate3D).position = _pos(Vector2i(16, 10))
	_jugadora(_pos(Vector2i(2, 2)))
	_dr._marchitar_setas(0.0)
	await avanzar_s(2.0)
	_dr.setas.clear()
	_ok("6.0 sala sin setas", _setas_del_mundo().is_empty(), "(%d)" % _setas_del_mundo().size())
	var sitios: Array = [Vector2i(3, 5), Vector2i(6, 5), Vector2i(9, 5), Vector2i(12, 5)]
	_dr._sembrar(_pos(sitios[0]))
	_dr._sembrar(_pos(sitios[0]) + Vector3(1.0, 0.0, 0.0))
	_ok("6.1 no siembra a menos de una casilla de otra", _dr.setas.size() == 1)
	_dr._sembrar(_pos(sitios[1]))
	_dr._sembrar(_pos(sitios[2]))
	var vieja: Respiradero3D = _dr.setas[0]
	_dr._sembrar(_pos(sitios[3]))
	_ok("6.2 la cuarta retira la más vieja (quedan 3)", _dr.setas.size() == 3 and vieja.marchita and not _dr.setas.has(vieja))
	await avanzar_s(1.0)
	_ok("6.3 y la vieja desaparece", not is_instance_valid(vieja) and _setas_del_mundo().size() == 3)
	_ok("6.4 ninguna seta es un Combate3D ni está en `combate3d`", _dr.setas.all(func(s: Variant) -> bool: return not (s as Node).is_in_group("combate3d") and not ((s as Object) is Combate3D)))
	var s1: Respiradero3D = _dr.setas[0]
	var s2: Respiradero3D = _dr.setas[1]
	_ok("6.5 primera nube a los ~3 s de nacer", s1.exhalaciones == 0)
	await avanzar_s(2.3)
	_ok("6.6 ...y ya ha soltado una, de radio 1 casilla y 4 s", s2.exhalaciones == 1 and s2.ultima != null and is_instance_valid(s2.ultima) and is_equal_approx(s2.ultima.radio, 1.0) and is_equal_approx(s2.ultima.vida_max, 4.0), "(%d)" % s2.exhalaciones)
	# agua
	var agua: RuneData = load("res://nucleo/water_rune.tres") as RuneData
	s2.on_spell_hit(agua)
	var ex: int = s2.exhalaciones
	_ok("6.7 el agua la atasca", not s2.activo and not s2.marchita)
	await avanzar_s(7.0)
	_ok("6.8 ...sin exhalar ni morir", s2.exhalaciones == ex and not s2.activo)
	await avanzar_s(1.5)
	_ok("6.9 ...y a los 8 s vuelve", s2.activo)
	await avanzar_s(6.5)
	_ok("6.10 ...y exhala otra vez", s2.exhalaciones == ex + 1, "(%d)" % s2.exhalaciones)
	# fuego de verdad
	var cs: Vector2i = Terreno3D.celda_de(s1.position)
	colocar_jugador(cs + Vector2i(0, 2))
	var lanzado: bool = await lanzar("fuego", ["flecha"], s1.position - _j.position)
	var arde: bool = await _hasta(func() -> bool: return is_instance_valid(s1) and s1.ardiendo, 3.0)
	_ok("6.11 un hechizo de fuego de verdad la prende", lanzado and arde)
	var fuera: bool = await _hasta(func() -> bool: return not is_instance_valid(s1), 4.0)
	_ok("6.12 arde ~1,5 s, se marchita y se retira", fuera)
	await avanzar_s(8.0)
	_ok("6.13 y no vuelve", _setas_del_mundo().size() == 2, "(%d)" % _setas_del_mundo().size())

	# ---- 7 · receta, vigía y muerte -------------------------------------------------------------------------------------
	print("--- 7 · receta, vigía y muerte")
	_sanar()
	var r: Dictionary = _dr.receta()
	_ok("7.1 receta(): clase «druida»", String(r.get("clase", "")) == "druida", str(r.get("clase", "")))
	r["nombre_nodo"] = "druida_copia"
	var copia: Combate3D = Combate3D.recrear(r, maqueta as Node3D, _j, lanzador)
	_ok("7.2 recrear() devuelve un Druida3D", copia is Druida3D)
	if copia != null:
		copia.retirar()
	_ok("7.3 un chamán no cuenta al druida como aliado (a los dos guerreros sí)", _aliados_de_chaman_sin_druida())
	var vig: Node = z.nodo("vigia_druida") as Node
	_ok("7.4 el vigía aún no está completo", vig != null and not bool(vig.get("completo")))
	for g in gs:
		(g as Combate3D).receive_damage(10000.0)
	_dr.receive_damage(10000.0)
	var vivas: Array = _dr.setas.duplicate()
	var hecho: bool = await _hasta(func() -> bool: return bool(vig.get("completo")), 1.5)
	_ok("7.5 muertos los tres, el vigía da la sala por limpia con las setas aún en pie (no las cuenta)", hecho and not _setas_del_mundo().is_empty(), "(setas %d)" % _setas_del_mundo().size())
	await avanzar_s(Druida3D.T_MARCHITAR_MUERTE + 1.0)
	_ok("7.6 a los 2 s de morir él, sus setas se han ido", vivas.size() == 2 and _setas_del_mundo().is_empty(), "(%d)" % _setas_del_mundo().size())


func _aliados_de_chaman_sin_druida() -> bool:
	var ch: Chaman3D = Chaman3D.invocar_chaman(maqueta as Node3D, _dr.position + Vector3(1.0, 0.0, 0.0), _j, lanzador)
	if ch == null:
		return false
	var bien: bool = not ch.aliados(1000.0).has(_dr) and ch.aliados(1000.0).size() >= 2
	ch.retirar()
	return bien


## Una casilla a `lo`..`hi` u del druida, sin otra cosa en medio (para flanquearlo).
func _sitio_que_lo_ve(lo: float, hi: float) -> Vector3:
	for y in range(1, 11):
		for x in range(1, 20):
			var c := Vector2i(x, y)
			if not Terreno3D.pisable(c, 0, false, 0, false):
				continue
			var p: Vector3 = _pos(c)
			var d: float = _plano(p - _dr.position).length()
			if d >= lo and d <= hi and Terreno3D.linea_libre(_dr.position, p) and Terreno3D.linea_libre(p, _dr.position):
				return p
	return Vector3.INF
