extends SceneTree
## Prueba del CORTE DEL HAZ EN EL ESCUDO (27/12, Pablo: «el chorro lo para el escudo»): los haces que atraviesan enemigos se cortan en el primer goblin cuyo escudo les da de frente.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_haz_corte_escudo.gd
## Tres goblins en fila (Combate3D de verdad, quietos); el SEGUNDO lleva escudo (`Escudo3D.equipar`). Sin ventana.

class MundoFalso extends Node3D:
	var estilo := ""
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

const LADO: int = 20
const SALIDA: Vector2i = Vector2i(3, 8)
const ELEMENTOS: Dictionary = {"fuego": "fire", "agua": "water", "tierra": "earth", "viento": "wind", "rayo": "lightning"}
const DE_FRENTE := Vector3(-1.0, 0.0, 0.0)
const DE_ESPALDA := Vector3(1.0, 0.0, 0.0)
const DE_COSTADO := Vector3(0.0, 0.0, 1.0)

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
	for e in ELEMENTOS:
		_runas[e] = load("res://nucleo/%s_rune.tres" % ELEMENTOS[e]) as RuneData
	_ok("0 el interruptor viene encendido", HechizoVivo.HAZ_CORTA_EN_ESCUDO)
	for estilo in ["", "bosque"]:
		for el in ["fuego", "viento", "tierra"]:
			_de_frente(el, estilo)
			_sin_corte(el, estilo, DE_ESPALDA, "por la espalda")
			_sin_corte(el, estilo, DE_COSTADO, "de costado")
		_sostenido(estilo)
	_prevision()
	_trampa()
	_apagado()
	_sin_cambios()
	_con_rebote()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _montar(estilo: String = "") -> void:
	for n in [_l, _m, _jug]:
		if n != null and is_instance_valid(n):
			n.free()
	Terreno3D.alturas.clear()
	Terreno3D.conductores.clear()
	Terreno3D.plataformas_tierra.clear()
	var filas: PackedStringArray = []
	for y in range(LADO):
		var f: String = ""
		for x in range(LADO):
			f += "#" if (x == 0 or y == 0 or x == LADO - 1 or y == LADO - 1) else "."
		filas.append(f)
	_m = MundoFalso.new()
	_m._mapa = filas
	_m.estilo = estilo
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


func _origen() -> Vector3:
	return Lanzador3D.centro_de(SALIDA, Terreno3D.y_pies(SALIDA) + 0.8)


func _enemigo(c: Vector2i) -> Combate3D:
	var modelo := Pj3D.new()
	modelo.position = Lanzador3D.centro_de(c, Terreno3D.y_pies(c))
	_m.add_child(modelo)
	var e: Combate3D = Combate3D.equipar(modelo, _m, _jug, _l)
	e.set_physics_process(false)
	e.altura = 0.85
	e.congelado = 99.0
	e.health = 100000.0
	e.vida_max = 100000.0
	return e


## Tres en fila; el segundo con escudo mirando hacia `mirada`.
func _fila(mirada: Vector3 = DE_FRENTE) -> Array:
	var e1: Combate3D = _enemigo(Vector2i(4, 8))
	var e2: Combate3D = _enemigo(Vector2i(5, 8))
	var e3: Combate3D = _enemigo(Vector2i(6, 8))
	e2.mirada = mirada
	Escudo3D.equipar(e2, false)
	return [e1, e2, e3]


func _hz(el: String) -> Hechizo:
	return Hechizo.construir(_runas[el], {"linea_x": 5})


func _lanzar(h: Hechizo, estado: Dictionary = {}) -> HechizoVivo:
	_volumenes.clear()
	return HechizoVivo.crear(h, _origen(), Vector3.RIGHT, _l, null, {}, false, 0, estado)


func _vol() -> Dictionary:
	return _volumenes[0][2] if not _volumenes.is_empty() else {}


