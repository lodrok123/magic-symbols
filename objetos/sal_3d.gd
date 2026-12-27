class_name SalNivel
extends Node3D
## LA SAL DEL NIVEL (27/12/2026, docs/conceptos/gatipedro/FICHA.md §4 y §7; lámina 02). Espanta al Gatipedro. Mid no la lleva: está puesta en el mapa.
##
## CÓMO SE ESCRIBE EN UN MAPA (una casilla por pieza):
##   ; pieza s1 sal 4 7                           un cuenco de piedra oscura con sal blanca (`forma=cuenco`, por defecto)
##   ; pieza s2 sal 5 7 forma=ranura dir=n        una raya de sal a lo ancho de la casilla, para umbrales; `dir` es hacia dónde se cruza
##                                                (n/s: la raya va de este a oeste; e/o: de norte a sur)
##
## Dos estados, y los manda el SUELO de su casilla: SECA (blanca, repele) y DILUIDA (pasta gris, deja cruzar). Diluida = su casilla está mojada o es
## agua; seca = no. Le llega el agua por cualquier vía (hechizo, estornudo del gato, agua del mapa) y el fuego la vuelve a secar (la evapora).
## No bloquea ni a Mid ni a los hechizos. Al Gatipedro, seca, le cierra la casilla entera como una pared (27/12): por eso hay granos
## sueltos por toda ella.

const QUIMICA := preload("res://mundo/quimica_entorno_3d.gd")
const GRUPO: String = "sal_nivel"
const ALTO_FUEGO: float = 2.0                  ## u sobre el suelo a las que el fuego que pasa aún la seca
const COLOR_SECA: Color = Color(0.96, 0.95, 0.92)
const COLOR_DILUIDA: Color = Color(0.2, 0.22, 0.26)
const COLOR_PIEDRA: Color = Color(0.46, 0.44, 0.42)
const BRILLO_SECA: float = 0.55                ## la sal seca se lee a simple vista en la cueva; diluida no brilla

var celda: Vector2i = Vector2i.ZERO
var forma: String = "cuenco"              ## "cuenco" o "ranura"
var dir_txt: String = "n"
var diluida: bool = false
var _mat_sal: StandardMaterial3D = null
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
	if _mat_sal != null:
		_mat_sal.albedo_color = COLOR_DILUIDA if diluida else COLOR_SECA
		_mat_sal.roughness = 0.85 if diluida else 0.35
		_mat_sal.emission_enabled = not diluida
		_mat_sal.emission = COLOR_SECA
		_mat_sal.emission_energy_multiplier = BRILLO_SECA * (0.6 if forma == "ranura" else 1.0)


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
	_mat_sal = StandardMaterial3D.new()
	var piedra := StandardMaterial3D.new()
	piedra.albedo_color = COLOR_PIEDRA
	piedra.roughness = 0.95
	var lado: float = Terreno3D.casilla
	_montar_esparcida(lado)
	if forma == "ranura":
		_montar_reguero(lado)
		rotation.y = PI * 0.5 if dir_txt in ["e", "o"] else 0.0
		return
	var cuenco := CylinderMesh.new()                             # piedra baja y ancha
	cuenco.top_radius = 0.55
	cuenco.bottom_radius = 0.42
	cuenco.height = 0.14
	cuenco.radial_segments = 16
	_poner(cuenco, piedra, Vector3(0, 0.07, 0))
	var borde := TorusMesh.new()                                 # el labio de piedra: es un cuenco, no un plato
	borde.inner_radius = 0.45
	borde.outer_radius = 0.6
	borde.rings = 16
	borde.ring_segments = 6
	_poner(borde, piedra, Vector3(0, 0.17, 0))
	var monton := CylinderMesh.new()
	monton.top_radius = 0.06
	monton.bottom_radius = 0.42
	monton.height = 0.24
	monton.radial_segments = 9
	_poner(monton, _mat_sal, Vector3(0, 0.26, 0))
	for i in range(8):
		var a: float = TAU * float(i) / 8.0
		_cristal(0.08, Vector3(cos(a) * 0.34, 0.18, sin(a) * 0.34), float(i))
	_cristal(0.1, Vector3(0.0, 0.38, 0.0), 0.5)


