extends "res://herramientas/escenario_base.gd"
## 28/11/2026 · EL PUENTE SIN BARRERA (decisión de Pablo: «suelo + tierra genera suelo a los pies; suelo + tierra + mover crea suelo pisable en una dirección»; largo 2 casillas y +1 por cada línea).
## La barrera sale de la demo y el puente de siempre (`tierra + barrera + ᛁ`) se queda sin receta: ahora es TIERRA + SUELO + FLECHA (`GlifoSuelo.plan_tramo`), que tiende suelo desde la casilla de la jugadora en la dirección
## apuntada. Esta prueba mide, con hechizos reales (`Lanzador3D.lanzar_ahora`), qué cubre cada receta de la demo en un hueco de 2 y de 3 casillas sin suelo, y fija lo decidido:
##   · tierra + suelo + flecha cubre 2 casillas (y +1 por línea de cualquier orientación) con UN hechizo, lanzado desde el borde firme;
##   · tierra + suelo sola nace a los pies (no cruza); tierra + suelo + posición planta la losa apuntada (una casilla); tierra sola, + línea vertical/horizontal, + flecha: no cruzan;
##   · el control con barrera (el puente de antes) sigue cruzando mientras el código de la barrera exista;
##   · el tope, el corte en una pared, el rechazo antes de cobrar y el reparto de `MAX_VIVOS` (un tramo cuenta como uno).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_puente_sin_barrera.gd

## [nombre, glifos del libro, con posición (se cambia el hechizo de la página por el de posición: `posicion` aún no se dibuja en el libro)]
const RECETAS: Array = [
	["tierra sola (losa)", [], false],
	["tierra + línea vertical (muro de tierra)", ["linea_z"], false],
	["tierra + línea horizontal (púas)", ["linea_x"], false],
	["tierra + flecha", ["flecha"], false],
	["tierra + suelo (a los pies)", ["suelo"], false],
	["tierra + suelo + posición (la casilla apuntada)", ["suelo"], true],
	["tierra + suelo + flecha (el puente nuevo)", ["suelo", "flecha"], false],
	["tierra + suelo + flecha + 1 línea", ["suelo", "flecha", "linea_x"], false],
	["tierra + suelo + flecha + 1 línea vertical", ["suelo", "flecha", "linea_z"], false],
	["tierra + barrera + línea (el de antes; CONTROL, la barrera está fuera de la demo)", ["barrera", "linea_x", "linea_x"], false],
]
const CONTROL: String = "tierra + barrera + línea (el de antes; CONTROL, la barrera está fuera de la demo)"

var _medidas: Dictionary = {}
var _primera := Vector2i(-1, -1)
var _paso := Vector2i.ZERO
var _antes: Dictionary = {}


func _escenario() -> void:
	await cargar()
	Repertoire.activate_all()
	Repertoire.max_sigils_per_page = 0
	Repertoire.aim_with_mouse = true
	# una tira de 9 casillas de suelo seco y firme y a la misma altura: 0-2 el borde, 3-5 el hueco (2 o 3 casillas), 6-8 el otro lado
	var lado: int = Terreno3D.lado_del_mapa()
	for z in range(lado):
		for x in range(lado):
			var c := Vector2i(x, z)
			for d in [Vector2i.RIGHT, Vector2i.DOWN]:
				var vale: bool = true
				for i in range(9):
					var t: Vector2i = c + d * i
					if lanzador._rechazo_anclaje_tierra(t) != "" or Terreno3D.altura_en(t) != 0 or not is_equal_approx(Terreno3D.y_pies(t), Terreno3D.y_pies(c)):
						vale = false
						break
				if vale and _primera == Vector2i(-1, -1):
					_primera = c
					_paso = d
			if _primera != Vector2i(-1, -1):
				break
		if _primera != Vector2i(-1, -1):
			break
	_ok("hay una tira de 9 casillas de suelo firme para probar", _primera != Vector2i(-1, -1))
	if _primera == Vector2i(-1, -1):
		return
	for i in range(3, 6):
		_antes[i] = Terreno3D.letra_de(_primera + _paso * i)
	print("")
	for hueco_n in [2, 3]:
		_cortar(hueco_n)
		_ok("el hueco de %d casillas es vacío (no se pisa)" % hueco_n, _hueco(hueco_n).all(func(c: Vector2i) -> bool: return Terreno3D.es_vacio(c)))
		print("== PUENTE SIN BARRERA · hueco de %d casillas: qué cubre cada receta de la demo (un hechizo, lanzado desde el borde firme, hacia el hueco) ==" % hueco_n)
		for r in RECETAS:
			await _medir(String(r[0]), r[1] as Array, bool(r[2]), hueco_n)
		_restaurar()
	_cortar(2)
	await _reglas_del_tramo()
	_restaurar()
	_comprobar()


