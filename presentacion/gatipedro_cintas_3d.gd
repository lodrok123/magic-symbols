extends Node3D
## Las cintas del Gatipedro (28/12/2026, segunda pasada de las láminas 07 y 08): el chorro continuo del estornudo con su corona y sus lágrimas, el
## hilo de humo de la llama apagada y las volutas violetas de la falsa pesadilla. SOLO SE VE: ninguna regla. Cada efecto es un nodo que lleva su
## propio reloj y se borra solo al acabar (grupo `GRUPO`). Los shaders y las mallas se guardan para no compilarlos en mitad de la partida.
## Se usa con `preload` (sin class_name, para no obligar a reimportar).

const GRUPO: String = "gatipedro_efecto"
const YO: String = "res://presentacion/gatipedro_cintas_3d.gd"

# Colores medidos en la lámina 07.
const AGUA_BLANCA: Color = Color("e4f4fd")
const AGUA_CLARA: Color = Color("c5e5f9")
const AGUA_CUERPO: Color = Color("aedbf9")
const AGUA_BORDE: Color = Color("71bff3")
const AGUA_LINEA: Color = Color("3f97e6")
# Lámina 08.
const VIOLETA: Color = Color("c79bff")
const VIOLETA_NUCLEO: Color = Color("f6eeff")

## La curva de Bézier que mira a la cámara: la comparten el chorro y las cintas violetas.
const VERTICE_ARCO: String = """
uniform vec3 p0;
uniform vec3 p1;
uniform vec3 p2;
uniform float ancho_ini = 0.015;
uniform float ancho_fin = 0.12;
uniform float curva_ancho = 1.0;
uniform float onda = 0.0;
uniform float cabeza = 1.0;
uniform float cola = 0.0;
uniform float fuerza = 1.0;
uniform float reloj = 0.0;
varying float medio;
void vertex() {
	float s = UV.x;
	float u = 1.0 - s;
	vec3 p = u * u * p0 + 2.0 * u * s * p1 + s * s * p2;
	vec3 tg = normalize(2.0 * u * (p1 - p0) + 2.0 * s * (p2 - p1) + vec3(0.00001));
	vec3 lado = normalize(cross(tg, CAMERA_POSITION_WORLD - p) + vec3(0.00001));
	float w = mix(ancho_ini, ancho_fin, pow(s, curva_ancho));
	medio = w;
	p += lado * sin(s * 11.0 - reloj * 9.0) * onda * s;
	VERTEX = p + lado * (UV.y * 2.0 - 1.0) * w;
}
"""

const SH_CHORRO: String = """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, world_vertex_coords;
""" + VERTICE_ARCO + """
uniform vec3 blanco : source_color;
uniform vec3 claro : source_color;
uniform vec3 cuerpo : source_color;
uniform vec3 borde : source_color;
uniform vec3 linea : source_color;
float azar(float n) {
	return fract(sin(n * 91.345 + 3.1) * 47453.5453);
}
void fragment() {
	float s = UV.x;
	float l = UV.y * 2.0 - 1.0;
	float v = UV.y * 7.0;
	float id = floor(v);
	// El extremo de abajo, deshilachado: cada veta acaba a una altura y en punta.
	float fin = 1.0 - 0.13 * azar(id) - 0.11 * abs(fract(v) - 0.5) * 2.0;
	float hasta = min(cabeza, fin);
	if (s > hasta || s < cola) {
		discard;
	}
	float corre = fract(s * 1.6 - reloj * 3.2 + azar(id + 7.0));
	float veta = 1.0 - smoothstep(0.10, 0.30, abs(fract(v + 0.12 * sin(s * 6.0 + id)) - 0.5));
	float brillo = smoothstep(0.0, 0.25, corre) * (1.0 - smoothstep(0.55, 0.95, corre));
	vec3 col = mix(cuerpo, claro, 0.5 + 0.5 * sin(id * 2.4 + 1.0));
	col = mix(col, blanco, veta * (0.35 + 0.65 * brillo));
	col = mix(col, borde, (1.0 - veta) * azar(id + 3.0) * 0.55 * smoothstep(0.1, 0.5, s));
	col = mix(col, borde, smoothstep(0.55, 0.82, abs(l)));
	float al_borde = (1.0 - abs(l)) * medio;
	if (al_borde < 0.011 || hasta - s < 0.02) {
		col = linea;
	}
	ALBEDO = col;
	ALPHA = fuerza * 0.95 * smoothstep(0.0, 0.03, s - cola + 0.02);
}
"""

