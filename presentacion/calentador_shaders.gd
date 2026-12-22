class_name CalentadorShaders
extends Node3D
## 20/12/2026 · COMPILAR TODOS LOS SHADERS DETRÁS DEL VELO DE CARGA (propuesta de optimización, punto 1; Pablo: «Sí, el punto 1»).
## Godot compila un shader (y sus «pipelines») la primera vez que lo dibuja. Lo que nace en pleno juego (la carga del hechizo en la mano, la estela, los
## impactos, el calor que distorsiona) daba esa primera vez un fotograma de 50 ms a varios segundos (herramientas/medir_primer_hechizo.gd: 29 pipelines al
## apuntar la primera vez, 30 al lanzar; un fotograma de 4,3 s al estrenar el calor de un impacto en el Bosque 01).
## Este nodo dibuja, mientras el velo de «Preparando efectos…» tapa la pantalla, un cuadradito delante de la cámara con CADA shader espacial del juego
## (los .gdshader de CARPETAS y los que se escriben en código y se guardan, como los de apuntar), durante FOTOGRAMAS fotogramas, y se borra.
## Los shaders se quedan retenidos (`_retenidos`) para que Godot no los suelte y tenga que volver a compilarlos al viajar a otro nivel.
## No cambia nada de lo que se ve: el velo es opaco y los cuadraditos desaparecen antes de que se levante (el velo dura al menos 10 fotogramas).

const CARPETAS: Array[String] = ["res://presentacion", "res://jugador", "res://enemigos", "res://magia", "res://mundo"]
const FOTOGRAMAS: int = 3
const LADO: float = 0.02            ## m: lo justo para que se dibuje

## Interruptor (las pruebas que cuentan nodos o miden la carga pueden apagarlo).
static var ACTIVO: bool = true
static var _retenidos: Array[Shader] = []
static var _rutas: PackedStringArray = []

var _quedan: int = FOTOGRAMAS
var _mallas: Array[MeshInstance3D] = []


## Cuelga un calentador de `padre`. Devuelve el nodo (o null si está apagado).
static func calentar(padre: Node) -> CalentadorShaders:
	if not ACTIVO or padre == null:
		return null
	var c := CalentadorShaders.new()
	c.name = "CalentadorShaders"
	padre.add_child(c)
	return c


## Todos los .gdshader espaciales de CARPETAS (se buscan una vez por sesión).
static func rutas() -> PackedStringArray:
	if _rutas.is_empty():
		for carpeta in CARPETAS:
			_buscar(carpeta, _rutas)
		_rutas.sort()
	return _rutas


static func _buscar(carpeta: String, out: PackedStringArray) -> void:
	for f in ResourceLoader.list_directory(carpeta):
		var nombre: String = String(f)
		if nombre.ends_with("/"):
			_buscar(carpeta.path_join(nombre.trim_suffix("/")), out)
		elif nombre.get_extension() == "gdshader":
			out.append(carpeta.path_join(nombre))


## Los shaders que se escriben en código y se guardan en una variable estática (los de apuntar): se estrenan igual.
static func shaders_de_codigo() -> Array[Shader]:
	var out: Array[Shader] = []
	for cual in ["carga", "casilla", "disco", "fantasma", "cinta"]:
		var s: Shader = Apuntado3D._shader(cual)
		if s != null:
			out.append(s)
	var halo: Shader = CARGA_TOY._halo_con_profundidad()
	if halo != null:
		out.append(halo)
	for s in INTRO_FRONTERA.shaders():                   # 20/12 (punto 5): los de la intro del Xigantón (roca, vínculo, fondo, onda)
		out.append(s as Shader)
	for s in ElementalJefe.shaders_de_codigo():          # 22/12/2026: raíces, rama del barrido, aliento y núcleo del Xigantón (antes se compilaban en cada ataque)
		out.append(s)
	return out

const CARGA_TOY := preload("res://presentacion/vfx/toy/carga_toy.gd")
const INTRO_FRONTERA := preload("res://enemigos/intro_frontera.gd")


func _ready() -> void:
	top_level = true
	var shaders: Array[Shader] = []
	for r in rutas():
		var s: Shader = load(r) as Shader
		if s != null and s.get_mode() == Shader.MODE_SPATIAL:
			shaders.append(s)
	shaders.append_array(shaders_de_codigo())
	var quad := QuadMesh.new()
	quad.size = Vector2(LADO, LADO)
	for s in shaders:
		if not _retenidos.has(s):
			_retenidos.append(s)
		var mat := ShaderMaterial.new()
		mat.shader = s
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = mat
		mi.extra_cull_margin = 16384.0          # que ningún recorte lo deje sin dibujar
		add_child(mi)
		_mallas.append(mi)
	_colocar()
	_encender_sonda()
	print("CalentadorShaders: %d shaders delante de la cámara" % _mallas.size())


## 21/12/2026 · SONDAS DE REFLEJO (tirón de ~100 ms en la cueva al cruzar por primera vez el borde de su ReflectionProbe, hacia la arena del Xigantón: 235
## pipelines de superficie y 164 de especialización y ningún nodo nuevo; con la sonda oculta no hay tirón; herramientas/medir_tirones_andar.gd). Lo que cae dentro de
## una sonda de reflejo se dibuja con otra versión de su material, que se compila la primera vez que algo entra en ella. Si el nivel tiene alguna sonda, mientras dura
## el velo se enciende otra, temporal, que cubre todo el nivel, para que todo estrene esa versión detrás del velo. Se borra con el calentador y no queda en el nivel.
## Interruptor: false vuelve a como estaba.
const SONDA_TEMPORAL: bool = true
const LADO_SONDA_TEMPORAL: float = 4000.0
var _sonda: ReflectionProbe = null


func _encender_sonda() -> void:
	if not SONDA_TEMPORAL or not is_inside_tree():
		return
	if get_tree().root.find_children("*", "ReflectionProbe", true, false).is_empty():
		return
	_sonda = ReflectionProbe.new()
	_sonda.name = "SondaTemporalCalentador"
	_sonda.size = Vector3.ONE * LADO_SONDA_TEMPORAL
	_sonda.update_mode = ReflectionProbe.UPDATE_ONCE
	add_child(_sonda)
	var cam: Camera3D = get_viewport().get_camera_3d() if get_viewport() != null else null
	if cam != null:
		_sonda.global_position = cam.global_position


## Delante de la cámara activa, a 1 m, en una rejilla pequeña: dentro de la vista, tapado por el velo.
func _colocar() -> void:
	var cam: Camera3D = get_viewport().get_camera_3d() if get_viewport() != null else null
	if cam == null:
		return
	var base: Transform3D = cam.global_transform
	var lado: int = int(ceil(sqrt(float(maxi(_mallas.size(), 1)))))
	for i in _mallas.size():
		var x: float = (float(i % lado) - 0.5 * lado) * LADO * 1.5
		var y: float = (float(i / lado) - 0.5 * lado) * LADO * 1.5
		_mallas[i].global_transform = Transform3D(base.basis, base * Vector3(x, y, -(cam.near + 1.0)))


func _process(_delta: float) -> void:
	_colocar()                                 # la cámara puede moverse mientras carga
	_quedan -= 1
	if _quedan <= 0:
		queue_free()


## Cuántos shaders se estrenan (para la prueba).
func cuantos() -> int:
	return _mallas.size()
