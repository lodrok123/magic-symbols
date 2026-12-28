class_name TapaderaViva3D
extends Node

## 27/12/2026 · LO QUE SE MUEVE Y SE VE DE LA TAPADERA DEL GOBLIN (Pablo: «haz una ronda de pulido al escudo tapadera»). Hija de la `PiezaFuego3D` «goblin_tapadera» (con el modelo
## de Blender o con las primitivas): pone los materiales del metal (`tapadera_metal.gdshader`: el calor nace en el centro y el relieve se sigue leyendo) y del trapo, mueve el trapo
## con un péndulo (cuelga hacia abajo, se retrasa, en el suelo queda tendido) y hace vibrar el disco, con un destello, cuando para un golpe. Todo es visual.
##
## Qué es cada malla lo dice su nombre (contrato del modelo): `metal_tapa`, `metal_hierro`, `metal_asa`, `int_metal`, `int_seco`, `int_trapo`. Color de vértice rojo del trapo = cuánto se mueve.

const SHADER_METAL: Shader = preload("res://presentacion/vfx/shaders/tapadera_metal.gdshader")
const SHADER_TRAPO: Shader = preload("res://presentacion/vfx/shaders/tapadera_trapo.gdshader")
const RADIO: float = 0.285
const BRILLO_FRIO: float = 0.14
const BRILLO_FRIO_TEXTURA: float = 0.14     ## con el modelo: el mínimo para que en la cueva no salga negra; con más, la emisión aplana el relieve (28/12)
## 28/12: [metal, rugosidad, modelado] por clase de malla, para que la luz modele la chapa martillada y el brillo se mueva al girar.
const ACABADO: Dictionary = {"cobre": [0.18, 0.34, 1.0], "asa": [0.30, 0.34, 0.8], "hierro": [0.30, 0.44, 0.8], "dentro": [0.12, 0.62, 0.5]}
const COBRE: Color = Color(1.12, 1.02, 0.96)     ## aclara el cobre pintado: sin el brillo dibujado quedaba rojo ladrillo

## Péndulo del trapo.
const MUELLE: float = 70.0
const FRENO: float = 5.5
const DESVIO_MAX: float = 1.25        ## rad desde la vertical
## Golpe parado.
const T_GOLPE: float = 0.32           ## s que vibra
const HZ_GOLPE: float = 21.0
const GIRO_GOLPE: float = 0.10        ## rad
const RETROCESO: float = 0.016        ## u del disco (antes de la escala del brazo)

var pieza: Node3D = null
var metales: Array[ShaderMaterial] = []
var trapos: Array[ShaderMaterial] = []
var coste_us: float = 0.0             ## µs del último fotograma (pruebas)
var golpes: int = 0                   ## golpes parados que ha enseñado (pruebas)
var _calor: float = 0.0
var _enfria: float = 0.0
var _chamusco: float = 0.0
var _golpe_t: float = -1.0
var _golpe_en: Vector2 = Vector2.ZERO
var _golpe_eje: Vector3 = Vector3.RIGHT
var _nudo: Vector3 = Vector3.ZERO
var _reposo: Vector3 = Vector3.DOWN
var _largo: float = 0.0
var _punta: Vector3 = Vector3.ZERO    ## en el mundo
var _vel: Vector3 = Vector3.ZERO
var _colgando: bool = false
var _suelo_y: float = -100000.0
var _fuera: Vector3 = Vector3.RIGHT   ## hacia dónde está tendido el trapo en el suelo (sigue al nudo con retraso)


## La clase de una malla por su nombre: "trapo", "seco", "asa", "hierro" o "cobre".
static func clase(m: MeshInstance3D) -> String:
	var n: String = String(m.name).trim_prefix("@")
	if n.begins_with("int_trapo"):
		return "trapo"
	if m.has_meta("sin_calor") or n.begins_with("int_seco"):
		return "seco"
	if n.begins_with("metal_asa") or n.begins_with("int_hebilla"):
		return "asa"
	if n.begins_with("metal_hierro") or n.begins_with("int_remache") or n.begins_with("int_herraje"):
		return "hierro"
	return "cobre"