const SH_CINTA: String = """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, world_vertex_coords;
""" + VERTICE_ARCO + """
uniform vec3 color : source_color;
uniform vec3 nucleo : source_color;
void fragment() {
	float s = UV.x;
	float l = abs(UV.y * 2.0 - 1.0);
	if (s > cabeza || s < cola) {
		discard;
	}
	float punta = smoothstep(0.0, 0.18, s - cola) * smoothstep(0.0, 0.18, cabeza - s);
	l /= max(sqrt(punta), 0.02);              // acaba en punta y no en un corte recto
	if (l > 1.0) {
		discard;
	}
	float centro = 1.0 - smoothstep(0.05, 0.20, l);
	float tira = 1.0 - smoothstep(0.40, 0.56, l);
	float halo = pow(1.0 - l, 1.6);
	ALBEDO = mix(color, nucleo, centro);
	ALPHA = fuerza * smoothstep(0.0, 0.3, punta) * max(tira * 0.85, halo * 0.55);
}
"""

## Volutas: la malla ya trae su dibujo rizado (plano) y siempre mira a la cámara.
const SH_VOLUTA: String = """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 color : source_color;
uniform vec3 nucleo : source_color;
uniform float cabeza = 1.0;
uniform float cola = 0.0;
uniform float fuerza = 1.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(normalize(INV_VIEW_MATRIX[0].xyz) * length(MODEL_MATRIX[0].xyz), 0.0),
		vec4(normalize(INV_VIEW_MATRIX[1].xyz) * length(MODEL_MATRIX[1].xyz), 0.0), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	float s = UV.x;
	float l = abs(UV.y * 2.0 - 1.0);
	if (s > cabeza || s < cola) {
		discard;
	}
	float punta = smoothstep(0.0, 0.30, s - cola) * smoothstep(0.0, 0.22, cabeza - s);
	l /= max(sqrt(punta), 0.02);
	if (l > 1.0) {
		discard;
	}
	float centro = 1.0 - smoothstep(0.03, 0.17, l);
	float tira = 1.0 - smoothstep(0.40, 0.55, l);
	float halo = pow(1.0 - l, 1.5);
	ALBEDO = mix(color, nucleo, centro);
	ALPHA = fuerza * smoothstep(0.0, 0.3, punta) * max(tira * 0.8, halo * 0.55);
}
"""

## Una lágrima que mira a la cámara con la panza hacia donde va: contorno azul y un brillo.
const SH_LAGRIMA: String = """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 rumbo = vec3(0.0, -1.0, 0.0);
uniform float tam = 0.07;
uniform float fuerza = 1.0;
uniform vec3 blanco : source_color;
uniform vec3 cuerpo : source_color;
uniform vec3 linea : source_color;
void vertex() {
	vec3 c = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	vec2 d = (mat3(VIEW_MATRIX) * rumbo).xy;
	d = length(d) > 0.001 ? normalize(d) : vec2(0.0, -1.0);
	vec2 n = vec2(d.y, -d.x);
	vec2 o = d * VERTEX.y * tam + n * VERTEX.x * tam * 0.62;
	POSITION = PROJECTION_MATRIX * vec4(c + vec3(o, 0.0), 1.0);
}
void fragment() {
	float x = (UV.x * 2.0 - 1.0) * 0.62;
	float y = 1.0 - UV.y * 2.0;
	float w = y > 0.38 ? sqrt(max(0.0, 0.3364 - (y - 0.38) * (y - 0.38))) : 0.58 * pow(clamp((y + 1.0) / 1.38, 0.0, 1.0), 1.35);
	float dentro = w - abs(x);
	if (dentro < 0.0) {
		discard;
	}
	vec3 col = cuerpo;
	if (length(vec2(x + 0.18, (y - 0.42) * 0.65)) < 0.15) {
		col = blanco;
	}
	if (dentro < 0.14 || y > 0.82) {
		col = linea;
	}
	ALBEDO = col;
	ALPHA = fuerza;
}
"""

