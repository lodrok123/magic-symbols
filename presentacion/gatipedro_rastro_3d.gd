class_name GatipedroRastro3D
extends Node3D
## EL RASTRO DEL GATIPEDRO (27/12/2026, docs/conceptos/gatipedro/FICHA.md §5): huellas pequeñas de humedad que alternan a izquierda y derecha del eje de
## marcha y, una vez por ciclo, la marca alargada de la lengua en el centro, algo por delante (se seca en ~8 s). Casi invisibles en seco; al salir del
## agua, nítidas y más duraderas. No pintan de ningún color: OSCURECEN el suelo que haya. Solo lo deja el gato de verdad (la copia no llama aquí).

const F := preload("res://enemigos/gatipedro/gatipedro_fichas.gd")
const NOMBRE: String = "GatipedroRastro3D"
const MAXIMO: int = 96

var huellas: int = 0             ## cuántas ha puesto (para las pruebas)
var mojadas: int = 0
var lenguas: int = 0
var _t: float = 0.0
var _lado: float = 1.0           ## la siguiente huella suelta: 1 a la izquierda, -1 a la derecha
var _capas: Dictionary = {}      ## nombre -> [MultiMeshInstance3D, ShaderMaterial, siguiente]

## Multiplica el color del suelo (blanco = no toca nada). `zarpa`: almohadilla y tres dedos hacia delante (+v); si no, un óvalo alargado.
const CODIGO: String = """
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float ahora = 0.0;
uniform float vida = 6.0;
uniform float fuerza = 0.2;
uniform bool zarpa = true;
varying float edad;
void vertex() {
	edad = ahora - INSTANCE_CUSTOM.x;
}
float mancha(vec2 p, vec2 centro, vec2 radio) {
	return 1.0 - smoothstep(0.75, 1.0, length((p - centro) / radio));
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float m;
	if (zarpa) {
		m = mancha(p, vec2(0.0, -0.3), vec2(0.72, 0.6));
		m = max(m, mancha(p, vec2(-0.6, 0.38), vec2(0.27, 0.3)));
		m = max(m, mancha(p, vec2(0.0, 0.66), vec2(0.27, 0.3)));
		m = max(m, mancha(p, vec2(0.6, 0.38), vec2(0.27, 0.3)));
	} else {
		m = 1.0 - smoothstep(0.55, 1.0, length(p));
	}
	float f = clamp((1.0 - edad / vida) * 2.0, 0.0, 1.0) * step(0.0, edad);
	ALBEDO = mix(vec3(1.0), vec3(0.27, 0.25, 0.23), m * f * fuerza);
}
"""

static func de(mundo: Node) -> GatipedroRastro3D:
	if mundo == null or not is_instance_valid(mundo) or not (mundo is Node3D):
		return null
	var n: Node = mundo.get_node_or_null(NOMBRE)
	if n is GatipedroRastro3D:
		return n as GatipedroRastro3D
	var r := GatipedroRastro3D.new()
	r.name = NOMBRE
	mundo.add_child(r)
	return r


func _init() -> void:
	top_level = true
	_capas["huella"] = _capa(F.RASTRO_HUELLA_S, 0.22, true)
	_capas["mojada"] = _capa(F.RASTRO_MOJADA_S, 0.95, true)
	_capas["lengua"] = _capa(F.RASTRO_LENGUA_S, 0.3, false)
	_capas["lengua_mojada"] = _capa(F.RASTRO_LENGUA_S, 0.75, false)


func _capa(vida: float, fuerza: float, zarpa: bool) -> Array:
	var sh := Shader.new()
	sh.code = CODIGO
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("vida", vida)
	mat.set_shader_parameter("fuerza", fuerza)
	mat.set_shader_parameter("zarpa", zarpa)
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.orientation = PlaneMesh.FACE_Y
	q.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = MAXIMO
	for i in range(MAXIMO):
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0, -100, 0)))
		mm.set_instance_custom_data(i, Color(-1000.0, 0.0, 0.0, 0.0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-2000, -20, -2000), Vector3(4000, 60, 4000))
	add_child(mi)
	return [mi, mat, 0]


func _process(delta: float) -> void:
	_t += delta
	for k in _capas:
		(_capas[k][1] as ShaderMaterial).set_shader_parameter("ahora", _t)


## Un ciclo de marcha: una pata a cada lado, una por delante de la otra, para que ciclo tras ciclo salga el paso alterno.
func apoyo(pos: Vector3, dir: Vector3, mojado: bool) -> void:
	var d: Vector3 = _plano(dir)
	huella(pos - d * 0.085, d, mojado)
	huella(pos + d * 0.085, d, mojado)


## Una pata, a un lado del eje de marcha (alterna sola).
func huella(pos: Vector3, dir: Vector3, mojado: bool) -> void:
	var d: Vector3 = _plano(dir)
	var lado: Vector3 = Vector3(d.z, 0, -d.x)
	_poner("mojada" if mojado else "huella", pos + lado * 0.11 * _lado, d, Vector2(0.085, 0.095))
	_lado = -_lado
	huellas += 1
	if mojado:
		mojadas += 1


func lengua(pos: Vector3, dir: Vector3, mojado: bool = false) -> void:
	_poner("lengua_mojada" if mojado else "lengua", pos, dir, Vector2(0.07, 0.19))
	lenguas += 1

func _plano(dir: Vector3) -> Vector3:
	var d := Vector3(dir.x, 0.0, dir.z)
	return d.normalized() if d.length() > 0.01 else Vector3(0, 0, 1)


func _poner(cual: String, pos: Vector3, dir: Vector3, tam: Vector2) -> void:
	var d: Vector3 = _plano(dir)
	var c: Array = _capas[cual]
	var mm: MultiMesh = (c[0] as MultiMeshInstance3D).multimesh
	var i: int = int(c[2])
	c[2] = (i + 1) % MAXIMO
	var b := Basis(Vector3.UP, atan2(d.x, d.z)).scaled_local(Vector3(tam.x, 1.0, tam.y))
	mm.set_instance_transform(i, Transform3D(b, pos + Vector3(0, 0.03, 0)))
	mm.set_instance_custom_data(i, Color(_t, 0.0, 0.0, 0.0))
