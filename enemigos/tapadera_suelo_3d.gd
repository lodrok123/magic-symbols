class_name TapaderaSuelo3D
extends Node3D

## 27/12/2026 · LA TAPADERA CAÍDA (Pablo: «haz que el metal se caliente y lo suelte»). Cuando quema, `Escudo3D` le pasa aquí SU MISMA malla, al mismo tamaño: salta a una
## casilla pisable como una tapa de olla (vueltas, golpe de canto, dos botes y el baile de moneda hasta quedarse quieta) y queda tumbada, al rojo. No es un cuerpo ni un área: no tapa el paso ni para proyectiles. Los hechizos la alcanzan por su casilla (grupo
## `HechizoVivo.GRUPO_TOCABLE`): el haz de fuego sostenido la mantiene caliente (`calentar`) y el agua la enfría con una nube de vapor (`on_spell_hit`, o el suelo mojado bajo ella).
## Se enfría con los tiempos de `Escudo3D`. Muerto su goblin, se desvanece.

## La caída (27/12, pulido): vuelo dando una vuelta, golpe de canto, dos botes y el baile. Las REGLAS solo miran `en_vuelo` (vuelo + botes, 0,64 s como antes); el baile es solo visual.
static var T_VUELO: float = 0.36           ## s hasta el primer golpe
static var ARCO: float = 0.55              ## u que sube sobre la recta
static var T_BOTE: float = 0.28            ## s de los dos botes (T_BOTE_1 + el resto)
const T_BOTE_1: float = 0.20
static var BOTE: float = 0.13              ## u del primer bote
static var T_BAILE: float = 0.62           ## s del baile de moneda
const CANTO: Array = [48.0, -26.0, 17.0]   ## grados inclinada en el golpe, en el primer bote y al empezar a bailar
const BAILE_HZ: Vector2 = Vector2(3.2, 11.0)   ## vueltas por segundo del baile, al empezar y al acabar
static var T_DESVANECE: float = 1.2
static var T_VUELVE_AL_SUELO: float = 0.2  ## s en caer otra vez si le cortan el gesto con ella a medio subir

var calor: float = 0.0
var escudo: Escudo3D = null
var pieza: PiezaFuego3D = null
var _combate: Combate3D = null
var _t: float = 0.0
var _t_sin_calor: float = 0.0
var _fuera_t: float = 0.0
var _desde: Vector3 = Vector3.ZERO
var _hasta: Vector3 = Vector3.ZERO
var _giro_desde: Quaternion = Quaternion.IDENTITY
var _giro_hasta: Quaternion = Quaternion.IDENTITY
var _escala: float = 1.0
var _reposo: Transform3D = Transform3D.IDENTITY     ## donde quedó tumbada
var _subiendo: bool = false
var _cae_de: Transform3D = Transform3D.IDENTITY
var _cae_t: float = 0.0                             ## s que le quedan de volver al suelo
var _final: Transform3D = Transform3D.IDENTITY      ## tumbada y quieta
var _suelo_y: float = 0.0
var _apoyos: PackedVector3Array = PackedVector3Array()   ## el contorno de la malla (sin el agarre ni el trapo): para que no atraviese el suelo
var _eje: Vector3 = Vector3.RIGHT                   ## sobre el que da la vuelta y se inclina (horizontal, de través)
var _tics: int = 0
var _ultimo_tic: float = 0.0


func _ready() -> void:
	add_to_group(HechizoVivo.GRUPO_TOCABLE)


