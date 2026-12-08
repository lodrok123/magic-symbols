class_name PuenteBarro3D
extends Area3D

## PUENTE DE BARRO (8/12/2026, lámina 4 de fuego del bosque de Pablo, puzle 12 «el paso de barro»: «moldea el paso y cuécelo con fuego para endurecerlo»).
## `; pieza <id> puente <x> <y> celdas=… estilo=barro`. Misma interfaz que las losas y las raíces (`preparar`, `tender`, `tender_ya`, `tendido`, señales
## `losa_lista` y `completo`), así que Puzle3D lo conecta igual: cada casilla que se cuece pasa a ser puente «b» y se pisa.
## Tres estados, en orden:
##   · CRUDO: una lengua de barro blando y deforme sobre el agua (o el foso). No se pisa.
##   · MOLDEADO: un golpe de TIERRA lo aplana en un paso liso con su borde. Sigue blando: no se pisa.
##   · COCIDO: un golpe de FUEGO al barro moldeado lo cuece: terracota con grietas y un poco de vapor; ya se pisa (`tendido`).
## Fuego al barro sin moldear: chisporrotea y suelta vapor, pero no lo cuece (se agrieta deforme y vuelve a ablandarse). Agua al moldeado sin cocer: lo
## vuelve a ablandar (CRUDO). Colores: marrón del barro; cocido, terracota (rojo-naranja apagado, nunca amarillo).

signal losa_lista(celda: Vector2i)
signal completo
signal moldeado

enum EstadoBarro { CRUDO, MOLDEADO, COCIDO }

const T_MOLDEAR: float = 0.5
const T_COCER: float = 1.2
const ALTO: float = 0.32
const COLOR_CRUDO: Color = Color(0.36, 0.25, 0.16)
const COLOR_MOLDEADO: Color = Color(0.45, 0.32, 0.2)
const COLOR_COCIDO: Color = Color(0.58, 0.3, 0.2)

var tendido: bool = false
var empieza_crudo: bool = false   ## 8/12: true = lengua deforme que antes hay que moldear con tierra (el diseño primero); false = paso liso y blando, solo fuego
var estado: EstadoBarro = EstadoBarro.CRUDO
var _huellas: Array = []
var _celdas: Array = []
var _centros: Array = []
var _y_tope: float = 0.0
var _tramos: Array = []          ## {lisa: MeshInstance3D, bultos: Array[MeshInstance3D]}
var _mat: ShaderMaterial = null            ## 8/12: barro procedural (Sustancias.barro, arro.gdshader): estado 0 crudo, 1 moldeado, 2 cocido
var _mat_huella: ShaderMaterial = null
var _t: float = -1.0             ## > 0 mientras dura una transición
var _hacia: int = -1
var _vapor: CPUParticles3D = null


func preparar(celdas: Array, centros: Array, y_tope: float, _y_agua: float, _fx: Vfx3D = null, _color: Color = Color.WHITE, _dir_txt: String = "") -> void:
	_celdas = celdas
	_centros = centros
	_y_tope = y_tope
	if _centros.is_empty():
		return
	var suma := Vector3.ZERO
	for c in _centros:
		suma += c as Vector3
	position = Vector3(suma.x / _centros.size(), _y_tope, suma.z / _centros.size())
	_montar()


