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
	_agua_y = _y_agua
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
		lisa.visible = false          # 8/12: la forma ya no es una caja por casilla: una sola malla continua (_montar_terraplen); la caja queda solo como referencia de posición
		var bultos: Array = []
		for k in range(0):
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
	_montar_terraplen()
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


## --- Terraplén de barro (8/12/2026, «que no se sienta un cuadrado dentro de algo»): UNA malla continua para todo el puente ---
## Contorno ondulado (ruido estable por semilla), talud blando que cae hacia el agua, y en cada extremo un abanico que sube por la orilla y se funde con la hierba (borde
## desigual, sin pared). Más una banda de espuma y agua turbia donde toca el agua, y unas piedras y juncos del pack hundidos en el borde. La cara de arriba sigue a la
## altura de siempre (y local 0 = `_y_tope`); la lógica del puzle (celdas, estados, `tendido`, colisiones) no cambia.
const PASO_TERRAPLEN: float = 0.07
const ORILLA_EXTRA: float = 1.25          ## cuánto se mete el abanico por encima de la orilla, más allá del borde de la última casilla (u)
var _agua_y: float = 0.0
var _ruido: FastNoiseLite = null
var _pts: Array = []                     ## eje del barro en planta (local XZ), prolongado a cada orilla
var _cum: Array = []
var _ext: float = 0.0
var _len_c: float = 0.0
var _mat_espuma: ShaderMaterial = null


## (s, o, h) en el punto local (x, z): s = distancia con signo al contorno (positivo dentro), o = lo que se ha pasado de la última casilla (sobre la orilla), h = altura (y local).
func _perfil(x: float, z: float) -> Vector3:
	var p := Vector2(x, z)
	var mejor: float = 1e9
	var a: float = 0.0
	for i in range(_pts.size() - 1):
		var pa: Vector2 = _pts[i]
		var ab: Vector2 = (_pts[i + 1] as Vector2) - pa
		var u: float = clampf((p - pa).dot(ab) / maxf(ab.length_squared(), 0.000001), 0.0, 1.0)
		var d: float = p.distance_to(pa + ab * u)
		if d < mejor:
			mejor = d
			a = float(_cum[i]) + u * ab.length()
	var ac: float = a - _ext
	var mas_alla: float = maxf(maxf(-ac, ac - _len_c), 0.0)
	var o: float = maxf(mas_alla - 0.5 * Terreno3D.casilla, 0.0)
	var w: float = 0.93 + 0.17 * _ruido.get_noise_2d(a * 1.7, 3.0) + 0.55 * smoothstep(0.0, 1.2, mas_alla - 0.3)
	var s: float = w - mejor + 0.2 * _ruido.get_noise_2d(x * 2.3 + 9.0, z * 2.3)
	var tope: float = -0.1 * smoothstep(0.0, 0.7, o)
	var h: float = tope - 0.62 * (1.0 - smoothstep(-0.25, 0.42, s))
	return Vector3(s, o, h)


