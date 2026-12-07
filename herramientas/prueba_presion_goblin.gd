extends "res://herramientas/escenario_base.gd"
## 5/12/2026 · PRESIÓN DE LOS GOBLINS (Pablo: «un goblin no me obliga a esquivar porque lo veo y le ataco antes de que responda»).
## En la ArenaCombate, con la jugadora quieta (o andando de lado) y goblins de verdad:
##   1 un guerrero ARDIENDO (quemadura de 3 s) a 2 casillas llega y le conecta un golpe ANTES de que acabe la quemadura (INTERRUPCION_CONTINUO = 0, CARRERA_GOBLIN);
##   2 un tic de quemadura DURANTE el ataque no cancela el aviso ni el golpe ni deja interrupción;
##   3 el IMPACTO directo de un hechizo sí interrumpe (INTERRUPCION_GOLPE 0,6) y corta el ataque;
##   4 velocidad de persecución del guerrero entre 2,4 y 2,8 u/s; la patrulla (walk) sigue siendo PASO_GOBLIN · zancada / duración;
##   5 arquero a 6 u: del inicio del aviso al impacto entre 1,5 y 2,0 s, aviso visible ≥ 1,0 s; quieta la flecha le da, andando de lado (1,6 u/s) no.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_presion_goblin.gd

const CASILLA_G := Vector2i(11, 10)
var _j: Jugador3D = null


func _guerrero(id: String, c: Vector2i = CASILLA_G) -> Combate3D:
	var r: Dictionary = {"clase": "combate", "id": id, "casa": Terreno3D.centro_de(c, Terreno3D.y_pies(c)), "nombre_nodo": "P_" + id, "nombre": id,
		"debil": "", "resiste": "", "fijo": false, "quieto": false, "premia_tinta": true, "suelta_recogibles": false, "puestos_disparo": [], "puesto_cubierto": Vector3.ZERO, "escudo": false, "coraza": ""}
	var g: Combate3D = Combate3D.recrear(r, maqueta as Node3D, jugador as Jugador3D, lanzador)
	if g != null:
		g.health = 1.0e6
		g.vida_max = 1.0e6
	return g


func _quitar(g: Combate3D) -> void:
	if g != null and is_instance_valid(g):
		g._quitar_aviso()
		g.retirar()


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaArenaCombate.tscn", true)
	if maqueta == null or lanzador == null:
		return
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	for id in ["escudo_a", "escudo_b", "coraza_arena", "limo_brasa_arena"]:
		var n: Node = z.nodo(id) if z != null else null
		if n is Combate3D:
			(n as Combate3D).retirar()
	_j = jugador as Jugador3D
	_j.vida = 1.0e6
	await _caso_ardiendo()
	await _caso_tic_en_ataque()
	await _caso_impacto()
	await _caso_velocidad()
	await _caso_arquero()
	await _caso_quemadura_resistencia()
	print("VALORES: CARRERA_GOBLIN %.2f · INTERRUPCION_CONTINUO %.2f · DESCANSO_GOLPE %.2f · PREPARAR_FLECHA %.2f · VEL_FLECHA %.1f · VEL_ANIM_ARQUERO %.2f · DESCANSO_FLECHA %.2f" % [
		Combate3D.CARRERA_GOBLIN, Combate3D.INTERRUPCION_CONTINUO, Combate3D.DESCANSO_GOLPE, Combate3D.PREPARAR_FLECHA, Combate3D.VEL_FLECHA, Combate3D.VEL_ANIM_ARQUERO, Combate3D.DESCANSO_FLECHA])


## Tiempo (s) hasta que la jugadora quieta pierde vida con un guerrero ardiendo a 2 casillas; INF si no pasa en `max_s`. `quemando_al_golpe` = lo que le quedaba de quemadura.
func _tiempo_hasta_golpe(max_s: float) -> Dictionary:
	var g: Combate3D = _guerrero("goblin_warrior_chibi")
	var res: Dictionary = {"t": INF, "quema": -1.0, "int_max": 0.0}
	if g == null:
		return res
	var junto: Vector3 = g.global_position + Vector3(-2.0 * Terreno3D.casilla, 0.0, 0.0)
	_j.global_position = Vector3(junto.x, g.global_position.y, junto.z)
	_j._t_inv = 0.0
	await avanzar(2)
	var vida0: float = _j.vida
	g.estado = "persigue"
	g.objetivo = _j
	res["prende"] = g.prender_por_contacto(3.0)
	var t0: float = reloj.t
	while reloj.t - t0 < max_s:
		_j.global_position = Vector3(junto.x, _j.global_position.y, junto.z)
		_j._t_inv = 0.0
		await avanzar(1)
		res["int_max"] = maxf(float(res["int_max"]), g.interrupcion)
		if _j.vida < vida0:
			res["t"] = reloj.t - t0
			res["quema"] = g.quemando
			break
	_quitar(g)
	await avanzar(3)
	return res