## Una mota redonda con halo que mira a la cámara.
const SH_MOTA: String = """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float tam = 0.05;
uniform float fuerza = 1.0;
uniform vec3 color : source_color;
uniform vec3 nucleo : source_color;
void vertex() {
	vec3 c = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(c + vec3(VERTEX.xy * tam, 0.0), 1.0);
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = mix(nucleo, color, smoothstep(0.12, 0.30, r));
	ALPHA = fuerza * max(1.0 - smoothstep(0.30, 0.42, r), 0.45 * pow(max(1.0 - r, 0.0), 1.5));
}
"""

## La corona baja del impacto: un vaso de agua en picos que se abre.
const SH_CORONA: String = """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float avance = 0.0;
uniform float fuerza = 1.0;
uniform float radio = 0.44;
uniform float alto = 0.13;
uniform vec3 blanco : source_color;
uniform vec3 cuerpo : source_color;
uniform vec3 linea : source_color;
varying float pico;
void vertex() {
	float a = UV.x * TAU;
	float v = UV.y;
	pico = 0.4 + 0.6 * pow(abs(sin(a * 5.5 + 0.7 * sin(a * 2.0))), 1.2);
	float r = radio * (0.45 + 0.55 * avance) * (0.55 + 0.6 * pow(v, 1.4));
	VERTEX = vec3(cos(a) * r, v * pico * alto * sin(PI * clamp(0.25 + avance * 0.65, 0.0, 1.0)), sin(a) * r);
}
void fragment() {
	vec3 col = mix(blanco, cuerpo, smoothstep(0.25, 0.7, UV.y));
	if (UV.y > 0.86) {
		col = linea;
	}
	ALBEDO = col;
	ALPHA = fuerza * 0.92;
}
"""

## Un solo hilo de humo gris que sube en espiral.
const SH_HUMO: String = """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, world_vertex_coords;
uniform vec3 base;
uniform float alto = 0.95;
uniform float cabeza = 0.0;
uniform float cola = 0.0;
uniform float fuerza = 1.0;
uniform float reloj = 0.0;
uniform vec3 color : source_color;
uniform vec3 claro : source_color;
void vertex() {
	float s = UV.x;
	vec3 lado = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 p = base + vec3(0.0, s * alto, 0.0) + lado * sin(s * 11.0 - reloj * 3.6) * 0.11 * (0.2 + s);
	float w = 0.018 + 0.038 * sin(PI * clamp(s * 0.85 + 0.08, 0.0, 1.0));
	VERTEX = p + lado * (UV.y * 2.0 - 1.0) * w;
}
void fragment() {
	float s = UV.x;
	float l = abs(UV.y * 2.0 - 1.0);
	if (s > cabeza || s < cola) {
		discard;
	}
	ALBEDO = mix(color, claro, 1.0 - smoothstep(0.1, 0.55, l));
	ALPHA = fuerza * 0.85 * (1.0 - smoothstep(0.55, 1.0, l)) * smoothstep(0.0, 0.08, s) * (1.0 - smoothstep(0.65, 1.0, s));
}
"""

static var _shaders: Dictionary = {}
static var _mallas: Dictionary = {}

var _t: float = 0.0
var _fin: float = 1.0
var _paso: Callable = Callable()
var _gotas: Array = []              ## lágrimas vivas: {mi, mat, vel, grav, edad, vida, suelo}
var _meta_propia: Dictionary = {}


func _process(delta: float) -> void:
	_t += delta
	if _paso.is_valid():
		_paso.call(_t, delta)
	for g in _gotas.duplicate():
		var mi: MeshInstance3D = g["mi"]
		g["edad"] += delta
		var vel: Vector3 = g["vel"]
		vel.y += float(g["grav"]) * delta
		g["vel"] = vel
		mi.position += vel * delta
		var mat: ShaderMaterial = g["mat"]
		mat.set_shader_parameter("rumbo", vel)
		var resto: float = float(g["vida"]) - float(g["edad"])
		mat.set_shader_parameter("fuerza", clampf(resto / 0.12, 0.0, 1.0))
		if resto <= 0.0 or (vel.y < 0.0 and mi.position.y <= float(g["suelo"])):
			_gotas.erase(g)
			mi.queue_free()
	if _t >= _fin and _gotas.is_empty():
		queue_free()


# ---------------------------------------------------------------------------------------------------------------------
#  Recursos guardados
# ---------------------------------------------------------------------------------------------------------------------
static func _shader(codigo: String) -> Shader:
	var sh: Shader = _shaders.get(codigo)
	if sh == null:
		sh = Shader.new()
		sh.code = codigo
		_shaders[codigo] = sh
	return sh


