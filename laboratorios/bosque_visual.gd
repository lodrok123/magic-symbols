extends "res://presentacion/acabado_bosque/acabado_bosque_3d.gd"
## Comparador del acabado de bosque (V1–V10) sobre Bosque 01, con cámara fija y el
## juego en pausa. Desde el 16/12 el acabado es de serie en los bosques: la lógica
## vive en presentacion/acabado_bosque/acabado_bosque_3d.gd y aquí solo hay botones.
## La escena apaga el acabado del nivel (`acabado_bosque = false`) para no ponerlo dos veces.
const VISTAS := [Vector2(11.5, 15.5), Vector2(23.5, 3.5), Vector2(6.5, 5.5), Vector2(6.5, 5.25)]
const NOMBRES := ["Pradera", "Camino", "Río", "Río · detalle"]
var verificando := "--verificar" in OS.get_cmdline_user_args()
var midiendo := "--medir" in OS.get_cmdline_user_args()
var instante := 2.75
var filas_previas: Array[HBoxContainer] = []
var vista := 0
var foco := Vector2.ZERO
var interfaz := CanvasLayer.new()
var panel := PanelContainer.new()
var titulo := Label.new()
var botones: Array[Button] = []

func _init() -> void:
	if "--verificar" in OS.get_cmdline_user_args():
		instante_fijo = 2.75
	enfoque_fijo = 40.0

func _antes_de_preparar() -> void:
	# Como antes: dos fotogramas para que el agua tenga material, y después la pausa.
	get_tree().paused = true
	for nodo in bosque.find_children("*", "CanvasLayer", true, false):
		nodo.hide()

func _montar() -> void:
	await super._montar()
	interfaz.layer = 120
	add_child(interfaz)
	_interfaz()
	_ir(0)
	aplicar()
	if verificando:
		await _verificar()
	elif midiendo:
		await _medir()

func _interfaz() -> void:
	interfaz.add_child(panel)
	panel.position = Vector2(16,16)
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color("102522ed")
	fondo.set_corner_radius_all(12)
	fondo.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel",fondo)
	var caja := VBoxContainer.new()
	panel.add_child(caja)
	caja.add_child(titulo)
	titulo.modulate = Color("b8f5cf")
	var fila := HBoxContainer.new()
	caja.add_child(fila)
	for nombre in ["Espacio · A/B","1   Hierba","2   Camino","3   Ribera","Tab   Zona","V   Versión","4   Profundidad","5   Corriente","6   Reflejos","7   Reflejo verde","8   Espuma","9   Hojas","L   Luz","S   Sombra","C   Copas","R   Ráfagas","F   Hojas al vuelo","P   Polen","D   Enfoque","T   Color","K   Contraste"]:
		if botones.size() in [6,9,12,15,18]:
			fila = HBoxContainer.new()
			caja.add_child(fila)
			if botones.size() < 18:
				filas_previas.append(fila)
				fila.hide()
		var b := Button.new()
		b.text = nombre
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_accion.bind(botones.size()))
		botones.append(b)
		fila.add_child(b)
	var ayuda := Label.new()
	ayuda.text = "A  V9/V10   ·   M  Más   ·   Flechas  Mover   ·   Rueda  Zoom   ·   H  Ocultar   ·   Esc  Salir"
	ayuda.add_theme_font_size_override("font_size",13)
	caja.add_child(ayuda)

func _accion(i: int) -> void:
	if i == 0:
		despues = not despues
	elif i == 4:
		_ir((vista+1)%VISTAS.size())
	elif i == 5:
		version = 10 if version == 1 else version - 1
		despues = true
	elif i >= 18:
		version = 10
		despues = true
		lente[i-18] = 1.0-lente[i-18]
	elif i >= 15:
		version = maxi(9,version)
		despues = true
		aire[i-15] = 1.0-aire[i-15]
	elif i >= 12:
		version = maxi(8,version)
		despues = true
		iluminacion[i-12] = 1.0-iluminacion[i-12]
	elif i >= 9:
		version = maxi(7,version)
		despues = true
		detalle[i-9] = 1.0-detalle[i-9]
	elif i >= 6:
		version = maxi(5,version)
		despues = true
		efectos[i-6] = 1.0-efectos[i-6]
	else:
		despues = true
		capas[i-1] = 1.0-capas[i-1]
	aplicar()

