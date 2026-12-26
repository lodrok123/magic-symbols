extends Node3D
## 26/12/2026 · CASILLAS AL ALCANCE. Mientras se apunta un hechizo que nace donde apuntas (`en_punto`: glifo Posición, barrera…), marca en el suelo todas las casillas al alcance y
## distingue las que valen (cuatro esquinas redondeadas del color del elemento) de las que no (rayado diagonal rojo, sin esquinas). Solo DIBUJA: la regla es
## `Lanzador3D.rechazo_de_construccion`, casilla a casilla, y aquí no hay copia. Lo crea y lo quita `Lanzador3D` (interruptor `CASILLAS_POSICION`). Sin class_name: se carga por ruta.
##
## Comprobar las ~29 casillas de golpe cuesta ~9 ms, así que se reparte: hasta `POR_FOTOGRAMA` por fotograma, del centro hacia fuera, cuando cambia la clave (casilla de la jugadora,
## hechizo, tamaño) y `EN_REPOSO` por fotograma después, para enterarse de lo que cambie en el mundo. Lo ya sabido de una casilla se conserva hasta tener lo nuevo.
## Cada casilla se comprueba con el origen y la dirección que tendría el hechizo AL APUNTARLA (de la jugadora a ella), no con los de ahora: un muro sale girado según adónde apuntes.
## Con el origen ya fijado (clic y arrastre) no se pinta nada: ya no se elige casilla. Las paredes y el arbolado no se rayan: ya se ve que ahí no se puede.
## Una sola llamada de dibujo (un MultiMesh). El shader ignora la prueba de profundidad y decide él: se ve a través de la hierba y las matas bajas (hasta `ALTO_HIERBA` sobre el
## suelo de la casilla), pero no a través de muros, árboles, cornisas ni de la jugadora.

const POR_FOTOGRAMA: int = 5
const EN_REPOSO: int = 1
const MAX_CASILLAS: int = 64
const LADO: float = 0.9               ## del lado de la casilla
const LEVANTE_U: float = 0.04         ## u sobre el suelo de la casilla
const ALTO_HIERBA: float = 0.38       ## u: lo que sobresale menos que esto del suelo de la casilla no la tapa
const FUNDIDO_MS: float = 140.0

const CODIGO: String = """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D profundidad : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 color : source_color = vec4(1.0);
uniform vec4 color_no : source_color = vec4(1.0, 0.25, 0.22, 1.0);
uniform float lado = 2.0;                 // u
uniform float alto_hierba = 0.38;         // u
uniform vec3 jugadora = vec3(1e6);        // sus pies
uniform float radio_jugadora = 0.45;      // u
varying flat vec2 dato;                   // x = no vale, y = fundido
varying vec3 mundo_frag;

void vertex() {
	dato = INSTANCE_CUSTOM.xy;
	mundo_frag = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// --- quién la tapa ---
	float z = textureLod(profundidad, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z * 2.0 - 1.0, 1.0);
#else
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
#endif
	v.xyz /= v.w;
	float delante = VERTEX.z - v.z;                       // < 0: lo de la escena está más cerca de la cámara que la marca
	float visible = 1.0;
	if (delante < -0.03) {
		vec3 e = (INV_VIEW_MATRIX * vec4(v.xyz, 1.0)).xyz;
		float alto = e.y - mundo_frag.y;
		float tope = dato.x < 0.5 ? alto_hierba : alto_hierba * 0.6;    // el rayado cae sobre muros y arbolado: menos manga ancha
		visible = (1.0 - smoothstep(tope - 0.08, tope, alto)) * (1.0 - smoothstep(0.9, 1.2, -delante));
		if (alto > 0.02 && distance(e.xz, jugadora.xz) < radio_jugadora) {
			visible = 0.0;                                // su cuerpo, aunque sean las botas
		}
	}
	// --- el dibujo (en u, desde el centro de la casilla) ---
	vec2 p = (UV - 0.5) * lado;
	float medio = lado * 0.5 - 0.17;
	float r = 0.2;
	vec2 q = abs(p) - vec2(medio - r);
	float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;    // cuadrado redondeado
	float aa = max(fwidth(p.x), fwidth(p.y)) * 1.2;
	vec3 tinta = vec3(0.04, 0.03, 0.05);
	vec3 c;
	float a;
	if (dato.x < 0.5) {
		float brazo = min(abs(p.x), abs(p.y));                                // solo cerca de las esquinas
		float esquina = smoothstep(medio - 0.34 - aa, medio - 0.34 + aa, brazo);
		float raya = abs(d + 0.03) - 0.033;
		float lleno = (1.0 - smoothstep(-aa, aa, raya)) * esquina;
		float contorno = (1.0 - smoothstep(-aa, aa, raya - 0.03)) * smoothstep(medio - 0.37 - aa, medio - 0.37 + aa, brazo);
		float relleno = (1.0 - smoothstep(-aa, aa, d)) * 0.035;
		c = mix(color.rgb, tinta, clamp(contorno - lleno, 0.0, 1.0));
		a = max(max(lleno * 0.86, contorno * 0.72), relleno);
	} else {
		float rn = length(p);                                                  // redondo: sin esquinas
		float dentro = 1.0 - smoothstep(medio - 0.34, medio - 0.2, rn);        // una mancha suelta por casilla: no se encadenan
		float t = abs(fract((p.x + p.y) / 0.42) - 0.5) * 0.42 * 0.7071;          // distancia al eje de la raya
		float raya = 1.0 - smoothstep(0.03 - aa, 0.03 + aa, t);
		float contorno = 1.0 - smoothstep(0.052 - aa, 0.052 + aa, t);
		c = mix(tinta, color_no.rgb, raya);
		a = max(max(raya * 0.6, contorno * 0.34), 0.07) * dentro;
		c = mix(c, color_no.rgb, step(contorno, 0.001));
	}
	ALBEDO = c;
	ALPHA = a * visible * dato.y;
}
"""