func _caso_ardiendo() -> void:
	var r: Dictionary = await _tiempo_hasta_golpe(8.0)
	_ok("0 el guerrero prende", bool(r.get("prende", false)))
	_ok("1 el guerrero ardiendo a 2 casillas conecta ANTES de que acabe la quemadura de 3 s (primer daño a los %.2f s, le quedaban %.2f s de quemadura)" % [float(r["t"]), float(r["quema"])],
		float(r["t"]) < 3.0 and float(r["quema"]) > 0.0)
	_ok("1 mientras arde nunca queda interrumpido (interrupcion máx %.2f)" % float(r["int_max"]), float(r["int_max"]) <= Combate3D.INTERRUPCION_CONTINUO + 0.001)
	print("MEDIDA tiempo guerrero ardiendo (a 2 casillas, jugadora quieta) hasta el primer daño: %.2f s" % float(r["t"]))
	# referencia con los valores de antes (no es contrato): cada tic interrumpía 0,3 s, perseguía a ×1,0 y descansaba 1,6 s
	var carrera: float = Combate3D.CARRERA_GOBLIN
	var cont: float = Combate3D.INTERRUPCION_CONTINUO
	Combate3D.CARRERA_GOBLIN = 1.0
	Combate3D.INTERRUPCION_CONTINUO = 0.3
	var viejo: Dictionary = await _tiempo_hasta_golpe(8.0)
	Combate3D.CARRERA_GOBLIN = carrera
	Combate3D.INTERRUPCION_CONTINUO = cont
	_aviso("1 referencia con los valores viejos (CARRERA ×1,0 e interrupción 0,3)", "primer daño: %s s (INF = no llega en 8 s)" % str(snappedf(float(viejo["t"]), 0.01)))
	print("MEDIDA (valores viejos) tiempo hasta el primer daño: %s s" % str(snappedf(float(viejo["t"]), 0.01)))


## Daño total de una quemadura completa (3 s, tics de 3 cada 0,5 s) sobre un guerrero con `debil`/`resiste` dados. Lejos de la jugadora; solo mira la vida.
func _dano_quemadura(debil: String, resiste: String) -> float:
	var g: Combate3D = _guerrero("goblin_warrior_chibi", Vector2i(4, 4))
	if g == null:
		return -1.0
	g.fijar_debilidad(debil, resiste)
	var hp0: float = g.health
	g.quemando = 3.0
	g._tick_fuego = 0.0                           # como al prenderse de verdad: el primer tic cae enseguida, 6 tics en 3 s
	var t0: float = reloj.t
	while reloj.t - t0 < 3.6 and g.quemando > 0.0:
		await avanzar(1)
	await avanzar(2)
	var d: float = hp0 - g.health
	_quitar(g)
	await avanzar(3)
	return d


## T1 (5/12): la quemadura multiplica cada tic por el mismo factor que el impacto (Dano.MULT_RESISTE 0,75 / MULT_DEBIL 1,5).
func _caso_quemadura_resistencia() -> void:
	var normal: float = await _dano_quemadura("", "")
	var res: float = await _dano_quemadura("", "fuego")
	var deb: float = await _dano_quemadura("fuego", "")
	print("MEDIDA quemadura completa: normal %.2f · resiste fuego %.2f · débil fuego %.2f" % [normal, res, deb])
	_ok("T1 goblin normal: quemadura 18 en total (%.2f)" % normal, absf(normal - 18.0) < 0.01)
	_ok("T1 goblin que resiste fuego: 13,5 (%.2f)" % res, absf(res - 13.5) < 0.01)
	_ok("T1 goblin débil al fuego: 27 (%.2f)" % deb, absf(deb - 27.0) < 0.01)


