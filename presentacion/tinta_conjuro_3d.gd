class_name TintaConjuro3D
extends Node3D

## TINTA DEL CONJURO (9/12, cast fase A; docs/CONCEPTO_CAST_JUGADORA_2026-12-09.md). La tinta dorada que va de la página a la mano al lanzar, la MISMA para todos los elementos
## (decisión de Pablo: «una genérica»; el elemento sale en el estallido, no en el hilo). Pero parametrizada (`perfil_tinta(elemento)`) para poder hacer una por elemento más adelante.
##   · círculo de glifos sobre la página MIENTRAS SE APUNTA (anillo plano que gira despacio y late); se va en 0,1 s al disparar o al cancelar.
##   · «voluta»: una gota estirada sale de la página y viaja en arco hasta la mano que lanza, dejando un HILO unido al libro. SUSTITUYE a la voluta elemental de `ConjuroVfx3D`.
##   · al llegar: el hilo se desvanece en ~0,1 s y aparecen dos AROS finos en la muñeca que giran y siguen a la mano hasta el «disparo», donde se abren (×2,5) y se apagan en 0,15 s.
##   · `polvo()`: la ráfaga de motas doradas y oscuras del «clac» al cerrar el libro (la llama `Jugador3D._cerrar_libro_cast`).
## Lo monta `ConjuroVfx3D.conectar` (como hijo suyo) y escucha `Lanzador3D.conjuro_fase`. Todo es unshaded, aditivo y sin sombras, como el anillo de `ConjuroVfx3D`.

## Interruptores. `activo` false = vuelve la voluta elemental de siempre y no se dibuja nada de esto (salvo el polvo del cierre).
static var activo: bool = true
## OJO: el 1/12 Pablo pidió que al conjurar desde una página solo sonara el elemento (se quitó `conjuro_arcano`, `Lanzador3D._sonar_fase_v2`). Este rasgado de papel al arrancar es nuevo (9/12):
## con este interruptor se puede quitar sin tocar nada más.
static var sonido_arrancar: bool = true

static var COLOR_TINTA: Color = Color(1.0, 0.72, 0.28)       ## ámbar dorado (la tinta de la lámina)
static var COLOR_NUCLEO: Color = Color(1.0, 0.95, 0.80)      ## el núcleo blanco cálido del hilo y de la gota
static var COLOR_POLVO_OSCURO: Color = Color(0.16, 0.09, 0.05)
## 9/12, pasada 2: con la cámara de juego 1 u ≈ 107 px. Antes el hilo (semiancho 0,025 u) medía ~5 px, los aros (radio 0,075 u) ~8 px de diámetro de tubo fino y el círculo (0,16 u) ~17 px de radio:
## se confundían con la hierba y con el ribete dorado de la manga. Ahora: hilo 0,07 u (~15 px de ancho total), aros 0,16 / 0,20 u, círculo 0,40 u (~43 px de radio).
static var ANCHO_HILO: float = 0.045                         ## SEMIancho del hilo (u): la cinta mide el doble. 9/12, pasada 3 (Pablo: «el destello dorado mucho más sutil»): 0,07 → 0,045 (~10 px en cámara de juego)
static var RADIO_GOTA: float = 0.05                          ## 9/12, pasada 3 (antes 0,07)
static var NUCLEO_HILO: float = 0.25                         ## 9/12, pasada 3: núcleo blanco cálido al 25 % del ancho (antes 40 %)
static var RUIDO: float = 0.018                              ## cuánto tiembla el hilo de lado (u)
static var RADIOS_AROS: Array = [0.10, 0.12]                 ## 9/12, pasada 3 (antes 0,16 / 0,20; al principio 0,06 / 0,075): ~26 px en cámara de juego
static var RADIO_TUBO_AROS: float = 0.010                    ## 9/12, pasada 3 (antes 0,022): aros finos
static var COLOR_AROS: Color = Color(1.0, 0.84, 0.52)        ## 9/12, pasada 3: dorado, ya no casi blanco
static var ENERGIA_AROS: float = 1.0                         ## 9/12, pasada 3 (antes 3,0): sin halo de glow
static var RADIO_GLIFOS: float = 0.32                        ## 9/12, pasada 3 (antes 0,40; al principio 0,16): ~69 px
static var ALTO_GLIFOS: float = 0.30                         ## 9/12, pasada 2 (antes 0,12): cuánto flota sobre la página
static var ENERGIA_GLIFOS: float = 0.3                       ## 9/12, pasada 3 (antes 0,7): más tenue

