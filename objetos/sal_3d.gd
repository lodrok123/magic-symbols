class_name SalNivel
extends Node3D
## LA SAL DEL NIVEL (27/12/2026, docs/conceptos/gatipedro/FICHA.md §4 y §7; lámina 02). Espanta al Gatipedro. Mid no la lleva: está puesta en el mapa.
##
## CÓMO SE ESCRIBE EN UN MAPA (una casilla por pieza):
##   ; pieza s1 sal 4 7                           una losa de piedra oscura con un montón de sal (`forma=cuenco`, por defecto)
##   ; pieza s2 sal 5 7 forma=ranura dir=n        una raya de sal a lo ancho de la casilla, para umbrales; `dir` es hacia dónde se cruza
##                                                (n/s: la raya va de este a oeste; e/o: de norte a sur)
##
## Dos estados, y los manda el SUELO de su casilla: SECA (blanca, repele) y DILUIDA (pasta gris, deja cruzar). Diluida = su casilla está mojada o es
## agua; seca = no. Le llega el agua por cualquier vía (hechizo, estornudo del gato, agua del mapa) y el fuego la vuelve a secar (la evapora).
## No bloquea ni a Mid ni a los hechizos. Al Gatipedro, seca, le cierra la casilla entera como una pared (27/12): por eso hay granos
## sueltos por toda ella.
## Modelo (28/12, `herramientas/blender/sal_gatipedro/`, lámina 02): cada estado tiene su malla (grumos secos o pasta gris) y se enseña una u otra.

const QUIMICA := preload("res://mundo/quimica_entorno_3d.gd")
const GRUPO: String = "sal_nivel"
const ALTO_FUEGO: float = 2.0                  ## u sobre el suelo a las que el fuego que pasa aún la seca
const COLOR_SECA: Color = Color(0.96, 0.95, 0.92)
## La luz de la cueva es naranja (medido: 1, 0,62, 0,30): estos tintes la compensan para que la losa salga casi negra y la pasta, gris.
const TINTE_LOSA: Color = Color(0.74, 0.83, 1.0)
const TINTE_DILUIDA: Color = Color(0.7, 0.77, 0.9)
const BRILLO_FRIO: Color = Color(0.86, 0.93, 1.0)
const RUTA_MODELO: String = "res://arte/modelos/sal_gatipedro.glb"
const LADO_MODELO: float = 2.3                 ## la casilla para la que está hecha la raya
const RAYA_HUNDIDA: float = 0.42               ## parte del alto de la raya mojada que queda bajo el suelo
const BRILLO_GRUMOS: float = 0.34              ## la sal seca se lee a simple vista en la cueva; diluida no brilla

var celda: Vector2i = Vector2i.ZERO
var forma: String = "cuenco"              ## "cuenco" o "ranura"
var dir_txt: String = "n"
var diluida: bool = false
var _granos: MultiMeshInstance3D = null    ## los granos menudos esparcidos por la casilla
var _secas: Array[MeshInstance3D] = []
var _diluidas: Array[MeshInstance3D] = []
var _lanzador: Node = null                ## de quién cuelgan los hechizos en vuelo (ver `_physics_process`)


## Un hechizo de fuego que le pasa por encima la seca (27/12): la sal está a ras de suelo y una flecha vuela por arriba sin tocarla, así que
## el contacto de los hechizos no la alcanzaba. Solo mira mientras está diluida, y no para el hechizo.
func _physics_process(_delta: float) -> void:
	if _lanzador == null or not is_instance_valid(_lanzador):
		_lanzador = get_tree().get_first_node_in_group("spellcaster")
		if _lanzador == null:
			return
	for h in _lanzador.get_children():
		if h is HechizoVivo and (h as HechizoVivo).activo and (h as HechizoVivo).elemento in ["fuego", "magma"]:
			var p: Vector3 = (h as HechizoVivo).p
			if Terreno3D.celda_de(p) == celda and absf(p.y - global_position.y) <= ALTO_FUEGO:
				recibir_fuego(p, "vuelo")
				return


func _ready() -> void:
	add_to_group(GRUPO)
	add_to_group(QUIMICA.GRUPO)
	_montar()
	if Terreno3D.estados != null:
		Terreno3D.estados.cambio.connect(_al_cambiar_estado)
	actualizar()


## ¿Hay sal SECA (la que repele) en la casilla `c`?
static func hay_seca(arbol: SceneTree, c: Vector2i) -> bool:
	var s: SalNivel = en(arbol, c)
	return s != null and not s.diluida


## La pieza de sal de la casilla `c` (o null).
static func en(arbol: SceneTree, c: Vector2i) -> SalNivel:
	if arbol == null:
		return null
	for n in arbol.get_nodes_in_group(GRUPO):
		if n is SalNivel and not n.is_queued_for_deletion() and (n as SalNivel).celda == c:
			return n as SalNivel
	return null


func _al_cambiar_estado(c: Vector2i, _estado: String, _si: bool) -> void:
	if c == celda:
		actualizar()


