extends "res://herramientas/escenario_base.gd"
## Fotos y coste de la sala de prueba de las piezas de cueva (laboratorios/SalaPiezasCueva.tscn), en los dos modos. Necesita ventana:
##   godot --path . --resolution 1440x810 --fixed-fps 30 --script res://herramientas/captura_piezas_cueva.gd
## Opciones tras `--`: `base` = mide solo la memoria de vídeo de TerrafinaC sin las piezas; `rapido` = sin medir el coste de gráfica.
## Salida en output/sala_piezas_cueva/: <vista>_ahora.jpg, <vista>_nuevos.jpg y <vista>_hoja.jpg (ahora | nuevos).

const DIR := "res://output/sala_piezas_cueva/"
## Vistas con la cámara del juego: la jugadora en esa casilla.
const DEL_JUEGO: Array = [Vector2i(22, 40), Vector2i(25, 37), Vector2i(30, 36), Vector2i(26, 41), Vector2i(21, 35)]
## Vistas propias: [nombre, punto de mira (casillas x, alto u, casillas z), cámara (casillas x, alto u, casillas z), campo].
const PROPIAS: Array = [
	["general", Vector3(26.0, 0.5, 38.2), Vector3(26.0, 26.0, 48.5), 55.0],
	["colada", Vector3(25.5, 1.4, 34.0), Vector3(24.6, 3.6, 37.0), 50.0],
	["vagoneta_portico", Vector3(30.4, 1.2, 34.6), Vector3(28.4, 4.6, 38.2), 50.0],
	["oeste", Vector3(20.0, 1.0, 38.5), Vector3(25.5, 6.5, 40.5), 55.0],
	["este", Vector3(32.0, 1.0, 37.5), Vector3(26.5, 6.5, 40.0), 55.0],
]
const SUR: Array = [Vector2i(22, 42), Vector2i(26, 42), Vector2i(30, 42), Vector2i(26, 40)]
const COSTE: Array = [Vector2i(22, 40), Vector2i(25, 37)]

var pz: Node = null


func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	Engine.set_meta("lab_sin_raton", true)
	root.size = Vector2i(1440, 810)
	LuzTitila3D.activo = false
	var args := OS.get_cmdline_user_args()
	Flags.nuevo()
	Estado.nuevo()
	if args.has("base"):
		await cargar("res://escenas/TerrafinaC.tscn", false)
		var lab: Node = maqueta.get_node("Pasadizo")
		for i in 2000:
			if lab.lab_listo:
				break
			await process_frame
		await avanzar(60)
		print("MEMORIA sin piezas: vídeo %.1f MB, texturas %.1f MB" % [_mb(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED), _mb(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)])
		_ok("medida la base", true)
		return
	await cargar("res://laboratorios/SalaPiezasCueva.tscn", false)
	pz = maqueta.get_node("PiezasCueva")
	for i in 2000:
		if pz.listo:
			break
		await process_frame
	_ok("la sala está montada", pz.listo)
	if not pz.listo:
		return
	for n in get_nodes_in_group("combate3d"):
		n.quieto = true
	await avanzar(30)
	print("MEMORIA con piezas: vídeo %.1f MB, texturas %.1f MB" % [_mb(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED), _mb(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)])
	for f in pz.puestas:
		var c: AABB = pz.caja(f[0])
		print("PIEZA %-22s invade %.2f u · arriba %.2f u · abajo %.2f u" % [f[0].name, pz.invasion(f[0]), c.end.y - Terreno3D.alto_suelo, c.position.y - Terreno3D.alto_suelo])
	_ocultar_ui(root)
	var n := 0
	for casilla in DEL_JUEGO:
		_poner_jugadora(casilla)
		await avanzar(40)
		await _par("v%d_%d_%d" % [n, casilla.x, casilla.y], root.get_camera_3d())
		n += 1
	# Mirando al sur: la cámara del juego girada media vuelta.
	_poner_jugadora(Vector2i(26, 40))
	_girar(180.0)
	await avanzar(60)
	await _par("sur_girada_26_40", root.get_camera_3d())
	_girar(0.0)
	await avanzar(60)
	# Junto al muro sur con la cámara de siempre: la jugadora y el suelo tienen que verse.
	for casilla in SUR:
		_poner_jugadora(casilla)
		await avanzar(60)
		await _par("surn_%d_%d" % [casilla.x, casilla.y], root.get_camera_3d())
	_poner_jugadora(Vector2i(24, 39))
	var juego: Camera3D = root.get_camera_3d()
	var cam := Camera3D.new()
	root.add_child(cam)
	var S: float = Terreno3D.casilla
	# En las vistas propias el abatimiento (pensado para la cámara del juego) aplastaría justo lo que se quiere mirar.
	for m in pz._materiales.values():
		m.set_shader_parameter("abatir", 0.0)
	for v in PROPIAS:
		cam.fov = v[3]
		cam.global_position = Vector3(v[2].x * S, Terreno3D.alto_suelo + v[2].y, v[2].z * S)
		cam.look_at(Vector3(v[1].x * S, Terreno3D.alto_suelo + v[1].y, v[1].z * S))
		cam.current = true
		await avanzar(8)
		await _par(v[0], cam)
	juego.current = true
	if not args.has("rapido"):
		await _coste()