## Un guerrero junto a la jugadora arranca su ataque; se le prende y los tics de quemadura caen durante el aviso.
func _caso_tic_en_ataque() -> void:
	var g: Combate3D = _guerrero("goblin_warrior_chibi")
	if g == null:
		_ok("2 hay guerrero", false)
		return
	var junto: Vector3 = g.global_position + Vector3(-Combate3D.RANGO_ATAQUE * 0.7, 0.0, 0.0)
	_j.global_position = Vector3(junto.x, g.global_position.y, junto.z)
	g.estado = "persigue"
	g.objetivo = _j
	var t: float = 0.0
	while not (g._golpe_pendiente or g._aviso_carga or g._carga > 0.0) and t < 6.0:
		_j.global_position = Vector3(junto.x, _j.global_position.y, junto.z)
		_j._t_inv = 0.0
		t += await avanzar_s(1.0 / 30.0)
	_ok("2 el guerrero empieza a atacar", g._golpe_pendiente or g._aviso_carga or g._carga > 0.0, "%.1f s" % t)
	var av: AvisoAtaque3D = g._aviso
	_ok("2 hay aviso en el suelo", av != null and is_instance_valid(av))
	var vida0: float = _j.vida
	g.quemando = 3.0
	g._tick_fuego = 0.0                           # el tic cae YA, por el camino real (_physics_process → receive_damage con _dano_continuo)
	var hp0: float = g.health
	var cancelado: bool = false
	var int_max: float = 0.0
	var ataque0: int = g._ataque_id
	var t0: float = reloj.t
	while reloj.t - t0 < 1.6 and _j.vida >= vida0:
		_j.global_position = Vector3(junto.x, _j.global_position.y, junto.z)
		_j._t_inv = 0.0
		await avanzar(1)
		int_max = maxf(int_max, g.interrupcion)
		if av != null and is_instance_valid(av) and av.cancelado:
			cancelado = true
	_ok("2 el tic de quemadura sí quitó vida (%.1f)" % (hp0 - g.health), g.health < hp0)
	_ok("2 el tic no cancela el aviso (cancelado %s)" % str(cancelado), not cancelado)
	_ok("2 el tic no deja interrupción (máx %.2f)" % int_max, int_max <= 0.001)
	_ok("2 el golpe llega a la jugadora pese a los tics (%.2f s)" % (reloj.t - t0), _j.vida < vida0)
	_ok("2 el ataque no se reinició (mismo id de ataque)", g._ataque_id == ataque0 or g._ataque_id == ataque0 + 0, "id %d → %d" % [ataque0, g._ataque_id])
	_quitar(g)
	await avanzar(3)
	# Vía carga previa (sin golpe seco): el asesino
	var a: Combate3D = _guerrero("goblin_asesino")
	if a != null and a.pj != null and a.pj.id.begins_with("goblin_asesino"):
		var j2: Vector3 = a.global_position + Vector3(-Combate3D.RANGO_ATAQUE * 0.7, 0.0, 0.0)
		_j.global_position = Vector3(j2.x, a.global_position.y, j2.z)
		a.estado = "persigue"
		a.objetivo = _j
		t = 0.0
		while not (a._aviso_carga or a._golpe_pendiente or a._carga > 0.0) and t < 6.0:
			_j.global_position = Vector3(j2.x, _j.global_position.y, j2.z)
			_j._t_inv = 0.0
			t += await avanzar_s(1.0 / 30.0)
		var av2: AvisoAtaque3D = a._aviso
		a.quemando = 3.0
		a._tick_fuego = 0.0
		var vida1: float = _j.vida
		var canc2: bool = false
		t0 = reloj.t
		while reloj.t - t0 < 2.0 and _j.vida >= vida1:
			_j.global_position = Vector3(j2.x, _j.global_position.y, j2.z)
			_j._t_inv = 0.0
			await avanzar(1)
			if av2 != null and is_instance_valid(av2) and av2.cancelado:
				canc2 = true
		_ok("2 asesino: un tic durante su carga/ataque no cancela el aviso y el golpe llega (%.2f s)" % (reloj.t - t0), av2 != null and not canc2 and _j.vida < vida1)
		_quitar(a)
	else:
		_aviso("2 asesino: sin modelo, caso saltado")
		_quitar(a)
	await avanzar(3)