func _montar_terraplen() -> void:
	if _centros.is_empty():
		return
	_ruido = FastNoiseLite.new()
	_ruido.seed = 12
	_ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_ruido.frequency = 1.0
	var cs: Array = []
	for c in _centros:
		cs.append(Vector2((c as Vector3).x - position.x, (c as Vector3).z - position.z))
	var d0: Vector2 = Vector2(0.0, 1.0)
	var d1: Vector2 = Vector2(0.0, 1.0)
	if cs.size() > 1:
		d0 = ((cs[1] as Vector2) - (cs[0] as Vector2)).normalized()
		d1 = ((cs[cs.size() - 1] as Vector2) - (cs[cs.size() - 2] as Vector2)).normalized()
	_ext = Terreno3D.casilla * 0.5 + ORILLA_EXTRA
	_pts = [(cs[0] as Vector2) - d0 * _ext]
	_pts.append_array(cs)
	_pts.append((cs[cs.size() - 1] as Vector2) + d1 * _ext)
	_cum = [0.0]
	for i in range(1, _pts.size()):
		_cum.append(float(_cum[i - 1]) + ((_pts[i] as Vector2) - (_pts[i - 1] as Vector2)).length())
	_len_c = float(_cum[_cum.size() - 1]) - 2.0 * _ext
	var mn := Vector2(1e9, 1e9)
	var mx := Vector2(-1e9, -1e9)
	for q in _pts:
		mn = Vector2(minf(mn.x, (q as Vector2).x), minf(mn.y, (q as Vector2).y))
		mx = Vector2(maxf(mx.x, (q as Vector2).x), maxf(mx.y, (q as Vector2).y))
	mn -= Vector2.ONE * 2.1
	mx += Vector2.ONE * 2.1
	var nx: int = int(ceil((mx.x - mn.x) / PASO_TERRAPLEN)) + 1
	var nz: int = int(ceil((mx.y - mn.y) / PASO_TERRAPLEN)) + 1
	var datos: Array = []
	datos.resize(nx * nz)
	for j in range(nz):
		for i in range(nx):
			datos[j * nx + i] = _perfil(mn.x + float(i) * PASO_TERRAPLEN, mn.y + float(j) * PASO_TERRAPLEN)
	var v_cuerpo := PackedVector3Array()
	var n_cuerpo := PackedVector3Array()
	var c_cuerpo := PackedColorArray()
	var v_esp := PackedVector3Array()
	var n_esp := PackedVector3Array()
	var c_esp := PackedColorArray()
	var y_esp: float = (_agua_y - position.y) + 0.012
	for j in range(nz):
		for i in range(nx):
			var d: Vector3 = datos[j * nx + i]
			var x: float = mn.x + float(i) * PASO_TERRAPLEN
			var z: float = mn.y + float(j) * PASO_TERRAPLEN
			var hl: float = (datos[j * nx + maxi(i - 1, 0)] as Vector3).z
			var hr: float = (datos[j * nx + mini(i + 1, nx - 1)] as Vector3).z
			var ha: float = (datos[maxi(j - 1, 0) * nx + i] as Vector3).z
			var hb: float = (datos[mini(j + 1, nz - 1) * nx + i] as Vector3).z
			var nor := Vector3(hl - hr, 2.0 * PASO_TERRAPLEN, ha - hb).normalized()
			var bf: float = smoothstep(0.0, 0.5, d.y)
			var alfa: float = lerpf(1.0, smoothstep(-0.05, 0.35, d.x), bf) * (1.0 - smoothstep(0.0, 0.6, d.y)) * smoothstep(y_esp - 0.2, y_esp - 0.04, d.z)
			var perfil: float = smoothstep(0.1, 0.55, d.x)
			v_cuerpo.append(Vector3(x, d.z, z))
			n_cuerpo.append(nor)
			c_cuerpo.append(Color(alfa, 0.0, perfil, 1.0))
			# espuma y agua turbia: una banda alrededor de la línea de agua (s ≈ 0,3), solo en los costados del río
			var nucleo: float = exp(-pow((d.x - 0.3) / 0.13, 2.0)) * (1.0 - bf)
			var turbio: float = smoothstep(-0.32, 0.3, d.x) * 0.38 * (1.0 - bf) * (1.0 - smoothstep(0.3, 0.55, d.x))
			v_esp.append(Vector3(x, y_esp, z))
			n_esp.append(Vector3.UP)
			c_esp.append(Color(clampf(maxf(nucleo * 0.75, turbio), 0.0, 1.0), nucleo, 0.0, 1.0))
	var idx_cuerpo := PackedInt32Array()
	var idx_esp := PackedInt32Array()
	for j in range(nz - 1):
		for i in range(nx - 1):
			var k00: int = j * nx + i
			var k10: int = k00 + 1
			var k01: int = k00 + nx
			var k11: int = k01 + 1
			var s_max: float = maxf(maxf((datos[k00] as Vector3).x, (datos[k10] as Vector3).x), maxf((datos[k01] as Vector3).x, (datos[k11] as Vector3).x))
			var al_max: float = maxf(maxf((c_cuerpo[k00] as Color).r, (c_cuerpo[k10] as Color).r), maxf((c_cuerpo[k01] as Color).r, (c_cuerpo[k11] as Color).r))
			if s_max > -0.3 and al_max > 0.02:
				idx_cuerpo.append_array([k00, k10, k01, k10, k11, k01])
			var a_max: float = maxf(maxf((c_esp[k00] as Color).r, (c_esp[k10] as Color).r), maxf((c_esp[k01] as Color).r, (c_esp[k11] as Color).r))
			if a_max > 0.01:
				idx_esp.append_array([k00, k10, k01, k10, k11, k01])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v_cuerpo
	arr[Mesh.ARRAY_NORMAL] = n_cuerpo
	arr[Mesh.ARRAY_COLOR] = c_cuerpo
	arr[Mesh.ARRAY_INDEX] = idx_cuerpo
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var cuerpo := MeshInstance3D.new()
	cuerpo.name = "terraplen"
	cuerpo.mesh = malla
	cuerpo.material_override = _mat
	cuerpo.custom_aabb = AABB(Vector3(mn.x, -1.0, mn.y), Vector3(mx.x - mn.x, 2.0, mx.y - mn.y))
	add_child(cuerpo)
	if not idx_esp.is_empty():
		var arr2: Array = []
		arr2.resize(Mesh.ARRAY_MAX)
		arr2[Mesh.ARRAY_VERTEX] = v_esp
		arr2[Mesh.ARRAY_NORMAL] = n_esp
		arr2[Mesh.ARRAY_COLOR] = c_esp
		arr2[Mesh.ARRAY_INDEX] = idx_esp
		var malla2 := ArrayMesh.new()
		malla2.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr2)
		var esp := MeshInstance3D.new()
		esp.name = "contacto_agua"
		esp.mesh = malla2
		_mat_espuma = Sustancias.barro(_dir_paso())
		_mat_espuma.set_shader_parameter("modo", 1.0)
		esp.material_override = _mat_espuma
		esp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		esp.custom_aabb = cuerpo.custom_aabb
		add_child(esp)
	_poner_detalles(cs)
	_poner_manchas(cs, d0, d1)