func _par(nombre: String, cam: Camera3D) -> void:
	var fotos: Array = []
	for modo in [false, true]:
		pz.poner(modo)
		await avanzar(8)
		_ocultar_ui(root)
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.save_jpg(DIR + nombre + ("_nuevos" if modo else "_ahora") + ".jpg", 0.93)
		fotos.append(img)
		await _colores(nombre + (" nuevos" if modo else " ahora "), img, cam)
	var hoja := Image.create(fotos[0].get_width() * 2 + 12, fotos[0].get_height(), false, Image.FORMAT_RGB8)
	hoja.fill(Color.WHITE)
	hoja.blit_rect(fotos[0], Rect2i(Vector2i.ZERO, fotos[0].get_size()), Vector2i.ZERO)
	hoja.blit_rect(fotos[1], Rect2i(Vector2i.ZERO, fotos[1].get_size()), Vector2i(fotos[0].get_width() + 12, 0))
	hoja.save_jpg(DIR + nombre + "_hoja.jpg", 0.9)
	_ok("foto " + nombre, true)


## Color medio en pantalla de los muros (lo que está en la capa 5, sacado con una máscara) y de lo demás de la mitad central.
func _colores(nombre: String, foto: Image, cam: Camera3D) -> void:
	var mascara := Environment.new()
	mascara.background_mode = Environment.BG_COLOR
	mascara.background_color = Color(1, 0, 1)
	var antes_env: Environment = cam.environment
	var antes_capas: int = cam.cull_mask
	cam.environment = mascara
	cam.cull_mask = 1 << 4
	await avanzar(2)
	await RenderingServer.frame_post_draw
	var m: Image = root.get_texture().get_image()
	cam.environment = antes_env
	cam.cull_mask = antes_capas
	await avanzar(2)
	var muro := Vector3.ZERO
	var nm := 0
	var resto := Vector3.ZERO
	var nr := 0
	var w := foto.get_width()
	var h := foto.get_height()
	for y in range(0, h, 4):
		for x in range(0, w, 4):
			var k: Color = m.get_pixel(x, y)
			var c: Color = foto.get_pixel(x, y)
			if not (k.r > 0.9 and k.g < 0.1 and k.b > 0.9):
				muro += Vector3(c.r, c.g, c.b)
				nm += 1
			elif x > w / 4 and x < w * 3 / 4 and y > h / 3 and y < h * 5 / 6:
				resto += Vector3(c.r, c.g, c.b)
				nr += 1
	muro *= 255.0 / maxi(nm, 1)
	resto *= 255.0 / maxi(nr, 1)
	print("COLOR %-28s muros (%d, %d, %d) en %.0f %% de la foto · suelo y resto (%d, %d, %d)" % [nombre, muro.x, muro.y, muro.z, 100.0 * nm / float(nm + (w / 4) * (h / 4) - nm), resto.x, resto.y, resto.z])


func _coste() -> void:
	var rid: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for v in [[COSTE[0], 0.0], [COSTE[1], 0.0], [Vector2i(26, 40), 180.0]]:
		var casilla: Vector2i = v[0]
		_girar(v[1])
		_poner_jugadora(casilla)
		await avanzar(60)
		for modo in [false, true, false, true]:
			pz.poner(modo)
			await avanzar(30)
			var suma := 0.0
			for i in 120:
				await process_frame
				suma += RenderingServer.viewport_get_measured_render_time_gpu(rid)
			print("COSTE (%d,%d) giro %d %s: GPU %.2f ms · %d triángulos · %d llamadas" % [casilla.x, casilla.y, v[1], "nuevos" if modo else "ahora ", suma / 120.0,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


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
