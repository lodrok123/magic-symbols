class_name BrilloTapa3D
extends Node3D
## 7.º encargo (Pablo: «quita el brillo inicial; haría un brillo sutil dorado en el contorno de la tapa»). El cofre LEGENDARIO en reposo ya no echa la columna de luz, el halo del suelo ni
## la luz amarilla: lleva un HILO de luz dorada a lo largo de la junta donde la tapa encuentra el cuerpo, que respira despacio, y una luz muy tenue de corto alcance.
## 8.º encargo: el hilo sigue el perímetro REAL de la base de la tapa (envolvente convexa de los vértices de su malla, metida METIDO hacia dentro, nunca por fuera de la silueta); tiene un
## núcleo de ~1 cm con caída suave a cero a los ~3 cm y sus extremos se desvanecen en las esquinas. Lleva prueba de profundidad: el propio cofre tapa lo que no se ve.
## Es hija de la TAPA, así que la sigue cuando tiembla o gira. Habla el mismo idioma que `VfxCalidad3D.columna_luz` (hijos «haz» con parámetro `apagado` y «luz»): `apagar` y `encendida`
## de VfxCalidad3D valen tal cual, de modo que `CofrePuzle.columna` puede ser indistintamente la columna de siempre o esto.

static var BRILLO_TAPA_LEGENDARIO := true         ## false: vuelve la columna de luz de siempre (solo calidad legendaria)
const NUCLEO := 0.01                              ## m: grosor del núcleo del hilo (plena luz)
const CAIDA := 0.03                               ## m: distancia (hacia arriba y hacia abajo) a la que la luz llega a cero
const METIDO := 0.01                              ## m: lo que se mete el hilo hacia dentro del perímetro de la base de la tapa
const BANDA_BASE := 0.03                          ## m: los vértices de la tapa más bajos que esto (sobre su punto más bajo) definen el perímetro de la base
const EXTREMO := 0.05                             ## m: tramo en el que el hilo se desvanece al llegar a una esquina
const ESQUINA_GRADOS := 30.0                      ## giro del perímetro a partir del cual un vértice cuenta como esquina
const ENERGIA := 0.35                             ## multiplicador del color de la tira (aditiva): en reposo, el máximo de la respiración
const ENERGIA_LUZ := 0.22                         ## luz tenue para que la sala oscura lea que hay luz dentro
const ALCANCE_LUZ := 1.3                          ## m
const PERIODO := 2.5                              ## s de cada respiración
const RESPIRA_MIN := 0.35                         ## fracción de la intensidad en lo más bajo de la respiración

const CODIGO := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform vec4 color : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform float energia = 1.0;
uniform float apagado = 0.0;
uniform float nucleo = 0.01;
uniform float caida = 0.03;
void fragment() {
	float d = abs(UV.y * 2.0 - 1.0) * caida;
	float f = 1.0 - smoothstep(nucleo * 0.5, caida, d);
	f = f * f * f;
	ALBEDO = color.rgb * energia * f * COLOR.r * (1.0 - apagado);
	ALPHA = 1.0;
}
"
static var _shader: Shader = null

var nivel: float = 1.0                            ## multiplicador externo (la ceremonia lo sube en cada sacudida y lo baja al hundirse)
var fijo: float = -1.0                            ## >= 0: congela la respiración en ese punto 0..1 (capturas y pruebas)
var _t: float = 0.0
var _mat: ShaderMaterial = null
var _luz: OmniLight3D = null


## ¿Tiene este controlador de cofre una tapa donde colgar la tira?
static func admite(ctrl: Object) -> bool:
	return ctrl != null and ctrl.get("_tapa") is Node3D


## Crea la tira en la tapa de `ctrl` (un Cofre3D). null si no hay tapa.
static func crear(ctrl: Object, color: Color) -> BrilloTapa3D:
	if not admite(ctrl):
		return null
	var tapa: Node3D = ctrl.get("_tapa") as Node3D
	var b := BrilloTapa3D.new()
	b.name = "BrilloTapa"
	tapa.add_child(b)
	b._montar(tapa, color)
	return b


