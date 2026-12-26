extends Node3D
## 26/12/2026 · LA TIERRA DE LA VÍBORA: solo cómo se ve. Ni el ciclo ni por dónde excava (eso es `pt_vibora_provisional.gd` / `pt_vibora_surco.gd`).
## Una instancia por víbora, en coordenadas de mundo (`top_level`). Sin `class_name`: se usa con `preload`.
##
## · TERRONES (4 mallas facetadas, MultiMesh, cupo fijo, se recicla el más viejo): nacen delante del cuerno, el bulto pasa POR DEBAJO de ellos
##   (se levantan, tiemblan y se abren a los lados) y se quedan posados en su sitio del mundo. Unos pocos saltan. Al envejecer se hunden.
## · CABALLONES y fondo oscuro: una malla con perfil a lo largo del rastro; solo se rehace al añadir o quitar un punto.
## · LOMO bajo el cuerno y BOCA del agujero; POLVO escaso del color del suelo.
## Todo el azar es propio (`_rng`, con semilla): no gasta el global.

const SOMBREADOR: Shader = preload("res://escenas/pt_vibora_tierra.gdshader")

const CUPO: int = 300                      ## terrones por víbora (75 por forma)
const FORMAS: int = 4
const VIDA_TIERRA: float = 4.5             ## s hasta quedar a ras
const VIDA_TERRON: float = 3.4             ## los terrones se hunden antes (y así el cupo nunca recicla uno que aún se vea)
const PASO_PUNTO: float = 0.15             ## u entre puntos del rastro
const PASO_TERRONES: float = 0.17          ## u recorridas entre tandas de terrones del frente
const PASO_SALTO: float = 0.24             ## u recorridas entre saltos
const G: float = 9.0                       ## u/s² de los que saltan

# ---- [Sutil, Normal, Marcado] ----
const CORDON_ALTO: Array = [0.040, 0.145, 0.235]     ## u, cresta del caballón
const MEDIO_ANCHO: Array = [0.22, 0.36, 0.52]        ## u, del centro del surco a la cresta y algo más
const TAM: Array = [0.70, 1.0, 1.30]                 ## factor de tamaño de los terrones
const LOMO_RADIO: Array = [0.40, 0.62, 0.85]
const LOMO_ALTO: Array = [0.12, 0.26, 0.40]
## Por tanda: [grandes (probabilidad), medianos, menudos]
const TANDA: Array = [[0.0, 0.4, 1.6], [0.22, 1.5, 2.5], [0.55, 1.5, 2.3]]
const COLLAR: Array = [0.2, 1.1, 1.2]                ## medianos por tanda que se quedan arropando el cuerno
const SALTOS: Array = [0.35, 1.3, 1.8]               ## menudos por salto
const MIGAS: Array = [4, 13, 15]                       ## migas por punto del rastro (van en la malla: se hunden con ella)

# Perfil del caballón a través: posición (× medio ancho), altura (× cresta), oscuro y removido.
const P_V: Array = [-1.45, -1.12, -0.80, -0.52, -0.27, 0.0, 0.27, 0.52, 0.80, 1.12, 1.45]
const P_H: Array = [0.0, 0.50, 1.0, 0.52, 0.10, 0.05, 0.10, 0.52, 1.0, 0.50, 0.0]
const P_O: Array = [0.0, 0.0, 0.02, 0.45, 0.90, 1.0, 0.90, 0.45, 0.02, 0.0, 0.0]
const P_R: Array = [0.0, 0.65, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.65, 0.0]

enum { LIBRE, FRENTE, VUELA, RUEDA, POSADO, BOCA }

var coord: Node = null
var us: int = 0                            ## microsegundos gastados (para medir)

var _rng := RandomNumberGenerator.new()
var _reloj: float = 0.0
var _modo: int = 1
var _suelo_y: float = 0.0
var _pos: Vector3 = Vector3.ZERO
var _rumbo: Vector3 = Vector3(0, 0, 1)
var _bajo: bool = false

var _mm: Array[MultiMesh] = []
var _estado := PackedInt32Array()
var _p := PackedVector3Array()             ## dónde está
var _base := PackedVector3Array()          ## FRENTE: donde estaba en la tierra · VUELA: de dónde sale
var _fin := PackedVector3Array()           ## VUELA/RUEDA: adónde va
var _lado_dir := PackedVector3Array()
var _v := PackedVector2Array()             ## FRENTE: desvío lateral inicial y final
var _tam := PackedFloat32Array()
var _tono := PackedFloat32Array()
var _giro := PackedVector3Array()          ## inclinación x, rumbo, inclinación z
var _k := PackedFloat32Array()             ## VUELA/RUEDA: 0..1 · FRENTE: avance
var _dur := PackedFloat32Array()
var _salto := PackedFloat32Array()         ## altura del salto
var _sig: int = 0
var _rot: Array[Basis] = []                ## giro y tamaño de cada terrón, para no rehacerlos cada fotograma
var _mitad: int = 0                        ## los del frente se mueven por tercios
var _turno_t: float = 0.0
var _vuelo_t: float = 0.0
var _par: int = 0
var _anda_vista: Array = [-1.0, -1.0, -1.0]  ## lo andado cuando se movió cada tercio: parada no hay nada que recalcular
var _azar_migas := RandomNumberGenerator.new()
var _plantilla := PackedInt32Array()       ## índices del caballón sin cortes
var _serie := PackedInt32Array()          ## cuál es cada terrón (la ranura se recicla)
var _nacidos: int = 0
var _activos: Dictionary = {}              ## índice -> true: los que hay que mover cada fotograma

var _puntos: Array = []                    ## [{p, t, corte, n, v: PackedVector3Array, w: float, h: float}]
var _n_seg: int = 0                        ## puntos del tramo actual
var _bulto: Array = [1.0, 0.5]             ## cuánto abulta cada caballón ahora y cuántos puntos le quedan así
var _cuantos: Array = [0, 0]
var _sucio: bool = false
var _sin_pintar: int = 0                   ## puntos nuevos que aún no están en la malla (los tapa el lomo)
var _falta_punto: float = 0.0
var _falta_tanda: float = 0.0
var _falta_salto: float = 0.0
var _resto: Array = [0.0, 0.0, 0.0, 0.0, 0.0]   ## fracciones pendientes: grandes, medianos, menudos, saltos, collar
var _anda: float = 0.0                     ## u recorridas (el temblor va con la distancia: parada no tiembla)
var _quieta: float = 0.0