## `desde` = la transformación que llevaba en el brazo; `sitio` = el punto del suelo donde cae.
func lanzar(p_escudo: Escudo3D, p_pieza: PiezaFuego3D, desde: Transform3D, sitio: Vector3, p_calor: float) -> void:
	escudo = p_escudo
	_combate = p_escudo.combate
	pieza = p_pieza
	calor = p_calor
	add_child(pieza)
	pieza.transform = Transform3D.IDENTITY
	_escala = desde.basis.get_scale().x
	_desde = desde.origin
	_apoyos = apoyos(pieza)
	var c: Vector2i = Terreno3D.celda_de(sitio)
	_suelo_y = Terreno3D.y_superficie(sitio) if Terreno3D.perfil_relieve.is_valid() else Terreno3D.y_pies(c)
	_giro_desde = desde.basis.orthonormalized().get_rotation_quaternion()
	var rumbo: float = atan2(sitio.x - desde.origin.x, sitio.z - desde.origin.z)
	_giro_hasta = Quaternion(Vector3.UP, rumbo) * Quaternion(Vector3.RIGHT, -PI * 0.5)
	_eje = Vector3(cos(rumbo), 0.0, -sin(rumbo))
	# Tumbada de cara arriba se apoya en lo más bajo de su contorno: sin hundirse ni flotar.
	_hasta = Vector3(sitio.x, _suelo_y - _mas_bajo(Basis(_giro_hasta) * Basis.from_scale(Vector3.ONE * _escala)) + 0.012, sitio.z)
	_final = Transform3D(Basis(_giro_hasta) * Basis.from_scale(Vector3.ONE * _escala), _hasta)
	if pieza.viva != null:
		pieza.viva.quieta()
		pieza.viva.poner_suelo(_suelo_y)
	_colocar()
	pieza.poner_calor(calor)


