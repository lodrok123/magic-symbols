extends SceneTree

## Mide la pose ya modificada por IK, en skeleton_updated. Usar ventana y --fixed-fps 30.
var pj := Pj3D.new()
var c: CasteoLibro3D
var filas: Array[Vector4] = []
var muestrear := false
var frame := -1
var base := "res://output/animacion_b/"
var archivo: FileAccess
var modo := 0

func _initialize() -> void:
	_iniciar.call_deferred()

func _iniciar() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base))
	archivo = FileAccess.open(base + "apuntar.csv", FileAccess.WRITE)
	archivo.store_line("mascara,frame,fase,palma,pagina,pie_izq,pie_der")
	root.add_child(pj)
	if not pj.cargar("jugadora_intermedia") or not pj.activar_casteo_libro():
		quit(1)
		return
	pj.set_alto(1.0)
	c = pj.casteo_libro()
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0.9, 0.94, 1.15), Vector3(0, 0.55, 0))
	cam.fov = 49
	var luz := DirectionalLight3D.new()
	root.add_child(luz)
	luz.rotation_degrees = Vector3(-48, 30, 0)
	c._sk.skeleton_updated.connect(_leer)
	var pies: Array[Vector4] = []
	var fallos := 0
	var original := c.posicion_marcha
	var puntos := [original]
	if OS.get_cmdline_user_args().has("--barrido"):
		for x in [0.12, 0.15, 0.18]:
			for y in [-0.04, -0.08, -0.12]:
				puntos.append(Vector3(x, y, -0.04))
	for caso in puntos.size() * 3:
		var m := caso % 3
		c.posicion_marcha = puntos[caso / 3]
		modo = m
		pj.mascara_apuntar = m
		pj.apuntar("x_mano", "fire")
		pj.apuntar_andando()
		for i in 38:
			await process_frame
		# Evitar que la primera entrada desde reposo y las siguientes desde el
		# cierre tengan fases iniciales distintas al comparar pie con pie.
		pj._arbol.pedir("andar", pj.clip_de("walk"), {"reiniciar": true, "vel": pj._arbol.vel_estado})
		for i in 6:
			await process_frame
		if pj._arbol.mascara_libro != m or pj._arbol.estado_real() != "andar":
			push_error("No se aplicó la máscara " + str(m))
			fallos += 1
		filas.clear()
		muestrear = true
		for i in 64:
			await process_frame
			if i == 16 and DisplayServer.get_name() != "headless":
				root.get_texture().get_image().save_png(base + "mascara_%d.png" % caso)
		muestrear = false
		if filas.size() < 60:
			push_error("Sin poses finales suficientes " + str(filas.size()))
			quit(1)
			return
		var palma: Array[float] = []
		var dedo: Array[float] = []
		var error_pies := 0.0
		for i in filas.size():
			var dato := filas[i]
			palma.append(dato.x)
			dedo.append(dato.y)
			if m == 0:
				pies.append(dato)
			elif i < pies.size():
				error_pies = maxf(error_pies, maxf(absf(pies[i].z - dato.z), absf(pies[i].w - dato.w)))
		palma.sort()
		dedo.sort()
		var p := ceili(filas.size() * 0.95) - 1
		print("MASCARA ", caso, " ", CasteoLibro3D.POS_LIBRO if m == 0 else c.posicion_marcha, " p95 palma=", palma[p], " dedo=", dedo[p], " pies=", error_pies)
		if caso == 2 and (palma[p] > 0.015 or dedo[p] > 0.01):
			push_error("Se pierde el contacto con la página")
			fallos += 1
		if error_pies > 0.001 or dedo[0] == dedo[p]:
			fallos += 1
		pj.soltar_lanzar(true)
		for i in 32:
			await process_frame
		if pj._arbol.mascara_libro != 0 or c._ik_izq.influence > 0.0 or c._ik_der.influence > 0.0:
			push_error("Queda influencia al cancelar")
			fallos += 1
	c.posicion_marcha = original
	archivo.close()
	print("FALLOS: ", fallos)
	quit(fallos)

func _leer() -> void:
	if not muestrear or Engine.get_process_frames() == frame:
		return
	frame = Engine.get_process_frames()
	var a := pj._arbol
	var palma := c._hueso("LeftHand").distance_to(c._obj_izq.global_position) / c._alto()
	var dedo := c.punta_dedo().distance_to(c.pos_libro()) / c._alto()
	var izq: Transform3D = pj.hueso_ahora("LeftToeBase")
	var der: Transform3D = pj.hueso_ahora("RightToeBase")
	filas.append(Vector4(palma, dedo, izq.origin.y, der.origin.y))
	archivo.store_line(",".join([modo, frame, a.posicion() / maxf(a.largo(), 0.001), palma, dedo, izq.origin.y, der.origin.y]))
