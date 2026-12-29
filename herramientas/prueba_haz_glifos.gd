extends SceneTree
## 26/12/2026 (Pablo: «los hechizos deben adquirir las propiedades de los glifos que le pongas; las formas deben ser procedurales»): EL HAZ HEREDA LOS GLIFOS.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_haz_glifos.gd
## Rebote, buscar y repetición le hacen al haz lo mismo que a la flecha, sin recetas de «haz + algo», y se combinan entre sí, con la previsión y con el haz sostenido.

class MundoFalso extends Node3D:
	var _lado: int = 20
	var _helada: Dictionary = {}
	var _bloqueadas: Dictionary = {}
	var _mapa: PackedStringArray = []
	var marcas: Array = []                       ## [elemento, celda] de cada _al_impactar
	func _letra(c: Vector2i) -> String:
		return String(_mapa[c.y][c.x])
	func _al_impactar(elemento: String, punto: Vector3) -> void:
		marcas.append([elemento, Terreno3D.celda_de(punto)])

class ReactivoFalso extends Node3D:
	var golpes: int = 0
	var dirs: Array = []
	var apagado: bool = true
	func on_spell_hit(_rune: RuneData, dir: Vector3 = Vector3.ZERO) -> void:
		golpes += 1
		dirs.append(dir)
		apagado = false
	func reaccion_a(_rune: RuneData, _h: Hechizo = null) -> String:
		return "enciende" if apagado else ""

class JugadorFalso extends Jugador3D:
	pass

const LADO: int = 20
const RUNAS: Dictionary = {"fuego": "fire", "agua": "water", "tierra": "earth", "viento": "wind", "rayo": "lightning"}

var _fallos: int = 0
var _m: MundoFalso = null
var _l: Lanzador3D = null
var _jug: JugadorFalso = null
var _volumenes: Array = []
var _runas: Dictionary = {}


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _initialize() -> void:
	ProjectSettings.set_setting(VfxToyJuego.AJUSTE, false)
	await process_frame
	for e in RUNAS:
		_runas[e] = load("res://nucleo/%s_rune.tres" % RUNAS[e]) as RuneData
	await _rebote()
	await _como_la_flecha()
	await _buscar()
	await _copias()
	await _juntos()
	await _sostenido()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _montar() -> void:
	for n in [_l, _m, _jug]:
		if n != null and is_instance_valid(n):
			n.free()
	Terreno3D.alturas.clear()
	Terreno3D.conductores.clear()
	Terreno3D.plataformas_tierra.clear()          # el puente de tierra (ᛝ + ᛁ) de un caso no se queda para el siguiente
	var filas: PackedStringArray = []
	for y in range(LADO):
		var f: String = ""
		for x in range(LADO):
			f += "#" if (x == 0 or y == 0 or x == LADO - 1 or y == LADO - 1) else "."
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
	_volumenes.clear()
	_l.hechizo_v2.connect(func(estado: String, el: String, vol: Dictionary, _o: Vector3, _d: Vector3, _p: Dictionary) -> void: _volumenes.append([estado, el, vol]))


func _origen(c: Vector2i) -> Vector3:
	return Lanzador3D.centro_de(c, Terreno3D.y_pies(c) + 0.8)


func _hz(glifos: Dictionary, el: String = "fuego") -> Hechizo:
	return Hechizo.construir(_runas[el], glifos)


func _lanzar(h: Hechizo, c: Vector2i, dir: Vector3, estado: Dictionary = {}) -> HechizoVivo:
	_volumenes.clear()
	return HechizoVivo.crear(h, _origen(c), dir.normalized(), _l, null, {}, true, 0, estado)


func _tramos() -> int:
	return _volumenes.filter(func(v: Array) -> bool: return (v[2] as Dictionary).has("haz")).size()


func _pieza(c: Vector2i, brasero: bool = false) -> ReactivoFalso:
	var r := ReactivoFalso.new()
	r.add_to_group("reactivo3d")
	if brasero:
		r.add_to_group(Reactivo3D.GRUPO_BRASERO)
	_m.add_child(r)
	r.global_position = Lanzador3D.centro_de(c, Terreno3D.y_pies(c))
	return r


