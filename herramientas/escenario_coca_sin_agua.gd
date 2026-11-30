extends "res://herramientas/escenario_base.gd"
## LA COCA · «DÉJALA SIN AGUA» (escenas/PruebaLagoCocaSinAgua.tscn, enemigos/coca_sin_agua.gd; 30/11, Pablo: «monta la 1 en gris con las cuatro soluciones»).
##   0. la pieza `coca` con `modo=sin_agua` monta las tres pozas calentables, sus mojones y el caño; al empezar las tres están libres y los faroles apagados;
##   1. CALOR: una flecha de fuego DE VERDAD por encima de una poza la calienta (farol encendido, deja de estar libre); con ella asomada ahí, la poza no reacciona;
##   2. el RECHAZO a la vista: sumergida, va hasta la poza caliente, la rechaza («calor») y sale por otra;
##   3. las tres calientes → las tantea y se VARA en el bajío; al volver al agua están frías otra vez;
##   4. MEZCLA: dos tapadas (losa) y una caliente → se vara igual, y al volver al agua las tapas están rotas;
##   5. VACIAR: una flecha de tierra DE VERDAD al caño lo tapona, el lago baja de verdad (la simulación), las pozas quedan secas y se vara; después el lago vuelve a subir;
##   6. lo que ENFRÍA: el agua de la jugadora (flecha de verdad) y el chorro de la Coca al cruzar la poza;
##   7. SE ADAPTA: al cambiar de fase encarece lo más usado (calor: enfría antes; tapas: rompe una por salida y sale por ella; seca: el tapón aguanta menos).
## La cuarta solución (provocar el mordisco con un muro o púas) es la de siempre: la prueba `escenario_coca_lago` (4 y 5).
##   8. SONIDO (30/11, Pablo: «el cambio de fase y cuando evaporan son sonidos molestos»): ni la crecida ni el lago bajando y subiendo tocan el «glu-glu» de llenado de pozo;
##      mientras el agua se mueve suena un único rumor de agua fluyendo, que se apaga al acabar.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/escenario_coca_sin_agua.gd

const RUTA: String = "res://escenas/PruebaLagoCocaSinAgua.tscn"
const POZAS: Array = [Vector2i(2, 6), Vector2i(5, 5), Vector2i(8, 6)]
const BAJIO: Vector2i = Vector2i(4, 6)
const NORTE: Vector3 = Vector3(0, 0, -1)
var co: Coca3D = null
var sa: CocaSinAgua = null
var j: Jugador3D = null


func _poner_jugadora(c: Vector2i) -> void:
	colocar_jugador(c)
	j.vida = 1.0e6
	j._t_inv = 0.0


func _esperar_fase(f: int, max_s: float) -> bool:
	var t: float = 0.0
	while co.fase != f and t < max_s:
		t += await avanzar_s(1.0 / 30.0)
	return co.fase == f


func _farol(c: Vector2i) -> bool:
	return ((sa._piezas[c] as Dictionary)["farol"] as StandardMaterial3D).emission_energy_multiplier > 1.0


