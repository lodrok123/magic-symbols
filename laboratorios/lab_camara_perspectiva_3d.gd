extends "res://presentacion/prueba_test2.gd"
## Laboratorio de cámara EN PERSPECTIVA (4/12/2026). Compara en caliente, dentro del mismo nivel, la cámara actual con dos POC.
## Diseño: docs/ANALISIS_CAMARA_2026-12-04.md («Corrección de Pablo» y «Dos POC»). No toca ningún archivo del juego: hereda de la maqueta
## y solo sobrescribe `_colocar_camara`, la entrada y `_process`.
##
## MODOS (Ins los cicla):
##   ORTO  la cámara de siempre. Todo va por `super`; solo se restaura lo que A y B cambian.
##   A     persecución elevada (estilo Mario). El ratón CAPTURADO gira la cámara (yaw) y regula a qué distancia cae el punto apuntado.
##         La cámara mira a P = pies + adelante · d_apunte; la jugadora queda abajo en pantalla y el centro de la pantalla es P.
##   B     perspectiva elevada con giro fijo (estilo 3D World). Mira al foco de siempre; Z/C giran de 90° en 90°; ratón libre.
##
## TECLAS (F7, F8 y F9 NO sirven: F7 alterna el diorama y cambia de pigmento a la jugadora, F8 es VfxEstado y «detener» del editor,
## F9 HORNEA el nivel a disco; F10 es la capa de agua, F11 invoca un elemental y F12 es el PlayLog):
##   Ins = modo · Supr = preajuste · Fin = cielo/niebla · Tab = cambiar de escena (bosque ↔ cueva)
##   A: ratón = yaw y distancia del punto · rueda = distancia de la cámara · Esc suelta el cursor, clic lo recaptura · Z/C no hacen nada
##   B: Z/C = giro de 90° · rueda = distancia · ratón libre
## Ratón en A: el cursor se suelta solo con el libro (o el inventario) abierto y se recaptura al cerrarlo.
##
## APUNTADO EN A: con el ratón capturado Godot da un `get_mouse_position()` que NO tiene por qué ser el centro de la ventana, así que un ayudante
## con prioridad de proceso alta (corre DESPUÉS del lanzador cada fotograma) llama a `Lanzador3D._actualizar_puntero(centro)` mientras
## `modo_lanzar`. Así la dirección del hechizo es «hacia donde mira la cámara» y `en_punto` / `posicion` caen en P. No se toca lanzador_3d.gd.

const PRUEBAS: Array[String] = [
	"res://laboratorios/LabCamaraPerspectiva3D.tscn",
	"res://laboratorios/LabCamaraPerspectivaCueva3D.tscn"]
enum Modo { ORTO, A, B }
## [nombre, fov (°), elevación sobre la horizontal (°), distancia (u)]
const PRESETS_A: Array = [["A1", 55.0, 40.0, 10.0], ["A2", 50.0, 50.0, 12.0], ["A3", 60.0, 32.0, 8.0]]
const PRESETS_B: Array = [["B1", 40.0, 50.0, 18.0], ["B2", 30.0, 55.0, 24.0], ["B3", 50.0, 45.0, 14.0]]
const DIST_A: Vector2 = Vector2(6.0, 18.0)
const DIST_B: Vector2 = Vector2(8.0, 35.0)
const SENS_YAW: float = 0.15                 ## °/px del ratón horizontal
const SENS_APUNTE: float = 0.012             ## u de d_apunte por px del ratón vertical
const APUNTE_DEFECTO: float = 2.0            ## casillas
const APUNTE_MIN: float = 1.0                ## casillas
const APUNTE_MAX: float = 3.0                ## casillas
const MARGEN_PANTALLA: float = 0.8          ## los pies de la jugadora no pasan de esta fracción de la mitad de la pantalla (hacia abajo)
const RAPIDEZ_YAW: float = 14.0
const RAPIDEZ_POS: float = 20.0
const ALTURA_CABEZA: float = 1.6
const HOLGURA_PARED: float = 0.3

