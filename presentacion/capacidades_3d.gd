class_name Capacidades3D
extends Node3D
## MEJORAS DEL PLAN DE CAPACIDADES (17/12/2026, docs/PLAN_CAPACIDADES_2026-12-17.md, aprobado por Pablo el 17/12).
## Un solo nodo que cuelga de la maqueta (lo monta prueba_test2.gd en todos los niveles) y pone, ENCIMA de la luz de cada nivel, lo que el plan
## junta en paquetes. No sustituye nada: lee lo que ya han puesto el piloto, la cámara A, la luz de zona y el ciclo de día, y solo toca SUS campos.
##
##   F1 · aire (bosque)    la niebla de profundidad del piloto empieza DETRÁS de la jugadora y no a 20 u fijos: lo lejano se aclara y ella queda limpia;
##                         sombras de nubes que corren con el viento común (Ocluso3D.VIENTO_DIR); realce de la jugadora; LUT del bosque (menos quemado,
##                         SIN sombra azul: decisión de Pablo del 10/12).
##   F2 · cueva legible    haces de luz por las grietas del techo en las salas con nombre (foco con cookie, bruma solo dentro del haz y polvo);
##                         LUT de cueva (levanta un poco los negros, sigue siendo tenue: «la luz la dan las antorchas»); realce de la jugadora.
##   Ajustes baratos       mezcla de cascadas y sombra algo blanda (PCSS) en el sol; SMAA en vez de FXAA; alpha-to-coverage en las hojas recortadas.
##   F4 · sonido de lugar  reverberación del bus «Mundo» según el estilo del nivel; el ambiente baja en combate (ducking).
##
## CÓMO SE APAGA.
##   · En el juego: Ctrl+F6 lo apaga y lo enciende todo (para comparar en el playtest). Sale un aviso en la consola.
##   · Sin abrir el juego: variable de entorno MS_CAPACIDADES=0.
##   · Cada pieza: su `static var` de abajo (PILAR = false) o su número en PERFILES.
## Lo que NO es de este nodo: el suelo sin repetición (F3) está en los shaders del suelo; los golpes (F5) en combate y objetos.

static var activo_global: bool = OS.get_environment("MS_CAPACIDADES") != "0"

# --- Interruptores por pieza ---
static var SOMBRAS_FINAS: bool = true
static var AA_SMAA: bool = true
static var A2C_HOJAS: bool = true
static var AIRE: bool = true
static var NUBES: bool = true
static var REALCE_JUGADORA: bool = true
static var LUT: bool = true
static var HACES_CUEVA: bool = true
static var REVERB: bool = true
static var DUCKING: bool = true
static var FONDO_SIN_SOMBRA: bool = false
static var SUELO_HEX: bool = true
static var GOLPE_GUIADO: bool = true
static var CASCOTES: bool = true
static var _golpes_activos: bool = false       ## lo pone `poner`: las piezas de golpes (F5) solo actúan con las mejoras encendidas

## COSTE MEDIDO (17/12, PruebaDemoNovedades, mediana de 3 ventanas; herramientas/captura_lamina_capacidades.gd modo «piezas»):
##   todo encendido +1,3 ms (10,3 → 11,6); de eso el suelo hexagonal ≈ 0,8 ms, nubes, SMAA y realce ≈ 0,2 cada una, el resto ruido.
##   Cueva: +0,1 ms (haces sin sombra).
## FONDO_SIN_SOMBRA (apagado): en el bosque las sombras son el 45 % de la GPU (9,9 → 5,4 ms sin ninguna), pero quitarle la sombra a la segunda fila
## de árboles de fuera del mapa (ArteFondoBosque, 157 de 408 lotes) no cambia la cifra: lo que pesa en la sombra es el vestido del mapa.
const FONDO_SOMBRA_CASILLAS: float = 2.2
const CAPA_REALCE: int = 16                     ## capa de render que solo ve la luz de realce (libre: el proyecto usa 1, 2, 4, 5 y 8)
const PERFILES: Dictionary = {
	"bosque": {
		"angulo_sol": 1.0,                      # grados de `light_angular_distance` (sombra blanda tipo PCSS); el piloto V7 pone 0,55
		"aire_margen": 4.0,                     # u detrás de la jugadora donde empieza la niebla de profundidad
		"aire_largo": 38.0,                     # u desde ese inicio hasta la niebla plena
		"aire_perspectiva": 0.35,               # fog_aerial_perspective (0 = color de la niebla, 1 = color del cielo)
		"nubes": 0.42,                         # opacidad máxima de la sombra de una nube (0 = sin nubes)
		"nubes_vel": 1.1,                       # u/s que corren con el viento
		"realce": 0.55,                         # energía de la luz que solo ve a la jugadora
		"lut": "bosque",
		"reverb": [0.30, 0.45, 0.07],           # tamaño de sala, amortiguación, mezcla húmeda
	},
	"cueva": {
		"angulo_sol": 0.0,
		"realce": 1.0,
		"lut": "cueva",
		"haces": true,
		"reverb": [0.78, 0.35, 0.24],
	},
	"ruinas": {
		"angulo_sol": 0.8,
		"realce": 0.45,
		"reverb": [0.62, 0.40, 0.16],
	},
}