## Mancha de barro sobre la orilla en cada extremo (un Decal blando: el suelo no tiene capa de estados pintable; el mojado del juego son charcos aparte).
func _poner_manchas(cs: Array, d0: Vector2, d1: Vector2) -> void:
	var puntos: Array = [(cs[0] as Vector2) - d0 * (Terreno3D.casilla * 0.5 + 0.55), (cs[cs.size() - 1] as Vector2) + d1 * (Terreno3D.casilla * 0.5 + 0.55)]
	var k: int = 0
	for q in puntos:
		var dc := Decal.new()
		dc.name = "mancha_orilla_%d" % k
		dc.size = Vector3(3.4, 1.2, 2.5)
		dc.texture_albedo = VfxKit3D.mancha()
		dc.modulate = Color(0.2, 0.13, 0.09, 0.62)
		dc.upper_fade = 0.2
		dc.lower_fade = 0.2
		dc.position = Vector3((q as Vector2).x, -0.1, (q as Vector2).y)
		dc.rotation.y = 0.7 + float(k) * 1.9
		add_child(dc)
		k += 1


## Unas pocas piedras y juncos del pack (PiezaBosque3D) clavados en el borde del barro: a escala del modelo, hundidos en él. Sin el pack, no se pone nada.
func _poner_detalles(cs: Array) -> void:
	var dir: Vector2 = _dir_paso()
	var lat: Vector2 = Vector2(-dir.y, dir.x)
	var centro: Vector2 = Vector2.ZERO
	var lista: Array = [["roca_musgo_p", -0.55, 1.0, 0.05, 0.3], ["roca_musgo_p", 0.6, -1.0, 0.05, 1.1], ["roca_musgo_m", 1.85, 1.0, 0.1, 2.0], ["juncos_b", -1.7, -1.0, 0.06, 3.1]]
	for it in lista:
		var m: MeshInstance3D = PiezaBosque3D.crear(String(it[0]))
		if m == null:
			continue
		var t: float = float(it[1])
		var lado: float = float(it[2])
		var base: Vector2 = centro + dir * t
		var l: float = 1.9
		while l > 0.0:
			var q: Vector2 = base + lat * l * lado
			if _perfil(q.x, q.y).x > 0.15:
				break
			l -= 0.04
		var q2: Vector2 = base + lat * (l - 0.1) * lado
		var h: float = _perfil(q2.x, q2.y).z
		m.position = Vector3(q2.x, h - float(it[3]), q2.y)
		m.rotation.y = float(it[4])
		add_child(m)

func _echar_vapor() -> void:
	if _vapor != null:
		_vapor.restart()
		_vapor.emitting = true