static func _material(codigo: String, params: Dictionary, prioridad: int = 2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(codigo)
	m.render_priority = prioridad
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


static func _rejilla(largo: int, ancho: int) -> ArrayMesh:
	var clave: String = "r%d_%d" % [largo, ancho]
	if _mallas.has(clave):
		return _mallas[clave]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(largo + 1):
		for j in range(ancho + 1):
			st.set_uv(Vector2(float(i) / largo, float(j) / ancho))
			st.add_vertex(Vector3(float(i) / largo, 0.0, float(j) / ancho))
	for i in range(largo):
		for j in range(ancho):
			var a: int = i * (ancho + 1) + j
			var b: int = a + ancho + 1
			for k in [a, b, a + 1, a + 1, b, b + 1]:
				st.add_index(k)
	var m: ArrayMesh = st.commit()
	_mallas[clave] = m
	return m


static func _lagrima_malla() -> QuadMesh:
	if not _mallas.has("lagrima"):
		var q := QuadMesh.new()
		q.size = Vector2(2.0, 2.0)
		_mallas["lagrima"] = q
	return _mallas["lagrima"]


## La voluta rizada: un trazo que ondea y acaba enroscado. `tipo` 0 ese tumbada, 1 gancho, 2 la del 0 en espejo.
static func _voluta_malla(tipo: int) -> ArrayMesh:
	var clave: String = "v%d" % tipo
	if _mallas.has(clave):
		return _mallas[clave]
	const N: int = 48
	var puntos: Array[Vector2] = []
	var p := Vector2.ZERO
	for i in range(N + 1):
		var s: float = float(i) / N
		var ang: float = (0.75 * sin(s * TAU * 0.85) if tipo != 1 else 0.35 * sin(s * PI)) + pow(clampf((s - 0.55) / 0.45, 0.0, 1.0), 1.6) * (5.6 if tipo != 1 else 6.8)
		puntos.append(p)
		p += Vector2(cos(ang), sin(ang)) / N
	var caja := Rect2(puntos[0], Vector2.ZERO)
	for q in puntos:
		caja = caja.expand(q)
	var centro: Vector2 = caja.get_center()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(N + 1):
		var s: float = float(i) / N
		var tg: Vector2 = (puntos[mini(i + 1, N)] - puntos[maxi(i - 1, 0)]).normalized()
		var n := Vector2(-tg.y, tg.x)
		var w: float = 0.06 * pow(sin(PI * clampf(s * 0.82 + 0.06, 0.0, 1.0)), 0.8) + 0.012
		for j in range(2):
			var v: Vector2 = puntos[i] - centro + n * w * (float(j) * 2.0 - 1.0)
			if tipo == 2:
				v.x = -v.x
			st.set_uv(Vector2(s, float(j)))
			st.add_vertex(Vector3(v.x, v.y, 0.0))
	for i in range(N):
		var a: int = i * 2
		for k in [a, a + 2, a + 1, a + 1, a + 2, a + 3]:
			st.add_index(k)
	var m: ArrayMesh = st.commit()
	_mallas[clave] = m
	return m


static func _pieza(padre: Node, malla: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-400.0, -50.0, -400.0), Vector3(800.0, 100.0, 800.0))       # los shaders colocan los vértices en el mundo
	padre.add_child(mi)
	return mi


static func _nuevo(mundo: Node, fin: float) -> Node3D:
	var n: Node3D = (load(YO) as GDScript).new()
	n.name = "GatipedroEfecto"
	n.add_to_group(GRUPO)
	n.set("_fin", fin)
	n.process_priority = 100              # después de la animación: así el chorro sigue al cuerno sin retraso
	mundo.add_child(n, true)
	return n


## Al cargar el nivel: compila los shaders y monta las mallas, para que el primer estornudo no dé un tirón.
static func preparar(mundo: Node3D) -> void:
	if mundo == null or not is_instance_valid(mundo) or not mundo.is_inside_tree() or mundo.has_meta("gati_cintas_listas"):
		return
	mundo.set_meta("gati_cintas_listas", true)
	var cuna := Node3D.new()
	mundo.add_child(cuna)
	cuna.position = Vector3(0.0, -60.0, 0.0)
	for par in [[SH_CHORRO, _rejilla(32, 8)], [SH_CINTA, _rejilla(32, 8)], [SH_CORONA, _rejilla(48, 4)], [SH_HUMO, _rejilla(40, 4)],
			[SH_LAGRIMA, _lagrima_malla()], [SH_VOLUTA, _voluta_malla(0)], [SH_MOTA, _lagrima_malla()]]:
		_pieza(cuna, par[1], _material(par[0], {"fuerza": 0.0}))
	_voluta_malla(1)
	_voluta_malla(2)
	mundo.get_tree().create_timer(0.3).timeout.connect(cuna.queue_free)