var _m: Node = null
var _perfil: Dictionary = {}
var _estilo: String = ""
var _encendido: bool = false
var _env: Environment = null
var _sol: DirectionalLight3D = null
var _antes: Dictionary = {}                     ## campos que se tocaron, para dejarlos como estaban al apagar
var _nodos: Array[Node] = []                    ## lo que este nodo añadió (nubes, haces, realce)
var _a2c: Array = []                            ## [material, modo de antes]
var _capas_jugadora: Array = []                 ## [GeometryInstance3D, capas de antes]
var _nubes: Array[Decal] = []
var _nubes_desfase: Vector2 = Vector2.ZERO
var _reverb_i: int = -1
var _t_duck: float = 0.0
var _duck_db: float = 0.0


## Lo llama prueba_test2.gd al montar el nivel (después del ciclo de día). Devuelve el nodo, o null si está apagado del todo.
static func montar(maqueta: Node) -> Capacidades3D:
	var c := Capacidades3D.new()
	c.name = "Capacidades3D"
	c.process_priority = 200                    # después de CicloDia3D y de la cámara: lo último que escribe en la niebla
	maqueta.add_child(c)
	return c


## Cambia una pieza por su nombre (SUELO_HEX, NUBES…): la usan las capturas que miden el coste de cada una. Vale para la próxima vez que se encienda.
static func pieza(nombre: String, si: bool) -> void:
	match nombre:
		"SOMBRAS_FINAS": SOMBRAS_FINAS = si
		"AA_SMAA": AA_SMAA = si
		"A2C_HOJAS": A2C_HOJAS = si
		"AIRE": AIRE = si
		"NUBES": NUBES = si
		"REALCE_JUGADORA": REALCE_JUGADORA = si
		"LUT": LUT = si
		"HACES_CUEVA": HACES_CUEVA = si
		"REVERB": REVERB = si
		"DUCKING": DUCKING = si
		"FONDO_SIN_SOMBRA": FONDO_SIN_SOMBRA = si
		"SUELO_HEX": SUELO_HEX = si
		"GOLPE_GUIADO": GOLPE_GUIADO = si
		"CASCOTES": CASCOTES = si


## Enciende o apaga las mejoras del nivel `maqueta` (las capturas de antes y después lo usan).
static func activar_en(maqueta: Node, si: bool) -> void:
	var c: Capacidades3D = maqueta.get_node_or_null("Capacidades3D") as Capacidades3D
	if c != null:
		c.poner(si)


func _ready() -> void:
	_m = get_parent()
	# Se espera a que el piloto, la cámara A y la luz de la cueva hayan puesto lo suyo (todos lo hacen en su _ready o en el primer fotograma).
	await get_tree().process_frame
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	await get_tree().create_timer(0.5).timeout
	if not is_inside_tree():
		return
	_estilo = String(_m.get("estilo")) if _m.get("estilo") != null else ""
	if bool(_m.get("ruinas_completas")) or bool(_m.get("ruinas_interior")):
		_estilo = "ruinas"
	_perfil = PERFILES.get(_estilo, {})
	_env = _m.get("_env") as Environment
	_sol = _m.get("_sol") as DirectionalLight3D
	print("Capacidades3D: estilo «%s», %s" % [_estilo, "encendido" if activo_global else "apagado (MS_CAPACIDADES=0)"])
	if activo_global:
		poner(true)


func poner(si: bool) -> void:
	if si == _encendido:
		return
	_encendido = si
	_golpes_activos = si
	if si:
		_encender()
	else:
		_apagar()


func _input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	# 22/12/2026: Ctrl+F6 compara con y sin el plan de capacidades; es de laboratorio y en la build no debe responder (como el resto de teclas de prueba).
	if k != null and k.pressed and not k.echo and k.keycode == KEY_F6 and k.ctrl_pressed and Repertoire.teclas_de_prueba():
		poner(not _encendido)
		print("Capacidades (plan F0-F6): ", "ENCENDIDAS" if _encendido else "APAGADAS")
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------------------------------------------------------------------------------------
# Encender y apagar
# ------------------------------------------------------------------------------------------------------------------------------------------