static var _sombreador: Shader = null

## Para las pruebas y para medir: cuántas casillas se comprobaron en el último fotograma, el máximo desde que existe y lo que costaron (ms).
var comprobadas_fotograma: int = 0
var max_comprobadas: int = 0
var ms_fotograma: float = 0.0
var max_ms: float = 0.0

var _sabido: Dictionary = {}          ## Vector2i -> bool (vale)
var _pared: Dictionary = {}           ## Vector2i -> true: no vale y es una pared (no se raya)
var _aparece: Dictionary = {}         ## Vector2i -> ms en que se dibujó por primera vez
var _pendientes: Array[Vector2i] = []
var _al_alcance: Array[Vector2i] = [] ## las candidatas de ahora, del centro hacia fuera
var _clave: String = ""
var _rumbo: int = -1
var _turno: int = 0
var _fotograma: int = -1
var _mm: MultiMesh = null
var _mat: ShaderMaterial = null


static func sombreador() -> Shader:
	if _sombreador == null:
		_sombreador = Shader.new()
		_sombreador.code = CODIGO
	return _sombreador


func _init() -> void:
	name = "CasillasPosicion"
	_mat = ShaderMaterial.new()
	_mat.shader = sombreador()
	_mat.render_priority = -1             # debajo de la casilla apuntada y del resto del indicador
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * Terreno3D.casilla * LADO
	plano.material = _mat
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = plano
	_mm.instance_count = MAX_CASILLAS
	_mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 2.0
	add_child(mi)
	_mat.set_shader_parameter("lado", Terreno3D.casilla * LADO)
	_mat.set_shader_parameter("alto_hierba", ALTO_HIERBA)


## Lo marcado ahora: casilla -> vale. Solo las que están al alcance y ya comprobadas.
func marcadas() -> Dictionary:
	var r: Dictionary = {}
	for c in _al_alcance:
		if _sabido.has(c):
			r[c] = _sabido[c]
	return r


## ¿Queda algo de la pasada por comprobar?
func pasada_terminada() -> bool:
	return _pendientes.is_empty()


## Un fotograma de apuntado. `lanzador` es el Lanzador3D, `datos` su `_preparado`, `dir` la dirección con la que saldría y `apuntadas` las cajas de la casilla apuntada
## (`_prev_casillas`): donde haya una visible no se pinta, manda ella.
func actualizar(lanzador: Node, datos: Dictionary, dir: Vector3, color: Color, apuntadas: Array) -> void:
	var jugadora: Node3D = lanzador.get("jugador") as Node3D
	if jugadora == null:
		return
	var yo: Vector3 = jugadora.position
	_mat.set_shader_parameter("color", color)
	_mat.set_shader_parameter("color_no", Apuntado3D.COLOR_NO)
	_mat.set_shader_parameter("jugadora", jugadora.global_position)
	_candidatas(lanzador, yo)
	var rumbo: int = posmod(roundi(atan2(dir.z, dir.x) / (PI / 4.0)), 8)
	var clave: String = "%s|%s|%s|%s|%s" % [Terreno3D.celda_de(yo), datos.get("indice", -1), (datos.get("hechizo") as Object).get_instance_id() if datos.get("hechizo") != null else 0,
		datos.get("sobrecarga", false), lanzador.get("POSICION_BAJO_PIES")]
	if clave != _clave:
		_clave = clave
		_pendientes = _al_alcance.duplicate()
	else:
		var mia: Vector2i = Terreno3D.celda_de(yo)
		if rumbo != _rumbo and not _pendientes.has(mia):
			_pendientes.push_front(mia)      # bajo los pies la dirección es la del puntero: es la única que cambia al girar
		for c in _al_alcance:            # al andar dentro de la casilla entra alguna en el alcance
			if not _sabido.has(c) and not _pendientes.has(c):
				_pendientes.append(c)
	_rumbo = rumbo
	if _fotograma != Engine.get_process_frames():         # un solo turno por fotograma, se llame las veces que se llame
		_fotograma = Engine.get_process_frames()
		_comprobar(lanzador, datos, dir, yo)
	_pintar(apuntadas)
	visible = not bool(lanzador.get("_fijado"))