func _caso_impacto() -> void:
	var g: Combate3D = _guerrero("goblin_warrior_chibi")
	if g == null:
		_ok("3 hay guerrero", false)
		return
	var junto: Vector3 = g.global_position + Vector3(-Combate3D.RANGO_ATAQUE * 0.7, 0.0, 0.0)
	_j.global_position = Vector3(junto.x, g.global_position.y, junto.z)
	g.estado = "persigue"
	g.objetivo = _j
	var t: float = 0.0
	while not g._golpe_pendiente and t < 6.0:
		_j.global_position = Vector3(junto.x, _j.global_position.y, junto.z)
		_j._t_inv = 0.0
		t += await avanzar_s(1.0 / 30.0)
	_ok("3 el guerrero está atacando", g._golpe_pendiente)
	var av: AvisoAtaque3D = g._aviso
	var rune_f: RuneData = load("res://nucleo/fire_rune.tres")
	g.golpe(Hechizo.construir(rune_f, {}), Vector3(1, 0, 0))
	_ok("3 el impacto del hechizo interrumpe %.2f s (INTERRUPCION_GOLPE)" % g.interrupcion, g.interrupcion >= Combate3D.INTERRUPCION_GOLPE - 0.001 and absf(Combate3D.INTERRUPCION_GOLPE - 0.6) < 0.001)
	_ok("3 y le corta el ataque (sin golpe pendiente, aviso quitado)", not g._golpe_pendiente and (av == null or not is_instance_valid(av) or av.cancelado))
	_quitar(g)
	await avanzar(3)


func _caso_velocidad() -> void:
	var g: Combate3D = _guerrero("goblin_warrior_chibi")
	if g == null:
		_ok("4 hay guerrero", false)
		return
	var pasa: float = Combate3D.PASO_GOBLIN * g.zancada_goblin("walk") / g.pj.duracion("walk")
	_ok("4 patrulla (walk) igual que antes: %.3f u/s = PASO_GOBLIN · zancada / duración (%.3f)" % [g.v_base("walk"), pasa], absf(g.v_base("walk") - pasa) < 0.0001)
	var pasr: float = Combate3D.PASO_GOBLIN * g.zancada_goblin("run") / g.pj.duracion("run")
	print("MEDIDA v_base(run) antes %.3f · ahora %.3f u/s" % [pasr, g.v_base("run")])
	# persecución: la jugadora quieta a 7 u por la izquierda; se mide el camino real en 1 s estable
	var lejos: Vector3 = g.global_position + Vector3(-5.5, 0.0, 0.0)          # dentro de RADIO_DETECCION (5,75)
	_j.global_position = Vector3(lejos.x, g.global_position.y, lejos.z)
	_j._t_inv = 0.0
	await avanzar(2)
	g.estado = "persigue"
	g.objetivo = _j
	var t0: float = reloj.t
	var p_ini: Vector3 = Vector3.INF
	var t_ini: float = 0.0
	var p_fin: Vector3 = g.global_position
	var t_fin: float = 0.0
	while reloj.t - t0 < 2.2:
		_j.global_position = Vector3(lejos.x, _j.global_position.y, lejos.z)
		await avanzar(1)
		var tt: float = reloj.t - t0
		if tt >= 0.3 and p_ini == Vector3.INF:
			p_ini = g.global_position
			t_ini = tt
		if tt <= 1.3:
			p_fin = g.global_position
			t_fin = tt
	var v: float = Vector2(p_fin.x - p_ini.x, p_fin.z - p_ini.z).length() / maxf(t_fin - t_ini, 0.001)
	_ok("4 el guerrero persigue a %.2f u/s (entre 2,4 y 2,8; _v_avance %.2f)" % [v, g._v_avance], v >= 2.4 and v <= 2.8)
	print("MEDIDA velocidad de persecución del guerrero: %.2f u/s (velocidad del clip pedida ×%.2f, tope CLIP_ANDAR_MAX %.1f)" % [v, g._v_avance * g.pj.duracion("run") / g.zancada_goblin("run"), Combate3D.CLIP_ANDAR_MAX])
	_quitar(g)
	await avanzar(3)