func _encender() -> void:
	var vp: Viewport = get_viewport()
	if SOMBRAS_FINAS and _sol != null:
		_guardar(_sol, "directional_shadow_blend_splits")
		_sol.directional_shadow_blend_splits = true
		var ang: float = float(_perfil.get("angulo_sol", 0.0))
		if ang > _sol.light_angular_distance:
			_guardar(_sol, "light_angular_distance")
			_sol.light_angular_distance = ang
	if AA_SMAA and vp.screen_space_aa != Viewport.SCREEN_SPACE_AA_DISABLED:
		var smaa: int = _smaa()
		if smaa >= 0:
			_guardar(vp, "screen_space_aa")
			vp.screen_space_aa = smaa as Viewport.ScreenSpaceAA
	if A2C_HOJAS:
		_alpha_to_coverage()
	if FONDO_SIN_SOMBRA:
		_fondo_sin_sombra()
	if SUELO_HEX:                                 # F3: el suelo sin cuadrícula de repetición (shader del suelo de prueba_test2.gd)
		var ms: ShaderMaterial = _m.get("_mat_suelo") as ShaderMaterial
		if ms != null:
			_guardar(ms, "shader_parameter/hex_tiling")
			ms.set_shader_parameter("hex_tiling", 1.0)
	if _env != null and LUT and _perfil.has("lut"):
		for k in ["adjustment_enabled", "adjustment_color_correction"]:
			_guardar(_env, k)
		if not _env.adjustment_enabled:
			for k in ["adjustment_brightness", "adjustment_contrast", "adjustment_saturation"]:
				_guardar(_env, k)
			_env.adjustment_brightness = 1.0
			_env.adjustment_contrast = 1.0
			_env.adjustment_saturation = 1.0
		_env.adjustment_enabled = true
		_env.adjustment_color_correction = lut(String(_perfil["lut"]))
	if _env != null and AIRE and _perfil.has("aire_margen"):
		for k in ["fog_depth_begin", "fog_depth_end", "fog_aerial_perspective"]:
			_guardar(_env, k)
	if NUBES and float(_perfil.get("nubes", 0.0)) > 0.0:
		_montar_nubes(float(_perfil["nubes"]))
	if REALCE_JUGADORA and float(_perfil.get("realce", 0.0)) > 0.0:
		_montar_realce(float(_perfil["realce"]))
	if HACES_CUEVA and bool(_perfil.get("haces", false)):
		_montar_haces()
	if REVERB and _perfil.has("reverb"):
		_poner_reverb(_perfil["reverb"])


func _apagar() -> void:
	for n in _nodos:
		if is_instance_valid(n):
			n.queue_free()
	_nodos.clear()
	_nubes.clear()
	# Las capas de la jugadora se devuelven DOS fotogramas después de quitar la luz de realce: si se cambian en el mismo fotograma en que se
	# libera la luz que las ve, Godot 4.7.2 se cae («indexing did not unpair geometries from light», 17/12).
	await get_tree().process_frame
	await get_tree().process_frame
	for par in _a2c:
		if is_instance_valid(par[0]):
			(par[0] as BaseMaterial3D).alpha_antialiasing_mode = par[1]
	_a2c.clear()
	for par in _capas_jugadora:
		if is_instance_valid(par[0]):
			(par[0] as GeometryInstance3D).layers = par[1]
	_capas_jugadora.clear()
	for clave in _antes:
		var o: Object = (clave as Array)[0]
		if is_instance_valid(o):
			o.set((clave as Array)[1], _antes[clave])
	_antes.clear()
	_quitar_reverb()
	_aplicar_duck(0.0)
	_duck_db = 0.0


func _exit_tree() -> void:
	_golpes_activos = false
	_quitar_reverb()
	_aplicar_duck(0.0)


func _guardar(o: Object, campo: String) -> void:
	var clave: Array = [o, campo]
	for c in _antes:
		if (c as Array)[0] == o and (c as Array)[1] == campo:
			return
	_antes[clave] = o.get(campo)


func _process(delta: float) -> void:
	if not _encendido:
		return
	_aire()
	_mover_nubes(delta)
	_t_duck -= delta
	if _t_duck <= 0.0:
		_t_duck = 0.25
		_ducking()


# ------------------------------------------------------------------------------------------------------------------------------------------
# Ajustes baratos
# ------------------------------------------------------------------------------------------------------------------------------------------

static func _smaa() -> int:
	if ClassDB.class_get_enum_constants("Viewport", "ScreenSpaceAA").has("SCREEN_SPACE_AA_SMAA"):
		return ClassDB.class_get_integer_constant("Viewport", "SCREEN_SPACE_AA_SMAA")
	return -1


func _fondo_sin_sombra() -> void:
	var fondo: Node = _m.get_node_or_null("ArteFondoBosque")
	if fondo == null:
		return
	var s: float = Terreno3D.casilla
	var mapa: Variant = _m.get("_mapa")
	var lado: int = int(_m.get("_lado")) if _m.get("_lado") != null else 0
	if not (mapa is PackedStringArray) or lado <= 0:
		return
	var rect := Rect2(0.0, 0.0, float(lado) * s, float((mapa as PackedStringArray).size()) * s).grow(FONDO_SOMBRA_CASILLAS * s)
	var n: int = 0
	var total: int = 0
	for nd in fondo.find_children("*", "GeometryInstance3D", true, false):
		var g: GeometryInstance3D = nd as GeometryInstance3D
		if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		total += 1
		var caja: AABB = g.global_transform * g.get_aabb()
		if not rect.intersects(Rect2(caja.position.x, caja.position.z, caja.size.x, caja.size.z)):
			_guardar(g, "cast_shadow")
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n += 1
	print("Capacidades3D: fondo sin sombra en %d de %d lotes" % [n, total])