var _mats: Array[ShaderMaterial] = []      ## terrones, caballones, lomo, boca
var _malla: ArrayMesh
var _nodo_rastro: MeshInstance3D
var _lomo: MeshInstance3D
var _boca: MeshInstance3D
var _boca_abierta: bool = false
var _colapso: float = 1.0
var _polvo: GPUParticles3D
var _golpe_polvo: GPUParticles3D
var _color_suelo: Color = Color(0.36, 0.27, 0.18)


func montar(p_coord: Node, semilla: int) -> void:
	coord = p_coord
	top_level = true
	transform = Transform3D.IDENTITY
	_rng.seed = semilla
	for arr in [_estado, _serie, _tam, _tono, _k, _dur, _salto]:
		arr.resize(CUPO)
	for arr3 in [_p, _base, _fin, _lado_dir, _giro]:
		arr3.resize(CUPO)
	_v.resize(CUPO)
	_rot.resize(CUPO)
	_materiales_tierra()
	_crear_terrones()
	_malla = ArrayMesh.new()
	_nodo_rastro = _instancia(_malla, _mats[1], "Caballones")
	_nodo_rastro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# La sombra la echa una copia un pelo más baja: sobre sí misma la malla se rayaba de negro.
	var sombra: MeshInstance3D = _instancia(_malla, _mats[1], "CaballonesSombra")
	sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	sombra.position.y = -0.065
	_lomo = _instancia(_disco(12, 28), _mats[2], "Lomo")
	_lomo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # tan bajo, su sombra propia salía a rayas
	_lomo.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(180, 12, 180))
	_lomo.visible = false
	_boca = _instancia(null, _mats[3], "Agujero")
	_boca.visible = false
	_polvo = _crear_polvo(12, 0.55, false)
	_golpe_polvo = _crear_polvo(18, 0.6, true)
	limpiar()


func _instancia(malla: Mesh, mat: Material, nombre: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nombre
	mi.mesh = malla
	mi.material_override = mat
	add_child(mi)
	return mi


## Los parámetros salen del material del suelo de la maqueta: así es la misma tierra.
func _materiales_tierra() -> void:
	var suelo: ShaderMaterial = coord.mundo.get("_mat_suelo") as ShaderMaterial
	_mats.clear()
	for tipo in 4:
		var m := ShaderMaterial.new()
		m.shader = SOMBREADOR
		m.set_shader_parameter("tipo", tipo)
		m.set_shader_parameter("vida", VIDA_TERRON if tipo == 0 else VIDA_TIERRA)
		m.set_shader_parameter("celda", Terreno3D.casilla)
		if suelo != null:
			for nombre in ["t_tierra", "mapa", "campo", "celda", "lado", "tam_tex", "esc_tierra", "tinte_tierra", "macro_tierra", "macro_tierra_oscuro",
					"macro_tierra_claro", "alb_tierra", "alb_mip", "brillo", "variacion", "contraste"]:
				var valor: Variant = suelo.get_shader_parameter(nombre)
				if valor != null:
					m.set_shader_parameter(nombre, valor)
		_mats.append(m)
	if suelo != null:
		_color_suelo = _media(suelo)


## El color medio de la tierra del suelo (textura × tinte), para el polvo.
func _media(suelo: ShaderMaterial) -> Color:
	var tex: Texture2D = suelo.get_shader_parameter("t_tierra") as Texture2D
	if tex == null:
		return _color_suelo
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		return _color_suelo
	img = img.duplicate() as Image
	if img.is_compressed() and img.decompress() != OK:
		return _color_suelo
	img.clear_mipmaps()
	img.resize(8, 8, Image.INTERPOLATE_BILINEAR)
	var suma := Color(0, 0, 0)
	for y in 8:
		for x in 8:
			suma += img.get_pixel(x, y).srgb_to_linear()
	var tinte: Variant = suelo.get_shader_parameter("tinte_tierra")
	var t: Vector3 = tinte if tinte is Vector3 else Vector3.ONE
	return Color(suma.r / 64.0 * t.x, suma.g / 64.0 * t.y, suma.b / 64.0 * t.z).linear_to_srgb()


# ---------------------------------------------------------------------------------------------------------------------
#  Mallas
# ---------------------------------------------------------------------------------------------------------------------

## Un terrón: icosaedro deformado, aplastado por abajo, caras planas y cada una con su tono. Radio ~1.
func _malla_terron() -> ArrayMesh:
	var f: float = (1.0 + sqrt(5.0)) * 0.5
	var base: Array = [Vector3(-1, f, 0), Vector3(1, f, 0), Vector3(-1, -f, 0), Vector3(1, -f, 0), Vector3(0, -1, f), Vector3(0, 1, f),
			Vector3(0, -1, -f), Vector3(0, 1, -f), Vector3(f, 0, -1), Vector3(f, 0, 1), Vector3(-f, 0, -1), Vector3(-f, 0, 1)]
	var caras: Array = [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
			3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
	var estira := Vector3(_rng.randf_range(0.9, 1.25), _rng.randf_range(0.68, 0.92), _rng.randf_range(0.85, 1.15))
	# Se parte cada cara en cuatro (bultos pequeños en vez de un dado) y un par de planos le arrancan lascas.
	var vert: Array = []
	for b in base:
		vert.append((b as Vector3).normalized())
	var medios: Dictionary = {}
	var finas: Array = []
	for i in range(0, caras.size(), 3):
		var abc: Array = [int(caras[i]), int(caras[i + 1]), int(caras[i + 2])]
		var m: Array = []
		for k in 3:
			var a: int = abc[k]
			var b2: int = abc[(k + 1) % 3]
			var clave := Vector2i(mini(a, b2), maxi(a, b2))
			if not medios.has(clave):
				medios[clave] = vert.size()
				vert.append(((vert[a] as Vector3) + (vert[b2] as Vector3)).normalized())
			m.append(medios[clave])
		finas.append_array([abc[0], m[0], m[2], abc[1], m[1], m[0], abc[2], m[2], m[1], m[0], m[1], m[2]])
	caras = finas
	var cortes: Array = []
	for c in 2:
		cortes.append(Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.2, 1.0), _rng.randf_range(-1.0, 1.0)).normalized())
	for n in vert.size():
		var v: Vector3 = (vert[n] as Vector3) * (_rng.randf_range(0.75, 1.35) if n < 12 else _rng.randf_range(0.85, 1.18))
		for c in cortes:
			var sobra: float = v.dot(c) - 0.66
			if sobra > 0.0:
				v -= (c as Vector3) * sobra
		v *= estira
		v.y = maxf(v.y, -0.38)
		vert[n] = v
	var puntos := PackedVector3Array()
	var colores := PackedColorArray()
	for i in range(0, caras.size(), 3):
		var t: float = _rng.randf_range(0.93, 1.07)
		var calido: float = _rng.randf_range(-0.015, 0.02)
		for k in [0, 2, 1]:                     # Godot: la cara buena va en el sentido de las agujas
			puntos.append(vert[int(caras[i + k])])
			colores.append(Color(t + calido, t, t - calido))
	var normales := PackedVector3Array()
	for p in puntos:
		normales.append(p.normalized())
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = puntos
	a[Mesh.ARRAY_NORMAL] = normales
	a[Mesh.ARRAY_COLOR] = colores
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func _crear_terrones() -> void:
	for f in FORMAS:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = _malla_terron()
		mm.instance_count = CUPO / FORMAS
		mm.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(180, 12, 180))
		_mm.append(mm)
		var mi := MultiMeshInstance3D.new()
		mi.name = "Terrones%d" % f
		mi.multimesh = mm
		mi.material_override = _mats[0]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		# La sombra, como en el caballón: la echa la misma tanda un pelo más baja (si no, donde se clavan sale un rayado).
		var sombra := MultiMeshInstance3D.new()
		sombra.name = "Sombra%d" % f
		sombra.multimesh = mm
		sombra.material_override = _mats[0]
		sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		sombra.position.y = -0.05
		add_child(sombra)


