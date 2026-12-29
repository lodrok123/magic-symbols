extends "res://herramientas/escenario_base.gd"
## 28/12/2026 · EL HAZ QUE REBOTA (`HechizoVivo.HAZ_HEREDA_GLIFOS`, encendido de serie: decisión de Pablo del 26/12). Primero sobre un suelo de mentira (reglas del rebote) y luego sobre el nivel PtHazRebote (las zonas salen con rebote y no sin él).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_haz_rebote.gd
## Comprueba: apagado, con ᚱ = sin ᚱ · ángulo de salida = entrada (pared norte y oeste) · alcance nuevo tras la pared · rincón · no rebota al aire ni en un enemigo; en un cubo, como la flecha ·
## nadie cobra dos veces · dos ᚱ = tres tramos · la previsión es el camino del tiro · mantenido, el calor y el llenado llegan por el tramo doblado · brasero y cubo del nivel.

const RUTA: String = "res://escenas/PruebaPtHazRebote.tscn"
const LADO: int = 20
const DT: float = 0.05
const Z1_BRASERO: Vector2i = Vector2i(11, 28)
const Z2_CUBO: Vector2i = Vector2i(12, 19)
const Z3_BRASERO: Vector2i = Vector2i(12, 11)
const Z1_FILAS: Vector2i = Vector2i(24, 30)        ## filas del mapa de cada zona (primera, última)
const Z2_FILAS: Vector2i = Vector2i(14, 24)
const Z3_FILAS: Vector2i = Vector2i(10, 13)

class MundoFalso extends Node3D:
	var _lado: int = 20
	var _helada: Dictionary = {}
	var _bloqueadas: Dictionary = {}
	var _mapa: PackedStringArray = []
	func _letra(c: Vector2i) -> String:
		return String(_mapa[c.y][c.x])
	func _al_impactar(_elemento: String, _punto: Vector3) -> void:
		pass

class JugadorFalso extends Jugador3D:
	pass

## Un objeto que cuenta los golpes y el calor y el agua que le llegan. Es un Area3D, como el cubo y los reactivos de verdad.
class Receptor extends Area3D:
	var golpes: int = 0
	var calor: float = 0.0
	var agua: float = 0.0
	func on_spell_hit(_rune: RuneData, _dir: Vector3 = Vector3.ZERO) -> void:
		golpes += 1
	func calentar(segundos: float, _elemento: String) -> void:
		calor += segundos
	func llenar_chorro(segundos: float, _elemento: String) -> void:
		agua += segundos

var _m: MundoFalso = null
var _l: Lanzador3D = null
var _jug: JugadorFalso = null
var _vol: Array = []


