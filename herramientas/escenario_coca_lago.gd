extends "res://herramientas/escenario_base.gd"
## LA COCA EN SU ARENA (escenas/PruebaLagoCoca.tscn, mundo/datos_nivel/mapas/LagoCoca.txt): lo que se añadió el 28/11 (Pablo): salpicaduras, mordisco y coletazo por huecos.
##   0. la pieza monta los 3 huecos de la cola, que son agua y admiten la losa (están en `Lanzador3D.pozas_tapables`), y la Coca no emerge por ellos;
##   1. al emerger y al hundirse SALPICA (ella, el arco y la cola);
##   2. con la jugadora LEJOS el primer ataque es el chorro; con la jugadora CERCA (≤ MORDISCO_ALCANCE_CASILLAS) es el MORDISCO: se recoge con un aviso circular donde está la jugadora,
##      se lanza, la hiere si sigue ahí, y queda MORDIDA (cabeza tendida, runa encendida, vulnerable); si la jugadora se aparta, no la hiere;
##   3. un MURO de tierra real (tierra + ᛁ vertical) entre las dos: se estrella, rompe el muro, no hiere a la jugadora y queda ATURDIDA (sin perder vida: DANO_MURO es 0);
##   4. unas PÚAS reales (tierra + ᛁ horizontal) lanzadas hacia ella mientras se recoge: se las clava al lanzarse y queda ATURDIDA (sin perder vida);
##   5. COLETAZO: el segundo ataque, con la jugadora junto a un hueco: aviso circular en el hueco y la cola hiere a quien esté a COLA_RADIO; lejos del hueco no hiere;
##   6. con el hueco TAPADO (tierra + suelo + flecha real desde la casilla de al lado): golpea la tapa, la rompe y queda ATURDIDA (sin perder vida);
##   6b. ATURDIDA enseña la cabeza: tendida hacia la jugadora, la runa encendida y estrellas; el daño entra SOLO por la runa y SOLO con flecha + sello que no sea agua;
##   7. aturdida, pasado ATURDIDA_S se hunde y sigue el ciclo.
##   8. el CHORRO deshace las losas que cruza (la tapa del hueco que queda en su línea) y deja en paz las que no; un muro de tierra delante lo recorta y la losa de detrás se salva.
##   8b. ANTICIPACIÓN: antes de salir elige poza y la hace burbujear AVISO_EMERGE_S, y sale por esa; si se la tapan durante el aviso, elige otra y vuelve a avisar; antes de escupir se echa
##       muy atrás, abre la boca y tiembla.
##   8c. ESCONDERSE, NADAR Y SALIR (referencias de Pablo): al esconderse ya sabe a qué poza va, gira hacia ella y hace un arco por encima del agua; sumergida se la ve nadar (lomos que
##       culebrean entre las dos pozas, siempre sobre agua); al llegar se abre el anillo de aviso en la poza de destino y sale por ahí; y pasa por las tres pozas antes de repetir.
##   8d. CÁMARA: la sala entera cabe en pantalla y la cámara no se mueve aunque la jugadora cruce la sala de punta a punta.
##   8e. BARRA DE VIDA: aparece al emerger por primera vez (con el rótulo) y sigue la vida que le queda; y un muro de tierra lanzado entero sobre agua se rechaza antes de cobrar.
##   9. FASES POR VIDA: la fila de la orilla (cauce seco) se pisa y no es agua; al bajar de 2/3 de vida cambia a la fase 2, se hunde aunque esté aturdida, tarda más en salir y la orilla
##      se INUNDA de verdad (agua del juego); al bajar de 1/3, fase 3: se abre otro hueco de cola, tapable; acecha menos tiempo; `reiniciar` la devuelve a la fase 1 y lo inundado se queda.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/escenario_coca_lago.gd

const RUTA: String = "res://escenas/PruebaLagoCoca.tscn"
const POZAS: Array = [Vector2i(2, 6), Vector2i(5, 5), Vector2i(8, 6)]
const HUECOS: Array = [Vector2i(3, 9), Vector2i(7, 9), Vector2i(5, 8)]
const NORTE: Vector3 = Vector3(0, 0, -1)
var co: Coca3D = null
var j: Jugador3D = null


func _poner_jugadora(c: Vector2i, vida: float = 1000.0) -> void:
	colocar_jugador(c)
	j.vida = vida
	j._t_inv = 0.0


func _esperar_fase(f: int, max_s: float) -> bool:
	var t: float = 0.0
	max_s *= 3.0                                                 # 28/11: los tiempos de la Coca son mucho más largos; esto es solo el tope de espera
	while co.fase != f and t < max_s:
		t += await avanzar_s(1.0 / 30.0)
	return co.fase == f


func _avisos_vivos() -> Array:
	var vivos: Array = []
	for h in co.get_parent().get_children():
		var a: AvisoAtaque3D = h as AvisoAtaque3D
		if a != null and not a.cancelado and not a.is_queued_for_deletion():
			vivos.append(a)
	return vivos


func _limpiar() -> void:
	for pl in lanzador._plataformas_tierra.duplicate():
		lanzador._deshacer_plataforma_tierra(pl)
	for b in lanzador._bloques.duplicate():
		lanzador._deshacer_bloque(b)
	for sv in lanzador._solideces_v2.duplicate():
		if is_instance_valid(sv):
			lanzador._solideces_v2.erase(sv)
			(sv as Node).queue_free()
	await avanzar_s(0.5)


## La Coca, entera, emerge por `poza` y se la deja en ACECHA (con `ataques` ataques ya contados, para elegir cuál toca).
func _emerger(poza: Vector2i, ataques: int = 0) -> void:
	co._quitar_aviso()
	co._cambiar(Coca3D.Fase.SUMERGIDA)
	co.vida = co.vida_max
	co._ataques = ataques
	co._salir_por(poza, false)
	await _esperar_fase(Coca3D.Fase.ACECHA, 2.0)


