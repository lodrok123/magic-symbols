extends "res://herramientas/medir_huecos_puertas.gd"
## Fotos de las siete puertas del Bosque 01, cerradas y abiertas, con las dos cámaras de `medir_huecos_puertas` (de frente y de cerca | la de juego).
## Salida: output/cierre_recintos/<puerta>_cerrada.jpg y _abierta.jpg.
##   powershell -File tools\gd_claude.ps1 captura_cierre_recintos -Ventana

const SALIDA := "res://output/cierre_recintos/"
const CUALES: Array = ["cerrojo_7_puerta_18_44", "cerrojo_7_puerta_22_35", "cerrojo_7_puerta_14_35", "cerrojo_13_puerta_16_17", "cerrojo_13_puerta_25_9", "cats9_puerta", "cats11_puerta"]


func _escenario() -> void:
	nivel = "Bosque01Prototipo01"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA))
	Engine.set_meta("lab_sin_raton", true)
	root.size = Vector2i(1440, 810)
	LuzTitila3D.activo = false
	Flags.nuevo()
	Estado.nuevo()
	var tmp: Node = (load(String(Niveles.ESCENAS[nivel])) as PackedScene).instantiate()
	var usar: bool = bool(tmp.get("usar_escena")) if "usar_escena" in tmp else false
	tmp.free()
	await cargar(String(Niveles.ESCENAS[nivel]), usar)
	Niveles.en_curso = true
	for n in get_nodes_in_group("combate3d"):
		n.set("quieto", true)
	await avanzar(90)
	_buscar_puertas()
	var inicio: Vector2i = Terreno3D.celda_de(jugador.position)
	await _cerrar_todas()
	# las hojas de las matas las pone el acabado del bosque por hilos, en reloj de pared: sin esperar, la foto sale con el seto pelado
	var pared: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - pared < 25000:
		await process_frame
	var hechas := 0
	for d in puertas:
		if not String(d.id) in CUALES:
			continue
		_situar(d)
		_lado_llegada(d, inicio)
		if d.has("cerrojo"):
			d.cerrojo.set_process(false)
		await _fotografiar(d, false)
		await _fotografiar(d, true)
		hechas += 1
	_ok("fotos de las siete puertas", hechas == CUALES.size(), "%d" % hechas)


func _fotografiar(d: Dictionary, abierta: bool) -> void:
	var S: float = Terreno3D.casilla
	_sin_interfaz(root)
	var fwd: Vector3 = d.normal
	d.nodo.call("poner", abierta)
	_poner(_sitio(d, -S * 0.9), fwd)
	await avanzar(90)
	if _esta_abierta(d) != abierta:
		d.nodo.call("poner", abierta)
		await avanzar(90)
	var juego: Camera3D = root.get_camera_3d()
	var trozos: Array = []
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 45.0
	if juego != null and juego.environment != null:
		cam.environment = juego.environment
	cam.global_position = d.centro - fwd * 3.9 + Vector3.UP * 3.0
	cam.look_at(d.centro + Vector3.UP * 0.9)
	for c in [cam, juego]:
		if c == null:
			continue
		c.current = true
		await avanzar(6)
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		var pto: Vector2 = c.unproject_position(d.centro + Vector3.UP * 0.9)
		pto *= Vector2(img.get_size()) / root.get_visible_rect().size
		var tam := Vector2i(640, 460)
		var org := Vector2i(clampi(int(pto.x) - tam.x / 2, 0, img.get_width() - tam.x), clampi(int(pto.y) - tam.y / 2, 0, img.get_height() - tam.y))
		trozos.append(img.get_region(Rect2i(org, tam)))
	cam.queue_free()
	var hoja := Image.create(648 * trozos.size(), 460, false, trozos[0].get_format())
	hoja.fill(Color.WHITE)
	for i in trozos.size():
		hoja.blit_rect(trozos[i], Rect2i(0, 0, 640, 460), Vector2i(648 * i, 0))
	hoja.save_jpg(SALIDA + "%s_%s.jpg" % [d.id, "abierta" if abierta else "cerrada"], 0.9)
	if d.has("cerrojo") or d.grupo == "puerta":
		d.nodo.call("poner", false)
		await avanzar(60)
