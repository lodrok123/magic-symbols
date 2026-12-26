extends "res://presentacion/camara_perspectiva_3d.gd"
## PILOTO DE ARTE DE LA CUEVA, V1 (6/12/2026). Lo mismo que se hizo con el bosque (pilotos V3 a V9), ahora en la cueva.
##
## BASE: la escena de prueba PruebaCuevaTerrafinaLuz tal como quedó aceptada (suelo de la prueba 59, luz «cálida y fría» con antorchas), vista
## con la cámara A4. No se toca ninguno de sus archivos: el piloto es una capa encima que se enciende y se apaga (Ctrl+F1).
##
## REFERENCIAS DE LA CUEVA (Pablo, 4/12): la captura estilo Fae Farm (suelo claro y liso, muros más oscuros, agua turquesa con brillo propio,
## plantas agrupadas, antorchas cálidas) y la cueva de Free Taro de Kena («una cueva oscura con brillo natural, por antorchas o por los propios
## assets»). Lo ya decidido que el piloto respeta: suelo más claro que los muros, nada de luz azul-violeta dominante, musgo como geometría,
## naranja en el fuego y nunca amarillo, cámara fija.
##
## QUÉ HACE ESTA V1 (como la fase B del plan V7 del bosque: primero luz, valor y paleta):
##   1 · La oscuridad tiene color: ambiente verde azulado apagado y niebla de profundidad que hunde lo lejano en vez de enseñar un llano gris.
##   2 · Charcos de luz cálida: las antorchas y braseros alumbran más y más lejos; son el cebo.
##   3 · El agua alumbra: luces turquesa a ras de agua que tiñen la orilla y el pie de los muros.
##   4 · Los cristales alumbran de verdad (más energía y alcance).
##   5 · Los muros se leen: luz de contorno fría que solo les da a ellos; fuera el tinte que los oscurecía.
##   6 · Pozos de luz: tres claraboyas con su haz (boca, charca de cristales y santuario).
##   7 · Aire: bruma baja sobre el agua y motas de polvo.
##
## PABLO: todo se afina en las constantes de abajo.
## Teclas: Ctrl+F1 alterna el piloto y la base · Ctrl+1..7 visita las salas · Ins / Supr cámara · Esc suelta el cursor.

const CAPA_MUROS: int = 5                        ## capa de render de las rocas de muro (para la luz de contorno)

## --- 1 · Ambiente y niebla ---
const LUZ_PILOTO: Dictionary = {"nombre": "piloto_v1", "texto": "",
	"sol_color": Color(0.88, 0.90, 0.90), "sol_energia": 0.21, "sol_pitch": -70.0, "sol_yaw": 30.0, "sol_sombra": false,
	"ambiente_arriba": Color(0.34, 0.50, 0.58), "ambiente_abajo": Color(0.26, 0.23, 0.22), "ambiente_energia": 0.42,
	"puntuales": 1.0, "techo": true, "bruma_techo": false, "agua_brillo": 0.8,
	"niebla": 0.030, "niebla_color": Color(0.035, 0.075, 0.095), "glow": 1.25}
