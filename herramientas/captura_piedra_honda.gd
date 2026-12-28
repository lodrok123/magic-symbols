extends "res://herramientas/captura_goblin_tapadero.gd"
## 28/12/2026 · La piedra del hondero de principio a fin, dentro de un nivel real (PtTapadera, con su luz). Deja en output/honda/godot/:
##   piedra_recorrido.png   ocho momentos: zurrón en reposo, sacando, cargada, girando, recién soltada, a media trayectoria, bote y quieta
##   piedra_variantes.png   tres ataques seguidos: la honda tensada (arriba) y el zurrón (abajo)
##   piedra_juego.png       tres instantes del vuelo con la cámara del juego, a su tamaño real
##   gif_piedra/NNN.png     con -Extra gif: tres ataques seguidos de lado, a 20 imágenes por segundo
## CON VENTANA:  powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 captura_piedra_honda -Ventana
## La animación y la piedra avanzan juntas: la piedra no corre sola, la lleva este guion con `avanzar`.

const Piedras = preload("res://jugador/piedras_hondero_3d.gd")
const Vuelo = preload("res://objetos/piedra_honda_3d.gd")
const DESTINO: String = "res://output/honda/godot/"
const TIRO_U: float = 3.5
const ANCHA := Vector2i(1200, 480)

var _pj: Pj3D = null
var _p: Node = null
var _ap: AnimationPlayer = null
var _pos := Vector3.ZERO
var _dir := Vector3.RIGHT
var _tiro: String = ""
var _golpe: float = 0.0


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaPtTapadera.tscn", true)
	if maqueta == null:
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DESTINO))
	_cam_juego = root.get_camera_3d()
	_vp = SubViewport.new()
	_vp.size = CELDA
	_vp.world_3d = root.world_3d
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_vp.add_child(_cam)
	_cam.current = true
	await avanzar_s(1.0)
	var pos := Vector3.ZERO
	for n in get_nodes_in_group("combate3d"):
		var c: Combate3D = n as Combate3D
		if pos == Vector3.ZERO or c.position.z > pos.z:
			pos = c.position
	var casilla: Vector2i = Terreno3D.celda_de(pos)
	for n in get_nodes_in_group("combate3d"):
		var c: Combate3D = n as Combate3D
		c.pj.visible = false
		c.pj.position = Vector3(0.0, -50.0, 0.0)
		c.position = c.pj.position
		c.process_mode = Node.PROCESS_MODE_DISABLED
		c.pj.process_mode = Node.PROCESS_MODE_DISABLED
	_pos = Terreno3D.centro_de(casilla, Terreno3D.y_pies(casilla))
	# Se tira de lado a la cámara, hacia donde no haya muro.
	for d in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK]:
		if Vuelo.Choques.muro_en_vuelo(_pos + Vector3(0.0, 0.8, 0.0), _pos + d * (TIRO_U + 0.7), 0.6).is_empty():
			_dir = d
			break
	var medio := Vector2i(roundi(_dir.x), roundi(_dir.z)) * 2
	colocar_jugador(casilla + medio + Vector2i(0, 2))
	_pj = (maqueta as Node3D).call("_personaje", ["goblin_hondero"], _pos)
	_pj.set_rol_visual("enemigo")
	_pj.mirar(Vector3(0.0, 0.0, 1.0), 1.0)
	await avanzar_s(1.5)
	_p = Piedras.de(_pj)
	_ap = _pj._ap
	_pj.arbol().active = false
	_ap.active = true
	_tiro = _pj.clip_de("attack")
	_golpe = _pj.momento_golpe("attack") * _ap.get_animation(_tiro).length
	var g := Combate3D.new()          # `_foto` pide un Combate3D: uno suelto que solo presta el personaje
	g.pj = _pj
	print("sitio ", casilla, " tira hacia ", _dir, " · piedra ×", _p.en_mano.global_transform.basis.get_scale())

	if "gif" in OS.get_cmdline_user_args():
		await _gif()
	else:
		await _variantes(g)
		await _recorrido(g)
		await _juego()
	_cam_juego.current = false
	_cam.current = true
	g.free()


func _pose(rol: String, t: float) -> void:
	var clip: String = _pj.clip_de(rol)
	_ap.play(clip)
	_ap.seek(minf(t, _ap.get_animation(clip).length - 0.001), true)
	_ap.pause()
	for _i in 8:
		await process_frame


func _girar(d: Vector3) -> void:
	_pj.mirar(d, 1.0)
	await avanzar_s(0.4)


func _lanzar() -> Node3D:
	var v: Node3D = _p.soltar(maqueta as Node3D, _pos + _dir * TIRO_U)
	v.set_process(false)
	print("suelta la ", _p.variante + 1, " · choca: ", not v.choca_en.is_empty())
	return v


## De cerca: el zurrón, o la piedra de la mano.
func _zurron(g: Combate3D) -> Image:
	var c: Vector3 = (_p.en_zurron[1] as Node3D).global_position - _pj.global_position
	return await _foto(g, -15.0, 0.2, 0.22, c.y, Vector3(c.x, 0.0, c.z))


func _variantes(g: Combate3D) -> void:
	var arriba: Array = []
	var abajo: Array = []
	for i in 3:
		await _pose("idle", 0.1)
		await _pose("attack", 0.5)
		await _pose("attack", 1.32)
		var c: Vector3 = _p.en_mano.global_position - _pj.global_position
		arriba.append(await _foto(g, -55.0, 0.15, 0.36, c.y, Vector3(c.x, 0.0, c.z)))
		abajo.append(await _zurron(g))
		await _pose("attack", 2.6)
	_fotos = arriba + abajo
	_destino("piedra_variantes", 3)