## Las hojas y matas de material estándar con recorte (alpha scissor/hash) pasan a alpha-to-coverage: con el MSAA 4× que ya hay, el borde
## recortado deja de verse dentado. Los shaders propios (follaje de los packs) no se tocan: no tienen ese campo.
func _alpha_to_coverage() -> void:
	var vistos: Dictionary = {}
	for n in _m.find_children("*", "GeometryInstance3D", true, false):
		var g: GeometryInstance3D = n as GeometryInstance3D
		var mats: Array = [g.material_override]
		if g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
			var mi: MeshInstance3D = g as MeshInstance3D
			for s in mi.mesh.get_surface_count():
				mats.append(mi.get_surface_override_material(s))
				mats.append(mi.mesh.surface_get_material(s))
		for mat in mats:
			var b: BaseMaterial3D = mat as BaseMaterial3D
			if b == null or vistos.has(b):
				continue
			vistos[b] = true
			if b.transparency in [BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR, BaseMaterial3D.TRANSPARENCY_ALPHA_HASH] \
					and b.alpha_antialiasing_mode == BaseMaterial3D.ALPHA_ANTIALIASING_OFF:
				_a2c.append([b, b.alpha_antialiasing_mode])
				b.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
	print("Capacidades3D: alpha-to-coverage en %d materiales recortados" % _a2c.size())


# ------------------------------------------------------------------------------------------------------------------------------------------
# F1 · aire, nubes, realce y LUT
# ------------------------------------------------------------------------------------------------------------------------------------------

## La niebla de profundidad del piloto empezaba a 20 u fijos de la cámara. Aquí empieza `aire_margen` u DETRÁS de la jugadora, así que ella y lo
## que la rodea quedan limpios y lo de más allá se aclara con el aire. Con niebla exponencial (sin piloto) solo se pone la perspectiva aérea.
func _aire() -> void:
	if _env == null or not AIRE or not _perfil.has("aire_margen") or not _env.fog_enabled:
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	var jug: Node3D = _m.get("_jugador") as Node3D
	if cam == null or jug == null:
		return
	_env.fog_aerial_perspective = float(_perfil["aire_perspectiva"])
	if _env.fog_mode == Environment.FOG_MODE_DEPTH:
		var d: float = cam.global_position.distance_to(jug.global_position) + float(_perfil["aire_margen"])
		_env.fog_depth_begin = d
		_env.fog_depth_end = d + float(_perfil["aire_largo"])


## Sombras de nubes: una textura de ruido sin costuras de lado NUBE_LADO, pintada con Decal sobre el suelo, en 3 × 3 copias alrededor de la
## jugadora. Como el ruido se repite justo cada NUBE_LADO, mover el bloque de copias de casilla en casilla no se nota: las nubes quedan quietas en el
## mundo y solo corren con el viento. Oscurecen el albedo desde arriba (también a quien pasa por debajo).
const NUBE_LADO: float = 56.0

func _montar_nubes(fuerza: float) -> void:
	var ruido := FastNoiseLite.new()
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = 0.9 / NUBE_LADO
	ruido.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.width = 512
	tex.height = 512
	tex.seamless = true
	tex.noise = ruido
	var g := Gradient.new()
	var c := Color(0.02, 0.03, 0.02)            # casi negro neutro: la sombra la tiñe el cielo, no la nube (nada de azul)
	g.set_color(0, Color(c, fuerza))
	g.set_color(1, Color(c, 0.0))
	g.add_point(0.42, Color(c, fuerza * 0.85))
	g.add_point(0.56, Color(c, 0.0))
	tex.color_ramp = g
	for i in 9:
		var d := Decal.new()
		d.name = "NubeSombra%d" % i
		d.size = Vector3(NUBE_LADO, 30.0, NUBE_LADO)
		d.texture_albedo = tex
		d.albedo_mix = 1.0
		d.upper_fade = 0.0
		d.lower_fade = 0.0
		d.cull_mask = 1                         # solo la capa 1 (el mundo): no se pinta sobre el agua ni los efectos
		add_child(d)
		_nodos.append(d)
		_nubes.append(d)
	_mover_nubes(0.0)