func _hueco(n: int) -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	for i in range(3, 3 + n):
		r.append(_primera + _paso * i)
	return r


func _cortar(n: int) -> void:
	_restaurar()
	for c in _hueco(n):
		Terreno3D.poner_letra(c, " ")


func _restaurar() -> void:
	for i in range(3, 6):
		Terreno3D.poner_letra(_primera + _paso * i, String(_antes[i]))
	lanzador._avanzar_caducidades(60.0)
	for i in range(0, 9):
		Terreno3D.plataformas_tierra.erase(_primera + _paso * i)


## Un hechizo `tierra` + `glifos` por el libro (`posicion`, a mano), lanzado desde el borde (la casilla 2) hacia el hueco.
func _lanzar(glifos: Array, con_posicion: bool, objetivo: Vector2i) -> Dictionary:
	var borde: Vector2i = _primera + _paso * 2
	var dir := Vector3(_paso.x, 0, _paso.y)
	var desde: Vector2i = _primera + _paso if glifos.has("barrera") else borde         # el puente de siempre se lanza desde un paso atrás del borde, donde nace
	colocar_jugador(desde)
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("tierra")
	for g in glifos:
		lanzador.place_sigil(String(g))
	lanzador.cooldown_left[0] = 0.0
	jugador.tinta.actual = jugador.tinta.maxima
	if not lanzador._preparar_pagina(0):
		return {"salio": false, "rechazo": "no se prepara"}
	var datos: Dictionary = lanzador._preparado.duplicate()
	if con_posicion:
		datos["hechizo"] = Hechizo.construir(load("res://nucleo/earth_rune.tres"), {"suelo": 1, "posicion": 1})
		datos["en_punto"] = true
	var origen: Vector3 = Terreno3D.centro_de(borde, Terreno3D.y_pies(borde))            # lo que sale de la jugadora (y la barrera, que nace en el borde)
	if con_posicion:
		origen = Terreno3D.centro_de(objetivo, Terreno3D.y_pies(borde))                  # con posición, la casilla apuntada
	var motivo: String = lanzador.rechazo_de_construccion(datos, origen, dir)
	var salio: bool = motivo == "" and lanzador.lanzar_ahora(datos, origen, dir)
	return {"salio": salio, "rechazo": motivo}


func _cubiertas(n: int) -> int:
	var k: int = 0
	for c in _hueco(n):
		if Terreno3D.plataformas_tierra.has(c) or Terreno3D.altura_en(c) > 0:
			k += 1
	return k


func _medir(nombre: String, glifos: Array, con_posicion: bool, hueco_n: int) -> void:
	var r: Dictionary = _lanzar(glifos, con_posicion, _hueco(hueco_n)[0])
	var k: int = _cubiertas(hueco_n)
	var cruza: bool = k == hueco_n
	_medidas["%s|%d" % [nombre, hueco_n]] = {"cubiertas": k, "cruza": cruza, "rechazo": String(r["rechazo"])}
	print("  %-84s hueco cubierto %d/%d · %s%s" % [nombre, k, hueco_n, "SE CRUZA" if cruza else "no se cruza", (" · rechazo: «%s»" % String(r["rechazo"])) if String(r["rechazo"]) != "" else ""])
	lanzador._avanzar_caducidades(60.0)
	for c in _hueco(hueco_n):
		Terreno3D.plataformas_tierra.erase(c)
	await avanzar(1)


