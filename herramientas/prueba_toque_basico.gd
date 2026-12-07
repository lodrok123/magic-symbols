extends "res://herramientas/escenario_base.gd"
## 7/12/2026 (Pablo, D02) · TOQUE BÁSICO: un sello de fuego o de agua SIN ningún glifo ya no se rechaza; sale como un toque que actúa en la casilla de DELANTE de la jugadora
## (hacia donde apunta; si delante hay pared, en la suya), cubre esa casilla entera y cuesta `Dano.TINTA_TOQUE` (4) de tinta. La tierra sola hace su piedra que levita (8 de tinta; antes, el 7/12/2026, su losa).
## Ejecutar (sin ventana):
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_toque_basico.gd
## Mapa: PtNuevos1 (sala abierta de la casilla (6,3) a la (18,9); la fila 2 es pared). No usa el kit de la demo: los seis elementos.

const SALA_Y: int = 6                               ## fila de la sala donde se prueba hacia el este
const C_JUGADORA: Vector2i = Vector2i(10, SALA_Y)
const C_DELANTE: Vector2i = Vector2i(11, SALA_Y)
const C_PARED: Vector2i = Vector2i(10, 3)           ## primera fila de la sala: al norte (10,2) es pared

var salidas: Array = []
var vivos: Array = []                               ## [{celdas}] de cada hechizo vivo que nació
var _fx: Vfx3D = null
var _plataforma_lanzada: bool = false


func _reactivo(tipo: String, c: Vector2i) -> Reactivo3D:
	var r := Reactivo3D.new()
	r.name = "toque_%s_%d_%d" % [tipo, c.x, c.y]
	r.preparar(tipo, c, "", _fx, null)
	r.position = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	maqueta.add_child(r)
	return r


## Una página con solo el sello: la deja lista, con la recarga a cero y la tinta llena.
func _pagina_sola(elemento: String) -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	lanzador.cooldown_left[0] = 0.0
	lanzador.tinta.actual = 100.0