func _caso_arquero() -> void:
	var c := Vector2i(11, 10)
	# quieta
	var r0: Dictionary = await _disparo_arquero(false)
	_ok("5 arquero (quieta): hay aviso y la flecha da", bool(r0["aviso"]) and float(r0["t_dano"]) < INF, str(r0))
	_ok("5 del inicio del aviso al impacto pasan %.2f s (entre 1,5 y 2,0)" % float(r0["t_dano"]), float(r0["t_dano"]) >= 1.5 and float(r0["t_dano"]) <= 2.0)
	_ok("5 el aviso se ve %.2f s (≥ 1,0)" % float(r0["visible"]), float(r0["visible"]) >= 1.0)
	print("MEDIDA arquero a 6 u: aviso→impacto %.2f s · aviso visible %.2f s · t_impacto declarado %.2f s · clip disparo %.2f s a ×%.2f · suelta a los %.2f s del aviso" % [
		float(r0["t_dano"]), float(r0["visible"]), float(r0["t_decl"]), float(r0["dur"]), Combate3D.VEL_ANIM_ARQUERO, float(r0["t_suelta"])])
	var r1: Dictionary = await _disparo_arquero(true)
	_ok("5 arquero (andando de lado a 1,6 u/s): suelta la flecha (a los %.2f s) y NO le da" % float(r1["t_suelta"]), float(r1["t_suelta"]) < INF and float(r1["t_dano"]) == INF, str(r1))


## Un arquero a 6 u de la jugadora. `anda` = ella recorre un arco a 1,6 u/s (de lado respecto a él). Devuelve tiempos desde que sale el aviso.
func _disparo_arquero(anda: bool) -> Dictionary:
	var res: Dictionary = {"aviso": false, "t_dano": INF, "visible": 0.0, "t_decl": 0.0, "dur": 0.0, "t_suelta": INF}
	var g: Combate3D = _guerrero("goblin_archer_chibi")
	if g == null or not g.arquero:
		_ok("5 hay un arquero", false)
		_quitar(g)
		return res
	var centro: Vector3 = g.global_position
	var ang: float = PI                                        # ella a su izquierda (-x)
	var radio: float = 6.0
	_j.global_position = Vector3(centro.x + cos(ang) * radio, centro.y, centro.z + sin(ang) * radio)
	_j._t_inv = 0.0
	res["dur"] = g.pj.duracion("attack")
	await avanzar(2)
	g.estado = "persigue"
	g.objetivo = _j
	var vida0: float = _j.vida
	var t: float = 0.0
	var t_aviso: float = -1.0
	var av: AvisoAtaque3D = null
	var t_fin_aviso: float = -1.0
	var dt_ult: float = reloj.t
	var limite: float = 7.0
	var t_inicio: float = reloj.t
	while reloj.t - t_inicio < limite:
		var dt: float = reloj.t - dt_ult
		dt_ult = reloj.t
		if anda and t_aviso >= 0.0:
			ang += (1.6 / radio) * dt * -1.0
		_j.global_position = Vector3(centro.x + cos(ang) * radio, _j.global_position.y, centro.z + sin(ang) * radio)
		_j._t_inv = 0.0
		await avanzar(1)
		if t_aviso < 0.0 and g._aviso != null and is_instance_valid(g._aviso):
			av = g._aviso
			t_aviso = reloj.t
			res["aviso"] = true
			res["t_decl"] = av.t_impacto
		if t_aviso >= 0.0 and float(res["t_suelta"]) == INF and g._descanso > 0.0:
			res["t_suelta"] = reloj.t - t_aviso
		if av != null and t_fin_aviso < 0.0 and (not is_instance_valid(av) or av.cancelado):
			t_fin_aviso = reloj.t
			res["visible"] = t_fin_aviso - t_aviso
		if _j.vida < vida0:
			res["t_dano"] = reloj.t - t_aviso
			if t_fin_aviso < 0.0:
				res["visible"] = reloj.t - t_aviso          # el aviso dura hasta el impacto
				t_fin_aviso = reloj.t
			break
		if anda and float(res["t_suelta"]) < INF and reloj.t - t_aviso > float(res["t_suelta"]) + 1.5:
			break
	if t_fin_aviso < 0.0 and av != null:
		res["visible"] = reloj.t - t_aviso
	_quitar(g)
	await avanzar(3)
	return res