## --- Suelo (mandos del laboratorio de suelo; la base es la prueba 59) ---
const SUELO_BRILLO: float = 1.75                 ## la 59 lleva 1,5: algo más claro, para que siga más claro que los muros
const SUELO_TINTE: Vector3 = Vector3(1.0, 1.0, 0.97)    ## casi neutro: gris claro, ni pardo ni azul
## --- Brillo natural: una luz pequeña sobre cada planta luminosa, cristal menudo y grupo de setas que no traía la suya ---
## [trozo del nombre de la pieza, color, energía, alcance (u)]
const BRILLOS: Array = [
	["lost_glowingplant", Color(0.30, 0.95, 0.78), 1.0, 4.2],
	["setas_azules", Color(0.30, 0.70, 1.0), 1.0, 4.2],
	["lost_smallcrystals", Color(0.25, 0.85, 1.0), 0.9, 3.8],
	["esquirla_cristal", Color(0.25, 0.85, 1.0), 0.9, 3.8],
	["lost_largemushrooms", Color(0.45, 0.88, 0.85), 0.5, 3.4],
	["lost_middlemushrooms", Color(0.45, 0.88, 0.85), 0.4, 3.0],
]
## --- 2 · Fuego ---
const FUEGO_ENERGIA: float = 1.9                 ## × la energía que ya tenían antorchas y braseros
const FUEGO_ALCANCE: float = 1.35                ## × su alcance
const FUEGO_COLOR: Color = Color(1.0, 0.50, 0.20)
## Rebote de cada antorcha de pared: una luz sin sombra un poco separada del muro (la antorcha queda entre rocas y su luz casi no llega al suelo).
const REBOTE_ENERGIA: float = 2.2
const REBOTE_ALCANCE: float = 8.5
const REBOTE_SEPARA: float = 1.5                 ## u desde la antorcha hacia el centro de su casilla
const REBOTE_ALTO: float = 1.3
## --- 3 · Agua ---
const AGUA_CADA: int = 2                         ## una luz cada tantas casillas de agua
const AGUA_COLOR: Color = Color(0.20, 0.82, 0.88)
const AGUA_ENERGIA: float = 1.15
const AGUA_ALCANCE: float = 6.0
const AGUA_ALTO: float = 0.55                    ## u sobre el suelo
## --- 4 · Cristales y demás luces frías de las piezas ---
const FRIO_ENERGIA: float = 2.4
const FRIO_ALCANCE: float = 1.8
## --- 5 · Muros ---
const CONTORNO_COLOR: Color = Color(0.36, 0.62, 0.74)
const CONTORNO_ENERGIA: float = 0.26
const CONTORNO_GIRO: Vector3 = Vector3(-32.0, 0.0, 0.0)      ## hacia el norte y hacia abajo: da en las caras que ve la cámara
## --- 6 · Pozos de luz: [casilla x, casilla y, radio en casillas] ---
const POZOS: Array = [[24.5, 33.0, 1.5], [26.5, 21.0, 1.4], [34.5, 5.5, 1.2]]
const POZO_ALTO: float = 9.0
const POZO_COLOR: Color = Color(0.80, 0.92, 1.0)
const POZO_ENERGIA: float = 4.6
const POZO_HAZ: float = 0.045                    ## fuerza del haz que se ve en el aire
## --- 7 · Aire ---
const BRUMA_COLOR: Color = Color(0.30, 0.78, 0.82)
const BRUMA_FUERZA: float = 0.10
const BRUMA_ALTO: float = 0.32
const MOTAS: int = 150

var piloto_activo := false
var piloto_listo := false
var _pc_reglas: Node
var _pc_lab: Node
var _pc: Node3D                                  ## todo lo que añade el piloto
var _luces_base: Array = []                      ## [luz, energía, alcance, color, es fuego]
var _contorno: DirectionalLight3D
var _motas: GPUParticles3D
var _rotulo_pc: Label
var _capas_muro: Dictionary = {}


func _ready() -> void:
	super._ready()
	_esperar_base.call_deferred()


func _esperar_base() -> void:
	_pc_reglas = get_node_or_null("Reglas")
	var t0 := Time.get_ticks_msec()
	while _pc_reglas != null and (_pc_reglas.get("lab") == null or not bool(_pc_reglas.get("lab").get("listo"))) and Time.get_ticks_msec() - t0 < 90000:
		await get_tree().process_frame
	_pc_lab = _pc_reglas.get("lab") if _pc_reglas != null else null
	if _pc_lab == null or not bool(_pc_lab.get("listo")):
		push_warning("PilotoCuevaV1: el laboratorio de suelo no está listo; el piloto no se monta")
		return
	_pc = Node3D.new()
	_pc.name = "VestidoPilotoCueva"
	add_child(_pc)
	_recoger_luces()
	_rebotes_fuego()
	_brillo_natural()
	_luces_agua()
	_luz_contorno()
	_pozos_de_luz()
	_bruma_agua()
	_motas_aire()
	_rotulo()
	piloto_listo = true
	poner_piloto(true)
	print("PilotoCuevaV1: %d luces de pieza, %d añadidos" % [_luces_base.size(), _pc.get_child_count()])


# ---------------------------------------------------------------------------------------------------------------------
#  Encender y apagar
# ---------------------------------------------------------------------------------------------------------------------