## La pared de arriba está en y = 0. Desde (5,2) en diagonal el haz la toca y baja al otro lado del muro.
func _rebote() -> void:
	for el in RUNAS:
		_montar()
		for y in range(3, 6):
			_m._bloqueadas[Vector2i(7, y)] = true                    # el muro que corta el tiro
		await physics_frame
		var lejos := [_pieza(Vector2i(8, 2)), _pieza(Vector2i(9, 3))]
		_lanzar(_hz({"linea_x": 1}, el), Vector2i(5, 2), Vector3(1, 0, -1))
		_ok("1 %s: sin rebote, un tramo y no llega" % el, _tramos() == 1 and lejos.all(func(r: ReactivoFalso) -> bool: return r.golpes == 0), "%d tramos" % _tramos())
		_lanzar(_hz({"linea_x": 1, "rebote": 1}, el), Vector2i(5, 2), Vector3(1, 0, -1))
		_ok("1 %s: con rebote, dos tramos y toca UNA vez a los dos de detrás del muro" % el, _tramos() == 2 and lejos.all(func(r: ReactivoFalso) -> bool: return r.golpes == 1),
			"%d tramos, golpes %s" % [_tramos(), str(lejos.map(func(r: ReactivoFalso) -> int: return r.golpes))])
		_ok("1 %s: el golpe llega con la dirección del tramo reflejado" % el, not lejos[0].dirs.is_empty() and lejos[0].dirs[0].x > 0.5 and lejos[0].dirs[0].z > 0.5, str(lejos[0].dirs))
	_montar()
	await physics_frame
	for n in [1, 2, 3]:
		var v := _lanzar(_hz({"linea_x": 1, "rebote": n}), Vector2i(2, 1), Vector3(0.2, 0, -1))
		_ok("1 con %d de rebote, ni uno más" % n, _tramos() <= n + 1 and v.rebotes_vistos.size() <= n, "%d tramos" % _tramos())
	_lanzar(_hz({"linea_x": 1, "rebote": 3}), Vector2i(10, 10), Vector3.RIGHT)
	_ok("1 sin pared delante no hay rebote", _tramos() == 1)


## El haz y la flecha, con el mismo rebote y desde el mismo sitio, doblan por el mismo punto y salen con el mismo rumbo.
func _como_la_flecha() -> void:
	_montar()
	await physics_frame
	var iguales: int = 0
	var casos: int = 0
	var malos: Array = []
	for grados in range(2, 360, 4):
		var dir := Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(float(grados)))
		var o := _origen(Vector2i(2, 2)) + Vector3(0.13, 0, 0.21)
		var rf: Dictionary = HechizoVivo.prever(_hz({"flecha": 1, "rebote": 1}), _l, o, dir)
		var rh: Dictionary = HechizoVivo.prever(_hz({"linea_x": 1, "rebote": 1}), _l, o, dir)
		if int(rh["rebotes"]) == 0 or int(rf["rebotes"]) == 0:
			continue
		var qf: Vector3 = _quiebre(rf["caminos"][0])
		if maxf(qf.x, qf.z) < Terreno3D.casilla * 1.15:
			continue                                                # a un palmo del rincón de la sala la flecha dobla según dónde caiga su paso: ahí no hay una respuesta que comparar
		casos += 1
		var qh: Vector3 = (rh["caminos"][0] as PackedVector3Array)[1]
		var fin_f: Vector3 = _rumbo_final(rf["caminos"][0])
		var fin_h: Vector3 = _rumbo_final(rh["caminos"][0])
		if Vector2(qf.x - qh.x, qf.z - qh.z).length() < 0.25 and fin_f.dot(fin_h) > 0.98:
			iguales += 1
		else:
			malos.append("%d°: %s / %s" % [grados, str(rf["caminos"][0]), str(rh["caminos"][0])])
	_ok("2 el haz rebota como la flecha", casos >= 10 and iguales == casos, "%d de %d  %s" % [iguales, casos, str(malos)])


