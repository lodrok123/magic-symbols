extends RefCounted

## ᛒ SUELO · LA CASILLA VIVA (26/12/2026, versión D elegida por Pablo): la trampa de fuego y la de agua sin runa ni aro. Fuego: llamas bajas
## sobre un lecho de brasas. Agua: una lámina de agua a ras de tobillo. El centro queda libre porque será el pie de las columnas de cada
## elemento (otro elemento = su entrada en `DESTELLO` y `AGACHAR` y su rama en `crear`). Solo aspecto: nada de lógica ni de estado del suelo.
## Mismo contrato que `GlifoSueloVfx.simbolo / iluminar / apagar` (que es quien la llama):
##   crear(elemento, lado_m)   devuelve el nodo (sin estar en el árbol). Su origen va 3 cm sobre el suelo. `lado_m` = casilla × 0,8.
##   activar(raiz, lado_m)     se dispara: se enciende y se va en ~0,53 s, con su luz, y se libera.
##   apagar(raiz)              caduca: se desvanece y se libera.
## Mientras vive, la hierba de su casilla se agacha (solo las transformaciones de sus MultiMesh) y al irse vuelve como estaba.
## Sin class_name: se carga por ruta (preload). La usa también el laboratorio (laboratorios/glifo_suelo).

const DIR: String = "res://presentacion/vfx/glifo_suelo/"
const ELEMENTOS: PackedStringArray = ["fuego", "agua"]
const AguaMallas = preload("res://presentacion/vfx/toy/agua_mallas.gd")
const SH_FUEGO: Shader = preload("res://presentacion/vfx/glifo_suelo/glifo_casilla_fuego.gdshader")
const SH_LLAMAS: Shader = preload("res://presentacion/vfx/glifo_suelo/glifo_llamas.gdshader")
const SH_AGUA: Shader = preload("res://presentacion/vfx/glifo_suelo/glifo_casilla_agua.gdshader")
const RUIDO_A: Texture2D = preload("res://assets/vfx/lelu_noise/T_PerlinNoise_Tiled.png")
const RUIDO_FINO: Texture2D = preload("res://assets/vfx/lelu_noise/T_Noise1_tiled.png")
const LADO_REF: float = 1.84            ## lado para el que están puestas las llamas
const DESTELLO: Dictionary = {"fuego": [Color(1.0, 0.30, 0.05), 3.0], "agua": [Color(0.34, 0.74, 0.72), 1.6]}   ## [color, energía] de la luz al dispararse
## Cuánto queda de la hierba de la casilla: [alto de las briznas, tamaño de las matas pintadas y las flores].
const AGACHAR: Dictionary = {"fuego": [0.62, 0.72], "agua": [0.40, 0.55]}
const AGACHAR_RADIO: float = 0.58       ## × lado, desde el centro (poco menos que la casilla)
const T_AGACHAR_S: float = 0.25

const T_NACE_S: float = 0.25
const T_DISPARO_S: float = 0.53        ## como `GlifoSueloVfx.iluminar` (0,08 + 0,45)
const T_APAGA_S: float = 0.45
const ALTO_ORIGEN: float = 0.03        ## GlifoSueloVfx.ALTO_CAPA_M
const ALTO_LAMINA: float = 0.09        ## la superficie del agua sobre el suelo
const CAJA_X_LADO: float = 1.8         ## la caja de proyección, × lado (la onda grande pasa del borde)
const CAJA_ALTO: float = 0.62
const CAJA_Y: float = 0.11             ## centro de la caja sobre el origen
const GRUPO_CUERPOS: String = "cuerpo_sobre_trampa"   ## lo que no se debe teñir, además de los enemigos ("combate3d") y los personajes (Pj3D)
const RADIO_CUERPO: float = 0.23       ## u alrededor de los pies (la chibi mide ~1)
const N_CUERPOS: int = 6

static var _quad_chispa: QuadMesh = null
static var _lote_llamas: MultiMesh = null    ## las llamas: una sola malla compartida por todas las trampas
static var _personajes: Array = []           ## los Pj3D, buscados una vez mientras sigan valiendo
static var _hierbas: Array = []              ## los Hierba3D, ídem
static var _busqueda_ms: int = -10000
static var _retenidos: Dictionary = {}       ## shaders y texturas ya cargados: sin esto se vuelven a cargar (20–55 ms) cada vez que no queda ninguna trampa
static var _agachadas: Dictionary = {}       ## "id de la MultiMesh:i" -> {mm, i, t (la original), quien: {id de trampa: factor}}