func poner_piloto(activo: bool) -> void:
	if not piloto_listo:
		return
	piloto_activo = activo
	_pc.visible = activo
	_contorno.visible = activo
	_motas.emitting = activo
	# La base: la prueba de suelo en la que está el laboratorio, con su luz y su tinte de muros.
	_pc_lab.call("aplicar", int(_pc_lab.get("actual")))
	for d in _luces_base:
		if not is_instance_valid(d[0]):
			continue
		var l: Light3D = d[0] as Light3D
		l.light_energy = float(d[1])
		l.light_color = d[3]
		if l is OmniLight3D:
			(l as OmniLight3D).omni_range = float(d[2])
	if activo:
		_pc_reglas.call("poner_luz_dict", LUZ_PILOTO)
		var mat: ShaderMaterial = _pc_lab.get("_mat") as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("brillo", SUELO_BRILLO)
			mat.set_shader_parameter("tinte", SUELO_TINTE)
		_pc_lab.call("_tenir_paredes", null)
		for d in _luces_base:
			if not is_instance_valid(d[0]):
				continue
			var l2: Light3D = d[0] as Light3D
			var fuego: bool = bool(d[4])
			l2.light_energy = float(d[1]) * (FUEGO_ENERGIA if fuego else FRIO_ENERGIA)
			if fuego:
				l2.light_color = FUEGO_COLOR
			if l2 is OmniLight3D:
				(l2 as OmniLight3D).omni_range = float(d[2]) * (FUEGO_ALCANCE if fuego else FRIO_ALCANCE)
	var hud: Node = _pc_reglas.get_node_or_null("HudLuzCueva")
	if hud is CanvasLayer:
		(hud as CanvasLayer).visible = not activo and Repertoire.teclas_de_prueba()   # 22/12/2026: rótulo de laboratorio, no en la build
	if _rotulo_pc != null:
		_rotulo_pc.text = ("PILOTO DE CUEVA V1" if activo else "BASE (suelo 59, luz de antorchas)") + "\nCtrl+F1 piloto / base · Ctrl+1…7 salas · Ins cámara"


## Las luces de las piezas del nivel (antorchas, braseros, cristales, setas…), con sus valores de origen. Fuego = más rojo que azul.
func _recoger_luces() -> void:
	for nd in find_children("*", "Light3D", true, false):
		if nd is DirectionalLight3D or nd.name == "LuzPortatilCueva":
			continue
		var l: Light3D = nd as Light3D
		var alcance: float = (l as OmniLight3D).omni_range if l is OmniLight3D else 0.0
		_luces_base.append([l, l.light_energy, alcance, l.light_color, l.light_color.r > l.light_color.b + 0.1])


## Brillo natural: las piezas de BRILLOS que no traen luz propia reciben una pequeña, sin sombra, justo encima.
func _brillo_natural() -> void:
	var grupo := Node3D.new()
	grupo.name = "BrilloNatural"
	_pc.add_child(grupo)
	var n := 0
	for a in _pc_reglas.get("atrezo"):
		if not is_instance_valid(a[0]):
			continue
		var nd: Node3D = a[0] as Node3D
		var id: String = String(a[1])
		for b in BRILLOS:
			if not id.contains(String(b[0])):
				continue
			if nd.find_children("*", "Light3D", true, false).is_empty():
				var o := OmniLight3D.new()
				o.light_color = b[1]
				o.light_energy = float(b[2])
				o.omni_range = float(b[3])
				o.omni_attenuation = 1.5
				o.light_specular = 0.1
				o.shadow_enabled = false
				grupo.add_child(o)
				o.position = nd.global_position + Vector3(0.0, 0.45, 0.0)
				n += 1
			break
	print("PilotoCuevaV1: %d brillos naturales" % n)


## 2 · Una luz cálida sin sombra delante de cada antorcha de pared: el charco de luz en el suelo.
func _rebotes_fuego() -> void:
	var grupo := Node3D.new()
	grupo.name = "RebotesFuego"
	_pc.add_child(grupo)
	for nd in get_children():
		if not String(nd.name).begins_with("Antorcha_") or not nd is Node3D:
			continue
		var t: PackedStringArray = String(nd.name).split("_")
		if t.size() < 3:
			continue
		var c := Vector2i(int(t[1]), int(t[2]))
		var centro := Vector3((float(c.x) + 0.5) * Terreno3D.casilla, Terreno3D.alto_suelo, (float(c.y) + 0.5) * Terreno3D.casilla)
		var pos: Vector3 = (nd as Node3D).global_position
		var hacia := Vector3(centro.x - pos.x, 0.0, centro.z - pos.z)
		if hacia.length() < 0.2:
			continue                      # antorcha de pie: ya alumbra a su alrededor
		var o := OmniLight3D.new()
		o.light_color = FUEGO_COLOR
		o.light_energy = REBOTE_ENERGIA
		o.omni_range = REBOTE_ALCANCE
		o.omni_attenuation = 1.7
		o.light_specular = 0.1
		o.shadow_enabled = false
		grupo.add_child(o)
		o.position = Vector3(pos.x, Terreno3D.alto_suelo + REBOTE_ALTO, pos.z) + hacia.normalized() * REBOTE_SEPARA


func _pc_agua(c: Vector2i) -> bool:
	return _en_mapa(c) and _letra(c) == "~"


func _pc_suelo(c: Vector2i) -> bool:
	return _en_mapa(c) and ".gSTz,".contains(_letra(c))


