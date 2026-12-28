extends "res://herramientas/escenario_base.gd"
## MEDIDA de la sala del hondero (PtHondero, 28/12/2026): desde qué casillas y con qué ángulos se le acierta en cada puesto. Barre con `HechizoVivo.prever` (la misma mira del juego) y
## comprueba con lanzamientos de verdad la mejor ventana de Flecha+Rebote y los ángulos de Flecha recta que la mira diera. Ángulos en grados: 0 = +X (derecha), 270 = hacia el fondo.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/medir_hondero_rebote.gd -- puesto=0
## `puesto=0|1|2` = 4,3 · 9,3 · 14,3 (sin él, los tres: no cabe en un minuto).

const RUTA: String = "res://escenas/PruebaPtHondero.tscn"
const PUESTOS: Array[Vector2i] = [Vector2i(4, 3), Vector2i(9, 3), Vector2i(14, 3)]
const ALTO_FLECHA: float = 0.405          ## a lo que sale de la mano la flecha recta
const ALTO_REBOTE: float = 0.9            ## `ALTURA_MANO`: la de rebote y la de buscar

var g: Combate3D = null
var ia: Node = null


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA, true)
	lanzador.tinta = null
	for n in get_nodes_in_group("combate3d"):
		g = n
	ia = g.get_node("HonderoIA")
	g.quieto = true
	await physics_frame
	var cuales: Array = [0, 1, 2]
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("puesto="):
			cuales = [int(String(a).get_slice("=", 1))]
	for i in cuales:
		await _medir(PUESTOS[i])


func _medir(p: Vector2i) -> void:
	await _poner(p)
	# Flecha recta: casillas de y = 5..8.
	var rectas: Array = _barrer(p, ["flecha"], 5, 8, ALTO_FLECHA)
	var dadas: int = 0
	var probadas: int = 0
	for r in rectas:
		var angs: Array = r["angulos"]
		for a in [angs[0], angs[angs.size() / 2], angs[-1]]:
			probadas += 1
			if await _tirar(p, r["casilla"], a, ["flecha"]):
				dadas += 1
				print("    recta de verdad: desde %s a %d° LE DA" % [r["casilla"], a])
	_ok("puesto %s: la flecha recta desde y=5..8 no le da" % p, dadas == 0, "%d casillas con ángulo en la mira, %d/%d tiros de verdad le dan" % [rectas.size(), dadas, probadas])
	# Flecha + Rebote.
	var reb: Array = _barrer(p, ["flecha", "rebote"], 5, 8, ALTO_REBOTE)
	reb.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["seguidos"] > b["seguidos"])
	for r in reb:
		print("    casilla %s: %d° seguidos (%d..%d), %d ángulos en total" % [r["casilla"], r["seguidos"], r["desde"], r["hasta"], (r["angulos"] as Array).size()])
	if reb.is_empty():
		_ok("puesto %s: ventana de Rebote >= 10°" % p, false, "ningún ángulo")
		return
	# La mejor, grado a grado con lanzamientos de verdad.
	var mejor: Dictionary = reb[0]
	var aciertos: Array = []
	for a in range(mejor["desde"], mejor["hasta"] + 1):
		if await _tirar(p, mejor["casilla"], a, ["flecha", "rebote"]):
			aciertos.append(a)
	var racha: Dictionary = _racha(aciertos)
	_ok("puesto %s: ventana de Rebote >= 10° (de verdad)" % p, racha["seguidos"] >= 10,
		"desde %s: %d° seguidos (%d..%d); la mira daba %d°" % [mejor["casilla"], racha["seguidos"], racha["desde"], racha["hasta"], mejor["seguidos"]])


func _poner(p: Vector2i) -> void:
	g.position = Terreno3D.centro_de(p, Terreno3D.y_pies(p))
	g.health = 100000.0
	g.quemando = 0.0
	g.interrupcion = 0.0
	g.stun_timer = 0.0
	lanzador._zonas_v2.clear()
	lanzador.zonas_cruce.clear()
	await avanzar(2)


