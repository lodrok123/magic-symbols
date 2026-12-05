extends "res://herramientas/escenario_base.gd"
## Prueba mínima (headless) del laboratorio de cámara en perspectiva: en el modo A, con el yaw a 90°, «W» mueve a la jugadora hacia donde mira la cámara,
## y el centro de la pantalla cae en el suelo a `d_apunte` por delante (el apuntado con el ratón capturado se apoya en eso).
##   Godot_v4.7.2-stable_win64.exe --headless --path . --script res://herramientas/prueba_camara_perspectiva.gd


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	await cargar("res://laboratorios/LabCamaraPerspectiva3D.tscn", false)
	_ok("1 arranca en ORTO con proyección ortogonal", int(maqueta.get("cp_modo")) == 0 and (maqueta.get("_camara") as Camera3D).projection == Camera3D.PROJECTION_ORTHOGONAL)
	maqueta.call("fijar_modo", 1, 0)
	_ok("2 modo A: perspectiva", (maqueta.get("_camara") as Camera3D).projection == Camera3D.PROJECTION_PERSPECTIVE)
	var yaw: float = 90.0
	maqueta.set("_giro_cam", yaw)
	maqueta.set("_camara_salto", true)
	await avanzar(30)
	var h: Vector3 = Vector3(0.0, 0.0, -1.0).rotated(Vector3.UP, deg_to_rad(yaw))
	var cam: Camera3D = maqueta.get("_camara") as Camera3D
	var adelante: Vector3 = -cam.global_basis.z
	adelante.y = 0.0
	_ok("3 la cámara mira hacia el yaw", adelante.normalized().dot(h) > 0.99, "cámara %s · yaw %s" % [str(adelante.normalized()), str(h)])
	# La retícula cae a d_apunte por delante de la jugadora.
	var tam: Vector2 = root.get_viewport().get_visible_rect().size
	var suelo: Vector3 = lanzador.punto_en_suelo(maqueta.call("_pantalla_apunte"))
	var pies: Vector3 = jugador.position
	var esperado: float = float(maqueta.get("cp_apunte"))
	var delante: Vector3 = Vector3(suelo.x - pies.x, 0.0, suelo.z - pies.z)
	_ok("4 punto_en_suelo(retícula) cae a d_apunte por delante", absf(delante.length() - esperado) < 0.15 and delante.normalized().dot(h) > 0.99,
		"a %.2f u (esperado %.2f), dirección %s" % [delante.length(), esperado, str(delante.normalized())])
	# W mueve hacia donde mira la cámara.
	var antes: Vector3 = jugador.position
	var tecla := InputEventKey.new()
	tecla.keycode = KEY_W
	tecla.physical_keycode = KEY_W
	tecla.pressed = true
	Input.parse_input_event(tecla)
	await avanzar(30)
	var mov: Vector3 = jugador.position - antes
	mov.y = 0.0
	tecla.pressed = false
	Input.parse_input_event(tecla)
	await avanzar(5)
	_ok("5 «W» mueve a la jugadora hacia delante de la cámara", mov.length() > 0.2 and mov.normalized().dot(h) > 0.95, "desplazamiento %s" % str(mov))
	# Z mantenida gira la cámara en A.
	var giro0: float = float(maqueta.get("_giro_cam"))
	var tz := InputEventKey.new()
	tz.keycode = KEY_Z
	tz.physical_keycode = KEY_Z
	tz.pressed = true
	Input.parse_input_event(tz)
	await avanzar(20)
	tz.pressed = false
	Input.parse_input_event(tz)
	await avanzar(2)
	var giro1: float = float(maqueta.get("_giro_cam"))
	_ok("5b Z mantenida gira la cámara en A", absf(angle_difference(deg_to_rad(giro0), deg_to_rad(giro1))) > 0.2,
		"de %.1f° a %.1f° · ui_abierta %s" % [giro0, giro1, str(maqueta.call("_ui_abierta"))])
	# Encuadre fijo: con el apunte mínimo o máximo, los pies quedan al ~65 % del alto (por encima de la barra de hechizos) y P llega a 3 casillas.
	for p in 4:
		maqueta.call("fijar_modo", 1, p)
		var ys: Array = []
		for apunte in [0.0, 999.0]:
			maqueta.set("cp_apunte", apunte)
			await avanzar(5)
			ys.append(cam.unproject_position(jugador.position).y / tam.y)
		var d: float = float(maqueta.get("cp_apunte"))
		var ret: float = (maqueta.call("_pantalla_apunte") as Vector2).y / tam.y
		_ok("6 A%d: pies al %.0f %% / %.0f %% del alto (mín/máx apunte); apunte máx %.2f casillas, retícula al %.0f %%" % [p + 1, ys[0] * 100.0, ys[1] * 100.0, d / Terreno3D.casilla, ret * 100.0],
			absf(ys[0] - 0.65) < 0.04 and absf(ys[1] - 0.65) < 0.04 and d / Terreno3D.casilla > 2.95 and ret > 0.05)
	# El libro pausa el árbol: el ayudante del ratón tiene que seguir corriendo y ver la «interfaz abierta».
	var ayu: Node = maqueta.get("_cp_ayudante")
	paused = true
	var ve_ui: bool = bool(maqueta.call("_ui_abierta"))
	paused = false
	_ok("6b con el juego en pausa (libro) el ratón se suelta: el ayudante corre en pausa y ve la interfaz abierta",
		ayu.process_mode == Node.PROCESS_MODE_ALWAYS and ve_ui)
	# Una terraza entre la cámara y la jugadora acerca la cámara; sin terraza, no.
	var cp: Vector2i = Terreno3D.celda_de(jugador.position)
	var detras: Vector2i = cp + Vector2i(0, 2)
	var cab: Vector3 = jugador.position + Vector3(0.0, 1.6, 0.0)
	var lejos: Vector3 = Terreno3D.centro_de(cp + Vector2i(0, 4), Terreno3D.y_pies(cp) + 0.3)
	var libre: float = float(maqueta.call("_fraccion_terreno", cab, lejos))
	var antes_alt: int = Terreno3D.altura_en(detras)
	Terreno3D.fijar_altura(detras, 3)
	var tapada: float = float(maqueta.call("_fraccion_terreno", cab, lejos))
	Terreno3D.fijar_altura(detras, antes_alt)
	_ok("6c una terraza entre la cámara y la jugadora acerca la cámara", libre > 0.99 and tapada < 0.7, "sin terraza %.2f · con terraza %.2f" % [libre, tapada])
	# En A el decorado de delante se agujerea (Ocluso3D) alrededor de la jugadora.
	_ok("6d en A el hueco de oclusión está encendido", float(maqueta.get("RADIO_HUECO")) > 0.0 and Ocluso3D.rastro_ultimo != null)
	# Fuera el desenfoque del diorama en perspectiva; vuelve en ORTO.
	var dof: CameraAttributesPractical = maqueta.get("_camara_dof")
	var tilt = maqueta.get("_tilt")
	_ok("7 en A no hay desenfoque ni banda tilt-shift", dof == null or not dof.dof_blur_far_enabled and (tilt == null or not tilt.encendido))
	maqueta.call("fijar_modo", 0, 0)
	await avanzar(3)
	_ok("8 en ORTO vuelven como en el juego", (dof == null or dof.dof_blur_far_enabled == bool(maqueta.get("diorama"))) and (tilt == null or tilt.encendido == bool(maqueta.get("tilt_shift"))))
