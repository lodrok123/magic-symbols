extends Node3D

## LA CUERDA TENDIDA QUE ARDE COMO UNA MECHA (26/12/2026, Pablo: «La cuerda debe quemarse también»; lámina 03, «Prisión Moura · La mecha»).
## `; pieza <id> cuerda <x> <y> tendida=<casillas>`: la cuerda va por el suelo de casilla en casilla (las que se tocan por un lado quedan unidas; vale una Y).
##   · El FUEGO prende el punto que toca y la llama CORRE por la cuerda en todos los sentidos, `T_CASILLA` s por casilla. Lo que ha corrido queda en ceniza: no arde dos veces.
##   · Donde la cuerda pasa por la casilla de un brasero, un barril, un seto u otra cuerda, va ATADA a él: si la llama llega, lo prende; si él arde, prende la cuerda.
##     Un brasero sigue sin encender a otro (22/12): lo que lleva el fuego es la cuerda, y se ve correr.
##   · El AGUA (o el frío) apaga la llama y moja la cuerda de esa casilla (oscura) `T_MOJADA` s: mojada no arde y corta el paso de la llama.
##   · Quemada, vuelve sola `T_VUELVE` s después de apagarse todo lo que tiene atado, para poder repetir. Si lo atado sigue encendido, no vuelve.
## No bloquea, no sostiene nada y los hechizos no se paran en ella (nivel 0, como una fogata): para sostener algo está `Cuerda3D`.
## Sin `class_name` (lo carga `puzle_piezas.gd` con preload).

signal rota                             ## se ha quemado el primer trozo

## Interruptor: false = la cuerda tendida está, pero el fuego no la prende.
static var ARDE_COMO_MECHA: bool = true

const T_CASILLA: float = 0.8            ## s que tarda la llama en cruzar una casilla (como el contagio de los setos, `Reactivo3D.INTERVALO_CONTAGIO`)
const T_MOJADA: float = 20.0
const T_VUELVE: float = 6.0
const PASOS: int = 12                   ## trozos por casilla
const T_BRASA: float = 0.35             ## s que arde cada trozo antes de quedar en ceniza
const ALCANCE: float = 0.75             ## casillas: a cuánto de la llama prende lo inflamable que haya junto a la cuerda
const RADIO: float = 0.05
const ALTO_ATADA: float = 0.55          ## u sobre el suelo a las que va atada al pedestal
const COLOR_SANA: Color = Color(0.72, 0.54, 0.31)
const COLOR_MOJADA: Color = Color(0.27, 0.20, 0.13)
const COLOR_CENIZA: Color = Color(0.10, 0.085, 0.075)

enum Trozo { SANO, ARDE, CENIZA }

var celdas: Array[Vector2i] = []
var celda: Vector2i = Vector2i.ZERO
var is_lit: bool = false                ## alguna llama corre por ella
var rota_ya: bool = false               ## le falta algún trozo (la condición `cuerda.rota`)
var _pos: PackedVector3Array = []       ## los puntos, en local
var _de: Array[Vector2i] = []           ## casilla de cada punto
var _vecinos: Array = []                ## Array[Array[int]]
var _estado: PackedInt32Array = []
var _t: PackedFloat32Array = []
var _centro: Dictionary = {}            ## Vector2i -> índice del punto del centro
var _mojada: Dictionary = {}            ## Vector2i -> s que le quedan
var _atados: Dictionary = {}            ## Vector2i -> Array[Node3D]
var _enlazada: bool = false
var _reloj: float = 0.0
var _t_vuelve: float = 0.0
var _malla: MeshInstance3D = null
var _llamas: Array = []                 ## [{nodo, punto}]
var _sonido: Node = null


func preparar(p_celda: Vector2i, p_celdas: Array) -> void:
	celda = p_celda
	for c in [p_celda] + p_celdas:
		if not celdas.has(c):
			celdas.append(c as Vector2i)
	position = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))


func _ready() -> void:
	add_to_group("cuerdas_mecha")
	_malla = MeshInstance3D.new()
	_malla.name = "cuerda"
	var mat := ShaderMaterial.new()
	mat.shader = _sombreador()
	_malla.material_override = mat
	add_child(_malla)
	_trazar({})
	for c in celdas:
		var a := Casilla.new()
		a.cuerda = self
		a.celda = c
		a.position = Terreno3D.centro_de(c, Terreno3D.y_pies(c)) - position
		add_child(a)
		a.add_to_group(HechizoVivo.GRUPO_TOCA_AGUA)
		a.add_to_group(Reactivo3D.GRUPO_ARDE)
	if Mundo3D.actual != null:
		Mundo3D.actual.impacto.connect(_al_impacto)