class Trampa extends Node3D:
	var mat: ShaderMaterial = null
	var elemento: String = "fuego"
	var gastada: bool = false
	var _tw_nace: Tween = null
	var capas: Array[ShaderMaterial] = []   ## materiales de más (las llamas): siguen los mismos parámetros que el suelo
	var luz_viva: OmniLight3D = null        ## luz pequeña mientras espera
	var agacha: Array = []                  ## [alto de briznas, tamaño de matas]; vacío = no toca la hierba
	var hierba: Array = []                  ## claves de `_agachadas` que sujeta
	var agachado: float = 0.0
	var _v: Dictionary = {"nace": 0.0, "vida": 1.0}

	func _ready() -> void:
		_asentar()
		_process(0.0)
		if not agacha.is_empty():
			load(DIR + "casilla_viva.gd").sujetar_hierba(self)
		if gastada:
			return
		_tw_nace = create_tween()
		_tw_nace.tween_method(poner.bind("nace"), 0.0, 1.0, T_NACE_S)
		if not hierba.is_empty():
			create_tween().tween_method(agachar, 0.0, 1.0, T_AGACHAR_S)

	func _exit_tree() -> void:
		load(DIR + "casilla_viva.gd").soltar_hierba(self)

	## En una cuesta (`; rampa`) o en un suelo con relieve, todo se inclina con el terreno: las bases siguen verticales (cizalla, no giro).
	func _asentar() -> void:
		if not Terreno3D.perfil_relieve.is_valid():
			return
		var p: Vector3 = global_position
		var a: float = 0.9
		var sx: float = (Terreno3D.relieve_terreno_en(p + Vector3(a, 0.0, 0.0)) - Terreno3D.relieve_terreno_en(p - Vector3(a, 0.0, 0.0))) / (2.0 * a)
		var sz: float = (Terreno3D.relieve_terreno_en(p + Vector3(0.0, 0.0, a)) - Terreno3D.relieve_terreno_en(p - Vector3(0.0, 0.0, a))) / (2.0 * a)
		global_transform = Transform3D(Basis(Vector3(1.0, sx, 0.0), Vector3.UP, Vector3(0.0, sz, 1.0)), p + Vector3.UP * Terreno3D.relieve_terreno_en(p))

	func agachar(k: float) -> void:
		agachado = k
		load(DIR + "casilla_viva.gd").aplicar_hierba(self)

	func poner(v: float, nombre: String) -> void:
		_v[nombre] = v
		mat.set_shader_parameter(nombre, v)
		for c in capas:
			c.set_shader_parameter(nombre, v)

	## Los pies de lo que está encima (lo más cercano primero), para no teñirle las piernas.
	func _process(_delta: float) -> void:
		var cerca: Array = []
		var lado: float = float(mat.get_shader_parameter("lado"))
		var pjs: Array = load(DIR + "casilla_viva.gd").personajes(get_tree())
		for n in pjs + get_tree().get_nodes_in_group("combate3d") + get_tree().get_nodes_in_group(GRUPO_CUERPOS):
			if is_instance_valid(n) and n is Node3D and (n as Node3D).is_visible_in_tree():
				var d: float = (n as Node3D).global_position.distance_to(global_position)
				if d < lado * 1.2:
					cerca.append([d, (n as Node3D).global_position])
		cerca.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var v := PackedVector4Array()
		v.resize(N_CUERPOS)
		for i in mini(N_CUERPOS, cerca.size()):
			var p: Vector3 = cerca[i][1]
			v[i] = Vector4(p.x, p.y, p.z, RADIO_CUERPO)
		mat.set_shader_parameter("cuerpos", v)
		for c in capas:
			c.set_shader_parameter("cuerpos", v)
			c.set_shader_parameter("origen", global_position)
		if luz_viva != null:
			var t: float = Time.get_ticks_msec() * 0.001 + float(get_instance_id() % 97)
			luz_viva.light_energy = 0.75 * (1.0 + 0.16 * sin(t * 11.0) + 0.10 * sin(t * 23.0)) * float(_v["nace"]) * float(_v["vida"])