func _soltar_lagrima(desde: Vector3, vel: Vector3, tam: float, grav: float, vida: float, suelo: float) -> void:
	var mat: ShaderMaterial = _material(SH_LAGRIMA, {"tam": tam, "rumbo": vel, "blanco": Color.WHITE, "cuerpo": AGUA_CUERPO, "linea": AGUA_LINEA}, 4)
	var mi: MeshInstance3D = _pieza(self, _lagrima_malla(), mat)
	mi.top_level = true
	mi.position = desde
	_gotas.append({"mi": mi, "mat": mat, "vel": vel, "grav": grav, "edad": 0.0, "vida": vida, "suelo": suelo})


# ---------------------------------------------------------------------------------------------------------------------
#  El estornudo (lámina 07)
# ---------------------------------------------------------------------------------------------------------------------
const CRECE_S: float = 0.10
const SOSTIENE_S: float = 0.30
const CORTA_S: float = 0.15

## `punta` devuelve la punta del cuerno (se sigue mientras dura); `destino` es la llama o el final del alcance y `suelo` la altura del piso.
static func chorro(mundo: Node3D, punta: Callable, destino: Vector3, suelo: float) -> Node3D:
	var n: Node3D = _nuevo(mundo, 1.5)
	var p0: Vector3 = punta.call()
	var mat: ShaderMaterial = _material(SH_CHORRO, {"blanco": AGUA_BLANCA, "claro": AGUA_CLARA, "cuerpo": AGUA_CUERPO, "borde": AGUA_BORDE, "linea": AGUA_LINEA,
		"ancho_ini": 0.017, "ancho_fin": 0.20, "curva_ancho": 1.15, "cabeza": 0.0})
	var cinta: MeshInstance3D = _pieza(n, _rejilla(32, 8), mat)
	var estado: Dictionary = {"impacto": false, "cola": 0, "corona": null, "cinta": cinta}      # en el diccionario: la lambda no se queda con un nodo que se borra
	var poner := func(origen: Vector3) -> void:
		var medio := Vector3(lerpf(origen.x, destino.x, 0.62), maxf(origen.y, destino.y) + 0.42, lerpf(origen.z, destino.z, 0.62))
		mat.set_shader_parameter("p0", origen)
		mat.set_shader_parameter("p1", medio)
		mat.set_shader_parameter("p2", destino)
	poner.call(p0)
	n.set("_paso", func(t: float, _delta: float) -> void:
		var cola: float = clampf((t - SOSTIENE_S) / CORTA_S, 0.0, 1.0)
		var cinta_v: Variant = estado["cinta"]
		if is_instance_valid(cinta_v):
			if cola >= 1.0:
				(cinta_v as Node).queue_free()
			else:
				poner.call(punta.call())
				mat.set_shader_parameter("cabeza", clampf(t / CRECE_S, 0.0, 1.0))
				mat.set_shader_parameter("cola", cola)
				mat.set_shader_parameter("reloj", t)
		if not estado["impacto"] and t >= CRECE_S * 0.9:
			estado["impacto"] = true
			var corona: ShaderMaterial = n.call("_material", SH_CORONA, {"blanco": AGUA_BLANCA, "cuerpo": AGUA_CUERPO, "linea": AGUA_LINEA}, 3)
			var vaso: MeshInstance3D = n.call("_pieza", n, n.call("_rejilla", 48, 4), corona)
			vaso.position = destino + Vector3(0.0, -0.03, 0.0)
			estado["corona"] = [vaso, corona, t]
			var lado: Vector3 = (destino - p0).cross(Vector3.UP).normalized()
			var frente: Vector3 = Vector3(destino.x - p0.x, 0.0, destino.z - p0.z).normalized()
			# Nueve lágrimas a los dos lados, de tamaños mezclados: [hacia el lado, hacia delante, arriba, tamaño].
			for g in [[1.5, 0.3, 1.3, 0.095], [-1.5, 0.2, 1.55, 0.085], [2.0, -0.3, 0.7, 0.065], [-1.95, -0.35, 0.8, 0.075], [0.9, 1.1, 1.05, 0.055],
					[-0.95, 1.05, 0.95, 0.06], [1.1, -1.0, 1.45, 0.05], [-1.2, -0.9, 1.25, 0.055], [0.2, 1.3, 1.6, 0.07]]:
				var vel: Vector3 = lado * float(g[0]) * 0.85 + frente * float(g[1]) * 0.7 + Vector3.UP * float(g[2])
				n.call("_soltar_lagrima", destino + vel.normalized() * 0.16, vel, float(g[3]), -4.6, 0.4, suelo)
		if estado["corona"] != null:
			var c: Array = estado["corona"]
			var vaso_v: Variant = c[0]
			if is_instance_valid(vaso_v):
				var k: float = (t - float(c[2])) / 0.45
				if k >= 1.0:
					(vaso_v as Node).queue_free()
				else:
					(c[1] as ShaderMaterial).set_shader_parameter("avance", k)
					(c[1] as ShaderMaterial).set_shader_parameter("fuerza", 1.0 - smoothstep(0.65, 1.0, k))
		# Cortado el chorro, cinco gotas caen en hilera de la punta.
		if int(estado["cola"]) < 5 and t >= SOSTIENE_S + 0.12 + 0.13 * int(estado["cola"]):
			estado["cola"] = int(estado["cola"]) + 1
			n.call("_soltar_lagrima", (punta.call() as Vector3) + Vector3(0.0, -0.05, 0.0), Vector3(0.0, -0.5, 0.0), 0.1 - 0.012 * int(estado["cola"]), -3.2, 0.9, suelo))
	return n