func _exit_tree() -> void:
	_callar()
	if Mundo3D.actual != null and Mundo3D.actual.impacto.is_connected(_al_impacto):
		Mundo3D.actual.impacto.disconnect(_al_impacto)


## --- El trazado ---

## Los puntos: un tramo de PASOS entre los centros de cada dos casillas vecinas. Las esquinas se redondean y la cuerda sube a lo que la tiene atada.
func _trazar(atadas: Dictionary) -> void:
	_pos.clear()
	_de.clear()
	_vecinos.clear()
	_centro.clear()
	for c in celdas:
		_centro[c] = _punto(Terreno3D.centro_de(c, Terreno3D.y_pies(c)) - position, c)
	for c in celdas:
		for d in [Vector2i(1, 0), Vector2i(0, 1)]:
			var o: Vector2i = c + d
			if not _centro.has(o):
				continue
			var a: Vector3 = _pos[_centro[c]]
			var b: Vector3 = _pos[_centro[o]]
			var lado := Vector3(float(d.y), 0.0, float(d.x)) * 0.07
			var antes: int = _centro[c]
			for k in range(1, PASOS):
				var u: float = float(k) / float(PASOS)
				var i: int = _punto(a.lerp(b, u) + lado * sin(u * TAU), c if k * 2 <= PASOS else o)
				_unir(antes, i)
				antes = i
			_unir(antes, _centro[o])
	for _vez in range(4):
		var nuevas: PackedVector3Array = _pos.duplicate()
		for i in range(_pos.size()):
			var v: Array = _vecinos[i]
			if v.size() == 2 and not (atadas.has(_de[i]) and _centro[_de[i]] == i):
				nuevas[i] = _pos[i] * 0.5 + (_pos[v[0]] + _pos[v[1]]) * 0.25
		_pos = nuevas
	# Altura: a ras de suelo, y en curva hasta el pedestal en la última casilla.
	var lejos: PackedFloat32Array = []
	lejos.resize(_pos.size())
	lejos.fill(1.0)
	var cola: Array[int] = []
	for c in atadas:
		lejos[_centro[c]] = 0.0
		cola.append(_centro[c])
	while not cola.is_empty():
		var i: int = cola.pop_front()
		for j: int in _vecinos[i]:
			var l: float = lejos[i] + 1.0 / float(PASOS)
			if l < lejos[j] - 0.001:
				lejos[j] = l
				cola.append(j)
	for i in range(_pos.size()):
		_pos[i].y += RADIO + ALTO_ATADA * pow(1.0 - lejos[i], 2.5)
	_estado.resize(_pos.size())
	_estado.fill(Trozo.SANO)
	_t.resize(_pos.size())
	_t.fill(0.0)
	_dibujar()


func _punto(p: Vector3, c: Vector2i) -> int:
	_pos.append(p)
	_de.append(c)
	_vecinos.append([])
	return _pos.size() - 1


func _unir(i: int, j: int) -> void:
	(_vecinos[i] as Array).append(j)
	(_vecinos[j] as Array).append(i)


## Lo que comparte casilla con la cuerda y puede arder queda atado a ella. Se busca al primer paso, con todas las piezas ya montadas.
func _enlazar() -> void:
	_enlazada = true
	var vistos: Dictionary = {}
	for grupo in [Reactivo3D.GRUPO_BRASERO, Reactivo3D.GRUPO_ARDE, Barril3D.GRUPO_BARRILES]:
		for n in get_tree().get_nodes_in_group(grupo):
			if not is_instance_valid(n) or not (n is Node3D) or n is Casilla or vistos.has(n):
				continue
			var c: Vector2i = Terreno3D.celda_de((n as Node3D).global_position)
			if _centro.has(c):
				vistos[n] = true
				if not _atados.has(c):
					_atados[c] = []
				(_atados[c] as Array).append(n)
	if not _atados.is_empty():
		_trazar(_atados)


## --- El fuego ---

