extends "res://herramientas/escenario_base.gd"
## HAZ SOSTENIDO (10/12/2026, Pablo: «para darle más identidad a haz y diferenciarlo de flecha: con haz podrás sostener el hechizo para extenderlo»).
##
## Va sobre la ESCENA REAL (PruebaBosque) y por el camino REAL de entrada (teclas 1/2/3 con `Input.parse_input_event`, el ratón con `InputEventMouseMotion`), como `prueba_bloque_c`:
## el haz sale en rápido (mantener la tecla de la página, soltar); si se vuelve a pulsar y MANTENER esa tecla mientras el haz se ve, sigue saliendo (`Hechizo.HAZ_SOSTENIDO_*`).
## 18/12/2026 (Pablo: «la flecha golpea, el haz calienta»; «Sí, que caliente»): sostener YA NO ALARGA; calienta lo tocado (`calentar(segundos, elemento)`).
## Mira: el largo NO crece (un brasero a 6 casillas sigue apagado aunque se sostenga); lo tocado recibe el calor de cada paso; para en una pared como el haz normal; soltar, el tope de 3 s y quedarse sin tinta lo
## cortan; la jugadora no se mueve; la flecha no se sostiene; el haz que ya no se ve no se sostiene; la sobrecarga sigue cobrando el doble y el haz sobrecargado también se puede sostener.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_haz_sostenido.gd

const ESTE := Vector3(0, 0, 1)         ## (el mapa del Bosque mide 13 de ancho: la línea recta de la prueba va hacia el SUR, que tiene 49 casillas)
const LARGO_FILA: int = 13                ## casillas libres que se piden en línea recta hacia el sur (la jugadora + 12)

## 18/12: un brasero que apunta el calor que le llega (lo que hará una pieza de calor de verdad, como un sello de cera).
class BraseroCalor extends Reactivo3D:
	var calor: float = 0.0
	var elemento_calor: String = ""
	func calentar(segundos: float, elemento: String) -> void:
		calor += segundos
		elemento_calor = elemento


var _origen_c: Vector2i = Vector2i.ZERO
var _fx: Vfx3D = null
var _braseros: Array = []


func _tinta() -> float:
	return lanzador.tinta.actual if lanzador.tinta != null else 0.0