# ---------------------------------------------------------------------------------------------------------------------
#  3 · El agua alumbra
# ---------------------------------------------------------------------------------------------------------------------

func _luces_agua() -> void:
	var grupo := Node3D.new()
	grupo.name = "LucesAgua"
	_pc.add_child(grupo)
	var n := 0
	for cy in _mapa.size():
		for cx in String(_mapa[cy]).length():
			var c := Vector2i(cx, cy)
			if not _pc_agua(c) or cx % AGUA_CADA != 0 or cy % AGUA_CADA != 0:
				continue
			# Solo cerca de una orilla: el agua de dentro no tiene a quién alumbrar.
			var orilla := false
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					if _pc_suelo(c + Vector2i(dx, dy)):
						orilla = true
			if not orilla:
				continue
			var o := OmniLight3D.new()
			o.light_color = AGUA_COLOR
			o.light_energy = AGUA_ENERGIA
			o.omni_range = AGUA_ALCANCE
			o.omni_attenuation = 1.3
			o.light_specular = 0.2
			o.shadow_enabled = false
			grupo.add_child(o)
			o.position = Vector3((float(cx) + 0.5) * Terreno3D.casilla, Terreno3D.alto_suelo + AGUA_ALTO, (float(cy) + 0.5) * Terreno3D.casilla)
			n += 1
	print("PilotoCuevaV1: %d luces de agua" % n)


# ---------------------------------------------------------------------------------------------------------------------
#  5 · Muros: luz de contorno que solo les da a ellos
# ---------------------------------------------------------------------------------------------------------------------

func _luz_contorno() -> void:
	for mi in _pc_lab.get("_paredes"):
		if is_instance_valid(mi):
			(mi as VisualInstance3D).set_layer_mask_value(CAPA_MUROS, true)
	_contorno = DirectionalLight3D.new()
	_contorno.name = "ContornoMuros"
	_contorno.light_color = CONTORNO_COLOR
	_contorno.light_energy = CONTORNO_ENERGIA
	_contorno.light_specular = 0.0
	_contorno.shadow_enabled = false
	_contorno.light_cull_mask = 1 << (CAPA_MUROS - 1)
	_contorno.rotation_degrees = CONTORNO_GIRO
	add_child(_contorno)


# ---------------------------------------------------------------------------------------------------------------------
#  6 · Pozos de luz
# ---------------------------------------------------------------------------------------------------------------------

func _pozos_de_luz() -> void:
	var sh := load("res://laboratorios/piloto_cueva/rayo_cueva.gdshader") as Shader
	for p in _pc_pozos():
		var centro := Vector3(float(p[0]) * Terreno3D.casilla, Terreno3D.alto_suelo, float(p[1]) * Terreno3D.casilla)
		var radio: float = float(p[2]) * Terreno3D.casilla
		var foco := SpotLight3D.new()
		foco.light_color = POZO_COLOR
		foco.light_energy = POZO_ENERGIA
		foco.spot_range = POZO_ALTO + 3.0
		foco.spot_angle = rad_to_deg(atan(radio / POZO_ALTO))
		foco.spot_angle_attenuation = 0.6
		foco.spot_attenuation = 0.35
		foco.light_specular = 0.2
		foco.shadow_enabled = true
		_pc.add_child(foco)
		foco.position = centro + Vector3(0.6, POZO_ALTO, 0.4)
		foco.look_at(centro, Vector3.FORWARD)
		var cono := CylinderMesh.new()
		cono.top_radius = radio * 0.42
		cono.bottom_radius = radio * 0.95
		cono.height = POZO_ALTO
		cono.radial_segments = 24
		cono.rings = 1
		cono.cap_top = false
		cono.cap_bottom = false
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("color", Vector3(POZO_COLOR.r, POZO_COLOR.g, POZO_COLOR.b))
		mat.set_shader_parameter("fuerza", POZO_HAZ)
		mat.set_shader_parameter("altura", POZO_ALTO)
		var mi := MeshInstance3D.new()
		mi.mesh = cono
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pc.add_child(mi)
		mi.position = centro + Vector3(0.3, POZO_ALTO * 0.5, 0.2)


# ---------------------------------------------------------------------------------------------------------------------
#  7 · Aire: bruma sobre el agua y motas
# ---------------------------------------------------------------------------------------------------------------------

