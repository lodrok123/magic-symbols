extends Node3D
## 27/12/2026 · LAS TERRAZAS SECAS (nivel GondTerrazas): lo que es solo de este nivel. Las reglas de las víboras están en `viboras_bancal.gd`.
##   · Su tierra: clara y agrietada en seco, oscura y lisa mojada, negra donde ardió una zarza. Así se ve por dónde pueden excavar.
##   · El riego: con la flag `gondterrazas.b3.riego` (la pone la palanca) baja la compuerta, corre la acequia y el agua entra en el bancal 3 de norte a sur. No es la simulación de agua:
##     en las terrazas esa trata el escalón como pared.
##   · El vestido: muros de piedra en seco, las laderas con la viña abandonada, el lagar, los cestos. Todo fuera del paso.

const Cuestas = preload("res://mundo/cuestas_3d.gd")
const FLAG_RIEGO: String = "gondterrazas.b3.riego"
const T_COMPUERTA: float = 0.7
const T_ACEQUIA: float = 1.6                ## s en llenarse la acequia
const FILA_CADA: float = 0.75              ## s que tarda el agua en mojar cada fila
const PIEDRA := Color(0.305, 0.275, 0.235)
const MADERA := Color(0.20, 0.135, 0.085)
const PIEZAS: String = "res://arte/meshy/piezas/%s.glb"
const BOSQUE03: String = "res://arte/bosque03/%s.glb"

# la acequia, en casillas: pegada al muro del fondo, con tres bocas hacia la tierra
const AC_X0: float = 4.25
const AC_X1: float = 12.95
const AC_Z0: float = 3.12
const AC_Z1: float = 3.62
const BOCAS: Array[float] = [5.5, 8.5, 11.5]

var _mundo: Node3D = null
var _viboras: Node = null
var _montado: bool = false
var _s: float = 2.3
var _rng := RandomNumberGenerator.new()
var _img: Image = null
var _tex: ImageTexture = null
var _mat_suelo: ShaderMaterial = null
var _mat_agua: ShaderMaterial = null
var _compuerta: Node3D = null
var _compuerta_y: float = 0.0
var _t_riego: float = -1.0
var _t_mapa: float = 0.0
var _humedad: Dictionary = {}              ## Vector2i -> 0..1, para que no salte de seca a mojada


func _ready() -> void:
	_mundo = get_parent() as Node3D
	_viboras = _mundo.get_node_or_null("Viboras")
	_rng.seed = 271226


func _process(delta: float) -> void:
	if not _montado:
		if not Terreno3D.datos_propios or _viboras == null or _viboras.bancales.is_empty():
			return
		for b in _viboras.bancales.values():
			if not b.montado:
				return
		_montar()
		return
	if _t_riego < 0.0 and Flags.i().tiene(FLAG_RIEGO):
		_t_riego = 0.0
		PlayLog.event("terrazas_riego", {})
	if _t_riego >= 0.0:
		_regar(delta)
	_t_mapa -= delta
	if _t_mapa <= 0.0:
		_t_mapa = 0.1
		_pintar_mapa(0.1)


func _montar() -> void:
	_s = Terreno3D.casilla
	_montado = true
	_montar_suelo()
	_montar_muros()
	_montar_laderas()
	_montar_acequia()
	_montar_lagar()
	if Flags.i().tiene(FLAG_RIEGO):               # al volver ya está regado
		_t_riego = 1000.0
	_pintar_mapa(10.0)


## Altura (u) del suelo del bancal de esa fila.
func _y(fila: float) -> float:
	return Terreno3D.alto_suelo + Terreno3D.ALTO_NIVEL * (2.0 if fila < 12.0 else (1.0 if fila < 20.0 else 0.0))


# ---------------------------------------------------------------------------------------------------------------------
#  El riego
# ---------------------------------------------------------------------------------------------------------------------

func regando() -> bool:
	return _t_riego >= 0.0


func _regar(delta: float) -> void:
	_t_riego += delta
	var abre: float = smoothstep(0.0, 1.0, _t_riego / T_COMPUERTA)
	_compuerta.position.y = _compuerta_y + 0.62 * abre
	_mat_agua.set_shader_parameter("lleno", clampf((_t_riego - T_COMPUERTA * 0.5) / T_ACEQUIA, 0.0, 1.0))
	var filas: float = (_t_riego - T_COMPUERTA - T_ACEQUIA) / FILA_CADA
	var b: Node = _viboras.bancales["b3"]
	for c: Vector2i in b.casillas_de_tierra():
		var lejos: float = 99.0                                # entra por las bocas y se abre en abanico
		for x in BOCAS:
			lejos = minf(lejos, float(c.y - 4) + absf(float(c.x) + 0.5 - x) * 0.45)
		if lejos <= filas:
			b.regar(c)


# ---------------------------------------------------------------------------------------------------------------------
#  La tierra
# ---------------------------------------------------------------------------------------------------------------------