func aplicar() -> void:
	super.aplicar()
	if not listo or botones.is_empty():
		return
	# El laboratorio no tiene tilt-shift ni viñeta: los quitó al montarse.
	if bosque.get("_tilt") != null:
		bosque._tilt.encendido = false
	for capa in _vinetas:
		capa.visible = false
	var activas := capas if despues else Vector3.ZERO
	var v5 := despues and version >= 5 and not superficies.is_empty()
	var nombre: String = ["Original","V1   Base","V2   Pulido","V3   Transiciones","V4   Sotobosque","V5   Agua","V6   Orilla","V7   Río vivo","V8   Luz del bosque","V9   Brisa","V10   Diorama"][version]
	titulo.text = "BOSQUE 01     /     %s     ·     %s" % [NOMBRES[vista],nombre if despues else "A   Original"]
	for i in 3:
		botones[i+1].modulate = Color("a1ffba") if activas[i] else Color("939e9b")
		botones[i+18].modulate = Color("a1ffba") if despues and version == 10 and lente[i] else Color("939e9b")
		botones[i+15].modulate = Color("a1ffba") if despues and version >= 9 and aire[i] else Color("939e9b")
		botones[i+12].modulate = Color("a1ffba") if despues and version >= 8 and iluminacion[i] else Color("939e9b")
		botones[i+9].modulate = Color("a1ffba") if despues and version >= 7 and detalle[i] else Color("939e9b")
		botones[i+6].modulate = Color("a1ffba") if v5 and efectos[i] else Color("939e9b")

func _ir(i: int) -> void:
	vista = i
	foco = VISTAS[i]
	bosque._camara.size = 5.0 if i == 3 else 10.0
	_centrar()

func _centrar() -> void:
	var cam: Camera3D = bosque._camara
	var centro := Vector3(foco.x*bosque.S,bosque.ALTO,foco.y*bosque.S)
	cam.global_position = centro + cam.global_basis.z*40.0
	diorama.enfocar(40.0)
	bosque._hierba.actualizar(centro,true)

func _process(delta: float) -> void:
	super._process(delta)
	if not listo:
		return
	var d := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if d != Vector2.ZERO:
		foco = (foco+d*delta*4.0).clamp(Vector2.ZERO,Vector2.ONE*bosque._lado)
		_centrar()

func _input(e: InputEvent) -> void:
	if not listo or botones.is_empty():
		return
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		bosque._camara.size = clampf(bosque._camara.size + (-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1),4,22)
		diorama.enfocar(40.0)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_SPACE: _accion(0)
			KEY_1,KEY_2,KEY_3: _accion(e.keycode-KEY_1+1)
			KEY_4,KEY_5,KEY_6: _accion(e.keycode-KEY_4+6)
			KEY_7,KEY_8,KEY_9: _accion(e.keycode-KEY_7+9)
			KEY_L: _accion(12)
			KEY_S: _accion(13)
			KEY_C: _accion(14)
			KEY_R: _accion(15)
			KEY_F: _accion(16)
			KEY_P: _accion(17)
			KEY_D: _accion(18)
			KEY_T: _accion(19)
			KEY_K: _accion(20)
			KEY_M:
				for fila in filas_previas:
					fila.visible = not fila.visible
				panel.reset_size()
			KEY_A:
				version = 9 if version == 10 else 10
				despues = true
				aplicar()
			KEY_TAB: _accion(4)
			KEY_V: _accion(5)
			KEY_H: panel.visible = not panel.visible
			KEY_ESCAPE: get_tree().quit()
			_: return
	else:
		return
	get_viewport().set_input_as_handled()

func _verificar() -> void:
	panel.hide()
	for i in range(VISTAS.size()):
		_ir(i)
		for j in [9,10]:
			instante = 2.75
			reloj = 2.75
			despues = j != 0
			version = j
			aplicar()
			await get_tree().process_frame
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("user://diorama_%d_v%d.png" % [i,j])
	print("BOSQUE VISUAL ",materiales.size()," materiales ",bosque.orilla_natural_medida," ",OS.get_user_data_dir())
	await get_tree().process_frame
	print("Agua V5 superficies ",superficies.size())
	get_tree().quit(0 if materiales.size() >= 2 and superficies.size() == 2 else 1)

## Coste de dibujo: «Original» (A) contra cada versión, en las cuatro vistas.
## Tiempo de render del viewport (CPU + GPU), no el tiempo entre fotogramas, que está topado.
## LAB_BOSQUE_VISUAL.cmd no lo usa: herramientas\medir_acabado_bosque.cmd.
func _medir() -> void:
	panel.hide()
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var casos := [[false, 10, "original"]]
	for v in range(1, 11):
		casos.append([true, v, "V%d" % v])
	for i in range(VISTAS.size()):
		_ir(i)
		for caso in casos:
			despues = caso[0]
			version = caso[1]
			aplicar()
			for k in 30:
				await get_tree().process_frame
			var cpu := 0.0
			var gpu := 0.0
			var n := 90
			for k in n:
				await get_tree().process_frame
				cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu()
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
			print("MEDIDA vista=%s caso=%s cpu=%.2f gpu=%.2f llamadas=%d triangulos=%d" % [NOMBRES[i], caso[2], cpu / n, gpu / n,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit(0)