func puede_arder(c: Vector2i) -> bool:
	if not ARDE_COMO_MECHA or _mojada.has(c):
		return false
	for i in range(_de.size()):
		if _de[i] == c and _estado[i] == Trozo.SANO:
			return true
	return false


## Prende el trozo sano de `c` más cercano a `desde` (global); sin `desde`, el más cercano al centro.
func prender(c: Vector2i, desde: Vector3 = Vector3.INF) -> bool:
	if not _centro.has(c) or not puede_arder(c):
		return false
	var p: Vector3 = to_local(desde) if desde.is_finite() else _pos[_centro[c]]
	var mejor: int = -1
	for i in range(_de.size()):
		if _de[i] == c and _estado[i] == Trozo.SANO and (mejor < 0 or _plano(_pos[i], p) < _plano(_pos[mejor], p)):
			mejor = i
	_encender(mejor)
	Sfx.play(self, "fuego_impacto")
	_dibujar()
	return true


## La acción `quemar` de los puzles.
func quemar() -> void:
	prender(celda)


func mojar(c: Vector2i) -> void:
	if not _centro.has(c):
		return
	_mojada[c] = T_MOJADA
	var ardia: bool = false
	for i in range(_de.size()):
		if _de[i] == c and _estado[i] == Trozo.ARDE:
			_estado[i] = Trozo.CENIZA
			ardia = true
	if ardia:
		VfxReaccion3D.vapor(self, Terreno3D.centro_de(c, Terreno3D.y_pies(c) + 0.2), 0.8)
		Sfx.play(self, "siseo_apagado")
	_dibujar()


func _encender(i: int) -> void:
	_estado[i] = Trozo.ARDE
	_t[i] = 0.0
	is_lit = true
	if not rota_ya:
		rota_ya = true
		rota.emit()
	var c: Vector2i = _de[i]
	if _centro[c] != i:
		return
	for n in _atados.get(c, []):
		if is_instance_valid(n):
			_prender_atado(n as Node3D)
	_prender_cerca(to_global(_pos[i]))


func _prender_atado(n: Node3D) -> void:
	if n is Barril3D:
		if (n as Barril3D).puede_prender():
			(n as Barril3D).prendio = "fuego_del_mundo"
			(n as Barril3D).encender()
	elif n is Reactivo3D and (n as Reactivo3D).tiene_papel(Reactivo3D.P_FUENTE_FUEGO):
		(n as Reactivo3D).encender_llama()
	elif n.has_method("can_burn") and bool(n.call("can_burn")):
		n.call("ignite", global_position)


## Lo inflamable que la cuerda roza al pasar, con las reglas de siempre (un brasero solo si es `por_hierba`), y las setas, ramas y cajas.
func _prender_cerca(p: Vector3) -> void:
	var radio: float = ALCANCE * Terreno3D.casilla
	for n in get_tree().get_nodes_in_group(Reactivo3D.GRUPO_ARDE):
		if not is_instance_valid(n) or not (n is Node3D) or n.get("cuerda") == self or not n.has_method("can_burn"):
			continue
		if _plano((n as Node3D).global_position, p) > radio:
			continue
		if n is Reactivo3D and (n as Reactivo3D).enciende_por_hierba:
			(n as Reactivo3D).encender_llama()
		elif bool(n.call("can_burn")):
			n.call("ignite", p)
	preload("res://mundo/quimica_entorno_3d.gd").llama_vecina(get_tree(), p, radio, "cuerda")


static func _plano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _physics_process(delta: float) -> void:
	if not _enlazada:
		_enlazar()
	for c in _mojada.keys():
		_mojada[c] = float(_mojada[c]) - delta
		if float(_mojada[c]) <= 0.0:
			_mojada.erase(c)
			_dibujar()
	_reloj += delta
	var paso: float = T_CASILLA / float(PASOS)
	while _reloj >= paso:
		_reloj -= paso
		_avanzar(paso)
	_volver(delta)
	_mover_llamas(delta)


func _avanzar(paso: float) -> void:
	for c in _atados:
		for n in _atados[c]:
			if is_instance_valid(n) and _esta_encendido(n) and _estado[_centro[c]] == Trozo.SANO and puede_arder(c):
				_encender(_centro[c])
	if not is_lit:
		return
	var nuevos: Array[int] = []
	var quedan: bool = false
	for i in range(_estado.size()):
		if _estado[i] != Trozo.ARDE:
			continue
		if _t[i] <= 0.0:
			for j: int in _vecinos[i]:
				if _estado[j] == Trozo.SANO and not _mojada.has(_de[j]) and not nuevos.has(j):
					nuevos.append(j)
		_t[i] += paso
		if _t[i] >= T_BRASA:
			_estado[i] = Trozo.CENIZA
		else:
			quedan = true
	for j in nuevos:
		_encender(j)
	is_lit = quedan or not nuevos.is_empty()
	_dibujar()


