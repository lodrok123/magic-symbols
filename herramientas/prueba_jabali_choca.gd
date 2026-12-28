extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · R4 (nucleo/balance_combate.gd, `JABALI_CHOCA`): el jabalí choca con el muro levantado durante su aviso y la barda aguanta más golpes. Sala del Verraco, pasillo de la fila 2.
## Con el interruptor apagado, lo de antes (frena; 2 golpes tiran la barda).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_jabali_choca.gd

const RUTA: String = "res://escenas/PruebaSalaVerraco.tscn"
const Balance = preload("res://nucleo/balance_combate.gd")
var vr: Verraco3D = null
var j: Jugador3D = null


## Jabalí entero y quieto en su sitio, jugadora en la suya, sin muros de antes.
func _poner(c_verraco: Vector2i, c_jugadora: Vector2i) -> void:
	await avanzar_s(10.0 if not (lanzador._solideces_v2.is_empty() and lanzador._zonas_v2.is_empty()) else 0.2)
	vr.fase = Verraco3D.Fase.ACECHA
	vr.reiniciar()
	vr.global_position = Terreno3D.centro_de(c_verraco, Terreno3D.y_pies(c_verraco))
	colocar_jugador(c_jugadora)
	j.vida = 1.0e6
	j._t_inv = 0.0
	vr._t = 99.0


func _esperar_fase(f: int, max_s: float) -> bool:
	var t: float = 0.0
	while vr.fase != f and t < max_s:
		t += await avanzar_s(1.0 / 30.0)
	return vr.fase == f


func _muro(elemento: String, anchura: int = 2) -> bool:
	var glifos: Array = []
	for i in anchura:
		glifos.append("linea_z")
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	for g in glifos:
		lanzador.place_sigil(String(g))
	lanzador.cooldown_left[0] = 0.0
	lanzador.tinta.actual = 100.0
	return lanzador.lanzar_pagina_ya(0, j.position, Vector3(1, 0, 0), false)


## Espera la pose, levanta el muro y deja que acabe la embestida. Devuelve lo que ha cambiado.
func _muro_en_la_pose(elemento: String) -> Dictionary:
	var s: Dictionary = {"fr": vr.frenazos, "ch": vr.choques, "em": vr.embestidas, "gj": vr.golpes_jugadora, "pl": vr.placas_rotas}
	var pose: bool = await _esperar_fase(Verraco3D.Fase.POSE, 3.0)
	var salio: bool = _muro(elemento)
	var aturdido: bool = false
	var t: float = 0.0
	while t < 2.5 and not aturdido:
		t += await avanzar_s(1.0 / 30.0)
		aturdido = vr.fase == Verraco3D.Fase.ATURDIDO
	return {"pose": pose, "salio": salio, "aturdido": aturdido, "fr": vr.frenazos - int(s["fr"]), "ch": vr.choques - int(s["ch"]), "em": vr.embestidas - int(s["em"]),
		"gj": vr.golpes_jugadora - int(s["gj"]), "pl": vr.placas_rotas - int(s["pl"]), "contra": vr.ultimo_choque, "golpes": vr.golpes_debilidad}


