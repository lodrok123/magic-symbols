extends "res://herramientas/medir_gpu_multimallas.gd"
## 26/12/2026 · QUÉ PARTE DEL SUELO CUESTA: triángulos, sombra o píxeles (shader). CON VENTANA; un minuto y medio, casi todo de carga:
##   godot --path . --resolution 1600x900 -s res://herramientas/medir_gpu_suelo.gd -- [escena=res://escenas/Bosque01C.tscn] [volcar=C:/ruta/suelo.gdshader] [probar=C:/ruta/otro.gdshader] [estados]
## Alterna A/B en la misma partida, así que vale aunque haya otras cosas en marcha. «ahorra» = lo que baja la GPU con cada cambio.
## `volcar` guarda el shader final del suelo (se monta por trozos en presentacion/acabado_bosque/). `probar` pone ese archivo en su lugar, mide lo que ahorra y
## compara las dos imágenes con el tiempo parado. `estados` llena antes de estados del suelo las casillas de alrededor.
## Resultado del 26/12 (Bosque 01, RTX 4070 portátil, 1600 x 900): el shader del suelo son unos 7 ms de 18. Los triángulos, nada: repartir el suelo en bloques de
## 8 x 8 casillas para descartar los de fuera de cuadro (se probó) no bajó ni 0,1 ms.

func _alterna(poner: Callable) -> Vector2:
	var v: Array = [[], []]
	for k in 8:
		poner.call(k % 2 == 1)
		for _i in 6:
			await process_frame
		for _i in 20:
			await process_frame
			v[k % 2].append(RenderingServer.viewport_get_measured_render_time_gpu(_vp))
	poner.call(false)
	return Vector2(_med(v[0]), _med(v[1]))


func _prueba(nombre: String, poner: Callable) -> void:
	var r: Vector2 = await _alterna(poner)
	print("@@%-34s %.2f -> %.2f ms   ahorra %.2f" % [nombre, r.x, r.y, r.x - r.y])


func _foto() -> Image:
	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


## (% de píxeles con más de 2/255 de diferencia, peor diferencia, diferencia media)
func _distintos(a: Image, b: Image) -> Vector3:
	a.convert(Image.FORMAT_RGB8)
	b.convert(Image.FORMAT_RGB8)
	var da: PackedByteArray = a.get_data()
	var db: PackedByteArray = b.get_data()
	var n: int = 0
	var peor: int = 0
	var suma: float = 0.0
	for i in range(0, da.size(), 3):
		var d: int = maxi(absi(da[i] - db[i]), maxi(absi(da[i + 1] - db[i + 1]), absi(da[i + 2] - db[i + 2])))
		n += 1 if d > 2 else 0
		peor = maxi(peor, d)
		suma += d
	var px: float = float(da.size()) / 3.0
	return Vector3(100.0 * float(n) / px, float(peor), suma / px)


func _escenario() -> void:
	var escena: String = "res://escenas/Bosque01C.tscn"
	var volcar: String = ""
	var probar: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("escena="):
			escena = a.trim_prefix("escena=")
		elif a.begins_with("volcar="):
			volcar = a.trim_prefix("volcar=")
		elif a.begins_with("probar="):
			probar = a.trim_prefix("probar=").split(",")
	Engine.set_meta("lab_sin_raton", true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await cargar(escena)
	if maqueta == null:
		return
	Engine.max_fps = 0
	_vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	await avanzar(90)
	var suelo: Array = []
	var mat: ShaderMaterial = null
	for mi: MultiMeshInstance3D in maqueta.find_children("*", "MultiMeshInstance3D", true, false):
		if mi.multimesh == null or mi.multimesh.mesh == null or absf(mi.multimesh.mesh.get_aabb().size.x - 2.3) > 0.02:
			continue
		suelo.append(mi)
		var m: ShaderMaterial = mi.multimesh.mesh.surface_get_material(0) as ShaderMaterial
		if m != null and (mat == null or m.shader.code.length() > mat.shader.code.length()):
			mat = m
	if mat == null:
		_ok("1 el suelo tiene shader", false, "no lo encuentro")
		return
	print("@@ESCENA %s  piezas de suelo %d  shader de %d letras y %d lecturas de textura" % [escena, suelo.size(), mat.shader.code.length(), mat.shader.code.count("texture(")])
	if volcar != "":
		var f: FileAccess = FileAccess.open(volcar, FileAccess.WRITE)
		f.store_string(mat.shader.code)
		f.close()
		for u in mat.shader.get_shader_uniform_list():
			print("@@U %s = %s" % [u["name"], str(mat.get_shader_parameter(u["name"])).left(70)])
	if probar.is_empty():
		await _prueba("ocultar el suelo", func(si: bool) -> void:
			for b in suelo: b.visible = not si)
		await _prueba("sin sombra del suelo", func(si: bool) -> void:
			for b in suelo: b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if si else GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
		var liso := StandardMaterial3D.new()
		liso.albedo_color = Color(0.3, 0.4, 0.2)
		await _prueba("material liso con la misma luz", func(si: bool) -> void:
			for b in suelo: b.material_override = liso if si else null)
	if OS.get_cmdline_user_args().has("estados"):
		# casillas quemadas, mojadas, heladas, con escombro y con baba delante de la jugadora, sueltas y en bloque, para ver también sus filos
		var c0: Vector2i = Terreno3D.celda_de(jugador.global_position)
		var tipos: Array = [EstadosSuelo3D.QUEMADA, EstadosSuelo3D.MOJADA, EstadosSuelo3D.HELADA, EstadosSuelo3D.ESCOMBRO, EstadosSuelo3D.PEGAJOSA]
		var puestas: int = 0
		for x in range(-7, 8):
			for z in range(-5, 5):
				if posmod(x, 3) == 2 or posmod(z, 4) == 3:
					continue
				if Terreno3D.estados.poner(c0 + Vector2i(x, z), tipos[posmod(floori(x / 3.0), 5)], true, 1.0, 600.0):
					puestas += 1
		print("@@casillas con estado: %d" % puestas)
		await avanzar(60)
	var antes: Shader = mat.shader
	for ruta in probar:
		var otro := Shader.new()
		otro.code = FileAccess.get_file_as_string(ruta)
		mat.shader = otro
		await avanzar(60)
		await _prueba(ruta.get_file(), func(si: bool) -> void: mat.shader = otro if si else antes)
		Engine.time_scale = 0.0
		paused = true
		var f1: Image = await _foto()
		mat.shader = otro
		var f2: Image = await _foto()
		mat.shader = antes
		paused = false
		Engine.time_scale = 1.0
		var d: Vector3 = _distintos(f1, f2)
		print("@@    imagen: %.3f %% de píxeles distintos, peor %d/255, media %.3f" % [d.x, int(d.y), d.z])
		f1.save_png(ruta.get_basename() + "_antes.png")
		f2.save_png(ruta.get_basename() + "_despues.png")
	print("@@FIN")
	quit()
