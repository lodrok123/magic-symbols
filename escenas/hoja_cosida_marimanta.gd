extends Node
## 01/01/2027 · LA HOJA COSIDA (MS-1145; lámina `la_hoja` de docs/conceptos/leccion_agua_marimanta): la cuarta página, premio del trabajo de campo, en una escena corta.
## Mid deja el cuaderno en la mesa del despacho; salen de él el mapa, la planta y la criatura que apuntó; el grimorio se abre, una hoja nueva entra y se cose con unas
## puntadas. Solo con `LeccionAgua.activa`: la llama `monte_sumicio_visita._entregar_con_hoja`, que ANTES ya ha dado el tintero y la página y ha guardado (cortarla no la deja a medias).
## Reloj, salto (Esc, si `saltable`) y cámara aparte como en `CeremoniaCofre3D`: la del juego no se toca y vuelve a ser la activa al acabar; no gira, solo se acerca.
## Sin `class_name`: se usa con `const HojaCosida = preload("res://escenas/hoja_cosida_marimanta.gd")`.

signal terminada
signal apuntes_guardados            ## las tres cosas han vuelto al cuaderno y sale el libro: la visita quita la frase de Marimanta

const GRUPO := "ceremonia_cofre_activa"          ## el mismo que las ceremonias de cofre: nunca dos a la vez
const T_FIN := 12.0
const T_ACERCA := 1.2                            ## s de la cámara hasta la mesa (y de Mid andando)
const T_DEJA := 1.0                              ## sale de las manos de Mid…
const T_POSADO := 1.8                            ## …y queda en la mesa
const T_SALEN: Array = [2.0, 2.9, 3.8]           ## el mapa, la planta y la criatura
const T_SUBE := 0.7
const T_VUELVEN := 5.9
const T_LIBRO := 6.4
const T_HOJA := 7.3
const T_ENCAJA := 8.4
const T_COSIDO := 9.8
const T_DESTELLO_FIN := 10.4
const T_CIERRA := 10.9
const ESCALA_LIBRO := 1.9
const LUZ := 0.72                                ## la sala baja un poco mientras dura
const PAPEL := Color(0.93, 0.85, 0.66)
const PAPEL_HOJA := Color(0.98, 0.93, 0.79)      ## la hoja nueva, más clara que las del grimorio
const TINTA := Color(0.22, 0.13, 0.06)
const ROJO_TINTA := Color(0.60, 0.15, 0.10)
const HELECHO := "res://arte/piezas/helecho.tscn"
const NIDO := "res://arte/piezas/nido.tscn"

## Dónde, respecto al mapa de la sala (local de la torre): el centro de la mesa que se encuadra y dónde se planta Mid.
const FOCO := Vector3(0.25, 0.95, -3.3)
const CUADERNO_EN := Vector3(0.48, 0.90, -3.55)   ## si no está la mesa del atrezo
const MID_EN := Vector2(1.75, -2.5)
const CAMARA_DIST := 5.5

var activa := false
var hecha := false
var saltable := false
var saltada := false
var fase := ""                                   ## "cuaderno" | "apuntes" | "libro" | "hoja" | "cosido" | "destello" | "cierra" | "fin"
var t := 0.0

var _mid: Jugador3D
var _sala: Node3D
var _cam_juego: Camera3D
var _cam: Camera3D
var _env: Environment
var _amb0 := 1.0
var _pose0 := Transform3D.IDENTITY
var _pose1 := Transform3D.IDENTITY
var _mid0 := Vector3.ZERO
var _mid_mesa := Vector3.ZERO
var _externa0 := false
var _bloqueado0 := false
var _rotulos: Array = []
var _apartada: Node3D                             ## la bandeja que deja sitio al cuaderno
var _visuales: Node3D
var _cuaderno: Node3D
var _cuaderno_pos := Vector3.ZERO
var _apuntes: Array[Node3D] = []
var _huecos: Array[Vector3] = []
var _libro: LibroCeremonia3D
var _libro_pos := Vector3.ZERO
var _eventos: Dictionary = {}
var _andando := ""
var _restaurado := false