## Lanza de verdad `elemento` + `glifos` con la jugadora (ya colocada) apuntando a `punto` en la dirección `dir`.
func _lanzar_ya(elemento: String, glifos: Array, punto: Vector3, dir: Vector3) -> bool:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	for g in glifos:
		lanzador.place_sigil(String(g))
	lanzador.cooldown_left[0] = 0.0
	return lanzador.lanzar_pagina_ya(0, punto, dir.normalized())


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA, true)
	if maqueta == null or lanzador == null:
		return
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	co = z.nodo("coca") as Coca3D if z != null else null
	j = jugador as Jugador3D
	_ok("0 la pieza `coca` monta la Coca con sus 3 huecos de cola", co != null and co.huecos.size() == 3 and co.huecos.has(HUECOS[0]) and co.huecos.has(HUECOS[1]) and co.huecos.has(HUECOS[2]), str(z.avisos) if z != null else "")
	if co == null:
		return
	Repertoire.activate_all()
	Hechizo.MURO_POR_GEOMETRIA = true
	var agua_y_tapables: bool = true
	for h in HUECOS:
		agua_y_tapables = agua_y_tapables and Lanzador3D.es_agua(h) and lanzador.pozas_tapables.has(h) and not co.pozas.has(h)
	_ok("0 los huecos son agua, admiten la losa (están en `pozas_tapables`) y no son pozas por las que emerja", agua_y_tapables and co.pozas.size() == 3)

	# --- 1 · salpica al emerger y al hundirse ---
	_poner_jugadora(Vector2i(5, 9))
	co._quitar_aviso()
	co._cambiar(Coca3D.Fase.SUMERGIDA)
	var s0: int = co.salpicaduras
	co._salir_por(POZAS[1], false)
	var s_emerge: int = co.salpicaduras - s0
	_ok("1 al emerger salpica ella, el arco y la cola (%d salpicaduras)" % s_emerge, s_emerge == 3)
	await _esperar_fase(Coca3D.Fase.ACECHA, 2.0)
	var s1: int = co.salpicaduras
	co._cambiar(Coca3D.Fase.HUNDE)
	_ok("1 al hundirse vuelve a salpicar (%d)" % (co.salpicaduras - s1), co.salpicaduras - s1 == 3)

	# --- 2 · lejos: chorro; cerca: mordisco ---
	_poner_jugadora(Vector2i(5, 9))                             # a 4 casillas de la poza (5,5)
	await _emerger(POZAS[1])
	await _esperar_fase(Coca3D.Fase.POSE, 2.5)
	_ok("2 con la jugadora lejos (4 casillas) el primer ataque es el chorro", co.fase == Coca3D.Fase.POSE and co.mordiscos == 0 and co.coletazos == 0)
	_poner_jugadora(Vector2i(2, 8))                             # a 2 casillas de la poza (2,6), con la orilla (2,7) en medio
	await _emerger(POZAS[0])
	var en_pose: bool = await _esperar_fase(Coca3D.Fase.POSE_MORDISCO, 2.5)
	var avisos: Array = _avisos_vivos()
	var av: AvisoAtaque3D = avisos[0] if avisos.size() == 1 else null
	var en_ella: float = Vector2(co._objetivo.x - j.global_position.x, co._objetivo.z - j.global_position.z).length()
	_ok("2 con la jugadora a 2 casillas se recoge para MORDER, con un aviso circular donde está ella (a %.2f u)" % en_ella,
		en_pose and av != null and av.forma == "circulo" and is_equal_approx(av.radio, Coca3D.RADIO_MORDISCO) and en_ella < 0.3)
	var g_sordos: int = co.golpes_sin_efecto
	var rd_f: RuneData = load("res://nucleo/fire_rune.tres") as RuneData
	var v_pose: float = co.vida
	co.on_spell_hit(rd_f, Vector3.LEFT, Hechizo.construir(rd_f, {"flecha": 1}))
	_ok("2 mientras se recoge sigue siendo invulnerable al fuego («Escamas»)", is_equal_approx(co.vida, v_pose) and co.golpes_sin_efecto == g_sordos + 1 and not co.vulnerable())
	var vj: float = j.vida
	await _esperar_fase(Coca3D.Fase.MUERDE, 2.0)
	_ok("2 MUERDE: hiere a la jugadora que sigue en el círculo (DANO_MORDISCO %.0f)" % Coca3D.DANO_MORDISCO, co.fase == Coca3D.Fase.MUERDE and co.mordiscos == 1 and co.mordiscos_jugadora == 1 and j.vida < vj, "vida %.1f → %.1f" % [vj, j.vida])
	await _esperar_fase(Coca3D.Fase.MORDIDA, 2.0)
	await avanzar_s(0.4)
	var punta: Vector3 = co._cabeza.global_transform * Vector3(0.0, 0.0, 0.9)
	var a_objetivo: float = Vector2(punta.x - co._objetivo.x, punta.z - co._objetivo.z).length()
	_ok("2 queda MORDIDA: la cabeza tendida hasta el punto (el morro a %.2f u), la runa encendida y vulnerable" % a_objetivo, co.fase == Coca3D.Fase.MORDIDA and a_objetivo < 0.6 and co._runa_luz > 0.9 and co.vulnerable() and _avisos_vivos().is_empty())
	var v_m: float = co.vida
	var hz_f: Hechizo = Hechizo.construir(rd_f, {"flecha": 1})
	co.golpe_en_runa(rd_f, Vector3.LEFT, hz_f)
	_ok("2 mordida, una flecha de fuego en la runa le quita vida (%.1f)" % hz_f.dano, absf((v_m - co.vida) - hz_f.dano) < 0.01 and hz_f.dano > 0.0)
	var en_hunde: bool = await _esperar_fase(Coca3D.Fase.HUNDE, Coca3D.MORDIDA_S + 1.0)
	_ok("2 pasado MORDIDA_S se recoge y se hunde", en_hunde)
	# la jugadora se aparta durante la pose
	_poner_jugadora(Vector2i(2, 8))
	await _emerger(POZAS[0])
	await _esperar_fase(Coca3D.Fase.POSE_MORDISCO, 2.5)
	_poner_jugadora(Vector2i(1, 10))
	var vj2: float = j.vida
	var m0: int = co.mordiscos_jugadora
	await _esperar_fase(Coca3D.Fase.MUERDE, 2.0)
	_ok("2 si la jugadora se aparta del círculo durante la pose, el mordisco no la hiere", co.fase == Coca3D.Fase.MUERDE and co.mordiscos_jugadora == m0 and is_equal_approx(j.vida, vj2))

	# --- 3 · un muro de tierra entre las dos ---
	await _limpiar()
	_poner_jugadora(Vector2i(2, 8))                             # el muro va en la orilla (2,7), entre las dos
	await avanzar_s(0.2)
	var muro: bool = _lanzar_ya("tierra", ["linea_z"], Terreno3D.centro_de(Vector2i(2, 7), Terreno3D.y_pies(Vector2i(2, 7))), NORTE)
	await avanzar_s(0.8)
	var habia_muro: bool = Terreno3D.altura_en(Vector2i(2, 7)) >= 1
	co.vida = co.vida_max
	co._ataques = 0
	co._quitar_aviso()
	co._cambiar(Coca3D.Fase.SUMERGIDA)
	co._salir_por(POZAS[0], false)
	await _esperar_fase(Coca3D.Fase.POSE_MORDISCO, 3.5)
	var v3: float = co.vida
	var vj3: float = j.vida
	var en_atur: bool = await _esperar_fase(Coca3D.Fase.ATURDIDA, 2.0)
	_ok("3 con un muro de tierra real en medio (salió %s, bloque %s) se ESTRELLA: no pierde vida (%.0f → %.0f), no hiere a la jugadora y queda ATURDIDA" % [str(muro), str(habia_muro), v3, co.vida],
		muro and habia_muro and en_atur and co.choques_muro == 1 and is_equal_approx(v3 - co.vida, Coca3D.DANO_MURO) and is_equal_approx(j.vida, vj3))
	await avanzar_s(0.5)
	_ok("3 … el muro se rompe y, aturdida, es vulnerable con la runa encendida", Terreno3D.altura_en(Vector2i(2, 7)) == 0 and co.vulnerable() and co._runa_luz > 0.9)
	# 6b · aturdida enseña la cabeza y el daño entra solo por la runa, con flecha + sello que no sea agua
	var cab: Vector3 = co._ancla.global_position
	var a_jug: float = Vector2(cab.x - j.global_position.x, cab.z - j.global_position.z).length()
	_ok("6b aturdida ENSEÑA LA CABEZA: tendida hacia la jugadora (a %.1f u de ella), con estrellas, y el volumen de la runa activo" % a_jug,
		co.fase == Coca3D.Fase.ATURDIDA and a_jug < 3.2 and co._estrellas != null and co._estrellas.visible and co._runa_area.collision_layer == Lanzador3D.CAPA_REACTIVO and co._runa_area.spell_reacts(null))
	var rd_fu: RuneData = load("res://nucleo/fire_rune.tres") as RuneData
	var rd_ag: RuneData = load("res://nucleo/water_rune.tres") as RuneData
	var rd_ti: RuneData = load("res://nucleo/earth_rune.tres") as RuneData
	var v_b: float = co.vida
	co.on_spell_hit(rd_fu, Vector3.LEFT, Hechizo.construir(rd_fu, {"flecha": 1}))             # en el cuerpo
	co.golpe_en_runa(rd_ag, Vector3.LEFT, Hechizo.construir(rd_ag, {"flecha": 1}))            # agua en la runa
	co.golpe_en_runa(rd_fu, Vector3.LEFT, Hechizo.construir(rd_fu, {"linea_x": 1}))           # un haz de fuego en la runa
	co.golpe_en_runa(rd_ti, Vector3.LEFT, Hechizo.construir(rd_ti, {"linea_z": 1}))           # un muro de tierra en la runa
	_ok("6b no le quitan vida: una flecha de fuego en el cuerpo, una flecha de AGUA en la runa, ni un haz o un muro (no son flechas) en la runa", is_equal_approx(co.vida, v_b) and co.golpes_runa_sin_efecto >= 3)
	var hz_fu: Hechizo = Hechizo.construir(rd_fu, {"flecha": 1})
	var hz_ti: Hechizo = Hechizo.construir(rd_ti, {"flecha": 1})
	co.golpe_en_runa(rd_fu, Vector3.LEFT, hz_fu)
	co.golpe_en_runa(rd_ti, Vector3.LEFT, hz_ti)
	_ok("6b sí le quitan vida, en la runa: la flecha de fuego (%.1f) y la de tierra (%.1f)" % [hz_fu.dano, hz_ti.dano], absf((v_b - co.vida) - (hz_fu.dano + hz_ti.dano)) < 0.01 and hz_fu.dano > 0.0 and hz_ti.dano > 0.0)
	var v_real: float = co.vida
	var hacia_cab: Vector3 = Vector3(cab.x - j.global_position.x, 0.0, cab.z - j.global_position.z).normalized()
	var salio_fl: bool = await lanzar("fuego", ["flecha"], hacia_cab)
	await avanzar_s(0.8)
	_ok("6b una flecha de fuego DE VERDAD lanzada hacia su cabeza da en la runa y le quita vida (%.1f → %.1f)" % [v_real, co.vida], salio_fl and co.vida < v_real and co.golpes_dano >= 3, "salió %s · golpes en la runa %d" % [str(salio_fl), co.golpes_runa])
	# 6c · 28/11 (Pablo: «impact frames con parpadeo y temblor sutil; espacio para al menos 3 flechas seguidas»)
	var v_guarda: float = co.vida
	var f2: float = Coca3D.FASE_2_VIDA
	var f3: float = Coca3D.FASE_3_VIDA
	Coca3D.FASE_2_VIDA = 0.0                                      # que estas flechas de más no la cambien de fase
	Coca3D.FASE_3_VIDA = 0.0
	co._golpes_ventana = 0
	co._t = 0.5
	var t_antes: float = co._t
	co.golpe_en_runa(rd_fu, Vector3.ZERO, hz_fu)
	var clavada: bool = co._paron > 0.0 and co._blanco()
	await avanzar_s(Coca3D.IMPACTO_PARON_S * 0.6)
	var quieta: bool = is_equal_approx(co._t, t_antes) and co._blanco()
	var blancos: int = 0
	var normales: int = 0
	var movida: float = 0.0
	for _n in range(12):
		await avanzar_s(1.0 / 30.0)
		if co._paron <= 0.0 and co._parpadeo > 0.0:
			if co._blanco():
				blancos += 1
			else:
				normales += 1
			movida = maxf(movida, co._raiz.position.length())
	await avanzar_s(0.3)
	_ok("6c la flecha que la hiere deja un FOTOGRAMA DE IMPACTO: clavada en blanco (su reloj no corre), luego parpadea (%d blancos, %d normales) temblando poco (hasta %.3f u) y vuelve a su sitio" % [blancos, normales, movida],
		clavada and quieta and blancos >= 2 and normales >= 2 and movida > 0.005 and movida <= Coca3D.IMPACTO_SACUDE * 1.5 and co._raiz.position.length() < 0.0001 and not co._blanco() and co._t > t_antes)
	co._golpes_ventana = 0
	var resp0: int = co.respiros
	co._t = Coca3D.ATURDIDA_S - 0.1
	co.golpe_en_runa(rd_fu, Vector3.ZERO, hz_fu)
	var q1: float = Coca3D.ATURDIDA_S - co._t
	co._t = Coca3D.ATURDIDA_S - 0.1
	co.golpe_en_runa(rd_fu, Vector3.ZERO, hz_fu)
	var q2: float = Coca3D.ATURDIDA_S - co._t
	co._t = Coca3D.ATURDIDA_S - 0.4
	co.golpe_en_runa(rd_fu, Vector3.ZERO, hz_fu)
	var q3: float = Coca3D.ATURDIDA_S - co._t
	_ok("6c hay sitio para TRES flechas seguidas: a punto de recogerse, la 1.ª y la 2.ª le dejan %.1f y %.1f s más con la runa encendida (la flecha con sello recarga en %.1f s); la 3.ª ya no alarga (%.1f s)" % [q1, q2, maxf(hz_fu.recarga, hz_ti.recarga), q3],
		co.fase == Coca3D.Fase.ATURDIDA and q1 >= Coca3D.RESPIRO_FLECHA_S - 0.01 and q2 >= Coca3D.RESPIRO_FLECHA_S - 0.01 and q3 < 0.5 and co.respiros == resp0 + 2
		and Coca3D.RESPIRO_FLECHA_S >= maxf(hz_fu.recarga, hz_ti.recarga) + 0.5, "recarga de la flecha de fuego %.2f s y de la de tierra %.2f s" % [hz_fu.recarga, hz_ti.recarga])
	Coca3D.FASE_2_VIDA = f2
	Coca3D.FASE_3_VIDA = f3
	co.vida = v_guarda
	if co.presentacion != null:
		co.presentacion.fijar_vida(co.vida / maxf(co.vida_max, 0.001))
	var hundio: bool = await _esperar_fase(Coca3D.Fase.HUNDE, Coca3D.ATURDIDA_S + 1.0)
	_ok("7 pasado el aturdimiento se hunde y sigue el ciclo", hundio)

	# --- 4 · púas hacia ella mientras se recoge ---
	await _limpiar()
	_poner_jugadora(Vector2i(2, 8))
	await _emerger(POZAS[0])
	await _esperar_fase(Coca3D.Fase.POSE_MORDISCO, 2.5)
	var v4: float = co.vida
	var puas: bool = _lanzar_ya("tierra", ["linea_x"], Terreno3D.centro_de(Vector2i(2, 7), Terreno3D.alto_suelo), NORTE)
	var en_atur4: bool = await _esperar_fase(Coca3D.Fase.ATURDIDA, 2.0)
	_ok("4 unas púas reales (tierra + ᛁ horizontal, salieron %s) hacia ella mientras se recoge: se las clava y queda ATURDIDA, sin perder vida (%.0f → %.0f)" % [str(puas), v4, co.vida],
		puas and en_atur4 and co.empaladas == 1 and v4 - co.vida >= Coca3D.DANO_PUAS - 0.01)
	await _esperar_fase(Coca3D.Fase.HUNDE, Coca3D.ATURDIDA_S + 1.0)

	# --- 5 · coletazo por el hueco ---
	await _limpiar()
	_poner_jugadora(Vector2i(7, 10))                            # junto al hueco (7,9), lejos de la poza (2,6)
	await _emerger(POZAS[0], 1)                                 # el segundo ataque: toca cola
	var en_cola: bool = await _esperar_fase(Coca3D.Fase.COLA_AVISO, 2.5)
	var av_c: Array = _avisos_vivos()
	var p_h: Vector3 = Terreno3D.centro_de(HUECOS[1], 0.0)
	_ok("5 el segundo ataque, con la jugadora junto al hueco (7,9), es el COLETAZO: aviso circular de radio COLA_RADIO en el hueco",
		en_cola and co._hueco == HUECOS[1] and av_c.size() == 1 and (av_c[0] as AvisoAtaque3D).forma == "circulo" and is_equal_approx((av_c[0] as AvisoAtaque3D).radio, Coca3D.COLA_RADIO)
		and Vector2((av_c[0] as AvisoAtaque3D).global_position.x - p_h.x, (av_c[0] as AvisoAtaque3D).global_position.z - p_h.z).length() < 0.1)
	# 28/11 (Pablo: «un burbujeo de anticipación donde va a salir la cola, acompañándolo a la serpiente metiendo la cola por el agua»): el aviso va en dos tiempos.
	var nodo_cola: Node3D = co._lejos.get_node("Cola") as Node3D
	var y_cola0: float = nodo_cola.position.y
	var bur0: int = co.burbujeos
	var sal0: int = co.salpicaduras
	await avanzar_s(Coca3D.COLA_AVISO_S * Coca3D.COLA_METE * 0.7)
	_ok("5 primero LEVANTA la cola del lago (sube %.2f u) y el hueco todavía no burbujea" % (nodo_cola.position.y - y_cola0),
		co.fase == Coca3D.Fase.COLA_AVISO and nodo_cola.position.y - y_cola0 > 0.4 and not co._cola_metida and co.burbujeos == bur0 and not co._anillo.visible)
	await avanzar_s(Coca3D.COLA_AVISO_S * (0.78 - Coca3D.COLA_METE * 0.7))
	var p_anc: Vector3 = co._anillo.global_position
	_ok("5 luego la METE en el agua (salpicón, la cola del lago ya no asoma) y ENTONCES el hueco burbujea (%d) y se abre su anillo" % (co.burbujeos - bur0),
		co.fase == Coca3D.Fase.COLA_AVISO and co._cola_metida and co.salpicaduras == sal0 + 1 and nodo_cola.position.y < y_cola0 - 1.5 and co.burbujeos - bur0 >= 2
		and co._anillo.visible and Vector2(p_anc.x - p_h.x, p_anc.z - p_h.z).length() < 0.1)
	var vj5: float = j.vida
	_poner_jugadora(Vector2i(7, 10), vj5)
	j.global_position = Terreno3D.centro_de(HUECOS[1], j.global_position.y) + Vector3(0.0, 0.0, 1.6)      # al borde del hueco, dentro del radio
	await _esperar_fase(Coca3D.Fase.COLA_GOLPE, 2.0)
	_ok("5 la cola sale por el hueco y hiere a la jugadora que está a menos de COLA_RADIO (DANO_COLA %.0f)" % Coca3D.DANO_COLA, co.fase == Coca3D.Fase.COLA_GOLPE and co.coletazos == 1 and co.coletazos_jugadora == 1 and j.vida < vj5,
		"vida %.1f → %.1f · fase %d · coletazos %d · a la jugadora %d" % [vj5, j.vida, co.fase, co.coletazos, co.coletazos_jugadora])
	await avanzar_s(0.2)
	_ok("5 … y se ve la cola en el hueco (y no hay golpe a la tapa)", co._cola_hueco != null and co._cola_hueco.visible and co.golpes_tapa == 0
		and Vector2(co._cola_hueco.global_position.x - p_h.x, co._cola_hueco.global_position.z - p_h.z).length() < 0.1)
	await _esperar_fase(Coca3D.Fase.HUNDE, 2.0)
	_poner_jugadora(Vector2i(7, 10))
	await _emerger(POZAS[0], 1)
	await _esperar_fase(Coca3D.Fase.COLA_AVISO, 2.5)
	_poner_jugadora(Vector2i(4, 10))                            # se aparta 3 casillas
	var vj6: float = j.vida
	var c0: int = co.coletazos_jugadora
	await _esperar_fase(Coca3D.Fase.COLA_GOLPE, 2.0)
	_ok("5 si la jugadora se aparta del hueco, el coletazo no la hiere", co.coletazos_jugadora == c0 and is_equal_approx(j.vida, vj6))
	await _esperar_fase(Coca3D.Fase.HUNDE, 2.0)
	_poner_jugadora(Vector2i(1, 7))                             # a más de COLA_ALCANCE_CASILLAS de los tres huecos y lejos de la poza (8,6)
	await _emerger(POZAS[2], 1)
	await _esperar_fase(Coca3D.Fase.POSE, 2.5)
	_ok("5 sin ningún hueco a COLA_ALCANCE_CASILLAS de la jugadora, el segundo ataque es el chorro", co.fase == Coca3D.Fase.POSE, "fase %d · hueco cercano %s" % [co.fase, str(co.hueco_cercano())])

	# --- 6 · el hueco tapado ---
	await _limpiar()
	co._quitar_aviso()
	co._cambiar(Coca3D.Fase.SUMERGIDA)
	_poner_jugadora(Vector2i(7, 10))                            # la casilla de al sur del hueco (7,9), mirando al norte
	await avanzar_s(0.3)
	var tapa: bool = _lanzar_ya("tierra", ["suelo", "flecha"], Terreno3D.centro_de(HUECOS[1], Terreno3D.alto_suelo), NORTE)
	await avanzar_s(0.6)
	_ok("6 tierra + suelo + flecha real desde la casilla de al lado TAPA el hueco (7,9) con una losa", tapa and co.hueco_tapado(HUECOS[1]), "salió %s · losas %s" % [str(tapa), str(Terreno3D.plataformas_tierra.keys())])
	# 28/11 (playtest de Pablo): tierra + suelo SIN flecha, de pie junto al hueco y mirándolo, también lo tapa. Mirando a suelo firme, desde el 7/12 crea el suelo (el escalón pisable) en la casilla de DELANTE.
	await _limpiar()
	_poner_jugadora(Vector2i(7, 10))
	await avanzar_s(0.3)
	var capa: bool = _lanzar_ya("tierra", ["suelo"], Terreno3D.centro_de(Vector2i(7, 10), Terreno3D.alto_suelo), Vector3(1, 0, 0))
	await avanzar_s(0.6)
	_ok("6 tierra + suelo sin flecha mirando a suelo firme (al este) crea el suelo en la casilla de delante (8,10), no a los pies, y no tapa el hueco",
		capa and not co.hueco_tapado(HUECOS[1]) and Terreno3D.plataformas_tierra.size() == 1 and Terreno3D.plataformas_tierra.has(Vector2i(8, 10)),
		"salió %s · losas %s" % [str(capa), str(Terreno3D.plataformas_tierra.keys())])
	await _limpiar()
	var tapa_sola: bool = _lanzar_ya("tierra", ["suelo"], Terreno3D.centro_de(HUECOS[1], Terreno3D.alto_suelo), NORTE)
	await avanzar_s(0.6)
	_ok("6 tierra + suelo SIN flecha, de pie junto al hueco (7,9) y mirándolo, lo TAPA con una losa", tapa_sola and co.hueco_tapado(HUECOS[1]), "salió %s · losas %s" % [str(tapa_sola), str(Terreno3D.plataformas_tierra.keys())])
	co.vida = co.vida_max
	co._ataques = 1
	co._salir_por(POZAS[0], false)
	await _esperar_fase(Coca3D.Fase.COLA_AVISO, 3.5)
	var sigue_tapado: bool = co.hueco_tapado(HUECOS[1])
	var v6: float = co.vida
	var vj7: float = j.vida
	var en_atur6: bool = await _esperar_fase(Coca3D.Fase.ATURDIDA, 2.0)
	_ok("6 con el hueco tapado (la losa seguía: %s) la cola GOLPEA LA TAPA: no pierde vida (%.0f → %.0f), no hiere a la jugadora y queda ATURDIDA" % [str(sigue_tapado), v6, co.vida],
		sigue_tapado and en_atur6 and co.golpes_tapa == 1 and is_equal_approx(v6 - co.vida, Coca3D.DANO_TAPA) and is_equal_approx(j.vida, vj7))
	await avanzar_s(0.4)
	_ok("6 … la tapa se rompe (el hueco vuelve a estar abierto) y, aturdida, es vulnerable", not co.hueco_tapado(HUECOS[1]) and co.vulnerable())
	await _limpiar()

	# --- 8 · el chorro deshace las losas que cruza ---
	co._quitar_aviso()
	co._cambiar(Coca3D.Fase.SUMERGIDA)
	var en_linea: Array[Vector2i] = [HUECOS[2]]                 # (5,8): en la línea de la poza (5,5) a la jugadora en (5,10)
	var fuera: Array[Vector2i] = [HUECOS[1]]                    # (7,9): a un lado
	lanzador.levantar_plataforma_tierra(en_linea, 600.0, Terreno3D.alto_suelo)
	lanzador.levantar_plataforma_tierra(fuera, 600.0, Terreno3D.alto_suelo)
	_poner_jugadora(Vector2i(5, 10))
	await _emerger(POZAS[1])
	var r0: int = co.losas_rotas
	await _esperar_fase(Coca3D.Fase.CHORRO, 3.5)
	await avanzar_s(0.3)
	_ok("8 el chorro DESHACE la losa que cruza (la tapa del hueco (5,8), en su línea) y deja la del hueco (7,9), que está a un lado (losas rotas %d)" % (co.losas_rotas - r0),
		co.fase == Coca3D.Fase.CHORRO and co.losas_rotas - r0 == 1 and not co.hueco_tapado(HUECOS[2]) and co.hueco_tapado(HUECOS[1]), "losas %s" % str(Terreno3D.plataformas_tierra.keys()))
	await _esperar_fase(Coca3D.Fase.HUNDE, 2.0)
	# con un muro de tierra delante, la losa de detrás se salva
	await _limpiar()
	co._quitar_aviso()
	co._cambiar(Coca3D.Fase.SUMERGIDA)
	_poner_jugadora(Vector2i(5, 9))
	await avanzar_s(0.3)
	var muro8: bool = _lanzar_ya("tierra", ["linea_z"], Terreno3D.centro_de(Vector2i(5, 7), Terreno3D.y_pies(Vector2i(5, 7))), NORTE)
	await avanzar_s(0.8)
	lanzador.levantar_plataforma_tierra(en_linea, 600.0, Terreno3D.alto_suelo)
	_poner_jugadora(Vector2i(5, 10))
	await _emerger(POZAS[1])
	var r1: int = co.losas_rotas
	await _esperar_fase(Coca3D.Fase.CHORRO, 3.5)
	await avanzar_s(0.3)
	_ok("8 con un muro de tierra real delante (salió %s, en (5,7)) el chorro se recorta (%.1f u) y la losa de detrás se salva" % [str(muro8), co._largo_u],
		muro8 and co.chorro_cortado() and co._largo_u < 2.2 * Terreno3D.casilla and co.losas_rotas == r1 and co.hueco_tapado(HUECOS[2]))
	await _limpiar()

	# --- 8b · anticipación (28/11, Pablo: «falta más anticipación, todo es muy rápido. Haz movimientos exagerados») ---
	_poner_jugadora(Vector2i(5, 10))
	co._quitar_aviso()
	co.vida = co.vida_max
	co._ataques = 0
	co._espera_extra = 0.0
	co._cambiar(Coca3D.Fase.SUMERGIDA)
	var av0: int = co.avisos_salida
	var bu0: int = co.burbujeos
	var em0: int = co.emergencias
	await avanzar_s(Coca3D.BAJO_AGUA_S + 0.5)
	var anunciada: Vector2i = co._proxima
	_ok("8b antes de salir AVISA: a mitad del aviso ya ha elegido poza %s, la hace burbujear (%d salpicaduras) y sigue sumergida" % [str(anunciada), co.burbujeos - bu0],
		co.fase == Coca3D.Fase.SUMERGIDA and co.avisos_salida == av0 + 1 and co.burbujeos - bu0 >= 2 and POZAS.has(anunciada) and co.emergencias == em0)
	var t_av: float = reloj.t
	await _esperar_fase(Coca3D.Fase.EMERGE, 2.0)
	var aviso_duro: float = reloj.t - t_av + 0.5
	_ok("8b … y sale por la poza anunciada, AVISO_EMERGE_S después (%.2f s de %.1f)" % [aviso_duro, Coca3D.AVISO_EMERGE_S], co.celda == anunciada and absf(aviso_duro - Coca3D.AVISO_EMERGE_S) < 0.15)
	await _esperar_fase(Coca3D.Fase.POSE, Coca3D.EMERGE_S + Coca3D.ACECHA_S + 1.0)
	await avanzar_s(Coca3D.POSE_S * 0.92)
	var atras: float = co._pose[3].z
	_ok("8b antes de escupir se echa MUY atrás (el final del cuello a %.2f u por detrás de la poza y a %.2f de alto), abre la boca (%.2f rad) y tiembla (%.3f u)" % [-atras, co._pose[3].y, co._apertura, co._tiembla],
		co.fase == Coca3D.Fase.POSE and atras < -1.5 and co._pose[3].y > 3.0 and co._apertura > 0.3 and co._tiembla > 0.05)
	# 28/11 (Pablo: «un bucle para que parezca que abre la boca cuando escupe»): durante el chorro la mandíbula boquea, siempre bien abierta.
	await _esperar_fase(Coca3D.Fase.CHORRO, 2.0)
	await avanzar_s(0.2)
	var boca_min: float = 9.0
	var boca_max: float = 0.0
	var cambios_boca: int = 0
	var antes_b: float = co._apertura
	var sube_b: bool = true
	var t_b: float = 0.0
	while t_b < 0.7 and co.fase == Coca3D.Fase.CHORRO:
		t_b += await avanzar_s(1.0 / 30.0)
		boca_min = minf(boca_min, co._apertura)
		boca_max = maxf(boca_max, co._apertura)
		var ahora_sube: bool = co._apertura > antes_b
		if ahora_sube != sube_b:
			cambios_boca += 1
		sube_b = ahora_sube
		antes_b = co._apertura
	_ok("8b mientras escupe BOQUEA en bucle: la boca va de %.2f a %.2f rad (nunca cerrada) y cambia de sentido %d veces en %.1f s" % [boca_min, boca_max, cambios_boca, t_b],
		boca_min > 0.45 and boca_max - boca_min > 0.3 and cambios_boca >= 3)
	await _esperar_fase(Coca3D.Fase.HUNDE, 3.0)
	# le tapan la poza anunciada durante el aviso
	co._quitar_aviso()
	co._cambiar(Coca3D.Fase.SUMERGIDA)
	await avanzar_s(Coca3D.BAJO_AGUA_S + 0.4)
	var anunciada2: Vector2i = co._proxima
	var tapa2: Array[Vector2i] = [anunciada2]
	lanzador.levantar_plataforma_tierra(tapa2, 600.0, Terreno3D.alto_suelo)
	await _esperar_fase(Coca3D.Fase.EMERGE, 4.0)
	_ok("8b si le tapan la poza anunciada %s durante el aviso, elige otra y vuelve a avisar: sale por %s" % [str(anunciada2), str(co.celda)],
		co.fase == Coca3D.Fase.EMERGE and co.celda != anunciada2 and POZAS.has(co.celda) and co.avisos_salida >= av0 + 3)
	await _limpiar()

	# --- 8c · esconderse, nadar y salir (28/11, con las dos referencias de Pablo) ---
	_poner_jugadora(Vector2i(5, 10))
	co._quitar_aviso()
	co.vida = co.vida_max
	co._ataques = 0
	co._espera_extra = 0.0
	co._cambiar(Coca3D.Fase.SUMERGIDA)
	co._salir_por(POZAS[0], false)
	await _esperar_fase(Coca3D.Fase.ACECHA, 2.0)
	var nados0: int = co.nados
	var origen_n: Vector3 = co.global_position
	co._cambiar(Coca3D.Fase.HUNDE)
	var destino: Vector2i = co._proxima
	var p_dest: Vector3 = Terreno3D.centro_de(destino, co.global_position.y)
	_ok("8c al esconderse ya ha elegido a qué otra poza va (%s) y va a viajar" % str(destino), co._viaja and POZAS.has(destino) and destino != POZAS[0])
	await avanzar_s(Coca3D.HUNDE_S * Coca3D.FRACCION_ARCO * 0.95)
	var rumbo: Vector3 = Vector3(sin(co.rotation.y), 0.0, cos(co.rotation.y))
	var hacia_d: Vector3 = (p_dest - co.global_position).normalized()
	_ok("8c hace el ARCO hacia su destino: mira hacia él (dot %.2f) y la cabeza pasa por delante y por encima del agua (a %.1f u por delante y %.1f de alto)" % [rumbo.dot(hacia_d), co._pose[3].z, co._pose[3].y],
		co.fase == Coca3D.Fase.HUNDE and rumbo.dot(hacia_d) > 0.9 and co._pose[3].z > 2.0 and co._pose[3].y > 0.2 and co._pose[2].y > 2.0)
	await _esperar_fase(Coca3D.Fase.SUMERGIDA, 2.0)
	var total: float = Vector2(p_dest.x - origen_n.x, p_dest.z - origen_n.z).length()
	var eje: Vector3 = (p_dest - origen_n).normalized()
	var max_vistas: int = 0
	var en_agua: bool = true
	var entre: bool = true
	var culebreo: float = 0.0
	var t_n: float = 0.0
	while t_n < Coca3D.BAJO_AGUA_S * 0.9:
		t_n += await avanzar_s(0.1)
		var vistas: int = 0
		if co._nado != null and co._nado.visible:
			for pz in co._nado.get_children():
				var n3: Node3D = pz as Node3D
				if not n3.visible:
					continue
				vistas += 1
				var rel_n: Vector3 = n3.global_position - origen_n
				var s_n: float = Vector2(rel_n.x, rel_n.z).dot(Vector2(eje.x, eje.z))
				entre = entre and s_n > 0.0 and s_n < total
				en_agua = en_agua and Lanzador3D.es_agua(Terreno3D.celda_de(n3.global_position))
				culebreo = maxf(culebreo, absf(Vector2(rel_n.x, rel_n.z).dot(Vector2(-eje.z, eje.x))))
		max_vistas = maxi(max_vistas, vistas)
	_ok("8c sumergida se la ve NADAR: hasta %d piezas asoman a la vez, siempre entre la poza de origen y la de destino y sobre agua, culebreando hasta %.2f u de lado" % [max_vistas, culebreo],
		co.fase == Coca3D.Fase.SUMERGIDA and co.nados == nados0 + 1 and max_vistas >= 2 and entre and en_agua and culebreo > 0.3)
	await avanzar_s(Coca3D.BAJO_AGUA_S * 0.1 + Coca3D.AVISO_EMERGE_S * 0.5)
	var p_an: Vector3 = co._anillo.global_position if co._anillo != null else Vector3.ZERO
	_ok("8c al llegar, el ANILLO de aviso se abre en la poza de destino (y ya no se ve el nado)", co.fase == Coca3D.Fase.SUMERGIDA and co._anillo != null and co._anillo.visible
		and Vector2(p_an.x - p_dest.x, p_an.z - p_dest.z).length() < 0.1 and not co._nado.visible)
	await _esperar_fase(Coca3D.Fase.EMERGE, 3.0)
	_ok("8c … y sale por ahí", co.celda == destino)
	co._bolsa.clear()
	var tres_pozas: Array = []
	for _i in range(3):
		co._quitar_aviso()
		co._cambiar(Coca3D.Fase.SUMERGIDA)
		co._t = 99.0
		await avanzar(2)
		tres_pozas.append(co.celda)
	_ok("8c pasa por las TRES pozas antes de repetir: %s" % str(tres_pozas), tres_pozas.has(POZAS[0]) and tres_pozas.has(POZAS[1]) and tres_pozas.has(POZAS[2]))

	# --- 8d · la cámara encuadra la sala entera y no se mueve ---
	var camj: Camera3D = maqueta.get("_camara") as Camera3D
	var vp: Vector2 = camj.get_viewport().get_visible_rect().size
	_poner_jugadora(Vector2i(1, 10))
	await avanzar_s(0.5)
	var pos_a: Vector3 = camj.global_position
	var tam_a: float = camj.size
	var dentro: bool = true
	var detalle_c: String = ""
	for esquina in [Vector2(1, 1), Vector2(10, 1), Vector2(1, 11), Vector2(10, 11)]:      # las cuatro esquinas del suelo de la sala (casillas 1..9 × 1..10)
		var pe3: Vector3 = Vector3(esquina.x * Terreno3D.casilla, Terreno3D.alto_suelo, esquina.y * Terreno3D.casilla)
		var px: Vector2 = camj.unproject_position(pe3)
		dentro = dentro and px.x >= -1.0 and px.x <= vp.x + 1.0 and px.y >= -1.0 and px.y <= vp.y + 1.0
		detalle_c += " (%d,%d)" % [int(px.x), int(px.y)]
	_poner_jugadora(Vector2i(9, 8))
	await avanzar_s(0.5)
	_ok("8d la sala entera cabe en pantalla (ventana %d×%d, zoom %.1f; sus esquinas en píxeles:%s) y la cámara no se mueve cuando la jugadora cruza de (1,10) a (9,8)" % [int(vp.x), int(vp.y), tam_a, detalle_c],
		dentro and camj.global_position.distance_to(pos_a) < 0.01 and is_equal_approx(camj.size, tam_a))
	await _limpiar()

	# --- 8e · la barra de vida del jefe, y el muro de tierra sobre agua ---
	var pres: PresentacionJefe = co.presentacion
	# 28/11 (Pablo: «la runa, en textura; ahora parece una cosa flotante»): va pintada en la textura de la cabeza y brilla con su máscara; no hay ninguna pieza encima.
	var piezas_runa: int = 0
	for tr in co._runa_giro.get_children():
		if tr is MeshInstance3D:
			piezas_runa += 1
	var mat_cab: StandardMaterial3D = co._mat_cuerpo
	_ok("8e la runa va PINTADA en la textura de la cabeza (textura propia + máscara de emisión) y no hay ninguna pieza flotando sobre ella (%d)" % piezas_runa,
		co._runa_en_textura and piezas_runa == 0 and mat_cab != null and mat_cab.albedo_texture != null and mat_cab.albedo_texture.resource_path == Coca3D.TEX_CABEZA_RUNA
		and mat_cab.emission_enabled and mat_cab.emission_texture != null and mat_cab.emission_texture.resource_path == Coca3D.TEX_CABEZA_RUNA_LUZ)
	co._quitar_aviso()
	co._cambiar(Coca3D.Fase.SUMERGIDA)
	co._salir_por(POZAS[1], false)
	await _esperar_fase(Coca3D.Fase.ACECHA, 2.0)
	await avanzar_s(0.6)
	var apagada: float = co.brillo_runa()
	co._dist_mordisco = 2.0
	co._cambiar(Coca3D.Fase.ATURDIDA)
	await avanzar_s(0.8)
	_ok("8e acechando la runa pintada está apagada (brillo %.2f) y aturdida se enciende (brillo %.2f, con su luz)" % [apagada, co.brillo_runa()],
		apagada < 0.05 and co.brillo_runa() > Coca3D.RUNA_BRILLO * 0.9 and co._luz_runa != null and co._luz_runa.light_energy > 1.0)
	_ok("8e la Coca lleva la barra de vida de jefe y ya está a la vista (ha emergido), con el rótulo presentado una sola vez", pres != null and pres.barra_visible and co._presentada)
	co._quitar_aviso()
	co._cambiar(Coca3D.Fase.SUMERGIDA)
	co.vida = co.vida_max
	co._salir_por(POZAS[1], false)
	co._cambiar(Coca3D.Fase.VARADA)
	co.recibir(30.0)
	_ok("8e la barra sigue su vida: tras perder 30 de %.0f marca %.2f" % [co.vida_max, pres.vida_fr], is_equal_approx(pres.vida_fr, (co.vida_max - 30.0) / co.vida_max))
	co.vida = co.vida_max
	pres.fijar_vida(1.0)
	co._quitar_aviso()
	co._cambiar(Coca3D.Fase.SUMERGIDA)
	co.set_physics_process(false)
	_poner_jugadora(Vector2i(5, 7))                             # en la orilla, mirando al lago
	await avanzar_s(0.3)
	var tinta0: float = float(lanzador.get("ink")) if lanzador.get("ink") != null else -1.0
	var sol0: int = lanzador._solideces_v2.size()
	var muro_agua: bool = _lanzar_ya("tierra", ["linea_z"], Terreno3D.centro_de(Vector2i(5, 6), Terreno3D.alto_suelo), NORTE)
	await avanzar_s(0.8)
	_ok("8e un muro de tierra lanzado ENTERO sobre agua (5,6) se rechaza antes de cobrar: ni bloque, ni solidez, ni cúpula flotando", not muro_agua and lanzador._bloques.is_empty() and lanzador._solideces_v2.size() == sol0
		and (tinta0 < 0.0 or is_equal_approx(float(lanzador.get("ink")), tinta0)), "salió %s · solideces %d" % [str(muro_agua), lanzador._solideces_v2.size()])
	co.set_physics_process(true)
	await _limpiar()

	# --- 9 · fases por vida ---
	var orilla: Array = []
	for x in range(1, 10):
		orilla.append(Vector2i(x, 7))
	var seca: bool = true
	for c in orilla:
		seca = seca and not Lanzador3D.es_agua(c) and Terreno3D.letra_de(c) == "c" and not Terreno3D.bloqueada(c) and Terreno3D.y_pies(c) > Terreno3D.alto_suelo - 0.2      # a ras: no es un foso
	var h3: Vector2i = Vector2i(2, 8)
	_ok("9 en la fase 1 la fila de la orilla es cauce seco: se pisa y no es agua; y (2,8) todavía no es un hueco", seca and co.fase_vida == 1 and co.inunda.size() == 9 and co.huecos_fase3 == [h3]
		and not Lanzador3D.es_agua(h3) and not co.huecos.has(h3) and co.huecos.size() == 3, "inunda %s" % str(co.inunda))
	var dos: Array = [0]
	var tres: Array = [0]
	co.fase_dos.connect(func() -> void: dos[0] += 1)
	co.fase_tres.connect(func() -> void: tres[0] += 1)
	_poner_jugadora(Vector2i(5, 7), 100.0)                      # EN LA ORILLA cuando llega la crecida
	co._quitar_aviso()
	co._cambiar(Coca3D.Fase.SUMERGIDA)
	co._salir_por(POZAS[1], false)
	co._dist_mordisco = 2.0
	co._cambiar(Coca3D.Fase.ATURDIDA)
	co.vida = co.vida_max * Coca3D.FASE_2_VIDA + 5.0
	co.recibir(10.0)
	_ok("9 al bajar de 2/3 de vida pasa a la FASE 2: señal `fase_dos` y se HUNDE aunque estuviera aturdida", co.fase_vida == 2 and dos[0] == 1 and tres[0] == 0 and co.cambios_fase == 1 and co.fase == Coca3D.Fase.HUNDE)
	var rojos: Array = _avisos_vivos()
	await avanzar_s(1.0)
	var seca_aviso: bool = true
	for c in orilla:
		seca_aviso = seca_aviso and not Lanzador3D.es_agua(c)
	_ok("9 la crecida AVISA: un rectángulo rojo sobre la fila durante AVISO_CRECIDA_S (%.1f s), y mientras tanto la orilla sigue seca y la jugadora de pie" % Coca3D.AVISO_CRECIDA_S,
		rojos.size() == 1 and (rojos[0] as AvisoAtaque3D).forma == "rect" and is_equal_approx((rojos[0] as AvisoAtaque3D).largo, 9.0 * Terreno3D.casilla) and seca_aviso and not j.nadando and co.crecidas == 1)
	await _esperar_fase(Coca3D.Fase.SUMERGIDA, 2.0)
	await avanzar_s(Coca3D.BAJO_AGUA_S + 0.6)
	_ok("9 tras cambiar de fase tarda más en salir (sigue sumergida %.1f s después de hundirse)" % (Coca3D.BAJO_AGUA_S + 0.6), co.fase == Coca3D.Fase.SUMERGIDA)
	co.set_physics_process(false)
	# La casilla de la jugadora es la ÚLTIMA en llenarse: a los 3,5 s del cambio las de los extremos ya son agua y ella sigue en seco.
	await avanzar_s(0.6)
	_ok("9 su casilla es la última en llenarse: a los ~3,5 s los extremos ya son agua y ella sigue de pie en seco",
		Lanzador3D.es_agua(Vector2i(1, 7)) and Lanzador3D.es_agua(Vector2i(9, 7)) and not Lanzador3D.es_agua(Vector2i(5, 7)) and not j.nadando and celda_jugador() == Vector2i(5, 7))
	var t_in: float = reloj.t
	var llena: bool = false
	while not llena and reloj.t - t_in < 15.0:
		await avanzar_s(0.2)
		llena = true
		for c in orilla:
			llena = llena and Lanzador3D.es_agua(c)
	var hondo: float = Terreno3D.agua_sim.profundidad_casilla(Vector2i(5, 7)) if Terreno3D.agua_sim != null else -1.0
	_ok("9 EL LAGO SUBE: las 9 casillas de la orilla son agua de verdad a los %.1f s (profundidad %.2f u en (5,7)); la fila 8 sigue siendo suelo" % [reloj.t - t_in, hondo],
		llena and hondo > 0.05 and not Lanzador3D.es_agua(Vector2i(4, 8)) and not Lanzador3D.es_agua(h3))      # el nivel final se mide más abajo, acabada la crecida
	await avanzar_s(2.0)                                         # el agua acaba de subir en su casilla
	var vida_j: float = j.vida
	_ok("9 si no se sale, la crecida la deja NADANDO: no pierde vida (%.0f) y no puede lanzar" % vida_j, j.nadando and not j.muerto and is_equal_approx(vida_j, 100.0) and not j.puede_lanzar())
	var t_sale: float = reloj.t
	var tope_sale: float = s_andando(6.0)                        # el tope de 6 s era del andar de 1,6 u/s: mismo margen al andar de hoy
	var sale: bool = await mover_hacia(Vector2i(5, 9), tope_sale)
	_ok("9 … y sale andando hacia tierra: en (5,9) ya no nada y puede lanzar", sale and not j.nadando and j.puede_lanzar(),
		"llegó %s en %.1f s (tope %.1f) · celda %s · nadando %s · puede lanzar %s" % [str(sale), reloj.t - t_sale, tope_sale, str(celda_jugador()), str(j.nadando), str(j.puede_lanzar())])
	await avanzar_s(0.35 * 9.0 + 3.0)                             # lo que tarda la crecida entera, y el relleno del lago
	var lago: float = Terreno3D.agua_sim.profundidad_casilla(Vector2i(5, 4)) if Terreno3D.agua_sim != null else -1.0
	var orilla_h: float = Terreno3D.agua_sim.profundidad_casilla(Vector2i(5, 7)) if Terreno3D.agua_sim != null else -1.0
	_ok("9 … y acabada la crecida el lago no se ha quedado más bajo por llenarla (profundidad %.2f u en (5,4) y %.2f en la orilla (5,7))" % [lago, orilla_h], lago > 0.8 and orilla_h > 0.8)
	# fase 3
	co.set_physics_process(true)
	co._quitar_aviso()
	co._cambiar(Coca3D.Fase.SUMERGIDA)
	co._salir_por(POZAS[1], false)
	co._dist_mordisco = 2.0
	co._cambiar(Coca3D.Fase.ATURDIDA)
	co.vida = co.vida_max * Coca3D.FASE_3_VIDA + 5.0
	co.recibir(10.0)
	_ok("9 al bajar de 1/3 pasa a la FASE 3: señal `fase_tres`, se hunde, y (2,8) entra en sus huecos y admite la tapa", co.fase_vida == 3 and tres[0] == 1 and dos[0] == 1 and co.fase == Coca3D.Fase.HUNDE
		and co.huecos.has(h3) and co.huecos.size() == 4 and lanzador.pozas_tapables.has(h3))
	co.set_physics_process(false)
	var t_h: float = reloj.t
	while not Lanzador3D.es_agua(h3) and reloj.t - t_h < 10.0:
		await avanzar_s(0.2)
	_ok("9 … y el hueco nuevo (2,8) se llena de agua de verdad (%.1f s)" % (reloj.t - t_h), Lanzador3D.es_agua(h3))
	co.set_physics_process(true)
	# en la fase 3 acecha menos
	co._quitar_aviso()
	co._cambiar(Coca3D.Fase.SUMERGIDA)
	co._espera_extra = 0.0
	_poner_jugadora(Vector2i(5, 10))
	co._salir_por(POZAS[2], false)
	await _esperar_fase(Coca3D.Fase.ACECHA, 2.0)
	var t_ac: float = reloj.t
	while co.fase == Coca3D.Fase.ACECHA and reloj.t - t_ac < 3.0:
		await avanzar_s(1.0 / 30.0)
	var acecho: float = reloj.t - t_ac
	var esperado: float = Coca3D.ACECHA_S * float(Coca3D.ACECHA_POR_FASE[2])
	_ok("9 en la fase 3 acecha menos: %.2f s (ACECHA_S × %.2f = %.2f)" % [acecho, float(Coca3D.ACECHA_POR_FASE[2]), esperado], absf(acecho - esperado) < 0.15)
	# reiniciar
	co.reiniciar()
	var sigue_llena: bool = Lanzador3D.es_agua(h3)
	for c in orilla:
		sigue_llena = sigue_llena and Lanzador3D.es_agua(c)
	_ok("9 `reiniciar` la devuelve a la fase 1 con toda la vida, y lo inundado se queda", co.fase_vida == 1 and is_equal_approx(co.vida, co.vida_max) and sigue_llena and co.huecos.size() == 4)
	co.vida = co.vida_max * Coca3D.FASE_2_VIDA + 5.0
	co._cambiar(Coca3D.Fase.VARADA)
	co.recibir(10.0)
	_ok("9 … y al volver a bajar de 2/3 cambia de fase otra vez (se hunde), sin repetir la señal de la sala", co.fase_vida == 2 and co.fase == Coca3D.Fase.HUNDE and dos[0] == 1)
	await _limpiar()