func _candidatas(lanzador: Node, yo: Vector3) -> void:
	var cas: float = Terreno3D.casilla
	var tope: float = float(lanzador.get("ALCANCE_ORIGEN")) * cas + float(lanzador.get("TOLERANCIA_ALCANCE_U"))
	var centro: Vector2i = Terreno3D.celda_de(yo)
	var n: int = ceili(tope / cas) + 1
	var lista: Array = []
	for x in range(-n, n + 1):
		for z in range(-n, n + 1):
			var c: Vector2i = centro + Vector2i(x, z)
			var p: Vector3 = Terreno3D.centro_de(c)
			var d: float = Vector2(p.x - yo.x, p.z - yo.z).length()
			if d <= tope:
				lista.append([d, c])
	lista.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	_al_alcance.clear()
	for e in lista:
		if _al_alcance.size() < MAX_CASILLAS:
			_al_alcance.append(e[1])


func _comprobar(lanzador: Node, datos: Dictionary, dir: Vector3, yo: Vector3) -> void:
	var t0: int = Time.get_ticks_usec()
	var hechas: int = 0
	if not _pendientes.is_empty():
		while hechas < POR_FOTOGRAMA and not _pendientes.is_empty():
			var c: Vector2i = _pendientes.pop_front()
			if _al_alcance.has(c):
				_mirar(lanzador, datos, dir, yo, c)
				hechas += 1
	else:
		while hechas < EN_REPOSO and not _al_alcance.is_empty():
			_turno = (_turno + 1) % _al_alcance.size()
			_mirar(lanzador, datos, dir, yo, _al_alcance[_turno])
			hechas += 1
	comprobadas_fotograma = hechas
	max_comprobadas = maxi(max_comprobadas, hechas)
	ms_fotograma = float(Time.get_ticks_usec() - t0) / 1000.0
	max_ms = maxf(max_ms, ms_fotograma)


func _mirar(lanzador: Node, datos: Dictionary, dir: Vector3, yo: Vector3, c: Vector2i) -> void:
	var origen: Vector3 = Terreno3D.centro_de(c, yo.y)
	if bool(lanzador.call("en_su_casilla", origen)):
		origen = yo                          # como `Lanzador3D`: bajo los pies nace en ella, no en el centro de la casilla
	var hacia := Vector3(origen.x - yo.x, 0.0, origen.z - yo.z)
	var d: Vector3 = hacia.normalized() if hacia.length() > 0.2 else dir
	var vale: bool = String(lanzador.call("rechazo_de_construccion", datos, origen, d)) == ""
	_sabido[c] = vale
	if not vale and bool(lanzador.call("bloqueada", c)) and not bool(lanzador.call("es_agua", c)) and not bool(lanzador.call("_hay_algo_que_reacciona_en", c)):
		_pared[c] = true
	else:
		_pared.erase(c)


func _pintar(apuntadas: Array) -> void:
	var tapadas: Dictionary = {}
	for m in apuntadas:
		if is_instance_valid(m) and (m as Node3D).visible:
			tapadas[Terreno3D.celda_de((m as Node3D).position)] = true
	var ahora: int = Time.get_ticks_msec()
	var i: int = 0
	for c in _al_alcance:
		if not _sabido.has(c) or tapadas.has(c) or _pared.has(c):
			continue
		if not _aparece.has(c):
			_aparece[c] = ahora
		_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Terreno3D.centro_de(c, Terreno3D.y_pies(c) + LEVANTE_U)))
		var fundido: float = clampf(float(ahora - int(_aparece[c])) / FUNDIDO_MS, 0.0, 1.0)
		_mm.set_instance_custom_data(i, Color(0.0 if _sabido[c] else 1.0, fundido, 0.0, 0.0))
		i += 1
	_mm.visible_instance_count = i