## false si hay otra ceremonia en marcha o falta algo (entonces no toca nada).
func iniciar(p_mid: Jugador3D, p_sala: Node3D) -> bool:
	if activa or hecha or p_mid == null or p_sala == null or get_tree().get_first_node_in_group(GRUPO) != null:
		return false
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	add_to_group(GRUPO)
	_mid = p_mid
	_sala = p_sala
	_cam_juego = cam
	saltable = Flags.i().tiene(CeremoniaCofre3D.FLAG_VISTA)
	activa = true
	_visuales = Node3D.new()
	_visuales.name = "HojaVisual"
	add_child(_visuales)
	_preparar_camara()
	_preparar_mid()
	_esconder_rotulos()
	_crear_cuaderno()
	_crear_apuntes()
	_crear_libro()
	fase = "cuaderno"
	return true


func saltar() -> bool:
	if not activa or not saltable or saltada:
		return false
	saltada = true
	_finalizar()
	return true


func _input(ev: InputEvent) -> void:
	if activa and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE:
		if saltar():
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not activa:
		return
	if not is_instance_valid(_mid) or not is_instance_valid(_sala):
		_finalizar()
		return
	t += delta
	_mover_camara()
	_mover_mid()
	_mover_cuaderno()
	_mover_apuntes()
	_mover_libro()
	if t >= T_FIN:
		_finalizar()


func _finalizar() -> void:
	if hecha:
		return
	hecha = true
	activa = false
	fase = "fin"
	remove_from_group(GRUPO)
	_restaurar()
	terminada.emit()
	queue_free()


func _exit_tree() -> void:
	if activa:
		activa = false
		_restaurar()


func _restaurar() -> void:
	if _restaurado:
		return
	_restaurado = true
	if is_instance_valid(_cam_juego):
		_cam_juego.make_current()
	if _env != null:
		_env.ambient_light_energy = _amb0
	if is_instance_valid(_mid):
		_mid.global_position = _mid0
		if is_instance_valid(_mid.pj):
			_mid.pj.global_position = _mid0
			_mid.pj.terminar_ceremonia_libro()
			_mid.pj.animacion_actual = ""
			_mid.pj.jugar("idle")
		_mid.animacion_externa = _externa0
		_mid.bloquear(_bloqueado0)
	for l in _rotulos:
		if is_instance_valid(l):
			(l as Label3D).show()
	_rotulos = []
	if is_instance_valid(_apartada):
		_apartada.show()
	if is_instance_valid(_visuales):
		_visuales.queue_free()


# ---- preparación ----

func _preparar_camara() -> void:
	_env = _cam_juego.environment                 # la torre lleva su ambiente en la cámara
	if _env != null:
		_amb0 = _env.ambient_light_energy
	_pose0 = _cam_juego.global_transform
	var base: Basis = _pose0.basis.orthonormalized()
	_pose1 = Transform3D(base, _sala.to_global(FOCO) + base.z * CAMARA_DIST)
	_cam = Camera3D.new()
	_cam.name = "CamaraHoja"
	_cam.fov = _cam_juego.fov
	_cam.near = _cam_juego.near
	_cam.far = _cam_juego.far
	_cam.keep_aspect = _cam_juego.keep_aspect
	_cam.cull_mask = _cam_juego.cull_mask
	_cam.environment = _env
	_visuales.add_child(_cam)
	_cam.global_transform = _pose0
	_cam.make_current()


func _preparar_mid() -> void:
	_mid0 = _mid.global_position
	_mid_mesa = _sala.to_global(Vector3(MID_EN.x, _sala.to_local(_mid0).y, MID_EN.y))
	_externa0 = _mid.animacion_externa
	_bloqueado0 = _mid.bloqueado
	_mid.animacion_externa = true
	_mid.bloquear(true)
	if _mid.pj != null:
		_mid.pj.iniciar_ceremonia_libro()


func _esconder_rotulos() -> void:
	_rotulos = _sala.find_children("*", "Label3D", true, false).filter(func(l: Node) -> bool: return (l as Label3D).visible)
	for l in _rotulos:
		(l as Label3D).hide()