## Se recuerdan al cambiar de escena con Tab (las variables estáticas sobreviven al `change_scene`).
static var g_modo: int = Modo.ORTO
static var g_preset: int = 0
static var g_cielo: bool = false

@export var indice_escena: int = 0

var cp_modo: int = Modo.ORTO
var cp_preset: int = 0
var cp_fov: float = 55.0
var cp_elev: float = 40.0
var cp_dist: float = 10.0
var cp_apunte: float = APUNTE_DEFECTO * 2.3   ## u (en A)
var cp_cielo: bool = false

var _yaw_vista: float = 0.0
var _pies_suave := Vector3.ZERO
var _fraccion_pared: float = 1.0
var _raton_liberado: bool = false
var _punto_mira := Vector3.ZERO              ## P: adonde mira la cámara en A
var _cp_lanz: Lanzador3D = null
var _capa_cp: CanvasLayer
var _hud_cp: Label
var _cp_reticula: Control
var _cp_disco: MeshInstance3D
var _entorno_orig: Dictionary = {}
var _cp_ayudante: Node


class Ayudante extends Node:
	var llamar: Callable
	func _process(_delta: float) -> void:
		llamar.call()


func _ready() -> void:
	super._ready()
	_cp_lanz = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	_capa_cp = CanvasLayer.new()
	_capa_cp.name = "HudCamaraPerspectiva"
	_capa_cp.layer = 45
	add_child(_capa_cp)
	_hud_cp = Label.new()
	_hud_cp.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_hud_cp.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hud_cp.position = Vector2(-16, 10)
	_hud_cp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hud_cp.add_theme_font_size_override("font_size", 15)
	_hud_cp.add_theme_color_override("font_shadow_color", Color.BLACK)
	_hud_cp.add_theme_constant_override("shadow_offset_x", 2)
	_hud_cp.add_theme_constant_override("shadow_offset_y", 2)
	_hud_cp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa_cp.add_child(_hud_cp)
	_cp_reticula = Control.new()
	_cp_reticula.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cp_reticula.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cp_reticula.draw.connect(_dibujar_reticula)
	_capa_cp.add_child(_cp_reticula)
	_cp_disco = MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.4
	cil.bottom_radius = 0.4
	cil.height = 0.02
	cil.radial_segments = 24
	_cp_disco.mesh = cil
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.85, 0.3, 0.35)
	_cp_disco.material_override = mat
	_cp_disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cp_disco.visible = false
	add_child(_cp_disco)
	_cp_ayudante = Ayudante.new()
	_cp_ayudante.process_priority = 1000
	_cp_ayudante.llamar = _apuntar_al_centro
	add_child(_cp_ayudante)
	cp_cielo = g_cielo
	fijar_modo(g_modo, g_preset)


## Las capturas y las pruebas hacen `Engine.set_meta("lab_sin_raton", true)`: así no capturan el ratón del escritorio.
func _sin_captura() -> bool:
	return Engine.has_meta("lab_sin_raton")


func _exit_tree() -> void:
	super._exit_tree()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## --- Modos y preajustes ---