func _m(nombre: String, hueco_n: int) -> Dictionary:
	return _medidas.get("%s|%d" % [nombre, hueco_n], {"cubiertas": -1, "cruza": false, "rechazo": "sin medir"}) as Dictionary


func _comprobar() -> void:
	for n in [2, 3]:
		_ok("CONTROL hueco %d: tierra + barrera + 2 ᛁ (el puente de antes: 3 casillas desde el borde) %s" % [n, "cubre el hueco" if n == 2 else "solo cubre 2 (hace falta una ᛁ más)"], bool(_m(CONTROL, n)["cruza"]) == (n == 2))
		for sin in ["tierra sola (losa)", "tierra + línea vertical (muro de tierra)", "tierra + línea horizontal (púas)", "tierra + flecha", "tierra + suelo (a los pies)", "tierra + suelo + posición (la casilla apuntada)"]:
			_ok("hueco %d: «%s» NO cruza (cubre %d)" % [n, sin, int(_m(sin, n)["cubiertas"])], not bool(_m(sin, n)["cruza"]))
	_ok("tierra + suelo + flecha cruza el hueco de 2 con UN hechizo", bool(_m("tierra + suelo + flecha (el puente nuevo)", 2)["cruza"]))
	_ok("…pero no el de 3 (cubre %d: hace falta una línea)" % int(_m("tierra + suelo + flecha (el puente nuevo)", 3)["cubiertas"]), not bool(_m("tierra + suelo + flecha (el puente nuevo)", 3)["cruza"]) and int(_m("tierra + suelo + flecha (el puente nuevo)", 3)["cubiertas"]) == 2)
	_ok("con una línea (horizontal) cruza el de 3", bool(_m("tierra + suelo + flecha + 1 línea", 3)["cruza"]))
	_ok("con una línea vertical también (cualquier orientación)", bool(_m("tierra + suelo + flecha + 1 línea vertical", 3)["cruza"]))
	_ok("tierra + suelo + posición planta UNA losa en la casilla apuntada (hueco de 3: cubre %d)" % int(_m("tierra + suelo + posición (la casilla apuntada)", 3)["cubiertas"]), int(_m("tierra + suelo + posición (la casilla apuntada)", 3)["cubiertas"]) == 1)
	_ok("tierra + suelo sola a los pies no cubre nada del hueco", int(_m("tierra + suelo (a los pies)", 2)["cubiertas"]) == 0)