func _rumbo_final(c: PackedVector3Array) -> Vector3:
	var a: Vector3 = c[-1] - c[-2]
	return Vector3(a.x, 0, a.z).normalized()


## El punto donde la polilínea cambia de rumbo.
func _quiebre(c: PackedVector3Array) -> Vector3:
	for i in range(1, c.size() - 1):
		var a := Vector3(c[i].x - c[i - 1].x, 0, c[i].z - c[i - 1].z).normalized()
		var b := Vector3(c[i + 1].x - c[i].x, 0, c[i + 1].z - c[i].z).normalized()
		if a.dot(b) < 0.99:
			return c[i]
	return c[0]


func _buscar() -> void:
	_montar()
	await physics_frame
	var lado := _pieza(Vector2i(8, 9), true)
	_lanzar(_hz({"linea_x": 1}), Vector2i(5, 8), Vector3.RIGHT)
	_ok("3 sin buscar, el haz pasa de largo", lado.golpes == 0)
	_lanzar(_hz({"linea_x": 1, "buscar": 1}), Vector2i(5, 8), Vector3.RIGHT)
	_ok("3 con buscar, se orienta al brasero apagado del cono", lado.golpes == 1)
	_montar()
	await physics_frame
	var detras := _pieza(Vector2i(3, 8), true)
	_lanzar(_hz({"linea_x": 1, "buscar": 1}), Vector2i(5, 8), Vector3.RIGHT)
	_ok("3 lo que queda detrás no lo atrae", detras.golpes == 0)
	var agua := _hz({"linea_x": 1, "buscar": 1}, "agua")
	detras.global_position = Lanzador3D.centro_de(Vector2i(8, 9), 0.0)
	detras.apagado = false
	_lanzar(agua, Vector2i(5, 8), Vector3.RIGHT)
	_ok("3 un brasero que no va a encender no lo atrae", detras.golpes == 0)


func _copias() -> void:
	_montar()
	await physics_frame
	_lanzar(_hz({"linea_x": 1, "repeticion": 2}), Vector2i(5, 8), Vector3.RIGHT)
	var h := _hz({"linea_x": 1, "repeticion": 2})
	_ok("4 con repetición sale un haz por copia, en abanico", _tramos() == h.copias and h.copias > 1, "%d haces, %d copias" % [_tramos(), h.copias])
	var hastas: Array = _volumenes.map(func(v: Array) -> Vector3: return v[2]["haz"]["hasta"])
	_ok("4 y cada uno a su lado", absf(hastas[0].z - hastas[-1].z) > 0.5, str(hastas))
	var r: Dictionary = HechizoVivo.prever(h, _l, _origen(Vector2i(5, 8)), Vector3.RIGHT)
	_ok("4 la previsión dibuja los mismos", (r["caminos"] as Array).size() == h.copias, str((r["caminos"] as Array).size()))
	await _libro()


## 29/12/2026 (MS-1110): el esquema del libro pinta las casillas que el haz toca de verdad, con todos los haces del abanico.
func _libro() -> void:
	const CASILLAS = preload("res://presentacion/ui/casillas_hechizo.gd")
	var c0 := Vector2i(3, 9)
	for el in RUNAS:
		for glifos in [{"linea_x": 1}, {"linea_x": 1, "repeticion": 1}, {"linea_x": 1, "repeticion": 2}, {"linea_x": 2, "repeticion": 1}, {"linea_x": 2, "repeticion": 2}]:
			_montar()
			await physics_frame
			var h := _hz(glifos, el)
			var nombre: String = "4 libro · %s %s" % [el, str(glifos)]
			if not h.haz:
				print("SIN COMPARAR %s: no es un haz (rama %s)" % [nombre, CASILLAS.rama_de(h)])
				continue
			var juego: Dictionary = {}
			for c in _lanzar(h, c0, Vector3.RIGHT)._celdas_volumen:
				juego[(c as Vector2i) - c0] = true
			var libro: Dictionary = CASILLAS.calcular(h)["golpe"]
			_ok(nombre, not juego.is_empty() and libro.size() == juego.size() and libro.has_all(juego.keys()), "%d copias · libro %s · juego %s" % [h.copias, str(libro.keys()), str(juego.keys())])
	var uno: Dictionary = CASILLAS.calcular(_hz({"linea_x": 1, "repeticion": 2, "raido": 1}))
	var filas: Dictionary = {}
	for c in uno["onda"]:
		filas[(c as Vector2i).y] = true
	_ok("4 libro · la onda del Pulso sale de la punta de cada haz", filas.size() > 3, str((uno["onda"] as Dictionary).keys()))
	HechizoVivo.HAZ_HEREDA_GLIFOS = false
	var recto: Dictionary = CASILLAS.calcular(_hz({"linea_x": 1, "repeticion": 2}))["golpe"]
	HechizoVivo.HAZ_HEREDA_GLIFOS = true
	_ok("4 libro · con el interruptor apagado, un solo haz", recto.keys().all(func(c: Vector2i) -> bool: return c.y == 0), str(recto.keys()))