func fijar_modo(nuevo: int, nuevo_preset: int = 0) -> void:
	cp_modo = nuevo
	cp_preset = nuevo_preset
	g_modo = cp_modo
	g_preset = cp_preset
	_giro_cam = 0.0
	_yaw_vista = 0.0
	_fraccion_pared = 1.0
	_raton_liberado = false
	_camara_salto = true
	if _jugador != null:
		_pies_suave = _jugador.position
	if cp_modo == Modo.ORTO:
		_camara.projection = Camera3D.PROJECTION_ORTHOGONAL
		_camara.size = _tam_camara
		_zoom_vista = -1.0
	else:
		var lista: Array = PRESETS_A if cp_modo == Modo.A else PRESETS_B
		var p: Array = lista[cp_preset % lista.size()]
		cp_fov = p[1]
		cp_elev = p[2]
		cp_dist = p[3]
		_camara.projection = Camera3D.PROJECTION_PERSPECTIVE
		_camara.fov = cp_fov
		cp_apunte = clampf(APUNTE_DEFECTO * Terreno3D.casilla, APUNTE_MIN * Terreno3D.casilla, _apunte_maximo())
	_camara.near = 0.1
	_camara.far = 300.0
	_aplicar_cielo(cp_cielo and cp_modo != Modo.ORTO)
	_cp_disco.visible = cp_modo == Modo.A
	_cp_reticula.visible = cp_modo == Modo.A
	_actualizar_raton()
	_colocar_camara()


func _siguiente_modo() -> void:
	fijar_modo((cp_modo + 1) % 3, 0)


func _siguiente_preset() -> void:
	if cp_modo != Modo.ORTO:
		fijar_modo(cp_modo, (cp_preset + 1) % 3)


func _nombre_preset() -> String:
	if cp_modo == Modo.ORTO:
		return "-"
	return String((PRESETS_A if cp_modo == Modo.A else PRESETS_B)[cp_preset][0])


## Hasta dónde puede caer P para que los pies de la jugadora sigan dentro de la pantalla (con margen).
func _apunte_maximo() -> float:
	var el: float = deg_to_rad(cp_elev)
	var kt: float = MARGEN_PANTALLA * tan(deg_to_rad(cp_fov) * 0.5)
	var d: float = kt * cp_dist / (sin(el) + kt * cos(el))
	return clampf(d, APUNTE_MIN * Terreno3D.casilla, APUNTE_MAX * Terreno3D.casilla)


## --- Cielo y niebla ---

func _aplicar_cielo(activo: bool) -> void:
	if _env == null:
		return
	if _entorno_orig.is_empty():
		_entorno_orig = {"modo": _env.background_mode, "sky": _env.sky, "niebla": _env.fog_enabled, "dens": _env.fog_density,
			"luz": _env.fog_light_color, "afecta": _env.fog_sky_affect}
	if activo:
		var m := ProceduralSkyMaterial.new()
		m.sky_top_color = Color(0.32, 0.52, 0.85)
		m.sky_horizon_color = Color(0.78, 0.87, 0.95)
		m.ground_horizon_color = Color(0.78, 0.87, 0.95)
		m.ground_bottom_color = Color(0.55, 0.62, 0.62)
		var sky := Sky.new()
		sky.sky_material = m
		_env.sky = sky
		_env.background_mode = Environment.BG_SKY
		_env.fog_enabled = true
		_env.fog_light_color = Color(0.78, 0.87, 0.95)
		_env.fog_density = 0.006
		_env.fog_sky_affect = 0.0
	else:
		_env.background_mode = _entorno_orig["modo"]
		_env.sky = _entorno_orig["sky"]
		_env.fog_enabled = _entorno_orig["niebla"]
		_env.fog_density = _entorno_orig["dens"]
		_env.fog_light_color = _entorno_orig["luz"]
		_env.fog_sky_affect = _entorno_orig["afecta"]


## --- Cámara ---

