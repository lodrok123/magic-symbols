extends "res://herramientas/escenario_base.gd"
## 18/12/2026 · Bosque 02 (Pablo: «Pon jabalíes que potencian el uso de muro»): ¿el muro de fuego de verdad para la embestida del jabalí (Verraco3D)?
## Sala del Verraco, pasillo de la fila 2. Solo MIDE e informa (INFO); los _ok dicen lo que el diseño espera.
##   A. muro de fuego levantado ANTES de que embista (en la pose): ¿frena?
##   B. muro de fuego levantado cuando YA embiste: ¿choca y se aturde, o lo cruza y pilla a la jugadora?
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_jabali_muro_fuego.gd

const RUTA: String = "res://escenas/PruebaSalaVerraco.tscn"
var vr: Verraco3D = null
var j: Jugador3D = null


func _poner(c_verraco: Vector2i, c_jugadora: Vector2i) -> void:
	vr._quitar_aviso()
	vr.global_position = Terreno3D.centro_de(c_verraco, Terreno3D.y_pies(c_verraco))
	vr._cambiar(Verraco3D.Fase.ACECHA)
	vr._t = 99.0
	colocar_jugador(c_jugadora)
	j.vida = 1.0e6
	j._t_inv = 0.0


func _esperar_fase(f: int, max_s: float) -> bool:
	var t: float = 0.0
	while vr.fase != f and t < max_s:
		t += await avanzar_s(1.0 / 30.0)
	return vr.fase == f


func _lanzar_muro(anchura: int) -> bool:
	var glifos: Array = []
	for i in anchura:
		glifos.append("linea_z")
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	for g in glifos:
		lanzador.place_sigil(String(g))
	lanzador.cooldown_left[0] = 0.0
	return lanzador.lanzar_pagina_ya(0, j.position, Vector3(1, 0, 0), false)


func _informe(caso: String, s: Dictionary) -> void:
	print("INFO  %s · frenazos %d · choques %d (%s) · golpes a la jugadora %d · fase %d · solideces vivas %d · quemado %.1f s" % [caso,
		vr.frenazos - int(s["fr"]), vr.choques - int(s["ch"]), vr.ultimo_choque, vr.golpes_jugadora - int(s["gj"]), int(vr.fase), lanzador._solideces_v2.size(), vr.quemado_t])


func _foto() -> Dictionary:
	return {"fr": vr.frenazos, "ch": vr.choques, "gj": vr.golpes_jugadora}


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA, true)
	if maqueta == null or lanzador == null:
		return
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	vr = z.nodo("verraco") as Verraco3D if z != null else null
	j = jugador as Jugador3D
	if vr == null:
		_ok("hay verraco en la sala", false)
		return
	Repertoire.activate_all()
	# --- A · muro antes de la embestida ---
	await _poner(Vector2i(10, 2), Vector2i(3, 2))
	var s: Dictionary = _foto()
	var salio_a: bool = await _lanzar_muro(2)
	await avanzar_s(0.6)
	print("INFO  A muro lanzado: %s · solideces vivas %d" % [str(salio_a), lanzador._solideces_v2.size()])
	await avanzar_s(4.0)
	_informe("A (muro antes)", s)
	_ok("A el muro de fuego le impide alcanzar a la jugadora", vr.golpes_jugadora - int(s["gj"]) == 0)
	await avanzar_s(8.0)                                    # que se apague el muro
	# --- B · muro cuando ya embiste ---
	await _poner(Vector2i(10, 2), Vector2i(3, 2))
	s = _foto()
	var arranco: bool = await _esperar_fase(Verraco3D.Fase.EMBISTE, 3.0)
	var salio_b: bool = await _lanzar_muro(2)
	await avanzar_s(3.0)
	print("INFO  B embestía: %s · muro lanzado: %s" % [str(arranco), str(salio_b)])
	_informe("B (muro con la embestida en marcha)", s)
	_ok("B choca con el muro de fuego y se aturde", vr.choques - int(s["ch"]) >= 1 and vr.golpes_jugadora - int(s["gj"]) == 0)