func _montar() -> void:
	monitoring = false
	monitorable = true
	collision_mask = 0
	collision_layer = Lanzador3D.CAPA_REACTIVO
	_mat = Sustancias.barro(_dir_paso())
	_mat.set_shader_parameter("origen_mundo", global_position if is_inside_tree() else position)
	_mat.set_shader_parameter("estado", 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in range(_centros.size()):
		var p: Vector3 = (_centros[i] as Vector3) - position
		p.y = 0.0
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(Terreno3D.casilla * 0.9, 1.2, Terreno3D.casilla * 0.9)
		forma.shape = caja
		forma.position = p + Vector3(0.0, 0.4, 0.0)
		add_child(forma)
		var lisa := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(Terreno3D.casilla * 0.86, ALTO, Terreno3D.casilla * 0.86)
		if i + 1 < _centros.size():
			var sig: Vector3 = (_centros[i + 1] as Vector3) - (_centros[i] as Vector3)
			bm.size += Vector3(absf(sig.x), 0.0, absf(sig.z)) * 0.16 / maxf(Terreno3D.casilla, 0.01) * Terreno3D.casilla   # se solapa con el tramo siguiente: sin raja
		lisa.mesh = bm
		lisa.material_override = _mat
		lisa.position = p + Vector3(0.0, -ALTO * 0.5, 0.0)
		lisa.scale = Vector3(1.0, 0.35, 1.0)
		add_child(lisa)
		var bultos: Array = []
		for k in range(5):
			var b := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = rng.randf_range(0.35, 0.6)
			sm.height = sm.radius * rng.randf_range(0.8, 1.3)
			b.mesh = sm
			b.material_override = _mat
			b.position = p + Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.15, 0.12), rng.randf_range(-0.6, 0.6))
			add_child(b)
			bultos.append(b)
		_tramos.append({"lisa": lisa, "bultos": bultos})
	# 8/12 (playtest de Pablo: «no he conseguido hacer el puente»): como en la lámina, el barro YA cruza el río como un paso liso y blando (brillo de mojado y
	# unas huellas hundidas: se ve que es camino pero que no aguanta). Solo falta cocerlo con FUEGO. Moldear con tierra queda para un barro deforme
	# (`empieza_crudo`), que esta plantilla ya no usa.
	if not empieza_crudo:
		estado = EstadoBarro.MOLDEADO
		_desde_estado = EstadoBarro.CRUDO
		_poner(EstadoBarro.MOLDEADO, 1.0)
		_poner_huellas()
	_vapor = CPUParticles3D.new()
	_vapor.emitting = false
	_vapor.one_shot = true
	_vapor.explosiveness = 0.6
	_vapor.amount = 30
	_vapor.lifetime = 1.4
	_vapor.direction = Vector3.UP
	_vapor.spread = 25.0
	_vapor.initial_velocity_min = 0.5
	_vapor.initial_velocity_max = 1.2
	_vapor.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_vapor.emission_box_extents = Vector3(Terreno3D.casilla * 0.5 * maxf(_centros.size(), 1), 0.1, Terreno3D.casilla * 0.4)
	var sm2 := SphereMesh.new()
	sm2.radius = 0.2
	sm2.height = 0.4
	var mv := StandardMaterial3D.new()
	mv.albedo_color = Color(0.95, 0.95, 0.92, 0.4)
	mv.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mv.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm2.material = mv
	_vapor.mesh = sm2
	_vapor.position = Vector3(0.0, 0.2, 0.0)
	add_child(_vapor)


## --- Contrato con los hechizos ---

func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if rune_data == null or _t > 0.0 or estado == EstadoBarro.COCIDO:
		return
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	if Materia.calienta(m):
		_echar_vapor()
		if estado == EstadoBarro.MOLDEADO:
			_empezar(EstadoBarro.COCIDO, T_COCER)
	elif (Materia.empuja(m) or Materia.es_solido(m)) and not Materia.riega(m):    # 8/12: el agua también empuja (0,5) y entraba aquí sin hacer nada: ahora llega a la rama de regar
		if estado == EstadoBarro.CRUDO:
			_empezar(EstadoBarro.MOLDEADO, T_MOLDEAR)
	elif Materia.riega(m) and estado == EstadoBarro.MOLDEADO:
		_empezar(EstadoBarro.CRUDO, T_MOLDEAR)


func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	if rune_data == null or estado == EstadoBarro.COCIDO:
		return false
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	return Materia.calienta(m) or ((Materia.empuja(m) or Materia.es_solido(m)) and not Materia.riega(m) and estado == EstadoBarro.CRUDO) or (Materia.riega(m) and estado == EstadoBarro.MOLDEADO)


func carried_element() -> RuneData:
	return null


func nivel_altura() -> int:
	return 0


func punto_activacion() -> Vector3:
	return global_position


## --- La interfaz de los puentes (Puzle3D: acción `tender`, condición `tendido`) ---

func tender(_desde: Vector3 = Vector3.INF) -> void:
	if estado != EstadoBarro.COCIDO and _t <= 0.0:
		_empezar(EstadoBarro.COCIDO, T_COCER)


func tender_ya() -> void:
	_t = -1.0
	_poner(EstadoBarro.COCIDO, 1.0)
	_terminar_coccion()


func _empezar(a: EstadoBarro, dura: float) -> void:
	_hacia = a
	_t = dura
	_dura = dura
	_desde_estado = estado
	set_process(true)


var _dura: float = 1.0
var _desde_estado: int = EstadoBarro.CRUDO


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	if _t <= 0.0:
		set_process(false)
		return
	_t -= delta
	var k: float = clampf(1.0 - _t / _dura, 0.0, 1.0)
	_poner(_hacia, k)
	if _t <= 0.0:
		estado = _hacia as EstadoBarro
		set_process(false)
		if estado == EstadoBarro.MOLDEADO:
			moldeado.emit()
		elif estado == EstadoBarro.COCIDO:
			_terminar_coccion()