const SUELO: String = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
uniform sampler2D mapa : filter_linear, repeat_disable;
uniform sampler2D tierra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 rejilla;
uniform float casilla = 2.3;
varying vec3 m;
float azar(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 azar2(vec2 p){ return vec2(azar(p), azar(p + 19.7)); }
float ruido(vec2 p){
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}
float grieta(vec2 p){
	vec2 i = floor(p); vec2 f = fract(p); float a = 9.0; float b = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		float d = length(g + azar2(i + g) - f);
		if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
	}
	return b - a;
}
void vertex(){ m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	vec2 c = m.xz / casilla;
	float n = ruido(m.xz * 1.9) * 0.6 + ruido(m.xz * 5.3) * 0.4;
	vec4 k = texture(mapa, (c + (vec2(ruido(m.xz * 1.3), ruido(m.zx * 1.3 + 7.0)) - 0.5) * 0.35) / rejilla);
	float mojada = smoothstep(0.35, 0.65, k.r + (n - 0.5) * 0.35);
	float cocida = smoothstep(0.3, 0.75, k.g + (n - 0.5) * 0.4);
	float t = dot(texture(tierra, m.xz * 0.23).rgb, vec3(0.333));
	float t2 = dot(texture(tierra, m.zx * 0.071 + 0.3).rgb, vec3(0.333));
	float zona = ruido(m.xz * 0.45 + 3.0);
	float raja = 1.0 - smoothstep(0.015, 0.075, grieta(m.xz * 0.95 + (n - 0.5) * 0.5));
	raja *= smoothstep(0.28, 0.6, zona);
	float surco = 0.5 + 0.5 * sin(m.z * 6.2 + (n - 0.5) * 1.8);
	vec3 seca = mix(vec3(0.225, 0.165, 0.118), vec3(0.315, 0.245, 0.182), zona) * (0.62 + 0.9 * t + 0.45 * t2) * (0.9 + 0.13 * surco);
	seca *= 1.0 - 0.55 * raja;
	vec3 barro = mix(vec3(0.118, 0.080, 0.056), vec3(0.150, 0.104, 0.074), zona) * (0.6 + 1.0 * t + 0.4 * t2) * (0.82 + 0.26 * surco);
	vec3 negra = vec3(0.030, 0.026, 0.025) * (0.6 + 1.1 * t);
	ALBEDO = mix(mix(seca, barro, mojada), negra, cocida * (1.0 - 0.4 * mojada));
	float charco = mojada * smoothstep(0.5, 0.72, 1.0 - zona + 0.25 * (0.5 - surco));
	ROUGHNESS = mix(0.97, mix(0.46, 0.12, charco), mojada);
	SPECULAR = mix(0.2, 0.55, mojada);
	ALBEDO = mix(ALBEDO, vec3(0.105, 0.125, 0.140), charco * 0.75);
	ALPHA = smoothstep(0.10, 0.22, k.a + (n - 0.5) * 0.16) * (1.0 - k.b * 0.92);
}
"""


func _montar_suelo() -> void:
	var ancho: int = Terreno3D.mapa[0].length()
	var alto: int = Terreno3D.mapa.size()
	_img = Image.create(ancho, alto, false, Image.FORMAT_RGBA8)
	_tierra_hasta_el_muro()
	_tex = ImageTexture.create_from_image(_img)
	_mat_suelo = ShaderMaterial.new()
	_mat_suelo.shader = Shader.new()
	_mat_suelo.shader.code = SUELO
	_mat_suelo.render_priority = -10                       # por debajo de las marcas de los hechizos
	_mat_suelo.set_shader_parameter("mapa", _tex)
	_mat_suelo.set_shader_parameter("tierra", load("res://arte/suelo_meshy/tierra_arriba.png"))
	_mat_suelo.set_shader_parameter("rejilla", Vector2(ancho, alto))
	_mat_suelo.set_shader_parameter("casilla", _s)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for fila in range(3, 29):
		for x in range(1, 18):
			var c := Vector2i(x, fila)
			if Cuestas.es_rampa(c):
				continue
			var y: float = _y(float(fila)) + 0.022
			for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3((x + q.x) * _s, y, (fila + q.y) * _s))
	_malla("Tierra", st, _mat_suelo).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Lo que hay en cada casilla: R mojada · G quemada · B cede (otro estado del suelo la pinta: hielo, ascuas) · A es tierra.
func _pintar_mapa(dt: float) -> void:
	var ceden: Array = [EstadosSuelo3D.HELADA, EstadosSuelo3D.ELECTRIFICADA, EstadosSuelo3D.ESCOMBRO, EstadosSuelo3D.PEGAJOSA]
	for b in _viboras.bancales.values():
		var z: Rect2i = b.zona
		for fila in range(z.position.y, z.end.y):
			for x in range(z.position.x, z.end.x):
				var c := Vector2i(x, fila)
				var letra: String = Terreno3D.letra_de(c)
				if letra != "g" and letra != "z":
					continue
				var h: float = move_toward(float(_humedad.get(c, 0.0)), 1.0 if b.mojada(c) else 0.0, dt * (1.6 if b.mojada(c) else 0.35))
				_humedad[c] = h
				var cede: bool = false
				if Terreno3D.estados != null:
					for e: String in ceden:
						cede = cede or Terreno3D.estados.tiene(c, e)
				_img.set_pixel(x, fila, Color(h, 1.0 if b.cocida(c) else 0.0, 1.0 if cede else 0.0, 1.0))
	_tex.update(_img)


## Las casillas de muro que tocan tierra cuentan como tierra: así la capa llega hasta la piedra.
func _tierra_hasta_el_muro() -> void:
	for fila in range(3, 30):
		for x in range(1, 18):
			var c := Vector2i(x, fila)
			if Terreno3D.letra_de(c) != "#":
				continue
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if Terreno3D.letra_de(c + d) in ["g", "z"]:
					_img.set_pixel(x, fila, Color(0.0, 0.0, 0.0, 1.0))


# ---------------------------------------------------------------------------------------------------------------------
#  La piedra
# ---------------------------------------------------------------------------------------------------------------------

const CANTERIA: String = """
shader_type spatial;
uniform sampler2D roca : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 m; varying vec3 nn;
void vertex(){ m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; nn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment(){
	vec3 w = pow(abs(nn), vec3(4.0)); w /= w.x + w.y + w.z;
	vec3 q = m * 0.41 + COLOR.a * 3.7;
	vec3 t = texture(roca, q.zy).rgb * w.x + texture(roca, q.xz).rgb * w.y + texture(roca, q.xy).rgb * w.z;
	float g = dot(t, vec3(0.333));
	ALBEDO = COLOR.rgb * (0.45 + 1.25 * g);
	ROUGHNESS = 0.94;
	SPECULAR = 0.2;
}
"""
var _mat_piedra: ShaderMaterial = null


func _piedra() -> ShaderMaterial:
	if _mat_piedra == null:
		_mat_piedra = ShaderMaterial.new()
		_mat_piedra.shader = Shader.new()
		_mat_piedra.shader.code = CANTERIA
		_mat_piedra.set_shader_parameter("roca", load("res://arte/suelo_meshy/stone_arriba.png"))
	return _mat_piedra


## Un sillar de cantos matados: seis caras metidas hacia dentro y los doce chaflanes.
func _sillar(st: SurfaceTool, centro: Vector3, tam: Vector3, color: Color, giro: float = 0.0, canto: float = 0.05) -> void:
	var h: Vector3 = tam * 0.5
	var e: float = minf(canto, minf(h.x, minf(h.y, h.z)) * 0.6)
	var base := Basis(Vector3.UP, giro)
	var col := Color(color.r, color.g, color.b, _rng.randf())
	var ejes: Array[Vector3] = [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var v := func(sx: float, sy: float, sz: float, cara: int) -> Vector3:
		var p := Vector3(sx * (h.x - (0.0 if cara == 0 else e)), sy * (h.y - (0.0 if cara == 1 else e)), sz * (h.z - (0.0 if cara == 2 else e)))
		return centro + base * p
	var signos: Array = [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]
	for cara in 3:
		for s: float in [-1.0, 1.0]:
			var p: Array = []
			for k in signos:
				var c: Array = [0.0, 0.0, 0.0]
				c[cara] = s
				c[(cara + 1) % 3] = k[0]
				c[(cara + 2) % 3] = k[1]
				p.append(v.call(c[0], c[1], c[2], cara))
			_cuadro(st, p, base * ejes[cara] * s, col)
	for a in 3:                                       # chaflanes: entre la cara `a` y la `b`, a lo largo de la otra
		var b: int = (a + 1) % 3
		var o: int = (a + 2) % 3
		for sa: float in [-1.0, 1.0]:
			for sb: float in [-1.0, 1.0]:
				var p2: Array = []
				for k2 in [[a, -1.0], [a, 1.0], [b, 1.0], [b, -1.0]]:
					var c2: Array = [0.0, 0.0, 0.0]
					c2[a] = sa
					c2[b] = sb
					c2[o] = k2[1]
					p2.append(v.call(c2[0], c2[1], c2[2], k2[0]))
				_cuadro(st, p2, (base * (ejes[a] * sa + ejes[b] * sb)).normalized(), col.lightened(0.08))


func _cuadro(st: SurfaceTool, p: Array, n: Vector3, col: Color) -> void:
	var orden: Array = [0, 1, 2, 0, 2, 3]
	if ((p[1] as Vector3) - p[0]).cross((p[2] as Vector3) - p[0]).dot(n) > 0.0:
		orden = [0, 2, 1, 0, 3, 2]
	for i in orden:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(p[i])


func _tono() -> Color:
	var c: Color = PIEDRA * _rng.randf_range(0.72, 1.14)
	return c.lerp(Color(0.30, 0.31, 0.24), 0.45 * _rng.randf() if _rng.randf() < 0.3 else 0.0)


## Muro de piedra en seco de `a` a `b` (u, x/z), de `y0` a `y1`: hiladas desiguales y albardilla de losas.
func _muro(st: SurfaceTool, a: Vector2, b: Vector2, y0: float, y1: float, grosor: float = 0.62) -> void:
	var largo: float = a.distance_to(b)
	var d: Vector2 = (b - a) / largo
	var giro: float = -atan2(d.y, d.x)
	var y: float = y0
	while y < y1 - 0.12:
		var alto: float = minf(_rng.randf_range(0.24, 0.40), y1 - y)
		var x: float = -_rng.randf_range(0.0, 0.3)
		while x < largo:
			var w: float = _rng.randf_range(0.38, 0.95)
			var x0: float = maxf(x, 0.0)
			var x1: float = minf(x + w, largo)
			if x1 - x0 > 0.08:
				var p: Vector2 = a + d * (x0 + x1) * 0.5
				_sillar(st, Vector3(p.x, y + alto * 0.5, p.y), Vector3(x1 - x0 - 0.018, alto - 0.016, grosor + _rng.randf_range(-0.09, 0.07)), _tono(), giro + _rng.randf_range(-0.02, 0.02))
			x += w
		y += alto
	var xl: float = 0.0
	while xl < largo - 0.05:
		var wl: float = minf(_rng.randf_range(0.6, 1.15), largo - xl)
		var pl: Vector2 = a + d * (xl + wl * 0.5)
		if _rng.randf() > 0.07:                             # alguna losa caída
			_sillar(st, Vector3(pl.x, y1 + 0.075, pl.y), Vector3(wl - 0.03, 0.15, grosor + 0.2), _tono() * 1.12, giro + _rng.randf_range(-0.04, 0.04))
		xl += wl


func _montar_muros() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g: float = 0.31 / _s
	for x: float in [2.0 - g, 17.0 + g]:
		# por el lado de cada rampa, el muro del bancal alto baja con ella
		var corte_a: float = 12.0 if x < 9.0 else 14.0
		var corte_b: float = 22.0 if x < 9.0 else 20.0
		_muro(st, Vector2(x, 2.7 if x < 9.0 else 4.0) * _s, Vector2(x, corte_a) * _s, _y(12.0) - 0.1, _y(3.0) + 1.0)
		_muro(st, Vector2(x, corte_a) * _s, Vector2(x, corte_b) * _s, _y(20.0) - 0.1, _y(12.0) + 1.0)
		if x < 9.0:
			_muro(st, Vector2(x, corte_b) * _s, Vector2(x, 30.3) * _s, -0.1, _y(20.0) + 1.0)
		else:
			_muro(st, Vector2(x, corte_b) * _s, Vector2(x, 28.0) * _s, -0.1, _y(20.0) + 1.0)
			_muro(st, Vector2(x, 29.0) * _s, Vector2(x, 30.3) * _s, -0.1, _y(20.0) + 1.0)
	var alto: float = _y(3.0)
	_muro(st, Vector2(1.6, 3.0 - g) * _s, Vector2(19.0, 3.0 - g) * _s, alto - 0.1, alto + 1.75)
	# las dos puertas, al este (el lado de la ciudad): jambas, dintel y el callejón que sigue
	for fila: float in [3.0, 28.0]:
		var suelo: float = _y(fila)
		for z: float in ([4.12] if fila < 9.0 else [27.88, 29.12]):
			_sillar(st, Vector3(17.13 * _s, suelo + 1.1, z * _s), Vector3(0.8, 2.3, 0.56), PIEDRA * 1.1, 0.0, 0.07)
		_sillar(st, Vector3(17.13 * _s, suelo + 2.42, (fila + 0.5) * _s), Vector3(0.84, 0.38, 3.5), PIEDRA * 1.05, 0.0, 0.08)
		if fila > 9.0:
			_muro(st, Vector2(17.3, fila - g) * _s, Vector2(19.0, fila - g) * _s, suelo - 0.1, suelo + 1.5)
		_muro(st, Vector2(17.3, fila + 1.0 + g) * _s, Vector2(19.0, fila + 1.0 + g) * _s, suelo - 0.1, suelo + 1.05)
		_muro(st, Vector2(19.0 + g, fila - 0.2) * _s, Vector2(19.0 + g, fila + 1.2) * _s, suelo - 0.1, suelo + 1.6)
	_muro(st, Vector2(1.6, 30.0 + g) * _s, Vector2(17.4, 30.0 + g) * _s, -0.1, 0.75)      # abajo, bajo: que la cámara vea
	# la contención de cada bancal, con su bordillo a ras de la tierra de arriba
	for c in [[2.0, 15.0, 12.0], [4.0, 17.0, 20.0]]:
		var abajo: float = _y(c[2])
		var arriba: float = _y(c[2] - 1.0)
		_muro(st, Vector2(c[0], c[2] + 0.03) * _s, Vector2(c[1], c[2] + 0.03) * _s, abajo - 0.1, arriba - 0.06, 0.5)
	# las rampas: bordillo por los dos lados y una hilada al pie y otra arriba
	for f in [[15.0, 17.0, 12.0], [2.0, 4.0, 20.0]]:
		for x: float in [f[0] + 0.06, f[1] - 0.06]:
			for k in 6:
				var z: float = f[2] + (k + 0.5) / 3.0
				var y: float = lerpf(_y(f[2] - 1.0), _y(f[2]), (k + 0.5) / 6.0)
				_sillar(st, Vector3(x * _s, y + 0.02, z * _s), Vector3(0.42, 0.34, _s / 3.0 - 0.02), _tono(), _rng.randf_range(-0.03, 0.03))
		for fila: float in [f[2] - 0.04, f[2] + 2.04]:
			for k in 5:
				var x2: float = lerpf(f[0], f[1], (k + 0.5) / 5.0)
				_sillar(st, Vector3(x2 * _s, (_y(f[2] - 1.0) if fila < f[2] else _y(f[2])) - 0.02, fila * _s), Vector3(2.0 * _s / 5.0 - 0.02, 0.12, 0.62), _tono() * 1.1, _rng.randf_range(-0.03, 0.03))
	_malla("Muros", st, _piedra())


# ---------------------------------------------------------------------------------------------------------------------
#  Las laderas y la viña
# ---------------------------------------------------------------------------------------------------------------------

## Altura de la ladera en (x, z) u, por fuera de los muros.
func _y_ladera(x: float, z: float) -> float:
	var fila: float = z / _s
	var base: float = lerpf(_y(3.0), 0.0, clampf((fila - 9.0) / 15.0, 0.0, 1.0)) + 0.95
	var fuera: float = maxf(maxf(1.6 * _s - x, x - 19.0 * _s), 0.0)
	var fondo: float = maxf(2.6 * _s - z, 0.0)
	return base + fuera * 0.30 + fondo * 0.62 + 0.22 * sin(x * 0.7 + z * 0.31) + 0.16 * sin(z * 0.9 - x * 0.4)


func _montar_laderas() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paso: float = 1.15
	for r: Rect2 in [Rect2(-22.0, -20.0, 25.95, 100.0), Rect2(3.95, -20.0, 17.28 * _s - 3.95, 26.3),
			Rect2(17.28 * _s, -20.0, 25.3, 2.85 * _s + 20.0), Rect2(19.0 * _s, 2.85 * _s, 21.4, 1.4 * _s), Rect2(17.28 * _s, 4.2 * _s, 25.3, 23.65 * _s),
			Rect2(19.0 * _s, 27.85 * _s, 21.4, 1.4 * _s), Rect2(17.28 * _s, 29.2 * _s, 25.3, 14.0)]:
		var nx: int = ceili(r.size.x / paso)
		var nz: int = ceili(r.size.y / paso)
		for i in nx:
			for j in nz:
				var p: Array = []
				for q in [[0, 0], [1, 0], [1, 1], [0, 1]]:
					var x: float = minf(r.position.x + (i + q[0]) * paso, r.end.x)
					var z: float = minf(r.position.y + (j + q[1]) * paso, r.end.y)
					p.append(Vector3(x, _y_ladera(x, z), z))
				var n: Vector3 = ((p[3] as Vector3) - p[0]).cross((p[1] as Vector3) - p[0]).normalized()
				var c: Color = Color(0.34, 0.27, 0.165).lerp(Color(0.24, 0.235, 0.12), 0.5 + 0.5 * sin(i * 0.63 + j * 0.41))
				_cuadro(st, p, n, Color(c.r, c.g, c.b, 0.3))
	st.index()
	st.generate_normals()
	var mat: ShaderMaterial = _piedra().duplicate() as ShaderMaterial
	mat.set_shader_parameter("roca", load("res://arte/suelo_meshy/hierba_arriba.png"))
	_malla("Laderas", st, mat)
	_montar_vina()
	var n: int = 0
	for a in [[-0.9, 1.2, "arbol_viejo", 7.5], [-3.4, 9.0, "pino", 9.0], [-2.2, 17.5, "arbol_viejo", 7.0], [-3.8, 25.5, "arbol_redondo", 7.0], [19.6, 0.8, "pino", 9.5], [21.6, 7.6, "arbol_viejo", 7.5],
			[20.6, 16.0, "arbol_redondo", 7.0], [21.8, 24.5, "arbol_viejo", 8.0], [4.0, -2.6, "arbol_redondo", 7.0], [9.6, -3.4, "pino", 9.0], [17.2, -2.2, "arbol_viejo", 7.0]]:
		_pieza(PIEZAS % a[2], Vector3(a[0] * _s, _y_ladera(a[0] * _s, a[1] * _s) - 0.15, a[1] * _s), a[3], n * 1.7)
		n += 1


## Una cepa vieja: tronco retorcido, brazos sin podar y las hojas secas que quedan. Color de vértice; tres distintas, repetidas.
func _cepa(semilla: int) -> ArrayMesh:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tronco: Array = []
	for k in 6:
		tronco.append(Vector3(0.09 * sin(k * 1.4 + semilla), 0.16 * k, 0.08 * cos(k * 1.9 + semilla)))
	_rama(st, tronco, 0.095, 0.06, Color(0.115, 0.078, 0.052))
	for lado: float in [-1.0, 1.0]:
		for b in 3:
			var p: Vector3 = tronco[5 - (b % 2)]
			var brazo: Array = [p]
			var d := Vector3(lado, azar.randf_range(0.1, 0.55), azar.randf_range(-0.28, 0.28)).normalized()
			for k in 5:
				d = (d + Vector3(0.0, azar.randf_range(-0.38, 0.22), azar.randf_range(-0.3, 0.3))).normalized()
				p += d * 0.2
				brazo.append(p)
				if azar.randf() < 0.75:
					var h: Color = Color(0.24, 0.085, 0.040).lerp(Color(0.17, 0.115, 0.052), azar.randf())
					var u := Vector3(azar.randf_range(-1, 1), azar.randf_range(-0.6, 0.3), azar.randf_range(-1, 1)).normalized() * azar.randf_range(0.09, 0.16)
					var w: Vector3 = u.cross(Vector3(0.3, 1.0, 0.2)).normalized() * u.length() * 0.8
					for cara: float in [1.0, -1.0]:
						_cuadro(st, [p, p + u * 0.5 + w, p + u * 1.3, p + u * 0.5 - w], (u.cross(w) * cara).normalized(), Color(h.r, h.g, h.b, 0.5))
			_rama(st, brazo, 0.034, 0.012, Color(0.16, 0.105, 0.066))
	return st.commit()


func _rama(st: SurfaceTool, puntos: Array, r0: float, r1: float, col: Color) -> void:
	for i in puntos.size() - 1:
		var a: Vector3 = puntos[i]
		var b: Vector3 = puntos[i + 1]
		var d: Vector3 = (b - a).normalized()
		var u: Vector3 = d.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		var w: Vector3 = d.cross(u)
		var ra: float = lerpf(r0, r1, float(i) / (puntos.size() - 1))
		var rb: float = lerpf(r0, r1, float(i + 1) / (puntos.size() - 1))
		for k in 5:
			var n0: Vector3 = u * cos(TAU * k / 5.0) + w * sin(TAU * k / 5.0)
			var n1: Vector3 = u * cos(TAU * (k + 1) / 5.0) + w * sin(TAU * (k + 1) / 5.0)
			_cuadro(st, [a + n0 * ra, a + n1 * ra, b + n1 * rb, b + n0 * rb], (n0 + n1).normalized(), Color(col.r, col.g, col.b, 0.5))


func _montar_vina() -> void:
	var cepas: Array = [[], [], []]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lado in 2:
		for hilera in 4:
			var x: float = (0.75 - hilera * 1.05) if lado == 0 else (18.25 + hilera * 1.05)
			var z: float = 3.4
			var k: int = 0
			while z < 31.0:
				var p := Vector3(x * _s, 0.0, z * _s)
				p.y = _y_ladera(p.x, p.z) - 0.04
				var callejon: bool = lado == 1 and hilera < 2 and (absf(z - 3.5) < 0.9 or absf(z - 28.5) < 0.9)
				if _rng.randf() < 0.82 and not callejon:
					(cepas[_rng.randi() % 3] as Array).append(Transform3D(Basis(Vector3.UP, PI * 0.5 + _rng.randf_range(-0.3, 0.3)).scaled(Vector3.ONE * _rng.randf_range(0.95, 1.35)), p))
				if k % 3 == 0 and not callejon:
					_rama(st, [p + Vector3(0, -0.1, 0.9), p + Vector3(_rng.randf_range(-0.12, 0.12), 1.45, 0.9)], 0.05, 0.042, MADERA)
				k += 1
				z += 0.86
	for x: float in [3.0, 5.4, 7.8, 10.2, 12.4]:              # y detrás del muro del fondo
		for z: float in [1.4, 0.2, -1.0]:
			var p := Vector3((x + _rng.randf_range(-0.2, 0.2)) * _s, 0.0, z * _s)
			p.y = _y_ladera(p.x, p.z) - 0.04
			(cepas[_rng.randi() % 3] as Array).append(Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.3, 0.3)).scaled(Vector3.ONE * 1.25), p))
	_malla("Estacas", st, _piedra())
	for i in 3:
		_repetir(_cepa(11 + i), cepas[i], "Cepas%d" % i)


func _repetir(malla: Mesh, sitios: Array, nombre: String) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malla
	mm.instance_count = sitios.size()
	for i in sitios.size():
		mm.set_instance_transform(i, sitios[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = nombre
	mi.multimesh = mm
	mi.material_override = _piedra()
	add_child(mi)


# ---------------------------------------------------------------------------------------------------------------------
#  La acequia
# ---------------------------------------------------------------------------------------------------------------------

const AGUA: String = """
shader_type spatial;
render_mode blend_mix, cull_disabled;
uniform float lleno = 0.0;
varying vec3 m; varying vec2 uv;
float azar(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p){
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}
void vertex(){ m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; uv = UV; }
void fragment(){
	vec2 p = vec2(uv.x * 2.2 - TIME * 2.4, uv.y * 3.4);
	float o = ruido(p) * 0.6 + ruido(p * 2.3 + 4.0) * 0.4;
	float espuma = smoothstep(0.62, 0.80, o + 0.18 * smoothstep(0.30, 0.5, abs(uv.y - 0.5)));
	float frente = lleno * 1.08 - UV2.x;
	ALBEDO = mix(vec3(0.045, 0.125, 0.150), vec3(0.62, 0.74, 0.78), espuma * 0.75);
	ROUGHNESS = 0.08 + 0.4 * espuma;
	SPECULAR = 0.6;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(o - 0.5, 0.0, ruido(p + 9.0) - 0.5, 0.0)).xyz * 0.5);
	ALPHA = 0.88 * smoothstep(0.0, 0.05, frente);
}
"""


func _montar_acequia() -> void:
	var y: float = _y(3.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z0: float = AC_Z0 * _s
	var z1: float = AC_Z1 * _s
	_sillar(st, Vector3((AC_X0 + AC_X1) * 0.5 * _s, y + 0.05, (z0 + z1) * 0.5), Vector3((AC_X1 - AC_X0) * _s, 0.10, z1 - z0), PIEDRA * 0.55)
	var x: float = AC_X0 * _s
	while x < AC_X1 * _s - 0.1:                                 # el pretil, con sus tres bocas
		var w: float = minf(_rng.randf_range(0.7, 1.2), AC_X1 * _s - x)
		var tramos: Array = [Vector2(x, x + w)]
		for b in BOCAS:
			var q: Array = []
			for t: Vector2 in tramos:
				if t.y <= b * _s - 0.28 or t.x >= b * _s + 0.28:
					q.append(t)
				else:
					q.append(Vector2(t.x, b * _s - 0.28))
					q.append(Vector2(b * _s + 0.28, t.y))
			tramos = q
		for t: Vector2 in tramos:
			if t.y - t.x > 0.1:
				_sillar(st, Vector3((t.x + t.y) * 0.5, y + 0.22, z1), Vector3(t.y - t.x - 0.02, 0.44 + _rng.randf_range(-0.03, 0.03), 0.3), _tono() * 1.12, _rng.randf_range(-0.02, 0.02))
		x += w
	_sillar(st, Vector3(AC_X1 * _s, y + 0.22, (z0 + z1) * 0.5), Vector3(0.3, 0.46, z1 - z0 + 0.3), _tono() * 1.1)
	# el arca del agua, con la compuerta entre dos guías
	_sillar(st, Vector3((AC_X0 - 0.02) * _s, y + 0.45, z0 - 0.02), Vector3(0.36, 1.1, 0.34), PIEDRA * 1.15, 0.0, 0.06)
	_sillar(st, Vector3((AC_X0 - 0.02) * _s, y + 0.45, z1 + 0.02), Vector3(0.36, 1.1, 0.34), PIEDRA * 1.15, 0.0, 0.06)
	_sillar(st, Vector3((AC_X0 - 0.02) * _s, y + 1.36, (z0 + z1) * 0.5), Vector3(0.24, 0.16, z1 - z0 + 0.5), MADERA * 1.3, 0.0, 0.03)
	for z: float in [z0 - 0.02, z1 + 0.02]:
		_sillar(st, Vector3((AC_X0 - 0.02) * _s, y + 1.1, z), Vector3(0.16, 0.6, 0.16), MADERA * 1.3, 0.0, 0.02)
	for b in BOCAS:                                            # las regueras hasta la tierra
		for lado: float in [-1.0, 1.0]:
			_sillar(st, Vector3(b * _s + lado * 0.36, y + 0.05, (z1 + 4.0 * _s) * 0.5 + 0.1), Vector3(0.16, 0.16, 4.0 * _s - z1), _tono())
	_malla("Acequia", st, _piedra())
	var stc := SurfaceTool.new()
	stc.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		_sillar(stc, Vector3(0.0, 0.0, (k - 1) * 0.29), Vector3(0.09, 0.62, 0.28), MADERA * (1.2 + 0.2 * k), 0.0, 0.02)
	_sillar(stc, Vector3(0.0, 0.52, 0.0), Vector3(0.08, 0.6, 0.12), MADERA * 1.1, 0.0, 0.02)
	_compuerta = _malla("Compuerta", stc, _piedra())
	_compuerta_y = y + 0.38
	_compuerta.position = Vector3((AC_X0 - 0.02) * _s, _compuerta_y, (z0 + z1) * 0.5)
	_mat_agua = ShaderMaterial.new()
	_mat_agua.shader = Shader.new()
	_mat_agua.shader.code = AGUA
	var sta := SurfaceTool.new()
	sta.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tira := func(a: Vector3, b2: Vector3, ancho: Vector3, u0: float, u1: float) -> void:
		for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			sta.set_normal(Vector3.UP)
			sta.set_uv(Vector2(a.distance_to(b2) * q[0], q[1]))
			sta.set_uv2(Vector2(lerpf(u0, u1, q[0]), 0.0))
			sta.add_vertex(a.lerp(b2, q[0]) + ancho * (q[1] - 0.5))
	var largo: float = AC_X1 - AC_X0
	tira.call(Vector3(AC_X0 * _s, y + 0.29, (z0 + z1) * 0.5), Vector3(AC_X1 * _s, y + 0.27, (z0 + z1) * 0.5), Vector3(0, 0, z1 - z0 - 0.1), 0.0, 0.8)
	for b in BOCAS:
		var u: float = (b - AC_X0) / largo * 0.8
		var x2: float = b * _s
		tira.call(Vector3(x2, y + 0.28, z1 - 0.12), Vector3(x2, y + 0.26, z1 + 0.17), Vector3(0.52, 0, 0), u, u + 0.04)
		tira.call(Vector3(x2, y + 0.26, z1 + 0.17), Vector3(x2, y + 0.075, z1 + 0.30), Vector3(0.50, 0, 0), u + 0.04, u + 0.08)
		tira.call(Vector3(x2, y + 0.075, z1 + 0.30), Vector3(x2, y + 0.05, 4.12 * _s), Vector3(0.54, 0, 0), u + 0.08, u + 0.2)
	_malla("Agua", sta, _mat_agua).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for cx in range(4, 13):
		Terreno3D.bloquear_celda(Vector2i(cx, 3))


# ---------------------------------------------------------------------------------------------------------------------
#  El lagar y lo que dejaron
# ---------------------------------------------------------------------------------------------------------------------

func _montar_lagar() -> void:
	# el rellano de abajo: la vendimia a medias
	for a in [["cb_cesto", 2.55, 28.6, 0.6, 0.4], ["cb_cesto", 3.2, 29.3, 0.5, 1.9], ["cb_cesto", 6.3, 29.45, 0.6, 2.6]]:
		_pieza(BOSQUE03 % a[0], _en(a[1], a[2]), a[3], a[4])
	for a in [["barril", 7.4, 29.5, 1.05, 0.3], ["barril", 8.1, 29.5, 1.0, 1.4], ["jarron_roto", 2.6, 29.5, 0.6, 0.8]]:
		_pieza(PIEZAS % a[0], _en(a[1], a[2]), a[3], a[4])
	for c: Vector2i in [Vector2i(2, 28), Vector2i(2, 29), Vector2i(3, 29), Vector2i(6, 29), Vector2i(7, 29), Vector2i(8, 29)]:
		Terreno3D.bloquear_celda(c)
	# un cesto olvidado en cada bancal, sobre su losa o contra el muro, sin cerrar paso
	for a in [["cb_cesto", 16.65, 21.4, 0.55, 0.9], ["cb_cesto", 2.32, 18.4, 0.55, 2.2], ["cb_cesto", 16.65, 10.5, 0.55, 1.2]]:
		_pieza(BOSQUE03 % a[0], _en(a[1], a[2]), a[3], a[4])


func _en(x: float, z: float) -> Vector3:
	return Vector3(x * _s, _y(z), z * _s)


## Un modelo del repo, escalado a `alto` u y apoyado en `p`.
func _pieza(ruta: String, p: Vector3, alto: float, giro: float) -> void:
	if not ResourceLoader.exists(ruta):
		return
	var n: Node3D = (load(ruta) as PackedScene).instantiate() as Node3D
	add_child(n)
	var caja := AABB()
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (n.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
		caja = b if caja.size == Vector3.ZERO else caja.merge(b)
	n.basis = Basis(Vector3.UP, giro).scaled(Vector3.ONE * alto / maxf(caja.size.y, 0.01))
	n.position = p - n.basis * Vector3(caja.get_center().x, caja.position.y, caja.get_center().z)


func _malla(nombre: String, st: SurfaceTool, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nombre
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)
	return mi
