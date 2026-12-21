extends "res://herramientas/escenario_base.gd"
## Bosque 02. Reproduce dos tiros del barrido de 16 direcciones de
## prueba_fantasmas_hechizos. Contrasta la previsión y el VFX del juego.
## --headless --fixed-fps 30 --script res://herramientas/prueba_haz_bosque_02.gd

var _volumen: Dictionary = {}


func _escenario() -> void:
	await cargar("res://escenas/PruebaBosqueProto02.tscn", true)
	if lanzador == null:
		return
	for enemigo in get_nodes_in_group("combate3d"):
		enemigo.queue_free()
	await avanzar(5)
	lanzador.hechizo_v2.connect(_anotar)
	_comprobar(Vector2i(70, 55), true)
	_comprobar(Vector2i(60, 55), false)


func _anotar(_estado: String, _elemento: String, vol: Dictionary, _origen: Vector3, _dir: Vector3, _props: Dictionary) -> void:
	if vol.has("haz"):
		_volumen = vol


func _comprobar(c: Vector2i, roble: bool) -> void:
	var ang := TAU * 7.0 / 16.0 + 0.07
	var dir := Vector3(cos(ang), 0.0, sin(ang))
	var origen := Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	var h := Hechizo.construir(load("res://nucleo/fire_rune.tres"), {"linea_x": 1})
	var pre := HechizoVivo.prever(h, lanzador, origen, dir)
	_volumen = {}
	HechizoVivo.crear(h, origen, dir, lanzador)
	_ok("El juego emite el haz en %s" % c, _volumen.has("haz"))
	if _volumen.is_empty():
		return
	var hz: Dictionary = _volumen.haz
	var fin: Vector3 = hz.hasta
	var largo := (fin - origen).dot(dir)
	var tope := HazGasJuego.tope_de(hz, hz.desde, dir)
	_ok("La punta coincide con la previsión", fin.is_equal_approx(pre.caminos[0][1]), str(fin))
	_ok("El dibujo no alarga el daño dentro de la masa", _volumen.celdas.all(func(q: Vector2i) -> bool: return Terreno3D.letra_de(q) != "#"))
	if roble:
		# La intersección axial con la corteza está a 6,86 u. El borde
		# del chorro puede tocarla antes. A 6,06 solo había helecho.
		_ok("El haz supera los helechos y llega a la corteza", absf(largo - 6.86) < 0.13, str(largo))
		_ok("Un solo impacto, con normal exterior y gas en el mismo punto", hz.choques.size() == 1 and not tope.is_empty() and tope.normal.dot(dir) < 0.0 and absf(tope.d - (fin - (hz.desde as Vector3)).dot(dir)) < 0.001)
	else:
		_ok("El haz pasa por encima de las raíces hasta agotar el alcance", absf(largo - h.alcance_haz * Terreno3D.casilla) < 0.01, str(largo))
		_ok("Sin fogonazo en el hueco entre árboles", hz.choques.is_empty() and tope.is_empty())
