extends SceneTree
## 26/12/2026 (Pablo: «La cuerda debe quemarse también»): LA CUERDA TENDIDA arde como una mecha (objetos/cuerda_mecha_3d.gd).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_cuerda_mecha.gd        Acaba con «FALLOS: n».

const MECHA: GDScript = preload("res://objetos/cuerda_mecha_3d.gd")
const RUNAS: Dictionary = {"fuego": "fire", "agua": "water", "tierra": "earth", "viento": "wind"}

class MundoFalso extends Node3D:
	var _lado: int = 20
	func _letra(_c: Vector2i) -> String:
		return "."

class Brasero extends Reactivo3D:
	func _ready() -> void:
		pass

## Lo que arde de cualquier manera (un seto, la cuerda de un contrapeso): `can_burn` / `ignite`.
class Leno extends Node3D:
	var is_lit: bool = false
	func can_burn() -> bool:
		return not is_lit
	func ignite(_d: Vector3 = Vector3.INF) -> void:
		is_lit = true

var _fallos: int = 0
var _m: Node3D = null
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
	for f in [_corre, _bifurca, _agua, _atados, _roza, _vuelve, _interruptor, _pieza]:
		if _m != null:
			_m.queue_free()
			await process_frame
		_m = MundoFalso.new()
		root.add_child(_m)
		Terreno3D.mundo_s = _m
		await (f as Callable).call()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _cuerda(c: Vector2i, resto: Array) -> Node3D:
	var m: Node3D = MECHA.new()
	m.call("preparar", c, resto)
	_m.add_child(m)
	return m


func _poner(n: Node3D, c: Vector2i, grupos: Array) -> Node3D:
	for g in grupos:
		n.add_to_group(g)
	_m.add_child(n)
	n.global_position = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	return n


func _fila(x0: int, x1: int, y: int) -> Array:
	return range(x0, x1 + 1).map(func(x: int) -> Vector2i: return Vector2i(x, y))


func _s(segundos: float) -> void:
	for _i in range(int(segundos * Engine.physics_ticks_per_second)):
		await physics_frame


## Trozos de la casilla en cada estado: [sanos, ardiendo, ceniza].
func _cuenta(m: Node3D, c: Vector2i) -> Array:
	var r: Array = [0, 0, 0]
	for i in range(m._de.size()):
		if m._de[i] == c:
			r[m._estado[i]] += 1
	return r


func _casilla(m: Node3D, c: Vector2i) -> Node:
	for h in m.get_children():
		if h is Area3D and h.get("celda") == c:
			return h
	return null


func _golpe(m: Node3D, c: Vector2i, elemento: String) -> void:
	_casilla(m, c).call("on_spell_hit", _runas[elemento], Vector3.RIGHT)


func _corre() -> void:
	var m := _cuerda(Vector2i(2, 5), _fila(3, 8, 5))
	await _s(0.2)
	_ok("1 en reposo no arde y está entera", not m.is_lit and not m.rota_ya)
	for e in ["tierra", "viento"]:
		_golpe(m, Vector2i(5, 5), e)
	_ok("1 ni la tierra ni el viento la prenden", not m.is_lit)
	_ok("1 los hechizos no se paran en ella", _casilla(m, Vector2i(5, 5)).call("nivel_altura") == 0)
	_golpe(m, Vector2i(5, 5), "fuego")
	_ok("1 el fuego la prende por el medio", m.is_lit and m.rota_ya)
	await _s(0.6)
	_ok("1 a los 0,6 s la llama no ha llegado a dos casillas", _cuenta(m, Vector2i(7, 5))[0] > 0 and _cuenta(m, Vector2i(3, 5))[0] > 0)
	_ok("1 se ven dos llamas, una por lado", m._llamas.size() == 2, str(m._llamas.size()))
	await _s(1.3)
	_ok("1 a los 1,9 s ha pasado de las dos casillas, por los dos lados", _cuenta(m, Vector2i(7, 5))[0] < 12 and _cuenta(m, Vector2i(3, 5))[0] < 12)
	await _s(1.2)
	var sanos: int = 0
	for c in m.celdas:
		sanos += _cuenta(m, c)[0]
	_ok("1 a los 3,1 s se ha quemado entera y se apaga", sanos == 0 and not m.is_lit, "%d trozos sanos" % sanos)
	_ok("1 y las llamas se van", m._llamas.is_empty())


func _bifurca() -> void:
	var m := _cuerda(Vector2i(2, 5), _fila(3, 7, 5) + [Vector2i(5, 4), Vector2i(5, 3)])
	await _s(0.1)
	_golpe(m, Vector2i(2, 5), "fuego")
	await _s(4.5)
	_ok("2 en una Y la llama va por las dos ramas", _cuenta(m, Vector2i(7, 5))[0] == 0 and _cuenta(m, Vector2i(5, 3))[0] == 0)
	var suelta := _cuerda(Vector2i(2, 9), [Vector2i(3, 9), Vector2i(5, 9)])
	await _s(0.1)
	_golpe(suelta, Vector2i(2, 9), "fuego")
	await _s(2.5)
	_ok("2 no salta un hueco", _cuenta(suelta, Vector2i(3, 9))[0] == 0 and _cuenta(suelta, Vector2i(5, 9))[0] > 0)