func _disco(anillos: int, lados: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	for a in range(anillos + 1):
		var r: float = float(a) / float(anillos)
		for s in lados:
			var ang: float = TAU * float(s) / float(lados)
			v.append(Vector3(cos(ang) * r, 0.0, sin(ang) * r))
			n.append(Vector3.UP)
	for a in anillos:
		for s in lados:
			var i: int = a * lados + s
			var j: int = a * lados + (s + 1) % lados
			idx.append_array(PackedInt32Array([i, j + lados, i + lados, i, j, j + lados]))          # el sombreador lo coloca en espejo
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _crear_polvo(cuantas: int, vida: float, golpe: bool) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.name = "PolvoGolpe" if golpe else "Polvo"
	gp.amount = cuantas
	gp.lifetime = vida
	gp.one_shot = golpe
	gp.explosiveness = 0.9 if golpe else 0.0
	gp.emitting = false
	gp.local_coords = false
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gp.visibility_aabb = AABB(Vector3(-4, -2, -4), Vector3(8, 5, 8))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0.3, 0)
	pm.spread = 90.0
	pm.flatness = 0.75
	pm.initial_velocity_min = 0.35 if golpe else 0.2
	pm.initial_velocity_max = 1.3 if golpe else 0.6
	pm.damping_min = 1.2
	pm.damping_max = 2.0
	pm.gravity = Vector3(0, -0.15, 0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.28
	pm.scale_min = 0.20
	pm.scale_max = 0.34
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 0.45))
	curva.add_point(Vector2(1.0, 1.3))
	var ct := CurveTexture.new()
	ct.curve = curva
	pm.scale_curve = ct
	var c: Color = _color_suelo.lerp(Color(0.70, 0.58, 0.45), 0.10)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	g.colors = PackedColorArray([Color(c.r, c.g, c.b, 0.0), Color(c.r, c.g, c.b, 0.34 if golpe else 0.17), Color(c.r, c.g, c.b, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	gp.process_material = pm
	var suave := Gradient.new()
	suave.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	suave.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
	var bola := GradientTexture2D.new()
	bola.gradient = suave
	bola.fill = GradientTexture2D.FILL_RADIAL
	bola.fill_from = Vector2(0.5, 0.5)
	bola.fill_to = Vector2(1.0, 0.5)
	bola.width = 32
	bola.height = 32
	var sm := StandardMaterial3D.new()
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.billboard_keep_scale = true
	sm.vertex_color_use_as_albedo = true
	sm.vertex_color_is_srgb = true
	sm.albedo_texture = bola
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 0.7)
	q.material = sm
	gp.draw_pass_1 = q
	add_child(gp)
	return gp


# ---------------------------------------------------------------------------------------------------------------------
#  Lo que le dice la víbora
# ---------------------------------------------------------------------------------------------------------------------

## Vuelta a la piedra o reinicio: ni un terrón.
func limpiar() -> void:
	_estado.fill(LIBRE)
	_activos.clear()
	var nada := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0, -50, 0))
	for mm in _mm:
		for i in mm.instance_count:
			mm.set_instance_transform(i, nada)
	_puntos.clear()
	_malla.clear_surfaces()
	_sucio = false
	_sin_pintar = 0
	_sig = 0
	_n_seg = 0
	_falta_punto = 0.0
	_falta_tanda = 0.0
	_falta_salto = 0.0
	_boca_abierta = false
	_boca.visible = false
	_lomo.visible = false
	_colapso = 1.0
	_bajo = false
	if _polvo != null:
		_polvo.emitting = false
	visible = true


## Dónde está y hacia dónde va, el modo y si va bajo tierra.
func poner(pos: Vector3, rumbo: Vector3, modo: int, bajo: bool) -> void:
	var t0: int = Time.get_ticks_usec()
	var h := Vector3(rumbo.x, 0.0, rumbo.z)
	_rumbo = h.normalized() if h.length() > 0.01 else _rumbo
	_pos = pos
	_suelo_y = pos.y
	_modo = modo
	if bajo and not _bajo:
		_empezar_tramo()
	elif _bajo and not bajo:
		_soltar_frente()
		_polvo.emitting = false
	_bajo = bajo
	_lomo.visible = bajo
	if bajo:
		var m: ShaderMaterial = _mats[2]
		m.set_shader_parameter("centro", pos)
		m.set_shader_parameter("adelante", Vector2(_rumbo.x, _rumbo.z))
		m.set_shader_parameter("radio", LOMO_RADIO[modo])
		m.set_shader_parameter("alto", LOMO_ALTO[modo])
	us += Time.get_ticks_usec() - t0


