extends "res://herramientas/escenario_base.gd"
## LA VENA RECTA + HAZ SOSTENIDO (10/12/2026): la sala del haz (escenas/PruebaSalaVenaRecta.tscn) con teclas reales. Nueve raíces `seto` de una familia `rebrota` con `ventana=3` en la fila y=2
## (x 2..10) tapan la boca norte (3,1). La jugadora, en (11,2) mirando al oeste:
##   1 · fuego + 3 ᛁ (6 casillas) lanzado en rápido SIN sostener: no llega a la última raíz, las que prenden rebrotan y (3,2) sigue tapada;
##   2 · la misma página SOSTENIENDO: las nueve prenden dentro de la ventana, la familia se consume y (3,2) queda libre (se miden el largo y el instante en que prende cada raíz);
##   3 · una flecha de fuego por la misma fila no consume la familia.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_vena_recta_haz.gd

const RUTA: String = "res://escenas/PruebaSalaVenaRecta.tscn"
const OESTE := Vector3(-1, 0, 0)
const SALIDA_C: Vector2i = Vector2i(11, 2)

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


func _apuntar_este() -> void:
	_raton(_pantalla_de(jugador.position + OESTE * 2.5 * Terreno3D.casilla))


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
	for i in range(1, 10):
		_raices.append(_z.nodo("raiz_%d" % i) if _z != null else null)
	for n in get_nodes_in_group("combate3d"):
		(n as Combate3D).quieto = true
	Repertoire.activate_all()
	Repertoire.max_sigils_per_page = maxi(Repertoire.max_sigils_per_page, 8)
	colocar_jugador(SALIDA_C)
	await avanzar(10)
	_t_prende.clear()
	return _z != null and _raices.size() == 9 and not (null in _raices)


## Anota en qué momento (desde `_t0`) se ve arder cada raíz por primera vez.
func _vigilar() -> void:
	for i in range(9):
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
	for i in range(9):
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
	_ok("0 la sala monta con sus nueve raíces", ok)
	if not ok:
		return
	_ok("0 la jugadora está en (11,2)", celda_jugador() == SALIDA_C, str(celda_jugador()))
	var glifos: Array = ["linea_x", "linea_x", "linea_x"]      # fuego + 3 ᛁ = 6 casillas de salida

	# ---- 1 · SIN sostener ----
	_preparar("fuego", glifos)
	var base: Hechizo = lanzador.resumen_pagina(0)["hechizo"] as Hechizo
	_ok("1 fuego + 3 ᛁ es un haz de %.0f casillas" % base.alcance_haz, base.haz and is_equal_approx(base.alcance_haz, 6.0))
	var sale: bool = await _lanzar(true)
	_ok("1 el haz sale en rápido", sale)
	var largo_instante: float = float(lanzador._haz_sost.get("largo", -1.0))
	await _esperar(12.0)
	_ok("1 sin sostener el haz mide %.2f casillas y NO consume toda la familia (consumidas %d/9)" % [largo_instante, _consumidas()], _consumidas() < 9)
	_ok("1 y (3,2) sigue tapada", not _boca_libre())
	print("      [1] prendieron: ", _tiempos())

	# ---- 2 · SOSTENIENDO ----
	ok = await _montar()
	_ok("2 la sala se recarga", ok)
	_preparar("fuego", glifos)
	sale = await _lanzar(true)
	_ok("2 el haz sale en rápido", sale)
	_tecla(KEY_1, true)
	await avanzar(2)
	var activo: bool = not lanzador._haz_sost.is_empty() and bool(lanzador._haz_sost["activo"])
	_ok("2 volver a pulsar sostiene", activo)
	var t_sost: float = reloj.t
	while not lanzador._haz_sost.is_empty() and reloj.t - t_sost < 4.0:
		await process_frame
		_vigilar()
	_tecla(KEY_1, false)
	var fin: Dictionary = _ultimo_fin()
	await _esperar(12.0)
	print("      [2] fin del sostén: ", JSON.stringify(fin))
	print("      [2] prendieron (s desde soltar la tecla de apuntar): ", _tiempos())
	var primera: float = INF
	var ultima: float = -INF
	for k in _t_prende:
		primera = minf(primera, float(_t_prende[k]))
		ultima = maxf(ultima, float(_t_prende[k]))
	print("      [2] primera %.2f s · última %.2f s · ventana de la familia 3 s · largo del haz %.2f casillas" % [primera, ultima, float(fin.get("largo_cas", 0.0))])
	_ok("2 prenden las nueve raíces (%d/9)" % _t_prende.size(), _t_prende.size() == 9)
	_ok("2 se consume toda la familia (%d/9) y (3,2) queda libre" % _consumidas(), _consumidas() == 9 and _boca_libre())

	# ---- 3 · flecha ----
	ok = await _montar()
	_ok("3 la sala se recarga", ok)
	_preparar("fuego", ["flecha"])
	await _lanzar(false)
	await _esperar(12.0)
	print("      [3] prendieron: ", _tiempos())
	_ok("3 una flecha de fuego por la fila NO consume la familia (consumidas %d/9)" % _consumidas(), _consumidas() < 9)
	_ok("3 y (3,2) sigue tapada", not _boca_libre())


func _ultimo_fin() -> Dictionary:
	var ev: Array = eventos("haz_sostenido_fin")
	return ev[ev.size() - 1] as Dictionary if not ev.is_empty() else {}