func _escenario() -> void:
	var t0: int = Time.get_ticks_msec()
	var antes: Array = [HechizoVivo.HAZ_HEREDA_GLIFOS, Hechizo.HAZ_CORTO]
	_ok("a encendido de serie", HechizoVivo.HAZ_HEREDA_GLIFOS)
	HechizoVivo.HAZ_HEREDA_GLIFOS = false
	ProjectSettings.set_setting(VfxToyJuego.AJUSTE, false)
	Hechizo.HAZ_CORTO = false
	_apagado()
	HechizoVivo.HAZ_HEREDA_GLIFOS = true
	_angulos()
	await _no_rebota()
	_una_vez_y_tres_tramos()
	_mantenido()
	print("(reglas: %.1f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	_desmontar()
	Terreno3D.alturas.clear()
	await _nivel()
	HechizoVivo.HAZ_HEREDA_GLIFOS = antes[0]
	Hechizo.HAZ_CORTO = antes[1]
	print("(total: %.1f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))


# --- suelo de mentira -----------------------------------------------------------------------------------------------

func _desmontar() -> void:
	for n in [_l, _m, _jug]:
		if n != null and is_instance_valid(n):
			n.free()
	_l = null


## Sala de 20×20 con borde; `bloques`: casillas sólidas de más.
func _montar(bloques: Array = []) -> void:
	_desmontar()
	Terreno3D.alturas.clear()
	Terreno3D.conductores.clear()
	Terreno3D.plataformas_tierra.clear()
	var filas: PackedStringArray = []
	for y in range(LADO):
		var f: String = ""
		for x in range(LADO):
			f += "#" if (x == 0 or y == 0 or x == LADO - 1 or y == LADO - 1 or bloques.has(Vector2i(x, y))) else "."
		filas.append(f)
	_m = MundoFalso.new()
	_m._mapa = filas
	root.add_child(_m)
	Lanzador3D.configurar(_m)
	for y in range(LADO):
		for x in range(LADO):
			if filas[y][x] == "#":
				_m._bloqueadas[Vector2i(x, y)] = true
	_jug = JugadorFalso.new()
	root.add_child(_jug)
	_jug.position = Lanzador3D.centro_de(Vector2i(2, 2), Terreno3D.y_pies(Vector2i(2, 2)))
	_l = Lanzador3D.new()
	_l.mundo = _m
	_l.jugador = _jug
	root.add_child(_l)
	_l.set_process(false)
	_l.set_physics_process(false)
	_vol.clear()
	_l.hechizo_v2.connect(func(_estado: String, _el: String, vol: Dictionary, _o: Vector3, _d: Vector3, _p: Dictionary) -> void: _vol.append(vol))


func _receptor(c: Vector2i) -> Receptor:
	var r := Receptor.new()
	r.add_to_group("reactivo3d")
	_m.add_child(r)
	r.position = Lanzador3D.centro_de(c, Terreno3D.y_pies(c))
	return r


func _con_cuerpo(o: Area3D) -> void:
	o.collision_mask = 0
	o.collision_layer = Lanzador3D.CAPA_REACTIVO
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(1.0, 3.0, 1.0) * Terreno3D.casilla
	forma.shape = caja
	forma.position = Vector3(0.0, 1.0, 0.0)
	o.add_child(forma)


func _enemigo(c: Vector2i) -> Combate3D:
	var modelo := Pj3D.new()
	modelo.position = Lanzador3D.centro_de(c, Terreno3D.y_pies(c))
	_m.add_child(modelo)
	var e: Combate3D = Combate3D.equipar(modelo, _m, _jug, _l)
	e.set_physics_process(false)
	e.altura = 0.85
	e.congelado = 99.0
	e.vida_max = 1000.0
	e.health = 1000.0
	return e


func _origen(c: Vector2i) -> Vector3:
	return Lanzador3D.centro_de(c, Terreno3D.y_pies(c) + 0.8)


func _datos(elemento: String, sellos: Array) -> Dictionary:
	var runa: RuneData = load("res://nucleo/%s_rune.tres" % elemento) as RuneData
	var calidades: Array = []
	for i in range(sellos.size()):
		calidades.append(1.0)
	var d: Dictionary = Lanzador3D.receta_de_ficha({"element": Runes.Type.NONE, "element_q": 1.0, "components": [{"direction": Vector2.RIGHT, "sigils": sellos, "quality": calidades}]}, runa)
	d["indice"] = 0
	return d


func _hechizo(elemento: String, rebotes: int) -> Hechizo:
	var sellos: Array = ["linea_x"]
	for i in range(rebotes):
		sellos.append("rebote")
	return _l.hechizo_de(_datos(elemento, sellos))


## Lanza de verdad y devuelve los dibujos que salen (uno por tramo).
func _tirar(elemento: String, rebotes: int, c: Vector2i, dir: Vector3) -> Array:
	_vol.clear()
	_l.lanzar_hechizo(_hechizo(elemento, rebotes), _origen(c), dir.normalized())
	return _vol.duplicate()


func _camino(elemento: String, rebotes: int, c: Vector2i, dir: Vector3) -> PackedVector3Array:
	var res: Dictionary = HechizoVivo.prever(_hechizo(elemento, rebotes), _l, _origen(c), dir.normalized())
	var caminos: Array = res["caminos"]
	return caminos[0] if not caminos.is_empty() else PackedVector3Array()


func _plano(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func _apagado() -> void:
	for caso in [["pared", Vector3(-2, 0, -1)], ["aire", Vector3(1, 0, 0)]]:
		var res: Array = []
		for reb in [0, 1]:
			_montar()
			var e: Combate3D = _enemigo(Vector2i(2, 8))
			var v: Array = _tirar("fire", reb, Vector2i(3, 8), caso[1])
			res.append([v.size(), v[0]["haz"]["desde"], v[0]["haz"]["hasta"], v[0]["celdas"], v[0]["haz"].has("tramo"), e.health, _camino("fire", reb, Vector2i(3, 8), caso[1])])
		_ok("b apagado, %s: Haz + Rebote es igual que Haz" % caso[0], res[0] == res[1] and res[1][0] == 1 and not res[1][4], str(res[1][3]))


func _angulos() -> void:
	var casos: Array = [["pared norte", Vector2i(5, 3), Vector3(1, 0, -1), Vector2(1, -1)], ["pared oeste", Vector2i(3, 8), Vector3(-2, 0, -1), Vector2(-1, 1)]]
	for caso in casos:
		_montar()
		var cam: PackedVector3Array = _camino("fire", 1, caso[1], caso[2])
		_ok("c %s: la previsión tiene un codo (%d puntos)" % [caso[0], cam.size()], cam.size() == 3)
		if cam.size() != 3:
			continue
		var entra: Vector2 = (_plano(cam[1]) - _plano(cam[0])).normalized()
		var sale: Vector2 = (_plano(cam[2]) - _plano(cam[1])).normalized()
		var refleja: Vector2 = caso[3]                  # qué componente se invierte
		var espera := Vector2(entra.x, -entra.y) if refleja.y < 0.0 else Vector2(-entra.x, entra.y)
		_ok("c %s: sale con el mismo ángulo" % caso[0], sale.distance_to(espera) < 0.02, "entra %s sale %s" % [entra, sale])
		var largo: float = _plano(cam[2]).distance_to(_plano(cam[1])) / Terreno3D.casilla
		var h: Hechizo = _hechizo("fire", 1)
		_ok("c %s: alcance nuevo entero tras la pared" % caso[0], largo >= h.alcance_haz - 0.15, "%.2f casillas de %.1f" % [largo, h.alcance_haz])
		var v: Array = _tirar("fire", 1, caso[1], caso[2])
		_ok("c %s: el tiro dibuja dos tramos por el mismo camino que la previsión" % caso[0], v.size() == 2 and v[0]["haz"]["desde"].is_equal_approx(cam[0]) and v[0]["haz"]["hasta"].is_equal_approx(cam[1]) \
			and v[1]["haz"]["hasta"].is_equal_approx(cam[2]) and int(v[0]["haz"]["tramo"]) == 0 and int(v[1]["haz"]["tramo"]) == 1)
	_montar()
	var rincon: PackedVector3Array = _camino("fire", 1, Vector2i(3, 3), Vector3(-1, 0, -1))
	_ok("c rincón interior: vuelve por donde vino", rincon.size() == 3 and (_plano(rincon[2]) - _plano(rincon[1])).normalized().distance_to(Vector2(1, 1).normalized()) < 0.02, str(rincon))


func _no_rebota() -> void:
	_montar()
	_ok("d al aire no hay más tramos", _camino("fire", 1, Vector2i(3, 8), Vector3.RIGHT).size() == 2)
	_montar()
	_enemigo(Vector2i(3, 8))
	_ok("d un haz de agua que se corta en un enemigo no rebota", _camino("water", 1, Vector2i(5, 8), Vector3.LEFT).size() == 2)
	_montar([Vector2i(2, 8)])
	_ok("d control: contra un bloque pelado sí rebota", _camino("water", 1, Vector2i(5, 8), Vector3.LEFT).size() == 3)
	_montar([Vector2i(2, 8)])
	var cubo: Receptor = _receptor(Vector2i(2, 8))
	_con_cuerpo(cubo)                  # como el cubo de verdad: un Area en la capa de reactivos, que el trazo del haz toca aunque la casilla sea sólida
	await physics_frame
	await physics_frame
	var rebota: Array = ["flecha", "linea_x"].map(func(forma: String) -> int:
		return int(HechizoVivo.prever(_l.hechizo_de(_datos("water", [forma, "rebote"])), _l, _origen(Vector2i(5, 8)), Vector3.LEFT)["rebotes"]))
	var v: Array = _tirar("water", 1, Vector2i(5, 8), Vector3.LEFT)
	await avanzar(30)
	# 29/12: en el prototipo se paraba; manda «como la flecha» (26/12), y la flecha ahí rebota.
	_ok("d contra un cubo en una casilla sólida rebota como la flecha, y lo golpea una vez", rebota == [1, 1] and v.size() == 2 and cubo.golpes == 1, "rebotes flecha y haz %s, tramos %d, golpes %d" % [str(rebota), v.size(), cubo.golpes])


func _una_vez_y_tres_tramos() -> void:
	var dano: Array = []
	for reb in [0, 1]:
		_montar()
		var e: Combate3D = _enemigo(Vector2i(3, 8))
		var r: Receptor = _receptor(Vector2i(2, 8))
		var v: Array = _tirar("fire", reb, Vector2i(4, 8), Vector3.LEFT)
		dano.append([1000.0 - e.health, r.golpes, v.size()])
	_ok("e ida y vuelta: nadie cobra dos veces (daño y golpes iguales con y sin rebote)", dano[1][2] == 2 and dano[0][0] > 0.0 and is_equal_approx(dano[0][0], dano[1][0]) and dano[0][1] == 1 and dano[1][1] == 1, str(dano))
	_montar([Vector2i(4, 8)])
	var v2: Array = _tirar("fire", 2, Vector2i(3, 8), Vector3.LEFT)
	var cam: PackedVector3Array = _camino("fire", 2, Vector2i(3, 8), Vector3.LEFT)
	_ok("e dos ᚱ: tres tramos, y la previsión con dos codos", v2.size() == 3 and cam.size() == 4, "tramos %d, puntos %d" % [v2.size(), cam.size()])


func _mantenido() -> void:
	var casos: Array = [["fire", "calor"], ["water", "agua"]]
	for caso in casos:
		_montar()
		var r: Receptor = _receptor(Vector2i(4, 5))           # solo lo alcanza el tramo doblado de la pared oeste
		var datos: Dictionary = _datos(caso[0], ["linea_x", "rebote"])
		var h: Hechizo = _l.hechizo_de(datos)
		var dir := Vector3(-2, 0, -1).normalized()
		_l.lanzar_hechizo(h, _origen(Vector2i(3, 8)), dir)
		_l._abrir_ventana_haz(datos, h, _origen(Vector2i(3, 8)), dir, _l._vivo_reciente)
		var antes: float = float(r.get(caso[1]))
		var abre: bool = not _l._haz_sost.is_empty()
		if abre:
			_l.jugador = null
			_l._haz_sost["activo"] = true
			_vol.clear()
			for i in range(int(round(1.0 / DT))):
				_l._avanzar_haz_sostenido(DT)
			_l._terminar_haz_sostenido("suelta")
			_l.jugador = _jug
		_ok("f mantenido 1 s: el %s llega por el tramo doblado (y el golpe, una vez)" % caso[1], abre and float(r.get(caso[1])) - antes > 0.7 and r.golpes == 1,
			"%.2f s, golpes %d, dibujos %d" % [float(r.get(caso[1])) - antes, r.golpes, _vol.size()])


# --- el nivel ---------------------------------------------------------------------------------------------------------

func _suelo(c: Vector2i) -> bool:
	return Terreno3D.en_mapa(c) and not Terreno3D.es_agua(c) and not Lanzador3D.celda_solida(c, 0)


func _pieza(c: Vector2i) -> Node3D:
	for n in get_nodes_in_group("reactivo3d"):
		var o := n as Node3D
		if o != null and Terreno3D.celda_de(o.global_position) == c:
			return o
	return null


## Desde qué casillas de suelo de las filas de la zona llega el haz a `obj` (previsión). Devuelve {casillas: [...], tiro: [casilla, origen, dir] o []}.
func _desde(obj: Node, elemento: String, rebotes: int, filas: Vector2i, paso_g: float, primero_basta: bool = false) -> Dictionary:
	var casillas: Array = []
	var tiro: Array = []
	var h: Hechizo = _hechizo_nivel(elemento, rebotes)
	var cas: float = Terreno3D.casilla
	for y in range(filas.x, filas.y + 1):
		for x in range(1, 18):
			var c := Vector2i(x, y)
			# Las que quedan más lejos que todos los tramos juntos (y una casilla de margen) no pueden llegar.
			if not _suelo(c) or Vector2(c - Terreno3D.celda_de((obj as Node3D).global_position)).length() > float(rebotes + 1) * h.alcance_haz + 1.5:
				continue
			var llega: bool = false
			for off in [Vector2.ZERO, Vector2(-0.3, -0.3), Vector2(0.3, -0.3), Vector2(-0.3, 0.3), Vector2(0.3, 0.3)]:
				if llega:
					break
				var o: Vector3 = _origen(c) + Vector3(off.x * cas, 0.0, off.y * cas)
				var g: float = 0.0
				while g < 360.0:
					var d := Vector3(cos(deg_to_rad(g)), 0.0, sin(deg_to_rad(g)))
					var res: Dictionary = HechizoVivo.prever(h, lanzador, o, d)
					if (res["golpes"] as Array).any(func(x: Dictionary) -> bool: return x["obj"] == obj):
						llega = true
						if tiro.is_empty() or off == Vector2.ZERO:
							tiro = [c, o, d]
						break
					g += paso_g
			if llega:
				casillas.append(c)
				if primero_basta:
					return {"casillas": casillas, "tiro": tiro}
	return {"casillas": casillas, "tiro": tiro}


func _hechizo_nivel(elemento: String, rebotes: int) -> Hechizo:
	var sellos: Array = ["linea_x"]
	for i in range(rebotes):
		sellos.append("rebote")
	return lanzador.hechizo_de(_datos(elemento, sellos))


func _nivel() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA, true)
	if lanzador == null:
		return
	lanzador.tinta = null
	await physics_frame
	var mandos: Node = root.find_child("HazRebote", true, false)
	_ok("g el nivel tiene el nodo de los mandos", mandos != null)
	if mandos == null:
		return
	# 29/12: Alt+F10 pasa por los tres largos; se entra con el de 2 y las zonas se miden con el de 4, para el que están hechas.
	var alt := InputEventKey.new()
	alt.keycode = KEY_F10
	alt.alt_pressed = true
	alt.pressed = true
	var largos: Array = []
	for i in range(4):
		largos.append(_hechizo_nivel("fire", 1).alcance_haz)
		if i < 3:
			mandos._input(alt)
	_ok("g el haz rebota, se entra con 2 casillas y Alt+F10 da 3, 4 y otra vez 2", HechizoVivo.HAZ_HEREDA_GLIFOS and largos == [2.0, 3.0, 4.0, 2.0], str(largos))
	mandos.poner(2)
	_ok("g con 4 casillas es el haz de antes", not Hechizo.HAZ_CORTO and is_equal_approx(Hechizo.HAZ_CORTO_FACTOR, 0.5))
	var b1: Node3D = _pieza(Z1_BRASERO)
	var cubo: Node3D = null
	for n in get_nodes_in_group("plato_peso"):
		if String(n.get("tipo")) == "cubo":
			cubo = n
	var b3: Node3D = _pieza(Z3_BRASERO)
	_ok("g están el brasero de la zona 1, el cubo y el brasero de la zona 3", b1 != null and cubo != null and b3 != null,
		"" if b1 != null and cubo != null and b3 != null else str(get_nodes_in_group("reactivo3d").map(func(n: Node) -> String: return "%s %s" % [n.get("tipo"), Terreno3D.celda_de((n as Node3D).global_position)])))
	if b1 == null or cubo == null or b3 == null:
		return

	var recto: Dictionary = _desde(b1, "fire", 0, Z1_FILAS, 4.0)
	_ok("h zona 1: ningún haz recto llega al brasero", (recto["casillas"] as Array).is_empty(), str(recto["casillas"]))
	var doblado: Dictionary = _desde(b1, "fire", 1, Z1_FILAS, 4.0, true)
	_ok("h zona 1: con Rebote sí hay tiro", not (doblado["tiro"] as Array).is_empty(), str(doblado["casillas"]))
	if not (doblado["tiro"] as Array).is_empty():
		var t: Array = doblado["tiro"]
		colocar_jugador(t[0])
		lanzador.lanzar_hechizo(_hechizo_nivel("fire", 1), t[1], t[2])
		await avanzar(20)
		_ok("h zona 1: el brasero queda encendido", bool(b1.get("is_lit")), "desde %s dir %s" % [t[0], t[2]])

	var recto3: Dictionary = _desde(b3, "fire", 0, Z3_FILAS, 4.0)
	var uno3: Dictionary = _desde(b3, "fire", 1, Z3_FILAS, 4.0)
	_ok("i zona 3: ni el haz recto ni con un Rebote llegan al brasero", (recto3["casillas"] as Array).is_empty() and (uno3["casillas"] as Array).is_empty(), "recto %s · uno %s" % [recto3["casillas"], uno3["casillas"]])
	var dos3: Dictionary = _desde(b3, "fire", 2, Z3_FILAS, 1.0, true)
	_ok("i zona 3: con dos Rebotes sí hay tiro", not (dos3["tiro"] as Array).is_empty(), str(dos3["casillas"]))

	var recto2: Dictionary = _desde(cubo, "water", 0, Z2_FILAS, 3.0)
	_ok("j zona 2: ningún haz recto llega al cubo", (recto2["casillas"] as Array).is_empty(), "%d casillas: %s" % [(recto2["casillas"] as Array).size(), recto2["casillas"]])
	var doblado2: Dictionary = _desde(cubo, "water", 1, Z2_FILAS, 3.0)
	var cs: Array = doblado2["casillas"]
	_ok("j zona 2: con Rebote sí llega al cubo", not cs.is_empty(), "%d casillas: %s" % [cs.size(), cs])
	if cs.is_empty():
		return
	# El tiro de la prueba: desde una casilla que NO tenga tiro recto.
	var tiro: Array = []
	for c in cs:
		if not (recto2["casillas"] as Array).has(c):
			var uno: Dictionary = _desde_casilla(cubo, "water", 1, c)
			if not uno.is_empty():
				tiro = [c, uno["o"], uno["d"]]
				break
	if tiro.is_empty():
		_ok("j zona 2: hay una casilla que solo llega con Rebote", false)
		return
	colocar_jugador(tiro[0])
	var datos: Dictionary = _datos("water", ["linea_x", "rebote"])
	var h: Hechizo = lanzador.hechizo_de(datos)
	lanzador.set_process(false)
	lanzador.set_physics_process(false)
	lanzador.lanzar_hechizo(h, tiro[1], tiro[2])
	lanzador._abrir_ventana_haz(datos, h, tiro[1], tiro[2], lanzador._vivo_reciente)
	var del_golpe: float = float(cubo.get("nivel_agua"))
	var sostenido: float = 0.0
	if not lanzador._haz_sost.is_empty():
		var pj: Jugador3D = lanzador.jugador
		lanzador.jugador = null
		lanzador._haz_sost["activo"] = true
		while not lanzador._haz_sost.is_empty() and float(cubo.get("nivel_agua")) < 0.999 and sostenido < 4.0:
			lanzador._avanzar_haz_sostenido(DT)
			sostenido += DT
		lanzador._terminar_haz_sostenido("suelta")
		lanzador.jugador = pj
	_ok("j zona 2: el haz de agua mantenido llena el cubo", float(cubo.get("nivel_agua")) >= 0.999,
		"desde %s dir %s: el golpe deja %.2f y se llena tras %.2f s mantenido (nivel %.2f)" % [tiro[0], tiro[2], del_golpe, sostenido, float(cubo.get("nivel_agua"))])


func _desde_casilla(obj: Node, elemento: String, rebotes: int, c: Vector2i) -> Dictionary:
	var h: Hechizo = _hechizo_nivel(elemento, rebotes)
	var g: float = 0.0
	while g < 360.0:
		var d := Vector3(cos(deg_to_rad(g)), 0.0, sin(deg_to_rad(g)))
		if (HechizoVivo.prever(h, lanzador, _origen(c), d)["golpes"] as Array).any(func(x: Dictionary) -> bool: return x["obj"] == obj):
			return {"o": _origen(c), "d": d}
		g += 2.0
	return {}