func _flecha_de_fuego() -> Hechizo:
	return Hechizo.construir(load("res://nucleo/fire_rune.tres") as RuneData, {"flecha": 1})


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	var antes: Array = Balance.valores()
	await cargar(RUTA, true)
	if maqueta == null or lanzador == null:
		return
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	vr = z.nodo("verraco") as Verraco3D if z != null else null
	j = jugador as Jugador3D
	_ok("hay verraco en la sala", vr != null)
	if vr == null:
		return
	Repertoire.activate_all()
	var barda_antes: String = vr.barda
	_ok("0 la barda de la sala es %s" % barda_antes, barda_antes != "")

	# A · apagado: muro en la pose → frena
	Balance.JABALI_CHOCA = false
	for el in ["tierra", "fuego"]:
		await _poner(Vector2i(10, 2), Vector2i(3, 2))
		var a: Dictionary = await _muro_en_la_pose(el)
		_ok("A apagado, muro de %s en la pose: frena y no embiste" % el, a["pose"] and a["salio"] and a["fr"] == 1 and a["em"] == 0 and a["ch"] == 0, str(a))

	# B · encendido: choca, aturdido, placa perdida
	Balance.JABALI_CHOCA = true
	for el in ["tierra", "fuego"]:
		await _poner(Vector2i(10, 2), Vector2i(3, 2))
		var b: Dictionary = await _muro_en_la_pose(el)
		_ok("B encendido, muro de %s en la pose: embiste, choca, aturdido, una placa menos, sin pillarla" % el,
			b["pose"] and b["salio"] and b["fr"] == 0 and b["em"] == 1 and b["ch"] == 1 and b["aturdido"] and b["pl"] == 1 and b["gj"] == 0, str(b))

	# C · dos muros de fuego tiran la barda (madera)
	vr.barda = "madera"
	await _poner(Vector2i(10, 2), Vector2i(3, 2))
	var c1: Dictionary = await _muro_en_la_pose("fuego")
	_ok("C primer muro de fuego: barda chamuscada y puesta", c1["ch"] == 1 and vr.agrietada and not vr.sin_armadura, str(c1))
	await avanzar_s(10.0)                                   # que se apague el muro y se recupere
	vr.global_position = Terreno3D.centro_de(Vector2i(10, 2), Terreno3D.y_pies(Vector2i(10, 2)))
	vr._quitar_aviso()
	colocar_jugador(Vector2i(3, 2))
	j._t_inv = 0.0
	vr._cambiar(Verraco3D.Fase.ACECHA)
	vr._t = 99.0
	var c2: Dictionary = await _muro_en_la_pose("fuego")
	_ok("C segundo muro de fuego: la barda cae", c2["ch"] == 1 and vr.sin_armadura and vr.choques >= 2, "%s · sin armadura %s · golpes %d" % [str(c2), str(vr.sin_armadura), vr.golpes_debilidad])

	# D · muro pegado a él (a un paso del morro)
	await _poner(Vector2i(6, 2), Vector2i(3, 2))
	var d: Dictionary = await _muro_en_la_pose("tierra")
	_ok("D encendido, barrera muy cerca (3 casillas entre los dos): choca", d["pose"] and d["salio"] and d["ch"] == 1 and d["gj"] == 0, str(d))

	# E · la barrera desaparece antes de que llegue: embestida normal
	await _poner(Vector2i(10, 2), Vector2i(3, 2))
	var ch0: int = vr.choques
	var em0: int = vr.embestidas
	var gj0: int = vr.golpes_jugadora
	await _esperar_fase(Verraco3D.Fase.POSE, 3.0)
	_muro("tierra")
	await avanzar_s(0.1)
	for s in lanzador._solideces_v2.duplicate():
		s.golpe(1.0e6)
	await _esperar_fase(Verraco3D.Fase.EMBISTE, 2.0)
	await _esperar_fase(Verraco3D.Fase.ACECHA, 3.0)
	_ok("E la barrera se va antes de que llegue: embiste como siempre", vr.embestidas - em0 == 1 and vr.choques == ch0 and vr.golpes_jugadora - gj0 == 1,
		"embestidas %d · choques %d · golpes %d" % [vr.embestidas - em0, vr.choques - ch0, vr.golpes_jugadora - gj0])

	# F · barrera puesta ANTES de la pose: no embiste (encendido y apagado)
	for encendido in [true, false]:
		Balance.JABALI_CHOCA = encendido
		await _poner(Vector2i(10, 2), Vector2i(3, 2))
		vr.fase = Verraco3D.Fase.ATURDIDO
		vr._t = -100.0
		_muro("tierra")
		await avanzar_s(1.0)
		var em1: int = vr.embestidas
		vr._cambiar(Verraco3D.Fase.ACECHA)
		vr._t = 99.0
		await avanzar_s(0.5)
		_ok("F %s, barrera puesta antes: no se prepara ni embiste" % ("encendido" if encendido else "apagado"),
			not lanzador._solideces_v2.is_empty() and vr.fase == Verraco3D.Fase.ACECHA and vr.embestidas == em1, "fase %d · barreras %d" % [vr.fase, lanzador._solideces_v2.size()])

	# G · flechas de fuego
	for caso in [[true, 4], [false, 2]]:
		Balance.JABALI_CHOCA = caso[0]
		await _poner(Vector2i(10, 2), Vector2i(3, 2))
		vr.barda = "madera"
		vr.fase = Verraco3D.Fase.ATURDIDO
		vr._t = -100.0
		var h: Hechizo = _flecha_de_fuego()
		var cayo_en: int = 0
		for i in range(1, 7):
			vr.on_spell_hit(load("res://nucleo/fire_rune.tres") as RuneData, Vector3.LEFT, h)
			if vr.sin_armadura:
				cayo_en = i
				break
		_ok("G %s: la barda cae a la flecha de fuego n.º %d" % ["encendido" if caso[0] else "apagado", caso[1]], cayo_en == int(caso[1]), "cayó en la %d" % cayo_en)

	Balance.poner(antes)
	vr.barda = barda_antes
	_ok("Z interruptores como estaban", Balance.valores() == antes)
