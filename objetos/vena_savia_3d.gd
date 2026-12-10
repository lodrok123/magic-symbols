class_name VenaSavia3D
extends Node3D

## LA VENA (10/12/2026; pieza `vena` de Puzle3D: `; pieza <id> vena <x> <y> largo=<casillas> dir=e|o|n|s llena=si|no`). PRIMERA PASADA de la sala «La vena recta»
## (docs/CONCEPTOS_SALA_HAZ_2026-12-10.md, concepto 1; lámina docs/laminas_sala_haz/01_vena.png): el canal recto de piedra por el que los escribas mouros
## llevaban la savia de Giamonios hasta su tintero.
##
## QUÉ ES: una tira de piedra a ras de suelo (dos labios bajos y un surco oscuro entre ellos) que empieza en el BORDE de su casilla (la cara de atrás según
## `dir`) y corre `largo` casillas. Se pisa: SIN colisión. Seca es solo el surco. `llenar()`: la savia roja corre por el surco de su principio a su final en
## T_CORRE s (con un frente más brillante) y luego se queda encendida con un latido lento (y unas luces rojas suaves a lo largo); al llegar emite `llena`.
## `llena=si` nace llena (sin animación). Si ya está llena o corriendo, `llenar()` no hace nada.
##
## `dir`: solo `e` está mirada a fondo (la sala la pone de oeste a este con la cámara al norte); las otras tres giran la pieza entera.
## SOMBREADOR: propio y mínimo (flujo que avanza + frente + latido) en vez de `savia_venas.gdshader`, que está hecho para vetas sobre mallas de raíz.

signal llena                          ## la savia acaba de llegar al final
signal empezo                         ## la savia echa a correr

const T_CORRE: float = 1.2            ## s que tarda la savia en recorrer la vena entera
const ANCHO: float = 0.62             ## u: ancho total de la tira (labios incluidos)
const SURCO: float = 0.34             ## u: ancho del surco (donde corre la savia)
const ALTO_LABIO: float = 0.05        ## u que asoman los labios sobre el suelo
const COLOR_PIEDRA := Color(0.36, 0.31, 0.27)
const COLOR_SURCO := Color(0.07, 0.05, 0.05)
const LUZ_CADA: float = 2.5           ## casillas entre dos luces rojas (cuando está llena)

