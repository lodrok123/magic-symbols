extends "res://herramientas/escenario_base.gd"
## 15/12/2026: los cuatro sellos de la segunda tanda de ideas de TOTK EN EL MAPA DE VERDAD (muestrario): seta que rebrota con riego, tronco que flota,
## comida que se asa junto al brasero y tinaja que al verter apaga. Sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_muestrario_ideas2.gd

const ESCENA: String = "res://escenas/PruebaMuestrarioReactivos.tscn"
const AGUA := preload("res://nucleo/water_rune.tres")
const TIERRA := preload("res://nucleo/earth_rune.tres")


func _pieza(z: Puzle3D, id: String) -> Puzle3D.Pieza:
	return z._piezas.get(id, null)


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(ESCENA, false, 3000)
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var n: int = 0
	while z != null and not z.listo and n < 3000:
		await process_frame
		n += 1
	_ok("el muestrario está montado", z != null and z.listo)
	if z == null:
		return

	# --- seta que rebrota con riego ---
	var p_se: Puzle3D.Pieza = _pieza(z, "seta_riego")
	var se: Recolectable3D = p_se.nodo as Recolectable3D if p_se != null else null
	_ok("seta_riego: la seta está y lleva riego=6", se != null and is_equal_approx(se.riego, 6.0))
	if se != null:
		_ok("se recoge", se.recoger() and se.recogido_ya)
		se.on_spell_hit(AGUA)
		await avanzar_s(7.0)
		_ok("regada, a los 6 s ha vuelto a salir", se.riegos == 1 and not se.recogido_ya)

	# --- tronco que flota ---
	var p_ar: Puzle3D.Pieza = _pieza(z, "tronco_flota")
	var ar: ArbolTalable3D = p_ar.nodo as ArbolTalable3D if p_ar != null else null
	_ok("tronco_flota: el árbol es talable y tiene agua al norte", ar != null and Terreno3D.es_agua(p_ar.celda + Vector2i(0, -1)))
	if ar != null:
		for i in range(3):
			ar.on_spell_hit(TIERRA, Vector3(0, 0, -1))
			await avanzar_s(0.3)
		await avanzar_s(1.5)
		var c_n: Vector2i = p_ar.celda + Vector2i(0, -1)
		_ok("talado hacia el río: flota y la casilla deja de ser agua (es paso)", ar.flota and ar.pasos_tendidos == 1 and not Terreno3D.es_agua(c_n) and not Terreno3D.bloqueada(c_n),
			"flota %s · agua %s · bloqueada %s" % [ar.flota, Terreno3D.es_agua(c_n), Terreno3D.bloqueada(c_n)])
		_ok("las casillas de río de los lados siguen siendo agua", Terreno3D.es_agua(c_n + Vector2i(1, 0)) and Terreno3D.es_agua(c_n + Vector2i(-1, 0)))

	# --- tinaja que al verter apaga ---
	var p_ti: Puzle3D.Pieza = _pieza(z, "tinaja_apaga")
	var p_br: Puzle3D.Pieza = _pieza(z, "tinaja_apaga_b")
	var ti: Reactivo3D = p_ti.nodo as Reactivo3D if p_ti != null else null
	var br: Reactivo3D = p_br.nodo as Reactivo3D if p_br != null else null
	_ok("tinaja_apaga: la tinaja vuelca y hay un brasero encendido al sur", ti != null and br != null and ti.vuelca and br.is_lit)
	if ti != null and br != null:
		print("  tinaja: lado inicial ", ti.lado)
		if ti.lado != "s":
			ti.on_spell_hit(TIERRA, Vector3(0, 0, 1))
			await avanzar_s(0.6)
		_ok("mira al sur", ti.lado == "s", ti.lado)
		ti.on_spell_hit(AGUA)
		await avanzar_s(9.0)
		_ok("al verter apaga el brasero", ti.usado and not br.is_lit and ti.apagados == 1, "usado %s · encendido %s · apagados %d" % [ti.usado, br.is_lit, ti.apagados])

	# --- comida que se asa junto al brasero ---
	var p_ni: Puzle3D.Pieza = _pieza(z, "comida_asada")
	var p_b2: Puzle3D.Pieza = _pieza(z, "comida_asada_b")
	_ok("comida_asada: hay nido y brasero encendido", p_ni != null and p_b2 != null and p_ni.nodo != null and (p_b2.nodo as Reactivo3D).is_lit)
	if p_ni != null and p_ni.nodo != null:
		p_ni.nodo.call("on_spell_hit", TIERRA, Vector3(0, 0, -1))
		await avanzar_s(6.0)
		var crudos: int = 0
		var asados: int = 0
		for b in maqueta.find_children("*", "BotinObjeto3D", true, false):
			if Vector2(Terreno3D.celda_de((b as Node3D).global_position) - p_ni.celda).length() <= 3.0:
				print("  botin ", b.get("objeto"), " en ", Terreno3D.celda_de((b as Node3D).global_position) - p_ni.celda, " junto a fuego ", b.call("junto_a_fuego"), " calor ", b.get("_calor"), " imantado ", b.get("imantado"), " brasero en ", p_b2.celda - p_ni.celda, " fuego ", Combate3D.celdas_de_fuego(maqueta.get_tree(), null).has(p_b2.celda))
				if String(b.get("objeto")) == "huevo":
					crudos += 1
				elif String(b.get("objeto")) == "huevo_asado":
					asados += 1
		_ok("caen huevos y al menos uno se asa junto al brasero", asados >= 1, "crudos %d · asados %d" % [crudos, asados])
