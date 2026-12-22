extends MeshInstance3D
## 22/12/2026 · LA HOJARASCA DEL SETO SECO: hojas ocres prendidas en sus ramas y un lecho de hojas caídas a sus pies, para que lo que arde se distinga de los helechos y los juncos verdes.
## Mismas hojas y colores que el sotobosque del acabado (`presentacion/acabado_bosque/sotobosque.gd`, `_hoja`). Solo dibujo: sin colisión ni sombra, y el `Reactivo3D` la tuesta y la quita
## con el seto (`tostar`, `quitar`). Las mallas se comparten: VARIANTES por modelo, no una por seto.

static var ACTIVA: bool = true
const VARIANTES: int = 4
const HOJAS_RAMA: int = 110
const HOJAS_SUELO: int = 60
const RADIO_SUELO: float = 1.0             ## u: hasta dónde llega el lecho (la casilla mide 2,3)
const OSCURA: Color = Color("a8713a")
const CLARA: Color = Color("e6c46a")
const CARBON: Color = Color(0.12, 0.10, 0.09)

static var _mallas: Dictionary = {}
static var _mat: StandardMaterial3D = null
var _propio: StandardMaterial3D = null


## `visual`: el modelo del seto, ya colocado; este nodo cuelga de su mismo padre.
func preparar(visual: Node3D, semilla: int) -> void:
	name = "Hojarasca"
	var v: int = posmod(semilla, VARIANTES)
	transform = Transform3D(visual.transform.basis.orthonormalized(), visual.transform.origin)      # sin la escala del modelo: las hojas miden siempre lo mismo
	var clave: String = "%s_%.2f_%d" % [String(visual.get_meta("id", "seto")), visual.transform.basis.get_scale().y, v]
	if not _mallas.has(clave):
		_mallas[clave] = _hacer(visual, transform, v)
	mesh = _mallas[clave]
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.roughness = 1.0
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = _mat


## 0 = seca … 1 = carbón.
func tostar(k: float) -> void:
	if k <= 0.0 and _propio == null:
		return
	if _propio == null:
		_propio = _mat.duplicate() as StandardMaterial3D
		material_override = _propio
	_propio.albedo_color = Color.WHITE.lerp(CARBON, clampf(k * 1.6, 0.0, 1.0))


static func _hacer(visual: Node3D, tf: Transform3D, v: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2212 + v * 977
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# prendidas en las ramas: en puntos de la propia malla, de media altura para arriba sobre todo
	var caras := PackedVector3Array()
	var inv: Transform3D = ((visual.get_parent() as Node3D).global_transform * tf).affine_inverse()
	var mallas: Array[Node] = visual.find_children("*", "MeshInstance3D", true, false)
	if visual is MeshInstance3D:
		mallas.append(visual)
	for n in mallas:
		var mi := n as MeshInstance3D
		if mi.mesh != null:
			for p in mi.mesh.get_faces():
				caras.append(inv * mi.global_transform * p)
	var alto: float = 0.1
	for p in caras:
		alto = maxf(alto, p.y)
	var puestas: int = 0
	var intentos: int = 0
	while caras.size() >= 3 and puestas < HOJAS_RAMA and intentos < HOJAS_RAMA * 12:
		intentos += 1
		var p: Vector3 = caras[rng.randi() % caras.size()]
		if p.y < alto * 0.25:
			continue
		var eje := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.7, 0.4), rng.randf_range(-1.0, 1.0)).normalized()
		_hoja(st, rng, p + eje * 0.05, eje, Vector3(rng.randf_range(-0.5, 0.5), 1.0, rng.randf_range(-0.5, 0.5)).normalized(), rng.randf_range(0.10, 0.17))
		puestas += 1
	# el lecho: más denso junto al pie, casi planas, alguna levantada
	for i in HOJAS_SUELO:
		var r: float = RADIO_SUELO * pow(rng.randf(), 0.7)
		var a: float = rng.randf() * TAU
		var d := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU)
		d.y = rng.randf_range(-0.05, 0.35) if rng.randf() < 0.35 else 0.0
		_hoja(st, rng, Vector3(cos(a) * r, rng.randf_range(0.02, 0.09), sin(a) * r), d.normalized(), Vector3.UP, rng.randf_range(0.08, 0.15))
	return st.commit()


static func _hoja(st: SurfaceTool, rng: RandomNumberGenerator, centro: Vector3, eje: Vector3, normal: Vector3, medio: float) -> void:
	var v: Vector3 = eje * medio
	var w: Vector3 = eje.cross(normal).normalized() * medio * 0.46
	var color: Color = OSCURA.lerp(CLARA, rng.randf()).srgb_to_linear()
	for lado in [-1.0, 1.0]:
		for p: Vector3 in [-v, w * lado, v]:
			st.set_normal(Vector3.UP)
			st.set_color(color if lado > 0.0 else color.darkened(0.17))
			st.add_vertex(centro + p)