## Un tramo andado bajo tierra: rastro, terrones del frente y saltos. Todo va por DISTANCIA.
func avanzar(desde: Vector3, hasta: Vector3) -> void:
	var t0: int = Time.get_ticks_usec()
	var d: Vector3 = hasta - desde
	d.y = 0.0
	var largo: float = d.length()
	if largo > 0.0001:
		_rumbo = d / largo
		_suelo_y = hasta.y
		_pos = hasta
		if _puntos.is_empty() or (_puntos.back()["p"] as Vector3).distance_to(desde) > 1.0:
			_nuevo_punto(desde, true)
		if (_puntos.back()["p"] as Vector3).distance_to(hasta) >= PASO_PUNTO:
			_nuevo_punto(hasta, false)
		_anda += largo
		_quieta = 0.0
		_falta_tanda -= largo
		if _falta_tanda <= 0.0:
			_falta_tanda += PASO_TERRONES
			_tanda(hasta)
		_falta_salto -= largo
		if _falta_salto <= 0.0:
			_falta_salto += PASO_SALTO
			_saltar(hasta)
		_polvo.position = hasta - _rumbo * 0.25 + Vector3(0, 0.08, 0)
		_polvo.emitting = true
	us += Time.get_ticks_usec() - t0


## Un fotograma: el reloj, los terrones que se mueven, el rastro y el agujero.
func paso(delta: float) -> void:
	var t0: int = Time.get_ticks_usec()
	_reloj += delta
	_quieta += delta
	if _quieta > 0.1 and _polvo.emitting:
		_polvo.emitting = false
	# Los del frente, por tercios y como mucho uno cada 1/60 s (cada terrón, a 20 Hz): no cuesta más por ir a más fotogramas.
	_turno_t += delta
	var mueve_frente: bool = false
	if _turno_t >= 0.0199:
		_turno_t = fmod(_turno_t, 0.0199)
		_mitad = (_mitad + 1) % 3
		mueve_frente = _anda != float(_anda_vista[_mitad])
		_anda_vista[_mitad] = _anda
	_vuelo_t += delta
	var mueve_vuelo: float = 0.0               # los que vuelan o ruedan, a 30 Hz (por mitades)
	if _vuelo_t >= 0.0165:
		mueve_vuelo = _vuelo_t * 2.0
		_vuelo_t = 0.0
		_par = 1 - _par
	for i in _activos.keys():
		if _estado[i] != FRENTE:
			if mueve_vuelo > 0.0 and (i & 1) == _par:
				_mover(i, mueve_vuelo)
		elif mueve_frente and i % 3 == _mitad:
			_mover_frente(i)
	while not _puntos.is_empty() and _reloj - float(_puntos[0]["t"]) >= VIDA_TIERRA:
		_puntos.pop_front()                  # ya no se ve (fundido): la malla se rehace con los siguientes
		_sucio = _sucio or _puntos.is_empty()
	if _sucio or _sin_pintar >= 4 or (_sin_pintar > 0 and _quieta > 0.1):
		_rehacer_rastro()
	for m in _mats:
		m.set_shader_parameter("ahora", _reloj)
	if _boca.visible and not _boca_abierta:
		_colapso = minf(1.0, _colapso + delta / 1.4)
		_mats[3].set_shader_parameter("colapso", _colapso)
		if _colapso >= 1.0:
			_boca.visible = false
	us += Time.get_ticks_usec() - t0


## Abre o cierra el agujero por el que asoma (la boca queda abierta hacia `rumbo`, que es hacia donde se tiende).
func agujero(abierto: bool, origen: Vector3, rumbo: Vector3) -> void:
	if abierto == _boca_abierta:
		return
	var t0: int = Time.get_ticks_usec()
	_boca_abierta = abierto
	if abierto:
		var h := Vector3(rumbo.x, 0.0, rumbo.z).normalized()
		_suelo_y = origen.y
		_colapso = 0.0
		_mats[3].set_shader_parameter("colapso", 0.0)
		_boca.mesh = _malla_boca(origen, h)
		_boca.visible = true
		_anillo(origen, h)
	else:
		for i in CUPO:
			if _estado[i] == BOCA:
				_estado[i] = POSADO
				_escribir(i, _reloj - VIDA_TERRON * _rng.randf_range(0.30, 0.48))
	us += Time.get_ticks_usec() - t0


## Sale de golpe (asoma o la sacan): terrones que vuelan y caen alrededor, y un soplo de polvo.
func reventon(centro: Vector3, fuerza: float = 1.0) -> void:
	var t0: int = Time.get_ticks_usec()
	_suelo_y = centro.y
	var n: int = int(round(22.0 * fuerza * float([0.55, 1.0, 1.3][_modo])))
	for k in n:
		var ang: float = TAU * (float(k) + _rng.randf()) / float(n)
		var d := Vector3(cos(ang), 0.0, sin(ang))
		var tam: float = _tam_de(2 if k % 4 else 1)
		var a: Vector3 = _meter(centro + d * 0.22, centro, tam)
		var b: Vector3 = _meter(centro + d * _rng.randf_range(0.45, 0.95) * float([0.8, 1.0, 1.25][_modo]), centro, tam)
		_lanzar(a, b, _rng.randf_range(0.18, 0.5), tam)
	_golpe(centro)
	us += Time.get_ticks_usec() - t0


## Se mete: la tierra se cierra, unos terrones ruedan hacia dentro y un soplo de polvo.
func cerrar(centro: Vector3) -> void:
	var t0: int = Time.get_ticks_usec()
	_suelo_y = centro.y
	for k in int(round(14.0 * float([0.5, 1.0, 1.3][_modo]))):
		var ang: float = _rng.randf() * TAU
		var d := Vector3(cos(ang), 0.0, sin(ang))
		var tam: float = _tam_de(2 if k % 3 else 1)
		_lanzar(_meter(centro + d * _rng.randf_range(0.35, 0.65), centro, tam), _meter(centro + d * _rng.randf_range(0.08, 0.3), centro, tam), _rng.randf_range(0.08, 0.22), tam)
	_golpe(centro)
	us += Time.get_ticks_usec() - t0


func _golpe(centro: Vector3) -> void:
	_golpe_polvo.position = centro + Vector3(0, 0.1, 0)
	_golpe_polvo.restart()
	_golpe_polvo.emitting = true