func _agua() -> void:
	var m := _cuerda(Vector2i(2, 5), _fila(3, 8, 5))
	await _s(0.1)
	_golpe(m, Vector2i(5, 5), "agua")
	_golpe(m, Vector2i(5, 5), "fuego")
	_ok("3 mojada no prende", not m.is_lit)
	_golpe(m, Vector2i(2, 5), "fuego")
	await _s(4.0)
	_ok("3 la llama se para en el tramo mojado", _cuenta(m, Vector2i(4, 5))[0] == 0 and _cuenta(m, Vector2i(5, 5))[0] > 0 and _cuenta(m, Vector2i(6, 5))[0] > 0 and not m.is_lit)
	var o := _cuerda(Vector2i(2, 9), _fila(3, 8, 9))
	await _s(0.1)
	_golpe(o, Vector2i(2, 9), "fuego")
	await _s(1.0)
	_golpe(o, Vector2i(3, 9), "agua")
	await _s(2.0)
	_ok("3 el agua apaga la llama que corre", not o.is_lit and _cuenta(o, Vector2i(6, 9))[0] == 13 or _cuenta(o, Vector2i(6, 9))[0] == 12, str(_cuenta(o, Vector2i(6, 9))))


func _atados() -> void:
	var a := _brasero(Vector2i(2, 5))
	var b := _brasero(Vector2i(6, 5))
	var suelto := _brasero(Vector2i(6, 6))
	var leno := _poner(Leno.new(), Vector2i(4, 3), [Reactivo3D.GRUPO_ARDE]) as Leno
	var m := _cuerda(Vector2i(2, 5), _fila(3, 6, 5) + [Vector2i(4, 4), Vector2i(4, 3)])
	await _s(1.0)
	_ok("4 con los braseros apagados no pasa nada", not m.is_lit and not b.is_lit)
	a.is_lit = true
	await _s(0.2)
	_ok("4 un brasero que arde prende la cuerda que tiene atada", m.is_lit)
	await _s(2.0)
	_ok("4 el otro no se enciende antes de que llegue la llama", not b.is_lit)
	await _s(1.6)
	_ok("4 la cuerda enciende el brasero del otro extremo", b.is_lit)
	_ok("4 y prende lo que arde al final de su otra rama", leno.is_lit)
	_ok("4 un brasero de al lado, sin atar, no se enciende", not suelto.is_lit)


func _brasero(c: Vector2i) -> Reactivo3D:
	var r := BraseroFalso.new()
	r.tipo = "brasero"
	r.papeles = PackedStringArray([Reactivo3D.P_FUENTE_FUEGO])
	return _poner(r, c, [Reactivo3D.GRUPO_BRASERO, Reactivo3D.GRUPO_REACTIVO]) as Reactivo3D


class BraseroFalso extends Brasero:
	func encender_llama() -> void:
		is_lit = true


func _roza() -> void:
	var junto := _poner(Leno.new(), Vector2i(4, 5), [Reactivo3D.GRUPO_ARDE]) as Leno
	var lejos := _poner(Leno.new(), Vector2i(4, 7), [Reactivo3D.GRUPO_ARDE]) as Leno
	var m := _cuerda(Vector2i(2, 5), _fila(3, 6, 5))
	await _s(0.1)
	_casilla(m, Vector2i(2, 5)).call("ignite", Vector3.INF)
	await _s(2.5)
	_ok("5 la prende también el fuego de al lado (ignite, como a un seto)", m.rota_ya)
	_ok("5 prende lo que hay en su camino y no lo que está a dos casillas", junto.is_lit and not lejos.is_lit)


func _vuelve() -> void:
	var a := _brasero(Vector2i(2, 5))
	var b := _brasero(Vector2i(4, 5))
	var m := _cuerda(Vector2i(2, 5), _fila(3, 4, 5))
	await _s(0.1)
	a.is_lit = true
	await _s(9.0)
	_ok("6 con lo atado ardiendo, la cuerda quemada no vuelve", m.rota_ya and b.is_lit)
	a.is_lit = false
	b.is_lit = false
	await _s(5.0)
	_ok("6 a los 5 s de apagarse, aún no", m.rota_ya)
	await _s(1.5)
	_ok("6 a los 6 s vuelve entera, y se puede repetir", not m.rota_ya and _cuenta(m, Vector2i(3, 5))[2] == 0)
	a.is_lit = true
	await _s(2.5)
	_ok("6 y vuelve a llevar el fuego", b.is_lit)


func _interruptor() -> void:
	(MECHA as Object).set("ARDE_COMO_MECHA", false)
	var m := _cuerda(Vector2i(2, 5), _fila(3, 6, 5))
	await _s(0.1)
	_golpe(m, Vector2i(3, 5), "fuego")
	_ok("7 con el interruptor apagado no arde", not m.is_lit and not m.rota_ya)
	(MECHA as Object).set("ARDE_COMO_MECHA", true)


## La malla no se sale de su sitio: cada punto, dentro de sus casillas y a menos de 0,7 u del suelo.
func _pieza() -> void:
	_brasero(Vector2i(2, 5))
	var m := _cuerda(Vector2i(2, 5), _fila(3, 5, 5) + [Vector2i(5, 6), Vector2i(5, 7)])
	await _s(0.1)
	var bien: bool = true
	var alto: float = 0.0
	for i in range(m._pos.size()):
		var p: Vector3 = m.to_global(m._pos[i])
		bien = bien and m.celdas.has(Terreno3D.celda_de(p))
		alto = maxf(alto, p.y - Terreno3D.y_pies(m._de[i]))
	_ok("8 la cuerda no se sale de sus casillas", bien)
	_ok("8 sube al pedestal y no pasa de 0,7 u", alto > 0.4 and alto < 0.7, "%.2f u" % alto)
	_ok("8 hay malla", m._malla.mesh != null and m._malla.mesh.get_surface_count() == 1)
