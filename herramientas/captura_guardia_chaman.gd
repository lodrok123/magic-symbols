extends "res://herramientas/escenario_base.gd"
## FOTOS DE LA HOJA DE GUARDIA DEL CHAMÁN (31/12/2026), con la cámara de juego en la sala real: el gesto, lo que viaja y la burbuja en el compañero. CON ventana (sin --headless):
##   godot --fixed-fps 30 --resolution 1920x1080 --path . --script res://herramientas/captura_guardia_chaman.gd -- --dir=C:/carpeta/

var _j: Jugador3D = null
var _dir: String = ""


func _pos(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))


## Copia de la cámara de juego (mismo ángulo y lente) centrada en `c`; `zoom` > 1 la acerca.
func _foto(nombre: String, c: Vector3, zoom: float) -> void:
	var juego: Camera3D = root.get_camera_3d()
	var cam: Camera3D = juego.duplicate(0) as Camera3D
	for h in cam.get_children():
		h.free()
	root.add_child(cam)
	cam.global_transform = juego.global_transform
	var frente: Vector3 = -juego.global_transform.basis.z
	var lejos: float = (_j.position - juego.global_position).dot(frente)
	cam.global_position = c + Vector3(0, 0.4, 0) - frente * (lejos / zoom)
	cam.size /= zoom
	cam.make_current()
	await process_frame
	await RenderingServer.frame_post_draw
	var im: Image = root.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.save_jpg(_dir + nombre + ".jpg", 0.93)
	juego.make_current()
	cam.queue_free()
	print("foto %s" % (_dir + nombre + ".jpg"))


func _escenario() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			_dir = a.substr(6)
	if _dir == "":
		_dir = OS.get_user_data_dir() + "/"
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaSalaChaman.tscn", true)
	_j = jugador as Jugador3D
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var ch: Chaman3D = z.nodo("chaman_a") as Chaman3D
	var gs: Array = []
	for n in get_nodes_in_group("combate3d"):
		if n is Combate3D and not (n is Chaman3D):
			gs.append(n)
	for g in gs:
		(g as Combate3D).quieto = true
	ch.quieto = true
	(gs[0] as Combate3D).position = _pos(Vector2i(10, 4))
	(gs[1] as Combate3D).position = _pos(Vector2i(10, 6))
	ch.position = _pos(Vector2i(13, 5))
	ch._cd_ritual = 999.0
	var p: Vector3 = _pos(Vector2i(9, 4))
	_j.pj.position = p
	_j.position = p
	_j.vida = 100000.0
	await avanzar_s(3.0)
	print("guerreros %s %s  chaman %s  ella %s" % [(gs[0] as Combate3D).pj.position, (gs[1] as Combate3D).pj.position, ch.pj.position, _j.position])
	var centro: Vector3 = (_j.position + ch.position) * 0.5
	ch.quieto = false
	var n: int = 0
	while ch.c_estado != "guardando" and n < 150:
		await process_frame
		n += 1
	_ok("empieza la hoja de guardia", ch.c_estado == "guardando")
	var t0: float = reloj.t
	for foto in [["1_gesto", 0.3], ["2_viaja", Chaman3D.GUARDIA_GESTO_S + Chaman3D.GUARDIA_VUELO_S * 0.4], ["3_burbuja", 1.15]]:
		while reloj.t - t0 < float(foto[1]) - 0.001:
			await process_frame
		await _foto(String(foto[0]), centro, 1.1)
	await _foto("4_juego", _j.position, 1.0)
