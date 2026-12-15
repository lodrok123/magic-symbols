extends "res://herramientas/escenario_base.gd"
## PRUEBA · CASTEO CON EL LIBRO EN EL JUEGO (9/12, Pablo: «enlázalos con los hechizos»). Sin ventana (sin ventana no se posa el esqueleto: las posiciones de los huesos
## son las de reposo, pero lo que se mide es coherente entre sí):
##   0  la jugadora tiene CasteoLibro3D; cada variación de CastPoints va a su variante (la mano → frente, alto → arriba, el suelo → suelo)
##   1  por receta (x_mano · alto · muro · barrera, con su familia VFX): el gesto es el de su variante, el hechizo sale al nacer el gesto y en `t_disparo` (± 1 fotograma),
##      nace en la punta del dedo (frente y arriba) o en su casilla (suelo); mientras, se ve el grimorio articulado y no el del cinto ni el de la mano
##   2  al acabar: gesto quieto, IK apagados, el grimorio del cinto a la vista y el libro de la mano devuelto (estado `cinto`)
##   3  apuntar con la página ya pone la variante del hechizo; cancelar devuelve el libro al cinto
##   4  con `CasteoLibro3D.en_juego` false se lanza con los clips de siempre
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_casteo_libro.gd

const DESDE := Vector2i(6, 24)
const RECETAS: Dictionary = {"x_mano": ["linea_x"], "alto": ["altura"], "muro": ["barrera", "linea_x", "linea_x", "linea_x"], "barrera": ["barrera"]}
const FOTOGRAMA: float = 1.0 / 30.0

var pj: Pj3D = null
var _al_disparar: Dictionary = {}


func _datos_de(nombre: String, elem: String) -> Dictionary:
	var r := Lanzador3D.Receta3D.new(Vector2.RIGHT)
	for g in (RECETAS[nombre] as Array):
		r.apply(String(g))
	var rune: RuneData = load("res://nucleo/%s_rune.tres" % elem) as RuneData
	return {"indice": 0, "receta": r, "rune": rune, "calidad": 1.0, "glifos": RECETAS[nombre], "elemento_nombre": elem}


func _listo() -> void:
	lanzador.cooldown_left[0] = 0.0
	if jugador.tinta != null:
		jugador.tinta.actual = 100.0