# ---------------------------------------------------------------------------------------------------------------------
#  Terrones
# ---------------------------------------------------------------------------------------------------------------------

## 0 = grande · 1 = mediano · 2 = menudo
func _tam_de(clase: int) -> float:
	var t: float = float(TAM[_modo])
	match clase:
		0:          # en Normal, gordos contados y no muy gordos; Marcado sí los tiene grandes
			return _rng.randf_range(0.145, 0.185) if _modo == 2 else _rng.randf_range(0.080, 0.105)
		1:
			return _rng.randf_range(0.055, 0.085) * t
		_:
			return _rng.randf_range(0.028, 0.048) * t


## ¿Cae entero en tierra un terrón de radio `m` en `p`? (Como `coord.excavable_en`, pero casi siempre con una sola consulta: se llama mucho.)
func _en_tierra(p: Vector3, m: float) -> bool:
	var s: float = Terreno3D.casilla
	var x0: int = floori((p.x - m) / s)
	var x1: int = floori((p.x + m) / s)
	var z0: int = floori((p.z - m) / s)
	var z1: int = floori((p.z + m) / s)
	if not coord.casilla_excavable(Vector2i(x0, z0)):
		return false
	if x0 == x1 and z0 == z1:
		return true
	return coord.casilla_excavable(Vector2i(x1, z0)) and coord.casilla_excavable(Vector2i(x0, z1)) and coord.casilla_excavable(Vector2i(x1, z1))


## Trae `p` hacia `ancla` (que es tierra) hasta que el terrón entero queda fuera de la losa y del muro.
func _meter(p: Vector3, ancla: Vector3, tam: float) -> Vector3:
	var m: float = minf(tam * 1.3, 0.28)
	for _i in 4:
		if _en_tierra(p, m):
			return p
		p = p.lerp(ancla, 0.5)
	return ancla


func _nuevo_terron(tam: float) -> int:
	var i: int = _sig
	_sig = (_sig + 1) % CUPO
	_activos.erase(i)
	_nacidos += 1
	_serie[i] = _nacidos
	_tam[i] = tam
	_tono[i] = _rng.randf_range(0.92, 1.08)
	_giro[i] = Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf() * TAU, _rng.randf_range(-0.4, 0.4))
	_rot[i] = Basis.from_euler(_giro[i]).scaled(Vector3(tam, tam, tam))
	return i


func _escribir(i: int, nace: float) -> void:
	var p: Vector3 = _p[i]
	var s: float = _tam[i]
	var mm: MultiMesh = _mm[i % FORMAS]
	mm.set_instance_transform(i / FORMAS, Transform3D(_rot[i], p))
	mm.set_instance_custom_data(i / FORMAS, Color(nace, maxf(0.0, p.y - _suelo_y) / s, _tono[i], 0.0))


## Altura del caballón a `v` u del centro del surco (para que los terrones se posen encima).
func _altura_cordon(v: float) -> float:
	var f: float = v / float(MEDIO_ANCHO[_modo])
	for k in range(P_V.size() - 1):
		if f <= float(P_V[k + 1]):
			return lerpf(float(P_H[k]), float(P_H[k + 1]), clampf(inverse_lerp(float(P_V[k]), float(P_V[k + 1]), f), 0.0, 1.0)) * float(CORDON_ALTO[_modo])
	return 0.0


## Una tanda de terrones delante del cuerno.
func _tanda(pos: Vector3) -> void:
	var lado := Vector3(-_rumbo.z, 0.0, _rumbo.x)
	var suerte: float = _rng.randf()
	var racha: float = 2.1 if suerte < 0.34 else (0.15 if suerte < 0.62 else 0.8)
	var monton: float = 1.0 if _rng.randf() < 0.5 else -1.0      # el lado y el sitio donde cae el montón de esta racha
	var monton_u: float = _rng.randf_range(0.24, 0.42)
	for grupo in 4:                              # 0 grandes, 1 medianos, 2 menudos, 3 los medianos del collar
		var cola: int = 4 if grupo == 3 else grupo
		var clase: int = 1 if grupo == 3 else grupo
		# A rachas (unas tandas casi vacías y otras cargadas): los terrones quedan a montones, no en fila.
		_resto[cola] += float(COLLAR[_modo]) if grupo == 3 else float(TANDA[_modo][grupo]) * racha * _rng.randf_range(0.6, 1.4)
		while _resto[cola] >= 1.0:
			_resto[cola] -= 1.0
			var tam: float = _tam_de(clase)
			var signo: float = monton if racha > 1.5 and _rng.randf() < 0.8 else (1.0 if _rng.randf() < 0.5 else -1.0)
			var v0: float = signo * _rng.randf_range(0.02 if clase == 2 else 0.12, 0.30)
			# Casi todos acaban en la cresta y por fuera, amontonados; unos pocos menudos se quedan en el fondo o lejos.
			var ancho: float = float(MEDIO_ANCHO[_modo])
			var f: float = _rng.randfn(0.95 if clase < 2 else 0.90, 0.16 if clase < 2 else 0.30)
			if clase == 2 and _rng.randf() < 0.10:
				f = _rng.randf_range(1.35, 1.85)
			if grupo == 3:
				v0 = signo * _rng.randf_range(0.14, 0.26)
				f = _rng.randf_range(0.55, 0.85)
				if _rng.randf() < 0.25:
					tam *= 1.3                                 # alguno gordo pegado al cuerno
			var v1: float = signo * ancho * maxf(f, 0.15)
			var delante: float = monton_u + _rng.randf_range(-0.05, 0.05) if racha > 1.5 else _rng.randf_range(0.20, 0.46)
			var base: Vector3 = _meter(pos + _rumbo * delante + lado * v0, pos, tam)
			var i: int = _nuevo_terron(tam)
			_estado[i] = FRENTE
			_base[i] = base
			_lado_dir[i] = lado
			var real: float = (base - pos).dot(lado)
			_v[i] = Vector2(real, v1)
			# Adónde acaba, decidido ya (una sola vez): el camino hasta allí es recto y por tierra.
			var fin: Vector3 = _meter(base + lado * (v1 - real) - _rumbo * 0.08, base, tam)
			if not _en_tierra(base.lerp(fin, 0.5), tam):
				fin = base
			_fin[i] = fin
			_salto[i] = 1.15 if grupo == 3 else 1.0             # FRENTE: cuánto lo sube el lomo
			_k[i] = 0.0
			_activos[i] = true
			_escribir(i, 1.0e6)
			_mover_frente(i)


