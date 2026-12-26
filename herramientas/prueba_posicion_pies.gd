extends "res://herramientas/escenario_base.gd"
## 24/12/2026 · POSICIÓN TAMBIÉN BAJO LOS PIES (docs/PLAN_POSICION_BAJO_PIES_2026-12-24.md), en el nivel PtPosicion y con sus tres páginas.
## Además MIDE si hace falta: en cada sitio prueba también el escalón sin Posición (tierra + suelo) y lo dice (líneas «MEDIDA»).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_posicion_pies.gd

const ESCENA: String = "res://escenas/PruebaPtPosicion.tscn"
const NORTE := Vector3(0, 0, -1)
const LLANO := Vector2i(8, 24)          ## sitio 1, en medio del claro
const PASILLO := Vector2i(8, 14)        ## sitio 2, pegada a la cornisa
const LENGUA := Vector2i(8, 4)          ## sitio 3, la punta


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	Engine.set_meta("lab_sin_raton", true)       # la retícula de la cámara A manda sin capturar el ratón
	await cargar(ESCENA)
	if lanzador == null:
		return
	await avanzar(5)
	_ok("0 las tres páginas están puestas", lanzador.fichas_combate.size() == 3)
	if lanzador.fichas_combate.size() != 3:
		return
	_reglas()
	_apuntado()
	await _con_la_camara()
	await _escalon()
	await _sin_escalon_no_se_sube()
	for con in [true, false]:
		var nombre: String = "con Posición" if con else "SIN Posición"
		var a: bool = await _subir(LLANO + Vector2i(0, -1) if con else LLANO, con)
		print("  MEDIDA 1 (con sitio delante) %s: %s" % [nombre, "sube" if a else "no sube"])
		_ok("5 el control se sube %s" % nombre, a)
		var b: bool = await _subir(PASILLO, con)
		print("  MEDIDA 2 (pasillo) %s: %s" % [nombre, "sube" if b else "no sube"])
		if con:
			_ok("6 en el pasillo se sube con Posición bajo los pies", b)
	await _sima()
	await _agua()
	Lanzador3D.POSICION_BAJO_PIES = true


func _datos(pagina: int) -> Dictionary:
	lanzador.cooldown_left[pagina] = 0.0
	lanzador.tinta.rellenar_barra()
	if not lanzador._preparar_pagina(pagina, true):
		return {}
	var d: Dictionary = lanzador._preparado.duplicate()
	lanzador._preparado = {}
	return d


func _limpiar() -> void:
	for e in lanzador._plataformas_tierra:
		(e as Dictionary)["resta"] = 0.0
	lanzador._avanzar_caducidades(0.1)
	await avanzar(10)


func _reglas() -> void:
	colocar_jugador(LLANO)
	var yo: Vector3 = jugador.position
	var suelo: Dictionary = _datos(1)
	var agua: Dictionary = _datos(2)
	_ok("1a tierra + suelo + posición vale en la propia casilla", lanzador.rechazo_de_construccion(suelo, yo, NORTE) == "", lanzador.rechazo_de_construccion(suelo, yo, NORTE))
	_ok("1b agua + posición vale en la propia casilla", lanzador.rechazo_de_construccion(agua, yo, NORTE) == "", lanzador.rechazo_de_construccion(agua, yo, NORTE))
	var muro: Dictionary = suelo.duplicate()
	muro["hechizo"] = Hechizo.construir(suelo["rune"], {"linea_z": 1, "posicion": 1})
	_ok("1c el muro de tierra encima de ti se rechaza", lanzador.rechazo_de_construccion(muro, yo, NORTE) == "estás encima", lanzador.rechazo_de_construccion(muro, yo, NORTE))
	_ok("1d a cuatro casillas sigue fuera de alcance", lanzador.rechazo_de_construccion(agua, yo + Vector3(4.0 * Terreno3D.casilla, 0, 0), NORTE) == "queda fuera de tu alcance")
	# Arrimada al este: el centro de la casilla de al lado queda a menos de una casilla de ella.
	jugador.position = yo + Vector3(0.8, 0, 0)
	var vecina: Vector3 = yo + Vector3(Terreno3D.casilla, 0, 0)
	_ok("1e arrimada a un lado, la casilla vecina vale", lanzador.rechazo_de_construccion(agua, vecina, NORTE) == "" and lanzador.rechazo_de_construccion(suelo, vecina, NORTE) == "")
	Lanzador3D.POSICION_BAJO_PIES = false
	var antes: String = "Posición: apunta al menos a una casilla de ti"
	_ok("1f apagado, la vecina se rechaza como antes", lanzador.rechazo_de_construccion(agua, vecina, NORTE) == antes and lanzador.rechazo_de_construccion(suelo, vecina, NORTE) == antes)
	jugador.position = yo
	_ok("1g apagado, la propia casilla se rechaza como antes", lanzador.rechazo_de_construccion(agua, yo, NORTE) == antes and lanzador.rechazo_de_construccion(suelo, yo, NORTE) == antes)
	Lanzador3D.POSICION_BAJO_PIES = true