func _mover_nubes(delta: float) -> void:
	if _nubes.is_empty():
		return
	var jug: Node3D = _m.get("_jugador") as Node3D
	if jug == null:
		return
	var v: Vector2 = Ocluso3D.VIENTO_DIR.normalized() if Ocluso3D.VIENTO_DIR.length() > 0.01 else Vector2(0.8, 0.6)
	_nubes_desfase = (_nubes_desfase + v * float(_perfil.get("nubes_vel", 1.0)) * delta)
	_nubes_desfase = Vector2(fposmod(_nubes_desfase.x, NUBE_LADO), fposmod(_nubes_desfase.y, NUBE_LADO))
	var p: Vector3 = jug.global_position
	var base := Vector2(floorf((p.x - _nubes_desfase.x) / NUBE_LADO) * NUBE_LADO + _nubes_desfase.x,
			floorf((p.z - _nubes_desfase.y) / NUBE_LADO) * NUBE_LADO + _nubes_desfase.y)
	for i in 9:
		var dx: int = i % 3 - 1
		var dz: int = i / 3 - 1
		_nubes[i].global_position = Vector3(base.x + (dx + 0.5) * NUBE_LADO, p.y + 6.0, base.y + (dz + 0.5) * NUBE_LADO)


## Una luz pequeña y sin sombra que SOLO ve a la jugadora (capa CAPA_REALCE): la separa del claro donde está sin aclarar el suelo.
func _montar_realce(energia: float) -> void:
	var jug: Node3D = _m.get("_jugador") as Node3D
	if jug == null:
		return
	var bit: int = 1 << (CAPA_REALCE - 1)
	for n in jug.find_children("*", "GeometryInstance3D", true, false):
		var g: GeometryInstance3D = n as GeometryInstance3D
		if g.layers & 1:
			_capas_jugadora.append([g, g.layers])
			g.layers = g.layers | bit
	var luz := OmniLight3D.new()
	luz.name = "RealceJugadora"
	luz.light_cull_mask = bit
	luz.shadow_enabled = false
	luz.omni_range = 3.0
	luz.omni_attenuation = 0.8
	luz.light_energy = energia
	luz.light_color = Color(1.0, 0.97, 0.92)
	luz.light_specular = 0.2
	jug.add_child(luz)
	luz.position = Vector3(0.0, 1.9, 0.0)
	_nodos.append(luz)
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:                             # un poco hacia la cámara: ilumina la cara que se ve
		var hacia: Vector3 = cam.global_position - jug.global_position
		hacia.y = 0.0
		if hacia.length() > 0.01:
			luz.position += hacia.normalized() * 1.2


## LUT de una dimensión (cada canal por su curva). Ninguna tiñe las sombras de azul (Pablo, 10/12).
##   bosque: comprime las luces (los claros dejan de quemarse) y deja medios y sombras como estaban;
##   cueva:  levanta un poco los negros y los medios bajos, cálido-neutro, para que entre antorchas se lean las formas; las luces no cambian.
static func lut(nombre: String) -> GradientTexture1D:
	var g := Gradient.new()
	match nombre:
		"bosque":
			g.set_color(0, Color(0.0, 0.0, 0.0))
			g.set_color(1, Color(0.93, 0.93, 0.92))
			g.add_point(0.5, Color(0.5, 0.5, 0.5))
			g.add_point(0.8, Color(0.77, 0.77, 0.765))
		"cueva":
			g.set_color(0, Color(0.035, 0.030, 0.026))
			g.set_color(1, Color(1.0, 1.0, 1.0))
			g.add_point(0.12, Color(0.165, 0.155, 0.145))
			g.add_point(0.35, Color(0.40, 0.39, 0.38))
		_:
			g.set_color(0, Color(0.0, 0.0, 0.0))
			g.set_color(1, Color(1.0, 1.0, 1.0))
	var t := GradientTexture1D.new()
	t.gradient = g
	t.width = 256
	return t


# ------------------------------------------------------------------------------------------------------------------------------------------
# F2 · haces de luz en la cueva
# ------------------------------------------------------------------------------------------------------------------------------------------

## Un haz por sala con nombre: luz que entra por una grieta del techo y cae en el FOCO de la sala (piloto_cueva_gen.gd: la casilla junto a una
## pared, lejos de las piezas y de las entradas, donde va el hito). Así cada sala tiene un punto claro que se ve desde lejos.
## Un foco desde arriba con una cookie de grieta (dibuja la mancha en el suelo), un cono de luz aditivo (el «rayo» visible: más barato y más
## previsible que la niebla volumétrica, que en la primera prueba salía como humo gris) y polvo que flota dentro.
## No da sombra (barato) y no tapa nada: es luz. Las antorchas siguen mandando: el haz es frío y tenue.
const HAZ_ALTO: float = 5.2
const HAZ_ENERGIA: float = 4.0
const HAZ_COLOR: Color = Color(0.82, 0.88, 1.0)

func _montar_haces() -> void:
	var focos: Array = []
	var f: Variant = _m.get("_g_focos")
	if f is Array:
		for par in f:
			focos.append(par[1])
	if focos.is_empty():                         # sin focos: el centro de cada sala con nombre
		var zonas: Variant = _m.get("_g_zonas")
		if zonas is Array:
			for z in zonas:
				var celdas: Array = (z as Dictionary).get("celdas", [])
				if celdas.size() >= 6:
					focos.append(_celda_central(celdas))
	if focos.is_empty():
		print("Capacidades3D: el nivel no trae salas con nombre (_g_focos/_g_zonas): sin haces")
		return
	var cookie: Texture2D = _cookie_grieta()
	var n: int = 0
	for c in focos:
		_haz(Terreno3D.centro_de(c as Vector2i, 0.0), cookie, n)     # el suelo de la cueva está a 0 (sin altura jugable)
		n += 1
	print("Capacidades3D: %d haces de luz en la cueva, en %s" % [n, str(focos.slice(0, 8))])