## El alivio: cinco gotitas que salen de la cabeza al sacudirse. `frente` es hacia donde mira.
static func sacudida(mundo: Node3D, cabeza: Vector3, frente: Vector3, suelo: float) -> void:
	var n: Node3D = _nuevo(mundo, 0.1)
	var lado: Vector3 = frente.cross(Vector3.UP).normalized()
	for g in [[0.9, 0.9, 1.1, 0.07], [-0.9, 0.8, 1.0, 0.06], [0.3, 1.3, 0.7, 0.075], [-0.45, 0.5, 1.6, 0.055], [0.6, 0.2, 1.7, 0.05]]:
		var vel: Vector3 = lado * float(g[0]) + frente * float(g[1]) + Vector3.UP * float(g[2])
		n.call("_soltar_lagrima", cabeza + vel.normalized() * 0.2, vel * 0.75, float(g[3]), -3.0, 0.6, suelo)


## El hilo de humo de una llama apagada: nace abajo, sube en espiral y se va en unos 2 s.
static func hilo_humo(mundo: Node3D, base: Vector3) -> Node3D:
	var n: Node3D = _nuevo(mundo, 2.3)
	var mat: ShaderMaterial = _material(SH_HUMO, {"base": base, "color": Color(0.55, 0.56, 0.60), "claro": Color(0.82, 0.83, 0.86), "cabeza": 0.0}, 3)
	_pieza(n, _rejilla(40, 4), mat)
	n.set("_paso", func(t: float, _delta: float) -> void:
		mat.set_shader_parameter("reloj", t)
		mat.set_shader_parameter("cabeza", clampf((t - 0.08) / 0.55, 0.0, 1.0))
		mat.set_shader_parameter("cola", clampf((t - 1.6) / 0.7, 0.0, 1.0))
		mat.set_shader_parameter("fuerza", 1.0 - smoothstep(1.8, 2.3, t)))
	return n


