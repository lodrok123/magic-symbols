extends "res://herramientas/captura_enganche_chaman_druida.gd"
## SECUENCIA DEL CLAVADO DEL CHAMÁN EN SU SALA, con la cámara de juego (27/12/2026): fotos a 0,0 · 0,1 · 0,2 · 0,4 · 0,8 · 1,2 s tras `activar()` en
## docs/capturas/chaman_druida/en_juego/sello_secuencia_*.jpg. CON ventana:
##   godot --fixed-fps 30 --resolution 1920x1080 --path . --script res://herramientas/captura_sello_secuencia.gd
## Con `-- --clips=antes` usa «trazar» + «clavar» (fotos sello_secuencia_antes_*.jpg).

const TIEMPOS: Array = [0.0, 0.1, 0.2, 0.4, 0.8, 1.2]
const TAM: Vector2i = Vector2i(1100, 800)


func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var antes: bool = OS.get_cmdline_user_args().has("--clips=antes")
	Chaman3D.CLIP_TRAZO = "trazar" if antes else "trazar_bajo"
	Chaman3D.CLIP_CLAVAR = "clavar" if antes else "clavar_dos_manos"
	var pre: String = "sello_secuencia_" + ("antes_" if antes else "")
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaSalaChaman.tscn", true)
	_j = jugador as Jugador3D
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var ch: Chaman3D = z.nodo("chaman_a") as Chaman3D
	var gs: Array = _guerreros()
	for g in gs:
		(g as Combate3D).quieto = true
	ch.quieto = true
	ch._interrumpir_todo()
	ch.c_estado = "vigila"
	(gs[0] as Combate3D).position = _pos(Vector2i(13, 5))
	(gs[1] as Combate3D).position = _pos(Vector2i(15, 5))
	for g in gs:
		(g as Combate3D).pj.position = (g as Combate3D).position
	ch.position = _pos(Vector2i(16, 4))
	ch.pj.position = ch.position
	_jugadora(_pos(Vector2i(14, 8)))
	await avanzar_s(3.0)
	ch._cd_ritual = 0.0
	ch.quieto = false
	await _hasta(func() -> bool: return ch.ritual != null and ch.ritual.fase == "clavar", 30.0)
	var runa: RunaSuelo3D = ch.ritual.runa
	var juego: Camera3D = root.get_camera_3d()
	var cam: Camera3D = juego.duplicate(0) as Camera3D
	for h in cam.get_children():
		h.free()
	root.add_child(cam)
	cam.global_transform = juego.global_transform
	var d: Vector3 = ch.position - _j.position
	cam.global_position += Vector3(d.x, 0.0, d.z)
	cam.make_current()
	var k: int = 0
	var t0: float = -1.0
	while k < TIEMPOS.size() and is_instance_valid(runa):
		_sanar()
		await RenderingServer.frame_post_draw
		if not is_instance_valid(runa) or runa.estado != "activa":
			continue
		if t0 < 0.0:
			t0 = runa.t_estado
		if runa.t_estado - t0 >= float(TIEMPOS[k]) - 0.001:
			var im: Image = root.get_texture().get_image()
			var f: float = float(im.get_width()) / root.get_visible_rect().size.x
			var s: Vector2 = cam.unproject_position(runa.global_position + Vector3(0, 0.3, 0)) * f
			var o := Vector2i(clampi(int(s.x) - TAM.x / 2, 0, im.get_width() - TAM.x), clampi(int(s.y) - TAM.y / 2, 0, im.get_height() - TAM.y))
			var r: Image = im.get_region(Rect2i(o, TAM))
			r.convert(Image.FORMAT_RGB8)
			var nombre: String = pre + "%02d" % roundi(float(TIEMPOS[k]) * 10.0)
			r.save_jpg(ProjectSettings.globalize_path(DIR + nombre + ".jpg"), 0.92)
			print("foto %s  t=%.3f radio %.2f (trazo %.2f, alto chaman %.2f) escala %.2f" % [nombre, runa.t_estado, runa.radio, runa.radio_trazo, ch.pj.alto_modelo() * ch.pj.scale.y, runa.escala_dibujo])
			k += 1