static func _esta_encendido(n: Node) -> bool:
	return (n.get("encendido") if n is Barril3D else n.get("is_lit")) == true      # `== true`: lo que no tiene la propiedad da null


func _volver(delta: float) -> void:
	if not rota_ya or is_lit:
		_t_vuelve = 0.0
		return
	for c in _atados:
		for n in _atados[c]:
			if is_instance_valid(n) and _esta_encendido(n):
				_t_vuelve = 0.0
				return
	_t_vuelve += delta
	if _t_vuelve >= T_VUELVE:
		_t_vuelve = 0.0
		rota_ya = false
		_estado.fill(Trozo.SANO)
		_t.fill(0.0)
		_dibujar()


## --- Los hechizos ---

func golpear(c: Vector2i, rune_data: RuneData, hechizo: Hechizo, punto: Vector3) -> void:
	if rune_data == null:
		return
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	if Materia.riega(m) or Materia.enfria(m):
		mojar(c)
	elif Materia.calienta(m):
		prender(c, punto)


func reacciona(c: Vector2i, rune_data: RuneData, hechizo: Hechizo) -> bool:
	if rune_data == null:
		return false
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	return Materia.riega(m) or Materia.enfria(m) or (Materia.calienta(m) and puede_arder(c))


func _al_impacto(punto: Vector3, elemento: String, radio: float) -> void:
	if elemento == "fuego":
		var c: Vector2i = Terreno3D.celda_de(punto)
		if _centro.has(c) and absf(punto.y - Terreno3D.y_pies(c)) < Terreno3D.ALTO_NIVEL * 0.75:
			prender(c, punto)
	elif elemento == "agua" or elemento == "hielo":
		for c in celdas:
			if c == Terreno3D.celda_de(punto) or _plano(Terreno3D.centro_de(c), punto) <= radio:
				mojar(c)


## --- Lo que se ve ---

## Una llama por cada punta que avanza (o que espera ante un tramo mojado); se mueve con ella.
func _mover_llamas(delta: float) -> void:
	var puntas: Array[int] = []
	if is_lit:
		for i in range(_estado.size()):
			if _estado[i] == Trozo.ARDE and _t[i] <= T_CASILLA / float(PASOS) * 1.5:
				puntas.append(i)
	for i in range(_llamas.size() - 1, -1, -1):
		var l: Dictionary = _llamas[i]
		var mejor: int = -1
		for p in puntas:
			if _plano(_pos[p], _pos[l["punto"]]) < 0.5 and (mejor < 0 or _plano(_pos[p], _pos[l["punto"]]) < _plano(_pos[mejor], _pos[l["punto"]])):
				mejor = p
		if mejor < 0 or not is_instance_valid(l["nodo"]):
			if is_instance_valid(l["nodo"]):
				l["nodo"].call("morir")
			_llamas.remove_at(i)
			continue
		l["punto"] = mejor
		(l["nodo"] as Node3D).position = (l["nodo"] as Node3D).position.lerp(_pos[mejor], minf(1.0, delta * 18.0))
		puntas = puntas.filter(func(p: int) -> bool: return _plano(_pos[p], _pos[mejor]) >= 0.5)
	while not puntas.is_empty():
		var p0: int = puntas[0]
		_llamas.append({"punto": p0, "nodo": VfxReaccion3D.llama_vertical(self, _pos[p0], 0.13, 0.42, 0.6)})
		puntas = puntas.filter(func(p: int) -> bool: return _plano(_pos[p], _pos[p0]) >= 0.5)
	if is_lit and _sonido == null:
		_sonido = Sfx.bucle(self, "mecha")
	elif not is_lit:
		_callar()


func _callar() -> void:
	if _sonido != null and is_instance_valid(_sonido):
		Sfx.parar(_sonido, 0.05)
	_sonido = null


