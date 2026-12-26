extends Node3D
## 26/12/2026 · EL FUEGO DEL SURCO: llamas bajas que corren por el surco de la víbora y la sacan ardiendo. SOLO DIBUJO (no quema a nadie).
## Sale del muro de fuego (`presentacion/vfx/toy/muro_llamas*`): el mismo molde de lengua y el mismo rizo, pero con paleta propia sin amarillo (rojos y naranjas),
## lecho de ascuas en parches redondos irregulares (sin placa) y el reguero siguiendo una línea cualquiera. Sin `class_name`: se usa con `preload`.
## Coordenadas de mundo (`top_level`). Todo se crea en `_ready`; después solo se mueven instancias y uniformes.
##
##   prender(p)              la tierra prende: brote corto de llamas bajas (se consume solo)
##   seguir(puntos)          cada fotograma, con la línea actualizada; crece hacia el último punto
##   reventon(p)             estallido de ~0,35 s por donde sale la víbora
##   apagar(s, ahogada)      bajan y mueren y queda ascua; `ahogada`: de golpe, con humo pardo
##   limpiar()  /  activo()

const SoltarMateriales = preload("res://presentacion/soltar_materiales.gd")

const PASO: float = 0.25                ## u entre grupos de llamas (26/12: era 0,17; con un tercio menos se ven sueltas y no una alfombra)
const PASO_CUERPO: float = 0.24         ## u sobre el cuerpo
const MUESTRAS: int = 33
const CUPO_GRUPOS: int = 32             ## grupos a la vez (5,4 u de reguero; si la línea es más larga se ve el último tramo)
const POR_GRUPO: int = 4                ## una alta en el centro, dos bajas a los lados y (uno de cada tres) una brasa
const PUNTA_N: int = 4                  ## lenguas fijas en la punta que avanza
const BROTE_N: int = 7
const BROTE_S: float = 0.75
const REVENTON_N: int = 13
const REVENTON_S: float = 0.38
const CHISPAS_N: int = 18
const CHISPAS_S: float = 0.6
const HUMO_N: int = 10
const HUMO_S: float = 0.8
const ENFRIA_S: float = 1.0
const ASCUA_Y: float = 0.085            ## el lecho, en la zanja que deja la víbora: asoma entre los caballones (miden 0,145 u)
const LUZ_ENERGIA: float = 0.9
const LUZ_ALCANCE: float = 1.9
const APAGADA_Y: Transform3D = Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)

## La línea del reguero va al sombreador como `MUESTRAS` puntos repartidos por igual: las instancias no se tocan nunca y la CPU solo remuestrea.
const CODIGO_LINEA: String = "
uniform bool en_linea = false;
uniform vec3 linea[33];
uniform float largo = 0.0;
uniform float s0 = 0.0;
uniform float paso = 0.17;
uniform int cupo = 32;

float azar(float k) { return fract(sin(k * 12.9898 + 4.1) * 43758.5453); }
vec3 en(float s) {
	float x = clamp(s / max(largo, 0.0001), 0.0, 1.0) * 32.0;
	int i = int(min(floor(x), 31.0));
	return mix(linea[i], linea[i + 1], x - float(i));
}
// Grupo número `i` de los visibles: su número fijo en el reguero (no resbala aunque la cola se vaya comiendo).
float grupo(float i) {
	float primero = max(ceil(s0 / paso), floor((largo + s0) / paso) - float(cupo - 1));
	return primero + i;
}
"

const CODIGO_LLAMA: String = "
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, fog_disabled;
%s
uniform float vida = 1.0;
varying vec3 local;
varying float fase;
varying float brasa;