func _barrer(p: Vector2i, glifos: Array, y0: int, y1: int, alto: float) -> Array:
	var h: Hechizo = lanzador.hechizo_de(_datos(glifos))
	var sale: Array = []
	for y in range(y0, y1 + 1):
		for x in range(3, 16):
			var c := Vector2i(x, y)
			var o: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
			colocar_jugador(c)
			var m := Vector2(g.position.x, g.position.z)
			var metas: Array = [m]
			if glifos.size() > 1:          # y sus reflejos en el muro del fondo y en los de los lados
				metas = [Vector2(m.x, 6.0 * Terreno3D.casilla - m.y), Vector2(6.0 * Terreno3D.casilla - m.x, m.y), Vector2(32.0 * Terreno3D.casilla - m.x, m.y)]
			var angulos: Dictionary = {}
			for meta in metas:
				if Vector2(meta.x - o.x, meta.y - o.z).length() > 11.0 * Terreno3D.casilla:
					continue
				var centro: int = roundi(rad_to_deg(atan2(meta.y - o.z, meta.x - o.x)))
				for a in range(centro - 14, centro + 15):
					angulos[posmod(a, 360)] = true
			var aciertos: Array = []
			for a in angulos:
				var dir := Vector3(cos(deg_to_rad(a)), 0.0, sin(deg_to_rad(a)))
				var res: Dictionary = HechizoVivo.prever(h, lanzador, o + Vector3(0, alto, 0), dir)
				if (res["golpes"] as Array).any(func(z: Dictionary) -> bool: return z["obj"] == g):
					aciertos.append(a)
			if aciertos.is_empty():
				continue
			aciertos.sort()
			var r: Dictionary = _racha(aciertos)
			r["casilla"] = c
			r["angulos"] = aciertos
			sale.append(r)
	return sale


## El tramo más largo de grados seguidos de una lista ordenada.
func _racha(angulos: Array) -> Dictionary:
	var mejor: Dictionary = {"seguidos": 0, "desde": 0, "hasta": -1}
	var ini: int = 0
	for i in angulos.size():
		if i == 0 or angulos[i] != angulos[i - 1] + 1:
			ini = angulos[i]
		var n: int = angulos[i] - ini + 1
		if n > mejor["seguidos"]:
			mejor = {"seguidos": n, "desde": ini, "hasta": angulos[i]}
	return mejor


## Un lanzamiento de verdad desde `c`: true si le hace daño.
func _tirar(p: Vector2i, c: Vector2i, angulo: int, glifos: Array) -> bool:
	await _poner(p)
	colocar_jugador(c)
	jugador.vida = 1000.0
	var dir := Vector3(cos(deg_to_rad(angulo)), 0.0, sin(deg_to_rad(angulo)))
	lanzador.cooldown_left[0] = 0.0
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	for s in glifos:
		lanzador.place_sigil(s)
	if not lanzador.lanzar_pagina_ya(0, jugador.position, dir):
		_ok("el lanzamiento sale (%s desde %s)" % [glifos, c], false)
		return false
	var v: Variant = lanzador._vivo_reciente
	var antes: float = g.health
	for k in range(200):
		await process_frame
		if g.health < antes - 0.001:
			return true
		if v == null or not is_instance_valid(v) or not v.activo:
			break
	for k in range(4):
		await process_frame
	return g.health < antes - 0.001


func _datos(sellos: Array) -> Dictionary:
	var runa: RuneData = load("res://nucleo/fire_rune.tres") as RuneData
	var calidades: Array = []
	for i in range(sellos.size()):
		calidades.append(1.0)
	var d: Dictionary = Lanzador3D.receta_de_ficha({"element": Runes.Type.NONE, "element_q": 1.0, "components": [{"direction": Vector2.RIGHT, "sigils": sellos, "quality": calidades}]}, runa)
	d["indice"] = 0
	return d