## 22/12/2026 (Pablo: «sí a reforzar la identidad»): LANZAS LO QUE HAS ESCRITO. Sobre el libro flotan el sello y los glifos de la página, con la letra de la jugadora y cada uno en su hueco, desde que se
## apunta hasta el disparo. Van dentro del círculo de siempre; con el proyectil de fuego, que desde el 20/12 no lleva círculos, van solas. `runas_propias` = false: el círculo genérico con marcas.
static var runas_propias: bool = true
static var ENERGIA_RUNAS: float = 0.75                       ## opacidad (con el mismo latido que el círculo)
static var GROSOR_RUNAS: float = 0.022                       ## u
static var CIRCULO_CON_RUNAS: float = 0.30                   ## el círculo baja a esta opacidad cuando lleva las runas dentro: mandan ellas
static var ALTO_RUNAS: float = 0.66                          ## u sobre la página (el círculo genérico, ALTO_GLIFOS): con la cámara a la espalda la cabeza tapaba el sello
static var CARA_A_CAMARA: float = 0.55                       ## 0 = tumbadas sobre la página, 1 = de cara a la cámara (el círculo genérico, 0,3)
const T_ESCRIBE_RUNAS: float = 0.30                          ## s reales en escribirse solas al empezar a apuntar
const T_MAX_CONJURO: float = 1.5                             ## si el disparo no llega, las runas se van

const SEGMENTOS_HILO: int = 12
const ALTO_ARCO_TINTA: float = 0.55                          ## 9/12, pasada 2 (antes 0,25): el arco pasa por encima del hombro
const ATRAS_ARCO: float = 0.15                               ## 9/12, pasada 2: y algo hacia atrás del cuerpo (opuesto a la dirección de lanzamiento)
const T_PERSISTE_HILO: float = 0.22                          ## 9/12, pasada 2: el hilo entero se queda tras llegar la gota (para leer el gesto)
const T_RECOGE_HILO: float = 0.12                            ## 9/12, pasada 2: y se recoge hacia la mano mientras baja el alfa
const T_FUNDIDO_HILO: float = 0.1
const T_FUNDIDO_GLIFOS: float = 0.1
const T_APAGAR_AROS: float = 0.15
const ESCALA_ABRIR_AROS: float = 1.6                         ## 9/12, pasada 3 (antes 2,5): se abren menos al disparar
const T_AUTOLIMPIEZA: float = 6.0                            ## si el disparo no llega (jugador muerto, conjuro interrumpido) los aros se retiran solos

static var _sh_anillo: Shader = null

