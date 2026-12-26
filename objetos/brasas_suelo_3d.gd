extends Node3D

## BRASAS EN EL SUELO (25/12/2026, lámina de Pablo «Las cocinas», P09 de Gondemunde). `; pieza <id> brasas <x> <y> celdas=…`
## Casillas de brasas que se PISAN pero queman: daño moderado y de vuelta al último sitio sin brasas (nunca muerte instantánea).
##   · AGUA (o frío), de cualquier forma, apaga las casillas que moja: vapor corto y piedra negra que se cruza sin daño.
##   · A los `T_REAVIVA` s una apagada se vuelve a encender si tiene al lado (4 vecinas) una encendida Y en las brasas sigue vivo un limo de fuego. Sin limo, no se reavivan.
##   · El FUEGO enciende de nuevo una apagada.
## Sin `class_name` (lo carga `puzle_piezas.gd` con preload). Cada casilla es un Area3D de reactivos (`Casilla`) y además se escucha el impacto del mundo, el estado «mojada» del suelo
## y el agua de la simulación, como hace `Lava3D`.

const DANO: float = 8.0
const T_REAVIVA: float = 6.0
const T_REINTENTO: float = 1.0          ## s: si al cumplirse el plazo no puede reavivarse, vuelve a mirarlo entonces
const CADA_AGUA: float = 0.2
const AGUA_MIN: float = 0.008
const ALCANCE_LIMO: float = 2.0         ## casillas fuera del rectángulo de brasas hasta las que un limo de fuego «vive en ellas»
const MODELOS: Array = ["res://arte/gondemunde/go_brasas_a.glb", "res://arte/gondemunde/go_brasas_b.glb"]

var celdas: Array[Vector2i] = []
var encendidas: bool = true             ## TODAS encendidas (la condición `brasas encendidas` de las pruebas)
var apagadas: bool = false              ## TODAS apagadas
var quemaduras: int = 0                 ## veces que ha quemado a la jugadora (las pruebas)
var _viva: Dictionary = {}              ## Vector2i -> bool
var _falta: Dictionary = {}             ## Vector2i -> s para reavivarse
var _mats: Dictionary = {}              ## Vector2i -> [[material `ascua` propio, color, energía]]
var _agua_antes: Dictionary = {}        ## Vector2i -> bool: ya había agua en la casilla
var _rect: Rect2i = Rect2i()
var _luces: Array = []                  ## [[luz, casillas de su zona]]
var _seguro: Vector3 = Vector3.INF      ## último sitio de la jugadora fuera de las brasas
var _t_agua: float = 0.0
var _voz: Node3D = null


func preparar(p_celdas: Array) -> void:
	for c in p_celdas:
		celdas.append(c as Vector2i)


func _ready() -> void:
	add_to_group("brasas_suelo")
	if celdas.is_empty():
		return
	_rect = Rect2i(celdas[0], Vector2i.ONE)
	for c in celdas:
		_rect = _rect.merge(Rect2i(c, Vector2i.ONE))
	var i: int = 0
	for c in celdas:
		var a := Casilla.new()
		a.brasas = self
		a.celda = c
		a.position = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
		add_child(a)
		a.add_to_group(HechizoVivo.GRUPO_TOCA_AGUA)
		_montar_modelo(a, c, i)
		_viva[c] = true
		i += 1
	_montar_luces()
	_voz = Node3D.new()
	_voz.position = Terreno3D.centro_de(_rect.position + _rect.size / 2, Terreno3D.y_pies(celdas[0]) + 0.3)
	add_child(_voz)
	Sfx3D.ambiente(_voz, "fuego")
	if Mundo3D.actual != null:
		Mundo3D.actual.impacto.connect(_al_impacto)
	if Terreno3D.estados != null:
		Terreno3D.estados.cambio.connect(_al_estado)


func _exit_tree() -> void:
	if Mundo3D.actual != null and Mundo3D.actual.impacto.is_connected(_al_impacto):
		Mundo3D.actual.impacto.disconnect(_al_impacto)
	if Terreno3D.estados != null and Terreno3D.estados.cambio.is_connected(_al_estado):
		Terreno3D.estados.cambio.disconnect(_al_estado)