func _mover_frente(i: int) -> void:
	var base: Vector3 = _base[i]
	var u: float = (base - _pos).dot(_rumbo)                  # cuánto le falta al bulto para llegar (negativo: ya ha pasado)
	var k: float = maxf(clampf((0.46 - u) / (0.46 + float(LOMO_RADIO[_modo])), 0.0, 1.0), _k[i])
	if k > 0.92 or base.distance_squared_to(_pos) > 1.69:
		k = 1.0
	_k[i] = k
	var v1: float = _v[i].y
	var abre: float = smoothstep(0.15, 0.80, k)
	var p: Vector3 = base.lerp(_fin[i], abre)
	var centro: float = smoothstep(0.02, 0.26, absf(lerpf(_v[i].x, v1, abre)))       # delante del cuerno, bajos: que se vea
	var lomo: float = float(LOMO_ALTO[_modo]) * minf(_salto[i] * sin(PI * clampf(k * 1.15, 0.0, 1.0)), 0.95) * lerpf(0.30, 1.0, centro)     # tope: el cuerno asoma siempre
	var sube: float = lerpf(lomo, _altura_cordon(absf(v1)), smoothstep(0.55, 1.0, k))
	var tiembla: float = sin(_anda * 31.0 + float(i) * 2.4) * 0.016 * sin(PI * k)
	# Al posarse quedan medio enterrados en el caballón, no encima.
	p.y = _suelo_y + maxf(0.0, sube + tiembla) + _tam[i] * (lerpf(-0.45, 0.25, smoothstep(0.0, 0.25, k)) - 0.35 * smoothstep(0.6, 1.0, k))
	_p[i] = p
	if k >= 1.0:
		_posar(i)
	else:
		_mm[i % FORMAS].set_instance_transform(i / FORMAS, Transform3D(_rot[i], p))


func _posar(i: int) -> void:
	_estado[i] = POSADO
	_activos.erase(i)
	_escribir(i, _reloj)


func _lanzar(a: Vector3, b: Vector3, alto: float, tam: float) -> void:
	var i: int = _nuevo_terron(tam)
	_estado[i] = VUELA
	for k in range(1, 8):                        # ni cruzando una esquina de losa
		if not _en_tierra(a.lerp(b, float(k) / 8.0), tam):
			b = a
			break
	a.y = _suelo_y + tam * 0.5 + 0.08
	b.y = _suelo_y + tam * 0.05 + _altura_suelta(b)
	_base[i] = a
	_fin[i] = b
	_p[i] = a
	_k[i] = 0.0
	_salto[i] = alto
	_dur[i] = 2.0 * sqrt(2.0 * alto / G)
	_activos[i] = true
	_escribir(i, 1.0e6)


## Si cae sobre el caballón, se queda encima.
func _altura_suelta(p: Vector3) -> float:
	var v: float = absf((p - _pos).dot(Vector3(-_rumbo.z, 0.0, _rumbo.x)))
	return _altura_cordon(v) if _bajo else 0.0


func _saltar(pos: Vector3) -> void:
	_resto[3] += float(SALTOS[_modo])
	var lado := Vector3(-_rumbo.z, 0.0, _rumbo.x)
	while _resto[3] >= 1.0:
		_resto[3] -= 1.0
		var tam: float = _tam_de(2)
		var signo: float = 1.0 if _rng.randf() < 0.5 else -1.0
		var ancho: float = float(MEDIO_ANCHO[_modo])
		var a: Vector3 = _meter(pos + _rumbo * _rng.randf_range(0.0, 0.3) + lado * signo * 0.2, pos, tam)
		var b: Vector3 = _meter(pos - _rumbo * _rng.randf_range(0.05, 0.35) + lado * signo * (ancho + _rng.randf_range(0.05, 0.38)), pos, tam)
		_lanzar(a, b, _rng.randf_range(0.2, 0.46) * float([0.6, 1.0, 1.1][_modo]), tam)


func _mover(i: int, delta: float) -> void:
	match _estado[i]:
		FRENTE:
			_mover_frente(i)
		VUELA:
			_k[i] = minf(1.0, _k[i] + delta / _dur[i])
			var s: float = _k[i]
			var p: Vector3 = _base[i].lerp(_fin[i], s)
			p.y += 4.0 * _salto[i] * s * (1.0 - s)
			_p[i] = p
			if s >= 1.0:
				# Rueda un poco en el mismo sentido y se queda.
				var d: Vector3 = _fin[i] - _base[i]
				d.y = 0.0
				_estado[i] = RUEDA
				_base[i] = _p[i]
				_fin[i] = _meter(_p[i] + d.normalized() * _rng.randf_range(0.03, 0.11), _p[i], _tam[i])
				_k[i] = 0.0
				_giro[i] = Vector3(_rng.randf_range(-0.35, 0.35), _giro[i].y, _rng.randf_range(-0.35, 0.35))
				_rot[i] = Basis.from_euler(_giro[i]).scaled(Vector3(_tam[i], _tam[i], _tam[i]))
			_mm[i % FORMAS].set_instance_transform(i / FORMAS, Transform3D(_rot[i], _p[i]))
		RUEDA:
			_k[i] = minf(1.0, _k[i] + delta / 0.18)
			var s2: float = 1.0 - (1.0 - _k[i]) * (1.0 - _k[i])
			var q: Vector3 = _base[i].lerp(_fin[i], s2)
			if _en_tierra(q, _tam[i]):
				_p[i] = q
			else:
				_fin[i] = _base[i]
			if _k[i] >= 1.0:
				_posar(i)
			else:
				_mm[i % FORMAS].set_instance_transform(i / FORMAS, Transform3D(_rot[i], _p[i]))
		_:
			_activos.erase(i)


## Al dejar de ir bajo tierra, los que iba levantando caen donde están.
func _soltar_frente() -> void:
	for i in _activos.keys():
		if _estado[i] != FRENTE:
			continue
		var p: Vector3 = _p[i]
		_estado[i] = VUELA
		_base[i] = p
		_fin[i] = Vector3(p.x, _suelo_y + _tam[i] * 0.3, p.z)
		_k[i] = 0.0
		_salto[i] = 0.03
		_dur[i] = 0.2