void vertex() {
	float y = clamp(VERTEX.y + 0.5, 0.0, 1.0);
	vec2 radial = VERTEX.xz;
	fase = INSTANCE_CUSTOM.x * TAU;
	float chispa = 0.0;
	float radio = 1.0;
	float alto = 1.0;
	vec3 ancla = vec3(0.0);
	if (en_linea) {
		// x = papel (0 centro, 1 y 2 lados, 3 brasa, 4 a 7 la punta) · y = grupo
		int papel = int(INSTANCE_CUSTOM.x + 0.5);
		float k = grupo(INSTANCE_CUSTOM.y);
		float s = k * paso - s0;
		float d = largo - s;
		float nace = smoothstep(-0.04, 0.22, d) * smoothstep(-0.06, 0.2, s) * step(d, largo + 0.07);
		float punta = 1.0 - smoothstep(0.15, 0.95, d);
		float r1 = azar(k);
		float r2 = azar(k + 101.0);
		float r3 = azar(k + 211.0);
		vec3 dir = en(s + 0.08) - en(s - 0.08);
		dir = length(dir) > 0.0001 ? normalize(dir) : vec3(1.0, 0.0, 0.0);
		vec3 traves = vec3(-dir.z, 0.0, dir.x);
		ancla = en(s) + vec3(0.0, 0.05, 0.0);
		if (papel == 0) {
			fase = fract(k * 0.618) * TAU;
			ancla += traves * (r1 - 0.5) * 0.12 + dir * (r2 - 0.5) * 0.1;
			radio = (0.085 + 0.045 * r2) * nace;
			alto = (0.38 + 0.26 * r3 * r3 + 0.1 * punta) * nace;
		} else if (papel < 3) {
			float signo = papel == 1 ? 1.0 : -1.0;
			float a = papel == 1 ? r1 : r2;
			float b = papel == 1 ? r3 : r1;
			fase = fract(k * (papel == 1 ? 0.381 : 0.773) + 0.3) * TAU;
			ancla += traves * signo * (0.07 + 0.11 * a) + dir * (b - 0.5) * 0.14;
			radio = (0.045 + 0.04 * b) * nace * step(0.18, fract(a * 7.3));
			alto = (0.18 + 0.24 * b * b + 0.06 * punta) * nace;
		} else if (papel == 3) {
			fase = fract(k * 0.29) * TAU;
			ancla.y += 0.03;
			chispa = 1.0;
			radio = 0.02 * nace * step(2.0, mod(k, 3.0));
			alto = 0.045 * nace;
		} else {
			// La punta que avanza: siempre en el último punto, para que no salte de grupo en grupo.
			vec3 fin = linea[32];
			vec3 hacia = fin - en(largo - 0.2);
			hacia = length(hacia) > 0.0001 ? normalize(hacia) : vec3(1.0, 0.0, 0.0);
			vec3 cruz = vec3(-hacia.z, 0.0, hacia.x);
			float brota = smoothstep(0.0, 0.3, largo + s0);
			float atras = papel == 4 ? 0.0 : (papel == 5 ? -0.09 : (papel == 6 ? -0.13 : 0.09));
			float lado = papel == 5 ? 0.16 : (papel == 6 ? -0.17 : 0.0);
			fase = fract(float(papel) * 0.37) * TAU;
			ancla = fin + hacia * atras + cruz * lado + vec3(0.0, 0.02, 0.0);
			radio = (papel == 4 ? 0.14 : (papel == 7 ? 0.075 : 0.1)) * brota;
			alto = (papel == 4 ? 0.7 : (papel == 5 ? 0.5 : (papel == 6 ? 0.42 : 0.26))) * brota;
		}
	}
	float t = TIME * 1.25;
	float onda = 6.7 * y - 3.8 * t + fase;
	float pulso = 1.0 + 0.13 * sin(6.3 * t + fase) + 0.07 * sin(10.1 * t - fase);
	// Al apagarse no encogen todas a la vez: cada una tiene su momento.
	float f = clamp(vida * 1.9 - 0.9 * fract(fase * 1.7), 0.0, 1.0);
	local = vec3(radial.x, y, radial.y);
	brasa = -1.0;
	if (chispa > 0.5) {
		// Brasa suelta que sube desde el reguero.
		float edad = fract(t * 0.8 + fase / TAU);
		float tam = smoothstep(0.0, 0.1, edad) * (1.0 - smoothstep(0.45, 0.9, edad)) * step(0.99, vida);
		VERTEX.xz = radial * tam + vec2(sin(fase) * 1.6 + sin(edad * 9.0 + fase), cos(fase) * 1.6) * edad * 3.0;
		VERTEX.y = edad * 17.0 + (y - 0.5) * tam * 0.9;
		brasa = edad;
	} else {
		// Pie recogido (sin bulbo), panza baja y cola que se afila.
		float r = (0.5 + 0.5 * smoothstep(0.0, 0.24, y)) * (1.0 - smoothstep(0.18, 1.08, y)) * (1.0 - y * y * y * y);
		r *= 1.0 + 0.22 * sin(onda) * y + 0.14 * sin(15.0 * y - 5.2 * t + fase) * y;
		float curva = y * (0.6 * sin(8.4 * y - 3.45 * t + fase) + 0.34 * sin(1.7 * t + fase * 2.0));
		vec2 centro = vec2(curva, 0.32 * y * cos(onda * 0.81 + fase));
		VERTEX.xz = (radial * r + centro) * sqrt(f);
		VERTEX.y = y * f * pulso * (1.0 + 0.14 * sin(4.0 * radial.x + 3.0 * radial.y + onda) * sin(PI * y));
	}
	if (en_linea) {
		VERTEX = VERTEX * vec3(radio, alto, radio) + ancla;
		NORMAL = normalize(NORMAL / vec3(max(radio, 0.001), max(alto, 0.001), max(radio, 0.001)));
	}
}

