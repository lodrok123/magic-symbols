class_name TapaderaSuelo3D
extends Node3D

## 27/12/2026 · LA TAPADERA CAÍDA (Pablo: «haz que el metal se caliente y lo suelte»). Cuando quema, `Escudo3D` le pasa aquí SU MISMA malla, al mismo tamaño: salta en arco a una
## casilla pisable, bota y queda tumbada, al rojo. No es un cuerpo ni un área: no tapa el paso ni para proyectiles. Los hechizos la alcanzan por su casilla (grupo
## `HechizoVivo.GRUPO_TOCABLE`): el haz de fuego sostenido la mantiene caliente (`calentar`) y el agua la enfría con una nube de vapor (`on_spell_hit`, o el suelo mojado bajo ella).
## Se enfría con los tiempos de `Escudo3D`. Muerto su goblin, se desvanece.

static var T_VUELO: float = 0.42           ## s del salto
static var ARCO: float = 0.55              ## u que sube sobre la recta
static var T_BOTE: float = 0.22
static var BOTE: float = 0.12              ## u del bote al caer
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
	# Lo más bajo de la malla en su eje Z (tumbada de cara arriba, ese eje es la vertical): así se apoya sin hundirse ni flotar.
	var fondo: float = 0.0
	for mi in pieza.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi as MeshInstance3D
		if m.mesh != null and not String(m.name).begins_with("int_"):     # 27/12: mango y correa se hunden bajo el disco
			fondo = minf(fondo, (Escudo3D._transform_hasta(m, pieza) * m.mesh.get_aabb()).position.z)
	var c: Vector2i = Terreno3D.celda_de(sitio)
	var suelo: float = Terreno3D.y_superficie(sitio) if Terreno3D.perfil_relieve.is_valid() else Terreno3D.y_pies(c)
	_hasta = Vector3(sitio.x, suelo - fondo * _escala + 0.012, sitio.z)
	_giro_desde = desde.basis.orthonormalized().get_rotation_quaternion()
	_giro_hasta = Quaternion(Vector3.UP, atan2(sitio.x - desde.origin.x, sitio.z - desde.origin.z)) * Quaternion(Vector3.RIGHT, -PI * 0.5)
	_colocar()
	pieza.poner_calor(calor)


func en_vuelo() -> bool:
	return _t < T_VUELO + T_BOTE


## La está recogiendo: `k` 0..1 del sitio en el suelo a `destino` (el del escudo en el brazo).
func subir(k: float, destino: Transform3D) -> void:
	if not _subiendo:
		if _cae_t <= 0.0:
			_reposo = global_transform
		_subiendo = true
		_cae_t = 0.0
	global_transform = _reposo.interpolate_with(destino, smoothstep(0.0, 1.0, k))


## Le han cortado el gesto: si iba por el aire, cae a su sitio.
func soltar() -> void:
	if not _subiendo:
		return
	_subiendo = false
	_cae_de = global_transform
	_cae_t = T_VUELVE_AL_SUELO


func _colocar() -> void:
	var k: float = clampf(_t / maxf(T_VUELO, 0.01), 0.0, 1.0)
	var pos: Vector3 = _desde.lerp(_hasta, k)
	var giro: Quaternion = _giro_desde.slerp(_giro_hasta, k)
	if k < 1.0:
		pos.y += ARCO * 4.0 * k * (1.0 - k)
		giro = giro * Quaternion(Vector3.UP, TAU * k)                  # da una vuelta en el aire
	elif _t < T_VUELO + T_BOTE:
		var b: float = (_t - T_VUELO) / maxf(T_BOTE, 0.01)
		pos.y += BOTE * sin(PI * b)
		giro = Quaternion(Vector3.RIGHT, deg_to_rad(14.0) * sin(PI * b)) * giro
	global_transform = Transform3D(Basis(giro) * Basis.from_scale(Vector3.ONE * _escala), pos)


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
	if en_vuelo():
		_t += delta
		_colocar()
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
