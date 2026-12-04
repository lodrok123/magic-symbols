extends Control
const MUESTRA = preload("res://laboratorios/muestra_referencias_lanzables.gd")
var efectos: Array[Node3D] = []
var vistas: Array[SubViewport] = []
var reloj: float = 0
var pausado: bool = false
var capturando: bool = false


func configuracion() -> Dictionary:
	return {"script":MUESTRA,"ids":MUESTRA.IDS_REF,"nombres":MUESTRA.NOMBRES_REF,"notas":MUESTRA.NOTAS_REF,
		"titulo":"VFX · REVISIÓN CON TUS REFERENCIAS",
		"subtitulo":"Muestras de presentación · humo reutilizado · raíces creadas en Blender · Espacio pausa · R reinicia"}


func _ready() -> void:
	var config: Dictionary=configuracion()
	if not capturando:
		get_window().size = Vector2i(1152, 810)
		get_window().content_scale_size = Vector2i(1280, 900)
		get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	var fondo := ColorRect.new()
	fondo.color = Color("151e29")
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	texto(config.titulo, Vector2(24, 12), 27, Color("f5e5c6"))
	texto(config.subtitulo, Vector2(24, 51), 15, Color("b8c9cc"))
	for i in 4:
		var origen := Vector2(20 + (i % 2) * 630, 88 + (i / 2) * 395)
		var panel := ColorRect.new()
		panel.position = origen
		panel.size = Vector2(610, 382)
		panel.color = Color("26333e")
		add_child(panel)
		texto(config.nombres[i], origen + Vector2(12, 7), 20, Color("f6e9d2"))
		texto(config.get("estado","Reutilizado y adaptado" if i == 0 else "Propuesta visual · sin cambiar ataques ni estados"), origen + Vector2(12, 34), 13, Color("9eb9b1"))
		var cont := SubViewportContainer.new()
		cont.position = origen + Vector2(0, 59)
		cont.size = Vector2(610, 285)
		add_child(cont)
		var vp := SubViewport.new()
		vp.size = Vector2i(610, 285)
		vp.own_world_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		cont.add_child(vp)
		vistas.append(vp)
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color("35433f")
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color("d1d9e8")
		env.ambient_light_energy = 0.65
		var we := WorldEnvironment.new()
		we.environment = env
		vp.add_child(we)
		var sol := DirectionalLight3D.new()
		sol.rotation_degrees = Vector3(-55, -25, 0)
		sol.light_color = Color("fff0d7")
		sol.light_energy = 1.15
		sol.shadow_enabled = true
		vp.add_child(sol)
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = 3.4
		vp.add_child(cam)
		cam.position = Vector3(2.0, 4.8, 6)
		cam.look_at(Vector3(0, 0.45, 0))
		var efecto = config.script.new()
		efecto.automatico = false
		vp.add_child(efecto)
		efecto.preparar_referencia(config.ids[i])
		efectos.append(efecto)
		texto(config.notas[i], origen + Vector2(12, 353), 14, Color("d0ddda"))


func texto(t: String, p: Vector2, tam: int, color: Color) -> void:
	var l := Label.new()
	l.text = t
	l.position = p
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	add_child(l)


func poner_tiempo(t: float) -> void:
	reloj = t
	for e in efectos: e.mostrar_tiempo(t)


func _process(delta: float) -> void:
	if not pausado and not capturando: poner_tiempo(fmod(reloj + delta, 5.0))


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE: pausado = not pausado
		if event.keycode == KEY_R: poner_tiempo(0)