# ---------------------------------------------------------------------------------------------------------------------
#  La falsa pesadilla (lámina 08)
# ---------------------------------------------------------------------------------------------------------------------
## Cuatro volutas rizadas alrededor del gato que se eriza. `frente` es hacia donde mira.
static func volutas(mundo: Node3D, pos: Vector3, frente: Vector3, dura: float = 1.1, cuantas: int = 4) -> void:
	var n: Node3D = _nuevo(mundo, dura)
	var lado: Vector3 = Vector3(1, 0, 0)
	var cam: Camera3D = mundo.get_viewport().get_camera_3d()
	if cam != null:
		lado = cam.global_basis.x
	var signo: float = 1.0 if lado.dot(frente) >= 0.0 else -1.0       # +1: la cabeza cae a la derecha de la pantalla
	# [a lo ancho (hacia la cabeza), alto, hacia delante, tamaño, giro, tipo, retraso]
	var sitios: Array = [[0.60, 0.44, 0.0, 0.62, 1.35, 0, 0.0], [-0.02, 0.92, 0.0, 0.76, 0.32, 1, 0.05],
		[-0.60, 0.34, 0.0, 0.60, 1.0, 2, 0.09], [0.42, 0.80, 0.0, 0.40, 2.4, 2, 0.12]]
	var piezas: Array = []
	for i in range(mini(cuantas, sitios.size())):
		var s: Array = sitios[i]
		var mat: ShaderMaterial = _material(SH_VOLUTA, {"color": VIOLETA, "nucleo": VIOLETA_NUCLEO, "cabeza": 0.0}, 3)
		var mi: MeshInstance3D = _pieza(n, _voluta_malla(int(s[5])), mat)
		var donde: Vector3 = pos + lado * float(s[0]) * signo + Vector3.UP * float(s[1])
		var tam: float = float(s[3])
		# El giro va en la malla (la cara siempre mira a la cámara): se hornea en un hijo con su propia rotación en el plano.
		mi.position = donde
		mi.mesh = _voluta_girada(int(s[5]), float(s[4]) * signo)
		mi.scale = Vector3(tam, tam, tam)
		piezas.append([mi, mat, float(s[6]), donde])
	# Las motas de luz sueltas entre las volutas: [a lo ancho, alto, tamaño].
	var motas: Array = []
	for d in [[0.66, 0.74, 0.030], [0.52, 0.62, 0.022], [0.20, 0.80, 0.026], [-0.34, 0.78, 0.030], [-0.52, 0.60, 0.020], [-0.74, 0.46, 0.026], [0.76, 0.30, 0.020]]:
		var mm: ShaderMaterial = _material(SH_MOTA, {"color": VIOLETA, "nucleo": VIOLETA_NUCLEO, "tam": float(d[2]) * 1.3, "fuerza": 0.0}, 3)
		var mo: MeshInstance3D = _pieza(n, _lagrima_malla(), mm)
		var sitio: Vector3 = pos + lado * float(d[0]) * signo + Vector3.UP * float(d[1])
		mo.position = sitio
		motas.append([mo, mm, sitio])
	n.set("_paso", func(t: float, _delta: float) -> void:
		for q in motas:
			(q[0] as MeshInstance3D).position = (q[2] as Vector3) + Vector3.UP * t * 0.2
			(q[1] as ShaderMaterial).set_shader_parameter("fuerza", smoothstep(0.05, 0.2, t) * (1.0 - smoothstep(dura - 0.35, dura, t)))
		for p in piezas:
			var k: float = t - float(p[2])
			var m: ShaderMaterial = p[1]
			m.set_shader_parameter("cabeza", clampf(k / 0.18, 0.0, 1.0))
			m.set_shader_parameter("cola", clampf((k - 0.55) / maxf(dura - 0.75, 0.2), 0.0, 1.0))
			m.set_shader_parameter("fuerza", 1.0 - smoothstep(dura - 0.3, dura, t))
			(p[0] as MeshInstance3D).position = (p[3] as Vector3) + Vector3.UP * t * 0.12)