func _punta_x() -> float:
	return (_vol()["haz"]["hasta"] as Vector3).x if _vol().has("haz") else -1.0


func _cortes() -> Array:
	return (_vol()["haz"]["choques"] as Array).filter(func(c: Dictionary) -> bool: return bool(c.get("corte", false))) if _vol().has("haz") else []


func _x_max_celdas() -> int:
	var x: int = -1
	for c in _vol().get("celdas", []):
		x = maxi(x, (c as Vector2i).x)
	return x


func _x_de(c: Vector2i) -> float:
	return Lanzador3D.centro_de(c, 0.0).x


func _tocado(v: HechizoVivo, e: Combate3D) -> bool:
	return (v.haz_resultado.get("tocados", {}) as Dictionary).has(e.get_instance_id())


## ¿Le llegó algo? Daño (fuego, tierra) o empujón (viento, tierra).
func _afectado(e: Combate3D) -> bool:
	return e.health < 100000.0 or (e.get("_empuje") as Vector3).length() > 0.05


func _de_frente(el: String, estilo: String) -> void:
	_montar(estilo)
	var f: Array = _fila()
	var escudo: Escudo3D = f[1].escudo
	var cara_x: float = escudo.global_position.x
	var v: HechizoVivo = _lanzar(_hz(el))
	var caso: String = "1 %s %s de frente:" % [el, estilo if estilo != "" else "liso"]
	_ok(caso + " el de delante recibe", _tocado(v, f[0]) and _afectado(f[0]))
	_ok(caso + " el del escudo lo para en el escudo", escudo.bloqueos >= 1 and f[1].health == 100000.0, "bloqueos %d" % escudo.bloqueos)
	_ok(caso + " el de detrás ni recibe ni queda marcado", not _tocado(v, f[2]) and not _afectado(f[2]) and (v.haz_resultado["tapados"] as Dictionary).has(f[2].get_instance_id()))
	var cortes: Array = _cortes()
	_ok(caso + " el dibujo acaba en la cara del escudo", absf(_punta_x() - cara_x) < 0.08 and cortes.size() == 1 and absf((cortes[0].punto as Vector3).x - cara_x) < 0.08,
		"punta %.2f, escudo %.2f, centro %.2f" % [_punta_x(), cara_x, _x_de(Vector2i(5, 8))])
	_ok(caso + " ninguna casilla detrás del que lleva el escudo", _x_max_celdas() <= 5, "x máx %d" % _x_max_celdas())
	var tras: Array = (_vol()["haz"]["choques"] as Array).filter(func(c: Dictionary) -> bool: return (c.punto as Vector3).x > cara_x + 0.1)
	_ok(caso + " ningún choque detrás del escudo", tras.is_empty(), str(tras))
	if f[1].has_method("calentar"):
		_ok(caso + " (calentar) no se apunta calor al de detrás", not v.receptores_calor.has(f[2].get_instance_id()))


func _sin_corte(el: String, estilo: String, mirada: Vector3, nombre: String) -> void:
	_montar(estilo)
	var f: Array = _fila(mirada)
	var v: HechizoVivo = _lanzar(_hz(el))
	var caso: String = "2 %s %s %s:" % [el, estilo if estilo != "" else "liso", nombre]
	_ok(caso + " no corta, llega a los tres", _tocado(v, f[0]) and _tocado(v, f[1]) and _tocado(v, f[2]) and _afectado(f[2]) and _cortes().is_empty() and _punta_x() > _x_de(Vector2i(6, 8)), "punta %.2f" % _punta_x())