func _reposo() -> void:
	var t: float = 0.0
	while (lanzador.conjurando or bool(jugador.get("_lanzando"))) and t < 6.0:
		t += await avanzar_s(0.1)
	_listo()
	await avanzar_s(0.6)


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar()
	Repertoire.activate_all()
	colocar_jugador(DESDE)
	await avanzar(5)
	pj = jugador.get("pj") as Pj3D
	var c: CasteoLibro3D = pj.casteo_libro() if pj != null else null
	_ok("0 la jugadora lanza con el libro (CasteoLibro3D montado sobre su esqueleto)", c != null and c._libro != null)
	if c == null:
		return
	var visor := preload("res://herramientas/visor_ventanas_cast.gd").montar(jugador, reloj, "res://output/animacion_b")
	var hitos: Array[String] = []
	jugador.hito_cast.connect(func(_id: int, h: String, _cola: float): hitos.append(h))
	var esperado: Dictionary = {"x_mano": "frente", "x_empuje": "frente", "x_haz": "frente", "alto_cielo": "arriba", "alto_alza": "arriba", "abajo_golpe": "suelo", "abajo_deja": "suelo"}
	for id in esperado:
		_ok("0 %s → %s" % [id, esperado[id]], CasteoLibro3D.variante_de_punto(String(id)) == String(esperado[id]), CasteoLibro3D.variante_de_punto(String(id)))
	var tabla: PackedStringArray = []
	for fam in CastPoints.FAMILIAS:
		tabla.append("%s→%s" % [fam, CasteoLibro3D.variante_de_punto(String(CastPoints.POR_FAMILIA.get(fam, "")))])
	print("  familias: ", " · ".join(tabla))

	var t_disparo_fase: Array = [-1.0]
	lanzador.conjuro_fase.connect(func(f: String, _e: String, p: Vector3) -> void:
		if f == "disparo":
			t_disparo_fase[0] = reloj.t
			_al_disparar = {"fase": c.fase, "nacio": c.nacio, "punta": c.punta_dedo(), "cast": lanzador.call("_pos_cast_point"), "p": p,
				"libro": c._libro.visible, "cinto": pj._libro_cinto().visible if pj._libro_cinto() != null else false,
				"mano": pj._libro.visible if pj._libro != null and is_instance_valid(pj._libro) else false})

	# --- 1 y 2 · una receta por variante ---
	await _reposo()
	lanzador.lanzar_ahora(_datos_de("x_mano", "fire"), jugador.position, Vector3.RIGHT, true)     # calentamiento (shaders)
	await _reposo()
	for nombre in RECETAS:
		await _reposo()
		hitos.clear()
		_al_disparar = {}
		t_disparo_fase[0] = -1.0
		var t0: float = reloj.t
		var elem: String = "earth" if nombre == "barrera" else "fire"          # (la barrera de fuego es de la familia muro: arriba; la de tierra, suelo)
		lanzador.lanzar_ahora(_datos_de(String(nombre), elem), jugador.position, Vector3.RIGHT, true)
		var punto: String = pj.punto_activo()
		var variante: String = c.variante
		var previsto: float = float(CastPoints.datos(punto).get("t_disparo", 0.0)) * CastPoints.escala_tiempo(elem) if punto != "" else -1.0
		_ok("1 %s: lanza por el libro (punto %s, variante %s)" % [nombre, punto, variante], c.fase == "soltar" and punto != "" and variante == CasteoLibro3D.variante_de_punto(punto))
		var t: float = 0.0
		while t < 6.0 and bool(jugador.get("_lanzando")):
			await process_frame
			t = reloj.t - t0
		var d: Dictionary = _al_disparar
		_ok("B1 %s un disparo y un cierre" % nombre, hitos.count("disparo") == 1 and hitos.count("cierre") == 1 and hitos.count("permiso") <= 1, str(hitos))
		_ok("B1 %s el gesto y el disparo pertenecen a la misma acción" % nombre, visor.accion == jugador.accion_cast and visor.marcas.has("nace") and visor.marcas.has("disparo") and absf(visor.marcas.nace - visor.marcas.disparo) <= FOTOGRAMA * 1.5)
		var t_disp: float = float(t_disparo_fase[0]) - t0
		_ok("1 %s: el hechizo sale cuando nace el gesto, en t_disparo (%.3f s ± 1 fotograma)" % [nombre, previsto], not d.is_empty() and bool(d["nacio"]) and absf(t_disp - previsto) <= FOTOGRAMA * 1.5,
			"medido %.3f · nacio %s" % [t_disp, d.get("nacio", "?")])
		if not d.is_empty():
			if variante == "suelo":
				_ok("1 %s: nace en su casilla, en el suelo (no en la mano)" % nombre, absf((d["cast"] as Vector3).y - pj.global_position.y) < 0.2, str(d["cast"]))
			else:
				_ok("1 %s: nace en la punta del dedo" % nombre, (d["cast"] as Vector3).distance_to(d["punta"] as Vector3) < 0.02, "%.3f u" % (d["cast"] as Vector3).distance_to(d["punta"] as Vector3))
			_ok("1 %s: se ve el grimorio articulado; el del cinto y el de la mano, no" % nombre, bool(d["libro"]) and not bool(d["cinto"]) and not bool(d["mano"]), str(d))
		await avanzar_s(0.6)
		_ok("2 %s: al acabar el gesto está quieto y los IK apagados" % nombre, c.fase == "quieto" and c._ik_der.influence == 0.0 and c._ik_izq.influence == 0.0 and c._dedo.influence == 0.0, c.fase)
		_ok("2 %s: el grimorio del cinto a la vista, el articulado escondido y el libro en `cinto`" % nombre, pj._libro_cinto().visible and not c._libro.visible and pj.libro_estado() == "cinto" and pj.libro_valido(),
			"%s · %s" % [pj.libro_estado(), pj._libro_cinto().visible])

	# --- 3 · apuntar con la página ---
	await _reposo()
	var datos_suelo: Dictionary = _datos_de("barrera", "earth")
	var gesto: Dictionary = lanzador.gesto_de(datos_suelo["receta"], datos_suelo["rune"])
	jugador.apuntar_lanzar("earth", "", 0.7, false, String(gesto["punto"]))
	await avanzar_s(0.2)
	_ok("3 apuntar con una receta de suelo ya pone la variante suelo", c.fase == "apuntar" and c.variante == "suelo", "%s · %s · %s" % [c.fase, c.variante, gesto["punto"]])
	jugador.terminar_apuntar(false)
	await avanzar_s(0.6)
	_ok("3 cancelar el apuntado devuelve el libro al cinto", c.fase == "quieto" and pj._libro_cinto().visible and pj.libro_estado() == "cinto", "%s · %s" % [c.fase, pj.libro_estado()])

	# --- 4 · apagado ---
	await _reposo()
	CasteoLibro3D.en_juego = false
	lanzador.lanzar_ahora(_datos_de("alto", "fire"), jugador.position, Vector3.RIGHT, true)
	_ok("4 con en_juego = false se lanza con el clip del cast point (sin gesto del libro)", c.fase == "quieto" and not pj._cp.is_empty())
	await _reposo()
	CasteoLibro3D.en_juego = true
