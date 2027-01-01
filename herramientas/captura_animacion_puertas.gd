extends "res://herramientas/medir_huecos_puertas.gd"
## Cómo se abren y se cierran las puertas: tira de fotos, altura de la hoja en el tiempo, cuándo se libera la casilla y qué suena. No cambia nada.
##   powershell -File tools\gd_claude.ps1 captura_animacion_puertas -Ventana -Extra "nivel=Cueva_Terrafina solo=puerta_1,cats10_verja"
## Salida: output/animacion_puertas/<nivel>_<id>_abre.jpg y _cierra.jpg (ocho fotos, una cada 0,13 s) y líneas ANIM| en la consola.

const SALIDA := "res://output/animacion_puertas/"
const CADA := 4                 ## fotogramas entre fotos (a 30 por segundo)


func _escenario() -> void:
	var solo: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("nivel="):
			nivel = a.trim_prefix("nivel=")
		if a.begins_with("solo="):
			solo = a.trim_prefix("solo=").split(",", false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA))
	Engine.set_meta("lab_sin_raton", true)
	root.size = Vector2i(1280, 720)
	LuzTitila3D.activo = false
	Flags.nuevo()
	Estado.nuevo()
	Sfx.REGISTRAR = true
	Sfx.vaciar_registro()
	var ruta: String = String(OTRAS.get(nivel, Niveles.ESCENAS.get(nivel, "")))
	var tmp: Node = (load(ruta) as PackedScene).instantiate()
	var usar: bool = bool(tmp.get("usar_escena")) if "usar_escena" in tmp else false
	tmp.free()
	await cargar(ruta, usar)
	Niveles.en_curso = true
	var muros: Node = maqueta.find_child("MurosPiezas", true, false)
	if muros != null:
		for i in 6000:
			if bool(muros.get("listo")):
				break
			await process_frame
	for n in get_nodes_in_group("combate3d"):
		n.set("quieto", true)
	await avanzar(60)
	print("ANIM|%s|AL CARGAR suena: %s" % [nivel, _puertas_sonadas()])
	_buscar_puertas()
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 45.0
	var juego: Camera3D = root.get_camera_3d()
	var hechas: int = 0
	for d in puertas:
		if not (d.grupo in ["puerta", "compuerta"]) or not (solo.is_empty() or Array(solo).any(func(s): return String(d.id).contains(s))):
			continue
		hechas += 1
		await _una(d, cam, juego)
	_ok("vistas %d puertas" % hechas, hechas > 0)


func _puertas_sonadas() -> String:
	var r := PackedStringArray()
	for k in Sfx.CONTEO:
		if String(k).contains("puerta") or String(k).contains("reja"):
			r.append("%s ×%d" % [k, Sfx.CONTEO[k]])
	return ", ".join(r) if not r.is_empty() else "nada"


func _mover_puerta(d: Dictionary, abrir: bool) -> void:
	if d.has("cerrojo"):
		d.cerrojo.call("_poner", abrir)
	elif abrir and d.nodo.has_method("abrir_con_llave") and String(d.nodo.get("llave")) != "":
		d.nodo.call("abrir_con_llave")
	else:
		d.nodo.call("abrir" if abrir else "cerrar")


func _una(d: Dictionary, cam: Camera3D, juego: Camera3D) -> void:
	var n: Node3D = d.nodo
	var celda: Vector2i = n.get("celda")
	var hoja: Node3D = n.get("_losa")
	if bool(n.get("abierta")):
		_mover_puerta(d, false)
		await avanzar(60)
	var de: Vector3 = Terreno3D.centro_de(celda, Terreno3D.alto_suelo)
	var ve: Vector3 = n.global_basis.z.normalized()
	# La jugadora, a dos casillas por el lado de la cámara: ilumina y da la escala sin estorbar.
	var lado := Vector2i(int(round(ve.x)), int(round(ve.z)))
	colocar_jugador(celda + lado)
	await avanzar(20)
	var env: Environment = juego.environment
	cam.environment = env
	cam.global_position = de + ve.rotated(Vector3.UP, deg_to_rad(28.0)) * 5.2 + Vector3(0, 3.3, 0)
	cam.look_at(de + Vector3(0, 0.8, 0))
	for sentido in [true, false]:
		cam.current = true
		await avanzar(6)
		Sfx.vaciar_registro()
		var y0: float = hoja.position.y if hoja != null else 0.0
		_mover_puerta(d, sentido)
		var libre_ya: bool = not Terreno3D.bloqueada(celda)
		var fotos: Array = []
		var ys := PackedStringArray()
		for i in 8:
			fotos.append(await _foto_anim())
			ys.append("%.2f" % ((hoja.position.y - y0) if hoja != null else 0.0))
			await avanzar(CADA)
		print("ANIM|%s|%s|%s|%s|casilla libre en el mismo instante: %s|recorrido cada 0,13 s: %s|suena: %s|todo: %s" % [nivel, d.id, d.tipo, "abre" if sentido else "cierra",
			libre_ya, " ".join(ys), _puertas_sonadas(), Sfx.CONTEO])
		_tira(fotos, "%s_%s_%s" % [nivel, d.id, "abre" if sentido else "cierra"])
		await avanzar(40)
	# Andando hacia ella en cuanto se abre: ¿pasa a través de la hoja?
	juego.current = true
	await avanzar(5)
	# Pegada a la hoja, como está quien acaba de tocarla o de pulsar E.
	var pies: float = jugador.global_position.y
	jugador.global_position = Vector3(de.x, pies, de.z) + ve * (Terreno3D.casilla * 0.5 + 0.3)
	await avanzar(5)
	_mover_puerta(d, true)
	mover_hacia(celda - lado, 2.0)
	var alta: float = 0.0
	var cruza: float = -1.0
	for i in 60:
		await process_frame
		var lejos: float = absf((jugador.global_position - de).dot(ve))
		if lejos < 0.3 and hoja != null:
			cruza = float(i) / 30.0 if cruza < 0.0 else cruza
			alta = maxf(alta, 2.1 - absf(hoja.position.y - float(n.get("_y0") if "_y0" in n else 0.0)))
	print("ANIM|%s|%s|ANDANDO: llega a la hoja a los %.2f s y aún asoma %.2f u" % [nivel, d.id, cruza, alta])
	await avanzar(30)


func _foto_anim() -> Image:
	for n in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.resize(560, 315, Image.INTERPOLATE_LANCZOS)
	return img


func _tira(fotos: Array, nombre: String) -> void:
	var hoja := Image.create(4 * 566 - 6, 2 * 321 - 6, false, Image.FORMAT_RGB8)
	hoja.fill(Color.WHITE)
	for i in fotos.size():
		hoja.blit_rect(fotos[i], Rect2i(Vector2i.ZERO, fotos[i].get_size()), Vector2i((i % 4) * 566, (i / 4) * 321))
	hoja.save_jpg(SALIDA + nombre + ".jpg", 0.9)