func _sostenido(estilo: String) -> void:
	_montar(estilo)
	var f: Array = _fila()
	var estado: Dictionary = {"tocados": {}, "celdas": {}, "vida": 0.3}
	var corto_antes: bool = Hechizo.HAZ_CORTO
	Hechizo.HAZ_CORTO = true
	var h: Hechizo = _hz("fuego")
	h.haz_de_jugadora = true
	h.haz_alcance_fijo = 4.0
	var v: HechizoVivo = _lanzar(h, estado)
	var caso: String = "3 sostenido %s:" % (estilo if estilo != "" else "liso")
	_ok(caso + " primer paso: el de detrás no queda marcado", _tocado(v, f[0]) and _tocado(v, f[1]) and not _tocado(v, f[2]))
	v = _lanzar(h, estado)
	_ok(caso + " pulsos: dentro el de delante, no el de detrás", v.enemigos_en_haz.has(f[0].get_instance_id()) and not v.enemigos_en_haz.has(f[2].get_instance_id()) and f[2].health == 100000.0, str(v.enemigos_en_haz.size()))
	f[1].escudo._consumir("roto")
	v = _lanzar(h, estado)
	_ok(caso + " cae el escudo: el de detrás empieza a recibir", _tocado(v, f[2]) and _afectado(f[2]) and _cortes().is_empty() and (v.haz_resultado["tapados"] as Dictionary).is_empty())
	v = _lanzar(h, estado)
	_ok(caso + " y entra en los pulsos", v.enemigos_en_haz.has(f[2].get_instance_id()))
	# Al revés: uno que ya cobró y queda tapado cuando el escudo se pone de frente deja de recibir pulsos
	_montar(estilo)
	f = _fila(DE_COSTADO)
	estado = {"tocados": {}, "celdas": {}, "vida": 0.3}
	v = _lanzar(h, estado)
	f[1].mirada = DE_FRENTE
	f[1].escudo._colocar()
	v = _lanzar(h, estado)
	_ok(caso + " el que ya cobró y queda detrás sale de los pulsos", v.enemigos_en_haz.has(f[0].get_instance_id()) and not v.enemigos_en_haz.has(f[2].get_instance_id()))
	Hechizo.HAZ_CORTO = corto_antes


func _prevision() -> void:
	for estilo in ["", "bosque"]:
		for el in ["fuego", "viento", "tierra"]:
			_montar(estilo)
			var f: Array = _fila()
			var cara_x: float = f[1].escudo.global_position.x
			var res: Dictionary = HechizoVivo.prever(_hz(el), _l, _origen(), Vector3.RIGHT)
			var objs: Array = (res["golpes"] as Array).map(func(g: Dictionary) -> Object: return g["obj"])
			var camino: PackedVector3Array = res["caminos"][0]
			_ok("4 previsión %s %s: mismo corte" % [el, estilo if estilo != "" else "liso"], objs.has(f[0]) and objs.has(f[1]) and not objs.has(f[2]) and absf(camino[camino.size() - 1].x - cara_x) < 0.08 and f[1].escudo.bloqueos == 0,
				"punta %.2f, escudo %.2f" % [camino[camino.size() - 1].x, cara_x])


func _trampa() -> void:
	_montar()
	var f: Array = _fila()
	var linaje := HechizoVivo.Linaje.new()
	linaje.ajeno = true
	var v: HechizoVivo = HechizoVivo.crear(_hz("fuego"), _origen(), Vector3.RIGHT, _l, linaje)
	_ok("5 el haz de una trampa también se corta", _tocado(v, f[0]) and not _tocado(v, f[2]) and not _afectado(f[2]))


func _apagado() -> void:
	HechizoVivo.HAZ_CORTA_EN_ESCUDO = false
	for el in ["fuego", "viento", "tierra"]:
		_montar()
		var f: Array = _fila()
		var v: HechizoVivo = _lanzar(_hz(el))
		_ok("6 interruptor en false, %s: como antes (llega a los tres, sin corte)" % el, _tocado(v, f[2]) and _afectado(f[2]) and _cortes().is_empty() and _punta_x() > _x_de(Vector2i(6, 8)) and (v.haz_resultado["tapados"] as Dictionary).is_empty(), "bloqueos %d" % f[1].escudo.bloqueos)
	HechizoVivo.HAZ_CORTA_EN_ESCUDO = true