func _colocar_camara() -> void:
	if cp_modo == Modo.ORTO or _jugador == null:
		super._colocar_camara()
		return
	var snap: bool = _camara_salto or _dt_camara <= 0.0
	_camara_salto = false
	var dt: float = _dt_camara
	var el: float = deg_to_rad(cp_elev)
	# El yaw suave persigue a `_giro_cam` (en A lo escribe el ratón, en B Z/C), que es lo que gira el WASD.
	var objetivo: float = deg_to_rad(_giro_cam)
	_yaw_vista = rad_to_deg(lerp_angle(deg_to_rad(_yaw_vista), objetivo, 1.0 if snap else 1.0 - exp(-RAPIDEZ_YAW * dt)))
	var h: Vector3 = Vector3(0.0, 0.0, -1.0).rotated(Vector3.UP, deg_to_rad(_yaw_vista))
	var dir: Vector3 = Vector3(h.x * cos(el), -sin(el), h.z * cos(el))
	if cp_modo == Modo.B:
		_camara.fov = cp_fov
		_camara.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), _foco - dir * cp_dist)
		return
	# --- A ---
	var pies: Vector3 = _jugador.position
	_pies_suave = pies if snap else _pies_suave.lerp(pies, 1.0 - exp(-RAPIDEZ_POS * dt))
	cp_apunte = clampf(cp_apunte, APUNTE_MIN * Terreno3D.casilla, _apunte_maximo())
	_punto_mira = Vector3(_pies_suave.x, pies.y, _pies_suave.z) + h * cp_apunte
	var completa: Vector3 = _punto_mira - dir * cp_dist
	# Anti-pared: del cráneo de la jugadora a la cámara; si algo sólido se interpone, la cámara se acerca.
	var cabeza: Vector3 = pies + Vector3(0.0, ALTURA_CABEZA * _jugador.scale.y, 0.0)
	var objetivo_fr: float = 1.0
	var largo: float = cabeza.distance_to(completa)
	if largo > 0.01 and is_inside_tree():
		var q := PhysicsRayQueryParameters3D.create(cabeza, completa, 1 | Lanzador3D.CAPA_SOLIDO)
		var golpe: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
		if not golpe.is_empty():
			objetivo_fr = clampf((cabeza.distance_to(golpe["position"] as Vector3) - HOLGURA_PARED) / largo, 0.05, 1.0)
	if snap or objetivo_fr < _fraccion_pared:
		_fraccion_pared = objetivo_fr
	else:
		_fraccion_pared = lerpf(_fraccion_pared, objetivo_fr, 1.0 - exp(-4.0 * dt))
	var pos: Vector3 = cabeza.lerp(completa, _fraccion_pared)
	_camara.fov = cp_fov
	_camara.transform = Transform3D(Basis.looking_at(_punto_mira - pos, Vector3.UP), pos)
	_cp_disco.position = _punto_mira + Vector3(0.0, 0.05, 0.0)


func _process(delta: float) -> void:
	# En perspectiva el radio de hierba depende del radio máximo, no de `_tam_camara`: se salta el cálculo de la base y se hace aquí.
	var salto_hierba: bool = cp_modo != Modo.ORTO and _hierba != null and not hierba_completa
	if salto_hierba:
		hierba_completa = true
	super._process(delta)
	if salto_hierba:
		hierba_completa = false
		if _jugador != null:
			_hierba.set_radio(7)
			_hierba.actualizar(_jugador.position)
	_actualizar_raton()
	_cp_actualizar_hud()
	if _cp_reticula != null and cp_modo == Modo.A:
		_cp_reticula.queue_redraw()


func _ui_abierta() -> bool:
	if _cp_lanz == null:
		return false
	if _cp_lanz.libro != null and _cp_lanz.libro.visible:
		return true
	return _cp_lanz.menu != null and _cp_lanz.menu.visible


func _actualizar_raton() -> void:
	var quiero: int = Input.MOUSE_MODE_VISIBLE
	if cp_modo == Modo.A and not _sin_captura() and not _raton_liberado and not _ui_abierta():
		quiero = Input.MOUSE_MODE_CAPTURED
	if Input.mouse_mode != quiero:
		Input.mouse_mode = quiero


## Corre con prioridad alta, tras el lanzador: mientras se apunta, el puntero es el centro de la pantalla (= P).
func _apuntar_al_centro() -> void:
	if cp_modo != Modo.A or _cp_lanz == null or not _cp_lanz.modo_lanzar or _jugador == null:
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not _sin_captura():
		return
	_cp_lanz._actualizar_puntero(get_viewport().get_visible_rect().size * 0.5)


