extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · Hojas de la tapadera al rojo (Escudo3D «METAL AL ROJO») en PtEscudos, en docs/capturas/tapadera/. CON VENTANA:
##   tools\Godot_v4.7.2-stable_win64.exe --path . --script res://herramientas/captura_tapadera_calor.gd --log-file <ruta>

const SALIDA: String = "res://docs/capturas/tapadera/"
const CELDA := Vector2i(400, 420)

var _cam: Camera3D = null
var _cam_juego: Camera3D = null
var _fotos: Array = []


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaPtEscudos.tscn", true)
	if maqueta == null:
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA))
	_cam_juego = root.get_camera_3d()
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	maqueta.add_child(_cam)
	await avanzar_s(1.0)

	var g := await _nuevo(Vector2i(9, 38))
	var e: Escudo3D = g.escudo
	# 1 · se calienta
	for meta in [0.0, 0.2, 0.4, 0.62, 0.82, 0.97]:
		while e.calor < float(meta) - 0.001 and e.estado == "entero":
			g.calentar(minf(1.0 / 30.0, (float(meta) - e.calor) * Escudo3D.T_AL_ROJO), "fuego")
			await process_frame
		await _foto(g.position, 1.5)
	_hoja("calienta")
	# 2 · la suelta
	g.calentar(0.2, "fuego")
	var t0: float = reloj.t
	for t in [0.04, 0.18, 0.32, 0.6, 0.95, 1.8]:
		while reloj.t - t0 < float(t):
			await process_frame
		await _foto(g.position + Vector3(0.45, 0.0, 0.0), 2.3)
	_hoja("suelta")
	var s: TapaderaSuelo3D = e.quieto_en_suelo()
	# 3 · la recoge
	await _foto(s.global_position.lerp(g.position, 0.5), 2.3)
	s.calor = 0.0
	s.pieza.poner_calor(0.0)
	while e._recoge_t <= 0.0 and e.estado == "suelto":
		await process_frame
	var centro: Vector3 = s.global_position.lerp(g.position, 0.5)
	t0 = reloj.t
	for t in [0.12, 0.35, 0.6, 0.82, 1.3]:
		while reloj.t - t0 < float(t):
			await process_frame
		await _foto(centro, 2.3)
	_hoja("recoge")
	# 4 · vapor
	g = await _nuevo(Vector2i(5, 38))
	e = g.escudo
	e.mantener_caliente = true
	await avanzar_s(0.5)
	await _foto(g.position, 2.0)
	g.on_spell_hit(load("res://nucleo/water_rune.tres"), Vector3(0.0, 0.0, -1.0))
	t0 = reloj.t
	for t in [0.06, 0.2, 0.5, 1.0, 1.9]:
		while reloj.t - t0 < float(t):
			await process_frame
		await _foto(g.position, 2.0)
	_hoja("vapor")
	# 5 · a la cámara del juego
	g = await _nuevo(Vector2i(13, 38))
	colocar_jugador(Vector2i(13, 39))             # más cerca: la cámara del juego la sigue y con dos casillas el goblin quedaba en el borde
	e = g.escudo
	_cam_juego.current = true
	await avanzar_s(1.5)
	for meta in [0.0, 0.4, 0.7, 0.97]:
		while e.calor < float(meta) - 0.001 and e.estado == "entero":
			g.calentar(minf(1.0 / 30.0, (float(meta) - e.calor) * Escudo3D.T_AL_ROJO), "fuego")
			await process_frame
		await _foto_juego(g.position)
	g.calentar(0.2, "fuego")
	await avanzar_s(1.0)
	await _foto_juego(g.position)
	await avanzar_s(4.5)
	await _foto_juego(g.position)
	_hoja("camara_juego")


func _nuevo(casilla: Vector2i) -> Combate3D:
	for n in get_nodes_in_group("combate3d"):
		var viejo: Combate3D = n as Combate3D
		if viejo != null and viejo.pj != null and is_instance_valid(viejo.pj) and viejo.pj.visible:
			viejo.pj.position = Vector3(0.0, -50.0, 0.0)
			viejo.position = viejo.pj.position
			viejo.pj.visible = false
			viejo.process_mode = Node.PROCESS_MODE_DISABLED
			viejo.pj.process_mode = Node.PROCESS_MODE_DISABLED
	await avanzar(3)
	colocar_jugador(casilla + Vector2i(0, 2))
	var g: Combate3D = Escudo3D.invocar_goblin_escudo(maqueta as Node3D, Terreno3D.centro_de(casilla, Terreno3D.y_pies(casilla)), jugador as Jugador3D, lanzador, "metal")
	g.quieto = true
	g.mirada = Vector3(0.0, 0.0, 1.0)
	g.pj.mirar(g.mirada, 1.0)
	g.health = 1000.0
	g.vida_max = 1000.0
	await avanzar_s(1.0)
	return g


func _capas(ver: bool) -> void:
	for n in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = ver


## Primer plano: tres cuartos desde delante, `alto` u de encuadre vertical.
func _foto(centro: Vector3, alto: float) -> void:
	_cam.current = true
	_cam.size = alto
	var c: Vector3 = centro + Vector3(0.0, 0.4, 0.0)
	_cam.look_at_from_position(c + Vector3(0.55, 0.55, 0.75).normalized() * 3.2, c)
	_capas(false)
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	var lado: int = img.get_height()
	var ancho: int = lado * CELDA.x / CELDA.y
	var trozo: Image = img.get_region(Rect2i((img.get_width() - ancho) / 2, 0, ancho, lado))
	trozo.resize(CELDA.x, CELDA.y, Image.INTERPOLATE_LANCZOS)
	_fotos.append(trozo)


## La cámara del juego, recortada alrededor del goblin sin ampliar (píxel a píxel).
func _foto_juego(centro: Vector3) -> void:
	_cam_juego.current = true
	_capas(false)
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	var p: Vector2 = root.get_final_transform() * _cam_juego.unproject_position(centro + Vector3(0.0, 0.3, 0.0))
	var esquina := Vector2i(clampi(int(p.x) - CELDA.x / 2, 0, img.get_width() - CELDA.x), clampi(int(p.y) - CELDA.y / 2, 0, img.get_height() - CELDA.y))
	_fotos.append(img.get_region(Rect2i(esquina, CELDA)))


func _hoja(nombre: String) -> void:
	var hoja := Image.create(CELDA.x * 3, CELDA.y * 2, false, Image.FORMAT_RGBA8)
	for i in range(mini(_fotos.size(), 6)):
		hoja.blit_rect(_fotos[i], Rect2i(Vector2i.ZERO, CELDA), Vector2i((i % 3) * CELDA.x, (i / 3) * CELDA.y))
	hoja.save_png(ProjectSettings.globalize_path(SALIDA + nombre + ".png"))
	print("hoja ", nombre)
	_fotos.clear()