func _raton(p: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = root.get_final_transform() * p
	ev.global_position = ev.position
	Input.parse_input_event(ev)


func _pantalla_de(p: Vector3) -> Vector2:
	return lanzador.camara.unproject_position(Vector3(p.x, float(jugador.call("y_pies_actual")), p.z))


func _apuntar_este() -> void:
	_raton(_pantalla_de(jugador.position + ESTE * 2.5 * Terreno3D.casilla))


func _preparar(elemento: String, glifos: Array, tinta_llena: bool = true) -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	for g in glifos:
		lanzador.place_sigil(String(g))
	lanzador.cooldown_left[0] = 0.0
	if lanzador.tinta != null and tinta_llena:
		lanzador.tinta.maxima = Tinta.MAXIMA_INICIAL
		lanzador.tinta.frascos = Tinta.FRASCOS_INICIALES
		lanzador.tinta.rellenar_barra()


func _suelo_llano(c: Vector2i, n0: int) -> bool:
	return Terreno3D.en_mapa(c) and not Terreno3D.es_agua(c) and not Terreno3D.bloqueada(c) and Terreno3D.altura_en(c) == n0


## Busca una fila de LARGO_FILA casillas llanas hacia el sur y deja a la jugadora en la primera.
func _buscar_fila() -> bool:
	var ancho: int = int(maqueta.get("_ancho"))
	var alto: int = int(maqueta.get("_alto"))
	for y in range(1, alto - LARGO_FILA - 1):
		for x in range(2, ancho - 2):
			var c := Vector2i(x, y)
			var n0: int = Terreno3D.altura_en(c)
			var bien: bool = true
			for i in range(LARGO_FILA):
				for dy in [0]:
					if not _suelo_llano(c + Vector2i(dy, i), n0):
						bien = false
						break
				if not bien:
					break
			if bien:
				_origen_c = c
				colocar_jugador(c)
				return true
	return false


func _brasero(n: int, con_calor: bool = false) -> Reactivo3D:
	var c: Vector2i = _origen_c + Vector2i(0, n)
	var r: Reactivo3D = BraseroCalor.new() if con_calor else Reactivo3D.new()
	r.name = "r_brasero_%d" % n
	r.preparar("brasero", c, "", _fx, null)
	r.position = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	maqueta.add_child(r)
	_braseros.append(r)
	return r


func _quitar_braseros() -> void:
	for b in _braseros:
		if is_instance_valid(b):
			(b as Node).queue_free()
	_braseros.clear()


## Pulsa y suelta la tecla 1 (apuntar y lanzar en rápido) y espera a que el haz salga (`_disparar` abre la ventana del sostén). Devuelve false si no hubo ventana.
func _lanzar_haz(mantener_antes: int = 3) -> bool:
	_apuntar_este()
	await avanzar(2)
	_tecla(KEY_1, true)
	await avanzar(mantener_antes)
	_tecla(KEY_1, false)
	var n: int = 0
	while lanzador._haz_sost.is_empty() and n < 120:
		await process_frame
		n += 1
	return not lanzador._haz_sost.is_empty()


func _ultimo_fin() -> Dictionary:
	var ev: Array = eventos("haz_sostenido_fin")
	return ev[ev.size() - 1] as Dictionary if not ev.is_empty() else {}


func _n_empieza() -> int:
	return eventos("haz_sostenido_empieza").size()


## Empieza a sostener (pulsa 1 dentro de la ventana) y espera `seg` s; no suelta. Devuelve false si no se activó.
func _sostener(seg: float) -> bool:
	_tecla(KEY_1, true)
	await avanzar(2)
	var activo: bool = not lanzador._haz_sost.is_empty() and bool(lanzador._haz_sost["activo"])
	if seg > 0.0:
		await avanzar_s(seg)
	return activo


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA_BOSQUE, false)
	if maqueta == null or jugador == null or lanzador == null:
		return
	Repertoire.activate_all()
	Repertoire.max_sigils_per_page = maxi(Repertoire.max_sigils_per_page, 8)
	_fx = maqueta.get("_fx") as Vfx3D
	for n in get_nodes_in_group("combate3d"):
		(n as Combate3D).quieto = true
		(n as Combate3D).position = Vector3(-500.0, 0.0, -500.0)
	var hay: bool = _buscar_fila()
	_ok("0 hay una fila llana de %d casillas hacia el sur donde probar" % LARGO_FILA, hay)
	if not hay:
		return
	await avanzar(40)
	_ok("0 las constantes (18/12): no crece · máx 4 · haz de 2 a 4 · tinta 0,5 del coste/s · tope 3 s", is_equal_approx(Hechizo.HAZ_SOSTENIDO_CRECE, 0.0) and is_equal_approx(Hechizo.HAZ_SOSTENIDO_MAX, 4.0)
		and is_equal_approx(Hechizo.HAZ_ALCANCE_MAX, 4.0) and is_equal_approx(Hechizo.HAZ_SOSTENIDO_TINTA_S, 0.5) and is_equal_approx(Hechizo.HAZ_SOSTENIDO_MAX_S, 3.0))
	var pos0: Vector3 = jugador.position
	var glifos_haz: Array = ["linea_x", "linea_x"]       # fuego + 2 ᛁ: 4 casillas, sostenido o no
	_preparar("fuego", glifos_haz)
	var base: Hechizo = lanzador.resumen_pagina(0)["hechizo"] as Hechizo
	_ok("0 fuego + 2 ᛁ es un haz de %.0f casillas" % base.alcance_haz, base.haz and is_equal_approx(base.alcance_haz, 2.0), "alcance %.1f" % base.alcance_haz)
	var coste: float = lanzador.tinta.coste_efectivo(float(base.coste_tinta), "fuego") if lanzador.tinta != null else 0.0

	# ================================================================================================================
	#  1 · control: el haz instantáneo (sin sostener) NO llega al brasero de las 6 casillas
	# ================================================================================================================
	var b0: Reactivo3D = _brasero(6)
	var sale: bool = await _lanzar_haz()
	_ok("1 el haz sale en rápido y abre su ventana de sostén", sale)
	var largo_instante: float = float(lanzador._haz_sost.get("largo", -1.0))
	_ok("1 el haz instantáneo mide ≈ 2 casillas (%.2f)" % largo_instante, largo_instante > 1.7 and largo_instante < 2.3)      # 29/12/2026: antes 4
	await avanzar_s(1.6)
	_ok("1 pasada la ventana, el haz ya no se sostiene (ventana cerrada)", lanzador._haz_sost.is_empty())
	_ok("1 el brasero a 6 casillas sigue APAGADO con el haz instantáneo", not b0.is_lit)
	var n_empieza0: int = _n_empieza()
	# pulsar la tecla con el haz ya desaparecido: apunta como siempre (modo rápido), no sostiene
	_preparar("fuego", glifos_haz)
	_tecla(KEY_1, true)
	await avanzar(3)
	_ok("1b con el haz ya acabado, pulsar la tecla entra a apuntar como siempre y no sostiene", lanzador.modo_lanzar and lanzador._rapido and _n_empieza() == n_empieza0)
	lanzador._cancelar_modo()
	_tecla(KEY_1, false)
	await avanzar_s(0.5)

	# ================================================================================================================
	#  2 · sostener 1,5 s: NO crece (18/12), cobra tinta, calienta lo tocado, no se mueve
	# ================================================================================================================
	var b_calor: BraseroCalor = _brasero(2, true) as BraseroCalor
	_preparar("fuego", glifos_haz)
	var tinta0: float = _tinta()
	sale = await _lanzar_haz()
	_ok("2 el haz sale (con su ventana)", sale)
	var pos_antes: Vector3 = jugador.position
	var tinta_tras_lanzar: float = _tinta()
	var largo_antes: float = float(lanzador._haz_sost.get("largo", -1.0))
	_ok("2 el lanzamiento cobró una vez el coste de la página (%.1f)" % coste, absf((tinta0 - tinta_tras_lanzar) - coste) < 0.8, "gastó %.2f" % (tinta0 - tinta_tras_lanzar))
	var activo: bool = await _sostener(0.0)
	_ok("2 volver a pulsar la misma tecla con el haz a la vista SOSTIENE (no entra a apuntar)", activo and not lanzador.modo_lanzar)
	_ok("2 lleva el evento haz_sostenido_empieza", _n_empieza() == n_empieza0 + 1)
	await avanzar_s(0.4)                                 # (el retroceso del disparo empuja un poco a la jugadora al salir el haz: se mide desde que se asienta)
	pos_antes = jugador.position
	_tecla(KEY_D, true)                                  # intenta andar mientras sostiene
	await avanzar_s(0.9)
	var largo_a_1_3: float = float(lanzador._haz_sost.get("largo", -1.0))
	var tinta_a: float = _tinta()
	await avanzar_s(0.2)
	_tecla(KEY_D, false)
	_ok("2 el haz sostenido sigue activo a 1,5 s", not lanzador._haz_sost.is_empty() and bool(lanzador._haz_sost["activo"]))
	_ok("2 la tinta baja mientras se sostiene (%.2f → %.2f)" % [tinta_tras_lanzar, _tinta()], _tinta() < tinta_tras_lanzar - 0.3)
	var por_s: float = (tinta_tras_lanzar - _tinta()) / 1.5
	_ok("2 y a razón de ≈ 0,5 × el coste por segundo (%.2f/s, esperado %.2f)" % [por_s, coste * Hechizo.HAZ_SOSTENIDO_TINTA_S], absf(por_s - coste * Hechizo.HAZ_SOSTENIDO_TINTA_S) < coste * 0.2 + 0.2)
	_ok("2 el brasero a 6 casillas sigue APAGADO aunque se sostenga (el haz ya no se alarga)", not b0.is_lit)
	# 18/12/2026 (Pablo: «más ᛁ = más calor»): la página es de dos ᛁ, así que ≈ 1,5 s sostenidos dan el doble de calor.
	var mult_calor: float = 1.0 + Hechizo.HAZ_CALOR_POR_GLIFO * float(maxi((lanzador._haz_sost["hechizo"] as Hechizo).glifos_linea() - 1, 0)) if not lanzador._haz_sost.is_empty() else 2.0
	_ok("2 el brasero a 2 casillas, tocado, recibe CALOR mientras se sostiene (%.2f, ×%.0f por las ᛁ)" % [b_calor.calor, mult_calor], b_calor.calor > 1.0 * mult_calor and b_calor.calor < 1.8 * mult_calor, "calor %.2f" % b_calor.calor)
	_ok("2 y el calor lleva el elemento del haz («%s»)" % b_calor.elemento_calor, b_calor.elemento_calor == "fuego")
	_ok("2 la jugadora no se movió mientras sostenía", jugador.position.distance_to(pos_antes) < 0.05, "%.3f" % jugador.position.distance_to(pos_antes))
	_tecla(KEY_1, false)
	await avanzar(2)
	var fin: Dictionary = _ultimo_fin()
	_ok("2 soltar la tecla corta el haz (motivo suelta, %.2f s)" % float(fin.get("s", -1)), String(fin.get("motivo", "")) == "suelta" and float(fin.get("s", 0)) > 1.2 and float(fin.get("s", 9)) < 1.9, str(fin))
	_ok("2 el largo NO creció al sostener (%.2f, el instantáneo medía %.2f, a 1,3 s %.2f)" % [float(fin.get("largo_cas", 0)), largo_antes, largo_a_1_3],
		absf(float(fin.get("largo_cas", 0)) - largo_antes) < 0.3 and absf(largo_a_1_3 - largo_antes) < 0.3, str(fin))
	_ok("2 sostener no disparó una segunda vez la página (recarga cobrada una sola vez)", lanzador.cooldown_left[0] > 0.0)
	_ok("2 tras soltar, la ventana queda cerrada", lanzador._haz_sost.is_empty())
	await avanzar_s(1.5)
	_quitar_braseros()

	# ================================================================================================================
	#  3 · una pared corta el haz sostenido como corta el normal
	# ================================================================================================================
	# 18/12: el haz mide 4: la pared a 2 y el brasero a 4, que sin pared ardería. Antes la prueba dejaba dos casillas entre la pared y el brasero (5 y 8), y así sigue.
	# Con la pared a 3 y el brasero PEGADO detrás (4), el brasero se encendía aunque el haz se cortaba en 2,45: sin diagnosticar (¿el fuego del suelo que se propaga?), tarjeta en el tablero.
	# 29/12/2026: el haz mide 2: la pared a 1 y el brasero a 2, que sin pared ardería.
	var c_muro: Vector2i = _origen_c + Vector2i(0, 1)
	Terreno3D.bloquear_celda(c_muro)
	var b_det: Reactivo3D = _brasero(2)
	await avanzar(3)
	_ok("3 el brasero de detrás de la pared empieza apagado", not b_det.is_lit)
	_preparar("fuego", glifos_haz)
	sale = await _lanzar_haz()
	activo = await _sostener(1.6)
	_tecla(KEY_1, false)
	await avanzar(2)
	fin = _ultimo_fin()
	_ok("3 con una pared a 1 casilla el haz sostenido NO pasa de ella (largo %.2f)" % float(fin.get("largo_cas", 99)), sale and activo and float(fin.get("largo_cas", 99)) < 1.0, str(fin))
	_ok("3 y el brasero de detrás de la pared sigue apagado", not _brasero_lit_cerca(2))
	Terreno3D.liberar_celda(c_muro)
	b_det.queue_free()
	_braseros.clear()
	await avanzar_s(1.5)

	# ================================================================================================================
	#  4 · el tope de 3 s corta el haz
	# ================================================================================================================
	_preparar("fuego", glifos_haz)
	sale = await _lanzar_haz()
	activo = await _sostener(Hechizo.HAZ_SOSTENIDO_MAX_S + 0.5)
	fin = _ultimo_fin()
	_ok("4 mantener más de 3 s lo corta solo (motivo tope, %.2f s)" % float(fin.get("s", -1)), sale and activo and String(fin.get("motivo", "")) == "tope" and absf(float(fin.get("s", 0)) - Hechizo.HAZ_SOSTENIDO_MAX_S) < 0.2, str(fin))
	_ok("4 y tras el tope la ventana queda cerrada aunque se siga manteniendo la tecla", lanzador._haz_sost.is_empty())
	_tecla(KEY_1, false)
	await avanzar_s(1.5)

	# ================================================================================================================
	#  5 · sin tinta
	# ================================================================================================================
	_preparar("fuego", glifos_haz)
	sale = await _lanzar_haz()
	activo = await _sostener(0.3)
	lanzador.feedback_text = ""
	lanzador.tinta.frascos = 0
	lanzador.tinta.actual = 0.01                          # no llega ni a un fotograma de sostén
	await avanzar(3)
	fin = _ultimo_fin()
	_ok("5 sin tinta el haz se corta (motivo tinta)", sale and activo and String(fin.get("motivo", "")) == "tinta", str(fin))
	_ok("5 y avisa «%s»" % Lanzador3D.AVISO_HAZ_SIN_TINTA, lanzador.feedback_text == Lanzador3D.AVISO_HAZ_SIN_TINTA, "«%s»" % lanzador.feedback_text)
	_tecla(KEY_1, false)
	await avanzar_s(1.5)

	# ================================================================================================================
	#  6 · un golpe la corta
	# ================================================================================================================
	_preparar("fuego", glifos_haz)
	sale = await _lanzar_haz()
	activo = await _sostener(0.3)
	jugador.set("_t_golpe", 0.3)                          # lo que pone el golpe recibido (`recibir_golpe`)
	await avanzar(3)
	fin = _ultimo_fin()
	_ok("6 un golpe recibido corta el haz (motivo golpe)", sale and activo and String(fin.get("motivo", "")) == "golpe", str(fin))
	_tecla(KEY_1, false)
	await avanzar_s(1.5)

	# ================================================================================================================
	#  7 · flecha: volver a pulsar no sostiene nada
	# ================================================================================================================
	_preparar("fuego", ["flecha"])
	var n_e: int = _n_empieza()
	_apuntar_este()
	await avanzar(2)
	_tecla(KEY_1, true)
	await avanzar(3)
	_tecla(KEY_1, false)
	await avanzar(20)
	_ok("7 tras una flecha no hay ventana de sostén", lanzador._haz_sost.is_empty())
	_tecla(KEY_1, true)
	await avanzar(4)
	_tecla(KEY_1, false)
	await avanzar(2)
	_ok("7 y volver a pulsar su tecla no sostiene (sin eventos nuevos)", _n_empieza() == n_e and lanzador._haz_sost.is_empty())
	if lanzador.modo_lanzar:
		lanzador._cancelar_modo()
	await avanzar_s(1.5)

	# ================================================================================================================
	#  8 · la sobrecarga sigue como siempre (cobra el doble) y el haz sobrecargado también se sostiene
	# ================================================================================================================
	# 30/12: con `HAZ_MANTENIDO` (de serie) la tecla mantenida lanza el chorro y no sobrecarga; aquí se mide la sobrecarga de antes.
	var mantenido_antes: bool = Hechizo.HAZ_MANTENIDO
	Hechizo.HAZ_MANTENIDO = false
	_preparar("fuego", glifos_haz)
	tinta0 = _tinta()
	_apuntar_este()
	await avanzar(2)
	_tecla(KEY_1, true)
	await avanzar(3)
	var n_f: int = 0
	while lanzador.modo_lanzar and lanzador.t_mantener < Lanzador3D.T_SOBRECARGA + 0.1 and n_f < 600:
		await process_frame
		n_f += 1
	var sobrecargada: bool = bool(lanzador._preparado.get("sobrecarga", false))
	_tecla(KEY_1, false)
	var gasto: float = 0.0
	n_f = 0
	while lanzador._haz_sost.is_empty() and n_f < 120:
		await process_frame
		n_f += 1
		if gasto == 0.0 and tinta0 - _tinta() > 0.1:
			gasto = tinta0 - _tinta()
	_ok("8 mantener > 0,8 s sobrecarga el haz: cobra el DOBLE (%.1f × 2)" % coste, sobrecargada and absf(gasto - coste * 2.0) < 0.8, "sobrecargada %s · t_mantener %.2f · gastó %.2f" % [str(sobrecargada), lanzador.t_mantener, gasto])
	activo = await _sostener(0.5)
	_ok("8 y el haz sobrecargado también se sostiene", activo)
	_tecla(KEY_1, false)
	await avanzar_s(1.5)
	Hechizo.HAZ_MANTENIDO = mantenido_antes


## ¿Algún brasero de los puestos arde? (el de 9 o el de 8 casillas según la prueba)
func _brasero_lit_cerca(n: int) -> bool:
	for b in _braseros:
		if is_instance_valid(b) and (b as Node).name == "r_brasero_%d" % n:
			return bool((b as Reactivo3D).is_lit)
	return false
