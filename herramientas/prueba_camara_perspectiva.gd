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
	# El centro de la pantalla cae a d_apunte por delante de la jugadora.
	var tam: Vector2 = root.get_viewport().get_visible_rect().size
	var suelo: Vector3 = lanzador.punto_en_suelo(tam * 0.5)
	var pies: Vector3 = jugador.position
	var esperado: float = float(maqueta.get("cp_apunte"))
	var delante: Vector3 = Vector3(suelo.x - pies.x, 0.0, suelo.z - pies.z)
	_ok("4 punto_en_suelo(centro) cae a d_apunte por delante", absf(delante.length() - esperado) < 0.15 and delante.normalized().dot(h) > 0.99,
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
	# Con el máximo de apunte, los pies siguen en pantalla.
	for p in 3:
		maqueta.call("fijar_modo", 1, p)
		maqueta.set("cp_apunte", 999.0)
		await avanzar(5)
		var d: float = float(maqueta.get("cp_apunte"))
		var py: float = cam.unproject_position(jugador.position).y / tam.y
		_ok("6 A%d: con el apunte máximo (%.2f casillas) los pies quedan dentro (y=%.2f)" % [p + 1, d / Terreno3D.casilla, py], py < 0.98 and py > 0.5)