## Los Pj3D y los Hierba3D del árbol, sin recorrerlo en cada trampa: se guardan mientras sigan ahí (sin ninguno, se mira como mucho una vez por segundo).
static func _buscar(arbol: SceneTree) -> void:
	var vale: bool = not (_personajes.is_empty() and _hierbas.is_empty())
	for n in _personajes + _hierbas:
		if not is_instance_valid(n) or not (n as Node).is_inside_tree():
			vale = false
			break
	if vale or (_personajes.is_empty() and _hierbas.is_empty() and Time.get_ticks_msec() - _busqueda_ms < 1000):
		return
	_busqueda_ms = Time.get_ticks_msec()
	_personajes = []
	_hierbas = []
	for n in arbol.root.find_children("*", "Node3D", true, false):
		if n is Pj3D:
			_personajes.append(n)
		elif n is Hierba3D:
			_hierbas.append(n)


static func personajes(arbol: SceneTree) -> Array:
	_buscar(arbol)
	return _personajes


# ------------------------------------------------------------------------------------------------ la hierba de la casilla (solo aspecto)

## Apunta las matas de la casilla de `t` (las transformaciones originales se guardan una sola vez).
static func sujetar_hierba(t: Trampa) -> void:
	_buscar(t.get_tree())
	var centro: Vector3 = t.global_position
	var r: float = float(t.mat.get_shader_parameter("lado")) * AGACHAR_RADIO
	var caja := AABB(centro + Vector3(-r, -3.0, -r), Vector3(r * 2.0, 6.0, r * 2.0))
	for h in _hierbas:
		if not is_instance_valid(h):
			continue
		for n in (h as Node).find_children("*", "MultiMeshInstance3D", true, false):
			var mmi := n as MultiMeshInstance3D
			var mm: MultiMesh = mmi.multimesh
			if mm == null or mm.instance_count == 0 or not (mmi.global_transform * mmi.get_aabb()).intersects(caja):
				continue
			var briznas: bool = String(mmi.name).begins_with("briznas")
			var factor: float = float(t.agacha[0 if briznas else 1])
			for i in mm.instance_count:
				var tr: Transform3D = mm.get_instance_transform(i)
				var p: Vector3 = mmi.global_transform * tr.origin
				if absf(p.x - centro.x) > r or absf(p.z - centro.z) > r:
					continue
				var clave: String = "%d:%d" % [mm.get_instance_id(), i]
				if not _agachadas.has(clave):
					_agachadas[clave] = {"mm": mm, "i": i, "t": tr, "briznas": briznas, "quien": {}}
				_agachadas[clave]["quien"][t.get_instance_id()] = factor
				t.hierba.append(clave)


static func aplicar_hierba(t: Trampa) -> void:
	var id: int = t.get_instance_id()
	for clave in t.hierba:
		var d: Dictionary = _agachadas.get(clave, {})
		if d.is_empty():
			continue
		d["quien"][id] = lerpf(1.0, float(t.agacha[0 if d["briznas"] else 1]), t.agachado)
		_escribir(d)


static func soltar_hierba(t: Trampa) -> void:
	var id: int = t.get_instance_id()
	for clave in t.hierba:
		var d: Dictionary = _agachadas.get(clave, {})
		if d.is_empty():
			continue
		d["quien"].erase(id)
		_escribir(d)
		if (d["quien"] as Dictionary).is_empty():
			_agachadas.erase(clave)
	t.hierba.clear()


## La original con el factor más bajo de quienes la sujetan. Las briznas bajan; las matas pintadas (miran a cámara y toman el ancho del eje X) encogen enteras.
static func _escribir(d: Dictionary) -> void:
	var f: float = 1.0
	for k in (d["quien"] as Dictionary).values():
		f = minf(f, float(k))
	var tr: Transform3D = d["t"]
	if f < 0.999:
		var escala: Vector3 = Vector3(1.0, f, 1.0) if d["briznas"] else Vector3.ONE * f
		tr.basis = tr.basis.scaled_local(escala)
	(d["mm"] as MultiMesh).set_instance_transform(int(d["i"]), tr)