## Interpola el aspecto hacia `a` (k de 0 a 1).
func _poner(a: int, k: float) -> void:
	var liso: bool = a != EstadoBarro.CRUDO
	for tr in _tramos:
		var lisa: MeshInstance3D = tr["lisa"]
		var sy: float = lerpf(0.35, 1.0, k) if liso and _desde_estado == EstadoBarro.CRUDO else (lerpf(1.0, 0.35, k) if not liso else 1.0)
		lisa.scale = Vector3(1.0, sy, 1.0)
		for b in tr["bultos"]:
			var s: float = lerpf(1.0, 0.0, k) if liso and _desde_estado == EstadoBarro.CRUDO else (lerpf(0.0, 1.0, k) if not liso else 0.0)
			(b as Node3D).scale = Vector3.ONE * maxf(s, 0.001)
			(b as Node3D).visible = s > 0.01
	var e: float = 0.0
	var calor: float = 0.0
	match a:
		EstadoBarro.CRUDO:
			e = lerpf(1.0, 0.0, k)
		EstadoBarro.MOLDEADO:
			e = lerpf(0.0, 1.0, k)
		EstadoBarro.COCIDO:
			e = lerpf(1.0, 2.0, k)
			calor = sin(k * PI)                                     # brilla al rojo mientras se cuece y se apaga
	_poner_aspecto(e, calor)


## Pone el aspecto del barro: e = 0 crudo, 1 moldeado, 2 cocido (el shader mezcla entre medias); calor = brillo de horno de las grietas.
func _poner_aspecto(e: float, calor: float) -> void:
	for h in _huellas:
		(h as Node3D).visible = e > 0.5          # el barro crudo es una lengua deforme: sin huellas (se ven al alisarlo)
	for m in [_mat, _mat_huella]:
		if m != null:
			(m as ShaderMaterial).set_shader_parameter("estado", e)
			(m as ShaderMaterial).set_shader_parameter("calor", calor)


## Dirección del paso en XZ (de la primera a la última casilla): las estrías del alisado van en ese sentido.
func _dir_paso() -> Vector2:
	if _centros.size() >= 2:
		var d: Vector3 = (_centros[_centros.size() - 1] as Vector3) - (_centros[0] as Vector3)
		var v := Vector2(d.x, d.z)
		if v.length() > 0.01:
			return v.normalized()
	return Vector2(0.0, 1.0)


## Huellas hundidas en el barro blando (dos pares en el primer tramo): dicen «esto se pisa… y se hunde». Al cocerse se quedan marcadas, más claras.
func _poner_huellas() -> void:
	if _tramos.is_empty():
		return
	_mat_huella = Sustancias.barro(_dir_paso())
	_mat_huella.set_shader_parameter("huella", 1.0)
	_mat_huella.set_shader_parameter("origen_mundo", _mat.get_shader_parameter("origen_mundo"))
	_mat_huella.set_shader_parameter("estado", float(_mat.get_shader_parameter("estado")))
	var mh: ShaderMaterial = _mat_huella
	var lisa: MeshInstance3D = (_tramos[0] as Dictionary)["lisa"]
	var pasos: Array = [Vector3(-0.28, 0.0, 0.45), Vector3(0.22, 0.0, 0.05), Vector3(-0.24, 0.0, -0.4)]
	for q in pasos:
		var h := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.12
		cm.bottom_radius = 0.12
		cm.height = 0.02
		h.mesh = cm
		h.material_override = mh
		h.scale = Vector3(1.0, 1.0, 1.9)
		h.position = lisa.position + q + Vector3(0.0, ALTO * 0.5 + 0.004, 0.0)
		add_child(h)
		_huellas.append(h)
		# borde levantado de barro alrededor de la huella (hundida de verdad: el fondo más húmedo y brillante, el borde del barro de siempre)
		var rim := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.115
		tm.outer_radius = 0.16
		tm.rings = 24
		tm.ring_segments = 8
		rim.mesh = tm
		rim.material_override = _mat
		rim.scale = Vector3(1.0, 0.7, 1.9)
		rim.position = lisa.position + q + Vector3(0.0, ALTO * 0.5 + 0.003, 0.0)
		add_child(rim)
		_huellas.append(rim)


func _terminar_coccion() -> void:
	estado = EstadoBarro.COCIDO
	_poner_aspecto(2.0, 0.0)           # las grietas de secado y la terracota las pone el shader (arro.gdshader)
	_echar_vapor()
	if tendido:
		return
	tendido = true
	for c in _celdas:
		losa_lista.emit(c as Vector2i)
	completo.emit()


func _echar_vapor() -> void:
	if _vapor != null:
		_vapor.restart()
		_vapor.emitting = true