## Lee el suelo de su casilla y se pone como le toque.
func actualizar() -> void:
	var mojada: bool = Terreno3D.es_agua(celda) or (Terreno3D.estados != null and Terreno3D.estados.tiene(celda, EstadosSuelo3D.MOJADA))
	set_physics_process(mojada)
	if mojada != diluida:
		diluida = mojada
		PlayLog.event("sal", {"celda": [celda.x, celda.y], "diluida": diluida})
	if _granos != null:
		_granos.visible = not diluida                # mojados se disuelven: la casilla ya no cierra el paso
	for m in _secas:
		m.visible = not diluida
	for m in _diluidas:
		m.visible = diluida


## El fuego la seca (regla de las piezas de `quimica3d`).
func recibir_fuego(_desde: Vector3, _causa: String) -> bool:
	if not diluida or Terreno3D.estados == null:
		return false
	Terreno3D.estados.poner(celda, EstadosSuelo3D.MOJADA, false)
	actualizar()
	return true


func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, _hechizo: Hechizo = null) -> void:
	if rune_data == null or Terreno3D.estados == null:
		return
	var elemento: String = Objetos.elemento_de(rune_data)
	if elemento == "agua":
		Terreno3D.estados.aplicar(celda, "agua")
		actualizar()
	elif elemento == "fuego":
		recibir_fuego(global_position, "hechizo")


func _montar() -> void:
	var lado: float = Terreno3D.casilla
	_montar_esparcida(lado)
	var modelo: Node3D = (load(RUTA_MODELO) as PackedScene).instantiate() as Node3D
	modelo.scale = Vector3.ONE * (lado / LADO_MODELO)
	add_child(modelo)
	var ranura: bool = forma == "ranura"
	_secas = _piezas(modelo, ["Raya"] if ranura else ["Monton", "Sueltos"])
	_diluidas = _piezas(modelo, ["RayaDiluida"] if ranura else ["MontonDiluido"])
	for m in _piezas(modelo, ["Losa", "Monton", "Sueltos", "MontonDiluido"] if ranura else ["Raya", "RayaDiluida"]):
		m.queue_free()
		m.visible = false
	for m in _secas:
		_encender(m)
	for m in _diluidas:
		_tenir(m, TINTE_DILUIDA)
		if ranura:                                   # hundida en el suelo: asoman tramos deshechos y no un tubo entero
			m.position.y -= m.get_aabb().end.y * RAYA_HUNDIDA
	for m in _piezas(modelo, ["Losa"]):
		_tenir(m, TINTE_LOSA)
	if ranura:
		rotation.y = PI * 0.5 if dir_txt in ["e", "o"] else 0.0
	else:
		modelo.rotation.y = float((celda.x * 7 + celda.y * 13) % 12) * TAU / 12.0      # dos montones seguidos no salen calcados


func _piezas(modelo: Node3D, nombres: Array) -> Array[MeshInstance3D]:
	var r: Array[MeshInstance3D] = []
	for n in nombres:
		var m: MeshInstance3D = modelo.find_child(n, true, false) as MeshInstance3D
		if m != null:
			r.append(m)
	return r


## La sal seca brilla un poco con SU textura: con un color liso se borraban las sombras entre grumos.
func _encender(m: MeshInstance3D) -> void:
	var mat: BaseMaterial3D = m.get_active_material(0).duplicate() as BaseMaterial3D
	mat.emission_enabled = true
	mat.emission = BRILLO_FRIO
	mat.emission_texture = mat.albedo_texture
	mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat.emission_energy_multiplier = BRILLO_GRUMOS
	m.set_surface_override_material(0, mat)


func _tenir(m: MeshInstance3D, tinte: Color) -> void:
	var mat: BaseMaterial3D = m.get_active_material(0).duplicate() as BaseMaterial3D
	mat.albedo_color = tinte
	m.set_surface_override_material(0, mat)


## Granos sueltos por toda la casilla: es lo que el gato no pisa.
func _montar_esparcida(lado: float) -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 2712 + celda.x * 31 + celda.y
	var grano := SphereMesh.new()                    # redondos como los grumos de la lámina: en cubos parecían confeti
	grano.radius = 0.016
	grano.height = 0.032
	grano.radial_segments = 7
	grano.rings = 4
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = grano
	mm.instance_count = 200
	for i in range(mm.instance_count):
		var b := Basis(Vector3.UP, azar.randf() * TAU).scaled(Vector3.ONE * (0.35 + 1.15 * pow(azar.randf(), 2.2)))      # muchos menudos y pocos gordos
		mm.set_instance_transform(i, Transform3D(b, Vector3(lado * azar.randf_range(-0.49, 0.49), 0.008, lado * azar.randf_range(-0.49, 0.49))))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = COLOR_SECA
	mat.roughness = 0.6
	mat.emission_enabled = true
	mat.emission = BRILLO_FRIO
	mat.emission_energy_multiplier = BRILLO_GRUMOS
	_granos = MultiMeshInstance3D.new()
	_granos.name = "Esparcida"
	_granos.multimesh = mm
	_granos.material_override = mat
	_granos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_granos)