func montar(p_pieza: Node3D) -> void:
	pieza = p_pieza
	metales.clear()
	trapos.clear()
	var mallas: Array = pieza.find_children("*", "MeshInstance3D", true, false)
	var asa: ImageTexture = _mascara_asa(mallas)
	var puntos_nudo := Vector3.ZERO
	var puntos_punta := Vector3.ZERO
	var n_nudo: int = 0
	var n_punta: int = 0
	for nodo in mallas:
		var m: MeshInstance3D = nodo as MeshInstance3D
		if m.mesh == null:
			continue
		var c: String = clase(m)
		if c == "seco":
			continue
		var t: Transform3D = _al_disco(m)
		for s in range(m.mesh.get_surface_count()):
			var base: StandardMaterial3D = m.get_active_material(s) as StandardMaterial3D
			var mat := ShaderMaterial.new()
			mat.shader = SHADER_TRAPO if c == "trapo" else SHADER_METAL
			mat.set_shader_parameter("al_disco", t)
			if base != null:
				mat.set_shader_parameter("color_base", base.albedo_color)
				if base.albedo_texture != null:
					mat.set_shader_parameter("textura", base.albedo_texture)
					mat.set_shader_parameter("con_textura", 1.0)
					if c == "trapo":
						mat.set_shader_parameter("brillo_frio", 0.2)
				mat.set_shader_parameter("color_vertice", 1.0 if base.vertex_color_use_as_albedo and c != "trapo" else 0.0)
			if c == "trapo":
				mat.set_shader_parameter("de_disco", t.affine_inverse())
				trapos.append(mat)
			else:
				mat.set_shader_parameter("al_disco_n", t.basis.inverse().transposed())
				if base != null:
					mat.set_shader_parameter("metalico", base.metallic)
					mat.set_shader_parameter("rugosidad", base.roughness)
					if base.normal_enabled and base.normal_texture != null:
						mat.set_shader_parameter("textura_normal", base.normal_texture)
						mat.set_shader_parameter("fuerza_normal", base.normal_scale)
				_tonos(mat, m, c)
				if c == "cobre" and asa != null and not String(m.name).begins_with("int_"):
					mat.set_shader_parameter("sombra_asa", asa)
				metales.append(mat)
			m.set_surface_override_material(s, mat)
		if m.material_override != null:
			m.material_override = null if m.mesh.get_surface_count() > 1 else m.get_surface_override_material(0)
		if c == "trapo":
			m.set_meta("sin_capa", true)          # la capa de mojado no sabe doblarse con él
			m.custom_aabb = m.mesh.get_aabb().grow(0.6)
			for s in range(m.mesh.get_surface_count()):
				var arr: Array = m.mesh.surface_get_arrays(s)
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				if arr[Mesh.ARRAY_COLOR] == null:
					continue
				var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]
				for i in v.size():
					if col[i].r <= 0.08:
						puntos_nudo += t * v[i]
						n_nudo += 1
					elif col[i].r >= 0.7:
						puntos_punta += t * v[i]
						n_punta += 1
	if n_nudo > 0 and n_punta > 0:
		_nudo = puntos_nudo / n_nudo
		var d: Vector3 = puntos_punta / n_punta - _nudo
		_largo = maxf(d.length(), 0.05)
		_reposo = d / _largo
		for mat in trapos:
			mat.set_shader_parameter("nudo", _nudo)
			mat.set_shader_parameter("reposo", _reposo)
	poner_calor(_calor)


static var _mascaras: Dictionary = {}     ## malla del asa -> su huella vista de frente (se hace una vez)


## La huella del asa sobre el disco (64×64 sobre su diámetro), ensanchada: con ella el plato oscurece justo alrededor del asa, tenga la forma que tenga.
func _mascara_asa(mallas: Array) -> ImageTexture:
	const N: int = 64
	for nodo in mallas:
		var m: MeshInstance3D = nodo as MeshInstance3D
		if m.mesh == null or clase(m) != "asa" or String(m.name).begins_with("int_") or String(m.name).contains("pie"):
			continue
		if _mascaras.has(m.mesh):
			return _mascaras[m.mesh]
		var t: Transform3D = _al_disco(m)
		var caras: PackedVector3Array = m.mesh.get_faces()
		var huella := PackedByteArray()
		huella.resize(N * N)
		for i in range(0, caras.size(), 3):
			var a: Vector3 = t * caras[i]
			var b: Vector3 = t * caras[i + 1]
			var c: Vector3 = t * caras[i + 2]
			var pasos: int = clampi(int(maxf(a.distance_to(b), a.distance_to(c)) / (RADIO * 2.0 / N)) + 1, 1, 24)
			for u in pasos + 1:
				for v in pasos + 1 - u:
					var p: Vector3 = a + (b - a) * (float(u) / pasos) + (c - a) * (float(v) / pasos)
					var x: int = int((p.x / (RADIO * 2.0) + 0.5) * N)
					var y: int = int((p.y / (RADIO * 2.0) + 0.5) * N)
					for dx in range(-3, 4):
						for dy in range(-3, 4):
							if dx * dx + dy * dy <= 10 and x + dx >= 0 and x + dx < N and y + dy >= 0 and y + dy < N:
								huella[(y + dy) * N + x + dx] = 255
		var img := Image.create_from_data(N, N, false, Image.FORMAT_L8, huella)
		img.resize(N / 2, N / 2, Image.INTERPOLATE_BILINEAR)
		var tex := ImageTexture.create_from_image(img)
		_mascaras[m.mesh] = tex
		return tex
	return null