func _celda_central(celdas: Array) -> Vector2i:
	var s := Vector2.ZERO
	for c in celdas:
		s += Vector2(c)
	s /= float(celdas.size())
	var mejor: Vector2i = celdas[0]
	for c in celdas:
		if Vector2(c).distance_to(s) < Vector2(mejor).distance_to(s):
			mejor = c
	return mejor


func _haz(suelo: Vector3, cookie: Texture2D, i: int) -> void:
	var raiz := Node3D.new()
	raiz.name = "HazCueva%d" % i
	add_child(raiz)
	_nodos.append(raiz)
	raiz.global_position = suelo
	var foco := SpotLight3D.new()
	foco.name = "Foco"
	foco.light_color = HAZ_COLOR
	foco.light_energy = HAZ_ENERGIA
	foco.spot_range = HAZ_ALTO + 2.0
	foco.spot_angle = 16.0
	foco.spot_attenuation = 0.6
	foco.shadow_enabled = false
	foco.light_projector = cookie
	raiz.add_child(foco)
	foco.position = Vector3(0.0, HAZ_ALTO, 0.0)
	foco.rotation_degrees = Vector3(-90.0, float(i * 37 % 360), 0.0)
	var cono := MeshInstance3D.new()
	cono.name = "Rayo"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.45
	cm.bottom_radius = 1.25
	cm.height = HAZ_ALTO
	cm.radial_segments = 24
	cm.rings = 1
	cm.cap_top = false
	cm.cap_bottom = false
	cono.mesh = cm
	cono.material_override = _mat_rayo()
	cono.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(cono)
	cono.position = Vector3(0.0, HAZ_ALTO * 0.5, 0.0)
	var polvo := GPUParticles3D.new()
	polvo.name = "Polvo"
	polvo.amount = 24
	polvo.lifetime = 6.0
	polvo.preprocess = 6.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.9, HAZ_ALTO * 0.45, 0.9)
	pm.gravity = Vector3(0.0, -0.02, 0.0)
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.08
	pm.direction = Vector3(0.3, 1.0, 0.2)
	pm.spread = 180.0
	pm.scale_min = 0.6
	pm.scale_max = 1.0
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 0.0))
	curva.add_point(Vector2(0.2, 1.0))
	curva.add_point(Vector2(0.8, 1.0))
	curva.add_point(Vector2(1.0, 0.0))
	var ct := CurveTexture.new()
	ct.curve = curva
	pm.alpha_curve = ct
	polvo.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	var qm := StandardMaterial3D.new()
	var punto := GradientTexture2D.new()              # mota redonda y blanda (un cuadrado de un píxel se leía como fallo de imagen)
	punto.fill = GradientTexture2D.FILL_RADIAL
	punto.fill_from = Vector2(0.5, 0.5)
	punto.fill_to = Vector2(1.0, 0.5)
	punto.width = 32
	punto.height = 32
	var gp := Gradient.new()
	gp.set_color(0, Color(1, 1, 1, 1))
	gp.set_color(1, Color(1, 1, 1, 0))
	punto.gradient = gp
	qm.albedo_texture = punto
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.vertex_color_use_as_albedo = true
	qm.albedo_color = Color(0.9, 0.92, 1.0, 0.35)
	q.material = qm
	polvo.draw_pass_1 = q
	polvo.visibility_aabb = AABB(Vector3(-1.5, -0.5, -1.5), Vector3(3.0, HAZ_ALTO + 1.0, 3.0))
	raiz.add_child(polvo)
	polvo.position = Vector3(0.0, HAZ_ALTO * 0.45, 0.0)


## Rayo visible: cono abierto, aditivo, que se desvanece hacia los bordes (fresnel) y hacia arriba y abajo, con una ondulación lenta de polvo.
static var _rayo: ShaderMaterial = null