var _lanzador: Object = null
# Voluta (gota + hilo)
var _gota: MeshInstance3D = null
var _hilo: MeshInstance3D = null
var _hilo_malla: ImmediateMesh = null
var _hilo_mat: StandardMaterial3D = null
var _desde: Vector3 = Vector3.ZERO
var _k: float = 1.0                       ## progreso de la gota (0 → 1); >= 1 = ya llegó
var _dura: float = 0.1
var _viajando: bool = false
var _t_fundido_hilo: float = -1.0         ## s desde que llegó la gota (-1 = no): persiste T_PERSISTE_HILO y luego se recoge T_RECOGE_HILO
var _atras: Vector3 = Vector3.ZERO        ## desplazamiento del punto de control del arco hacia atrás del cuerpo
var _t_ruido: float = 0.0
# Aros de la muñeca
var _solo_chispas := false
var _aros: Node3D = null
var _aro_a: MeshInstance3D = null
var _aro_b: MeshInstance3D = null
var _aros_mat: StandardMaterial3D = null
var _aros_cierre: bool = false            ## ya se están abriendo y apagando (tras el disparo)
var _t_aros: float = 0.0
# Círculo de glifos
var _glifos: MeshInstance3D = null
var _glifos_mat: ShaderMaterial = null
var _glifos_alfa: float = 0.0
var _t_glifos: float = 0.0
# Las runas de la página sobre el libro
var _runas: RunasTinta3D = null
var _runas_alfa: float = 0.0
var _runas_escritas: float = 0.0
var _t_conjurando: float = -1.0           ## s desde la fase «runa» de un conjuro; -1 = ninguno


## El perfil de la tinta de un elemento. HOY es el genérico para todos: es el gancho para variarla por elemento más adelante (color, núcleo, ancho, ruido, radios de los aros).
static func perfil_tinta(_elemento: String) -> Dictionary:
	return {"color": COLOR_TINTA, "nucleo": COLOR_NUCLEO, "ancho": ANCHO_HILO, "ruido": RUIDO, "aros": RADIOS_AROS.duplicate()}


## Crea el nodo, lo cuelga de `padre` y lo conecta a `conjuro_fase` del Lanzador. Null si no hay señal a la que engancharse.
static func conectar(lanzador: Object, padre: Node) -> TintaConjuro3D:
	if lanzador == null or not lanzador.has_signal("conjuro_fase") or padre == null:
		return null
	var t := TintaConjuro3D.new()
	t.name = "TintaConjuro3D"
	padre.add_child(t)
	t._lanzador = lanzador
	lanzador.connect("conjuro_fase", Callable(t, "_al_fase"))
	return t


func _al_fase(fase: String, elemento: String, posicion: Vector3) -> void:
	if not is_inside_tree():
		return
	match fase:
		"runa":
			limpiar()
			_t_conjurando = 0.0
		"voluta":
			if activo:
				_arrancar_voluta(elemento, posicion)
		"disparo":
			_t_conjurando = -1.0
			_disparo()


## Retira lo que quede (hilo, gota y aros) sin apagarlo despacio. El círculo de glifos se va solo (fundido) al dejar de apuntar.
func limpiar() -> void:
	_viajando = false
	_t_fundido_hilo = -1.0
	_k = 1.0
	if is_instance_valid(_gota):
		_gota.queue_free()
	_gota = null
	if is_instance_valid(_hilo):
		_hilo.queue_free()
	_hilo = null
	_hilo_malla = null
	_hilo_mat = null
	_quitar_aros()


func _quitar_aros() -> void:
	if is_instance_valid(_aros):
		_aros.queue_free()
	_aros = null
	_aro_a = null
	_aro_b = null
	_aros_mat = null
	_aros_cierre = false


## ¿Hay algo de la tinta de un conjuro vivo? (la prueba lo mira; el círculo de glifos no cuenta.)
func hilo_vivo() -> bool:
	return is_instance_valid(_hilo) and _hilo.visible


func aros_vivos() -> bool:
	return is_instance_valid(_aros)


func glifos_visibles() -> bool:
	return is_instance_valid(_glifos) and _glifos.visible


func runas_visibles() -> bool:
	return is_instance_valid(_runas) and _runas_alfa > 0.0


# ------------------------------------------------------------------ materiales