func _tonos(mat: ShaderMaterial, m: MeshInstance3D, c: String) -> void:
	var n: String = String(m.name)
	var retraso: float = 0.0
	var potencia: float = 1.0
	if n.contains("reborde"):
		retraso = 0.16
		potencia = 0.85
	elif n.contains("cerco"):
		retraso = 0.30
		potencia = 0.55
	if c == "asa":            # latón: más amarillo
		retraso = 0.22
		potencia = 1.05
		mat.set_shader_parameter("tono_tibio", Color(0.42, 0.10, 0.0))
		mat.set_shader_parameter("tono_rojo", Color(0.88, 0.30, 0.01))
		mat.set_shader_parameter("tono_vivo", Color(1.0, 0.60, 0.07))
	elif c == "hierro":       # hierro: rojo oscuro siempre, para que la chapa se recorte contra el cobre
		retraso = 0.20
		potencia = 0.30
		mat.set_shader_parameter("tono_tibio", Color(0.22, 0.01, 0.0))
		mat.set_shader_parameter("tono_rojo", Color(0.50, 0.02, 0.01))
		mat.set_shader_parameter("tono_vivo", Color(0.60, 0.05, 0.02))
	elif n.begins_with("int_"):
		retraso = maxf(retraso, 0.14)
		potencia = 0.6
	mat.set_shader_parameter("retraso", retraso)
	mat.set_shader_parameter("potencia", potencia)
	var con_textura: bool = mat.get_shader_parameter("con_textura") != null and float(mat.get_shader_parameter("con_textura")) > 0.5
	mat.set_shader_parameter("brillo_frio", BRILLO_FRIO_TEXTURA if con_textura else BRILLO_FRIO)
	if con_textura:
		var acabado: Array = ACABADO["dentro" if n.begins_with("int_") else c]
		mat.set_shader_parameter("metalico", acabado[0])
		mat.set_shader_parameter("rugosidad", acabado[1])
		mat.set_shader_parameter("modelado", acabado[2])
		if c == "cobre" and not n.begins_with("int_"):
			mat.set_shader_parameter("color_base", COBRE)