## La cuerda entera en una malla: seis caras por trozo; la ceniza, más fina y caída en el suelo. El color va en los vértices y su alfa es cuánto brilla.
func _dibujar() -> void:
	if _malla == null:
		return
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var ind := PackedInt32Array()
	for i in range(_pos.size()):
		for j: int in _vecinos[i]:
			if j < i:
				continue
			var de: Vector3 = _pos[i]
			var a: Vector3 = _pos[j]
			var eje: Vector3 = (a - de).normalized()
			var lado: Vector3 = Vector3.UP.cross(eje).normalized() if absf(eje.y) < 0.99 else Vector3.RIGHT
			var arriba: Vector3 = eje.cross(lado)
			var base: int = v.size()
			for extremo in range(2):
				var k: int = i if extremo == 0 else j
				var r: float = RADIO
				var c: Color = COLOR_MOJADA if _mojada.has(_de[k]) else COLOR_SANA
				c.a = 0.0
				var p: Vector3 = _pos[k]
				if _estado[k] == Trozo.CENIZA:
					r = RADIO * 0.45
					c = Color(COLOR_CENIZA, 0.0)
					p.y = Terreno3D.y_pies(_de[k]) - position.y + r
				elif _estado[k] == Trozo.ARDE:
					c = Color(COLOR_CENIZA, 1.0 - 0.7 * _t[k] / T_BRASA)
				for s in range(7):
					var ang: float = TAU * float(s) / 6.0
					var nn: Vector3 = lado * cos(ang) + arriba * sin(ang)
					v.append(p + nn * r)
					n.append(nn)
					uv.append(Vector2(float(s) / 6.0, float(extremo) * de.distance_to(a)))
					col.append(c)
			for s in range(6):
				ind.append_array([base + s, base + s + 1, base + 7 + s, base + s + 1, base + 8 + s, base + 7 + s])
	if v.is_empty():
		_malla.mesh = null
		return
	var tabla: Array = []
	tabla.resize(Mesh.ARRAY_MAX)
	tabla[Mesh.ARRAY_VERTEX] = v
	tabla[Mesh.ARRAY_NORMAL] = n
	tabla[Mesh.ARRAY_TEX_UV] = uv
	tabla[Mesh.ARRAY_COLOR] = col
	tabla[Mesh.ARRAY_INDEX] = ind
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tabla)
	_malla.mesh = malla


## Los tres cabos retorcidos de `CuerdaPolea3D`, con el color por vértice y la brasa en su alfa.
static var _shader: Shader = null
static func _sombreador() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 brasa : source_color = vec3(1.0, 0.36, 0.06);
void fragment() {
	float cabo = sin(fract(3.0 * (UV.x + UV.y / 0.191667)) * 3.14159);      // 0,191667 u = una casilla / PASOS: el dibujo casa entre trozos
	ALBEDO = COLOR.rgb * mix(0.55, 1.05, smoothstep(0.05, 0.75, cabo));
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
	EMISSION = brasa * COLOR.a * 2.2 * mix(0.5, 1.0, cabo);
}
"""
	return _shader


## Una casilla de la cuerda para los hechizos y para lo que arde al lado (`can_burn` / `ignite`, como un seto). Lo que está atado a ella lo prende la cuerda, no la casilla:
## por eso `is_lit` es siempre false (un barril a una casilla no revienta porque la mecha pase cerca).
class Casilla extends Area3D:
	var cuerda: Node3D = null
	var celda: Vector2i = Vector2i.ZERO
	var is_lit: bool = false

	func _ready() -> void:
		monitoring = false
		monitorable = true
		collision_mask = 0
		collision_layer = Lanzador3D.CAPA_REACTIVO
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(Terreno3D.casilla * 0.8, 0.7, Terreno3D.casilla * 0.8)
		forma.shape = caja
		forma.position.y = 0.35
		add_child(forma)

	func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
		cuerda.call("golpear", celda, rune_data, hechizo, global_position)

	func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
		return bool(cuerda.call("reacciona", celda, rune_data, hechizo))

	func can_burn() -> bool:
		return bool(cuerda.call("puede_arder", celda))

	func ignite(desde: Vector3 = Vector3.INF) -> void:
		cuerda.call("prender", celda, desde)

	func carried_element() -> RuneData:
		return null

	func nivel_altura() -> int:
		return 0

	func punto_activacion() -> Vector3:
		return global_position + Vector3(0.0, 0.1, 0.0)