void fragment() {
	float t = TIME * 1.25;
	float u = local.y;
	float a = atan(local.z, local.x);
	float de_frente = abs(dot(normalize(NORMAL), VIEW));
	float veta = sin(3.0 * a + 9.0 * u - 6.0 * t + fase) * 0.6 + sin(5.0 * a - 15.0 * u + 9.0 * t) * 0.4;
	float calor = 0.97 - 1.18 * u + 0.21 * veta - 0.66 * (1.0 - de_frente);
	// Sin amarillo: el verde lineal no pasa de 0,23.
	vec3 c = mix(vec3(0.23, 0.004, 0.001), vec3(0.72, 0.022, 0.002), smoothstep(0.02, 0.14, calor));
	c = mix(c, vec3(1.0, 0.07, 0.003), smoothstep(0.34, 0.46, calor));
	c = mix(c, vec3(1.04, 0.22, 0.005), smoothstep(0.66, 0.78, calor));
	float alfa = 0.96 * smoothstep(0.0, 0.34, de_frente) * smoothstep(-0.01, 0.24, u);
	alfa *= 1.0 - smoothstep(0.74, 1.0, u - 0.1 * veta);
	if (brasa >= 0.0) {
		c = mix(vec3(1.05, 0.23, 0.006), vec3(0.6, 0.015, 0.002), brasa);
		alfa = 0.95;
	}
	ALBEDO = c;
	ALPHA = alfa;
}
"

const CODIGO_ASCUA: String = "
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
%s
uniform float brillo = 1.0;
uniform float vida = 1.0;
varying vec3 mundo;
varying float entra;