## Todo como al principio y ella sumergida, a punto de elegir por dónde sale.
func _de_nuevo() -> void:
	for pl in lanzador._plataformas_tierra.duplicate():
		lanzador._deshacer_plataforma_tierra(pl)
	sa.reiniciar()
	sa.nivel = 1.0
	sa._poner_nivel()
	co._probadas.clear()
	co.usos.clear()
	co.vida = co.vida_max
	co._espera_extra = 0.0
	co._quitar_aviso()
	co._cambiar(Coca3D.Fase.SUMERGIDA)
	await avanzar_s(0.2)


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA, true)
	if maqueta == null or lanzador == null:
		return
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	co = z.nodo("coca") as Coca3D if z != null else null
	j = jugador as Jugador3D
	sa = co.sin_agua if co != null else null
	_ok("0 la pieza `coca` con modo=sin_agua monta las 3 pozas calentables y el caño", sa != null and sa.pozas.size() == 3 and sa.hay_cano and sa.cano == Vector2i(1, 6), str(z.avisos) if z != null else "")
	if sa == null:
		return
	Repertoire.activate_all()
	Hechizo.MURO_POR_GEOMETRIA = true
	Coca3D.FASE_2_VIDA = 0.0                                     # aquí no se le quita vida: que nada la cambie de fase
	Coca3D.FASE_3_VIDA = 0.0
	_poner_jugadora(Vector2i(5, 10))
	await avanzar_s(0.3)
	_ok("0 al empezar las tres pozas están libres y los faroles apagados", co.pozas_libres().size() == 3 and not _farol(POZAS[0]) and not _farol(POZAS[1]) and not _farol(POZAS[2]))

	# --- 1 · una flecha de fuego de verdad calienta la poza ---
	co._quitar_aviso()
	co._cambiar(Coca3D.Fase.SUMERGIDA)
	Coca3D.BAJO_AGUA_S = 999.0                                   # quieta bajo el agua mientras se prueba lo del mundo
	_poner_jugadora(Vector2i(2, 8))
	var salio: bool = await lanzar("fuego", ["flecha"], NORTE)
	await avanzar_s(1.0)
	_ok("1 CALOR: una flecha de fuego de verdad que pasa por encima de la poza (2,6) la calienta: deja de estar libre y su farol se enciende",
		salio and sa.caliente(POZAS[0]) and not co.poza_libre(POZAS[0]) and co.motivo(POZAS[0]) == "calor" and _farol(POZAS[0]) and not _farol(POZAS[1]), "salió %s · calentadas %d" % [str(salio), sa.calentadas])
	var rd_fu: RuneData = load("res://nucleo/fire_rune.tres") as RuneData
	var rd_ag: RuneData = load("res://nucleo/water_rune.tres") as RuneData
	var rd_ti: RuneData = load("res://nucleo/earth_rune.tres") as RuneData
	var hz_fu: Hechizo = Hechizo.construir(rd_fu, {"flecha": 1})
	var hz_ag: Hechizo = Hechizo.construir(rd_ag, {"flecha": 1})
	var hz_ti: Hechizo = Hechizo.construir(rd_ti, {"flecha": 1})
	var zona1: CocaSinAgua.ZonaPoza = sa.get_node("Poza_5_5/Zona") as CocaSinAgua.ZonaPoza
	var reacciona: bool = zona1.spell_reacts(rd_fu, NORTE, hz_fu) and not zona1.spell_reacts(rd_ti, NORTE, hz_ti) and not zona1.spell_reacts(rd_ag, NORTE, hz_ag) and zona1.spell_passes_through()
	co._salir_por(POZAS[1], false)
	await avanzar_s(0.3)
	_ok("1 una poza fría reacciona al fuego (sin pararlo) y no a la tierra ni al agua; con ella asomada ahí no reacciona: los hechizos son para ella",
		reacciona and not zona1.spell_reacts(rd_fu, NORTE, hz_fu))
	var vapor0: CPUParticles3D = (sa._piezas[POZAS[0]] as Dictionary)["vapor"]
	var vida_ini: float = vapor0.lifetime
	sa.calor[POZAS[0]] = CocaSinAgua.CALOR_S * 0.25
	await avanzar_s(0.2)
	_ok("1 el vapor dice lo que le queda de calor: la columna baja (%.2f → %.2f s de subida)" % [vida_ini, vapor0.lifetime], vapor0.emitting and vapor0.lifetime < vida_ini * 0.5)
	Coca3D.BAJO_AGUA_S = 2.5

	# --- 2 · el rechazo a la vista ---
	await _de_nuevo()
	sa.calentar(POZAS[1])
	co.position = Coca3D._centro_agua(POZAS[1])                 # está junto a ella: es la primera que va a comprobar
	co._cambiar(Coca3D.Fase.SUMERGIDA)                          # elige ahora, con la poza ya caliente
	var r0: int = co.rechazos
	var t: float = 0.0
	while co.rechazos == r0 and t < 8.0:
		t += await avanzar_s(1.0 / 30.0)
	var fue_a: Vector3 = co._nado_desde
	var rechazo: bool = co.rechazos == r0 + 1 and co.ultimo_rechazo == "calor" and fue_a.distance_to(Coca3D._centro_agua(POZAS[1])) < 0.1
	var sale: bool = await _esperar_fase(Coca3D.Fase.EMERGE, 10.0)
	_ok("2 con la poza (5,5) caliente va hasta ella, la RECHAZA («calor», en %.1f s) y sale por otra (%s), sin vararse" % [t, str(co.celda)],
		rechazo and sale and co.celda != POZAS[1] and POZAS.has(co.celda) and not co._por_bajio)

	# --- 3 · las tres calientes: se vara ---
	await _de_nuevo()
	var v0: int = co.varadas
	r0 = co.rechazos
	for c in POZAS:
		sa.calentar(c)
	await avanzar_s(0.2)
	var varada: bool = await _esperar_fase(Coca3D.Fase.VARADA, 20.0)
	_ok("3 las TRES calientes: tantea las tres (%d rechazos), no le queda ninguna y se VARA en el bajío, vulnerable (%s)" % [co.rechazos - r0, str(co.ultima_varada)],
		varada and co.varadas == v0 + 1 and co.rechazos == r0 + 3 and co.celda == BAJIO and co.vulnerable() and int(co.ultima_varada.get("calor", 0)) == 3
		and _farol(POZAS[0]) and _farol(POZAS[1]) and _farol(POZAS[2]))
	await _esperar_fase(Coca3D.Fase.HUNDE, Coca3D.VARADA_S + 2.0)
	await avanzar_s(0.2)
	_ok("3 al volver al agua las pozas están frías otra vez (libres las 3, faroles apagados)", co.pozas_libres().size() == 3 and not _farol(POZAS[0]) and not _farol(POZAS[2]))

	# --- 4 · mezcla: dos tapadas y una caliente ---
	await _de_nuevo()
	v0 = co.varadas
	var t1: Array[Vector2i] = [POZAS[0]]
	var t2: Array[Vector2i] = [POZAS[2]]
	lanzador.levantar_plataforma_tierra(t1, 600.0, Terreno3D.alto_suelo)
	lanzador.levantar_plataforma_tierra(t2, 600.0, Terreno3D.alto_suelo)
	sa.calentar(POZAS[1])
	varada = await _esperar_fase(Coca3D.Fase.VARADA, 20.0)
	_ok("4 MEZCLA: dos pozas tapadas con losa y una caliente → se vara igual (%s)" % str(co.ultima_varada),
		varada and co.varadas == v0 + 1 and int(co.ultima_varada.get("tapada", 0)) == 2 and int(co.ultima_varada.get("calor", 0)) == 1)
	await _esperar_fase(Coca3D.Fase.HUNDE, Coca3D.VARADA_S + 2.0)
	await avanzar_s(0.2)
	_ok("4 al volver al agua rompe las tapas: las tres pozas vuelven a estar libres", co.pozas_libres().size() == 3 and not Terreno3D.plataformas_tierra.has(POZAS[0]) and not Terreno3D.plataformas_tierra.has(POZAS[2]))

	# --- 5 · vaciar el lago taponando el caño ---
	await _de_nuevo()
	Coca3D.BAJO_AGUA_S = 999.0
	var sim: AguaSim3D = Terreno3D.agua_sim
	var prof0: float = sim.profundidad_casilla(POZAS[1]) if sim != null else 0.0
	_poner_jugadora(Vector2i(1, 8))
	var salio_t: bool = await lanzar("tierra", ["flecha"], NORTE)
	await avanzar_s(1.0)
	_ok("5 VACIAR: una flecha de tierra de verdad al caño (1,6) lo tapona", salio_t and sa.tapones == 1 and sa.tapon > 0.0 and sa._tapon_nodo.visible and not sa._chorrito.visible, "salió %s" % str(salio_t))
	await avanzar_s(CocaSinAgua.VACIAR_S * (1.0 - CocaSinAgua.NIVEL_SECO) + 0.5)
	var prof1: float = sim.profundidad_casilla(POZAS[1]) if sim != null else 0.0
	_ok("5 el lago BAJA de verdad (la poza del centro: %.2f → %.2f u de agua) y las tres pozas quedan secas, con sus faroles encendidos" % [prof0, prof1],
		sa.seca() and prof1 < prof0 * 0.55 and co.pozas_libres().is_empty() and co.motivo(POZAS[1]) == "seca" and _farol(POZAS[0]) and _farol(POZAS[1]) and _farol(POZAS[2]))
	Coca3D.BAJO_AGUA_S = 2.5
	v0 = co.varadas
	co._cambiar(Coca3D.Fase.SUMERGIDA)
	sa.tapon = 60.0                                             # que el tapón aguante lo que tarde en tantear las tres
	varada = await _esperar_fase(Coca3D.Fase.VARADA, 20.0)
	_ok("5 con el lago seco se vara (%s)" % str(co.ultima_varada), varada and co.varadas == v0 + 1 and int(co.ultima_varada.get("seca", 0)) == 3)
	await _esperar_fase(Coca3D.Fase.HUNDE, Coca3D.VARADA_S + 2.0)
	Coca3D.BAJO_AGUA_S = 999.0
	await avanzar_s(CocaSinAgua.LLENAR_S + 1.0)
	var prof2: float = sim.profundidad_casilla(POZAS[1]) if sim != null else 0.0
	_ok("5 al volver al agua el caño se abre y el lago vuelve a subir (%.2f u)" % prof2, sa.tapon <= 0.0 and is_equal_approx(sa.nivel, 1.0) and prof2 > prof0 * 0.9 and co.pozas_libres().size() == 3)

	# --- 6 · lo que enfría ---
	await _de_nuevo()
	co._cambiar(Coca3D.Fase.SUMERGIDA)
	sa.calentar(POZAS[0])
	_poner_jugadora(Vector2i(2, 8))
	var e0: int = sa.enfriadas
	var salio_a: bool = await lanzar("agua", ["flecha"], NORTE)
	await avanzar_s(1.0)
	_ok("6 el AGUA de la jugadora (flecha de verdad) enfría la poza caliente", salio_a and not sa.caliente(POZAS[0]) and sa.enfriadas == e0 + 1, "salió %s" % str(salio_a))
	sa.calentar(POZAS[0])
	sa.calentar(POZAS[1])
	co._salir_por(POZAS[2], false)
	await avanzar_s(0.2)
	co.dir = Vector3(-1, 0, 0)                                   # el chorro, de la poza (8,6) hacia la (2,6): la del centro (5,5) queda fuera de la línea
	co._largo_u = 20.0
	co._enfriar_con_chorro()
	_ok("6 el CHORRO de la Coca enfría la poza que cruza (2,6) y deja la que no cruza (5,5)", not sa.caliente(POZAS[0]) and sa.caliente(POZAS[1]) and co.pozas_enfriadas == 1)
	Coca3D.BAJO_AGUA_S = 2.5

	# --- 7 · se adapta ---
	await _de_nuevo()
	co.usos = {"calor": 3, "tapada": 1}
	co._adaptarse()
	_ok("7 se ADAPTA al calor: las pozas se enfrían antes (× %.2f) y la cuenta empieza de nuevo" % sa.calor_k, is_equal_approx(sa.calor_k, 0.6) and co.adaptaciones == ["calor"] and co.usos.is_empty())
	co.usos = {"seca": 3}
	co._adaptarse()
	_ok("7 se adapta al lago seco: el tapón aguanta menos (× %.2f)" % sa.tapon_k, is_equal_approx(sa.tapon_k, 0.6))
	co.usos = {"tapada": 3}
	co._adaptarse()
	var solo_tapas: Array[Vector2i] = [POZAS[0], POZAS[1], POZAS[2]]
	for c in solo_tapas:
		var una: Array[Vector2i] = [c]
		lanzador.levantar_plataforma_tierra(una, 600.0, Terreno3D.alto_suelo)
	v0 = co.varadas
	co._cambiar(Coca3D.Fase.SUMERGIDA)
	sale = await _esperar_fase(Coca3D.Fase.EMERGE, 20.0)
	_ok("7 se adapta a las tapas: con las TRES tapadas rompe una y sale por ella (%s), sin vararse; las otras dos siguen tapadas" % str(co.celda),
		co._rompe_tapas and sale and co.varadas == v0 and POZAS.has(co.celda) and not Terreno3D.plataformas_tierra.has(co.celda) and Terreno3D.plataformas_tierra.size() == 2)

	# --- 8 · el sonido del agua que se mueve ---
	await _de_nuevo()
	Coca3D.BAJO_AGUA_S = 999.0
	co._cambiar(Coca3D.Fase.SUMERGIDA)
	Sfx.REGISTRAR = true
	Sfx.CONTEO.clear()
	var callada: bool = co._snd_agua == null or not co._snd_agua.playing
	sa.taponar()
	await avanzar_s(2.0)
	var suena_baja: bool = co._snd_agua != null and co._snd_agua.playing and co._snd_agua.volume_db > Coca3D.AGUA_MUEVE_DB - 1.0
	await avanzar_s(CocaSinAgua.VACIAR_S)
	sa.reiniciar()
	await avanzar_s(CocaSinAgua.LLENAR_S * 0.5)
	var suena_sube: bool = co._snd_agua != null and co._snd_agua.playing and co._snd_agua.volume_db > Coca3D.AGUA_MUEVE_DB - 1.0
	await avanzar_s(CocaSinAgua.LLENAR_S * 0.5 + 2.5)
	var se_apaga: bool = co._snd_agua != null and not co._snd_agua.playing
	_ok("8 el lago baja y vuelve a subir SIN el «glu-glu» de llenado de pozo (%d veces) y con un único rumor de agua fluyendo, que entra, sigue y se apaga al acabar" % int(Sfx.CONTEO.get("llenado", 0)),
		callada and suena_baja and suena_sube and se_apaga and int(Sfx.CONTEO.get("llenado", 0)) == 0)
	Sfx.CONTEO.clear()
	co._crecida_ya(co.inunda)
	await avanzar_s(2.0)
	var suena_crecida: bool = co._snd_agua.playing and co._snd_agua.volume_db > Coca3D.AGUA_MUEVE_DB - 1.0
	await avanzar_s(Coca3D.CRECIDA_ENTRE_S * float(co.inunda.size()) + 4.0)
	_ok("8 la crecida del cambio de fase inunda la orilla (%s es agua) sin «glu-glu» (%d veces), con el mismo rumor, y se apaga" % [str(co.inunda[0]), int(Sfx.CONTEO.get("llenado", 0))],
		Lanzador3D.es_agua(co.inunda[0]) and suena_crecida and not co._snd_agua.playing and int(Sfx.CONTEO.get("llenado", 0)) == 0)
	Sfx.REGISTRAR = false