## Dónde se deja el cuaderno: encima de la mesa curva del atrezo (`Muebles/Escritorio` solo es el ancla: su malla está vacía), donde está la bandeja de
## correcciones, que se aparta mientras dura la escena.
func _sitio_en_la_mesa() -> Vector3:
	var mesa := _sala.find_child("escritorio_curvo*", true, false) as MeshInstance3D
	if mesa == null:
		return _sala.to_global(CUADERNO_EN)
	var alto: float = mesa.mesh.get_aabb().size.y * mesa.global_basis.get_scale().y
	var bandeja := _sala.find_child("correcciones*", true, false) as Node3D
	if bandeja != null and bandeja.visible:
		_apartada = bandeja
		bandeja.hide()
	return mesa.global_position + Vector3(0.48, alto + 0.03, 0.20)

## Su cuaderno de campo, abierto: el libro de tapas de cuero (`LibroCeremonia3D`) en pequeño, con lo apuntado a tinta en sus dos hojas.
func _crear_cuaderno() -> void:
	_cuaderno = Node3D.new()
	_cuaderno.name = "Cuaderno"
	_visuales.add_child(_cuaderno)
	var libreta := LibroCeremonia3D.new()
	_cuaderno.add_child(libreta)
	libreta.preparar(1)
	libreta.poner_apertura(1.0)
	libreta.scale = Vector3.ONE * 0.68
	libreta.position.y = 0.09
	libreta.rotation.x = 0.30                        # algo levantado hacia la cámara, para que se vean las hojas
	var helecho := dibujo_helecho()
	libreta.pagina.add_child(helecho)
	helecho.position.y = 0.012
	helecho.rotation.x = -PI / 2.0
	helecho.scale = Vector3.ONE * 0.52
	var st := _trazador()
	for fila in 6:
		var linea := PackedVector2Array()
		for i in 16:
			linea.append(Vector2(-0.40 + 0.021 * i, 0.22 - 0.085 * fila + 0.008 * sin(i * 2.1 + fila)))
		_trazo(st, linea, 0.014, TINTA)
	var apuntes := _malla_tinta(st)
	libreta.pagina.add_child(apuntes)
	apuntes.position = Vector3(-libreta.pagina.position.x, 0.016, 0.0)
	apuntes.rotation.x = -PI / 2.0
	_cuaderno_pos = _sitio_en_la_mesa()
	_cuaderno.global_position = _mid0 + Vector3.UP
	_cuaderno.visible = false

## Los tres apuntes: cada uno en una ficha de papel, de cara a la cámara, en fila sobre la mesa.
func _crear_apuntes() -> void:
	var sitios: Array = [Vector2(-1.22, 0.70), Vector2(0.0, 0.88), Vector2(1.22, 0.70)]
	var hacedores: Array = [_ficha_mapa, _ficha_planta, _ficha_criatura]
	var nombres: Array = ["Mapa", "Planta", "Criatura"]
	var base: Basis = _pose1.basis
	for i in 3:
		var nodo := Node3D.new()
		nodo.name = String(nombres[i])
		_visuales.add_child(nodo)
		nodo.global_basis = base
		(hacedores[i] as Callable).call(nodo)
		var en: Vector2 = sitios[i]
		var hueco: Vector3 = _sala.to_global(FOCO) + base.x * en.x + base.y * en.y + base.z * 0.7
		_apuntes.append(nodo)
		_huecos.append(hueco)
		nodo.visible = false


# ---- las fichas ----