float grano(vec2 p) { return fract(sin(dot(p, vec2(17.3, 84.6))) * 4375.3); }
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grano(i), grano(i + vec2(1, 0)), f.x), mix(grano(i + vec2(0, 1)), grano(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	entra = INSTANCE_CUSTOM.x;
	if (en_linea) {
		// y = grupo; el 0 con x = 1 es el parche de la punta.
		float diametro = 0.6;
		float giro = 0.4;
		vec3 ancla = linea[32];
		entra = smoothstep(0.0, 0.3, largo + s0);
		if (INSTANCE_CUSTOM.x < 0.5) {
			float k = grupo(INSTANCE_CUSTOM.y);
			float s = k * paso - s0;
			float d = largo - s;
			diametro = (0.42 + 0.18 * azar(k + 101.0)) * step(-0.07, d);
			giro = azar(k) * TAU;
			vec3 dir = en(s + 0.08) - en(s - 0.08);
			dir = length(dir) > 0.0001 ? normalize(dir) : vec3(1.0, 0.0, 0.0);
			ancla = en(s) + vec3(-dir.z, 0.0, dir.x) * (azar(k + 211.0) - 0.5) * 0.1 + vec3(0.0, 0.0015 * mod(k, 5.0), 0.0);
			entra = smoothstep(-0.06, 0.12, d) * (0.7 + 0.3 * smoothstep(-0.06, 0.2, s));
		}
		float c = cos(giro);
		float q = sin(giro);
		VERTEX = vec3(c * VERTEX.x - q * VERTEX.z, 0.0, q * VERTEX.x + c * VERTEX.z) * diametro + ancla + vec3(0.0, 0.085, 0.0);
	}
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = mundo.xz;
	float n = ruido(p * 7.0);
	float fino = ruido(p * 19.0 + 3.1);
	float d = length(UV - 0.5) * 2.0 + (n - 0.5) * 0.85 + (fino - 0.5) * 0.4;
	float cuerpo = 1.0 - smoothstep(0.5, 0.86, d);
	float g = abs(ruido(p * 11.0 + vec2(5.0, 1.0)) - 0.5) + abs(ruido(p * 25.0) - 0.5) * 0.45;
	float grieta = 1.0 - smoothstep(0.03, 0.17, g);
	float pulso = 0.65 + 0.35 * sin(TIME * 5.0 + n * 12.0 + fino * 5.0);
	vec3 tierra = vec3(0.035, 0.015, 0.007) * (0.7 + fino);
	vec3 rojo = mix(vec3(0.45, 0.012, 0.001), vec3(1.0, 0.19, 0.004), pulso * (1.0 - d));
	float encendida = clamp(grieta * pulso * 1.5 + smoothstep(0.78, 0.95, fino) * pulso, 0.0, 1.0) * (1.0 - smoothstep(0.3, 0.75, d));
	ALBEDO = mix(tierra, rojo, encendida * brillo);
	ALPHA = cuerpo * 0.86 * vida * entra;
}
"

const CODIGO_CHISPA: String = "
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform float edad = 0.0;
varying float k;

void vertex() {
	float fase = INSTANCE_CUSTOM.x * TAU;
	float v = 0.7 + 0.9 * INSTANCE_CUSTOM.y;
	float s = edad * 0.6;
	k = clamp(edad, 0.0, 1.0);
	vec3 vuelo = vec3(cos(fase) * v * s * 1.5, (2.4 + 1.6 * INSTANCE_CUSTOM.z) * s - 5.0 * s * s, sin(fase) * v * s * 1.5);
	vec3 centro = (MODEL_MATRIX * INSTANCE_CUSTOM.w * vec4(0.0) + MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + vuelo;
	float tam = 0.05 * (1.0 - smoothstep(0.55, 1.0, k));
	vec3 derecha = INV_VIEW_MATRIX[0].xyz;
	vec3 arriba = INV_VIEW_MATRIX[1].xyz;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(centro + (derecha * VERTEX.x + arriba * VERTEX.y * 1.5) * tam, 1.0);
}

void fragment() {
	if (length(UV - 0.5) > 0.5) { discard; }
	ALBEDO = mix(vec3(1.04, 0.17, 0.004), vec3(0.5, 0.01, 0.002), k);
	ALPHA = 1.0 - smoothstep(0.7, 1.0, k);
}
"

const CODIGO_HUMO: String = "
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform float edad = 0.0;
varying float k;
varying float fase;

void vertex() {
	fase = INSTANCE_CUSTOM.x * TAU;
	k = clamp(edad * (1.0 + 0.3 * INSTANCE_CUSTOM.y), 0.0, 1.0);
	vec3 centro = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	centro += vec3(cos(fase) * 0.22 * k, 0.14 + (0.45 + 0.35 * INSTANCE_CUSTOM.z) * k, sin(fase) * 0.22 * k);
	float tam = (0.2 + 0.34 * sqrt(k)) * (0.65 + 0.7 * INSTANCE_CUSTOM.y);
	vec3 derecha = INV_VIEW_MATRIX[0].xyz;
	vec3 arriba = INV_VIEW_MATRIX[1].xyz;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(centro + (derecha * VERTEX.x + arriba * VERTEX.y) * tam, 1.0);
}

void fragment() {
	vec2 p = UV - 0.5;
	float d = length(p) * 2.0 + 0.16 * sin(atan(p.y, p.x) * 5.0 + fase) + 0.1 * sin(p.x * 23.0 + fase) * sin(p.y * 19.0);
	ALBEDO = mix(vec3(0.045, 0.027, 0.015), vec3(0.17, 0.11, 0.062), clamp(k * 1.2 - p.y * 0.9, 0.0, 1.0));
	ALPHA = (1.0 - smoothstep(0.45, 1.0, d)) * 0.88 * smoothstep(0.0, 0.06, k) * (1.0 - smoothstep(0.45, 1.0, k));
}
"

static var _shaders: Array[Shader] = []
static var _lengua: CylinderMesh
static var _parche: PlaneMesh
static var _cuadro: QuadMesh

# El reguero, el brote y el reventón llevan cada uno sus materiales: así se apagan por separado.
var sobre_cuerpo: bool = false          ## antes de entrar en el árbol: sigue al cuerpo que se retuerce (sin lecho de ascuas y sin contar lo que se come la cola)
var _m_reguero: ShaderMaterial
var _m_brote: ShaderMaterial
var _m_reventon: ShaderMaterial
var _m_ascua: ShaderMaterial
var _m_marca: ShaderMaterial            ## las ascuas sueltas del brote y del reventón
var _m_chispa: ShaderMaterial
var _m_humo: ShaderMaterial
var _reguero: MultiMeshInstance3D
var _lecho: MultiMeshInstance3D
var _brote: MultiMeshInstance3D
var _estallido: MultiMeshInstance3D
var _marcas: MultiMeshInstance3D        ## 0 = la del brote, 1 = la del reventón
var _chispas: MultiMeshInstance3D
var _humo: MultiMeshInstance3D
var _luz: OmniLight3D

var _linea := PackedVector3Array()
var _largos := PackedFloat32Array()     ## u acumuladas en cada punto
var _muestras := PackedVector3Array()   ## la línea tal como la recibe el sombreador
var _s0: float = 0.0                    ## u que se ha comido la cola de la línea: los grupos no resbalan
var _hay_reguero: bool = false
var _t_apaga: float = -1.0              ## < 0: ardiendo
var _dur_apaga: float = 0.4
var _ahogado: bool = false
var _t_brote: float = -1.0
var _t_reventon: float = -1.0
var _t_marca: Array[float] = [-1.0, -1.0]
var _t_humo: float = -1.0
var _p_brote := Vector3.ZERO
var _p_reventon := Vector3.ZERO
var _reloj: float = 0.0


func _ready() -> void:
	top_level = true
	transform = Transform3D.IDENTITY
	_preparar_recursos()
	_m_reguero = _material(0)
	_m_brote = _material(0)
	_m_reventon = _material(0)
	_m_ascua = _material(1)
	_m_marca = _material(1)
	_m_chispa = _material(2)
	_m_humo = _material(3)
	_m_reguero.render_priority = 1
	_m_brote.render_priority = 1
	_m_reventon.render_priority = 1
	_m_chispa.render_priority = 2
	_m_humo.render_priority = 2
	_m_ascua.render_priority = -3
	_m_marca.render_priority = -3
	_muestras.resize(MUESTRAS)
	for m in [_m_reguero, _m_ascua]:
		m.set_shader_parameter("en_linea", true)
		m.set_shader_parameter("paso", _paso())
		m.set_shader_parameter("cupo", CUPO_GRUPOS)
	_lecho = _lote("Ascuas", _parche, _m_ascua, CUPO_GRUPOS + 1)
	_marcas = _lote("Marcas", _parche, _m_marca, 2)
	_reguero = _lote("Reguero", _lengua, _m_reguero, PUNTA_N + CUPO_GRUPOS * POR_GRUPO)
	# El reguero se rellena una vez: cada instancia solo lleva su papel y su grupo.
	for i in PUNTA_N:
		_fija(_reguero.multimesh, i, Color(4.0 + i, 0.0, 0.0, 0.0))
	for g in CUPO_GRUPOS:
		for papel in POR_GRUPO:
			_fija(_reguero.multimesh, PUNTA_N + g * POR_GRUPO + papel, Color(papel, g, 0.0, 0.0))
	_fija(_lecho.multimesh, 0, Color(1.0, 0.0, 0.0, 0.0))
	for g in CUPO_GRUPOS:
		_fija(_lecho.multimesh, g + 1, Color(0.0, g, 0.0, 0.0))
	_brote = _lote("Brote", _lengua, _m_brote, BROTE_N)
	_estallido = _lote("Reventon", _lengua, _m_reventon, REVENTON_N)
	_chispas = _lote("Chispas", _cuadro, _m_chispa, CHISPAS_N)
	_humo = _lote("Humo", _cuadro, _m_humo, HUMO_N)
	for i in CHISPAS_N:
		_chispas.multimesh.set_instance_custom_data(i, Color(fposmod(i * 0.618, 1.0), _azar(i), _azar(i + 41), 0.0))
	for i in HUMO_N:
		_humo.multimesh.set_instance_custom_data(i, Color(fposmod(i * 0.618, 1.0), _azar(i + 7), _azar(i + 23), 0.0))
	_luz = OmniLight3D.new()
	_luz.name = "Luz"
	_luz.light_color = Color(1.0, 0.34, 0.07)
	_luz.omni_range = LUZ_ALCANCE
	_luz.light_energy = 0.0
	_luz.shadow_enabled = false
	_luz.visible = false
	add_child(_luz)
	limpiar()


func _notification(que: int) -> void:
	if que == NOTIFICATION_PREDELETE:
		SoltarMateriales.de(self)


static func _preparar_recursos() -> void:
	if not _shaders.is_empty():
		return
	for codigo in [CODIGO_LLAMA % CODIGO_LINEA, CODIGO_ASCUA % CODIGO_LINEA, CODIGO_CHISPA, CODIGO_HUMO]:
		var s := Shader.new()
		s.code = codigo
		_shaders.append(s)
	_lengua = CylinderMesh.new()
	_lengua.top_radius = 1.0
	_lengua.bottom_radius = 1.0
	_lengua.height = 1.0
	_lengua.radial_segments = 10
	_lengua.rings = 12
	_parche = PlaneMesh.new()
	_parche.size = Vector2.ONE
	_cuadro = QuadMesh.new()
	_cuadro.size = Vector2.ONE


func _paso() -> float:
	return PASO_CUERPO if sobre_cuerpo else PASO


func _material(cual: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shaders[cual]
	return m


func _lote(nombre: String, malla: Mesh, mat: Material, cupo: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = malla
	mm.instance_count = cupo
	for i in cupo:
		mm.set_instance_transform(i, APAGADA_Y)
	var mi := MultiMeshInstance3D.new()
	mi.name = nombre
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


static func _azar(i: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + 4.1) * 43758.5453, 1.0)


func _fija(mm: MultiMesh, i: int, dato: Color) -> void:
	mm.set_instance_transform(i, Transform3D.IDENTITY)
	mm.set_instance_custom_data(i, dato)


func _poner(mm: MultiMesh, i: int, p: Vector3, radio: float, alto: float, fase: float, chispa: float = 0.0) -> void:
	mm.set_instance_transform(i, Transform3D(Basis(Vector3(radio, 0.0, 0.0), Vector3(0.0, alto, 0.0), Vector3(0.0, 0.0, radio)), p))
	mm.set_instance_custom_data(i, Color(fase, chispa, 0.0, 0.0))


func _parche_en(mm: MultiMesh, i: int, p: Vector3, diametro: float, giro: float, entra: float) -> void:
	var b := Basis(Vector3.UP, giro).scaled_local(Vector3(diametro, 1.0, diametro))
	mm.set_instance_transform(i, Transform3D(b, p + Vector3(0.0, ASCUA_Y + 0.0015 * float(i % 5), 0.0)))
	mm.set_instance_custom_data(i, Color(entra, 0.0, 0.0, 0.0))


# ---------------------------------------------------------------------------------------------------------------------
#  Interfaz
# ---------------------------------------------------------------------------------------------------------------------

func prender(p: Vector3) -> void:
	_t_brote = 0.0
	_p_brote = p
	_brote.visible = true
	_brote.custom_aabb = AABB(p - Vector3(1, 0.2, 1), Vector3(2, 1.5, 2))
	_marcar(0, p, 0.72)
	_luz.position = p + Vector3(0.0, 0.45, 0.0)
	_mover_brote()


func seguir(puntos: PackedVector3Array) -> void:
	if puntos.size() < 2:
		return
	if not _hay_reguero or _t_apaga >= 0.0:
		_hay_reguero = true
		_t_apaga = -1.0
		_ahogado = false
		_s0 = 0.0
		_linea = PackedVector3Array()
		_reguero.visible = true
		_lecho.visible = not sobre_cuerpo
		_m_reguero.set_shader_parameter("vida", 1.0)
		_m_ascua.set_shader_parameter("vida", 1.0)
		_m_ascua.set_shader_parameter("brillo", 1.0)
	elif puntos == _linea:
		return
	elif not sobre_cuerpo and not puntos[0].is_equal_approx(_linea[0]):
		_s0 += _sobre_la_linea(puntos[0])
	_linea = puntos.duplicate()
	_tender()


func reventon(p: Vector3) -> void:
	_t_reventon = 0.0
	_p_reventon = p
	_estallido.visible = true
	_estallido.custom_aabb = AABB(p - Vector3(1.5, 0.2, 1.5), Vector3(3, 2, 3))
	_chispas.visible = true
	_chispas.position = p + Vector3(0.0, 0.18, 0.0)
	_chispas.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 3, 4))
	_m_chispa.set_shader_parameter("edad", 0.0)
	_marcar(1, p, 1.0)
	_luz.position = p + Vector3(0.0, 0.55, 0.0)
	_mover_reventon()


func apagar(s: float = 0.4, ahogada: bool = false) -> void:
	if not activo():
		return
	_t_apaga = 0.0
	_ahogado = ahogada
	_dur_apaga = 0.09 if ahogada else maxf(s, 0.05)
	# Los estallidos sueltos son cortos: ahogados se van ya; si no, el brote entra en su caída.
	if _t_brote >= 0.0:
		_t_brote = BROTE_S if ahogada else maxf(_t_brote, BROTE_S * 0.6)
	if ahogada and _t_reventon >= 0.0:
		_t_reventon = maxf(_t_reventon, REVENTON_S)
		_estallido.visible = false
	if ahogada:
		var p: Vector3 = _linea[_linea.size() - 1] if _hay_reguero else (_p_brote if _t_brote >= 0.0 else _p_reventon)
		_t_humo = 0.0
		_humo.visible = true
		_humo.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 3, 4))
		_humo.position = p
		# Las bocanadas salen repartidas por el último tramo del reguero.
		for i in HUMO_N:
			var q: Vector3 = p + Vector3(_azar(i + 61) - 0.5, 0.0, _azar(i + 83) - 0.5) * 0.5
			if _hay_reguero:
				q = _punto(maxf(0.0, _largos[_largos.size() - 1] - 0.13 * float(i))) + (q - p)
			_humo.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, q - p))
		_m_humo.set_shader_parameter("edad", 0.0)