static func _material_aditivo(color: Color, con_color_vertice: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = color
	m.vertex_color_use_as_albedo = con_color_vertice
	m.disable_receive_shadows = true
	return m


# ------------------------------------------------------------------ voluta: gota + hilo

func _arrancar_voluta(elemento: String, desde: Vector3) -> void:
	var p: Dictionary = perfil_tinta(elemento)
	limpiar()
	_solo_chispas = _lanzador is Lanzador3D and VfxToyJuego.carga_solo_chispas((_lanzador as Lanzador3D).conjuro_actual.get("hechizo") as Hechizo)
	_desde = desde
	_t_ruido = 0.0
	var t: Array = [0.1, 0.25, 0.1]
	if _lanzador != null and _lanzador.has_method("tiempos_conjuro"):
		t = _lanzador.call("tiempos_conjuro", elemento)
	if _lanzador != null and "tiempos_fase_actual" in _lanzador:
		var real: Variant = _lanzador.get("tiempos_fase_actual")
		if real is Array and (real as Array).size() == 3:
			t = real as Array
	_dura = maxf(float(t[1]), 0.05)
	_k = 0.0
	_viajando = true
	_atras = Vector3.ZERO
	if _lanzador != null and "_cast_point" in _lanzador:
		var cp: Variant = _lanzador.get("_cast_point")
		if cp is Dictionary and (cp as Dictionary).get("dir") is Vector3:
			var dl: Vector3 = (cp as Dictionary)["dir"] as Vector3
			dl.y = 0.0
			if dl.length() > 0.001:
				_atras = -dl.normalized() * ATRAS_ARCO
	# La gota: una esfera estirada en la dirección del viaje.
	var esf := SphereMesh.new()
	esf.radius = RADIO_GOTA
	esf.height = esf.radius * 2.0
	esf.radial_segments = 10
	esf.rings = 5
	_gota = MeshInstance3D.new()
	_gota.mesh = esf
	_gota.material_override = _material_aditivo((p["nucleo"] as Color) * 1.0)
	_gota.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_gota)
	_gota.global_position = desde
	# El hilo: una cinta orientada a cámara, que se reconstruye cada fotograma.
	_hilo_malla = ImmediateMesh.new()
	_hilo = MeshInstance3D.new()
	_hilo.mesh = _hilo_malla
	_hilo_mat = _material_aditivo(Color(1, 1, 1, 1), true)
	_hilo.material_override = _hilo_mat
	_hilo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hilo.extra_cull_margin = 4.0
	add_child(_hilo)
	_hilo.global_transform = Transform3D.IDENTITY           # los vértices se dan en coordenadas del mundo
	if sonido_arrancar and is_inside_tree():
		Sfx.play_en(self, "pagina", desde)                   # el rasgado de papel al arrancar la tinta
	_actualizar_voluta(0.0)


## El punto de la curva de la voluta en k (0..1): Bézier cuadrática del libro a la mano con el arco de siempre.
static func punto_curva(desde: Vector3, hasta: Vector3, k: float, atras: Vector3 = Vector3.ZERO) -> Vector3:
	var medio: Vector3 = (desde + hasta) * 0.5 + Vector3(0.0, ALTO_ARCO_TINTA, 0.0) + atras
	return desde.lerp(medio, k).lerp(medio.lerp(hasta, k), k)


func _pos_libro_ahora() -> Vector3:
	if _lanzador != null and _lanzador.has_method("pos_libro"):
		return _lanzador.call("pos_libro") as Vector3
	return _desde


func _pos_mano_ahora() -> Vector3:
	if _lanzador != null and _lanzador.has_method("pos_mano"):
		return _lanzador.call("pos_mano") as Vector3
	return _desde + Vector3(0.0, 0.3, 0.3)


