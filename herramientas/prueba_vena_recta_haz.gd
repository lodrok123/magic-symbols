extends "res://herramientas/escenario_base.gd"
## LA VENA RECTA Y EL HAZ (escenas/PruebaSalaVenaRecta.tscn) con teclas reales. 22/12/2026: puesta al día. Se escribió el 10/12 para nueve raíces y un haz que crecía al sostenerlo; desde el
## 17/12 (Pablo: «no se puede acceder, la línea no cubre todo») hay DOS raíces `seto` de una familia `rebrota` con `ventana=0.8` delante de la boca norte, y el haz mide siempre 4 casillas (18/12).
## La jugadora, en (4,2) mirando al oeste:
##   1 · fuego + UNA ᛁ (el haz recién ganado): prende las dos a la vez, la familia se consume y (3,2) queda libre;
##   2 · una flecha de fuego: solo alcanza la primera, rebrota y (3,2) sigue tapada;
##   3 · dos flechas seguidas, todo lo deprisa que se puede: tampoco llegan (entre una y otra pasa más que la ventana).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_vena_recta_haz.gd

const RUTA: String = "res://escenas/PruebaSalaVenaRecta.tscn"
const OESTE := Vector3(-1, 0, 0)
const SALIDA_C: Vector2i = Vector2i(4, 2)
const CUANTAS: int = 2

var _z: Puzle3D = null
var _raices: Array = []
var _t_prende: Dictionary = {}          ## índice de raíz → s desde `_t0` en que se vio arder por primera vez
var _t0: float = 0.0


func _tinta() -> float:
	return lanzador.tinta.actual if lanzador.tinta != null else 0.0


func _raton(p: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = root.get_final_transform() * p
	ev.global_position = ev.position
	Input.parse_input_event(ev)


func _pantalla_de(p: Vector3) -> Vector2:
	return lanzador.camara.unproject_position(Vector3(p.x, float(jugador.call("y_pies_actual")), p.z))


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


func _montar() -> bool:
	if maqueta != null and is_instance_valid(maqueta):
		maqueta.queue_free()
		maqueta = null
		await avanzar(5)
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA, false)
	if maqueta == null or jugador == null:
		return false
	await avanzar(20)
	_z = maqueta.get_node_or_null("Puzles") as Puzle3D
	_raices.clear()
	for i in range(1, CUANTAS + 1):
		_raices.append(_z.nodo("raiz_%d" % i) if _z != null else null)
	for n in get_nodes_in_group("combate3d"):
		(n as Combate3D).quieto = true
	Repertoire.activate_all()
	Repertoire.max_sigils_per_page = maxi(Repertoire.max_sigils_per_page, 8)
	colocar_jugador(SALIDA_C)
	await avanzar(10)
	_t_prende.clear()
	return _z != null and _raices.size() == CUANTAS and not (null in _raices)


## Anota en qué momento (desde `_t0`) se ve arder cada raíz por primera vez.
func _vigilar() -> void:
	for i in range(CUANTAS):
		if not is_instance_valid(_raices[i]):
			if not _t_prende.has(i):
				_t_prende[i] = reloj.t - _t0           # ya consumida (liberada)
			continue
		var r: Reactivo3D = _raices[i] as Reactivo3D
		if not _t_prende.has(i) and (r.is_lit or r.estado != Reactivo3D.EstadoObj.SANO):
			_t_prende[i] = reloj.t - _t0


func _esperar(seg: float) -> void:
	var ini: float = reloj.t
	while reloj.t - ini < seg:
		await process_frame
		_vigilar()


func _consumidas() -> int:
	var n: int = 0
	for r in _raices:
		if not is_instance_valid(r) or (r as Reactivo3D).estado == Reactivo3D.EstadoObj.CONSUMIDO:
			n += 1
	return n


func _tiempos() -> String:
	var t: Array = []
	for i in range(CUANTAS):
		t.append("raiz_%d=%s" % [i + 1, ("%.2f" % float(_t_prende[i])) if _t_prende.has(i) else "no"])
	return " ".join(t)


## Pulsa y suelta la tecla 1 (apuntar y lanzar en rápido) hacia el oeste. Devuelve true si salió un haz con ventana de sostén.
func _lanzar(espera_ventana: bool) -> bool:
	_apuntar_oeste()
	await avanzar(2)
	_tecla(KEY_1, true)
	await avanzar(3)
	_t0 = reloj.t
	_tecla(KEY_1, false)
	if not espera_ventana:
		return true
	var n: int = 0
	while lanzador._haz_sost.is_empty() and n < 120:
		await process_frame
		_vigilar()
		n += 1
	return not lanzador._haz_sost.is_empty()


func _apuntar_oeste() -> void:
	_raton(_pantalla_de(jugador.position + OESTE * 2.5 * Terreno3D.casilla))


func _boca_libre() -> bool:
	return not Terreno3D.bloqueada(Vector2i(3, 2))


func _escenario() -> void:
	var ok: bool = await _montar()
	_ok("0 la sala monta con sus %d raíces" % CUANTAS, ok)
	if not ok:
		return
	_ok("0 la jugadora está en %s" % SALIDA_C, celda_jugador() == SALIDA_C, str(celda_jugador()))
	_ok("0 y la boca empieza tapada", not _boca_libre())

	# ---- 1 · el haz recién ganado ----
	_preparar("fuego", ["linea_x"])
	var base: Hechizo = lanzador.resumen_pagina(0)["hechizo"] as Hechizo
	_ok("1 fuego + ᛁ es un haz de %.0f casillas (siempre 2; 29/12/2026)" % base.alcance_haz, base.haz and is_equal_approx(base.alcance_haz, 2.0))
	await _lanzar(false)
	await _esperar(12.0)
	print("      [1] prendieron: ", _tiempos())
	_ok("1 el haz prende las dos raíces (%d/%d)" % [_t_prende.size(), CUANTAS], _t_prende.size() == CUANTAS)
	_ok("1 la familia se consume (%d/%d) y (3,2) queda libre" % [_consumidas(), CUANTAS], _consumidas() == CUANTAS and _boca_libre())

	# ---- 2 · una flecha ----
	ok = await _montar()
	_ok("2 la sala se recarga", ok)
	_preparar("fuego", ["flecha"])
	await _lanzar(false)
	await _esperar(12.0)
	print("      [2] prendieron: ", _tiempos())
	_ok("2 la flecha llega a la primera raíz", _t_prende.size() >= 1)
	_ok("2 una flecha NO consume la familia (%d/%d) y (3,2) sigue tapada" % [_consumidas(), CUANTAS], _consumidas() < CUANTAS and not _boca_libre())

	# ---- 3 · dos flechas seguidas ----
	ok = await _montar()
	_ok("3 la sala se recarga", ok)
	_preparar("fuego", ["flecha"])
	await _lanzar(false)
	var espera: float = 0.0
	while float(lanzador.cooldown_left[0]) > 0.0 and espera < 5.0:
		await _esperar(1.0 / 30.0)
		espera += 1.0 / 30.0
	await _lanzar(false)
	await _esperar(12.0)
	print("      [3] segunda flecha a los %.2f s; prendieron: %s" % [espera, _tiempos()])
	_ok("3 dos flechas seguidas NO consumen la familia (%d/%d) y (3,2) sigue tapada" % [_consumidas(), CUANTAS], _consumidas() < CUANTAS and not _boca_libre())