func _recorrido(g: Combate3D) -> void:
	_p.variante = -1
	for mi in _p.en_zurron:
		(mi as Node3D).visible = true
	await _pose("idle", 0.1)
	_fotos.append(await _zurron(g))
	for t in [0.6, 0.94, 2.05]:
		await _pose("attack", t)
		_fotos.append(await _foto(g, -35.0, 0.3, 1.25, 0.48))
	await _girar(_dir)
	await _pose("attack", _golpe - 0.01)
	var v: Node3D = _lanzar()
	v.avanzar(0.08)
	await _pose("attack", _golpe + 0.07)
	_fotos.append(await _foto(g, 0.0, 0.35, 1.9, 0.45, _dir * 0.4))
	v.avanzar(0.14)
	await _pose("attack", _golpe + 0.21)
	_fotos.append(await _foto(g, 0.0, 0.35, 3.0, 0.45, _dir * 0.85))
	v.avanzar(TIRO_U / Vuelo.VEL - 0.22 + 0.11)
	await _pose("attack", _golpe + 0.55)
	_fotos.append(await _foto(g, 0.0, 0.45, 0.9, 0.12, _dir * (TIRO_U + 0.25)))
	v.avanzar(0.55)
	await _pose("idle", 0.1)
	_fotos.append(await _foto(g, 0.0, 0.45, 0.6, 0.06, _dir * (TIRO_U + 0.6)))
	print("quieta en ", v.global_position - _pos)
	v.queue_free()
	_destino("piedra_recorrido", 4)
	await _girar(Vector3.BACK)


func _juego() -> void:
	_cam_juego.current = true
	await avanzar_s(2.0)
	await _girar(_dir)
	await _pose("idle", 0.1)
	await _pose("attack", 0.6)
	await _pose("attack", _golpe - 0.01)
	var v: Node3D = _lanzar()
	var fotos: Array[Image] = []
	var t: float = 0.0
	for hasta in [0.09, 0.25, 1.1]:
		v.avanzar(float(hasta) - t)
		t = float(hasta)
		await _pose("attack", _golpe + t)
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		var tam := Vector2i(520, 260)
		var c: Vector2 = root.get_final_transform() * _cam_juego.unproject_position(_pos + _dir * 1.75 + Vector3(0.0, 0.35, 0.0))
		var esquina := Vector2i(clampi(int(c.x) - tam.x / 2, 0, img.get_width() - tam.x), clampi(int(c.y) - tam.y / 2, 0, img.get_height() - tam.y))
		fotos.append(img.get_region(Rect2i(esquina, tam)))
		print("ventana ", img.get_size())
	var hoja := Image.create(520, 260 * 3, false, Image.FORMAT_RGBA8)
	for i in 3:
		hoja.blit_rect(fotos[i], Rect2i(0, 0, 520, 260), Vector2i(0, 260 * i))
	hoja.save_png(ProjectSettings.globalize_path(DESTINO + "piedra_juego.png"))
	v.queue_free()


func _gif() -> void:
	var carpeta: String = ProjectSettings.globalize_path(DESTINO + "gif_piedra/")
	DirAccess.make_dir_recursive_absolute(carpeta)
	for f in DirAccess.get_files_at(carpeta):
		DirAccess.remove_absolute(carpeta + f)
	_vp.size = ANCHA
	await _girar(_dir)
	await _pose("idle", 0.1)
	var centro: Vector3 = _pos + _dir * 2.0 + Vector3(0.0, 0.45, 0.0)
	var lateral: Vector3 = Vector3(0.0, 0.0, 1.0) if absf(_dir.x) > 0.5 else Vector3.RIGHT
	_cam.size = 2.05
	_cam.near = 0.5
	_cam.look_at_from_position(centro + (lateral + _dir * 0.12 + Vector3(0.0, 0.32, 0.0)).normalized() * 4.0, centro)
	var largo: float = _ap.get_animation(_tiro).length
	var piedras: Array = []
	var antes: float = 0.0
	var n: int = int((largo * 3.0 + 0.6) * 20.0)
	for i in n:
		var t: float = i / 20.0
		var vuelta: int = int(t / largo)
		var local: float = fmod(t, largo)
		for v in piedras:
			if is_instance_valid(v):
				v.avanzar(0.05)
		var clip: String = _tiro if vuelta < 3 else _pj.clip_de("idle")
		_ap.play(clip)
		_ap.seek(local if vuelta < 3 else 0.1, true)
		_ap.pause()
		for _k in 2:
			await process_frame
		if vuelta < 3 and antes < _golpe and local >= _golpe:
			var v: Node3D = _lanzar()
			v.avanzar(local - _golpe)
			piedras.append(v)
			await process_frame
		antes = local
		await RenderingServer.frame_post_draw
		_vp.get_texture().get_image().save_png(carpeta + "%03d.png" % i)
	print("gif ", n)


func _destino(nombre: String, columnas: int) -> void:
	var filas: int = ceili(float(_fotos.size()) / columnas)
	var hoja := Image.create(CELDA.x * columnas, CELDA.y * filas, false, Image.FORMAT_RGBA8)
	for i in _fotos.size():
		hoja.blit_rect(_fotos[i], Rect2i(Vector2i.ZERO, CELDA), Vector2i((i % columnas) * CELDA.x, (i / columnas) * CELDA.y))
	hoja.save_png(ProjectSettings.globalize_path(DESTINO + nombre + ".png"))
	print("hoja ", nombre)
	_fotos.clear()