func _actualizar_voluta(delta: float) -> void:
	if not is_instance_valid(_hilo) or _hilo_malla == null:
		return
	var libro: Vector3 = _pos_libro_ahora()
	var mano: Vector3 = _pos_mano_ahora()
	if _viajando:
		_k = minf(_k + delta / _dura, 1.0)
	var k: float = _k
	var ke: float = k * k * (3.0 - 2.0 * k)          # la gota arranca y llega suave
	var cabeza: Vector3 = punto_curva(libro, mano, ke, _atras)
	if is_instance_valid(_gota):
		var tang: Vector3 = (punto_curva(libro, mano, minf(ke + 0.04, 1.0), _atras) - punto_curva(libro, mano, maxf(ke - 0.04, 0.0), _atras))
		var z: Vector3 = tang.normalized() if tang.length() > 0.0001 else Vector3.FORWARD
		var arriba: Vector3 = Vector3.UP if absf(z.dot(Vector3.UP)) < 0.98 else Vector3.RIGHT
		var b: Basis = Basis.looking_at(z, arriba).scaled_local(Vector3(1.0, 1.0, 2.4))
		_gota.global_transform = Transform3D(b, cabeza)
		_gota.visible = _viajando and k < 1.0
	# Llegada: la gota se acaba, el hilo se queda entero (T_PERSISTE_HILO) y salen los aros.
	if _viajando and _k >= 1.0:
		_viajando = false
		_t_fundido_hilo = 0.0
		if not _solo_chispas:
			_montar_aros()
	# Persistencia y recogida: tras T_PERSISTE_HILO el extremo del libro avanza hacia la mano (u0: 0 → 1) mientras baja el alfa.
	var u0: float = 0.0
	var alfa: float = 1.0
	if _t_fundido_hilo >= 0.0:
		_t_fundido_hilo += delta
		var t_rec: float = _t_fundido_hilo - T_PERSISTE_HILO
		if t_rec > 0.0:
			var q: float = clampf(t_rec / T_RECOGE_HILO, 0.0, 1.0)
			u0 = q * q
			alfa = 1.0 - q
			if q >= 1.0:
				_t_fundido_hilo = -1.0
				if is_instance_valid(_hilo):
					_hilo.visible = false
				if is_instance_valid(_gota):
					_gota.visible = false
				return
	if _hilo_mat != null:
		_hilo_mat.albedo_color = Color(1, 1, 1, alfa)
	# El hilo: del extremo del libro (u0) a la cabeza de la gota, en 12 segmentos, con una cinta que mira a cámara.
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() and get_viewport() != null else null
	var pts: Array[Vector3] = []
	for i in range(SEGMENTOS_HILO + 1):
		var u: float = lerpf(u0, 1.0, float(i) / float(SEGMENTOS_HILO))
		pts.append(punto_curva(libro, mano, ke * u, _atras))
	var perfil: Dictionary = perfil_tinta("")
	var ancho: float = float(perfil["ancho"])
	var ruido: float = float(perfil["ruido"])
	var col_tinta: Color = perfil["color"]
	var col_nuc: Color = perfil["nucleo"]
	_hilo_malla.clear_surfaces()
	if pts.size() >= 2 and ke > 0.001:
		for capa in range(2):                         # 0 = tinta (ancha), 1 = núcleo (fino y blanco)
			_hilo_malla.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for i in range(pts.size()):
				var u2: float = float(i) / float(pts.size() - 1)
				var tg: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)])
				tg = tg.normalized() if tg.length() > 0.0001 else Vector3.UP
				var haz: Vector3 = (cam.global_position - pts[i]).normalized() if cam != null else Vector3.BACK
				var lado: Vector3 = tg.cross(haz)
				lado = lado.normalized() if lado.length() > 0.0001 else Vector3.RIGHT
				var tiembla: float = sin(float(i) * 2.1 + _t_ruido * 22.0) * ruido * sin(u2 * PI)
				var centro: Vector3 = pts[i] + lado * tiembla
				var w: float = ancho * (0.55 + 0.45 * u2) * (NUCLEO_HILO if capa == 1 else 1.0)
				var c: Color = col_nuc if capa == 1 else col_tinta
				c.a = 0.95 if capa == 1 else 0.8
				_hilo_malla.surface_set_color(c)
				_hilo_malla.surface_add_vertex(centro - lado * w)
				_hilo_malla.surface_set_color(c)
				_hilo_malla.surface_add_vertex(centro + lado * w)
			_hilo_malla.surface_end()