## El corro de terrones de la boca, menos por donde sale.
func _anillo(origen: Vector3, h: Vector3) -> void:
	var f: float = float([0.75, 1.0, 1.3][_modo])
	for k in int(round(52.0 * float([0.5, 1.0, 1.15][_modo]))):
		var ang: float = _rng.randf() * TAU
		var d := Vector3(cos(ang), 0.0, sin(ang))
		if d.dot(h) > 0.70:
			continue
		var clase: int = 0 if k % 9 == 0 else (1 if k % 3 == 0 else 2)
		var tam: float = _tam_de(clase)
		var r: float = (_rng.randfn(0.48, 0.07) if clase < 2 else _rng.randf_range(0.36, 0.85)) * f
		var p: Vector3 = _meter(origen + d * r, origen, tam)
		var i: int = _nuevo_terron(tam)
		_estado[i] = BOCA
		p.y = origen.y + tam * 0.05 + 0.10 * f * maxf(0.0, 1.0 - absf(r / f - 0.48) * 4.0)
		_p[i] = p
		_escribir(i, 1.0e6)


## La boca: centro oscuro y un labio de tierra levantada, irregular y abierto hacia `h`.
func _malla_boca(origen: Vector3, h: Vector3) -> ArrayMesh:
	var f: float = float([0.75, 1.0, 1.3][_modo])
	var radios: Array = [0.0, 0.17, 0.29, 0.39, 0.50, 0.64, 0.86]
	var altos: Array = [0.012, 0.014, 0.035, 0.125, 0.105, 0.030, 0.004]
	var oscuros: Array = [1.3, 1.2, 0.9, 0.25, 0.0, 0.0, 0.0]
	var removidos: Array = [1.0, 1.0, 1.0, 1.0, 1.0, 0.75, 0.0]
	const LADOS: int = 24
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var forma := PackedFloat32Array()
	for s in LADOS:
		forma.append(_rng.randf_range(0.82, 1.22))
	for a in radios.size():
		for s in LADOS:
			var ang: float = TAU * float(s) / float(LADOS)
			var d := Vector3(cos(ang), 0.0, sin(ang))
			var abre: float = smoothstep(0.45, 0.90, d.dot(h))
			var r: float = float(radios[a]) * f * forma[s] * _rng.randf_range(0.94, 1.06)
			var y: float = 0.008 + float(altos[a]) * f * _rng.randf_range(0.55, 1.45) * (1.0 - 0.85 * abre)
			v.append(origen + d * r + Vector3(0.0, y, 0.0))
			n.append(Vector3.UP)
			uv.append(Vector2(float(oscuros[a]), float(removidos[a])))
			uv2.append(Vector2(0.0, origen.y))
			var t: float = _rng.randf_range(0.88, 1.12) if a > 1 else 0.75
			col.append(Color(t, t, t))
	for a in range(radios.size() - 1):
		for s in LADOS:
			var i: int = a * LADOS + s
			var j: int = a * LADOS + (s + 1) % LADOS
			idx.append_array(PackedInt32Array([i, i + LADOS, j + LADOS, i, j + LADOS, j]))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


# ---------------------------------------------------------------------------------------------------------------------
#  Caballones y fondo
# ---------------------------------------------------------------------------------------------------------------------

func _empezar_tramo() -> void:
	_falta_tanda = 0.0
	_falta_salto = PASO_SALTO


func _nuevo_punto(p: Vector3, corte: bool) -> void:
	_n_seg = 0 if corte else _n_seg + 1
	var medio: float = float(MEDIO_ANCHO[_modo])
	# Grupos y huecos: cada lado cambia de bulto cada pocos puntos (ora un montón, ora casi nada).
	for lado_i in 2:
		_cuantos[lado_i] -= 1
		if _cuantos[lado_i] <= 0 or corte:
			_cuantos[lado_i] = _rng.randi_range(2, 4)
			_bulto[lado_i] = _rng.randf_range(1.10, 1.35) if _bulto[lado_i] < 1.0 else _rng.randf_range(0.20, 0.70)
	var q: Dictionary = {"p": p, "t": _reloj, "corte": corte, "n": _n_seg,
			"wi": medio * _rng.randf_range(0.82, 1.22), "wd": medio * _rng.randf_range(0.82, 1.22),
			"hi": float(CORDON_ALTO[_modo]) * _rng.randf_range(0.8, 1.2) * _bulto[0], "hd": float(CORDON_ALTO[_modo]) * _rng.randf_range(0.8, 1.2) * _bulto[1],
			"bi": _bulto[0], "bd": _bulto[1],
			"tono": _rng.randf_range(0.92, 1.08), "semilla": _rng.randi()}
	var ruido := PackedFloat32Array()
	for k in P_V.size():
		ruido.append(_rng.randf_range(-1.0, 1.0))
	q["ruido"] = ruido
	var dir: Vector3 = _rumbo
	_puntos.append(q)
	_perfil(q, dir)
	# El anterior se orienta a medio camino entre sus dos tramos: en las curvas no quedan huecos ni dientes.
	if not corte and _puntos.size() >= 3 and not bool(_puntos[_puntos.size() - 2]["corte"]):
		var ant: Dictionary = _puntos[_puntos.size() - 2]
		var d: Vector3 = p - (_puntos[_puntos.size() - 3]["p"] as Vector3)
		d.y = 0.0
		if d.length() > 0.01:
			_perfil(ant, d.normalized())
	_sin_pintar += 1