func _dibujar_reticula() -> void:
	var c: Vector2 = _cp_reticula.size * 0.5
	var col := Color(1, 1, 1, 0.9)
	_cp_reticula.draw_circle(c, 2.5, col)
	for v in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		_cp_reticula.draw_line(c + v * 7.0, c + v * 13.0, col, 2.0)


func _cp_actualizar_hud() -> void:
	var l1: String
	if cp_modo == Modo.ORTO:
		l1 = "ORTO · cámara actual · zoom %.1f · incl %.0f°" % [_tam_camara, _incl]
	else:
		l1 = "MODO %s · %s · fov %.0f° · elev %.0f° · dist %.1f u" % ["A persecución" if cp_modo == Modo.A else "B giro fijo", _nombre_preset(), cp_fov, cp_elev, cp_dist]
		if cp_modo == Modo.A:
			l1 += " · apunte %.1f casillas" % (cp_apunte / Terreno3D.casilla)
			if _fraccion_pared < 0.98:
				l1 += " · PARED %.0f%%" % (_fraccion_pared * 100.0)
	_hud_cp.text = "%s · %d fps · cielo %s\nIns modo · Supr preajuste · Fin cielo · Tab escena · rueda dist · %s" % [l1, Engine.get_frames_per_second(), "sí" if cp_cielo else "no",
		"ratón=yaw/apunte, Esc suelta" if cp_modo == Modo.A else ("Z/C gira 90°" if cp_modo == Modo.B else "cámara de referencia")]


## --- Entrada ---

func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE and cp_modo == Modo.A:
		_raton_liberado = true          # no se consume: el lanzador cancela el cp_modo de apuntar con la misma tecla
		return
	if cp_modo == Modo.ORTO:
		return
	if ev is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and cp_modo == Modo.A:
		var rel: Vector2 = (ev as InputEventMouseMotion).relative
		_giro_cam = fposmod(_giro_cam - rel.x * SENS_YAW, 360.0)
		cp_apunte = clampf(cp_apunte - rel.y * SENS_APUNTE * 3.0, APUNTE_MIN * Terreno3D.casilla, _apunte_maximo())
	elif ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
		var mb: InputEventMouseButton = ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and cp_modo == Modo.A and _raton_liberado and not _ui_abierta():
			_raton_liberado = false          # clic para recapturar: no dispara nada
			_actualizar_raton()
			get_viewport().set_input_as_handled()
		elif (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN) and not _ui_abierta():
			var rango: Vector2 = DIST_A if cp_modo == Modo.A else DIST_B
			cp_dist = clampf(cp_dist * (0.92 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 0.92), rango.x, rango.y)
			if cp_modo == Modo.A:
				cp_apunte = minf(cp_apunte, _apunte_maximo())
			get_viewport().set_input_as_handled()


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.keycode:
			KEY_INSERT:
				_siguiente_modo()
				get_viewport().set_input_as_handled()
				return
			KEY_DELETE:
				_siguiente_preset()
				get_viewport().set_input_as_handled()
				return
			KEY_END:
				cp_cielo = not cp_cielo
				g_cielo = cp_cielo
				_aplicar_cielo(cp_cielo and cp_modo != Modo.ORTO)
				get_viewport().set_input_as_handled()
				return
			KEY_TAB:
				get_tree().change_scene_to_file(PRUEBAS[(indice_escena + 1) % PRUEBAS.size()])
				get_viewport().set_input_as_handled()
				return
			KEY_Z, KEY_C:
				if cp_modo == Modo.B:
					_giro_cam = fposmod(_giro_cam + (90.0 if ev.keycode == KEY_Z else -90.0), 360.0)
				if cp_modo != Modo.ORTO:
					get_viewport().set_input_as_handled()
					return
	super._unhandled_input(ev)