# ------------------------------------------------------------------ aros de la muñeca

func _montar_aros() -> void:
	if is_instance_valid(_aros):
		return
	var perfil: Dictionary = perfil_tinta("")
	var radios: Array = perfil["aros"]
	_aros = Node3D.new()
	_aros.name = "Aros"
	add_child(_aros)
	_aros.global_position = _pos_mano_ahora()
	_aros_mat = _material_aditivo(COLOR_AROS)
	_aros_mat.albedo_color = Color(COLOR_AROS.r, COLOR_AROS.g, COLOR_AROS.b, 1.0)
	_aros_mat.emission_enabled = true                          # 9/12, pasada 2: emisión HDR dorada alrededor del núcleo casi blanco
	_aros_mat.emission = COLOR_TINTA
	_aros_mat.emission_energy_multiplier = ENERGIA_AROS
	_t_aros = 0.0
	_aros_cierre = false
	for i in range(2):
		var r: float = float(radios[mini(i, radios.size() - 1)])
		var tor := TorusMesh.new()
		tor.outer_radius = r
		tor.inner_radius = r - RADIO_TUBO_AROS * 2.0
		tor.rings = 24
		tor.ring_segments = 8
		var mi := MeshInstance3D.new()
		mi.mesh = tor
		mi.material_override = _aros_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_aros.add_child(mi)
		if i == 0:
			_aro_a = mi
		else:
			_aro_b = mi


func _actualizar_aros(delta: float) -> void:
	if not is_instance_valid(_aros):
		return
	_t_aros += delta
	_aros.global_position = _pos_mano_ahora()           # siguen a la mano cada fotograma
	# Cada aro gira sobre su propio eje (el del toro) y los dos ejes están inclinados distinto.
	if is_instance_valid(_aro_a):
		_aro_a.basis = Basis(Vector3.RIGHT, 0.95) * Basis(Vector3.UP, _t_aros * 4.2)        # 9/12, pasada 2: los dos ejes ≥ 35° entre sí (aquí ~55° y ~63°: se leen como aros, no bandas)
	if is_instance_valid(_aro_b):
		_aro_b.basis = Basis(Vector3.BACK, -1.1) * Basis(Vector3.UP, _t_aros * -5.1)
	if not _aros_cierre and _t_aros > T_AUTOLIMPIEZA:
		_quitar_aros()


func _disparo() -> void:
	# 9/12, pasada 2: el hilo NO se corta al disparar (acaba su persistencia: es lo que deja leer el gesto); los aros se abren y se apagan.
	if is_instance_valid(_aros) and not _aros_cierre:
		_aros_cierre = true
		var aros: Node3D = _aros
		var mat: StandardMaterial3D = _aros_mat
		var tw := aros.create_tween().set_parallel(true)
		tw.tween_property(aros, "scale", Vector3.ONE * ESCALA_ABRIR_AROS, T_APAGAR_AROS).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(v: float) -> void:
			if mat != null:
				mat.albedo_color.a = v
				mat.emission_energy_multiplier = ENERGIA_AROS * v, 1.0, 0.0, T_APAGAR_AROS)
		tw.chain().tween_callback(aros.queue_free)
		_aros = null            # (el tween la borra; `limpiar` ya no la ve)
		_aro_a = null
		_aro_b = null
		_aros_mat = null
		_aros_cierre = false


# ------------------------------------------------------------------ círculo de glifos sobre la página

func _libro_en_mano() -> bool:
	var jug: Object = _lanzador.get("jugador") if _lanzador != null and "jugador" in _lanzador else null
	if jug == null or not is_instance_valid(jug):
		return false
	var pj: Variant = jug.get("pj")
	if pj == null or not is_instance_valid(pj):
		return false
	var libro: Variant = (pj as Object).get("_libro")
	return libro is Node3D and is_instance_valid(libro) and (libro as Node3D).is_inside_tree()


