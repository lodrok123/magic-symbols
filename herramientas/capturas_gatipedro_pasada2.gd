extends "res://herramientas/capturas_gatipedro.gd"
## 28/12/2026 · CAPTURAS DE LA SEGUNDA PASADA DEL GATIPEDRO (láminas 07 y 08): cada viñeta congelada en su instante, con una cámara de lado como
## el dibujo (r…_lado) y con la cámara del juego tal como está (r…_juego). Al final cuenta que 5 estornudos y 5 copias no dejan nodos. NECESITA VENTANA:
##   godot --path . --fixed-fps 30 --resolution 1600x900 --script res://herramientas/capturas_gatipedro_pasada2.gd [-- solo=estornudo|copia|fugas]

const CINTAS := preload("res://presentacion/gatipedro_cintas_3d.gd")


func _escenario() -> void:
	kit_de_pruebas = false
	var solo: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("solo="):
			solo = a.trim_prefix("solo=")
	root.get_window().size = Vector2i(1600, 900)
	await cargar(ESCENA, true)
	if maqueta == null:
		return
	await avanzar(20)
	maqueta.set_process_input(false)
	maqueta.set_process_unhandled_input(false)
	if "_raton_liberado" in maqueta:
		maqueta.set("_raton_liberado", true)
		maqueta.set("_giro_cam", 0.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	sala = maqueta.get_node("Gatipedro")
	puzles = maqueta.get_node("Puzles")
	for g in sala.gatos():
		gatos[g.apodo] = g
	await avanzar_s(3.0)
	maqueta.set("_hud_oculto", true)
	var texto_cam: CanvasItem = maqueta.get("_hud_cp") as CanvasItem
	if texto_cam != null:
		texto_cam.visible = false
	_todos_quietos(true)
	Gatopedro3D.GOTEO_ACTIVO = false
	if solo in ["", "estornudo"]:
		await _estornudo()
	if solo in ["", "copia"]:
		await _copia()
	if solo in ["", "fugas"]:
		await _fugas()
	Gatopedro3D.GOTEO_ACTIVO = true


## Las dos fotos del mismo instante: la del juego y la de lado (`foco`, a `lejos`, mirando desde `desde`).
func _par(nombre: String, foco: Vector3, lejos: float, desde: Vector3) -> void:
	Engine.time_scale = 0.0
	for i in range(2):
		await process_frame
	await RenderingServer.frame_post_draw
	_guardar(root.get_viewport().get_texture().get_image(), nombre + "_juego")
	var juego: Camera3D = root.get_viewport().get_camera_3d()
	var cam: Camera3D = _camara_propia(30.0)
	cam.global_position = foco + desde.normalized() * lejos
	cam.look_at(foco)
	var capas: Array = _ocultar_capas()
	var mid_antes: bool = jugador.visible
	jugador.visible = false
	for i in range(3):
		await process_frame
	await RenderingServer.frame_post_draw
	_guardar(root.get_viewport().get_texture().get_image(), nombre + "_lado")
	for c in capas:
		(c as CanvasLayer).visible = true
	jugador.visible = mid_antes
	juego.current = true
	cam.queue_free()
	Engine.time_scale = 1.0


func _en_fotograma(g: Gatopedro3D, seq: String, f: int) -> bool:
	return await _hasta(func() -> bool: return g.actuacion.secuencia == seq and g.actuacion.fotograma >= f, 6.0)


## Un estornudo de verdad a la llama del brasero br1 (se vuelve a encender cada vez). El gato, al este, mirando al oeste.
func _estornudar_a(t: Gatopedro3D, br: Reactivo3D) -> void:
	_reponer(t, Vector2i(29, 5), Vector3(-1, 0, 0))
	br.on_spell_hit(FUEGO, Vector3.LEFT)
	await avanzar_s(1.2)
	_quieto(t, false)
	t.agua = 100.0
	t.miedo = 0.0
	t.arbitro.acabar(t.arbitro.actual)
	t.arbitro.pedir("estornudo", t.habilidades._iniciar_estornudo.bind((br.global_position - t.position).slide(Vector3.UP).normalized()), t._limpiar.bind("estornudo"))


func _estornudo() -> void:
	var t: Gatopedro3D = gatos["tramposo"]
	var br: Reactivo3D = (puzles.get("_piezas")["br1"]).nodo as Reactivo3D
	await _jugadora(Vector2i(27, 6))
	var foco: Vector3 = _centro(Vector2i(29, 5)).lerp(br.global_position, 0.55) + Vector3(0, 0.85, 0)
	var desde := Vector3(0.05, 0.6, 1.0)

	await _estornudar_a(t, br)
	_ok("07-04: estornuda", await _en_fotograma(t, "estornudo", 29), "%s %d" % [t.actuacion.secuencia, t.actuacion.fotograma])
	await _par("r1_estornudo_chorro", foco, 4.2, desde)
	_ok("07-04: la llama se apaga", not br.esta_ardiendo())
	await _en_fotograma(t, "estornudo", 34)
	_quieto(t, true)
	_posar(t, "estornudo", 36.0)
	await avanzar_s(0.6)
	await _par("r2_estornudo_extincion", foco, 4.2, desde)
	await avanzar_s(3.0)

	await _estornudar_a(t, br)
	await _en_fotograma(t, "estornudo", 43)
	_quieto(t, true)
	await _par("r3_estornudo_alivio", foco, 4.2, desde)
	await avanzar_s(3.0)


## Fuerza la pesadilla con las dos huidas opuestas (el real al oeste, la copia al este).
func _pesadilla_de(h: Gatopedro3D) -> void:
	if h.habilidades.copia != null and is_instance_valid(h.habilidades.copia):
		h.habilidades.copia.deshacer()
	_reponer(h, Vector2i(17, 4), Vector3(-1, 0, 0.15))
	h.miedo = 30.0
	h.onirica = 100.0
	_quieto(h, false)
	h.arbitro.acabar(h.arbitro.actual)
	h.arbitro.pedir("pesadilla", h.habilidades._iniciar_pesadilla.bind([Vector3.LEFT, Vector3.RIGHT]), h._limpiar.bind("pesadilla"))


func _copia() -> void:
	var h: Gatopedro3D = gatos["hambriento"]
	await _jugadora(Vector2i(19, 7))
	var base: Vector3 = _centro(Vector2i(17, 4))
	var desde := Vector3(0.0, 0.28, 1.0)
	await avanzar_s(4.0)                      # que se vaya el cartel del hambriento: tapaba la toma del juego
	_pesadilla_de(h)
	_ok("08-03: se eriza", await _en_fotograma(h, "pesadilla", 25), "%s %d" % [h.actuacion.secuencia, h.actuacion.fotograma])
	await _par("r4_copia_volutas", base + Vector3(0, 0.55, 0), 4.0, desde)
	_ok("08-04: sale la copia", await _en_fotograma(h, "pesadilla", 39) and h.habilidades.copia != null)
	await _par("r5_copia_desdoble", base + Vector3(0.2, 0.5, 0), 4.0, desde)
	await _en_fotograma(h, "pesadilla", 43)
	await _par("r6_copia_separacion", base + Vector3(0.35, 0.45, 0), 4.6, desde)
	await _en_fotograma(h, "pesadilla", 53)
	var cop: GatipedroCopia = h.habilidades.copia
	_ok("08-06: la copia sigue huyendo", cop != null and is_instance_valid(cop))
	if cop != null and is_instance_valid(cop):
		var medio: Vector3 = h.position.lerp(cop.position, 0.5) + Vector3(0, 0.4, 0)
		await _par("r7_copia_fuga", medio, maxf(5.2, h.position.distance_to(cop.position) * 2.1), desde)
		# El desvanecido del último segundo y el deshacerse.
		_quieto(h, true)
		await _hasta(func() -> bool: return not is_instance_valid(cop) or cop.vida <= 0.45, 5.0)
		if is_instance_valid(cop):
			await _par("r8_copia_desvaneciendose", cop.position + Vector3(0, 0.45, 0), 3.4, desde)
			var donde: Vector3 = cop.position
			cop.deshacer()
			await avanzar(5)
			await _par("r9_copia_deshecha", donde + Vector3(0, 0.45, 0), 3.4, desde)
	_quieto(h, true)
	await avanzar_s(2.0)


## Cinco estornudos y cinco copias: al acabar no queda ningún nodo de efecto ni copia, y el mundo no engorda.
func _fugas() -> void:
	var t: Gatopedro3D = gatos["tramposo"]
	var h: Gatopedro3D = gatos["hambriento"]
	var br: Reactivo3D = (puzles.get("_piezas")["br1"]).nodo as Reactivo3D
	await _jugadora(Vector2i(16, 7))
	# Una de cada antes de contar: lo que se monta una sola vez (reserva de la copia, rastro) no es una fuga.
	await _estornudar_a(t, br)
	await avanzar_s(3.0)
	_quieto(t, true)
	_pesadilla_de(h)
	await avanzar_s(8.0)
	_quieto(h, true)
	await avanzar_s(3.0)
	var antes: int = _cuenta_efectos()
	for i in range(5):
		await _estornudar_a(t, br)
		await avanzar_s(3.0)
		_quieto(t, true)
		_pesadilla_de(h)
		await avanzar_s(7.0)
		_quieto(h, true)
		print("vuelta %d: efectos %d, copias %d, nodos bajo el mundo %d" % [i + 1, get_nodes_in_group(CINTAS.GRUPO).size(),
			get_nodes_in_group(GatipedroCopia.GRUPO).size(), maqueta.find_children("*", "", true, false).size()])
	await avanzar_s(4.0)
	_ok("fugas: ningún efecto vivo", get_nodes_in_group(CINTAS.GRUPO).is_empty(), "%d" % get_nodes_in_group(CINTAS.GRUPO).size())
	_ok("fugas: ninguna copia viva", get_nodes_in_group(GatipedroCopia.GRUPO).is_empty())
	_ok("fugas: no quedan nodos del efecto", _cuenta_efectos() <= antes, "%d antes, %d después" % [antes, _cuenta_efectos()])


func _cuenta_efectos() -> int:
	var n: int = 0
	for x in maqueta.find_children("GatipedroEfecto*", "", true, false) + maqueta.find_children("GatipedroCopia*", "", true, false):
		n += 1 + x.get_child_count()
	return n