func _al_disco(m: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var x: Node = m
	while x != null and x != pieza:
		if x is Node3D:
			t = (x as Node3D).transform * t
		x = x.get_parent()
	return t


func poner_calor(f: float) -> void:
	var d: float = f - _calor
	_calor = f
	# Calentándose o enfriándose: cambia poco a poco, al ritmo del propio calor (un apagón de golpe lo deja en frío sin más).
	if d > 0.0005:
		_enfria = maxf(0.0, _enfria - d * 6.0)
	elif d < -0.0005:
		_enfria = minf(1.0, _enfria - d * 7.0)
	if f <= 0.001:
		_enfria = 0.0
	_chamusco = maxf(_chamusco, f)
	for mat in metales:
		mat.set_shader_parameter("calor", f)
		mat.set_shader_parameter("enfria", _enfria)
	for mat in trapos:
		mat.set_shader_parameter("calor", f)
		mat.set_shader_parameter("chamusco", _chamusco)


func enfriando() -> float:
	return _enfria


## El suelo bajo ella (altura en el mundo), o -100000 si la lleva en el brazo.
func poner_suelo(y: float) -> void:
	_suelo_y = y
	for mat in trapos:
		mat.set_shader_parameter("suelo_y", y)


## Ha parado un golpe en `en` (xy del disco): vibra corto y amortiguado, y destella ahí.
func golpe(en: Vector2) -> void:
	golpes += 1
	_golpe_t = 0.0
	_golpe_en = en
	var r := Vector2(-en.y, en.x)
	_golpe_eje = Vector3(r.x, r.y, 0.0).normalized() if r.length() > 0.01 else Vector3.RIGHT
	_vel += Vector3(randf_range(-0.9, 0.9), 0.7, randf_range(-0.9, 0.9))


## Para antes de cambiarla de sitio: sin vibración a medias.
func quieta() -> void:
	if _golpe_t >= 0.0:
		_golpe_t = -1.0
		pieza.transform = Transform3D.IDENTITY
		_destello(1.0, 0.0)
	_colgando = false


func vibrando() -> bool:
	return _golpe_t >= 0.0


func _destello(edad: float, fuerza: float) -> void:
	for mat in metales:
		mat.set_shader_parameter("golpe", Vector4(_golpe_en.x, _golpe_en.y, edad, fuerza))


func _process(delta: float) -> void:
	if pieza == null or not pieza.is_inside_tree():
		return
	var t0: int = Time.get_ticks_usec()
	if _golpe_t >= 0.0:
		_golpe_t += delta
		var k: float = _golpe_t / T_GOLPE
		if k >= 1.0:
			quieta()
			_colgando = true
		else:
			var a: float = (1.0 - k) * (1.0 - k) * cos(TAU * HZ_GOLPE * _golpe_t)
			pieza.transform = Transform3D(Basis(_golpe_eje, GIRO_GOLPE * a), Vector3(0.0, 0.0, -RETROCESO * a))
			_destello(k, 1.0)
	if _largo > 0.0:
		_pendulo(minf(delta, 1.0 / 30.0))
	coste_us = float(Time.get_ticks_usec() - t0)


func _pendulo(delta: float) -> void:
	var W: Transform3D = pieza.global_transform
	var escala: float = maxf(W.basis.get_scale().x, 0.001)
	var nudo: Vector3 = W * _nudo
	var largo: float = _largo * escala
	if not _colgando or _punta.distance_to(nudo) > largo * 4.0:
		_colgando = true
		_punta = nudo + Vector3.DOWN * largo
		_vel = Vector3.ZERO
	_vel += (nudo + Vector3.DOWN * largo - _punta) * MUELLE * delta
	_vel *= exp(-FRENO * delta)
	_punta += _vel * delta
	var dir: Vector3 = _punta - nudo
	dir = dir.normalized() if dir.length() > 0.001 else Vector3.DOWN
	var desvio: float = Vector3.DOWN.angle_to(dir)
	if desvio > DESVIO_MAX:
		dir = Vector3.DOWN.slerp(dir, DESVIO_MAX / desvio)
	_punta = nudo + dir * largo
	# Al espacio del disco. Lo que iría hacia dentro del disco se abre hacia fuera: tumbado, el trapo queda tendido alrededor.
	var Bi: Basis = W.basis.orthonormalized().inverse()
	var d: Vector3 = Bi * dir
	var fuera := Vector3(_nudo.x, _nudo.y, 0.0).normalized()
	if d.z < 0.0:
		d = Vector3(d.x, d.y, 0.0) + fuera * (-d.z)
	d = (d + fuera * 0.28).normalized()
	var eje: Vector3 = _reposo.cross(d)
	var angulo: float = _reposo.angle_to(d)
	if eje.length() < 0.001:
		eje = Vector3.BACK
	var tendido: float = 0.0
	if _suelo_y > -99999.0:
		tendido = smoothstep(0.80, 0.985, (W.basis.z / escala).y) * (1.0 - smoothstep(0.10, 0.22, W.origin.y - _suelo_y))
	angulo *= 1.0 - tendido            # tendido, la forma la pone el suelo y no el péndulo
	# Hacia fuera del disco por donde está el nudo; lo sigue con retraso, así que si la tapadera baila lo lleva a rastras.
	var hacia: Vector3 = (nudo - W.origin) * Vector3(1.0, 0.0, 1.0)
	if hacia.length() > 0.01:
		hacia = hacia.normalized()
		_fuera = hacia if tendido < 0.02 else _fuera.slerp(hacia, 1.0 - exp(-6.0 * delta)).normalized()
	for mat in trapos:
		mat.set_shader_parameter("eje", eje.normalized())
		mat.set_shader_parameter("angulo", angulo)
		mat.set_shader_parameter("tendido", tendido)
		mat.set_shader_parameter("fuera", _fuera)


## Hacia dónde cuelga ahora el trapo, en el mundo (pruebas).
func dir_trapo() -> Vector3:
	if _largo <= 0.0 or pieza == null:
		return Vector3.ZERO
	return (_punta - pieza.global_transform * _nudo).normalized()