## El contorno de una tapadera, en su espacio: el vértice más saliente en cada una de muchas direcciones, de las mallas de metal (el agarre interior se hunde bajo el disco y el trapo es blando).
static func apoyos(p: Node3D) -> PackedVector3Array:
	var vertices := PackedVector3Array()
	for mi in p.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi as MeshInstance3D
		if m.mesh == null or String(m.name).trim_prefix("@").begins_with("int_"):
			continue
		var t: Transform3D = Escudo3D._transform_hasta(m, p)
		t = p.transform.affine_inverse() * t
		for s in range(m.mesh.get_surface_count()):
			for v in (m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				vertices.append(t * v)
	var salida := PackedVector3Array()
	var elegidos: Dictionary = {}
	for i in 98:
		# 98 direcciones repartidas por la esfera (espiral áurea).
		var y: float = 1.0 - 2.0 * (i + 0.5) / 98.0
		var r: float = sqrt(1.0 - y * y)
		var d := Vector3(cos(i * 2.39996) * r, y, sin(i * 2.39996) * r)
		var mejor: int = -1
		var tope: float = -INF
		for k in vertices.size():
			var v: float = vertices[k].dot(d)
			if v > tope:
				tope = v
				mejor = k
		if mejor >= 0 and not elegidos.has(mejor):
			elegidos[mejor] = true
			salida.append(vertices[mejor])
	return salida


## Cuánto baja del origen el contorno con esa orientación y escala (negativo).
func _mas_bajo(base: Basis) -> float:
	var y: float = 0.0
	for p in _apoyos:
		y = minf(y, base.x.y * p.x + base.y.y * p.y + base.z.y * p.z)
	return y


## El punto más bajo que tiene ahora, sobre el suelo (pruebas).
func holgura() -> float:
	return global_position.y + _mas_bajo(global_transform.basis) - _suelo_y


func en_vuelo() -> bool:
	return _t < T_VUELO + T_BOTE


## ¿Sigue bailando? (solo visual).
func bailando() -> bool:
	return not _subiendo and _t < T_VUELO + T_BOTE + T_BAILE


## Donde queda tumbada.
func sitio_reposo() -> Vector3:
	return _final.origin


## La está recogiendo: `k` 0..1 del sitio en el suelo a `destino` (el del escudo en el brazo). Sube abombándose por delante y por fuera del goblin, para no cruzarle la pierna,
## y sin meterse en el suelo mientras se endereza.
func subir(k: float, destino: Transform3D) -> void:
	if not _subiendo:
		if _cae_t <= 0.0:
			_reposo = global_transform
		_subiendo = true
		_cae_t = 0.0
		_t = maxf(_t, T_VUELO + T_BOTE + T_BAILE)
		Sfx.play_en(self, "tapadera_coge", global_position)
	var s: float = smoothstep(0.0, 1.0, k)
	var t: Transform3D = _reposo.interpolate_with(destino, s)
	if _combate != null and is_instance_valid(_combate) and _combate.pj != null and is_instance_valid(_combate.pj):
		var g: Basis = _combate.pj.global_transform.basis.orthonormalized()
		t.origin += (g.z * 0.13 + g.x * 0.09) * sin(PI * s)
	t.origin.y += maxf(0.0, _suelo_y + 0.004 - (t.origin.y + _mas_bajo(t.basis))) * (1.0 - smoothstep(0.8, 1.0, k))
	global_transform = t
	if pieza != null and is_instance_valid(pieza) and pieza.viva != null and k > 0.6:
		pieza.viva.poner_suelo(-100000.0)


## Le han cortado el gesto: si iba por el aire, cae a su sitio.
func soltar() -> void:
	if not _subiendo:
		return
	_subiendo = false
	_cae_de = global_transform
	_reposo = _final
	_cae_t = T_VUELVE_AL_SUELO
	if pieza != null and is_instance_valid(pieza) and pieza.viva != null:
		pieza.viva.poner_suelo(_suelo_y)


func _colocar() -> void:
	var t_salto: float = T_VUELO + T_BOTE
	var escala := Basis.from_scale(Vector3.ONE * _escala)
	var giro: Quaternion
	var pos: Vector3 = _hasta
	var alto: float = 0.0
	var atras: Vector3 = _desde - _hasta
	atras.y = 0.0
	if _t < T_VUELO:
		# Sale dando vueltas y llega de canto.
		var k: float = clampf(_t / maxf(T_VUELO, 0.01), 0.0, 1.0)
		var canto: Quaternion = Quaternion(_eje, deg_to_rad(float(CANTO[0]))) * _giro_hasta
		giro = Quaternion(_eje, TAU * k) * _giro_desde.slerp(canto, k)
		var fin: Vector3 = _hasta + atras * 0.20
		pos = _desde.lerp(fin, k)
		pos.y = lerpf(_desde.y, _suelo_y, k * k) + ARCO * 4.0 * k * (1.0 - k)
	elif _t < t_salto:
		var primero: bool = _t < T_VUELO + T_BOTE_1
		var b: float = (_t - T_VUELO) / T_BOTE_1 if primero else (_t - T_VUELO - T_BOTE_1) / maxf(T_BOTE - T_BOTE_1, 0.01)
		var de: float = float(CANTO[0] if primero else CANTO[1])
		var a: float = float(CANTO[1] if primero else CANTO[2])
		giro = Quaternion(_eje, deg_to_rad(lerpf(de, a, smoothstep(0.0, 1.0, b)))) * _giro_hasta
		alto = (BOTE if primero else BOTE * 0.34) * sin(PI * b)
		pos = _hasta + atras * 0.20 * (1.0 - clampf((_t - T_VUELO) / maxf(T_BOTE, 0.01), 0.0, 1.0))
	else:
		# Como una moneda: la inclinación da vueltas cada vez más deprisa y más plana.
		var tau: float = minf(_t - t_salto, T_BAILE)
		var u: float = tau / maxf(T_BAILE, 0.01)
		var fase: float = TAU * (BAILE_HZ.x * tau + (BAILE_HZ.y - BAILE_HZ.x) * tau * tau / (2.0 * maxf(T_BAILE, 0.01)))
		var inclina: float = deg_to_rad(float(CANTO[2])) * pow(1.0 - u, 1.3)
		giro = Quaternion(_eje.rotated(Vector3.UP, fase), inclina) * _giro_hasta
	var base: Basis = Basis(giro) * escala
	var apoyado: float = _suelo_y - _mas_bajo(base)
	if _t < T_VUELO:
		pos.y = maxf(pos.y, apoyado + 0.006)
	elif _t < T_VUELO + T_BOTE + T_BAILE:
		pos.y = apoyado + 0.012 + alto                # el canto siempre sobre el suelo, nunca dentro
	global_transform = Transform3D(base, pos)


## El golpe de tapa, los botes y el repiqueteo del baile, según lo que se acaba de pasar de `antes` a `_t`.
func _sonar(antes: float) -> void:
	if antes < T_VUELO and _t >= T_VUELO:
		Sfx.play_en(self, "tapadera_golpe", global_position)
	if antes < T_VUELO + T_BOTE_1 and _t >= T_VUELO + T_BOTE_1:
		Sfx.play_en(self, "tapadera_bote", global_position)
	var t_salto: float = T_VUELO + T_BOTE
	if antes < t_salto and _t >= t_salto:
		Sfx.play_en(self, "tapadera_bote", global_position, 1.18, -5.0)
	elif _t > t_salto and _t <= t_salto + T_BAILE + 0.05:
		var tau: float = minf(_t - t_salto, T_BAILE)
		var vueltas: float = BAILE_HZ.x * tau + (BAILE_HZ.y - BAILE_HZ.x) * tau * tau / (2.0 * maxf(T_BAILE, 0.01))
		var n: int = int(vueltas * 2.0)                  # un toque por cada media vuelta
		if n > _tics and _t - _ultimo_tic > 0.075:
			_tics = n
			_ultimo_tic = _t
			var u: float = tau / maxf(T_BAILE, 0.01)
			Sfx.play_en(self, "tapadera_tic", global_position, lerpf(0.94, 1.22, u), lerpf(0.0, -9.0, u))


## El haz sostenido de fuego sobre su casilla: la mantiene caliente.
func calentar(segundos: float, elemento: String) -> void:
	if elemento != "fuego" or en_vuelo():
		return
	_t_sin_calor = 0.0
	_poner(calor + segundos / maxf(Escudo3D.T_AL_ROJO, 0.01))


func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	var h: Hechizo = hechizo if hechizo != null else (Hechizo.construir(rune_data, {}) if rune_data != null else null)
	if h != null and (h.elemento == "agua" or h.elemento == "hielo"):
		enfriar_de_golpe()


func enfriar_de_golpe() -> void:
	if calor <= 0.05:
		_poner(0.0)
		return
	_poner(0.0)
	var mundo: Node3D = get_parent() as Node3D
	if mundo != null:
		VfxReaccion3D.vapor(mundo, global_position + Vector3.UP * 0.1, 1.0)
	Sfx.play_en(self, "siseo_apagado", global_position)
	if Terreno3D.estados != null:
		Terreno3D.estados.poner(Terreno3D.celda_de(global_position), EstadosSuelo3D.VAPOR, true)


func _poner(v: float) -> void:
	calor = clampf(v, 0.0, 1.0)
	if pieza != null and is_instance_valid(pieza):
		pieza.poner_calor(calor)
	if escudo != null and is_instance_valid(escudo):
		escudo.calor = calor


func _physics_process(delta: float) -> void:
	if _subiendo and (_combate == null or not is_instance_valid(_combate) or _combate.muerto):
		soltar()                                     # muerto a medio gesto: que no se desvanezca en el aire
	if _cae_t > 0.0:
		_cae_t = maxf(0.0, _cae_t - delta)
		var k: float = 1.0 - _cae_t / maxf(T_VUELVE_AL_SUELO, 0.01)
		global_transform = _cae_de.interpolate_with(_reposo, k * k)
	if _combate == null or not is_instance_valid(_combate) or _combate.muerto or escudo == null or not is_instance_valid(escudo):
		_desvanecer(delta)
		return
	if _t < T_VUELO + T_BOTE + T_BAILE and not _subiendo:
		var antes: float = _t
		var volaba: bool = en_vuelo()
		_t += delta
		_colocar()
		_sonar(antes)
		if volaba:
			return
	_t_sin_calor += delta
	if calor > 0.05:
		var c: Vector2i = Terreno3D.celda_de(global_position)
		if (Terreno3D.estados != null and Terreno3D.estados.tiene(c, EstadosSuelo3D.MOJADA)) or Terreno3D.es_agua(c):
			enfriar_de_golpe()
			return
	if calor > 0.0 and _t_sin_calor > Escudo3D.ESPERA_ENFRIAR:
		_poner(calor - delta / maxf(Escudo3D.T_ENFRIA, 0.01))


func _desvanecer(delta: float) -> void:
	if _fuera_t <= 0.0:
		remove_from_group(HechizoVivo.GRUPO_TOCABLE)
		if pieza != null and is_instance_valid(pieza):
			pieza.poner_calor(0.0)
	_fuera_t += delta
	if pieza != null and is_instance_valid(pieza):
		for g in pieza.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).transparency = clampf(_fuera_t / T_DESVANECE, 0.0, 1.0)
	if _fuera_t >= T_DESVANECE:
		if escudo != null and is_instance_valid(escudo):
			escudo._entero = null
			escudo._suelo = null
		queue_free()
