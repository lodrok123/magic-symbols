extends "res://herramientas/escenario_base.gd"
## PRUEBA · CAST DE LA JUGADORA, FASE A (9/12; docs/CONCEPTO_CAST_JUGADORA_2026-12-09.md, «Implementación · Fase A»). Sin ventana:
##   1  tiempos: de soltar a `conjuro_fase("disparo")` = `t_disparo` de la variación × escala del elemento (± 1 fotograma), y de soltar al fin de `_lanzando` (se anota, sin objetivo fijo)
##   2  cancelación del cierre: moverse a los 0,05 s del disparo NO cancela, a los 0,12 s SÍ (y suena `libro_cierra`); un haz sostenido no se cancela; otra página corta el cierre
##   3  flecha + fuego ya no usa el conjuro UAL (apunta con `pj.apuntar()` y lanza por el cast point de su nombre)
##   4  el libro está «en_mano_abierto» mientras se lanza y vuelve al cinto al acabar
##   5  TintaConjuro3D: existe tras `ConjuroVfx3D.conectar`, hilo en «voluta», aros hasta «disparo», círculo de glifos al apuntar, y nada colgado tras 1 s
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_cast_fase_a.gd

const DESDE := Vector2i(6, 24)
const POSICIONES: Dictionary = {"x_mano": ["linea_x"], "alto": ["altura"], "abajo": ["barrera", "linea_x", "linea_x", "linea_x"]}       # las mismas recetas de prueba_cast_points
const FOTOGRAMA: float = 1.0 / 30.0

var pj: Pj3D = null
var vfx: ConjuroVfx3D = null
var fases: Array = []            ## [[fase, t]] de la última pasada
var _por_nombre0: Dictionary = {}


func _datos_de(nombre: String, elem: String, glifos: Array = []) -> Dictionary:
	var r := Lanzador3D.Receta3D.new(Vector2.RIGHT)
	for g in (glifos if not glifos.is_empty() else (POSICIONES[nombre] as Array)):
		r.apply(String(g))
	var rune: RuneData = load("res://nucleo/%s_rune.tres" % elem) as RuneData
	return {"indice": 0, "receta": r, "rune": rune, "calidad": 1.0, "glifos": glifos if not glifos.is_empty() else POSICIONES[nombre], "elemento_nombre": elem}


func _listo() -> void:
	lanzador.cooldown_left[0] = 0.0
	lanzador.cooldown_left[1] = 0.0
	if jugador.tinta != null:
		jugador.tinta.actual = 100.0


## Espera a que acabe cualquier lanzamiento anterior y deja a la jugadora quieta en idle.
func _reposo() -> void:
	var t: float = 0.0
	while (lanzador.conjurando or bool(jugador.get("_lanzando"))) and t < 5.0:
		t += await avanzar_s(0.1)
	jugador.set("_lanzando", false)
	jugador.set("_t_lanzar", 0.0)
	pj.soltar_lanzar()
	_listo()
	fases.clear()
	await avanzar_s(0.5)