func _apuntando() -> bool:
	return activo and _lanzador != null and "modo_lanzar" in _lanzador and bool(_lanzador.get("modo_lanzar")) and _libro_en_mano()


func _montar_glifos() -> void:
	if _sh_anillo == null:
		_sh_anillo = Shader.new()
		_sh_anillo.code = ConjuroVfx3D.CODIGO_ANILLO
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * (RADIO_GLIFOS * 2.0 / 0.93)      # el aro exterior del shader está en r = 0,93 de la mitad
	_glifos_mat = ShaderMaterial.new()
	_glifos_mat.shader = _sh_anillo
	_glifos_mat.set_shader_parameter("color", COLOR_TINTA)
	_glifos_mat.set_shader_parameter("mota", COLOR_NUCLEO)
	_glifos_mat.set_shader_parameter("progreso", 1.0)
	_glifos_mat.set_shader_parameter("marcas", 0.0 if runas_propias else 12.0)
	_glifos_mat.set_shader_parameter("alfa", 0.0)
	_glifos_mat.set_shader_parameter("destello", ENERGIA_GLIFOS)
	_glifos = MeshInstance3D.new()
	_glifos.mesh = quad
	_glifos.material_override = _glifos_mat
	_glifos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glifos.visible = false
	add_child(_glifos)


func _actualizar_glifos(delta: float) -> void:
	var quiere: bool = _apuntando()
	if quiere and _lanzador is Lanzador3D and VfxToyJuego.carga_solo_chispas((_lanzador as Lanzador3D)._preparado.get("hechizo") as Hechizo):
		quiere = false
		_glifos_alfa = 0.0
	if not quiere and _glifos_alfa <= 0.0:
		if is_instance_valid(_glifos) and _glifos.visible:
			_glifos.visible = false
		return
	if not is_instance_valid(_glifos):
		_montar_glifos()
	_glifos_alfa = move_toward(_glifos_alfa, 1.0 if quiere else 0.0, delta / T_FUNDIDO_GLIFOS)
	_t_glifos += delta
	_glifos.visible = _glifos_alfa > 0.0
	if not _glifos.visible:
		return
	_glifos.global_transform = _sobre_la_pagina()
	_glifos_mat.set_shader_parameter("giro", _t_glifos * 0.9)
	_glifos_mat.set_shader_parameter("alfa", _glifos_alfa * (CIRCULO_CON_RUNAS if runas_propias else 1.0) * (0.65 + 0.35 * sin(_t_glifos * 6.0)))


## Flota sobre la página, tumbada y algo inclinada hacia la cámara. `derecha`: su arriba es el arriba de la pantalla (las runas se leen).
func _sobre_la_pagina(derecha: bool = false) -> Transform3D:
	var pos: Vector3 = (_lanzador.call("pos_libro") as Vector3) + Vector3(0.0, ALTO_RUNAS if runas_propias else ALTO_GLIFOS, 0.0)
	var normal: Vector3 = Vector3.UP
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() and get_viewport() != null else null
	if cam != null:
		var a_cam: Vector3 = (cam.global_position - pos).normalized()
		normal = Vector3.UP.lerp(a_cam, CARA_A_CAMARA if runas_propias else 0.3).normalized()
	# El quad mira a +Z: se lleva su +Z a `normal`.
	var ref: Vector3 = Vector3.FORWARD if absf(normal.dot(Vector3.FORWARD)) < 0.98 else Vector3.RIGHT
	var x: Vector3 = ref.cross(normal).normalized()
	if derecha and cam != null:
		x = cam.global_basis.y.cross(normal).normalized()
	var y: Vector3 = normal.cross(x).normalized()
	return Transform3D(Basis(x, y, normal), pos)


func _pagina_que_lanza() -> int:
	var lz := _lanzador as Lanzador3D
	return lz._pagina_rapida if lz._pagina_rapida >= 0 else int(lz._preparado.get("indice", lz.page))


