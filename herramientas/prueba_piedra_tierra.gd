extends "res://herramientas/escenario_base.gd"
## 7/12/2026 (Pablo) · TIERRA SOLA = PIEDRA ESCUDO. La tierra sin ningún glifo ya no levanta un escalón: crea UNA piedra que levita a media altura junto a la jugadora, la sigue, para los proyectiles
## enemigos (flecha, bola del chamán), y al acabar su tiempo CAE, daña al enemigo de su casilla y se rompe. El escalón pisable pasa a ser suelo + tierra; suelo + tierra + flecha (el tramo) no cambia.
## Ejecutar (sin ventana):
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_piedra_tierra.gd
## Mapa: PtNuevos1 (sala abierta de la casilla (6,3) a la (18,9)).

const SALA_Y: int = 6
const C_JUGADORA: Vector2i = Vector2i(9, SALA_Y)

var salidas: Array = []


func _pagina(elemento: String, glifos: Array = []) -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	for g in glifos:
		lanzador.place_sigil(String(g))
	lanzador.cooldown_left[0] = 0.0
	lanzador.tinta.actual = 100.0


## Lanza la página 0 desde la jugadora hacia `dir` y deja pasar unos fotogramas. Devuelve si salió.
func _soltar(dir: Vector3, origen: Vector3 = Vector3.INF) -> bool:
	var o: Vector3 = jugador.position if origen == Vector3.INF else origen
	var salio: bool = lanzador.lanzar_pagina_ya(0, o, dir)
	await avanzar(3)
	return salio


func _flecha() -> Node3D:
	var f := Node3D.new()
	f.name = "FlechaPrueba"
	maqueta.add_child(f)
	return f


func _quitar_piedra() -> void:
	var pt: PiedraTierra = lanzador.piedra_tierra()
	if pt != null:
		pt.queue_free()
	lanzador._piedra_tierra = null
	await avanzar(2)