## Lanza `nombre` (x_mano · alto · abajo) con `elem` y devuelve {disparo, fin, instante_previsto, cast}: tiempos desde soltar, en segundos de reloj.
func _medir(nombre: String, elem: String, sin_haz: bool = true) -> Dictionary:
	if sin_haz:
		CastPoints.POR_NOMBRE.erase("haz")           # la receta de x_mano (ᛁ sola) es un haz: aquí se mide el gesto de la variación, no el del haz
	await _reposo()
	fases.clear()
	var datos: Dictionary = _datos_de(nombre, elem)
	var t0: float = reloj.t
	lanzador.lanzar_ahora(datos, jugador.position, Vector3.RIGHT, true)
	var previsto: float = pj.tiempo_instante()
	var activo: String = pj.punto_activo()
	var t_fin: float = -1.0
	var dur_devuelta: float = float(jugador.get("_t_lanzar"))
	while reloj.t - t0 < 6.0:
		await process_frame
		if not bool(jugador.get("_lanzando")) and t_fin < 0.0:
			t_fin = reloj.t - t0
			break
	var t_disp: float = -1.0
	for f in fases:
		if String(f[0]) == "disparo":
			t_disp = float(f[1]) - t0
	return {"disparo": t_disp, "fin": t_fin, "previsto": previsto, "cast": activo, "dur": dur_devuelta}


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar()
	Repertoire.activate_all()
	Repertoire.max_sigils_per_page = maxi(Repertoire.max_sigils_per_page, 8)
	colocar_jugador(DESDE)
	await avanzar(5)
	pj = jugador.get("pj") as Pj3D
	_ok("0 la jugadora tiene modelo con AnimationPlayer", pj != null and pj._ap != null)
	if pj == null or pj._ap == null:
		return
	var guardado: Dictionary = CastPoints.a_diccionario()
	_por_nombre0 = CastPoints.POR_NOMBRE.duplicate()
	CastPoints.usar_familia = false     # 9/12 (merge con el gesto por familia VFX del 7/12): aquí se mide el gesto de cada variación por su nombre derivado
	vfx = maqueta.find_child("ConjuroVfx3D", true, false) as ConjuroVfx3D
	if vfx == null:
		vfx = ConjuroVfx3D.conectar(lanzador, maqueta)
	lanzador.conjuro_fase.connect(func(f: String, _e: String, _p: Vector3) -> void: fases.append([f, reloj.t]))
	Sfx.REGISTRAR = true
	_probar_ventana()

	# --- 0 · los datos ---
	for id in CastPoints.VARIACIONES:
		var d: Dictionary = CastPoints.datos(String(id))
		_ok("0 %s: tiene `t_disparo` > 0 y `sostener` = 0,05" % id, float(d["t_disparo"]) > 0.0 and is_equal_approx(float(d["sostener"]), 0.05), "t_disparo %s · sostener %s" % [d["t_disparo"], d["sostener"]])
	_ok("0 los objetivos: x_mano, x_empuje y x_haz 0,25 · alto 0,30 · abajo 0,35", is_equal_approx(CastPoints.datos("x_mano")["t_disparo"], 0.25) and is_equal_approx(CastPoints.datos("x_empuje")["t_disparo"], 0.25)
		and is_equal_approx(CastPoints.datos("x_haz")["t_disparo"], 0.25) and is_equal_approx(CastPoints.datos("alto_cielo")["t_disparo"], 0.30) and is_equal_approx(CastPoints.datos("alto_alza")["t_disparo"], 0.30)
		and is_equal_approx(CastPoints.datos("abajo_golpe")["t_disparo"], 0.35) and is_equal_approx(CastPoints.datos("abajo_deja")["t_disparo"], 0.35))
	_ok("0 la tabla del lab imprime `t_disparo` y G lo guarda", CastPoints.tabla_texto().contains("t_disparo 0.25") and (CastPoints.a_diccionario()["variaciones"]["x_mano"] as Dictionary).has("t_disparo"))
	for el in ["defecto", "fuego", "agua", "viento", "rayo", "hielo", "tierra"]:
		var t: Array = Lanzador3D.RETARDO_CONJURO[el]
		var suma: float = float(t[0]) + float(t[1]) + float(t[2])
		_ok("0 RETARDO_CONJURO %s ≈ 0,25 s" % el, suma >= 0.15 and suma <= 0.36, "%.2f (tierra suma 0,35 con los valores pedidos)" % suma)

	# --- 1 · tiempos de disparo y de fin ---
	var casos: Array = [["x_mano", "fire", 1.0], ["alto", "fire", 1.0], ["abajo", "fire", 1.0], ["x_mano", "lightning", 0.6], ["x_mano", "earth", 1.3]]
	var anotar: PackedStringArray = []
	# 9/12: un lanzamiento de calentamiento que no se mide. El primero de la partida compila shaders y llega ~0,05 s tarde (medido: 0,300 en frío, 0,256 en caliente).
	await _medir("x_mano", "fire")
	for caso in casos:
		var nombre: String = String(caso[0])
		var elem: String = String(caso[1])
		var esc: float = float(caso[2])
		var id: String = CastPoints.variacion_de(nombre)
		var objetivo: float = float(CastPoints.datos(id)["t_disparo"]) * esc
		var m: Dictionary = await _medir(nombre, elem)
		_ok("1 %s · %s (×%.1f): el cast point activo es %s" % [nombre, elem, esc, id], String(m["cast"]) == id, String(m["cast"]))
		_ok("1 %s · %s: soltar → disparo = %.3f s (± 1 fotograma)" % [nombre, elem, objetivo], absf(float(m["disparo"]) - objetivo) <= FOTOGRAMA + 0.005, "medido %.3f · previsto por el clip %.3f" % [float(m["disparo"]), float(m["previsto"])])
		_ok("1 %s · %s: el lanzamiento acaba (cuenta atrás `_t_lanzar`)" % [nombre, elem], float(m["fin"]) > float(m["disparo"]), "fin %.3f" % float(m["fin"]))
		anotar.append("%s/%s: disparo %.3f s (objetivo %.3f) · fin de _lanzando %.3f s (devuelto %.3f)" % [nombre, elem, float(m["disparo"]), objetivo, float(m["fin"]), float(m["dur"])])
	for linea in anotar:
		_aviso("1 tiempos", linea)
	await _reposo()
	CastPoints.POR_NOMBRE = _por_nombre0.duplicate()

	# --- 4 · el libro durante el lanzamiento ---
	CastPoints.POR_NOMBRE.erase("haz")
	await _reposo()
	lanzador.lanzar_ahora(_datos_de("x_mano", "fire"), jugador.position, Vector3.RIGHT, true)
	await avanzar(2)
	_ok("4 el libro está `en_mano_abierto` mientras se lanza", String(pj._libro_estado) == "en_mano_abierto", String(pj._libro_estado))
	await _reposo()
	_ok("4 al acabar el libro vuelve al cinto", pj._libro == null and (String(pj._libro_estado) == "cinto" or String(pj._libro_estado) == "volando"), String(pj._libro_estado))
	CastPoints.POR_NOMBRE = _por_nombre0.duplicate()

	# --- 2 · cancelar el cierre ---
	# Por qué abajo_golpe: es el cierre más largo (el resto del clip tras el instante dura más de 0,12 s).
	CastPoints.POR_NOMBRE.erase("haz")
	for caso in [["abajo", "fire", 0.05, false], ["abajo", "fire", 0.12, true]]:
		await _reposo()
		Sfx.CONTEO.clear()
		var espera_ms: float = float(caso[2])
		lanzador.lanzar_ahora(_datos_de(String(caso[0]), String(caso[1])), jugador.position, Vector3.RIGHT, true)
		var tl: float = 0.0
		while not _hubo("disparo") and tl < 3.0:
			tl += await avanzar_s(0.03)
		# 9/12 (merge): la ventana cuenta tiempo de JUEGO; el hitstop de salida del hechizo (Sensacion3D.juice_hechizo) la congela. Se mide desde que acaba.
		var th: float = 0.0
		var congelada := true
		while float(jugador.get("_t_hitstop")) > 0.0 and th < 1.0:
			var previo := float(jugador.get("_t_cola_lanzar"))
			th += await avanzar_s(0.005)
			congelada = congelada and is_equal_approx(previo, float(jugador.get("_t_cola_lanzar")))
		_ok("B1 la pausa de impacto no consume la cola", congelada, str(th))
		var resto: float = float(jugador.get("_t_lanzar"))
		# Se espera con el contador de la propia jugadora (`_t_cola_lanzar`, tiempo de juego), no sumando fotogramas: a --fixed-fps 30 cada uno son 0,033 s
		# y «esperar 0,05 y dar dos fotogramas» ya se pasaba de la ventana. El caso «pronto» pulsa en cuanto acaba el hitstop y comprueba que la pulsación
		# llegó antes de T_COLA_LANZAR; el caso «tarde» espera a `espera_ms` de cola.
		var tc: float = 0.0
		while bool(caso[3]) and float(jugador.get("_t_cola_lanzar")) < espera_ms and tc < 1.0:
			tc += await avanzar_s(0.005)
		var antes: int = Sfx.veces("libro_cierra")
		_tecla(KEY_W, true)
		await avanzar(1)
		var cola_al_pulsar: float = float(jugador.get("_t_cola_lanzar"))
		await avanzar(1)
		var sigue: bool = bool(jugador.get("_lanzando"))
		if not bool(caso[3]):
			_ok("2 (el caso «pronto» pulsa dentro de la ventana: cola %.3f s < %.2f s)" % [cola_al_pulsar, Jugador3D.T_COLA_LANZAR], cola_al_pulsar < Jugador3D.T_COLA_LANZAR)
			espera_ms = cola_al_pulsar
		_tecla(KEY_W, false)
		var cerro: int = Sfx.veces("libro_cierra") - antes
		if bool(caso[3]):
			_ok("2 moverse a los %.2f s del disparo SÍ cancela el cierre (quedaban %.2f s)" % [espera_ms, resto], not sigue and resto > 0.2, "sigue _lanzando = %s" % sigue)
			_ok("2 y se pide `libro_cierra` (el «clac»)", cerro >= 1, "%d veces" % cerro)
			_ok("2 PlayLog anota `cast_cancelado`", not eventos("cast_cancelado").is_empty() and String(eventos("cast_cancelado").back().get("motivo", "")) == "movimiento")
			_ok("2 la jugadora vuelve a idle y el libro se va al cinto", not pj.cast_activo() and pj._libro == null)
		else:
			_ok("2 moverse a los %.2f s del disparo NO cancela (quedaban %.2f s)" % [espera_ms, resto], sigue and resto > 0.2, "sigue _lanzando = %s" % sigue)
			_ok("2 y no suena `libro_cierra` todavía", cerro == 0, "%d veces" % cerro)
	# Fin natural: también suena el clac.
	await _reposo()
	Sfx.CONTEO.clear()
	lanzador.lanzar_ahora(_datos_de("x_mano", "fire"), jugador.position, Vector3.RIGHT, true)
	var tn: float = 0.0
	while bool(jugador.get("_lanzando")) and tn < 5.0:
		tn += await avanzar_s(0.05)
	_ok("2 al acabar el lanzamiento sin tocar nada suena `libro_cierra`", Sfx.veces("libro_cierra") >= 1, "%d veces" % Sfx.veces("libro_cierra"))
	# Otra página corta el cierre y la pulsación no se pierde.
	await _reposo()
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	lanzador.place_sigil("flecha")
	_listo()
	lanzador.lanzar_ahora(_datos_de("abajo", "fire"), jugador.position, Vector3.RIGHT, true)
	var tp: float = 0.0
	while not _hubo("disparo") and tp < 3.0:
		tp += await avanzar_s(0.03)
	await avanzar_s(0.25)           # (el hitstop del disparo congela a la jugadora unos fotogramas: su reloj de cancelación no corre mientras)
	_listo()
	lanzador.pulsar_pagina(0)
	await avanzar(2)
	_ok("2 pulsar otra página pasada la ventana corta el cierre y empieza a apuntar la nueva", lanzador.modo_lanzar and not eventos("cast_cancelado").is_empty() and String(eventos("cast_cancelado").back().get("motivo", "")) == "pagina",
		"modo_lanzar %s" % lanzador.modo_lanzar)
	var inicio_marcha := jugador.position
	_tecla(KEY_W, true)
	await avanzar(12)
	var libro := pj.casteo_libro()
	_ok("B2 paso real y gesto de lectura simultáneos", jugador.position.distance_to(inicio_marcha) > 0.01 and pj._arbol.estado_real() == "andar" and pj._arbol.mascara_libro == 2 and libro != null and libro.fase == "apuntar",
			"%s máscara=%d" % [pj._arbol.estado_real(), pj._arbol.mascara_libro])
	_tecla(KEY_W, false)
	lanzador._cancelar_modo()
	await avanzar(2)
	_ok("B2 cancelar retira la capa sin esperar al siguiente paso", pj._arbol.mascara_libro == 0)
	await _reposo()
	# Un haz (gesto sostenido) no se cancela.
	CastPoints.POR_NOMBRE = _por_nombre0.duplicate()
	await _reposo()
	lanzador.lanzar_ahora(_datos_de("x_mano", "fire"), jugador.position, Vector3.RIGHT, true)
	var th: float = 0.0
	while not _hubo("disparo") and th < 3.0:
		th += await avanzar_s(0.03)
	await avanzar_s(0.3)
	_tecla(KEY_W, true)
	await avanzar(3)
	var haz_sigue: bool = bool(jugador.get("_lanzando"))
	_tecla(KEY_W, false)
	_ok("2 un haz sostenido NO se cancela al moverse (gesto «%s»)" % pj.punto_activo(), pj.punto_activo() == CastPoints.HAZ and haz_sigue)
	jugador.set("_lanzando", false)
	jugador.set("_t_lanzar", 0.0)
	pj.soltar_lanzar()
	await _reposo()

	# --- 3 · flecha + fuego ya no usa el conjuro UAL ---
	var rec_flecha := Lanzador3D.Receta3D.new(Vector2.RIGHT)
	rec_flecha.apply("flecha")
	_ok("3 CONJURO_UAL_ELEMENTOS está vacío", Lanzador3D.CONJURO_UAL_ELEMENTOS.is_empty())
	_ok("3 flecha + fuego no usa el conjuro UAL", not Lanzador3D.usa_conjuro_ual(rec_flecha, "fuego"), "flecha %d" % int(rec_flecha.contadores.get("flecha", 0)))
	jugador.apuntar_lanzar("fuego", "flecha", 1.0, Lanzador3D.usa_conjuro_ual(rec_flecha, "fuego"))
	await avanzar(3)
	_ok("3 se apunta con pj.apuntar() (no con el conjuro)", not bool(jugador.get("_conjuro_ual")) and not String(pj.animacion_actual).begins_with("cast_conjuro"), String(pj.animacion_actual))
	pj.soltar_lanzar()
	await _reposo()
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	lanzador.place_sigil("flecha")
	_listo()
	var nombre_flecha: String = String(lanzador.pages[0].get("nombre_derivado", "")) if lanzador.pages.size() > 0 and lanzador.pages[0] is Dictionary else ""
	var rf: Dictionary = _datos_de("x_mano", "fire", ["flecha"])
	var nom_f: String = String((rf["receta"] as Lanzador3D.Receta3D).geo().get("nombre", ""))
	lanzador.lanzar_ahora(rf, jugador.position, Vector3.RIGHT, true)
	await avanzar(2)
	_ok("3 y se lanza por el cast point de su nombre derivado (%s → %s)" % [nom_f, CastPoints.variacion_de(nom_f)], pj.cast_activo() and pj.punto_activo() == CastPoints.variacion_de(nom_f) and nombre_flecha == nombre_flecha, pj.punto_activo())
	await _reposo()

	# --- 5 · la tinta ---
	_ok("5 ConjuroVfx3D monta TintaConjuro3D", vfx != null and vfx.tinta != null and vfx.tinta.is_inside_tree() and TintaConjuro3D.activo)
	var tinta: TintaConjuro3D = vfx.tinta
	_ok("5 el perfil de tinta es el genérico (el mismo para todos los elementos)", TintaConjuro3D.perfil_tinta("fuego") == TintaConjuro3D.perfil_tinta("agua") and TintaConjuro3D.perfil_tinta("rayo")["color"] == TintaConjuro3D.COLOR_TINTA)
	# Lo escrito flota sobre la página mientras se apunta: las runas propias (22/12, «lanzas lo que has escrito») en lugar del círculo genérico. 31/12 (MS-1136): con Flecha y no con el haz, que desde el 30/12 sale solo a los `Hechizo.HAZ_MANTENIDO_SALE_S` de mantener la tecla.
	_listo()
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	lanzador.place_sigil("flecha")
	_listo()
	lanzador.pulsar_pagina(0)
	await avanzar_s(0.4)
	_ok("5 al apuntar flotan sobre la página las runas escritas, y no el círculo genérico", lanzador.modo_lanzar and tinta.runas_visibles() and not tinta.glifos_visibles(),
		"modo_lanzar %s · runas %s · círculo %s" % [lanzador.modo_lanzar, tinta.runas_visibles(), tinta.glifos_visibles()])
	lanzador._cancelar_modo()
	await avanzar_s(0.4)
	_ok("5 al cancelar se van", not tinta.runas_visibles() and not tinta.glifos_visibles())
	await _reposo()
	# Un lanzamiento: hilo en «voluta», aros hasta «disparo».
	CastPoints.POR_NOMBRE.erase("haz")
	await _reposo()
	fases.clear()
	lanzador.lanzar_ahora(_datos_de("x_mano", "fire"), jugador.position, Vector3.RIGHT, true)
	var hilo_visto: bool = false
	var voluta_sin_elemental: bool = false
	var aros_vistos: bool = false
	var aros_hasta_disparo: bool = true
	var tt0: float = reloj.t
	while not _hubo("disparo") and reloj.t - tt0 < 3.0:
		await process_frame
		if _hubo("voluta") and not _hubo("forma"):
			hilo_visto = hilo_visto or tinta.hilo_vivo()
			voluta_sin_elemental = vfx._vivos.is_empty()
		if tinta.aros_vivos():
			aros_vistos = true
		elif aros_vistos and not _hubo("disparo"):
			aros_hasta_disparo = false
	_ok("5 en «voluta» sale la gota con su hilo, y la voluta elemental de ConjuroVfx3D no se dibuja", hilo_visto and voluta_sin_elemental, "hilo %s · sin elemental %s" % [hilo_visto, voluta_sin_elemental])
	_ok("5 al llegar a la mano aparecen los aros y se quedan hasta el «disparo»", aros_vistos and aros_hasta_disparo, "vistos %s · sin cortes %s" % [aros_vistos, aros_hasta_disparo])
	await avanzar_s(0.4)
	_ok("5 tras el disparo los aros se han apagado", not tinta.aros_vivos())
	var tiempos_ok: bool = true
	_ok("5 `tiempos_fase_actual` se vacía al disparar", lanzador.tiempos_fase_actual.is_empty())
	await _reposo()
	await avanzar_s(1.0)
	var colgados: int = 0
	for n in tinta.get_children():
		if n.name == "Aros" or n is Node3D and n != tinta._glifos and n != tinta._gota and n != tinta._hilo:
			colgados += 1
	var polvo: int = maqueta.find_children("PolvoTinta*", "Node3D", true, false).size()
	_ok("5 tras 1 s no quedan aros ni polvo colgando", colgados == 0 and polvo == 0 and not tinta.aros_vivos() and not tinta.hilo_vivo(), "colgados %d · polvo %d" % [colgados, polvo])
	TintaConjuro3D.polvo(maqueta, jugador.position + Vector3.UP)
	var p0: int = maqueta.find_children("PolvoTinta*", "Node3D", true, false).size()
	await avanzar_s(0.8)
	_ok("5 el polvo de tinta aparece y se borra solo (0,4 s)", p0 == 1 and maqueta.find_children("PolvoTinta*", "Node3D", true, false).is_empty(), "antes %d" % p0)
	# Con la tinta apagada vuelve la voluta elemental.
	TintaConjuro3D.activo = false
	await _reposo()
	fases.clear()
	lanzador.lanzar_ahora(_datos_de("x_mano", "fire"), jugador.position, Vector3.RIGHT, true)
	var elemental: bool = false
	var tq0: float = reloj.t
	while not _hubo("forma") and reloj.t - tq0 < 3.0:
		await process_frame
		if _hubo("voluta") and not vfx._vivos.is_empty():
			elemental = true
	_ok("5 con `TintaConjuro3D.activo` = false vuelve la voluta elemental y no hay hilo de tinta", elemental and not tinta.hilo_vivo(), "elemental %s" % elemental)
	TintaConjuro3D.activo = true
	await _reposo()

	CastPoints.desde_diccionario(guardado)
	CastPoints.POR_NOMBRE = (guardado["por_nombre"] as Dictionary).duplicate()
	Sfx.REGISTRAR = false