## go_brasas_a / go_brasas_b alternadas y giradas a cuartos de vuelta; sin ellas, piedras negras sobre un lecho de ascuas.
func _montar_modelo(padre: Node3D, c: Vector2i, i: int) -> void:
	var ruta: String = MODELOS[(c.x + c.y) % 2]
	var m: Node3D = null
	if ResourceLoader.exists(ruta):
		m = (load(ruta) as PackedScene).instantiate() as Node3D
	if m == null:
		m = _primitiva(c)
	m.rotation.y = PI * 0.5 * float((c.x * 3 + c.y * 5 + i) % 4)
	padre.add_child(m)
	# Cada casilla apaga SU ascua: se duplica el material, no se toca el recurso compartido.
	var lista: Array = []
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null:
			continue
		for j in range(mi.mesh.get_surface_count()):
			var mat: BaseMaterial3D = mi.get_active_material(j) as BaseMaterial3D
			if mat == null or not mat.resource_name.begins_with("ascua"):
				continue
			var copia: BaseMaterial3D = mat.duplicate() as BaseMaterial3D
			mi.set_surface_override_material(j, copia)
			lista.append([copia, mat.albedo_color, mat.emission_energy_multiplier])
	_mats[c] = lista


## Respaldo: lecho de ascuas de 2,2 × 2,2 u (material `ascua`) y 14 piedras negras de 0,14 a 0,24 u de radio.
func _primitiva(c: Vector2i) -> Node3D:
	var raiz := Node3D.new()
	var ascua := StandardMaterial3D.new()
	ascua.resource_name = "ascua"
	ascua.albedo_color = Color(0.9, 0.28, 0.06)
	ascua.emission_enabled = true
	ascua.emission = Color(0.95, 0.3, 0.06)
	ascua.emission_energy_multiplier = 1.1
	var lecho := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(Terreno3D.casilla * 0.96, 0.04, Terreno3D.casilla * 0.96)
	lecho.mesh = bm
	bm.material = ascua
	lecho.position.y = 0.02
	raiz.add_child(lecho)
	var negra := StandardMaterial3D.new()
	negra.albedo_color = Color(0.09, 0.085, 0.085)
	negra.roughness = 1.0
	var azar := RandomNumberGenerator.new()
	azar.seed = c.x * 977 + c.y
	for k in range(14):
		var p := MeshInstance3D.new()
		var esf := SphereMesh.new()
		esf.radius = azar.randf_range(0.14, 0.24)
		esf.height = esf.radius * 1.1
		esf.radial_segments = 7
		esf.rings = 3
		p.mesh = esf
		p.material_override = negra
		p.position = Vector3(azar.randf_range(-0.92, 0.92), 0.06, azar.randf_range(-0.92, 0.92))
		raiz.add_child(p)
	return raiz


func _montar_luces() -> void:
	var s: float = Terreno3D.casilla
	for x0 in range(_rect.position.x, _rect.end.x, 3):
		var zona: Array = celdas.filter(func(c: Vector2i) -> bool: return c.x >= x0 and c.x < x0 + 3)
		if zona.is_empty() or _luces.size() >= 4:
			continue
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.42, 0.13)
		l.omni_range = s * 2.0
		l.shadow_enabled = false
		var suma := Vector3.ZERO
		for c in zona:
			suma += Terreno3D.centro_de(c, Terreno3D.y_pies(c))
		l.position = suma / float(zona.size()) + Vector3(0.0, 0.7, 0.0)
		add_child(l)
		_luces.append([l, zona])
	_repasar()


## --- Estado ---

func encendida(c: Vector2i) -> bool:
	return bool(_viva.get(c, false))


func apagar(c: Vector2i) -> void:
	if not encendida(c):
		if _viva.has(c):
			_falta[c] = T_REAVIVA                    # más agua sobre una apagada: el plazo vuelve a empezar
		return
	_viva[c] = false
	_falta[c] = T_REAVIVA
	_pintar(c, false)
	var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c) + 0.25)
	VfxReaccion3D.vapor(self, p, 0.9)
	Sfx.play(self, "siseo_apagado")
	_repasar()


func encender(c: Vector2i) -> void:
	if not _viva.has(c) or encendida(c):
		return
	_viva[c] = true
	_falta.erase(c)
	if Terreno3D.estados != null:
		Terreno3D.estados.poner(c, "mojada", false)     # la brasa seca su casilla: el siguiente agua vuelve a contar
	_pintar(c, true)
	_repasar()


func _pintar(c: Vector2i, viva: bool) -> void:
	for par in _mats.get(c, []):
		var mat: BaseMaterial3D = par[0] as BaseMaterial3D
		var base: Color = par[1] as Color
		mat.emission_enabled = viva
		mat.albedo_color = base if viva else Color(0.075, 0.068, 0.065)
		mat.roughness = 0.9


func _repasar() -> void:
	var n: int = 0
	for c in celdas:
		if encendida(c):
			n += 1
	encendidas = n == celdas.size()
	apagadas = n == 0
	for par in _luces:
		var k: int = 0
		for c in par[1]:
			if encendida(c):
				k += 1
		(par[0] as OmniLight3D).light_energy = 0.9 * float(k) / float((par[1] as Array).size())