const SAVIA := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform float progreso = 0.0;                    // 0..1: hasta dónde ha llegado la savia (a lo largo de UV.x)
uniform float largo_u = 10.0;                    // largo en u (para el flujo)
uniform float latido = 0.0;                      // 0..1 (lo mueve el script cuando ya está llena)
uniform vec3 savia : source_color = vec3(0.86, 0.10, 0.12);
uniform vec3 brillo : source_color = vec3(1.0, 0.55, 0.40);
void fragment() {
	float x = UV.x;
	float borde = smoothstep(0.0, 0.015, progreso - x);          // lo que ya pasó
	float frente = exp(-max(progreso - x, 0.0) * largo_u * 1.6) * step(x, progreso);   // el frente brilla y se apaga detrás
	float flujo = 0.5 + 0.5 * sin(x * largo_u * 5.0 - TIME * 5.0 + sin(UV.y * 9.0) * 1.3);
	float centro = 1.0 - abs(UV.y - 0.5) * 1.5;
	float base = 0.72 + 0.18 * flujo + 0.25 * latido;
	vec3 c = mix(savia, brillo, clamp(frente * 0.9 + latido * 0.18 + flujo * 0.08, 0.0, 1.0)) * base * (0.8 + 0.3 * centro);
	ALBEDO = c;
	ALPHA = borde * smoothstep(0.0, 0.18, 0.5 - abs(UV.y - 0.5));
}
"""

var celda: Vector2i = Vector2i.ZERO
var largo: int = 4
var dir: String = "e"
var llena_ya: bool = false             ## condición `llena` del mapa
var corriendo: bool = false
var cuenta: Dictionary = {}            ## qué se montó (las pruebas)
var _t: float = 0.0
var _mat: ShaderMaterial = null
var _luces: Array[OmniLight3D] = []
var _tiempo_latido: float = 0.0


func preparar(p_celda: Vector2i, p_largo: int = 4, p_dir: String = "e", p_llena: bool = false) -> void:
	celda = p_celda
	largo = maxi(p_largo, 1)
	dir = p_dir if p_dir in ["e", "o", "n", "s"] else "e"
	llena_ya = p_llena
	var s: float = Terreno3D.casilla
	# Origen: el borde de atrás de la casilla de partida (según `dir`), a ras de suelo; +X local = hacia donde corre la vena.
	var centro: Vector3 = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))
	var giro: float = {"e": 0.0, "s": -PI * 0.5, "o": PI, "n": PI * 0.5}[dir]
	rotation.y = giro
	position = centro - Vector3(cos(giro), 0.0, -sin(giro)) * s * 0.5


func _ready() -> void:
	add_to_group("vena_savia")
	_montar()
	_poner_progreso(1.0 if llena_ya else 0.0)
	set_process(llena_ya)


func _montar() -> void:
	var s: float = Terreno3D.casilla
	var largo_u: float = float(largo) * s
	var piedra := StandardMaterial3D.new()
	piedra.albedo_color = COLOR_PIEDRA
	piedra.roughness = 0.95
	var hondo := StandardMaterial3D.new()
	hondo.albedo_color = COLOR_SURCO
	hondo.roughness = 1.0
	# Labios de piedra a los dos lados y el fondo oscuro del surco (todo sin colisión: se pisa).
	var lado: float = (ANCHO - SURCO) * 0.5
	for k in [-1.0, 1.0]:
		var labio := MeshInstance3D.new()
		labio.name = "Labio%s" % ("N" if k < 0.0 else "S")
		var caja := BoxMesh.new()
		caja.size = Vector3(largo_u, ALTO_LABIO * 2.0, lado)
		labio.mesh = caja
		labio.material_override = piedra
		add_child(labio)
		labio.position = Vector3(largo_u * 0.5, 0.0, float(k) * (SURCO * 0.5 + lado * 0.5))
	var fondo := MeshInstance3D.new()
	fondo.name = "Surco"
	var plano := BoxMesh.new()
	plano.size = Vector3(largo_u, 0.02, SURCO)
	fondo.mesh = plano
	fondo.material_override = hondo
	add_child(fondo)
	fondo.position = Vector3(largo_u * 0.5, 0.012, 0.0)
	# La savia: una cinta plana dentro del surco, con el sombreador (UV.x a lo largo, UV.y a lo ancho).
	var cinta := MeshInstance3D.new()
	cinta.name = "Savia"
	var q := QuadMesh.new()
	q.size = Vector2(largo_u, SURCO * 0.92)
	q.orientation = PlaneMesh.FACE_Y
	cinta.mesh = q
	var sh := Shader.new()
	sh.code = SAVIA
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat.set_shader_parameter("largo_u", largo_u)
	_mat.render_priority = 3
	cinta.material_override = _mat
	cinta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cinta)
	cinta.position = Vector3(largo_u * 0.5, 0.03, 0.0)
	# Luces rojas suaves, apagadas hasta que la savia llega (sin sombra: son baratas).
	var n_luces: int = maxi(int(ceil(float(largo) / LUZ_CADA)), 1)
	for i in n_luces:
		var l := OmniLight3D.new()
		l.name = "Luz%d" % i
		l.light_color = Color(0.95, 0.18, 0.16)
		l.light_energy = 0.0
		l.omni_range = 3.2
		l.omni_attenuation = 1.2
		l.shadow_enabled = false
		l.light_specular = 0.0
		add_child(l)
		l.position = Vector3(largo_u * (float(i) + 0.5) / float(n_luces), 0.5, 0.0)
		_luces.append(l)
	cuenta = {"labios": 2, "surco": 1, "savia": 1, "luces": n_luces}


## Echa a correr la savia (acción `llenar` del mapa). false si ya estaba llena o corriendo.
func llenar() -> bool:
	if llena_ya or corriendo:
		return false
	corriendo = true
	_t = 0.0
	set_process(true)
	empezo.emit()
	return true


## Llena de golpe y sin animación (partida cargada: el tintero ya estaba escrito). No emite `llena`.
func llenar_ya() -> void:
	corriendo = false
	llena_ya = true
	_poner_progreso(1.0)
	set_process(true)


func _process(delta: float) -> void:
	if corriendo:
		_t += delta
		var f: float = clampf(_t / T_CORRE, 0.0, 1.0)
		_poner_progreso(f)
		if f >= 1.0:
			corriendo = false
			llena_ya = true
			llena.emit()
	if llena_ya:
		_tiempo_latido += delta
		var lat: float = 0.5 + 0.5 * sin(_tiempo_latido * 1.6)
		if _mat != null:
			_mat.set_shader_parameter("latido", lat)
		for l in _luces:
			l.light_energy = 0.35 + 0.35 * lat


func _poner_progreso(f: float) -> void:
	if _mat != null:
		_mat.set_shader_parameter("progreso", f)
		if f < 1.0:
			_mat.set_shader_parameter("latido", 0.0)
	# La luz sube con el frente: cada luz se enciende cuando la savia pasa por su sitio.
	for i in _luces.size():
		var pos: float = (float(i) + 0.5) / float(_luces.size())
		if f < 1.0:
			_luces[i].light_energy = 0.5 if f >= pos else 0.0
		elif _luces[i].light_energy <= 0.0:
			_luces[i].light_energy = 0.5
