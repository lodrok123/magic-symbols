extends "res://herramientas/escenario_base.gd"
## Fotos y coste de los muros nuevos de la cueva (laboratorios/SalaPiezasCueva.tscn, que es la escena de la ruta), en los dos modos. Necesita ventana:
##   powershell -File tools\gd_claude.ps1 captura_piezas_cueva -Ventana [-Extra "vista=sala_06"]
## Opciones tras `--`: `vista=<trozo de nombre>` (se puede repetir) saca solo esas vistas; `coste` mide la gráfica; `base` mide la memoria de vídeo y
## lo que tarda en montarse TerrafinaC sin los muros. Sin `vista=` ni `coste`, saca todas las vistas.
## Salida en output/cueva_vestida/: <vista>_ahora.jpg, <vista>_nuevos.jpg y <vista>_hoja.jpg (antes | nuevos).

const DIR := "res://output/cueva_vestida/"
## Las salas que además se miran con la cámara girada media vuelta.
const GIRADAS: Array = [0, 9, 17, 20]
## Salas en las que se mide la gráfica.
const COSTE: Array = [0, 2, 6, 9, 17, 20]

var pz: Node = null        ## el comparador
var muros: Node = null
var _solo: Array = []


func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	Engine.set_meta("lab_sin_raton", true)
	root.size = Vector2i(1440, 810)
	LuzTitila3D.activo = false
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("vista="):
			_solo.append(a.trim_prefix("vista="))
	Flags.nuevo()
	Estado.nuevo()
	if args.has("base"):
		var t0: int = Time.get_ticks_msec()
		var escena: Node = (load("res://escenas/TerrafinaC.tscn") as PackedScene).instantiate()
		escena.get_node("MurosPiezas").activo = false
		root.add_child(escena)
		var lab: Node = escena.get_node("Pasadizo")
		while not lab.lab_listo:
			await process_frame
		for i in 3:
			await process_frame
		print("CARGA sin muros: %d ms" % (Time.get_ticks_msec() - t0))
		for i in 60:
			await process_frame
		print("MEMORIA sin muros: vídeo %.1f MB, texturas %.1f MB" % [_mb(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED), _mb(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)])
		_ok("medida la base", true)
		return
	var t1: int = Time.get_ticks_msec()
	await cargar("res://laboratorios/SalaPiezasCueva.tscn", false)
	pz = maqueta.get_node("PiezasCueva")
	muros = maqueta.get_node("MurosPiezas")
	for i in 4000:
		if pz.listo:
			break
		await process_frame
	_ok("la sala está montada", pz.listo)
	if not pz.listo:
		return
	print("CARGA con muros: %d ms (montaje %d ms)" % [Time.get_ticks_msec() - t1, muros.ms_montaje])
	for n in get_nodes_in_group("combate3d"):
		n.quieto = true
	await avanzar(30)
	print("MEMORIA con muros: vídeo %.1f MB, texturas %.1f MB" % [_mb(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED), _mb(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)])
	_ocultar_ui(root)
	if args.has("coste"):
		await _coste()
		if _solo.is_empty():
			return
	for i in pz.SALAS.size() - 1:
		await _sala(i)
	# Un paso de una casilla con muro al sur: la jugadora tiene que verse entera.
	if _toca("paso_muro_sur"):
		_poner_jugadora(Vector2i(17, 41))
		await avanzar(60)
		await _par("paso_muro_sur", root.get_camera_3d())
	# Forzado: sin abatimiento, un muro tapa a la jugadora y se tiene que abrir el hueco de la oclusión.
	if _toca("tapada"):
		for m in muros.materiales():
			m.set_shader_parameter("abatir", 0.0)
		for par in [["tapada_paso", Vector2i(17, 41)], ["tapada_galeria", Vector2i(25, 42)], ["tapada_braseros", Vector2i(30, 24)]]:
			_poner_jugadora(par[1])
			await avanzar(90)
			await _par(par[0], root.get_camera_3d())
		for m in muros.materiales():
			m.set_shader_parameter("abatir", 1.0)
	# General de todo el mapa, desde arriba.
	var juego: Camera3D = root.get_camera_3d()
	var cam := Camera3D.new()
	root.add_child(cam)
	var S: float = Terreno3D.casilla
	if _toca("general") or _toca("zona"):
		for m in muros.materiales():
			m.set_shader_parameter("abatir", 0.0)
		cam.far = 600.0
		cam.environment = _sin_niebla(juego)
		for v in [["general", Vector2(41.5, 27.0), 150.0], ["zona_oeste", Vector2(17.0, 38.0), 62.0], ["zona_centro", Vector2(42.0, 24.0), 62.0], ["zona_este", Vector2(67.0, 12.0), 60.0]]:
			if not _toca(v[0]):
				continue
			cam.fov = 40.0
			cam.global_position = Vector3(v[1].x * S, Terreno3D.alto_suelo + v[2], v[1].y * S + v[2] * 0.45)
			cam.look_at(Vector3(v[1].x * S, Terreno3D.alto_suelo, v[1].y * S))
			cam.current = true
			await avanzar(8)
			await _par(v[0], cam)
		for m in muros.materiales():
			m.set_shader_parameter("abatir", 1.0)
	juego.current = true
	# La arena, lo último: su presentación se queda con la cámara.
	await _sala(pz.SALAS.size() - 1)
	if _toca("arena_presentacion"):
		_poner_jugadora(Vector2i(73, 8))
		await avanzar(360)
		await _par("arena_presentacion", root.get_camera_3d())