# ------------------------------------------------------------------------------------------------ montar

static func crear(elemento: String, lado_m: float) -> Node3D:
	var raiz := Trampa.new()
	raiz.name = "Trampa_%s_D" % elemento
	raiz.elemento = elemento
	raiz.agacha = AGACHAR.get(elemento, [])
	var m: ShaderMaterial
	match elemento:
		"agua":
			m = AguaMallas.material(SH_AGUA.resource_path, {}, -1)
			m.set_shader_parameter("tex_red", load(AguaMallas.TEX + "T_Noise_Wf4.png"))
		_:
			m = ShaderMaterial.new()
			m.shader = SH_FUEGO
			m.render_priority = -2
	m.set_shader_parameter("lado", lado_m)
	m.set_shader_parameter("nace", 0.0)
	m.set_shader_parameter("semilla", randf())
	m.set_shader_parameter("alto_suelo", ALTO_ORIGEN + CAJA_Y)     # el shader de proyección lee la posición en la CAJA, no la del origen
	raiz.mat = m
	_retener(m)
	if elemento == "agua":
		_lamina(raiz, m, lado_m)
	else:
		_proyeccion(raiz, m, lado_m)
		_levantar_fuego(raiz, lado_m / LADO_REF)
	return raiz


static func _retener(m: ShaderMaterial) -> void:
	_retenidos[m.shader] = true
	for u in m.shader.get_shader_uniform_list():
		var v: Variant = m.get_shader_parameter(u["name"])
		if v is Resource:
			_retenidos[v] = true


