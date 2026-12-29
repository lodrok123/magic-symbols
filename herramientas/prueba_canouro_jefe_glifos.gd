extends "res://herramientas/escenario_base.gd"
## PRUEBA de los usos de cada glifo contra el canouro jefe (`escenas/pt_canouro_jefe_glifos.gd`, 13/12/2026).
## Afirma: embestida recta que no rectifica, huida en zigzag al perder el velo, miedo al muro de fuego (retrocede; embistiendo lo cruza),
## ladrón de luz (se planta delante, escarba, apaga; un golpe lo corta) y refugio (recupera el velo a oscuras; con su antorcha encendida, no).
## Los hechizos de verdad (muro, haz y flecha con rebote lanzados por el lanzador) se INFORMAN además de afirmarse lo que se pueda.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_canouro_jefe_glifos.gd

const NIVEL: String = "res://escenas/PruebaPtCanouroJefe.tscn"
const Guion: GDScript = preload("res://escenas/pt_canouro_jefe.gd")
const Glifos: GDScript = preload("res://escenas/pt_canouro_jefe_glifos.gd")

var _g: Node = null
var _f: Node = null
var _gl: Node = null
var _jefe: Combate3D = null
var _cv2: CanouroV2 = null


func _escenario() -> void:
	seed(5)
	# 27/12/2026: la sala usa el kit de la ruta (`Niveles.KIT_COMO_RUTA`) y el rebote, buscar y suelo se ganan en cofres (DECISIONES_VIGENTES §2, 20/12;
	# `Niveles.HECHIZOS_RUTA`): se entra con las flags de quien llega jugando, que Puzle3D restaura al montar.
	Flags.nuevo()
	for g in ["rebote", "buscar", "suelo"]:
		Flags.i().poner(Puzle3D.FLAG_GLIFO_GANADO + g)
	await cargar(NIVEL, false)
	if maqueta == null:
		return
	_g = maqueta.get_node_or_null("CanouroJefe")
	_f = maqueta.get_node_or_null("FasesJefe")
	_gl = maqueta.get_node_or_null("GlifosJefe")
	await avanzar(20)
	_jefe = _g.get("jefe") as Combate3D
	_ok("0 la sala trae el guion de glifos y al jefe", _gl != null and _jefe != null)
	if _gl == null or _jefe == null:
		return
	var con_los_usados: bool = true
	for g in ["flecha", "haz", "muro", "rebote"]:
		con_los_usados = con_los_usados and Repertoire.sigil_active(g)
	_ok("Solo fuego, y con los glifos que usa la prueba (flecha, haz, muro y rebote)", Repertoire.active_elements() == PackedStringArray(["fuego"]) and con_los_usados,
		"%s %s" % [str(Repertoire.active_elements()), str(Repertoire.active_sigils())])
	_cv2 = _jefe._cv2
	if _g.con_modelo_propio:
		_ok("El modelo del jefe tiene las marcas de exposición", not _g._marcas.is_empty())
	var j: Jugador3D = jugador as Jugador3D
	j.vida = 100000.0
	lanzador.tinta = null
	var braseros: Array = []
	for r in (maqueta.get("_reactivos") as Array):
		if r.tipo == "brasero":
			braseros.append(r)
	_ok("1 seis antorchas (cuatro de la arena y dos de refugio) y las rocas de los dos rincones", braseros.size() == 6 and [Vector2i(3, 4), Vector2i(2, 5), Vector2i(9, 4), Vector2i(10, 5)].all(func(c: Vector2i) -> bool: return not Terreno3D.pisable(c, 0, false, 0, false, false)), str(braseros.size()))

	# ------------------------------------------------------------------ 5 · flecha: embestida recta
	colocar_jugador(Vector2i(6, 4))
	await avanzar_s(4.0)
	colocar_jugador(Vector2i(6, 6))
	await avanzar_s(2.0)
	_ok("2 despierto, con la embestida recta puesta", bool(_g.get("despierto")) and _cv2.embestida_recta)
	var ok_corre: bool = await _hasta(func() -> bool: return _cv2.fase == CanouroV2.Fase.EMBESTIDA and _cv2.corriendo_recto, 20.0)
	var cuenta: Dictionary = _gl.get("cuenta")
	_ok("3 antes de correr se para a fijar", ok_corre and int(cuenta.get("fija", 0)) >= 1, str(cuenta))
	var p0: Vector3 = _jefe.position
	var dir0: Vector3 = _cv2.dir_embestida
	var mord0: int = _cv2.mordiscos
	# La jugadora se aparta de la línea: a la casilla más alejada de la recta.
	var mejor := Vector2i(6, 6)
	var d_mejor: float = -1.0
	for c in [Vector2i(6, 8), Vector2i(6, 2), Vector2i(2, 2), Vector2i(10, 8), Vector2i(2, 8), Vector2i(10, 2)]:
		var q: Vector3 = Terreno3D.centro_de(c, 0.0) - p0
		var lat: float = absf(q.x * dir0.z - q.z * dir0.x)
		if lat > d_mejor:
			d_mejor = lat
			mejor = c
	colocar_jugador(mejor)
	var desvio: float = 0.0
	var t: float = 0.0
	while t < 4.0 and _cv2.fase == CanouroV2.Fase.EMBESTIDA:
		await avanzar(1)
		t += 1.0 / 30.0
		var q2: Vector3 = _jefe.position - p0
		desvio = maxf(desvio, absf(q2.x * dir0.z - q2.z * dir0.x))
	cuenta = _gl.get("cuenta")
	_ok("4 no rectifica: sigue su recta aunque te apartes (a %.1f u de ella) y no muerde" % d_mejor, desvio < 0.7 and _cv2.mordiscos == mord0 and int(cuenta.get("esquivada", 0)) >= 1,
		"desvío máx %.2f u, recorrió %.1f u, mordiscos %d, cuenta %s" % [desvio, Guion._plano(_jefe.position, p0), _cv2.mordiscos - mord0, str(cuenta)])

	# ------------------------------------------------------------------ 5 + 4 · una luz en su trayectoria: pierde el velo y huye en zigzag
	colocar_jugador(Vector2i(6, 6))
	ok_corre = await _hasta(func() -> bool: return _cv2.fase == CanouroV2.Fase.EMBESTIDA and _cv2.corriendo_recto, 25.0)
	var luz: Vector3 = _jefe.position + _cv2.dir_embestida * 1.2
	(_g.get("motes") as Array).append({"p": luz, "t": 5.0})
	_ok("5 con velo, Buscar lo ignora", ok_corre and not _cv2.apuntable())
	await avanzar(3)
	_ok("6 la luz en su trayectoria le quita el velo y Buscar ya lo sigue", _cv2.expuesto() and _cv2.apuntable())
	var giros: int = 0
	var lado_antes: float = 0.0
	var ant: Vector3 = _jefe.position
	var vel_ant := Vector3.ZERO
	var t_fuera: float = 0.0
	var vio_zigzag: bool = false
	t = 0.0
	while t < 9.0 and (_cv2.expuesto() or String(_gl.get("modo")) == "zigzag"):
		await avanzar(1)
		t += 1.0 / 30.0
		vio_zigzag = vio_zigzag or String(_gl.get("modo")) == "zigzag"
		var v: Vector3 = _jefe.position - ant
		ant = _jefe.position
		if v.length() > 0.02 and vel_ant.length() > 0.02:
			var lado: float = signf(vel_ant.x * v.z - vel_ant.z * v.x)
			if lado != 0.0 and lado_antes != 0.0 and lado != lado_antes:
				giros += 1
			if lado != 0.0:
				lado_antes = lado
		if v.length() > 0.02:
			vel_ant = v
		if _cv2.expuesto() and not bool(_g.call("hay_luz_en", _jefe.position)):
			t_fuera += 1.0 / 30.0
	cuenta = _gl.get("cuenta")
	_ok("7 huye en zigzag cambiando de lado", vio_zigzag and int(cuenta.get("zigzag", 0)) >= 1 and giros >= 3, "cambios de lado %d, cuenta %s" % [giros, str(cuenta)])
	_ok("8 fuera de la luz sigue sin velo unos segundos (2,5)", t_fuera >= 1.8 and t_fuera <= 4.5, "%.1f s fuera de la luz y sin velo" % t_fuera)
	await avanzar_s(CanouroV2.T_REBROTE + 0.5)
	_ok("9 después le rebrota el velo y vuelve al acecho", not _cv2.expuesto() and String(_gl.get("modo")) == "", "modo «%s»" % String(_gl.get("modo")))

	# ------------------------------------------------------------------ 1 · muro de fuego
	(_g.get("motes") as Array).clear()
	colocar_jugador(Vector2i(6, 8))
	_llevar(Vector2i(6, 2))
	await avanzar(5)
	var hacia: Vector3 = (_jefe.position - j.position)
	hacia.y = 0.0
	var salio: bool = _lanzar("fuego", ["linea_z", "linea_z"], j.position, hacia.normalized())
	await avanzar(10)
	Combate3D.olvidar_fuego()
	var fuego: Dictionary = _peligro()
	print("INFO  muro de fuego lanzado: %s · casillas con fuego %s" % [str(salio), str(fuego.keys())])
	_ok("10 un muro de fuego de verdad deja casillas de fuego que asustan", salio and not fuego.is_empty(), str(fuego.keys()))
	if not fuego.is_empty():
		var cf: Vector2i = fuego.keys()[0]
		var pf: Vector3 = Terreno3D.centro_de(cf, _jefe.position.y)
		# El jefe, rodeando, a 2,6 u del fuego (al otro lado que la jugadora).
		_cv2._volver_a_orbitar()
		_jefe.position = pf + Vector3(0.0, 0.0, -2.6)
		var d0: float = Guion._plano(_jefe.position, pf)
		var vio_ret: bool = await _hasta(func() -> bool: return String(_gl.get("modo")) == "retrocede", 1.0)
		await avanzar_s(Glifos.T_RETROCEDE + 0.2)
		cuenta = _gl.get("cuenta")
		_ok("11 acechando, ante el fuego retrocede y gruñe", vio_ret and int(cuenta.get("teme_muro", 0)) >= 1 and Guion._plano(_jefe.position, pf) > d0 + 0.3, "de %.1f a %.1f u del fuego" % [d0, Guion._plano(_jefe.position, pf)])
		# Con el fuego entre los dos no arranca.
		_jefe.position = pf + Vector3(0.0, 0.0, -4.4)
		colocar_jugador(cf + Vector2i(0, 2))
		_cv2._volver_a_orbitar()
		_cv2._t_espera = 0.0
		await avanzar(4)
		cuenta = _gl.get("cuenta")
		_ok("12 con el fuego entre los dos no arranca la embestida", _cv2.fase != CanouroV2.Fase.EMBESTIDA and int(cuenta.get("muro_protege", 0)) >= 1, "fase %d, cuenta %s" % [int(_cv2.fase), str(cuenta)])
		# Ya embistiendo: lo cruza y se quema. Se relanza el muro para que dure.
		_lanzar("fuego", ["linea_z", "linea_z"], Terreno3D.centro_de(cf + Vector2i(0, 2), j.position.y), Vector3(0, 0, -1))
		await avanzar(8)
		Combate3D.olvidar_fuego()
		fuego = _peligro()
		_jefe.position = pf + Vector3(0.0, 0.0, -4.4)
		var vida0: float = _jefe.health
		_cv2._empezar_embestida()
		var cruzo: bool = await _hasta(func() -> bool: return int((_gl.get("cuenta") as Dictionary).get("cruza_fuego", 0)) >= 1, 4.0)
		await avanzar_s(1.5)
		_ok("13 ya embistiendo cruza el fuego y se quema", cruzo and _jefe.health < vida0, "cruzó %s, vida %.1f → %.1f, fuego %s" % [str(cruzo), vida0, _jefe.health, str(fuego.keys())])
	# Aislar el siguiente ensayo del daño residual del muro.
	_llevar(Vector2i(6, 2))
	_jefe.quieto = true
	await avanzar_s(9.0)
	_jefe.quieto = false
	print("INFO  casillas con fuego 9 s después: %s" % str(_peligro().keys()))

	# ------------------------------------------------------------------ 2 · haz: el ladrón de luz
	_jefe.health = Guion.VIDA * 0.6
	_gl.set("_vida_ref", _jefe.health)
	var b: Reactivo3D = braseros[0]               # (3,3)
	colocar_jugador(b.celda + Vector2i(3, 0))
	_llevar(Vector2i(8, 7))
	await avanzar_s(Guion.COLA_S + CanouroV2.T_REBROTE + 1.5)
	b.encender_llama()
	_ok("Descarta una llama que caduca durante el viaje", not _gl.call("_da_tiempo", b, b.rele_dura))
	_gl.set("carreras", 2)
	_gl.set("_t_ladron", 0.5)
	var va: bool = await _hasta(func() -> bool: return String(_gl.get("modo")) == "ladron", 14.0)
	cuenta = _gl.get("cuenta")
	var pb: Vector3 = b.global_position
	var delante: float = (_jefe.position - pb).normalized().dot((j.position - pb).normalized())
	_ok("14 en la fase 2 va a la antorcha encendida y se planta delante, entre ella y la jugadora", va and int(cuenta.get("ladron_va", 0)) >= 1 and Guion._plano(_jefe.position, pb) <= Glifos.D_LADRON + 1.3 and delante > 0.5,
		"a %.2f u de la antorcha, alineación %.2f, cuenta %s" % [Guion._plano(_jefe.position, pb), delante, str(cuenta)])
	var p_esc: Vector3 = _jefe.position
	await avanzar_s(Glifos.T_ESCARBA - 0.3)
	_ok("15 escarba quieto y la antorcha sigue encendida mientras tanto", Guion._plano(_jefe.position, p_esc) < 0.1 and bool(b.is_lit) and String(_gl.get("modo")) == "ladron")
	await avanzar_s(0.5)
	cuenta = _gl.get("cuenta")
	_ok("16 a los 2 s la apaga", not bool(b.is_lit) and int(cuenta.get("ladron", 0)) == 1, str(cuenta))
	# El haz de verdad: lo atraviesa y enciende la antorcha de detrás (aún sigue allí T_TRAS_LADRON s).
	var vida1: float = _jefe.health
	var dir_haz: Vector3 = pb - j.position
	dir_haz.y = 0.0
	j.position = pb - dir_haz.normalized() * 2.0 * Terreno3D.casilla      # 29/12/2026: el haz llega a 2 casillas; hay que acercarse, con el jefe en medio
	var haz: bool = _lanzar("fuego", ["linea_x", "linea_x"], j.position, dir_haz.normalized())
	await avanzar_s(1.0)
	print("INFO  haz de fuego a través del jefe: salió %s · vida %.1f → %.1f · antorcha encendida %s" % [str(haz), vida1, _jefe.health, str(bool(b.is_lit))])
	_ok("17 un haz de fuego lo atraviesa: le hace daño y vuelve a encender la antorcha de detrás", haz and _jefe.health < vida1 and bool(b.is_lit), "vida %.1f → %.1f, encendida %s" % [vida1, _jefe.health, str(bool(b.is_lit))])
	# Un golpe mientras escarba lo corta.
	await avanzar_s(Guion.COLA_S + CanouroV2.T_REBROTE + 6.0)
	b.apagar_llama()
	await avanzar_s(Guion.COLA_S + CanouroV2.T_REBROTE + 1.0)
	_jefe.health = Guion.VIDA                     # vida repuesta entre bloques (la fase no baja)
	_gl.set("_vida_ref", _jefe.health)
	_llevar(Vector2i(8, 7))
	colocar_jugador(b.celda + Vector2i(3, 0))
	await avanzar(5)
	b.encender_llama()
	_gl.set("carreras", 2)
	_gl.set("_t_ladron", 0.2)
	va = await _hasta(func() -> bool: return String(_gl.get("modo")) == "ladron", 14.0)
	await avanzar_s(0.6)
	var cort0: int = int((_gl.get("cuenta") as Dictionary).get("ladron_cortado", 0))
	_jefe.golpe(Hechizo.construir(load("res://nucleo/fire_rune.tres") as RuneData, {"flecha": 1}, 1.0), Vector3.ZERO)
	await avanzar_s(1.2)
	cuenta = _gl.get("cuenta")
	_ok("18 si recibe daño mientras escarba, lo deja y la antorcha sigue encendida", va and int(cuenta.get("ladron_cortado", 0)) == cort0 + 1 and bool(b.is_lit) and String(_gl.get("modo")) != "ladron", "modo «%s», cuenta %s" % [String(_gl.get("modo")), str(cuenta)])
	b.apagar_llama()

	# ------------------------------------------------------------------ 3 · rebote: el refugio
	await avanzar_s(Guion.COLA_S + CanouroV2.T_REBROTE + 2.0)
	_gl.set("_t_ladron", 999.0)
	_jefe.health = Guion.VIDA
	colocar_jugador(Vector2i(7, 5))
	_llevar(Vector2i(6, 2))
	await avanzar(10)
	_jefe.health = Guion.VIDA
	_gl.set("_vida_ref", _jefe.health + Guion.VIDA * Glifos.HERIDO_FRAC + 1.0)      # herido
	var ref0: int = int((_gl.get("cuenta") as Dictionary).get("refugio", 0))
	var velo0: int = int((_gl.get("cuenta") as Dictionary).get("velo_recuperado", 0))
	(_g.get("motes") as Array).append({"p": _jefe.position, "t": 1.0})               # y sin velo
	var en_ref: bool = await _hasta(func() -> bool: return String(_gl.get("modo")) == "refugio", 10.0)
	cuenta = _gl.get("cuenta")
	var celda_j: Vector2i = Terreno3D.celda_de(_jefe.position)
	_ok("19 herido y sin velo corre al rincón de refugio más lejano", en_ref and int(cuenta.get("refugio", 0)) == ref0 + 1 and celda_j == Vector2i(1, 4), "casilla %s, cuenta %s" % [str(celda_j), str(cuenta)])
	_ok("20 desde el centro la roca lo tapa", not Terreno3D.linea_libre(j.position, _jefe.position))
	_ok("21 mientras no acaba de recuperarse sigue sin velo", _cv2.expuesto())
	await avanzar_s(Glifos.T_REFUGIO + CanouroV2.T_REBROTE + 0.5)
	cuenta = _gl.get("cuenta")
	_ok("22 a oscuras en el refugio recupera el velo y vuelve", not _cv2.expuesto() and int(cuenta.get("velo_recuperado", 0)) == velo0 + 1, str(cuenta))
	# Con la antorcha del refugio encendida no lo recupera.
	await avanzar_s(1.0)
	colocar_jugador(Vector2i(7, 5))
	_llevar(Vector2i(6, 2))
	await avanzar(10)
	_jefe.health = Guion.VIDA
	_gl.set("_vida_ref", _jefe.health + Guion.VIDA * Glifos.HERIDO_FRAC + 1.0)
	(_g.get("motes") as Array).append({"p": _jefe.position, "t": 1.0})
	en_ref = await _hasta(func() -> bool: return String(_gl.get("modo")) == "refugio", 10.0)
	var b_ref: Reactivo3D = null
	for bb in braseros:
		if (bb as Reactivo3D).celda == Vector2i(2, 4):
			b_ref = bb
	var sin0: int = int((_gl.get("cuenta") as Dictionary).get("sin_refugio", 0))
	b_ref.encender_llama()
	en_ref = en_ref and String(_gl.get("modo")) == "refugio"
	await avanzar_s(Glifos.T_REFUGIO)
	cuenta = _gl.get("cuenta")
	_ok("23 con la antorcha del refugio encendida no recupera el velo", en_ref and _cv2.expuesto() and int(cuenta.get("velo_recuperado", 0)) == velo0 + 1, "modo «%s», cuenta %s" % [String(_gl.get("modo")), str(cuenta)])
	await avanzar_s(Glifos.T_ACORRALADO - Glifos.T_REFUGIO + 0.5)
	cuenta = _gl.get("cuenta")
	_ok("24 y a los %d s sale del refugio" % int(Glifos.T_ACORRALADO), int(cuenta.get("sin_refugio", 0)) == sin0 + 1 and String(_gl.get("modo")) != "refugio", str(cuenta))
	b_ref.apagar_llama()
	# Rodear la roca: te embiste.
	await avanzar_s(Guion.COLA_S + CanouroV2.T_REBROTE + 3.0)
	colocar_jugador(Vector2i(7, 5))
	_llevar(Vector2i(6, 2))
	await avanzar(10)
	_jefe.health = Guion.VIDA
	_gl.set("_vida_ref", _jefe.health + Guion.VIDA * Glifos.HERIDO_FRAC + 1.0)
	(_g.get("motes") as Array).append({"p": _jefe.position, "t": 1.0})
	var def0: int = int((_gl.get("cuenta") as Dictionary).get("defiende", 0))
	en_ref = await _hasta(func() -> bool: return String(_gl.get("modo")) == "refugio", 10.0)
	colocar_jugador(Vector2i(1, 5))
	await avanzar(4)
	cuenta = _gl.get("cuenta")
	_ok("25 si rodeas la roca y te acercas, sale a embestirte", en_ref and int(cuenta.get("defiende", 0)) == def0 + 1 and _cv2.fase == CanouroV2.Fase.EMBESTIDA, "en refugio %s, casilla %s, modo «%s», fase %d, cuenta %s" % [str(en_ref), str(Terreno3D.celda_de(_jefe.position)), String(_gl.get("modo")), int(_cv2.fase), str(cuenta)])
	print("INFO  cuenta final %s" % str(_gl.get("cuenta")))

	# ------------------------------------------------------------------ la flecha con rebote de verdad
	_gl.set("activo", false)
	_jefe.quieto = true
	_llevar(Vector2i(10, 8))
	b_ref.apagar_llama()
	var pt: Vector3 = b_ref.global_position
	var x_pared: float = Terreno3D.centro_de(Vector2i(0, 4), 0.0).x + Terreno3D.casilla * 0.5
	var espejo := Vector3(2.0 * x_pared - pt.x, 0.0, pt.z)
	var encendio: Dictionary = {}
	for desde in [Vector2i(2, 6), Vector2i(2, 7), Vector2i(3, 6), Vector2i(1, 6)]:
		for gs in [["flecha", "rebote"], ["flecha", "flecha", "rebote"], ["flecha", "flecha", "flecha", "rebote"]]:
			colocar_jugador(desde)
			await avanzar(5)
			var dir_r: Vector3 = espejo - j.position
			dir_r.y = 0.0
			var tapada: bool = not Terreno3D.linea_libre(j.position, pt)
			var rebote: bool = _lanzar("fuego", gs, j.position, dir_r.normalized())
			await avanzar_s(3.5)
			var clave: String = "%s %d flechas" % [str(desde), gs.size() - 1]
			encendio[clave] = bool(b_ref.is_lit) and tapada
			print("INFO  flecha de fuego con rebote (%d flechas) desde %s contra la pared del oeste · tiro directo tapado por la roca: %s · salió %s · antorcha del refugio encendida %s" % [gs.size() - 1, str(desde), str(tapada), str(rebote), str(bool(b_ref.is_lit))])
			b_ref.apagar_llama()
			await avanzar(5)
	_ok("26 una flecha de fuego con rebote de verdad, lanzada desde (2, 6) con la roca en medio, enciende la antorcha del refugio", bool(encendio.get("(2, 6) 2 flechas", false)) or bool(encendio.get("(2, 6) 3 flechas", false)), str(encendio))
	# Y sin rebote, desde ahí mismo, no llega.
	colocar_jugador(Vector2i(2, 6))
	await avanzar(5)
	var recto: Vector3 = pt - j.position
	recto.y = 0.0
	_lanzar("fuego", ["flecha", "flecha", "flecha"], j.position, recto.normalized())
	await avanzar_s(3.0)
	_ok("27 sin rebote, desde ahí la roca para la flecha", not bool(b_ref.is_lit))

func _llevar(c: Vector2i) -> void:
	_jefe.position = Terreno3D.centro_de(c, _jefe.position.y)
	_cv2._volver_a_orbitar()


func _peligro() -> Dictionary:
	var r: Dictionary = {}
	var todo: Dictionary = Combate3D.celdas_de_fuego(self, lanzador)
	for c in todo:
		if int(todo[c]) >= Combate3D.FUEGO_PELIGRO:
			r[c] = true
	return r


func _lanzar(el: String, glifos: Array, origen: Vector3, dir: Vector3) -> bool:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(el)
	for g in glifos:
		lanzador.place_sigil(String(g))
	lanzador.cooldown_left[0] = 0.0
	return lanzador.lanzar_pagina_ya(0, origen, dir, false)


## Avanza hasta que `cond` sea cierta o pasen `max_s` s. Devuelve si lo fue.
func _hasta(cond: Callable, max_s: float) -> bool:
	var t: float = 0.0
	while t < max_s:
		if bool(cond.call()):
			return true
		await avanzar(1)
		t += 1.0 / 30.0
	return bool(cond.call())