func limpiar() -> void:
	_hay_reguero = false
	_linea = PackedVector3Array()
	_t_apaga = -1.0
	_t_brote = -1.0
	_t_reventon = -1.0
	_t_humo = -1.0
	_t_marca = [-1.0, -1.0]
	for n in [_reguero, _lecho, _brote, _estallido, _marcas, _chispas, _humo, _luz]:
		n.visible = false
	for i in 2:
		_marcas.multimesh.set_instance_transform(i, APAGADA_Y)


func activo() -> bool:
	return _hay_reguero or _t_brote >= 0.0 or _t_reventon >= 0.0 or _t_humo >= 0.0 or _t_marca[0] >= 0.0 or _t_marca[1] >= 0.0


# ---------------------------------------------------------------------------------------------------------------------
#  El reguero
# ---------------------------------------------------------------------------------------------------------------------

## Cuánto habría que andar la línea anterior para llegar al punto más cercano a `p`.
func _sobre_la_linea(p: Vector3) -> float:
	var mejor: float = INF
	var s: float = 0.0
	for i in range(_linea.size() - 1):
		var a: Vector3 = _linea[i]
		var ab: Vector3 = _linea[i + 1] - a
		var k: float = clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1.0e-8), 0.0, 1.0)
		var d: float = p.distance_squared_to(a + ab * k)
		if d < mejor:
			mejor = d
			s = _largos[i] + ab.length() * k
	return s