func _apuntado() -> void:
	colocar_jugador(LLANO)
	lanzador._preparado = _datos(1)
	lanzador._fijado = false
	lanzador._punto_vivo = jugador.position + Vector3(0.6, 0, 0)
	lanzador._calcular_origen_vivo()
	_ok("2a apuntando a la propia casilla, nace en la jugadora", lanzador._origen_vivo.is_equal_approx(jugador.position))
	_ok("2b y sale hacia donde señala el ratón", lanzador._direccion_actual().is_equal_approx(Vector3.RIGHT))
	lanzador._punto_vivo = jugador.position
	_ok("2c con el ratón justo encima, hacia donde mira", lanzador._direccion_actual().length() > 0.9)
	lanzador._punto_vivo = jugador.position + Vector3(2.0 * Terreno3D.casilla, 0, 0)
	lanzador._calcular_origen_vivo()
	_ok("2d lejos, nace donde se apunta", lanzador._origen_vivo.is_equal_approx(lanzador._punto_vivo))
	lanzador._crear_marcadores(Color.WHITE)
	_ok("2e sin círculo rojo alrededor", lanzador._marca_radio_minimo == null)
	lanzador._salir_modo()
	for m in [lanzador._marca_origen, lanzador._marca_alcance, lanzador._marca_flecha]:
		if is_instance_valid(m):
			(m as Node).queue_free()
	lanzador._marca_origen = null
	lanzador._marca_alcance = null
	lanzador._marca_flecha = null
	lanzador._preparado = {}


## Por el camino de jugar: tecla de la página, retícula de la cámara A abajo del todo y soltar.
func _con_la_camara() -> void:
	for con in [true, false]:
		colocar_jugador(LLANO)
		await avanzar(10)
		var i: int = 1 if con else 0
		lanzador.cooldown_left[i] = 0.0
		lanzador.tinta.rellenar_barra()
		lanzador.pulsar_pagina(i)
		maqueta.set("cp_apunte", 0.0)
		await avanzar(3)
		var minimo: float = float(maqueta.get("cp_apunte"))
		if con:
			_ok("2f con Posición la retícula baja hasta los pies", lanzador.modo_lanzar and minimo < 0.01, "%.2f" % minimo)
		else:
			_ok("2g sin Posición sigue parándose a una casilla", lanzador.modo_lanzar and is_equal_approx(minimo, Terreno3D.casilla), "%.2f" % minimo)
		if con:
			lanzador.soltar_pagina(i)
			await avanzar_s(1.2)
			_ok("2h y al soltar la tecla el escalón sale bajo los pies", Terreno3D.plataformas_tierra.has(LLANO), str(Terreno3D.plataformas_tierra.keys()))
		else:
			lanzador._cancelar_modo()
		await _limpiar()


func _escalon() -> void:
	colocar_jugador(LLANO)
	await avanzar(5)
	var y0: float = jugador.position.y
	var vida: float = jugador.vida
	var d: Dictionary = _datos(1)
	_ok("3a el escalón sale bajo los pies", lanzador.lanzar_ahora(d, jugador.position, NORTE) and Terreno3D.plataformas_tierra.has(LLANO))
	await avanzar_s(0.6)
	_ok("3b y levanta a la jugadora %.2f u" % (jugador.position.y - y0), absf(jugador.position.y - y0 - Lanzador3D.ALTO_PLATAFORMA_TIERRA) < 0.03)
	d = _datos(1)
	_ok("3c no se apila", lanzador.rechazo_de_construccion(d, jugador.position, NORTE) == "ya hay una plataforma", lanzador.rechazo_de_construccion(d, jugador.position, NORTE))
	await _limpiar()
	await avanzar_s(0.5)
	_ok("3d al acabar baja sin daño", absf(jugador.position.y - y0) < 0.03 and is_equal_approx(jugador.vida, vida), "y %.2f" % (jugador.position.y - y0))


func _sin_escalon_no_se_sube() -> void:
	colocar_jugador(PASILLO)
	await _andar_norte(1.5)
	_ok("4 sin escalón no se sube a la cornisa", Terreno3D.altura_en(celda_jugador()) == 0, str(celda_jugador()))


func _andar_norte(s: float, salta: bool = false) -> void:
	_tecla(KEY_W, true)
	if salta:
		await avanzar_s(0.12)
		_tecla(KEY_SPACE, true)
	await avanzar_s(s)
	_tecla(KEY_SPACE, false)
	_tecla(KEY_W, false)
	await avanzar(3)


## Desde `c`, con la cornisa al norte: escalón (con Posición a los pies, o el de siempre hacia el norte) y a andar. ¿Llega arriba?
func _subir(c: Vector2i, con: bool) -> bool:
	await _limpiar()
	colocar_jugador(c)
	await avanzar(5)
	if not lanzador.lanzar_ahora(_datos(1 if con else 0), jugador.position, NORTE):
		return false
	print("      escalón en %s, jugadora en %s" % [Terreno3D.plataformas_tierra.keys(), c])
	await avanzar_s(0.5)
	await _andar_norte(5.0)
	return Terreno3D.altura_en(celda_jugador()) == 1


func _sima() -> void:
	for con in [true, false]:
		var sube: bool = await _subir(LENGUA, con)
		print("  MEDIDA 3 (borde de sima) %s: %s" % ["con Posición" if con else "SIN Posición", "sube" if sube else "no sube"])
		if con:
			_ok("7 al borde de la sima se sube con Posición bajo los pies", sube)
	await _limpiar()


func _agua() -> void:
	colocar_jugador(LLANO)
	await avanzar(5)
	var vida: float = jugador.vida
	_ok("8a el agua sale en la propia casilla", lanzador.lanzar_ahora(_datos(2), jugador.position, NORTE))
	var mas: float = 0.0
	for i in 30:
		await avanzar_s(0.1)
		mas = maxf(mas, Terreno3D.agua_sim.profundidad_casilla(LLANO))
	_ok("8b cae ahí y no hace daño", mas > 0.0 and is_equal_approx(jugador.vida, vida), "llegó a %.3f u" % mas)