## Una malla horizontal sobre el agua y su primera fila de orilla; la opacidad de cada vértice es la fracción de agua que tiene alrededor,
## así la bruma se apaga sola al salir del agua.
func _bruma_agua() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var S: float = Terreno3D.casilla
	var y: float = Terreno3D.alto_suelo + BRUMA_ALTO
	var n := 0
	for cy in _mapa.size():
		for cx in String(_mapa[cy]).length():
			var cerca := false
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if _pc_agua(Vector2i(cx + dx, cy + dy)):
						cerca = true
			if not cerca:
				continue
			var esquinas: Array = [Vector2i(cx, cy), Vector2i(cx + 1, cy), Vector2i(cx + 1, cy + 1), Vector2i(cx, cy), Vector2i(cx + 1, cy + 1), Vector2i(cx, cy + 1)]
			for e in esquinas:
				var agua := 0.0
				for q in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
					if _pc_agua(e + q):
						agua += 0.25
				st.set_color(Color(1, 1, 1, agua))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(float(e.x) * S, y, float(e.y) * S))
			n += 1
	if n == 0:
		return
	var ruido := FastNoiseLite.new()
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = 0.012
	ruido.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.noise = ruido
	var mat := ShaderMaterial.new()
	mat.shader = load("res://laboratorios/piloto_cueva/bruma_cueva.gdshader") as Shader
	mat.set_shader_parameter("ruido", tex)
	mat.set_shader_parameter("color", Vector3(BRUMA_COLOR.r, BRUMA_COLOR.g, BRUMA_COLOR.b))
	mat.set_shader_parameter("fuerza", BRUMA_FUERZA)
	st.set_material(mat)
	var mi := MeshInstance3D.new()
	mi.name = "BrumaAgua"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pc.add_child(mi)


func _motas_aire() -> void:
	_motas = GPUParticles3D.new()
	_motas.name = "MotasCueva"
	_motas.amount = MOTAS
	_motas.lifetime = 9.0
	_motas.preprocess = 9.0
	_motas.local_coords = false
	_motas.visibility_aabb = AABB(Vector3(-14, -2, -14), Vector3(28, 8, 28))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(11.0, 1.6, 11.0)
	pm.direction = Vector3(0.3, 0.2, 0.1)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.03
	pm.initial_velocity_max = 0.12
	pm.gravity = Vector3(0.0, 0.01, 0.0)
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 0.0))
	curva.add_point(Vector2(0.25, 1.0))
	curva.add_point(Vector2(0.75, 1.0))
	curva.add_point(Vector2(1.0, 0.0))
	var ct := CurveTexture.new()
	ct.curve = curva
	pm.alpha_curve = ct
	_motas.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var punto := GradientTexture2D.new()
	punto.gradient = grad
	punto.fill = GradientTexture2D.FILL_RADIAL
	punto.fill_from = Vector2(0.5, 0.5)
	punto.fill_to = Vector2(1.0, 0.5)
	punto.width = 32
	punto.height = 32
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.62, 0.90, 0.92, 0.38)
	m.albedo_texture = punto
	q.material = m
	_motas.draw_pass_1 = q
	_motas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_motas)


func _rotulo() -> void:
	var capa := CanvasLayer.new()
	capa.name = "HudPilotoCueva"
	capa.layer = 50
	capa.visible = Repertoire.teclas_de_prueba()   # 22/12/2026: rótulo de laboratorio, no en la build
	add_child(capa)
	_rotulo_pc = Label.new()
	_rotulo_pc.position = Vector2(16, 12)
	_rotulo_pc.add_theme_font_size_override("font_size", 15)
	_rotulo_pc.add_theme_color_override("font_color", Color(1, 0.96, 0.88))
	_rotulo_pc.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_rotulo_pc.add_theme_constant_override("outline_size", 5)
	capa.add_child(_rotulo_pc)


func _process(delta: float) -> void:
	super._process(delta)
	if _rotulo_pc != null:
		_rotulo_pc.visible = Repertoire.teclas_de_prueba()          # 26/12: el texto del piloto no sale en la ruta de la demo
	if _motas != null and _jugador != null:
		_motas.global_position = _jugador.position + Vector3(0.0, 1.6, -2.0)


func _unhandled_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k != null and k.pressed and not k.echo and k.ctrl_pressed and k.keycode == KEY_F1 and Repertoire.teclas_de_prueba():      # 16/12 (MS-75): no en la demo (CuevaTerraFina hereda de aquí)
		poner_piloto(not piloto_activo)
		get_viewport().set_input_as_handled()
		return
	super._unhandled_input(ev)


## 9/12/2026 · GANCHO para otros mapas (escenas/cueva_terra_fina.gd, la escena completa sobre el nivel rehecho): devuelve la
## constante; una escena hija lo redefine con las casillas y salas de SU mapa. El piloto no cambia.
func _pc_pozos() -> Array:
	return POZOS