func _sala(i: int) -> void:
	var nombre: String = "sala_%02d" % i
	if _toca(nombre):
		pz.ir(i)
		_poner_jugadora(pz.SALAS[i][1])
		await avanzar(50)
		await _par(nombre, root.get_camera_3d())
	if i in GIRADAS and _toca(nombre + "_girada"):
		_poner_jugadora(pz.SALAS[i][1])
		_girar(180.0)
		await avanzar(60)
		await _par(nombre + "_girada", root.get_camera_3d())
		_girar(0.0)
		await avanzar(40)


func _toca(nombre: String) -> bool:
	if _solo.is_empty():
		return true
	return _solo.any(func(k): return nombre == k or (k.ends_with("*") and nombre.begins_with(k.trim_suffix("*"))))


## Para las vistas desde lejos: el mismo ambiente de la cueva sin niebla (a 150 u la niebla lo tapa todo).
func _sin_niebla(juego: Camera3D) -> Environment:
	var e: Environment = juego.environment if juego.environment != null else root.world_3d.environment
	if e == null:
		e = maqueta.get("_env")
	var copia: Environment = e.duplicate()
	copia.fog_enabled = false
	copia.volumetric_fog_enabled = false
	copia.ambient_light_energy *= 1.6
	return copia


func _par(nombre: String, cam: Camera3D) -> void:
	var fotos: Array = []
	paused = true                                   # las dos fotos, en el mismo instante: misma cámara y mismo momento del jefe
	for modo in [false, true]:
		pz.poner(modo)
		await avanzar(8)
		_ocultar_ui(root)
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.save_jpg(DIR + nombre + ("_nuevos" if modo else "_ahora") + ".jpg", 0.93)
		fotos.append(img)
	paused = false
	var hoja := Image.create(fotos[0].get_width() * 2 + 12, fotos[0].get_height(), false, Image.FORMAT_RGB8)
	hoja.fill(Color.WHITE)
	hoja.blit_rect(fotos[0], Rect2i(Vector2i.ZERO, fotos[0].get_size()), Vector2i.ZERO)
	hoja.blit_rect(fotos[1], Rect2i(Vector2i.ZERO, fotos[1].get_size()), Vector2i(fotos[0].get_width() + 12, 0))
	hoja.save_jpg(DIR + nombre + "_hoja.jpg", 0.9)
	_ok("foto " + nombre, true)


func _coste() -> void:
	var rid: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for i in COSTE:
		pz.ir(i)
		_poner_jugadora(pz.SALAS[i][1])
		await avanzar(60)
		for modo in [false, true, false, true]:
			pz.poner(modo)
			await avanzar(30)
			var suma := 0.0
			for k in 120:
				await process_frame
				suma += RenderingServer.viewport_get_measured_render_time_gpu(rid)
			print("COSTE %-30s %s: GPU %.2f ms · %d triángulos · %d llamadas" % [pz.SALAS[i][0], "nuevos" if modo else "antes ", suma / 120.0,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		_ok("medida " + String(pz.SALAS[i][0]), true)


func _girar(grados: float) -> void:
	for n in [maqueta] + maqueta.find_children("*", "", true, false):
		if "_giro_cam" in n:
			n.set("_giro_cam", grados)
			n.set("_yaw_vista", grados)


func _poner_jugadora(c: Vector2i) -> void:
	colocar_jugador(c)
	maqueta._jugador.position = jugador.position
	maqueta._camara_salto = true


func _mb(cual: int) -> float:
	return RenderingServer.get_rendering_info(cual) / 1048576.0


func _ocultar_ui(n: Node) -> void:
	for h in n.get_children():
		if h is CanvasLayer:
			(h as CanvasLayer).visible = false
		_ocultar_ui(h)