static func _lamina(raiz: Node3D, m: ShaderMaterial, lado_m: float) -> void:
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * lado_m * 1.5
	var mi := MeshInstance3D.new()
	mi.name = "Lamina"
	mi.mesh = plano
	mi.material_override = m
	mi.position = Vector3(0.0, ALTO_LAMINA - ALTO_ORIGEN, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(mi)


static func _proyeccion(raiz: Node3D, m: ShaderMaterial, lado_m: float) -> void:
	var caja := BoxMesh.new()
	caja.size = Vector3(lado_m * CAJA_X_LADO, CAJA_ALTO, lado_m * CAJA_X_LADO)
	var mi := MeshInstance3D.new()
	mi.name = "Proyeccion"
	mi.mesh = caja
	mi.material_override = m
	mi.position = Vector3(0.0, CAJA_Y, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(mi)


## Llamas bajas del fuego del muro, chispas y una luz pequeña sin sombra.
static func _levantar_fuego(raiz: Trampa, k: float) -> void:
	var f := ShaderMaterial.new()
	f.shader = SH_LLAMAS
	f.render_priority = -1
	f.set_shader_parameter("ruido_a", RUIDO_A)
	f.set_shader_parameter("ruido_fino", RUIDO_FINO)
	f.set_shader_parameter("nace", 0.0)
	f.set_shader_parameter("desfase_t", randf() * 20.0)
	f.set_shader_parameter("escala_nodo", k)
	raiz.capas.append(f)
	_retener(f)
	var llamas := MultiMeshInstance3D.new()
	llamas.name = "Llamas"
	llamas.multimesh = _llamas()
	llamas.material_override = f
	llamas.scale = Vector3.ONE * k
	llamas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(llamas)
	var pts := PackedVector3Array()
	for i in 24:
		var giro: float = TAU * float(i) / 24.0
		pts.append(Vector3(cos(giro), 0.0, sin(giro)) * (randf_range(0.5, 0.85) * k) + Vector3.UP * 0.12)
	raiz.add_child(_chispas(pts, 6))
	var luz := OmniLight3D.new()
	luz.name = "LuzViva"
	luz.light_color = Color(1.0, 0.34, 0.06)
	luz.light_energy = 0.0
	luz.omni_range = 1.7 * k
	luz.position = Vector3(0.0, 0.4, 0.0)
	raiz.luz_viva = luz
	raiz.add_child(luz)


## Las llamas de la casilla (posiciones para `LADO_REF`), en corro, con el centro libre: por sitio, una lengua y dos hijas más bajas; en algunos,
## un trocito que se suelta. Ordenadas de fondo a frente (la cámara mira hacia -z). COLOR = dónde está el pie (x, z); CUSTOM = como en el muro.
static func _llamas() -> MultiMesh:
	if _lote_llamas != null:
		return _lote_llamas
	var molde := CylinderMesh.new()
	molde.top_radius = 1.0
	molde.bottom_radius = 1.0
	molde.height = 1.0
	molde.radial_segments = 10
	molde.rings = 14
	molde.cap_top = false
	molde.cap_bottom = false
	## (x, z, alto en u)
	var sitios: Array = [
		Vector3(-0.60, -0.64, 0.36), Vector3(-0.10, -0.74, 0.29), Vector3(0.38, -0.66, 0.41), Vector3(0.72, -0.40, 0.29),
		Vector3(0.76, 0.06, 0.38), Vector3(0.68, 0.52, 0.30), Vector3(0.30, 0.72, 0.40), Vector3(-0.14, 0.74, 0.28),
		Vector3(-0.56, 0.62, 0.36), Vector3(-0.78, 0.24, 0.28), Vector3(-0.72, -0.22, 0.40)]
	var piezas: Array = []                   ## [z, transformación, color, custom]
	for i in sitios.size():
		var s: Vector3 = sitios[i]
		for capa in 3:
			var lado: float = float(capa - 1)
			var fase: float = fposmod(2.31 * i + 1.93 * capa, TAU)
			var x: float = s.x + 0.13 * lado + 0.02 * sin(fase)
			var z: float = s.y + 0.07 * lado * cos(fase)
			var h: float = s.z if capa == 1 else s.z * (0.55 + 0.12 * sin(fase * 2.0))
			var rx: float = 0.14 if capa == 1 else 0.10
			piezas.append([z, Transform3D(Basis.from_scale(Vector3(rx, h, rx * 0.8)), Vector3(x, 0.0, z)),
				Color(x, z, 0.0, 1.0), Color(fase / TAU, 0.5 + 0.5 * x, absf(lado), h * 0.8)])
		if i % 3 == 0:
			var fase_b: float = fposmod(1.7 * i + 0.4, TAU)
			piezas.append([s.y + 0.01, Transform3D(Basis.from_scale(Vector3(0.12, s.z, 0.12)), Vector3(s.x, 0.0, s.y)),
				Color(s.x, s.y, 0.0, 1.0), Color(fase_b / TAU, 0.5 + 0.5 * s.x, 2.0, s.z * 0.8)])
	piezas.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var lote := MultiMesh.new()
	lote.transform_format = MultiMesh.TRANSFORM_3D
	lote.use_colors = true
	lote.use_custom_data = true
	lote.mesh = molde
	lote.instance_count = piezas.size()
	for i in piezas.size():
		lote.set_instance_transform(i, piezas[i][1])
		lote.set_instance_color(i, piezas[i][2])
		lote.set_instance_custom_data(i, piezas[i][3])
	lote.custom_aabb = AABB(Vector3(-1.4, -0.05, -1.4), Vector3(2.8, 1.6, 2.8))
	_lote_llamas = lote
	return lote


static func activar(raiz: Node3D, lado_m: float) -> void:
	var t: Trampa = raiz as Trampa
	if t == null or not is_instance_valid(t) or not t.is_inside_tree() or t.gastada:
		return
	t.gastada = true
	if t._tw_nace != null:
		t._tw_nace.kill()
	t.poner(1.0, "nace")
	_levantar_hierba(t, T_DISPARO_S)
	_parar_chispas(t)
	var tw: Tween = t.create_tween()
	tw.tween_method(t.poner.bind("disparo"), 0.0, 1.0, T_DISPARO_S)
	tw.tween_callback(t.queue_free)
	var fuera: Tween = t.create_tween()
	fuera.tween_interval(T_DISPARO_S * 0.4)
	fuera.tween_method(t.poner.bind("vida"), 1.0, 0.0, T_DISPARO_S * 0.6)
	var luz := OmniLight3D.new()
	luz.name = "Destello"
	var tono: Array = DESTELLO.get(t.elemento, DESTELLO["fuego"])
	luz.light_color = tono[0]
	luz.light_energy = float(tono[1]) * (0.35 if not t.capas.is_empty() else 1.0)   # las llamas ya dan su golpe
	luz.omni_range = maxf(lado_m * 1.6, 1.5)
	luz.position = Vector3(0.0, 0.5, 0.0)
	t.add_child(luz)
	luz.create_tween().tween_property(luz, "light_energy", 0.0, T_DISPARO_S)


static func apagar(raiz: Node3D) -> void:
	var t: Trampa = raiz as Trampa
	if t == null or not is_instance_valid(t) or t.gastada:
		return
	t.gastada = true
	if not t.is_inside_tree():
		t.queue_free()
		return
	if t._tw_nace != null:
		t._tw_nace.kill()
	_parar_chispas(t)
	_levantar_hierba(t, T_APAGA_S)
	var desde: float = float(t.mat.get_shader_parameter("nace"))
	t.poner(desde, "nace")
	var tw: Tween = t.create_tween()
	tw.tween_method(t.poner.bind("vida"), 1.0, 0.0, T_APAGA_S)
	tw.tween_callback(t.queue_free)


static func _parar_chispas(t: Node3D) -> void:
	var p: CPUParticles3D = t.get_node_or_null("Chispas") as CPUParticles3D
	if p != null:
		p.emitting = false


## La chispa (malla, material y punto), hecha UNA vez y guardada: si se suelta, Godot rehace el shader del material y la siguiente
## trampa de fuego vuelve a costar ~20 ms.
static func _chispa() -> QuadMesh:
	if _quad_chispa != null:
		return _quad_chispa
	var quad := QuadMesh.new()
	quad.size = Vector2(0.055, 0.055)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true              # sin esto el naranja sale amarillo
	var punto := GradientTexture2D.new()
	punto.width = 32
	punto.height = 32
	punto.fill = GradientTexture2D.FILL_RADIAL
	punto.fill_from = Vector2(0.5, 0.5)
	punto.fill_to = Vector2(0.5, 0.0)
	var gp := Gradient.new()
	gp.offsets = PackedFloat32Array([0.45, 1.0])
	gp.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	punto.gradient = gp
	m.albedo_texture = punto
	quad.material = m
	_quad_chispa = quad
	return quad


## Muy pocas chispas que suben desde `puntos`.
static func _chispas(puntos: PackedVector3Array, cantidad: int) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Chispas"
	p.amount = cantidad
	p.lifetime = 1.3
	p.randomness = 1.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	p.emission_points = puntos
	p.direction = Vector3.UP
	p.spread = 14.0
	p.gravity = Vector3(0.0, 0.12, 0.0)
	p.initial_velocity_min = 0.18
	p.initial_velocity_max = 0.42
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(1.0, 0.45, 0.07, 1.0), Color(1.0, 0.27, 0.03, 0.9), Color(0.75, 0.08, 0.02, 0.0)])
	p.color_ramp = g
	p.mesh = _chispa()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p

## La hierba se levanta mientras la trampa se va (y `_exit_tree` la deja exacta).
static func _levantar_hierba(t: Trampa, dura: float) -> void:
	if not t.hierba.is_empty():
		t.create_tween().tween_method(t.agachar, t.agachado, 0.0, dura * 0.9)


## Detrás del velo de carga: dibuja una de cada unos fotogramas (compila sus shaders y las mallas) y las borra. No toca la hierba.
static func precalentar(padre: Node3D, pos: Vector3) -> void:
	if padre == null or not padre.is_inside_tree():
		return
	var arbol: SceneTree = padre.get_tree()
	_buscar(arbol)
	var hechas: Array = []
	for e in ELEMENTOS:
		var t: Trampa = crear(e, LADO_REF) as Trampa
		t.agacha = []
		t.name = "Precalentado_%s" % e
		padre.add_child(t)
		t.global_position = pos + Vector3(0.0, ALTO_ORIGEN, 0.0)
		t._tw_nace.kill()
		t.poner(1.0, "nace")
		hechas.append(t)
	for i in 8:
		await arbol.process_frame
	for t in hechas:
		if is_instance_valid(t):
			(t as Node).queue_free()