## El largo, el tope, el corte, el rechazo y el reparto del tope de suelos vivos.
func _reglas_del_tramo() -> void:
	var rune: RuneData = load("res://nucleo/earth_rune.tres")
	_ok("el largo: 2 casillas con flecha y sin líneas", GlifoSuelo.largo_tramo(Hechizo.construir(rune, {"suelo": 1, "flecha": 1})) == 2)
	_ok("…y +1 por línea de cualquier orientación (1 horizontal + 2 verticales = 5)", GlifoSuelo.largo_tramo(Hechizo.construir(rune, {"suelo": 1, "flecha": 1, "linea_x": 1, "linea_z": 2})) == 5)
	_ok("el tope: nunca más de %d casillas (con 9 líneas)" % GlifoSuelo.TRAMO_MAX_CAS, GlifoSuelo.largo_tramo(Hechizo.construir(rune, {"suelo": 1, "flecha": 1, "linea_x": 9})) == GlifoSuelo.TRAMO_MAX_CAS)
	_ok("tierra + suelo SIN flecha no es un tramo; con otro elemento la flecha se ignora (cuestión abierta)", not GlifoSuelo.es_tramo(Hechizo.construir(rune, {"suelo": 1})) and not GlifoSuelo.es_tramo(Hechizo.construir(load("res://nucleo/fire_rune.tres"), {"suelo": 1, "flecha": 1})))
	var borde: Vector2i = _primera + _paso * 2
	var dir := Vector3(_paso.x, 0, _paso.y)
	colocar_jugador(borde)
	var h2: Hechizo = Hechizo.construir(rune, {"suelo": 1, "flecha": 1})
	var plan: Dictionary = GlifoSuelo.plan_tramo(lanzador, h2, jugador.position, dir)
	_ok("el plan desde el borde: 2 casillas, las del hueco, todas losas", (plan["pasos"] as Array).size() == 2 and (plan["pasos"] as Array).all(func(p: Dictionary) -> bool: return int(p["caso"]) == GlifoSuelo.Caso.PLATAFORMA_TIERRA) and String(plan["motivo"]) == "")
	# con 1 línea sobre un hueco de 2: la tercera casilla es suelo firme (el otro lado) y recibe una capa de tierra, no una losa
	var h3: Hechizo = Hechizo.construir(rune, {"suelo": 1, "flecha": 1, "linea_x": 1})
	var plan3: Dictionary = GlifoSuelo.plan_tramo(lanzador, h3, jugador.position, dir)
	var casos: Array = (plan3["pasos"] as Array).map(func(p: Dictionary) -> int: return int(p["caso"]))
	_ok("con una línea, la 3.ª casilla (suelo firme del otro lado) es una CAPA de tierra: %s" % str(casos), casos == [GlifoSuelo.Caso.PLATAFORMA_TIERRA, GlifoSuelo.Caso.PLATAFORMA_TIERRA, GlifoSuelo.Caso.CAPA_TIERRA])
	# el corte: una pared en medio del tramo lo corta
	var muro: Vector2i = _primera + _paso * 5            # la 3.ª casilla del tramo con una línea: el suelo firme del otro lado
	Terreno3D.bloquear_celda_completa(muro)
	var plan_p: Dictionary = GlifoSuelo.plan_tramo(lanzador, h3, jugador.position, dir)
	var cubre_muro: bool = (plan_p["pasos"] as Array).any(func(p: Dictionary) -> bool: return p["c"] == muro)
	Terreno3D.liberar_celda(muro)
	_ok("una pared en medio del tramo lo corta: cubre %d casilla(s) y no la de la pared" % (plan_p["pasos"] as Array).size(), (plan_p["pasos"] as Array).size() == 2 and not cubre_muro)
	# sin dónde tender (la primera casilla ya es pared): se rechaza antes de cobrar con motivo
	Terreno3D.bloquear_celda_completa(_primera + _paso)
	var motivo: String = GlifoSuelo.rechazo(lanzador, h2, jugador.position, -dir)          # hacia atrás: la primera casilla (firme) es una pared
	Terreno3D.liberar_celda(_primera + _paso)
	_ok("sin una sola casilla donde tender se rechaza con motivo («%s»)" % motivo, motivo != "")
	# la jugadora sobre el vacío (casilla sin suelo): el suelo se tiende desde tierra firme
	colocar_jugador(borde)
	jugador.position = Terreno3D.centro_de(_primera + _paso * 3, Terreno3D.y_pies(borde))
	var motivo_v: String = GlifoSuelo.rechazo(lanzador, h2, jugador.position, dir)
	_ok("desde una casilla sin suelo no se tiende («%s»)" % motivo_v, motivo_v != "")
	# el reparto: un tramo de capas cuenta como UN suelo para MAX_VIVOS
	_restaurar()
	colocar_jugador(_primera)
	var largo: Hechizo = Hechizo.construir(rune, {"suelo": 1, "flecha": 1, "linea_x": 3})
	var n: int = lanzador.lanzar_hechizo(largo, jugador.position, dir)
	_ok("un tramo de 5 sobre suelo firme planta 5 capas (plantadas %d)" % n, n == 5 and lanzador.suelos_vivos().size() == 5)
	_ok("…y cuenta como UN solo suelo para el tope de %d (cuenta %d)" % [GlifoSuelo.MAX_VIVOS, lanzador._suelos_contados()], lanzador._suelos_contados() == 1)
	lanzador._avanzar_caducidades(60.0)