## Granos sueltos por toda la casilla: es lo que el gato no pisa.
func _montar_esparcida(lado: float) -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 2712 + celda.x * 31 + celda.y
	var grano := BoxMesh.new()
	grano.size = Vector3(0.03, 0.012, 0.03)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = grano
	mm.instance_count = 420
	for i in range(mm.instance_count):
		var b := Basis(Vector3.UP, azar.randf() * TAU).scaled(Vector3.ONE * azar.randf_range(0.5, 1.5))
		mm.set_instance_transform(i, Transform3D(b, Vector3(lado * azar.randf_range(-0.49, 0.49), 0.008, lado * azar.randf_range(-0.49, 0.49))))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Esparcida"
	mi.multimesh = mm
	mi.material_override = _mat_sal
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## La raya de sal echada en el suelo: a ras (menos de 3 cm), de bordes irregulares y con granos sueltos alrededor. De pared a pared de su casilla.
func _montar_reguero(lado: float) -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 1227
	const TRAMOS: int = 40
	var arriba: Array[float] = []
	var abajo: Array[float] = []
	for i in range(TRAMOS + 1):
		arriba.append(-azar.randf_range(0.035, 0.15))
		abajo.append(azar.randf_range(0.035, 0.15))
	_granular(_mat_sal)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in range(TRAMOS):
		var x0: float = lado * (float(i) / TRAMOS - 0.5)
		var x1: float = lado * (float(i + 1) / TRAMOS - 0.5)
		# Lomo en el centro y bordes pegados al suelo.
		for par in [[arriba[i], arriba[i + 1], 0.004, 0.018], [abajo[i], abajo[i + 1], 0.004, 0.018]]:
			var za := Vector3(x0, par[2], par[0])
			var zb := Vector3(x1, par[2], par[1])
			var ca := Vector3(x0, par[3], 0.0)
			var cb := Vector3(x1, par[3], 0.0)
			var cara: Array = [za, zb, cb, za, cb, ca] if float(par[0]) < 0.0 else [ca, cb, zb, ca, zb, za]
			for v in cara:
				st.add_vertex(v)
	_poner(st.commit(), _mat_sal, Vector3.ZERO)
	var grano := BoxMesh.new()
	grano.size = Vector3(0.022, 0.014, 0.022)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = grano
	mm.instance_count = 170
	for i in range(mm.instance_count):
		var z: float = azar.randfn(0.0, 0.09)
		var b := Basis(Vector3.UP, azar.randf() * TAU).scaled(Vector3.ONE * azar.randf_range(0.5, 1.4))
		mm.set_instance_transform(i, Transform3D(b, Vector3(lado * azar.randf_range(-0.5, 0.5), 0.016 if absf(z) < 0.08 else 0.007, z)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _mat_sal
	add_child(mi)


## Moteado de grano sobre la sal de la raya: sin él, a ras de suelo se lee como una tira de papel.
func _granular(mat: StandardMaterial3D) -> void:
	var ruido := FastNoiseLite.new()
	ruido.seed = 1227
	ruido.noise_type = FastNoiseLite.TYPE_CELLULAR
	ruido.frequency = 0.12
	var rampa := Gradient.new()
	rampa.colors = PackedColorArray([Color(0.5, 0.5, 0.5), Color(1.0, 1.0, 1.0)])
	var tex := NoiseTexture2D.new()
	tex.width = 128
	tex.height = 128
	tex.seamless = true
	tex.noise = ruido
	tex.color_ramp = rampa
	mat.albedo_texture = tex
	mat.emission_texture = tex
	mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE * 2.5


func _cristal(tam: float, pos: Vector3, giro: float) -> void:
	var c := BoxMesh.new()
	c.size = Vector3.ONE * tam
	_poner(c, _mat_sal, pos)
	(get_child(get_child_count() - 1) as MeshInstance3D).rotation = Vector3(0.6, giro, 0.6)

func _poner(malla: Mesh, mat: Material, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