func _probar_ventana() -> void:
	var j := Jugador3D.new()
	var hitos: Array[String] = []
	j.hito_cast.connect(func(_id: int, h: String, _t: float): hitos.append(h))
	j._lanzando = true
	j._avanzar_cola(0.2)
	_ok("B1 antes del disparo no hay recuperación", not j.recuperando_lanzar() and not j.puede_cancelar_cast())
	j.marcar_disparo()
	_ok("B1 guardia y voltereta tienen recuperación inmediata", j.recuperando_lanzar() and not j.puede_cancelar_cast())
	for i in 3:
		j._avanzar_cola(1.0 / 60.0)
	j.marcar_disparo()
	_ok("B1 a 0,05 no se corta ni se reinicia por confirmación repetida", not j.puede_cancelar_cast() and is_equal_approx(j._t_cola_lanzar, 0.05))
	for i in 3:
		j._avanzar_cola(1.0 / 60.0)
	_ok("B1 a 0,10 se puede cortar", j.puede_cancelar_cast())
	j._avanzar_cola(0.02)
	_ok("B1 a 0,12 sigue abierta la misma ventana", j.puede_cancelar_cast() and hitos == ["disparo", "permiso"])
	j._lanzar_sostenido = true
	j._avanzar_cola(0.3)
	_ok("B1 haz sostenido sin salida anticipada", not j.recuperando_lanzar() and not j.puede_cancelar_cast())
	j.free()


func _hubo(fase: String) -> bool:
	for f in fases:
		if String(f[0]) == fase:
			return true
	return false