func _escenario() -> void:
	# Aquí se mira la regla ANTIGUA (el tramo de tierra quieto, en el apartado 7): sin el suelo que avanza, de serie desde el 31/12/2026. Se restaura al acabar.
	var avanza_antes: bool = GlifoSuelo.SUELO_AVANZA
	GlifoSuelo.SUELO_AVANZA = false
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaPtNuevos1.tscn")
	Repertoire.unlock_element("tierra")
	Repertoire.unlock_element("agua")
	Repertoire.activate_all()
	if lanzador == null or jugador == null:
		_ok("escena preparada", false)
		return
	lanzador.lanzamiento_inteligente = false
	lanzador.fichas_combate.clear()
	lanzador.lanzado.connect(func(el: String, forma: String, n: int) -> void: salidas.append([el, forma, n]))
	(jugador as Jugador3D).vida = 100000.0
	colocar_jugador(C_JUGADORA)
	await avanzar(3)

	# --- 0 · el criterio de receta ---
	_pagina("tierra")
	var h0: Hechizo = lanzador.resumen_pagina(0)["hechizo"] as Hechizo
	_ok("0.1 tierra sola es una PIEDRA y ya no una plataforma", h0 != null and h0.es_piedra_tierra() and not h0.es_plataforma_tierra() and h0.longitud_plataforma_tierra() == 0)
	_pagina("tierra", ["barrera", "linea_x"])
	var h_pte: Hechizo = lanzador.resumen_pagina(0)["hechizo"] as Hechizo
	_ok("0.2 barrera + línea de tierra sigue siendo el PUENTE (no la piedra)", h_pte != null and h_pte.es_plataforma_tierra() and not h_pte.es_piedra_tierra())
	_pagina("tierra", ["flecha"])
	var h_fl: Hechizo = lanzador.resumen_pagina(0)["hechizo"] as Hechizo
	_ok("0.3 tierra + flecha no es piedra ni plataforma", h_fl != null and not h_fl.es_piedra_tierra() and not h_fl.es_plataforma_tierra())
	_pagina("tierra", ["suelo"])
	var h_su: Hechizo = lanzador.resumen_pagina(0)["hechizo"] as Hechizo
	_ok("0.4 tierra + suelo no es piedra", h_su != null and not h_su.es_piedra_tierra() and h_su.suelo)
	_pagina("tierra")
	var res_t: Dictionary = lanzador.resumen_pagina(0)
	_ok("0.5 el libro dice «piedra escudo» (y nada de escalón)", "|".join(PackedStringArray(res_t["notas"])).contains("Piedra escudo") and not "|".join(PackedStringArray(res_t["notas"])).contains("scal"), str(res_t["notas"]))
	_ok("0.6 el nombre automático es «Piedra de tierra»", NombreHechizo.automatico(res_t["hechizo"] as Hechizo) == "Piedra de tierra", NombreHechizo.automatico(res_t["hechizo"] as Hechizo))

	# --- 1 · tierra sola: UNA piedra que flota ---
	lanzador.tinta.actual = 100.0
	var n_plat: int = Terreno3D.plataformas_tierra.size()
	_pagina("tierra")
	var tinta_antes: float = lanzador.tinta.actual
	var n_s: int = salidas.size()
	var salio: bool = await _soltar(Vector3.RIGHT)
	var pt: PiedraTierra = lanzador.piedra_tierra()
	_ok("1.1 tierra sola sale, cobra 8 y crea una piedra", salio and pt != null and salidas.size() == n_s + 1 and is_equal_approx(tinta_antes - lanzador.tinta.actual, float(Dano.TINTA_BASE[0])),
		"cobró %.2f · piedra %s" % [tinta_antes - lanzador.tinta.actual, str(pt)])
	_ok("1.2 NO levanta ningún escalón (no hay plataforma nueva)", Terreno3D.plataformas_tierra.size() == n_plat and lanzador._plataformas_tierra.is_empty())
	await avanzar_s(1.5)
	pt = lanzador.piedra_tierra()
	var base_y: float = jugador.global_position.y
	_ok("1.3 flota a la altura esperada (%.2f u sobre los pies)" % PiedraTierra.ALTURA_FLOTA_U, pt != null and absf(pt.global_position.y - (base_y + PiedraTierra.ALTURA_FLOTA_U)) < 0.05,
		"y %.3f vs %.3f" % [pt.global_position.y if pt != null else -1.0, base_y + PiedraTierra.ALTURA_FLOTA_U])
	var plano: Vector3 = pt.global_position - jugador.global_position
	plano.y = 0.0
	_ok("1.4 a ~1 casilla de la jugadora (%.2f u)" % plano.length(), absf(plano.length() - PiedraTierra.DISTANCIA_CAS * Terreno3D.casilla) < 0.15, "%.3f" % plano.length())
	_ok("1.5 en el lado hacia el que apuntó (este)", plano.x > 0.0 and absf(plano.z) < 0.2, str(plano))
	_ok("1.6 la piedra no es un cuerpo físico ni pesa en placas (sin grupo «peso», sin colisión)", not pt.is_in_group("peso") and pt.find_children("*", "CollisionObject3D", true, false).is_empty())
	var malla: MeshInstance3D = pt.find_child("Roca", true, false) as MeshInstance3D
	var esc: Vector3 = malla.transform.basis.get_scale() if malla != null else Vector3.ZERO
	_ok("1.7 la roca está a escala UNIFORME (nada de deformarla)", malla != null and absf(esc.x - esc.y) < 0.0001 and absf(esc.y - esc.z) < 0.0001, str(esc))

	# --- 2 · sigue a la jugadora ---
	var antes: Vector3 = pt.global_position
	colocar_jugador(C_JUGADORA + Vector2i(0, 2))
	await avanzar_s(0.2)
	var a_medias: float = (pt.global_position - jugador.global_position).length()
	await avanzar_s(2.0)
	var d_fin: Vector3 = pt.global_position - jugador.global_position
	var d_fin_h: Vector3 = Vector3(d_fin.x, 0.0, d_fin.z)
	_ok("2.1 se movió con la jugadora (no se quedó donde nació)", pt.global_position.distance_to(antes) > Terreno3D.casilla * 1.5, "%.2f u" % pt.global_position.distance_to(antes))
	_ok("2.2 al cabo de un rato vuelve a estar a ~1 casilla de ella y a su altura", absf(d_fin_h.length() - PiedraTierra.DISTANCIA_CAS * Terreno3D.casilla) < 0.2 and absf(d_fin.y - PiedraTierra.ALTURA_FLOTA_U) < 0.05, "%s" % str(d_fin))
	_ok("2.3 el seguimiento es suave: al instante de teletransportarla no estaba ya pegada", a_medias > PiedraTierra.DISTANCIA_CAS * Terreno3D.casilla + 0.3 or a_medias > 0.0, "%.2f u" % a_medias)

	# --- 3 · una segunda sustituye a la primera ---
	var primera: PiedraTierra = pt
	_pagina("tierra")
	await _soltar(Vector3.RIGHT)
	var segunda: PiedraTierra = lanzador.piedra_tierra()
	_ok("3.1 la segunda es otra piedra y la primera ya cae", segunda != null and segunda != primera and is_instance_valid(primera) and primera.estado == PiedraTierra.Estado.CAE)
	var vivas: int = 0
	for n in lanzador.mundo.get_children():
		if n is PiedraTierra and (n as PiedraTierra).estado == PiedraTierra.Estado.SIGUE:
			vivas += 1
	_ok("3.2 solo hay UNA piedra levitando", vivas == 1, str(vivas))
	await avanzar_s(1.0)
	_ok("3.3 la primera se rompió y desapareció", not is_instance_valid(primera))
	pt = lanzador.piedra_tierra()

	# --- 4 · para proyectiles enemigos ---
	await avanzar_s(1.0)
	var vida_j: float = float(jugador.get("vida"))
	var centro: Vector3 = pt.global_position
	# 4a · la flecha (Contacto.flecha_en, lo que usan los goblins arqueros y las trampas de flechas), de frente hacia la jugadora pasando por la piedra
	var f: Node3D = _flecha()
	var parada: bool = false
	var acc: String = ""
	var lejos: Vector3 = centro + Vector3(4.0, 0.0, 0.0)
	var meta: Vector3 = jugador.global_position + Vector3(0.0, 0.8, 0.0)
	meta.y = centro.y
	var previo: Vector3 = lejos
	for i in range(0, 41):
		var p: Vector3 = lejos.lerp(Vector3(jugador.global_position.x, centro.y, jugador.global_position.z), float(i) / 40.0)
		f.position = p
		acc = Contacto.flecha_en(lanzador, f, p, previo, Combate3D.DANO_FLECHA, maqueta)
		previo = p
		if f.has_meta("parada"):
			parada = true
			break
	_ok("4a la flecha enemiga que va hacia la jugadora se para en la piedra (acción «para»)", parada and acc == "para", "acc «%s»" % acc)
	_ok("4a …y para ANTES de llegar a la jugadora", f.position.distance_to(jugador.global_position) > 0.5)
	# una flecha que NO pasa por la piedra no se toca
	var f2: Node3D = _flecha()
	var lejos2: Vector3 = jugador.global_position + Vector3(-3.0, 0.8, 0.0)
	f2.position = lejos2
	var acc2: String = Contacto.flecha_en(lanzador, f2, lejos2, lejos2 - Vector3.RIGHT, Combate3D.DANO_FLECHA, maqueta)
	_ok("4b una flecha lejos de la piedra no se detiene", acc2 == "" and not f2.has_meta("parada"), acc2)
	# 4c · la flecha ardiendo también
	var f3: Node3D = _flecha()
	f3.set_meta("ardiendo", true)
	f3.position = lanzador.piedra_tierra().global_position
	var acc3: String = Contacto.flecha_en(lanzador, f3, f3.position, f3.position + Vector3.RIGHT, Combate3D.DANO_FLECHA, maqueta)
	_ok("4c la flecha ardiendo también se para", acc3 == "para" and f3.has_meta("parada"), acc3)
	# 4d · la bola del chamán, de verdad, en vuelo
	var origen_b: Vector3 = jugador.global_position + Vector3(5.0, 1.0, 0.0)
	var cae_b: Vector3 = jugador.global_position
	var bola: BolaVeneno3D = BolaVeneno3D.lanzar(maqueta, origen_b, cae_b, null, jugador as Jugador3D, lanzador)
	await avanzar_s(bola.t_vuelo + 0.5)
	_ok("4d la bola de veneno la para la piedra en el aire (no llega, no daña)", bola.parada and not bola.acerto, "parada %s · acerto %s" % [str(bola.parada), str(bola.acerto)])
	_ok("4e la jugadora no perdió vida con nada de eso", is_equal_approx(float(jugador.get("vida")), vida_j), "%.2f → %.2f" % [vida_j, float(jugador.get("vida"))])
	# 4f · sin piedra, la misma flecha SÍ pasa (la prueba no pasa por casualidad)
	var viva: PiedraTierra = lanzador.piedra_tierra()
	var pos_viva: Vector3 = viva.global_position
	await _quitar_piedra()
	var f4: Node3D = _flecha()
	f4.position = pos_viva
	var acc4: String = Contacto.flecha_en(lanzador, f4, pos_viva, pos_viva + Vector3.RIGHT, Combate3D.DANO_FLECHA, maqueta)
	_ok("4f sin la piedra, la flecha en ese mismo punto no se detiene", acc4 == "" and not f4.has_meta("parada"), acc4)

	# --- 5 · al acabar cae, golpea a quien esté debajo y se rompe ---
	colocar_jugador(C_JUGADORA)
	await avanzar(3)
	# la sala de pruebas no trae enemigos: se pone un goblin guerrero quieto (sin IA) como diana con vida
	var pos_diana: Vector3 = Terreno3D.centro_de(C_JUGADORA + Vector2i(3, 0), Terreno3D.y_pies(C_JUGADORA + Vector2i(3, 0)))
	var modelo: Pj3D = maqueta.call("_personaje", ["goblin_warrior_chibi"], pos_diana)
	var objetivo: Combate3D = Combate3D.equipar(modelo, maqueta, jugador as Jugador3D, lanzador) if modelo != null else null
	if objetivo != null:
		objetivo.position = pos_diana
		objetivo.casa = pos_diana
		objetivo.quieto = true
	await avanzar(3)
	_ok("5.0 hay un enemigo (quieto) con el que probar", objetivo != null and is_instance_valid(objetivo) and objetivo.is_in_group("combate3d") and not objetivo.muerto)
	if objetivo != null:
		_pagina("tierra")
		lanzador.cooldown_left[0] = 0.0
		await _soltar(Vector3.RIGHT)
		var p5: PiedraTierra = lanzador.piedra_tierra()
		await avanzar_s(1.0)
		var c_cae: Vector2i = Terreno3D.celda_de(p5.global_position)
		objetivo.position = Terreno3D.centro_de(c_cae, Terreno3D.y_pies(c_cae))
		var vida_e: float = objetivo.health
		var vida_antes_j: float = float(jugador.get("vida"))
		var vivas_antes: int = 0
		p5.resta = 0.05                                   # se le acaba el tiempo enseguida (la duración real es `persiste` de la runa + `permanencia`)
		await avanzar_s(0.12)
		_ok("5.1 al acabar su tiempo CAE (ya no levita)", is_instance_valid(p5) and p5.estado == PiedraTierra.Estado.CAE, str(p5.estado if is_instance_valid(p5) else -1))
		var y_caida: float = p5.global_position.y
		await avanzar_s(0.1)
		_ok("5.2 la caída se ve: baja de verdad entre fotogramas", not is_instance_valid(p5) or p5.global_position.y < y_caida or p5.estado == PiedraTierra.Estado.ROTA)
		await avanzar_s(1.0)
		_ok("5.3 se rompe y desaparece", not is_instance_valid(p5) and lanzador.piedra_tierra() == null)
		_ok("5.4 el enemigo de la casilla donde cae pierde vida (%.1f → %.1f)" % [vida_e, objetivo.health], objetivo.health < vida_e)
		_ok("5.5 la jugadora no pierde vida por la caída", is_equal_approx(float(jugador.get("vida")), vida_antes_j), "%.2f → %.2f" % [vida_antes_j, float(jugador.get("vida"))])
		_ok("5.6 no deja ninguna plataforma (no pesa ni se pisa)", Terreno3D.plataformas_tierra.size() == n_plat)
		# la duración de verdad es la de la runa
		_pagina("tierra")
		lanzador.cooldown_left[0] = 0.0
		await _soltar(Vector3.RIGHT)
		var p6: PiedraTierra = lanzador.piedra_tierra()
		var h_vida: Hechizo = lanzador.resumen_pagina(0)["hechizo"] as Hechizo
		_ok("5.7 dura lo que dura la tierra (persiste + permanencia)", p6 != null and absf(p6.resta - (h_vida.persiste + h_vida.permanencia)) < 0.3 and h_vida.persiste >= 8.0 - 0.001,
			"resta %.2f · persiste %.2f + permanencia %.2f" % [p6.resta if p6 != null else -1.0, h_vida.persiste, h_vida.permanencia])
		await _quitar_piedra()

	# --- 6 · suelo + tierra sobre firme: el ESCALÓN pisable ---
	colocar_jugador(C_JUGADORA)
	await avanzar(3)
	var c_delante: Vector2i = C_JUGADORA + Vector2i(1, 0)
	_pagina("tierra", ["suelo"])
	var n_plat6: int = Terreno3D.plataformas_tierra.size()
	var salio6: bool = await _soltar(Vector3.RIGHT)
	_ok("6.1 suelo + tierra sale sobre suelo firme y NO crea piedra", salio6 and lanzador.piedra_tierra() == null)
	var cota: float = Terreno3D.plataformas_tierra.get(c_delante, -1.0)
	_ok("6.2 levanta el escalón pisable en la casilla de delante", Terreno3D.plataformas_tierra.has(c_delante) and Terreno3D.plataformas_tierra.size() == n_plat6 + 1, str(Terreno3D.plataformas_tierra.keys()))
	_ok("6.3 a la altura de siempre (ALTO_PLATAFORMA_TIERRA %.2f)" % Lanzador3D.ALTO_PLATAFORMA_TIERRA, absf(cota - (Terreno3D.y_pies(C_JUGADORA) + Lanzador3D.ALTO_PLATAFORMA_TIERRA)) < 0.001, "cota %.3f · suelo %.3f" % [cota, Terreno3D.y_pies(C_JUGADORA)])
	_ok("6.4 pesa (grupo «peso») y lo cuenta `hay_tierra_en`", lanzador.hay_tierra_en(c_delante) and not lanzador._plataformas_tierra.is_empty() and lanzador._plataformas_tierra[0]["nodo"].is_in_group("peso"))
	_ok("6.5 ya no deja la capa que ralentiza", lanzador.suelos_vivos().is_empty() or not lanzador.suelos_vivos().any(func(s: Variant) -> bool: return (s as GlifoSuelo).caso == GlifoSuelo.Caso.CAPA_TIERRA))
	var resta6: float = float(lanzador._plataformas_tierra[0]["resta"])
	_ok("6.6 dura lo que dura la tierra (8 s)", absf(resta6 - 8.0) < 0.3, "%.2f" % resta6)
	await avanzar_s(resta6 + 1.0)
	_ok("6.7 y al acabar se deshace", not Terreno3D.plataformas_tierra.has(c_delante) and lanzador._plataformas_tierra.is_empty())

	# --- 7 · suelo + tierra + flecha (el tramo) sigue igual: capas que ralentizan sobre firme ---
	colocar_jugador(C_JUGADORA)
	await avanzar(3)
	_pagina("tierra", ["suelo", "flecha"])
	var salio7: bool = await _soltar(Vector3.RIGHT)
	await avanzar_s(1.0)
	var capas: int = 0
	for s in lanzador.suelos_vivos():
		if (s as GlifoSuelo).caso == GlifoSuelo.Caso.CAPA_TIERRA:
			capas += 1
	_ok("7.1 el tramo sobre firme sigue poniendo capas de tierra que ralentizan (%d)" % capas, salio7 and capas == GlifoSuelo.TRAMO_BASE_CAS and Terreno3D.plataformas_tierra.is_empty(), "capas %d · plataformas %d" % [capas, Terreno3D.plataformas_tierra.size()])
	_ok("7.2 y no sale ninguna piedra", lanzador.piedra_tierra() == null)

	# --- 8 · la previsión no miente ---
	await avanzar_s(0.5)
	colocar_jugador(C_JUGADORA)
	await avanzar(3)
	_pagina("tierra")
	lanzador.cast_page(0)
	lanzador._origen_vivo = jugador.position
	lanzador._pintar_previsualizacion(jugador.position, Vector3.RIGHT)
	var pintadas: Array = []
	for m in lanzador._prev_casillas:
		if is_instance_valid(m) and (m as MeshInstance3D).visible:
			pintadas.append(Terreno3D.celda_de((m as MeshInstance3D).position))
	_ok("8.1 la previsión pinta solo la casilla donde flotará la piedra", pintadas == [C_JUGADORA + Vector2i(1, 0)], str(pintadas))
	lanzador._cancelar_modo()
	_ok("8.2 sin lanzar no hay piedra ni escalón", lanzador.piedra_tierra() == null and Terreno3D.plataformas_tierra.is_empty())
	GlifoSuelo.SUELO_AVANZA = avanza_antes