## Lanza la página 0 hacia `dir` desde `desde` y espera a que el hechizo nazca. Devuelve {celdas} de lo que nació ({} si no salió): el HechizoVivo de un toque muere en un par de fotogramas, así que se guardan sus casillas al nacer.
func _tocar(elemento: String, desde: Vector2i, dir: Vector3) -> Dictionary:
	colocar_jugador(desde)
	await avanzar(2)
	_pagina_sola(elemento)
	var n_vivos: int = vivos.size()
	var salio: bool = lanzador.lanzar_pagina_ya(0, jugador.position, dir)
	await avanzar(2)
	if not salio or vivos.size() == n_vivos:
		return {}
	return vivos.back() as Dictionary


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaPtNuevos1.tscn")
	Repertoire.unlock_element("tierra")
	if lanzador == null or jugador == null:
		_ok("escena preparada", false)
		return
	_fx = maqueta.get("_fx") as Vfx3D
	lanzador.lanzamiento_inteligente = false
	lanzador.fichas_combate.clear()
	lanzador.lanzado.connect(func(el: String, forma: String, n: int) -> void: salidas.append([el, forma, n]))
	lanzador.hechizo_vivo_creado.connect(func(v: HechizoVivo) -> void: vivos.append({"celdas": v._celdas_volumen.duplicate()}))
	lanzador.plataforma_tierra_lanzada.connect(func() -> void: _plataforma_lanzada = true)
	for g in get_nodes_in_group("combate3d"):
		g.set("quieto", true)

	# --- 0 · el criterio, sin escena ---
	_ok("0.1 el toque es de fuego y agua sin glifos (y de nada más)", Hechizo.es_toque_de("fuego", 0) and Hechizo.es_toque_de("agua", 0)
		and not Hechizo.es_toque_de("tierra", 0) and not Hechizo.es_toque_de("fuego", 1) and not Hechizo.es_toque_de("magma", 0) and not Hechizo.es_toque_de("agua", 3))
	_ok("0.2 la tinta del toque es la mitad del nivel más bajo", is_equal_approx(Dano.TINTA_TOQUE, float(Dano.TINTA_BASE[0]) * 0.5) and is_equal_approx(Dano.TINTA_TOQUE, 4.0), str(Dano.TINTA_TOQUE))

	# --- 1 · el libro no lo rechaza, y dice lo mismo que se cobra ---
	for elemento in ["fuego", "agua"]:
		_pagina_sola(elemento)
		var res: Dictionary = lanzador.resumen_pagina(0)
		var h: Hechizo = res["hechizo"] as Hechizo
		_ok("1 %s: la pestaña está lista (page_ready)" % elemento, lanzador.page_ready(0))
		_ok("1 %s: el libro no avisa de «falta algún glifo»" % elemento, not "|".join(PackedStringArray(res["avisos"])).contains("falta"), str(res["avisos"]))
		_ok("1 %s: el hechizo del libro es un toque" % elemento, h != null and h.toque)
		_ok("1 %s: el libro enseña 4 de tinta, igual que el hechizo" % elemento, is_equal_approx(float(res["tinta_prevista"]), Dano.TINTA_TOQUE) and is_equal_approx(h.coste_tinta, Dano.TINTA_TOQUE) and is_equal_approx(float((res["resumen"] as Dictionary)["tinta"]), Dano.TINTA_TOQUE),
			"%s · %s" % [str(res["tinta_prevista"]), str(h.coste_tinta if h != null else -1.0)])
		_ok("1 %s: el libro dice que actúa delante" % elemento, (res["notas"] as Array).has("Toque: actúa en la casilla de delante"), str(res["notas"]))
		# 7/12/2026 (Pablo: «demasiado grandes»): el tamaño que se ve es `Hechizo.TOQUE_SEMIEJE_CAS` (0,15, antes 0,5); que actúe en la casilla entera lo comprueban las secciones 3 y 4.
		_ok("1 %s: se dibuja con el tamaño del toque (semiejes de %.2f), no más grande que media casilla" % [elemento, Hechizo.TOQUE_SEMIEJE_CAS], h != null and is_equal_approx(h.semieje_x, Hechizo.TOQUE_SEMIEJE_CAS) and is_equal_approx(h.semieje_y, Hechizo.TOQUE_SEMIEJE_CAS) and is_equal_approx(h.semieje_z, Hechizo.TOQUE_SEMIEJE_CAS) and Hechizo.TOQUE_SEMIEJE_CAS < 0.5)
	# con un glifo ya no es un toque: tinta de siempre y sin nota
	_pagina_sola("fuego")
	lanzador.place_sigil("flecha")
	var con_glifo: Dictionary = lanzador.resumen_pagina(0)
	_ok("1 fuego + flecha ya no es un toque (la tinta de siempre, sin nota)", not (con_glifo["hechizo"] as Hechizo).toque and is_equal_approx(float(con_glifo["tinta_prevista"]), Dano.tinta_de(con_glifo["hechizo"] as Hechizo)) and float(con_glifo["tinta_prevista"]) > Dano.TINTA_TOQUE and not (con_glifo["notas"] as Array).has("Toque: actúa en la casilla de delante"), str(con_glifo["tinta_prevista"]))
	# otros elementos sin glifos siguen pidiendo glifo
	Repertoire.unlock_element("hielo")
	_pagina_sola("hielo")
	_ok("1 hielo sin glifos sigue sin lanzarse (le falta algún glifo)", not lanzador.page_ready(0) and not lanzador._preparar_pagina(0) and lanzador.feedback_text.contains("glifo"), lanzador.feedback_text)

	# --- 2 · preparar, cobrar y tiempo ---
	for elemento in ["fuego", "agua"]:
		colocar_jugador(C_JUGADORA)
		await avanzar(2)
		_pagina_sola(elemento)
		var tiempo_antes: float = Engine.time_scale
		var tinta_antes: float = lanzador.tinta.actual
		lanzador.cast_page(0)
		_ok("2 %s: preparar entra en el modo de apuntar (ya no se rechaza)" % elemento, lanzador.modo_lanzar, lanzador.feedback_text)
		_ok("2 %s: preparar no cobra tinta" % elemento, is_equal_approx(lanzador.tinta.actual, tinta_antes))
		lanzador._cancelar_modo()
		_ok("2 %s: cancelar devuelve el tiempo y no dispara" % elemento, is_equal_approx(Engine.time_scale, tiempo_antes) and not lanzador.modo_lanzar)
		var n_antes: int = salidas.size()
		_pagina_sola(elemento)
		tinta_antes = lanzador.tinta.actual
		var salio: bool = lanzador.lanzar_pagina_ya(0, jugador.position, Vector3.RIGHT)
		_ok("2 %s: lanzar_pagina_ya lo acepta" % elemento, salio)
		_ok("2 %s: cobra exactamente 4 de tinta" % elemento, is_equal_approx(tinta_antes - lanzador.tinta.actual, Dano.TINTA_TOQUE), "cobró %.3f" % (tinta_antes - lanzador.tinta.actual))
		_ok("2 %s: sale una vez y con manifestación" % elemento, salidas.size() == n_antes + 1 and int(salidas.back()[2]) > 0, str(salidas.back() if not salidas.is_empty() else []))
		await avanzar(20)

	# --- 3 · dónde nace ---
	var hechizos_dir: Array = [[Vector3.RIGHT, Vector2i(1, 0)], [Vector3.LEFT, Vector2i(-1, 0)], [Vector3.BACK, Vector2i(0, 1)], [Vector3.FORWARD, Vector2i(0, -1)]]
	for elemento in ["fuego", "agua"]:
		for d in hechizos_dir:
			var v: Dictionary = await _tocar(elemento, C_JUGADORA, d[0])
			var esperado: Vector2i = C_JUGADORA + (d[1] as Vector2i)
			var celdas: Array = v.get("celdas", [])
			_ok("3 %s hacia %s: nace en la casilla de delante %s y solo en ella" % [elemento, str(d[1]), str(esperado)], not v.is_empty() and celdas.size() == 1 and celdas[0] == esperado, str(celdas))
			await avanzar(30)
		# diagonal: manda el eje dominante (criterio de GlifoSuelo.celda_base)
		var vd: Dictionary = await _tocar(elemento, C_JUGADORA, Vector3(1.0, 0.0, 0.4).normalized())
		_ok("3 %s en diagonal (más hacia el este): el eje dominante" % elemento, not vd.is_empty() and vd["celdas"] == [C_JUGADORA + Vector2i(1, 0)], str(vd.get("celdas", [])))
		await avanzar(30)
		# pared delante: en la casilla de la jugadora
		var vp: Dictionary = await _tocar(elemento, C_PARED, Vector3.FORWARD)
		_ok("3 %s con pared delante: nace en la casilla de la jugadora" % elemento, not vp.is_empty() and vp["celdas"] == [C_PARED], str(vp.get("celdas", [])))
		await avanzar(30)
		# se sale del mapa: lo mismo
		var fuera_c: Vector2i = Vector2i(0, 0)
		var vf: Dictionary = await _tocar(elemento, fuera_c, Vector3.LEFT)
		_ok("3 %s en el borde del mapa mirando hacia fuera: nace en la casilla de la jugadora" % elemento, not vf.is_empty() and vf["celdas"] == [fuera_c], str(vf.get("celdas", [])))
		await avanzar(30)
	# la previsión del indicador pinta esa misma casilla
	colocar_jugador(C_JUGADORA)
	await avanzar(2)
	_pagina_sola("fuego")
	lanzador.cast_page(0)
	lanzador._origen_vivo = jugador.position
	lanzador._pintar_previsualizacion(jugador.position, Vector3.RIGHT)
	var pintadas: Array = []
	for m in lanzador._prev_casillas:
		if is_instance_valid(m) and (m as MeshInstance3D).visible:
			pintadas.append(Terreno3D.celda_de((m as MeshInstance3D).position))
	_ok("3 la previsión pinta SOLO la casilla de delante", pintadas == [C_DELANTE], str(pintadas))
	lanzador._cancelar_modo()

	# --- 4 · lo que hace en esa casilla ---
	# 4a · fuego prende un seto
	var seto: Reactivo3D = _reactivo("seto", C_DELANTE)
	var vida_antes: float = float(jugador.get("vida"))
	var v_seto: Dictionary = await _tocar("fuego", C_JUGADORA, Vector3.RIGHT)
	_ok("4a fuego: sale hacia un seto que bloquea la casilla (no la toma por pared)", not v_seto.is_empty() and v_seto["celdas"] == [C_DELANTE], str(v_seto.get("celdas", [])))
	await avanzar_s(1.5)
	_ok("4a fuego: el seto de la casilla de delante arde", is_instance_valid(seto) and (seto.estado != Reactivo3D.EstadoObj.SANO or seto.is_lit), str(seto.estado if is_instance_valid(seto) else -1))
	_ok("4a fuego: la jugadora no se quema (la llama está en la casilla de delante)", is_equal_approx(float(jugador.get("vida")), vida_antes), "%.1f → %.1f" % [vida_antes, float(jugador.get("vida"))])
	await avanzar_s(6.0)
	# 4a bis · 7/12/2026 (Pablo: «revisa que el fuego propio no dañe»): el toque de fuego no hiere a quien lo lanza, ni cuando nace a sus pies (pared delante)
	# ni si se mete en su casilla. Se espera más que la gracia del fuego amigo (`HechizoVivo.GRACIA_PROPIA_S`), dentro de la vida de la llama.
	var vida_pared: float = float(jugador.get("vida"))
	var v_pies: Dictionary = await _tocar("fuego", C_PARED, Vector3.FORWARD)
	_ok("4a bis fuego con pared delante: la llama nace a sus pies", not v_pies.is_empty() and v_pies["celdas"] == [C_PARED], str(v_pies.get("celdas", [])))
	await avanzar_s(2.5)
	_ok("4a bis fuego a sus pies: la jugadora no pierde vida pasada la gracia", is_equal_approx(float(jugador.get("vida")), vida_pared), "%.1f → %.1f" % [vida_pared, float(jugador.get("vida"))])
	await avanzar_s(4.0)
	var vida_entra: float = float(jugador.get("vida"))
	var v_entra: Dictionary = await _tocar("fuego", C_JUGADORA, Vector3.RIGHT)
	_ok("4a bis fuego delante para meterse en ella", not v_entra.is_empty() and v_entra["celdas"] == [C_DELANTE], str(v_entra.get("celdas", [])))
	colocar_jugador(C_DELANTE)
	await avanzar_s(2.5)
	_ok("4a bis la jugadora entra en la casilla de su toque de fuego y no se quema", is_equal_approx(float(jugador.get("vida")), vida_entra), "%.1f → %.1f" % [vida_entra, float(jugador.get("vida"))])
	colocar_jugador(C_JUGADORA)
	await avanzar_s(4.0)
	# 4b · fuego enciende un brasero apagado y agua lo apaga
	var brasero: Reactivo3D = _reactivo("brasero", C_DELANTE + Vector2i(0, 2))
	var desde: Vector2i = C_JUGADORA + Vector2i(0, 2)
	_ok("4b el brasero nace apagado", not brasero.is_lit)
	var v_fb: Dictionary = await _tocar("fuego", desde, Vector3.RIGHT)
	_ok("4b fuego: nace en la casilla del brasero", not v_fb.is_empty() and v_fb["celdas"] == [C_DELANTE + Vector2i(0, 2)], str(v_fb.get("celdas", [])))
	await avanzar_s(1.0)
	_ok("4b fuego: el brasero se enciende", brasero.is_lit)
	var v_ab: Dictionary = await _tocar("agua", desde, Vector3.RIGHT)
	_ok("4b agua: nace en la casilla del brasero", not v_ab.is_empty() and v_ab["celdas"] == [C_DELANTE + Vector2i(0, 2)], str(v_ab.get("celdas", [])))
	await avanzar_s(1.5)
	_ok("4b agua: el brasero se apaga", not brasero.is_lit)
	# 4c · agua: echa agua en la casilla de delante (la cantidad base: unas milésimas de profundidad que se absorben, como la del hechizo sin glifos de siempre) y no en las de al lado
	var libre: Vector2i = C_DELANTE + Vector2i(0, -2)
	var v_ag: Dictionary = await _tocar("agua", C_JUGADORA + Vector2i(0, -2), Vector3.RIGHT)
	var max_delante: float = 0.0
	var max_lado: float = 0.0
	for _k in range(12):
		await avanzar_s(0.25)
		max_delante = maxf(max_delante, Terreno3D.agua_sim.profundidad_casilla(libre))
		max_lado = maxf(max_lado, maxf(Terreno3D.agua_sim.profundidad_casilla(libre + Vector2i(0, -1)), Terreno3D.agua_sim.profundidad_casilla(libre + Vector2i(0, 1))))
	_ok("4c agua: la casilla de delante recibe agua de la simulación", not v_ag.is_empty() and max_delante > 0.005, "profundidad máx. %.4f (lados %.4f)" % [max_delante, max_lado])
	# 4d · fuego derrite el hielo del suelo de la casilla de delante (el camino genérico: `marcar_celda` → reacciones del suelo)
	var hielo_c: Vector2i = C_DELANTE + Vector2i(2, 0)
	Terreno3D.estados.poner(hielo_c, EstadosSuelo3D.HELADA, true)
	_ok("4d la casilla de delante está helada antes del fuego", Terreno3D.estados.tiene(hielo_c, EstadosSuelo3D.HELADA))
	var v_q: Dictionary = await _tocar("fuego", C_JUGADORA + Vector2i(2, 0), Vector3.RIGHT)
	await avanzar_s(1.0)
	_ok("4d fuego: derrite el hielo de la casilla de delante", not v_q.is_empty() and not Terreno3D.estados.tiene(hielo_c, EstadosSuelo3D.HELADA))
	# lo mismo, una casilla más allá, no se toca: el toque cubre UNA casilla
	var hielo_lejos: Vector2i = C_DELANTE + Vector2i(3, 0)
	Terreno3D.estados.poner(hielo_lejos, EstadosSuelo3D.HELADA, true)
	var v_q2: Dictionary = await _tocar("fuego", C_JUGADORA + Vector2i(2, 0), Vector3.RIGHT)
	await avanzar_s(1.0)
	_ok("4d fuego: el hielo de la casilla de DESPUÉS de la de delante sigue helado", not v_q2.is_empty() and Terreno3D.estados.tiene(hielo_lejos, EstadosSuelo3D.HELADA))
	# --- 5 · la tierra sola hace su piedra (7/12/2026: antes levantaba una losa; prueba_piedra_tierra mira qué hace) ---
	colocar_jugador(Vector2i(8, 5))
	await avanzar(2)
	_pagina_sola("tierra")
	var tinta_t: float = lanzador.tinta.actual
	var n_t: int = salidas.size()
	_plataforma_lanzada = false
	var salio_t: bool = lanzador.lanzar_pagina_ya(0, Terreno3D.centro_de(Vector2i(10, 5), Terreno3D.y_pies(Vector2i(10, 5))), Vector3.RIGHT)
	await avanzar(10)
	_ok("5 tierra sola: se lanza, cobra 8 (no 4) y crea su piedra (ya no una losa)", salio_t and salidas.size() == n_t + 1 and is_equal_approx(tinta_t - lanzador.tinta.actual, float(Dano.TINTA_BASE[0])) and _plataforma_lanzada
		and lanzador.piedra_tierra() != null and Terreno3D.plataformas_tierra.is_empty(),
		"cobró %.2f · salidas %d→%d · señal %s · aviso «%s»" % [tinta_t - lanzador.tinta.actual, n_t, salidas.size(), str(_plataforma_lanzada), lanzador.feedback_text])
	_pagina_sola("tierra")
	_ok("5 tierra sola no es un toque", not (lanzador.resumen_pagina(0)["hechizo"] as Hechizo).toque)