func _punto(s: float) -> Vector3:
	var i: int = 0
	while i < _largos.size() - 2 and _largos[i + 1] < s:
		i += 1
	var tramo: float = _largos[i + 1] - _largos[i]
	return _linea[i].lerp(_linea[i + 1], clampf((s - _largos[i]) / maxf(tramo, 1.0e-6), 0.0, 1.0))


func _tender() -> void:
	var n: int = _linea.size()
	_largos.resize(n)
	_largos[0] = 0.0
	var caja := AABB(_linea[0], Vector3.ZERO)
	for i in range(1, n):
		_largos[i] = _largos[i - 1] + _linea[i].distance_to(_linea[i - 1])
		caja = caja.expand(_linea[i])
	var largo: float = _largos[n - 1]
	var seg: int = 0
	for i in MUESTRAS:
		var s: float = largo * float(i) / float(MUESTRAS - 1)
		while seg < n - 2 and _largos[seg + 1] < s:
			seg += 1
		var tramo: float = _largos[seg + 1] - _largos[seg]
		_muestras[i] = _linea[seg].lerp(_linea[seg + 1], clampf((s - _largos[seg]) / maxf(tramo, 1.0e-6), 0.0, 1.0))
	for m in [_m_reguero, _m_ascua]:
		m.set_shader_parameter("linea", _muestras)
		m.set_shader_parameter("largo", largo)
		m.set_shader_parameter("s0", _s0)
	var grupos: int = mini(floori((largo + _s0) / _paso()) - ceili(_s0 / _paso()) + 1, CUPO_GRUPOS)
	_reguero.multimesh.visible_instance_count = PUNTA_N + maxi(grupos, 0) * POR_GRUPO
	_lecho.multimesh.visible_instance_count = 1 + maxi(grupos, 0)
	caja = caja.grow(1.0)
	_reguero.custom_aabb = caja
	_lecho.custom_aabb = caja
	var dir: Vector3 = (_muestras[MUESTRAS - 1] - _muestras[MUESTRAS - 3]).normalized()
	_luz.position = _linea[n - 1] - dir * 0.15 + Vector3(0.0, 0.5, 0.0)