func _plano(padre: Node3D, tam: Vector2, col: Color, z: float, prioridad := 0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = tam
	m.mesh = q
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mat.render_priority = prioridad
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position.z = z
	padre.add_child(m)
	return m


func _ficha(nodo: Node3D) -> void:
	_plano(nodo, Vector2(1.08, 0.96), TINTA, -0.006)
	_plano(nodo, Vector2(1.04, 0.92), PAPEL, 0.0)


## El mapa del libro a tinta (`PaginaMapa`) con lo que ella ha andado; si no hay nada cartografiado (pruebas con las flags puestas a mano), un croquis a tinta.
func _ficha_mapa(nodo: Node3D) -> void:
	_ficha(nodo)
	if Cartografia.desbloqueado() and Cartografia.alto() > 0 and Cartografia.porcentaje() > 0:
		_mapa_del_libro(nodo)
	else:
		var st := _trazador()
		for linea: Array in [[Vector2(-0.44, -0.20), Vector2(-0.16, -0.05), Vector2(-0.02, 0.14), Vector2(0.24, 0.16), Vector2(0.44, 0.34)],
				[Vector2(-0.44, -0.27), Vector2(-0.12, -0.11), Vector2(0.02, 0.07), Vector2(0.27, 0.09), Vector2(0.45, 0.25)]]:
			_trazo(st, PackedVector2Array(linea), 0.012, Color(0.20, 0.40, 0.55))
		for i in 11:
			var a := Vector2(-0.34 + 0.06 * i, -0.34 + 0.055 * i + 0.05 * sin(i * 1.3))
			_trazo(st, PackedVector2Array([a, a + Vector2(0.032, 0.026)]), 0.014, ROJO_TINTA)
		for c: Vector2 in [Vector2(-0.36, 0.25), Vector2(-0.22, 0.31), Vector2(-0.30, 0.13), Vector2(0.28, -0.20), Vector2(0.39, -0.11), Vector2(0.20, -0.30), Vector2(-0.05, 0.30)]:
			_elipse(st, c, Vector2(0.06, 0.05), 0.0, Color(0.45, 0.52, 0.25))
			_trazo(st, PackedVector2Array([c + Vector2(0, -0.05), c + Vector2(0, -0.09)]), 0.012, TINTA)
		_colgar(nodo, st, 0.004)
	_adornos_mapa(nodo)


func _mapa_del_libro(nodo: Node3D) -> void:
	var vista := SubViewport.new()
	vista.size = Vector2i(764, 348)
	vista.transparent_bg = true
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	nodo.add_child(vista)
	var mapa := PaginaMapa.new()
	vista.add_child(mapa)
	mapa.size = Vector2(764.0, 348.0)
	mapa._preparar_tinta()
	# Del dibujo entero, el trozo que tiene algo (sin el título ni el pie de la página).
	var lo: Rect2 = mapa._descubierto()
	var caja := Rect2(mapa._px(lo.position), Vector2.ZERO).expand(mapa._px(lo.end)).grow(10.0)
	caja = caja.intersection(Rect2(0.0, 0.0, 764.0, 320.0))
	if not caja.has_area():
		caja = Rect2(0.0, 0.0, 764.0, 320.0)
	var tam := caja.size * minf(0.96 / caja.size.x, 0.80 / caja.size.y)
	# Dos pasadas de la misma aguada: a este tamaño, una sola se quedaba pálida.
	for capa in 2:
		var hoja := _plano(nodo, tam, Color(0.72, 0.66, 0.55), 0.004 + 0.002 * capa, 1)
		var mat := hoja.material_override as StandardMaterial3D
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_texture = vista.get_texture()
		mat.uv1_scale = Vector3(caja.size.x / 764.0, caja.size.y / 348.0, 1.0)
		mat.uv1_offset = Vector3(caja.position.x / 764.0, caja.position.y / 348.0, 0.0)
		hoja.position.y = 0.03


## Lo que hace que se lea «mapa»: el doble filete, la rosa de los vientos y la cruz roja del sitio.
func _adornos_mapa(nodo: Node3D) -> void:
	var st := _trazador()
	for m: float in [0.0, 0.028]:
		var a := Vector2(-0.49 + m, -0.43 + m)
		var b := Vector2(0.49 - m, 0.43 - m)
		_trazo(st, PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y), a]), 0.008, TINTA)
	var c := Vector2(0.34, -0.27)
	for i in 4:
		var d := Vector2.from_angle(i * PI / 2.0 + PI / 2.0)
		var largo: float = 0.13 if i == 0 else 0.09
		for v: Vector2 in [c + d * largo, c + d.orthogonal() * 0.022, c - d.orthogonal() * 0.022]:
			st.set_color(ROJO_TINTA if i == 0 else TINTA)
			st.add_vertex(Vector3(v.x, v.y, 0.0))
	var x := Vector2(-0.22, -0.24)
	_trazo(st, PackedVector2Array([x + Vector2(-0.05, -0.05), x + Vector2(0.05, 0.05)]), 0.024, ROJO_TINTA)
	_trazo(st, PackedVector2Array([x + Vector2(-0.05, 0.05), x + Vector2(0.05, -0.05)]), 0.024, ROJO_TINTA)
	for i in 5:
		var p := x + Vector2(0.09 + 0.075 * i, 0.02 + 0.035 * i)
		_trazo(st, PackedVector2Array([p, p + Vector2(0.04, 0.019)]), 0.014, ROJO_TINTA)
	_colgar(nodo, st, 0.012)