func _actualizar_runas(delta: float) -> void:
	var real: float = delta / maxf(Engine.time_scale, 0.05)            # apuntando, el mundo va a cámara lenta; la tinta no
	if _t_conjurando >= 0.0:
		_t_conjurando += delta
		if _t_conjurando > T_MAX_CONJURO:
			_t_conjurando = -1.0
	var quiere: bool = runas_propias and _lanzador is Lanzador3D and (_apuntando() or (activo and _t_conjurando >= 0.0 and is_instance_valid(_runas)))
	if quiere and not is_instance_valid(_runas):
		var polis: Array = RunasTinta3D.componer(RunasTinta3D.de_pagina(_lanzador as Grimorio, _pagina_que_lanza()))
		if polis.is_empty():
			return
		_runas = RunasTinta3D.crear(polis, RADIO_GLIFOS * 0.86, GROSOR_RUNAS, true)
		_runas.dar("color", COLOR_TINTA)
		_runas.dar("punta", COLOR_NUCLEO)
		_runas_alfa = 0.0
		_runas_escritas = 0.0
		add_child(_runas)
	if not is_instance_valid(_runas):
		return
	_runas_alfa = move_toward(_runas_alfa, 1.0 if quiere else 0.0, real / T_FUNDIDO_GLIFOS)
	if not quiere and _runas_alfa <= 0.0:
		_runas.queue_free()
		_runas = null
		return
	_runas_escritas = minf(_runas_escritas + real / T_ESCRIBE_RUNAS, 1.0)
	_runas.global_transform = _sobre_la_pagina(true)
	_runas.dar("progreso", _runas_escritas)
	_runas.dar("alfa", _runas_alfa * ENERGIA_RUNAS * (0.85 + 0.15 * sin(_t_ruido * 6.0)))


func _process(delta: float) -> void:
	if _lanzador == null or not is_instance_valid(_lanzador):
		return
	_t_ruido += delta
	_actualizar_voluta(delta)
	_actualizar_aros(delta)
	_actualizar_glifos(delta)
	_actualizar_runas(delta)


# ------------------------------------------------------------------ polvo de tinta del cierre

## Ráfaga de 10–14 motas doradas y oscuras que salen de `pos` (las tapas del libro al cerrarse). Vida ~0,4 s y se borra sola. La llama el «clac» (`Jugador3D._cerrar_libro_cast`).
static func polvo(padre: Node, pos: Vector3) -> void:
	if padre == null or not is_instance_valid(padre) or not padre.is_inside_tree():
		return
	var raiz := Node3D.new()
	raiz.name = "PolvoTinta"
	padre.add_child(raiz)
	raiz.global_position = pos
	var oro: StandardMaterial3D = _material_aditivo(COLOR_TINTA)
	var oscuro := StandardMaterial3D.new()
	oscuro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	oscuro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	oscuro.albedo_color = COLOR_POLVO_OSCURO
	oscuro.disable_receive_shadows = true
	var n: int = 16
	var tw := raiz.create_tween().set_parallel(true)
	for i in range(n):
		var m := MeshInstance3D.new()
		var esf := SphereMesh.new()
		var r: float = randf_range(0.04, 0.06)          # 9/12, pasada 2: motas de 0,04–0,06 u (antes 0,012–0,03)
		esf.radius = r
		esf.height = r * 2.0
		esf.radial_segments = 8
		esf.rings = 4
		m.mesh = esf
		m.material_override = oro if i % 4 != 3 else oscuro      # 75 % doradas, 25 % oscuras
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(m)
		var dir: Vector3 = Vector3(randf_range(-1.0, 1.0), randf_range(-0.2, 1.0), randf_range(-1.0, 1.0)).normalized()
		var fin: Vector3 = dir * randf_range(0.3, 0.45)        # se abren ~0,4 u
		tw.tween_property(m, "position", fin, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(m, "scale", Vector3.ONE * 0.05, 0.35).set_delay(0.15)
	tw.chain().tween_callback(raiz.queue_free)