# ---------------------------------------------------------------------------------------------------------------------
#  Brote, reventón y apagado
# ---------------------------------------------------------------------------------------------------------------------

func _marcar(cual: int, p: Vector3, diametro: float) -> void:
	_t_marca[cual] = 0.0
	_marcas.visible = true
	_parche_en(_marcas.multimesh, cual, p, diametro, 2.1 * cual + 0.7, 1.0)
	var caja := AABB(p - Vector3(1, 0.2, 1), Vector3(2, 0.6, 2))
	_marcas.custom_aabb = caja if _t_marca[1 - cual] < 0.0 else caja.merge(_marcas.custom_aabb)
	_m_marca.set_shader_parameter("vida", 1.0)
	_m_marca.set_shader_parameter("brillo", 1.0)


func _mover_brote() -> void:
	var k: float = _t_brote / BROTE_S
	var sube: float = smoothstep(0.0, 0.22, k) * (1.0 - smoothstep(0.55, 1.0, k))
	for i in BROTE_N:
		var ang: float = i * 2.4
		var lejos: float = 0.0 if i == 0 else 0.09 + 0.17 * _azar(i + 3)
		var alto: float = 0.46 if i == 0 else 0.22 + 0.16 * _azar(i + 9)
		var radio: float = 0.14 if i == 0 else 0.08 + 0.035 * _azar(i + 17)
		_poner(_brote.multimesh, i, _p_brote + Vector3(cos(ang) * lejos, 0.02, sin(ang) * lejos), radio * sqrt(sube), alto * sube, fposmod(i * 0.618, 1.0))