static func _voluta_girada(tipo: int, giro: float) -> ArrayMesh:
	var clave: String = "vg%d_%.2f" % [tipo, giro]
	if _mallas.has(clave):
		return _mallas[clave]
	var datos: Array = _voluta_malla(tipo).surface_get_arrays(0)
	var v: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
	for i in range(v.size()):
		v[i] = v[i].rotated(Vector3.BACK, giro)
	datos[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	_mallas[clave] = m
	return m


static func _cinta(padre: Node3D, ancho_ini: float, ancho_fin: float, onda: float, nucleo: Color = VIOLETA_NUCLEO) -> ShaderMaterial:
	var mat: ShaderMaterial = _material(SH_CINTA, {"color": VIOLETA, "nucleo": nucleo, "ancho_ini": ancho_ini, "ancho_fin": ancho_fin, "onda": onda, "cabeza": 0.0}, 3)
	var mi: MeshInstance3D = _pieza(padre, _rejilla(32, 8), mat)
	mat.set_meta("malla", mi)
	return mat


static func _arco(mat: ShaderMaterial, a: Vector3, b: Vector3, c: Vector3) -> void:
	mat.set_shader_parameter("p0", a)
	mat.set_shader_parameter("p1", b)
	mat.set_shader_parameter("p2", c)


## La copia recién separada: tres cintas de luz que la unen al gato (0,65 s) y después sus jirones al correr. `copia` es el nodo que huye y
## `real` el gato de verdad.
static func estela(mundo: Node3D, copia: Node3D, real: Node3D) -> Node3D:
	var n: Node3D = _nuevo(mundo, 30.0)
	var union: Array = [_cinta(n, 0.015, 0.075, 0.05), _cinta(n, 0.02, 0.09, 0.07), _cinta(n, 0.012, 0.065, 0.04)]
	var estado: Dictionary = {"siguiente": 0.16, "jirones": [], "copia": copia, "real": real}
	n.set("_paso", func(t: float, delta: float) -> void:
		var cv: Variant = estado["copia"]
		var rv: Variant = estado["real"]
		var viva: bool = is_instance_valid(cv) and is_instance_valid(rv) and not (cv as Node).is_queued_for_deletion()
		var jirones: Array = estado["jirones"]
		if viva:
			var rumbo: Vector3 = (cv as Node).get("dir")
			var a: Vector3 = (rv as Node3D).position
			var b: Vector3 = (cv as Node3D).position
			var lado: Vector3 = rumbo.cross(Vector3.UP).normalized()
			if t < 0.75:
				for i in range(union.size()):
					var m: ShaderMaterial = union[i]
					var s: float = [0.55, -0.45, 0.1][i]
					var h: float = [0.55, 0.3, 0.78][i]
					_arco(m, a + Vector3(0, h * 0.75, 0) - lado * s * 0.25, a.lerp(b, 0.5) + lado * s + Vector3(0, h + 0.18, 0),
						b + Vector3(0, h * 0.7, 0) + rumbo * 0.1 - lado * s * 0.15)
					m.set_shader_parameter("cabeza", clampf(t / 0.16, 0.0, 1.0))
					m.set_shader_parameter("cola", clampf((t - 0.3) / 0.45, 0.0, 1.0))
					m.set_shader_parameter("reloj", t)
			# Jirones finos: dos pegados a la grupa y uno a ras de suelo, por tandas.
			var fuerte: float = clampf(float((cv as Node).get("vida")), 0.0, 1.0)
			if t >= float(estado["siguiente"]):
				estado["siguiente"] = t + 0.13
				estado["n"] = int(estado.get("n", 0)) + 1
				var alterna: float = 1.0 if int(estado["n"]) % 2 == 0 else -1.0
				for j in [[0.46 + 0.1 * alterna, 0.2, 0.06, 0.7], [0.36 - 0.06 * alterna, 0.24, 0.035, 0.5], [0.15, 0.1, 0.085, 0.95]]:
					var mj: ShaderMaterial = _cinta(n, float(j[2]), 0.012, 0.07, Color(0.86, 0.74, 1.0))
					var ini: Vector3 = b - rumbo * float(j[1]) + Vector3(0, float(j[0]), 0) + lado * alterna * 0.08
					var fin: Vector3 = ini - rumbo * float(j[3]) + Vector3(0, 0.07, 0) + lado * alterna * 0.1
					_arco(mj, ini, ini.lerp(fin, 0.5) + Vector3(0, 0.13 * alterna, 0), fin)
					jirones.append([mj, 0.0, fuerte])
		else:
			for m in union:
				(m as ShaderMaterial).set_shader_parameter("fuerza", clampf(1.0 - (t - float(estado.get("muerte", t))) / 0.2, 0.0, 1.0))
			if not estado.has("muerte"):
				estado["muerte"] = t
				n.set("_fin", t + 0.6)
		for j in jirones.duplicate():
			j[1] = float(j[1]) + delta
			var k: float = float(j[1]) / 0.42
			var m: ShaderMaterial = j[0]
			if k >= 1.0:
				(m.get_meta("malla") as Node).queue_free()
				jirones.erase(j)
				continue
			m.set_shader_parameter("cabeza", clampf(k * 3.0, 0.0, 1.0))
			m.set_shader_parameter("cola", clampf((k - 0.45) / 0.55, 0.0, 1.0))
			m.set_shader_parameter("fuerza", float(j[2]) * (1.0 - smoothstep(0.6, 1.0, k)))
			m.set_shader_parameter("reloj", t))
	return n