static func _mat_rayo() -> ShaderMaterial:
	if _rayo != null:
		return _rayo
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 color : source_color = vec4(0.80, 0.86, 1.0, 1.0);
uniform float fuerza = 0.22;
varying float v_alto;
varying vec3 v_local;
void vertex() {
	v_alto = UV.y;            // 0 arriba, 1 abajo en CylinderMesh
	v_local = VERTEX;
}
void fragment() {
	float borde = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.2);
	float vert = smoothstep(0.0, 0.25, v_alto) * (1.0 - smoothstep(0.45, 0.98, v_alto));   // abajo se apaga antes: sin aro en el suelo
	float ondas = 0.75 + 0.25 * sin(v_local.y * 2.3 - TIME * 0.6 + atan(v_local.x, v_local.z) * 3.0);
	ALBEDO = color.rgb;
	ALPHA = clamp(borde * vert * ondas * fuerza, 0.0, 1.0);
}
"""
	_rayo = ShaderMaterial.new()
	_rayo.shader = sh
	return _rayo


## Cookie de grieta: dos o tres franjas claras irregulares sobre negro (lo que deja pasar una grieta del techo). Ruido celular estirado.
static var _cookie: Texture2D = null

static func _cookie_grieta() -> Texture2D:
	if _cookie != null:
		return _cookie
	var img := Image.create(128, 128, false, Image.FORMAT_L8)
	var ruido := FastNoiseLite.new()
	ruido.noise_type = FastNoiseLite.TYPE_CELLULAR
	ruido.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	ruido.frequency = 0.035
	ruido.seed = 7
	for y in 128:
		for x in 128:
			var u: float = (x - 64.0) / 64.0
			var v: float = (y - 64.0) / 64.0
			var r: float = sqrt(u * u + v * v)
			var grieta: float = 1.0 - smoothstep(0.0, 0.18, absf(ruido.get_noise_2d(x * 0.5, y * 1.6)))
			var borde: float = 1.0 - smoothstep(0.45, 1.0, r)
			img.set_pixel(x, y, Color.from_hsv(0.0, 0.0, clampf(0.55 * borde + grieta * borde * 0.6, 0.0, 1.0)))
	_cookie = ImageTexture.create_from_image(img)
	return _cookie


# ------------------------------------------------------------------------------------------------------------------------------------------
# F5 · golpes
# ------------------------------------------------------------------------------------------------------------------------------------------

## GOLPE GUIADO (la parte segura del «motion warping»): al pulsar F, si hay un enemigo vivo a GUIA_RADIO u o menos y dentro de GUIA_ANGULO grados
## de donde mira, el golpe sale hacia él (no hacia donde quedó la mirada por medio grado). No mueve a la jugadora: el desplazamiento hacia el
## enemigo necesita el choque con paredes del jugador y queda para después (tarjeta del tablero). No es el imán de mando aparcado el 22/11:
## solo corrige la dirección del golpe cuerpo a cuerpo con teclado.
const GUIA_RADIO: float = 2.6
const GUIA_ANGULO: float = 50.0

static func guiar_golpe(quien: Node3D, dir: Vector3) -> Vector3:
	if not (_golpes_activos and GOLPE_GUIADO) or quien == null or not quien.is_inside_tree():
		return dir
	var mejor: Node3D = null
	var mejor_d: float = GUIA_RADIO
	for n in quien.get_tree().get_nodes_in_group("combate3d"):
		var e: Node3D = n as Node3D
		if e == null or bool(e.get("muerto")):
			continue
		var hacia: Vector3 = e.global_position - quien.global_position
		hacia.y = 0.0
		var d: float = hacia.length()
		if d < 0.05 or d > mejor_d:
			continue
		if rad_to_deg(dir.angle_to(hacia / d)) > GUIA_ANGULO:
			continue
		mejor = e
		mejor_d = d
	if mejor == null:
		return dir
	var h: Vector3 = mejor.global_position - quien.global_position
	h.y = 0.0
	return h.normalized()


## CASCOTES (fractura en tiempo real, versión ligera): al romperse un muro agrietado salen trozos de roca con física que ruedan por el suelo y se
## hunden a los 2,5 s. Se suman al polvo y al deshacerse de siempre; no cambian el puzle (la casilla se libera igual).
const CASCOTES_N: int = 9
const CASCOTES_VIDA: float = 2.5
const CAPA_CASCOTES: int = 1 << 19             ## capa de física solo del suelo de los cascotes (libre en el proyecto)
static var _mat_cascote: StandardMaterial3D = null

static func cascotes(padre: Node, centro: Vector3, color: Color = Color(0.46, 0.42, 0.37)) -> void:
	if not (_golpes_activos and CASCOTES) or padre == null or not padre.is_inside_tree():
		return
	if _mat_cascote == null:
		_mat_cascote = StandardMaterial3D.new()
		_mat_cascote.roughness = 0.95
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	# El suelo del juego no es un cuerpo físico (la altura sale de Terreno3D): un plano invisible a la altura de `centro`, solo para los cascotes
	# (capa CAPA_CASCOTES, que nada más usa), que se va con ellos. Las paredes (CAPA_SOLIDO) sí los paran.
	var suelo := StaticBody3D.new()
	suelo.name = "SueloCascotes"
	suelo.collision_layer = CAPA_CASCOTES
	suelo.collision_mask = 0
	var plano := CollisionShape3D.new()
	plano.shape = WorldBoundaryShape3D.new()
	suelo.add_child(plano)
	padre.add_child(suelo)
	suelo.global_position = Vector3(centro.x, centro.y, centro.z)
	var tw_suelo: Tween = suelo.create_tween()
	tw_suelo.tween_interval(CASCOTES_VIDA + 1.0)
	tw_suelo.tween_callback(suelo.queue_free)
	for i in CASCOTES_N:
		var rb := RigidBody3D.new()
		rb.name = "Cascote"
		rb.add_to_group("cascote")
		rb.collision_layer = 0
		rb.collision_mask = CAPA_CASCOTES | Terreno3D.CAPA_SOLIDO
		rb.mass = 0.4
		rb.continuous_cd = false
		var lado: float = rng.randf_range(0.12, 0.30)
		var malla := MeshInstance3D.new()
		var caja := BoxMesh.new()
		caja.size = Vector3(lado, lado * rng.randf_range(0.6, 1.0), lado * rng.randf_range(0.7, 1.1))
		malla.mesh = caja
		var m: StandardMaterial3D = _mat_cascote.duplicate() as StandardMaterial3D
		m.albedo_color = color * rng.randf_range(0.8, 1.15)
		malla.material_override = m
		malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rb.add_child(malla)
		var forma := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = caja.size
		forma.shape = bs
		rb.add_child(forma)
		padre.add_child(rb)
		var a: float = TAU * float(i) / float(CASCOTES_N) + rng.randf_range(-0.3, 0.3)
		rb.global_position = centro + Vector3(cos(a) * 0.35, rng.randf_range(0.4, 1.4), sin(a) * 0.35)
		rb.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
		rb.linear_velocity = Vector3(cos(a), rng.randf_range(0.8, 1.6), sin(a)) * rng.randf_range(1.6, 3.2)
		rb.angular_velocity = Vector3(rng.randf_range(-8, 8), rng.randf_range(-8, 8), rng.randf_range(-8, 8))
		var tw: Tween = rb.create_tween()
		tw.tween_interval(CASCOTES_VIDA)
		tw.tween_callback(func() -> void: rb.freeze = true)
		tw.tween_property(malla, "scale", Vector3.ONE * 0.01, 0.6).set_ease(Tween.EASE_IN)
		tw.tween_callback(rb.queue_free)


# ------------------------------------------------------------------------------------------------------------------------------------------
# F4 · reverberación y ducking
# ------------------------------------------------------------------------------------------------------------------------------------------

const BUS_REVERB: StringName = &"Mundo"
const DUCK_DB: float = -7.0                     ## cuánto baja el ambiente en combate
const DUCK_RADIO: float = 14.0                  ## u: un enemigo con objetivo a esta distancia o menos = combate

func _poner_reverb(r: Array) -> void:
	_quitar_reverb()
	var i: int = AudioServer.get_bus_index(BUS_REVERB)
	if i < 0:
		return
	var rv := AudioEffectReverb.new()
	rv.room_size = float(r[0])
	rv.damping = float(r[1])
	rv.wet = float(r[2])
	rv.dry = 1.0
	rv.spread = 0.8
	rv.predelay_msec = 25.0 if float(r[0]) > 0.5 else 10.0
	rv.resource_name = "ReverbCapacidades"
	AudioServer.add_bus_effect(i, rv)
	_reverb_i = AudioServer.get_bus_effect_count(i) - 1


func _quitar_reverb() -> void:
	var i: int = AudioServer.get_bus_index(BUS_REVERB)
	if i < 0:
		return
	for e in range(AudioServer.get_bus_effect_count(i) - 1, -1, -1):
		var ef: AudioEffect = AudioServer.get_bus_effect(i, e)
		if ef != null and ef.resource_name == "ReverbCapacidades":
			AudioServer.remove_bus_effect(i, e)
	_reverb_i = -1


## En combate (un enemigo con objetivo cerca de la jugadora) los bucles de ambiente (Sfx3D.ambiente, grupo «sfx_ambiente») bajan DUCK_DB dB, y
## vuelven al acabar. El cambio es gradual (cada 0,25 s un paso) para que no se note el corte.
func _ducking() -> void:
	if not DUCKING:
		return
	var jug: Node3D = _m.get("_jugador") as Node3D
	var combate: bool = false
	if jug != null:
		for n in get_tree().get_nodes_in_group("combate3d"):
			var cb: Node3D = n as Node3D
			if cb == null or bool(cb.get("muerto")) or cb.get("objetivo") == null:
				continue
			if cb.global_position.distance_to(jug.global_position) <= DUCK_RADIO:
				combate = true
				break
	var meta: float = DUCK_DB if combate else 0.0
	_duck_db = move_toward(_duck_db, meta, 1.5)
	_aplicar_duck(_duck_db)


func _aplicar_duck(db: float) -> void:
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group("sfx_ambiente"):
		var p: AudioStreamPlayer3D = n as AudioStreamPlayer3D
		if p == null:
			continue
		if not p.has_meta("db_base"):
			p.set_meta("db_base", p.volume_db)
		p.volume_db = float(p.get_meta("db_base")) + db