func _sin_cambios() -> void:
	for el in ["agua", "rayo"]:
		var fotos: Array = []
		for encendido in [false, true]:
			HechizoVivo.HAZ_CORTA_EN_ESCUDO = encendido
			_montar()
			var f: Array = _fila()
			var v: HechizoVivo = _lanzar(_hz(el))
			fotos.append([_punta_x(), _x_max_celdas(), _cortes().size(), f.map(func(e: Combate3D) -> float: return e.health), f.map(func(e: Combate3D) -> bool: return _tocado(v, e)), f[1].escudo.bloqueos])
		_ok("7 %s: igual con y sin el interruptor" % el, str(fotos[0]) == str(fotos[1]), "%s / %s" % [fotos[0], fotos[1]])
	HechizoVivo.HAZ_CORTA_EN_ESCUDO = true


## 27/12/2026, al unir las dos ramas: el haz hereda el rebote (`HechizoVivo.HAZ_HEREDA_GLIFOS`) y cada tramo respeta los escudos. Una pared detrás de la fila devuelve el haz.
func _con_rebote() -> void:
	var h: Hechizo = Hechizo.construir(_runas["fuego"], {"linea_x": 2, "rebote": 1})
	_ok("R el hechizo rebota", h.haz and h.rebotes == 1)
	_montar()
	_m._bloqueadas[Vector2i(7, 8)] = true
	var fila: Array = _fila(DE_FRENTE)
	var v: HechizoVivo = _lanzar(h)
	_ok("R el escudo de frente corta y el haz no rebota en él", _volumenes.size() == 1 and _cortes().size() == 1, "tramos %d" % _volumenes.size())
	_ok("R el de detrás sigue intacto y cuenta como tapado", fila[2].health == 100000.0 and (v.haz_resultado["tapados"] as Dictionary).has(fila[2].get_instance_id()))
	_montar()
	_m._bloqueadas[Vector2i(7, 8)] = true
	fila = _fila(DE_ESPALDA)
	v = _lanzar(h)
	_ok("R por la espalda pasa, da en la pared y vuelve", _volumenes.size() == 2, "tramos %d" % _volumenes.size())
	_ok("R los tres reciben el golpe", fila.all(func(e: Combate3D) -> bool: return e.health < 100000.0), str(fila.map(func(e: Combate3D) -> float: return e.health)))
	_ok("R y nadie queda por tapado: a los que tapa a la vuelta ya los alcanzó la ida", (v.haz_resultado["tapados"] as Dictionary).is_empty(), str(v.haz_resultado["tapados"]))
	# Haz corto sostenido: quien está en la ida y en la vuelta cobra UN pulso por paso, y ninguno en el paso en que recibe el golpe.
	var antes: bool = Hechizo.HAZ_CORTO
	Hechizo.HAZ_CORTO = true
	_montar()
	_m._bloqueadas[Vector2i(5, 8)] = true
	var e: Combate3D = _enemigo(Vector2i(4, 8))
	var corto: Hechizo = h.copiar()
	corto.haz_de_jugadora = true
	var estado: Dictionary = {"tocados": {}, "celdas": {}, "rumbos": {}, "vida": 0.3}
	v = _lanzar(corto, estado)
	_ok("R corto: también rebota", corto.es_haz_corto() and _volumenes.size() == 2, "tramos %d" % _volumenes.size())
	_ok("R corto: el paso del golpe no cobra además el pulso", e.health < 100000.0 and v.enemigos_en_haz.is_empty(), str(v.enemigos_en_haz))
	v = _lanzar(corto, estado)
	_ok("R corto: en el siguiente, un pulso", v.enemigos_en_haz.keys() == [e.get_instance_id()], str(v.enemigos_en_haz))
	Hechizo.HAZ_CORTO = antes