func _juntos() -> void:
	_montar()
	for y in range(3, 6):
		_m._bloqueadas[Vector2i(7, y)] = true
	await physics_frame
	var b := _pieza(Vector2i(10, 2), true)                          # fuera de la recta reflejada
	_lanzar(_hz({"linea_x": 1, "rebote": 1}), Vector2i(5, 2), Vector3(1, 0, -1))
	_ok("5 solo con rebote no lo alcanza", b.golpes == 0)
	_lanzar(_hz({"linea_x": 1, "rebote": 1, "buscar": 1}), Vector2i(5, 2), Vector3(1, 0, -1))
	_ok("5 rebote y buscar: el tramo que sale de la pared es el que se orienta", b.golpes == 1 and _tramos() == 2, "golpes %d, tramos %d" % [b.golpes, _tramos()])
	var r: Dictionary = HechizoVivo.prever(_hz({"linea_x": 1, "rebote": 1}), _l, _origen(Vector2i(5, 2)), Vector3(1, 0, -1).normalized())
	_ok("5 la previsión dobla en la pared", (r["caminos"][0] as PackedVector3Array).size() == 3 and int(r["rebotes"]) == 1)
	HechizoVivo.HAZ_HEREDA_GLIFOS = false
	_lanzar(_hz({"linea_x": 1, "rebote": 1, "repeticion": 1}), Vector2i(5, 2), Vector3(1, 0, -1))
	_ok("5 con el interruptor apagado, el haz recto de antes", _tramos() == 1)
	HechizoVivo.HAZ_HEREDA_GLIFOS = true


## Un paso del haz sostenido vuelve a recorrer la cadena entera, sin golpear dos veces.
func _sostenido() -> void:
	_montar()
	for y in range(3, 6):
		_m._bloqueadas[Vector2i(7, y)] = true
	await physics_frame
	var lejos := _pieza(Vector2i(9, 3))
	var h := _hz({"linea_x": 1, "rebote": 1}, "tierra")
	var v := _lanzar(h, Vector2i(5, 2), Vector3(1, 0, -1))
	var res: Dictionary = v.haz_resultado
	_ok("6 el resultado suma los dos tramos", (res["tocados"] as Dictionary).has(lejos.get_instance_id()) and float(res["largo_cas"]) > h.alcance_haz, str(res["largo_cas"]))
	_ok("6 y recuerda hacia dónde iba el tramo que tocó", (res["rumbos"][lejos.get_instance_id()] as Vector3).z > 0.5, str(res["rumbos"]))
	var estado := {"tocados": res["tocados"], "celdas": res["celdas"], "rumbos": res["rumbos"], "vida": 0.4}
	_lanzar(h, Vector2i(5, 2), Vector3(1, 0, -1), estado)
	_ok("6 el paso sostenido también rebota y no repite el golpe", _tramos() == 2 and lejos.golpes == 1, "tramos %d, golpes %d" % [_tramos(), lejos.golpes])
