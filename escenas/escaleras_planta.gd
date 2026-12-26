extends Node3D
## ESCALERAS ENTRE PLANTAS de un mismo mapa (22/12/2026, Torre de Hedra). El juego no tiene alturas de varios metros: cada planta es una sala del mapa y la escalera es
## un fundido: la jugadora pisa el tramo y aparece en la otra planta. Sale de escenas/gondemunde_obras.gd (21/12), sin nada propio de Gondemunde.
## `pares`: una línea por tramo, «x,y>x,y:mira:texto» = casilla que se pisa > casilla a la que lleva, hacia dónde mira al llegar (n|e|s|o) y el nombre del tramo.
## Al llegar, el tramo queda desarmado hasta que la jugadora salga de él: nunca devuelve de rebote.

const T_FUNDIDO: float = 0.22
const CADA: float = 0.1
const DIRS: Dictionary = {"n": Vector3(0, 0, -1), "s": Vector3(0, 0, 1), "e": Vector3(1, 0, 0), "o": Vector3(-1, 0, 0)}

@export var pares: PackedStringArray = []

var tramos: Dictionary = {}                 ## casilla → {a: casilla, mira: Vector3, texto: String}
var en_transicion: bool = false
var veces_planta: int = 0                   ## cuántos cambios de planta se han hecho (las pruebas)
var _armada: bool = true
var _t: float = 0.0
var _velo: ColorRect


func _ready() -> void:
	add_to_group("escaleras_planta")
	for p in pares:
		var t: PackedStringArray = p.split(":")
		var c: PackedStringArray = t[0].split(">")
		tramos[_casilla(c[0])] = {"a": _casilla(c[1]), "mira": DIRS[t[1]], "texto": t[2]}
	var capa := CanvasLayer.new()
	capa.layer = 90
	add_child(capa)
	_velo = ColorRect.new()
	_velo.color = Color(0, 0, 0, 0)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa.add_child(_velo)


func _casilla(s: String) -> Vector2i:
	var n: PackedStringArray = s.split(",")
	return Vector2i(int(n[0]), int(n[1]))


## Los enlaces entre zonas que no se andan (herramientas/prueba_nivel_ruta.gd): [{desde, a, abierto}].
func enlaces() -> Array:
	var r: Array = []
	for c in tramos:
		r.append({"desde": c, "a": tramos[c]["a"], "abierto": true})
	return r


func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or en_transicion:
		return
	_t = CADA
	var j: Node3D = Puzle3D.jugador_nodo(get_tree(), get_parent())
	if j == null:
		return
	var c: Vector2i = Terreno3D.celda_de(j.global_position)
	if not tramos.has(c):
		_armada = true
	elif _armada:
		_subir(j, tramos[c])


func _subir(j: Node3D, d: Dictionary) -> void:
	en_transicion = true
	_armada = false
	veces_planta += 1
	await create_tween().tween_property(_velo, "color:a", 1.0, T_FUNDIDO).finished
	if is_instance_valid(j):
		var c: Vector2i = d["a"]
		var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
		if get_parent().has_method("ir_a"):
			get_parent().call("ir_a", c)
		var pj: Node3D = j.get("pj") as Node3D
		if pj != null:
			pj.position = p
		j.position = p
		j.set("puntos_inicio", p)                 # morir en una planta devuelve al pie de esa planta, no a la calle
		if j.has_method("mirar_hacia"):
			j.call("mirar_hacia", d["mira"])
		if pj != null and pj.has_method("mirar"):
			pj.call("mirar", d["mira"], 1.0)
	await create_tween().tween_property(_velo, "color:a", 0.0, T_FUNDIDO).finished
	en_transicion = false