## La pieza del bosque, entera y a escala uniforme, delante de su ficha.
func _pieza(nodo: Node3D, ruta: String, ancho: float, inclina: float, alto: float) -> void:
	var soporte := Node3D.new()
	nodo.add_child(soporte)
	var pieza := (load(ruta) as PackedScene).instantiate() as Node3D
	soporte.add_child(pieza)
	var caja := AABB()
	var primero := true
	for m in pieza.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var c: AABB = (soporte.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
		caja = c if primero else caja.merge(c)
		primero = false
	var k: float = ancho / maxf(caja.size.x, 0.001)
	pieza.position = -caja.get_center()
	var giro := Node3D.new()
	nodo.add_child(giro)
	giro.position = Vector3(0.0, alto, 0.36)
	giro.rotation.x = inclina
	giro.scale = Vector3.ONE * k
	soporte.reparent(giro, false)


func _ficha_planta(nodo: Node3D) -> void:
	_ficha(nodo)
	_pieza(nodo, HELECHO, 0.86, 0.30, 0.0)


func _ficha_criatura(nodo: Node3D) -> void:
	_ficha(nodo)
	_pieza(nodo, NIDO, 0.78, 0.85, -0.04)

# ---- dibujo a tinta (planos de color) ----

static func _trazador() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


## En coordenadas (x a la derecha, y hacia arriba) del plano de la ficha.
static func _trazo(st: SurfaceTool, pts: PackedVector2Array, ancho: float, col: Color, ancho_fin := -1.0) -> void:
	var fin: float = ancho if ancho_fin < 0.0 else ancho_fin
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var d: Vector2 = (b - a).normalized()
		var wa: float = lerpf(ancho, fin, float(i) / maxf(pts.size() - 1, 1)) * 0.5
		var wb: float = lerpf(ancho, fin, float(i + 1) / maxf(pts.size() - 1, 1)) * 0.5
		var na := Vector2(-d.y, d.x) * wa
		var nb := Vector2(-d.y, d.x) * wb
		for v: Vector2 in [a + na, a - na, b + nb, b + nb, a - na, b - nb]:
			st.set_color(col)
			st.add_vertex(Vector3(v.x, v.y, 0.0))


static func _elipse(st: SurfaceTool, c: Vector2, r: Vector2, giro: float, col: Color) -> void:
	for i in 14:
		var a: float = TAU * i / 14.0
		var b: float = TAU * (i + 1) / 14.0
		for v: Vector2 in [c, c + Vector2(cos(a) * r.x, sin(a) * r.y).rotated(giro), c + Vector2(cos(b) * r.x, sin(b) * r.y).rotated(giro)]:
			st.set_color(col)
			st.add_vertex(Vector3(v.x, v.y, 0.0))


static func _malla_tinta(st: SurfaceTool) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true              # sin esto la tinta salía lavada
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.render_priority = 2
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _colgar(padre: Node3D, st: SurfaceTool, z: float) -> void:
	var m := _malla_tinta(st)
	m.position.z = z
	padre.add_child(m)


## El helecho de la hoja nueva, a pluma: la fronda curvada con la punta enroscada, las pinas a los dos lados (menguando hacia arriba), cada una festoneada de
## lóbulos redondos, y dos renglones de notas. En una caja de 1 × 1 centrada, y hacia arriba.
static func dibujo_helecho() -> MeshInstance3D:
	var st := _trazador()
	var raquis := PackedVector2Array()
	for i in 13:
		var f: float = i / 12.0
		raquis.append(Vector2(-0.09 + 0.22 * f * f, -0.31 + 0.68 * f))
	var verde := Color(0.36, 0.46, 0.18)
	for i in range(2, 12):
		var en: Vector2 = raquis[i]
		var dir: Vector2 = (raquis[i + 1] - raquis[i - 1]).normalized()
		var largo: float = 0.31 * sin(lerpf(0.35, 1.0, float(11 - i) / 9.0) * PI * 0.5)
		for lado: float in [-1.0, 1.0]:
			var nervio := PackedVector2Array()
			for s in 6:
				var u: float = s / 5.0
				nervio.append(en + Vector2.from_angle(dir.angle() + lado * (1.35 - 0.55 * u)) * largo * u)
			_trazo(st, nervio, 0.010, TINTA, 0.004)
			for s in range(1, 6):
				var d: Vector2 = (nervio[s] - nervio[s - 1]).normalized()
				var gordo: float = 0.030 * lerpf(1.0, 0.45, s / 5.0)
				var medio: Vector2 = nervio[s - 1].lerp(nervio[s], 0.5)
				for cara: float in [-1.0, 1.0]:
					var c: Vector2 = medio + d.orthogonal() * cara * gordo * 0.55
					var ang: float = d.angle() + cara * 0.5
					_elipse(st, c, Vector2(gordo, gordo * 0.62), ang, TINTA)
					_elipse(st, c, Vector2(gordo * 0.76, gordo * 0.40), ang, verde)
	_trazo(st, raquis, 0.026, TINTA, 0.012)
	var rizo := PackedVector2Array([raquis[12]])
	var centro: Vector2 = raquis[12] + Vector2(0.045, 0.010)
	for s in range(1, 20):
		var u: float = s / 19.0
		rizo.append(centro + Vector2.from_angle(PI + 0.22 - u * TAU * 1.25) * lerpf(0.046, 0.010, u))
	_trazo(st, rizo, 0.014, TINTA, 0.007)
	for k in 2:
		var renglon := PackedVector2Array()
		for i in 30:
			renglon.append(Vector2(-0.30 + 0.019 * i - 0.03 * k, -0.40 - 0.055 * k + 0.009 * sin(i * 2.3 + k * 2.0)))
		_trazo(st, renglon, 0.009, TINTA.lerp(PAPEL, 0.2))
	return _malla_tinta(st)

# ---- el libro ----

func _crear_libro() -> void:
	_libro = GrimorioArticulado3D.new()
	_libro.name = "Libro"
	_visuales.add_child(_libro)
	_libro.preparar(Equipo3D.nivel_grimorio)
	var base: Basis = _pose1.basis
	_libro_pos = _sala.to_global(FOCO) + base.y * 0.34 + base.z * 1.7
	_libro.global_position = _libro_pos
	_libro.global_basis = base * Basis(Vector3.RIGHT, PI * 0.40)
	_libro.scale = Vector3.ONE * ESCALA_LIBRO
	_libro.hoja_nueva(dibujo_helecho(), PAPEL_HOJA, TINTA)
	_libro.visible = false


# ---- el paso a paso ----

func _evento(id: String, cuando: float) -> bool:
	if t < cuando or _eventos.has(id):
		return false
	_eventos[id] = true
	return true


func _mover_camara() -> void:
	var k: float = smoothstep(0.0, T_ACERCA, t) * (1.0 - smoothstep(T_CIERRA, T_FIN - 0.05, t))
	_cam.global_transform = _pose0.interpolate_with(_pose1, k)
	if _env != null:
		_env.ambient_light_energy = _amb0 * lerpf(1.0, LUZ, k)


func _mover_mid() -> void:
	var ida: float = smoothstep(0.0, T_ACERCA, t)
	var vuelta: float = smoothstep(T_CIERRA, T_FIN - 0.1, t)
	var pos: Vector3 = _mid0.lerp(_mid_mesa, ida).lerp(_mid0, vuelta)
	_mid.global_position = pos
	var andando: bool = (t < T_ACERCA and _mid0.distance_to(_mid_mesa) > 0.25) or (t > T_CIERRA and vuelta < 0.98 and _mid0.distance_to(_mid_mesa) > 0.25)
	var clip: String = "walk" if andando else "idle"
	var hacia: Vector3 = _mid0 - _mid_mesa if t > T_CIERRA else (_mid_mesa - _mid0 if andando else _cuaderno_pos - pos)
	hacia.y = 0.0
	if hacia.length() > 0.05:
		_mid.mirar_hacia(hacia)
	if _mid.pj != null:
		_mid.pj.global_position = pos
		if clip != _andando:
			_andando = clip
			_mid.pj.animacion_actual = ""
			_mid.pj.jugar(clip)


func _mover_cuaderno() -> void:
	if t < T_DEJA:
		return
	var k: float = smoothstep(T_DEJA, T_POSADO, t)
	var desde: Vector3 = _mid_mesa + Vector3.UP * 1.0
	_cuaderno.visible = true
	_cuaderno.global_position = desde.lerp(_cuaderno_pos, k) + Vector3.UP * sin(k * PI) * 0.25
	_cuaderno.scale = Vector3.ONE * lerpf(0.5, 1.0, k)
	if _evento("posa", T_POSADO):
		Sfx.play(_sala, "libro_cierra")


func _mover_apuntes() -> void:
	if t >= float(T_SALEN[0]) and fase == "cuaderno":
		fase = "apuntes"
	for i in _apuntes.size():
		var nodo: Node3D = _apuntes[i]
		var sale: float = float(T_SALEN[i])
		var k: float = smoothstep(sale, sale + T_SUBE, t) * (1.0 - smoothstep(T_VUELVEN + 0.08 * i, T_VUELVEN + 0.45 + 0.08 * i, t))
		nodo.visible = k > 0.01
		if not nodo.visible:
			continue
		var desde: Vector3 = _cuaderno_pos + Vector3.UP * 0.1
		nodo.global_position = desde.lerp(_huecos[i], k) + Vector3.UP * sin(k * PI) * 0.25
		nodo.scale = Vector3.ONE * maxf(k, 0.01)
		if _evento("sale%d" % i, sale):
			Sfx.play(_sala, "logro_brillo")


func _mover_libro() -> void:
	if t < T_LIBRO:
		return
	if _evento("libro", T_LIBRO):
		fase = "libro"
		apuntes_guardados.emit()
		Sfx.play(_sala, "libro_abre")
	var entra: float = smoothstep(T_LIBRO, T_LIBRO + 0.35, t)
	var abre: float = smoothstep(T_LIBRO + 0.15, T_HOJA, t)
	var cierra: float = smoothstep(T_CIERRA, T_FIN - 0.25, t)
	_libro.visible = t < T_FIN - 0.1
	_libro.poner_apertura(abre * (1.0 - cierra))
	var cinto: Vector3 = _mid.pj.punto_ceremonia_libro() if _mid.pj != null else _mid0 + Vector3.UP
	_libro.global_position = _libro_pos.lerp(cinto, smoothstep(T_CIERRA + 0.25, T_FIN - 0.15, t))
	_libro.scale = Vector3.ONE * lerpf(ESCALA_LIBRO * lerpf(0.4, 1.0, entra), 0.25, smoothstep(T_CIERRA + 0.25, T_FIN - 0.15, t))
	if t >= T_HOJA:
		if _evento("hoja", T_HOJA):
			fase = "hoja"
		_libro.poner_hoja(smoothstep(T_HOJA, T_ENCAJA, t))
		_libro.coser(clampf((t - T_ENCAJA) / (T_COSIDO - T_ENCAJA), 0.0, 1.0))
	if _evento("cosido", T_ENCAJA):
		fase = "cosido"
		Sfx.play(_sala, "libro_abre")
	if t >= T_COSIDO:
		if _evento("destello", T_COSIDO):
			fase = "destello"
			Sfx.play(_sala, "logro_acierto")
		_libro.destello(clampf((t - T_COSIDO) / (T_DESTELLO_FIN - T_COSIDO), 0.0, 1.0), Color(1.0, 0.84, 0.48))
	if _evento("cierra", T_CIERRA):
		fase = "cierra"
		Sfx.play(_sala, "libro_cierra")