func _perfil(q: Dictionary, dir: Vector3) -> void:
	var lado := Vector3(-dir.z, 0.0, dir.x)
	var p: Vector3 = q["p"]
	var punta: float = clampf((float(q["n"]) + 0.6) / 4.0, 0.0, 1.0)            # el principio del tramo nace del suelo
	var ruido: PackedFloat32Array = q["ruido"]
	var v := PackedVector3Array()
	for k in P_V.size():
		var izq: bool = k < 5
		var w: float = float(q["wi"] if izq else q["wd"]) * lerpf(0.55, 1.0, punta)
		var h: float = float(q["hi"] if izq else q["hd"]) * punta
		var fv: float = float(P_V[k])
		var r: Vector3 = p + lado * (fv * w + ruido[k] * 0.035) + dir * ruido[(k + 3) % P_V.size()] * 0.05
		r.y = p.y + 0.008 + float(P_H[k]) * h * (1.0 + 0.22 * ruido[(k + 5) % P_V.size()])
		v.append(r)
	q["v"] = v
	if not q.has("uv"):                        # lo que no cambia al reorientar, una sola vez
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		var col := PackedColorArray()
		var tono: float = float(q["tono"])
		for k in P_V.size():
			uv.append(Vector2(float(P_O[k]), float(P_R[k])))
			uv2.append(Vector2(float(q["t"]), p.y))
			col.append(Color(tono, tono, tono))
		q["uv"] = uv
		q["uv2"] = uv2
		q["col"] = col
	if not q.has("migas"):
		_migas(q, dir)


## Migas sueltas sobre el caballón y por fuera de él: rellenan entre los terrones y rompen la orilla. Sobre losa las recorta el sombreador.
func _migas(q: Dictionary, dir: Vector3) -> void:
	var lado := Vector3(-dir.z, 0.0, dir.x)
	var p: Vector3 = q["p"]
	var mv := PackedVector3Array()
	var muv := PackedVector2Array()
	var muv2 := PackedVector2Array()
	var mc := PackedColorArray()
	var medio: float = float(q["wi"])
	var cresta: float = float(q["hi"])
	var azar: RandomNumberGenerator = _azar_migas
	azar.seed = int(q["semilla"])
	var cuantas: int = int(MIGAS[_modo]) if int(q["n"]) > 1 else 0
	for k in cuantas:
		var f: float = azar.randfn(0.92, 0.30) if k % 3 else azar.randf_range(1.15, 1.75)
		var signo: float = 1.0 if azar.randf() < 0.5 else -1.0
		if azar.randf() * 1.75 > float(q["bi"] if signo < 0.0 else q["bd"]):
			continue                              # en los huecos casi no hay
		var c: Vector3 = p + lado * signo * f * medio + dir * azar.randf_range(-0.09, 0.09)
		var s: float = azar.randf_range(0.016, 0.036) * float(TAM[_modo])
		c.y = p.y + 0.008 + lerpf(cresta, 0.0, clampf(absf(f - 0.8) / 0.65, 0.0, 1.0)) * 0.9 + s * 0.25
		var giro: float = azar.randf() * TAU
		var a := c + Vector3(cos(giro), -0.45, sin(giro)) * s * azar.randf_range(0.8, 1.4)
		var b := c + Vector3(cos(giro + 2.1), -0.45, sin(giro + 2.1)) * s * azar.randf_range(0.8, 1.4)
		var d := c + Vector3(cos(giro + 4.2), -0.45, sin(giro + 4.2)) * s * azar.randf_range(0.8, 1.4)
		var cima := c + Vector3(azar.randf_range(-0.3, 0.3), 0.85, azar.randf_range(-0.3, 0.3)) * s
		var tono: float = azar.randf_range(1.05, 1.35)
		for v in [cima, b, a, cima, d, b, cima, a, d]:
			mv.append(v)
			muv.append(Vector2(-0.3, 1.0))          # x < 0: miga (algo más clara)
			muv2.append(Vector2(float(q["t"]), p.y))
			mc.append(Color(tono, tono, tono))
	q["migas"] = [mv, muv, muv2, mc]


func _rehacer_rastro() -> void:
	_sucio = false
	_sin_pintar = 0
	_malla.clear_surfaces()
	if _puntos.size() < 2:
		return
	var ancho: int = P_V.size()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var cortes: bool = false
	for i in range(1, _puntos.size()):
		cortes = cortes or bool(_puntos[i]["corte"])
	for i in _puntos.size():
		var q: Dictionary = _puntos[i]
		var base: int = v.size()
		v.append_array(q["v"])
		uv.append_array(q["uv"])
		uv2.append_array(q["uv2"])
		col.append_array(q["col"])
		if not cortes or i == 0 or bool(q["corte"]):
			continue
		for k in ancho - 1:
			var a: int = base - ancho + k
			var b: int = base + k
			idx.append_array(PackedInt32Array([a, b, b + 1, a, b + 1, a + 1]))
	if not cortes:
		var por_tramo: int = (ancho - 1) * 6
		while _plantilla.size() < (_puntos.size() - 1) * por_tramo:
			var base2: int = (_plantilla.size() / por_tramo + 1) * ancho
			for k in ancho - 1:
				var a2: int = base2 - ancho + k
				var b2: int = base2 + k
				_plantilla.append_array(PackedInt32Array([a2, b2, b2 + 1, a2, b2 + 1, a2 + 1]))
		idx = _plantilla.slice(0, (_puntos.size() - 1) * por_tramo)
	if idx.is_empty():
		return
	n.resize(v.size())
	n.fill(Vector3.UP)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	_malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mv := PackedVector3Array()
	var muv := PackedVector2Array()
	var muv2 := PackedVector2Array()
	var mc := PackedColorArray()
	for q in _puntos:
		var m: Array = q["migas"]
		mv.append_array(m[0])
		muv.append_array(m[1])
		muv2.append_array(m[2])
		mc.append_array(m[3])
	if mv.is_empty():
		return
	var mn := PackedVector3Array()
	mn.resize(mv.size())
	mn.fill(Vector3.UP)
	var sueltas: Array = []
	sueltas.resize(Mesh.ARRAY_MAX)
	sueltas[Mesh.ARRAY_VERTEX] = mv
	sueltas[Mesh.ARRAY_NORMAL] = mn
	sueltas[Mesh.ARRAY_TEX_UV] = muv
	sueltas[Mesh.ARRAY_TEX_UV2] = muv2
	sueltas[Mesh.ARRAY_COLOR] = mc
	_malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sueltas)


# ---------------------------------------------------------------------------------------------------------------------
#  Para las pruebas
# ---------------------------------------------------------------------------------------------------------------------

## Los terrones que se ven ahora: [{serie, p, tam, posado}]. Se leen de la cuenta propia (sin ventana el MultiMesh no guarda nada).
func terrones() -> Array:
	var res: Array = []
	for i in CUPO:
		var e: int = _estado[i]
		if e == LIBRE:
			continue
		res.append({"serie": _serie[i], "p": _p[i], "tam": _tam[i], "posado": e == POSADO})
	return res