## Las lenguas salen juntas y altas y se abren hacia fuera mientras caen.
func _mover_reventon() -> void:
	var k: float = _t_reventon / REVENTON_S
	var sube: float = smoothstep(-0.12, 0.22, k) * (1.0 - smoothstep(0.55, 1.0, k))
	var abre: float = 1.0 - pow(1.0 - clampf(k, 0.0, 1.0), 2.2)
	var mm: MultiMesh = _estallido.multimesh
	for i in REVENTON_N:
		var ang: float = TAU * float(i) / float(REVENTON_N - 1) + _azar(i) * 0.5
		var fuera := Vector3(cos(ang), 0.0, sin(ang))
		var centro: bool = i == REVENTON_N - 1
		var alto: float = (0.95 if centro else 0.46 + 0.34 * _azar(i + 31)) * sube
		var radio: float = (0.19 if centro else 0.095 + 0.05 * _azar(i + 57)) * sqrt(sube)
		var p: Vector3 = _p_reventon + Vector3(0, 0.02, 0)
		var eje := Vector3.UP
		if not centro:
			p += fuera * (0.08 + 0.44 * abre)
			eje = (Vector3.UP + fuera * (0.2 + 1.0 * abre)).normalized()
		var lado: Vector3 = eje.cross(Vector3.FORWARD).normalized()
		mm.set_instance_transform(i, Transform3D(Basis(lado * radio, eje * alto, lado.cross(eje) * radio), p))
		mm.set_instance_custom_data(i, Color(fposmod(i * 0.618, 1.0), 0.0, 0.0, 0.0))


func _process(delta: float) -> void:
	if not activo():
		return
	_reloj += delta
	var fuego: float = 0.0              ## cuánta llama hay: manda en la luz

	if _t_brote >= 0.0:
		_t_brote += delta
		if _t_brote >= BROTE_S:
			_t_brote = -1.0
			_brote.visible = false
		else:
			_mover_brote()
			fuego = 0.7

	if _t_reventon >= 0.0:
		_t_reventon += delta
		if _t_reventon < REVENTON_S:
			_mover_reventon()
			fuego = 1.6 * (1.0 - _t_reventon / REVENTON_S) + 0.4
		else:
			_estallido.visible = false
		_m_chispa.set_shader_parameter("edad", _t_reventon / CHISPAS_S)
		if _t_reventon >= CHISPAS_S:
			_t_reventon = -1.0
			_chispas.visible = false

	for i in 2:
		if _t_marca[i] < 0.0:
			continue
		_t_marca[i] += delta
		if _t_marca[i] >= BROTE_S + ENFRIA_S:
			_t_marca[i] = -1.0
			_marcas.multimesh.set_instance_transform(i, APAGADA_Y)
	if _t_marca[0] >= 0.0 or _t_marca[1] >= 0.0:
		# Las dos comparten material: se enfrían con la más reciente.
		var joven: float = INF
		for i in 2:
			if _t_marca[i] >= 0.0:
				joven = minf(joven, _t_marca[i])
		var frio: float = smoothstep(BROTE_S * 0.6, BROTE_S + ENFRIA_S, joven)
		_m_marca.set_shader_parameter("brillo", 1.0 - frio)
		_m_marca.set_shader_parameter("vida", 1.0 - smoothstep(0.55, 1.0, frio))
	else:
		_marcas.visible = false

	if _hay_reguero:
		if _t_apaga < 0.0:
			fuego = maxf(fuego, 1.0)
		else:
			_t_apaga += delta
			var queda: float = clampf(1.0 - _t_apaga / _dur_apaga, 0.0, 1.0)
			_m_reguero.set_shader_parameter("vida", queda)
			_reguero.visible = queda > 0.0
			var enfria: float = 0.35 if _ahogado else ENFRIA_S
			var f: float = clampf((_t_apaga - _dur_apaga) / enfria, 0.0, 1.0)
			_m_ascua.set_shader_parameter("brillo", (1.0 - f) * (0.15 if _ahogado else 1.0))
			_m_ascua.set_shader_parameter("vida", 1.0 - smoothstep(0.45, 1.0, f))
			fuego = maxf(fuego, queda)
			if f >= 1.0:
				_hay_reguero = false
				_t_apaga = -1.0
				_lecho.visible = false

	if _t_humo >= 0.0:
		_t_humo += delta
		_m_humo.set_shader_parameter("edad", _t_humo / HUMO_S)
		if _t_humo >= HUMO_S:
			_t_humo = -1.0
			_humo.visible = false

	_luz.visible = fuego > 0.01
	_luz.light_energy = LUZ_ENERGIA * fuego * (1.0 + 0.16 * sin(_reloj * 17.0) + 0.1 * sin(_reloj * 29.0 + 1.7))