## Perímetro de la base de la tapa en su espacio local: [polígono convexo (PackedVector2Array x,z) metido METIDO, y de la base, caja completa de la tapa].
static func perimetro(tapa: Node3D) -> Array:
	var a_local: Transform3D = tapa.global_transform.affine_inverse()
	var mallas: Array = tapa.find_children("*", "MeshInstance3D", true, false)
	if tapa is MeshInstance3D:
		mallas.push_front(tapa)
	var puntos: Array = []                         # Vector3 en local de la tapa
	for mi in mallas:
		var m := mi as MeshInstance3D
		if m.mesh == null or m.get_parent() is BrilloTapa3D:
			continue
		var tr: Transform3D = a_local * m.global_transform
		for s in m.mesh.get_surface_count():
			var v = m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			if v is PackedVector3Array:
				for p: Vector3 in v:
					puntos.append(tr * p)
	if puntos.is_empty():
		return [PackedVector2Array([Vector2(-0.4, -0.3), Vector2(0.4, -0.3), Vector2(0.4, 0.3), Vector2(-0.4, 0.3)]), 0.0, AABB(Vector3(-0.4, 0.0, -0.3), Vector3(0.8, 0.3, 0.6))]
	var caja := AABB(puntos[0], Vector3.ZERO)
	for p: Vector3 in puntos:
		caja = caja.expand(p)
	var base: PackedVector2Array = PackedVector2Array()
	for p: Vector3 in puntos:
		if p.y <= caja.position.y + BANDA_BASE:
			base.append(Vector2(p.x, p.z))
	var casco: PackedVector2Array = Geometry2D.convex_hull(base)
	if casco.size() > 1 and casco[0].is_equal_approx(casco[casco.size() - 1]):
		casco.remove_at(casco.size() - 1)
	if casco.size() >= 3:
		var dentro: Array = Geometry2D.offset_polygon(casco, -METIDO, Geometry2D.JOIN_MITER)
		if not dentro.is_empty() and (dentro[0] as PackedVector2Array).size() >= 3:
			casco = dentro[0]
	return [casco, caja.position.y, caja]


func _montar(tapa: Node3D, color: Color) -> void:
	var per: Array = perimetro(tapa)
	var poli: PackedVector2Array = per[0]
	var yb: float = per[1]
	var caja: AABB = per[2]
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODIGO
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	_mat.set_shader_parameter("color", Color(color.r, color.g, color.b, 1.0))
	_mat.set_shader_parameter("energia", ENERGIA)
	_mat.set_shader_parameter("apagado", 0.0)
	_mat.set_shader_parameter("nucleo", NUCLEO)
	_mat.set_shader_parameter("caida", CAIDA)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = poli.size()
	var esquina: Array = []
	for i in n:
		var u: Vector2 = (poli[i] - poli[(i + n - 1) % n]).normalized()
		var w: Vector2 = (poli[(i + 1) % n] - poli[i]).normalized()
		esquina.append(rad_to_deg(u.angle_to(w)) > ESQUINA_GRADOS or rad_to_deg(u.angle_to(w)) < -ESQUINA_GRADOS)
	for i in n:
		var p: Vector2 = poli[i]
		var q: Vector2 = poli[(i + 1) % n]
		var largo: float = p.distance_to(q)
		if largo < 0.001:
			continue
		var s: float = minf(EXTREMO, largo * 0.5)
		var f0: float = 0.0 if esquina[i] else 1.0
		var f1: float = 0.0 if esquina[(i + 1) % n] else 1.0
		var cortes: Array = [[0.0, f0], [s / largo, 1.0], [1.0 - s / largo, 1.0], [1.0, f1]]
		for k in 3:
			var a: Array = cortes[k]
			var b: Array = cortes[k + 1]
			var pa: Vector2 = p.lerp(q, float(a[0]))
			var pb: Vector2 = p.lerp(q, float(b[0]))
			var v: Array = [Vector3(pa.x, yb - CAIDA, pa.y), Vector3(pb.x, yb - CAIDA, pb.y), Vector3(pb.x, yb + CAIDA, pb.y), Vector3(pa.x, yb + CAIDA, pa.y)]
			var uv: Array = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
			var fa := Color(float(a[1]), 0, 0, 1)
			var fb := Color(float(b[1]), 0, 0, 1)
			var col: Array = [fa, fb, fb, fa]
			for j: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(col[j])
				st.set_uv(uv[j])
				st.add_vertex(v[j])
	var haz := MeshInstance3D.new()
	haz.name = "haz"
	haz.mesh = st.commit()
	haz.material_override = _mat
	haz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(haz)
	_luz = OmniLight3D.new()
	_luz.name = "luz"
	_luz.light_color = color
	_luz.light_energy = ENERGIA_LUZ
	_luz.omni_range = ALCANCE_LUZ
	_luz.shadow_enabled = false
	_luz.position = caja.get_center() + Vector3(0.0, 0.05, 0.0)
	add_child(_luz)
	_actualizar()


## 0..1: la respiración (RESPIRA_MIN .. 1) en este instante.
func respiracion() -> float:
	var w: float = float(fijo) if fijo >= 0.0 else 0.5 + 0.5 * sin(TAU * _t / PERIODO)
	return RESPIRA_MIN + (1.0 - RESPIRA_MIN) * w


## Intensidad total ahora mismo (respiración × nivel).
func intensidad() -> float:
	return respiracion() * nivel


func _process(delta: float) -> void:
	_t += delta
	_actualizar()


func _actualizar() -> void:
	if _mat == null:
		return
	var k: float = intensidad()
	var apagado: float = float(_mat.get_shader_parameter("apagado"))
	_mat.set_shader_parameter("energia", ENERGIA * k)
	if _luz != null:
		_luz.light_energy = ENERGIA_LUZ * k * (1.0 - apagado)