## ¿Queda vivo un limo de fuego en las brasas (o pegado a ellas)? Vale cualquier trozo: si se parte, los hijos siguen contando.
func hay_limo() -> bool:
	var zona := Rect2(Vector2(_rect.position) - Vector2.ONE * ALCANCE_LIMO, Vector2(_rect.size) + Vector2.ONE * ALCANCE_LIMO * 2.0)
	for n in get_tree().get_nodes_in_group("combate3d"):
		if n is Limo3D and is_instance_valid(n) and not (n as Limo3D).muerto and (n as Limo3D).elemento == "fuego" and zona.has_point(Vector2(Terreno3D.celda_de((n as Limo3D)._pos_mundo()))):
			return true
	return false


func _physics_process(delta: float) -> void:
	for c in _falta.keys():
		_falta[c] = float(_falta[c]) - delta
		if float(_falta[c]) > 0.0:
			continue
		var vecina: bool = false
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if encendida(c + d):
				vecina = true
		if vecina and hay_limo():
			encender(c)
		else:
			_falta[c] = T_REINTENTO
	_t_agua += delta
	if _t_agua >= CADA_AGUA:
		_t_agua = 0.0
		var sim: AguaSim3D = Terreno3D.agua_sim
		if sim != null:
			for c in celdas:
				var hay: bool = sim.profundidad_casilla(c) >= AGUA_MIN
				if hay and not bool(_agua_antes.get(c, false)):
					apagar(c)
				_agua_antes[c] = hay
	_quemar()


func _quemar() -> void:
	var lz: Node = get_tree().get_first_node_in_group("spellcaster")
	if lz == null or lz.get("jugador") == null:
		return
	var j: Node3D = lz.get("jugador") as Node3D
	if j == null or not is_instance_valid(j) or bool(j.get("muerto")):
		return
	var c: Vector2i = Terreno3D.celda_de(j.global_position)
	if not _viva.has(c):
		_seguro = j.global_position
		return
	if not encendida(c) or j.global_position.y > Terreno3D.y_pies(c) + 0.6:
		return
	quemaduras += 1
	if j.has_method("recibir_dano"):
		j.call("recibir_dano", DANO, Terreno3D.centro_de(c, Terreno3D.y_pies(c)), true)
	# Se la aparta al último sitio sin brasas; si ese sitio queda lejos (llegó de un salto o de otra sala), a la orilla sur de su columna.
	if _seguro == Vector3.INF or not _rect.grow(2).has_point(Terreno3D.celda_de(_seguro)):
		_seguro = Terreno3D.centro_de(Vector2i(c.x, _rect.end.y), j.global_position.y)
	j.global_position = _seguro


## --- Contrato con los hechizos ---

func golpear(c: Vector2i, rune_data: RuneData, hechizo: Hechizo) -> void:
	if rune_data == null:
		return
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	if Materia.riega(m) or Materia.enfria(m):
		apagar(c)
	elif Materia.calienta(m):
		encender(c)


func reacciona(c: Vector2i, rune_data: RuneData, hechizo: Hechizo) -> bool:
	if rune_data == null:
		return false
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	if encendida(c):
		return Materia.riega(m) or Materia.enfria(m)
	return Materia.calienta(m)


func _al_impacto(punto: Vector3, elemento: String, radio: float) -> void:
	if elemento != "agua" and elemento != "hielo" and elemento != "fuego":
		return
	var centro: Vector2i = Terreno3D.celda_de(punto)
	for c in celdas:
		var p: Vector3 = Terreno3D.centro_de(c, punto.y)
		if c == centro or (elemento != "fuego" and Vector2(p.x - punto.x, p.z - punto.z).length() <= radio):
			if elemento == "fuego":
				encender(c)
			else:
				apagar(c)


func _al_estado(c: Vector2i, estado: String, si: bool) -> void:
	if estado == "mojada" and si and _viva.has(c):
		apagar(c)


## Una casilla de brasas para los hechizos: a ras (no para lo que vuela por encima).
class Casilla extends Area3D:
	var brasas: Object = null
	var celda: Vector2i = Vector2i.ZERO

	func _ready() -> void:
		monitoring = false
		monitorable = true
		collision_mask = 0
		collision_layer = Lanzador3D.CAPA_REACTIVO
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(Terreno3D.casilla * 0.94, 0.5, Terreno3D.casilla * 0.94)
		forma.shape = caja
		forma.position.y = 0.2
		add_child(forma)

	func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
		brasas.call("golpear", celda, rune_data, hechizo)

	func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
		return bool(brasas.call("reacciona", celda, rune_data, hechizo))

	func carried_element() -> RuneData:
		return null

	func nivel_altura() -> int:
		return 0

	func punto_activacion() -> Vector3:
		return global_position
