extends "res://herramientas/captura_tanda_reactivos.gd"
## 13/12/2026 · FOTOS DE UN REACTIVO EN VARIOS MOMENTOS. Como `captura_tanda_reactivos.gd`, pero con un solo sello y una secuencia de pasos que se
## dan por argumentos, para ver reacciones que duran (arder, derrumbarse, enfriarse). NECESITA VENTANA.
##   godot --fixed-fps 30 --path . --script res://herramientas/captura_reactivo_secuencia.gd -- <sello> <paso> [<paso>…]
## Pasos:
##   fuego | agua | tierra | E | pulso | reposo     el estímulo, como en la matriz (desde la casilla `desde` del sello)
##   espera:<s>                                     deja pasar segundos
##   foto:<nombre>                                  guarda output/matriz_reactivos/sec_<sello>_<nombre>.jpg
##   ancho:<casillas>                               ancho que encuadra la foto (3.4 por defecto)
##   pisar                                          pone a la jugadora ENCIMA de la pieza
##   junto                                          pone a la jugadora pegada a la pieza (lado `desde`)
##   var:<nombre>                                   imprime esa variable del nodo de la pieza
##   vida                                           imprime la vida de la jugadora

var _ancho: float = ANCHO_CASILLAS


func _escenario() -> void:
	kit_de_pruebas = true
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 2:
		_ok("0 argumentos: <sello> <paso>…", false)
		return
	var indice: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(INDICE))
	var sello: Dictionary = {}
	for s in indice["sellos"]:
		if String(s["nombre"]) == args[0]:
			sello = s
	_ok("0 el sello existe", not sello.is_empty(), args[0])
	if sello.is_empty():
		return
	root.get_window().size = Vector2i(1600, 900)
	Flags.nuevo()
	Estado.nuevo()
	await cargar(ESCENA, false, 3000)
	_z = maqueta.get_node_or_null("Puzles") as Puzle3D
	var n: int = 0
	while _z != null and not _z.listo and n < 3000:
		await process_frame
		n += 1
	_ok("0 el puzle del muestrario está montado", _z != null and _z.listo)
	if _z == null:
		return
	await avanzar_s(3.0)
	_indexar(maqueta)
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	var obj := Vector2i(int(sello["obj"][0]), int(sello["obj"][1]))
	var desde := Vector2i(int(sello["desde"][0]), int(sello["desde"][1]))
	var nodo: Variant = _nodo_de(sello)
	jugador.set("vida", 9999.0)
	colocar_jugador(desde)
	await avanzar_s(1.4)
	for i in range(1, args.size()):
		var paso: String = args[i]
		if paso.begins_with("espera:"):
			await avanzar_s(float(paso.trim_prefix("espera:")))
		elif paso.begins_with("ancho:"):
			_ancho = float(paso.trim_prefix("ancho:"))
		elif paso.begins_with("foto:"):
			await _foto_sec("%s/sec_%s_%s.jpg" % [DIR_SALIDA, args[0], paso.trim_prefix("foto:")], obj)
		elif paso == "pisar":
			colocar_jugador(obj)
		elif paso == "junto":
			var hacia: Vector3 = (Terreno3D.centro_de(desde, 0.0) - Terreno3D.centro_de(obj, 0.0)).normalized()
			var p: Vector3 = Terreno3D.centro_de(obj, Terreno3D.y_pies(desde)) + hacia * (Terreno3D.casilla * 0.62)
			var pj: Node3D = jugador.get("pj") as Node3D
			if pj != null:
				pj.position = p
			jugador.position = p
		elif paso.begins_with("var:"):
			var vn: String = paso.trim_prefix("var:")
			print("VAR %s = %s" % [vn, str((nodo as Node).get(vn)) if is_instance_valid(nodo) else "(pieza liberada)"])
		elif paso == "vida":
			print("VIDA %s" % str(jugador.get("vida")))
		else:
			var salio: bool = await _estimular(paso, obj, desde)
			print("ESTIMULO %s salio=%s" % [paso, str(salio)])
		print("paso %s" % paso)
	_ok("1 secuencia hecha", true)


func _foto_sec(ruta: String, obj: Vector2i) -> void:
	var cj: Camera3D = maqueta.get("_camara") as Camera3D
	var cam := Camera3D.new()
	cam.projection = cj.projection
	cam.near = cj.near
	cam.far = cj.far * 2.0
	cam.fov = cj.fov
	maqueta.add_child(cam)
	cam.global_transform = cj.global_transform
	var centro: Vector3 = Terreno3D.centro_de(obj, Terreno3D.y_pies(obj) + 0.6)
	var adelante: Vector3 = -cj.global_basis.z
	var ancho: float = Terreno3D.casilla * _ancho
	if cj.projection == Camera3D.PROJECTION_ORTHOGONAL:
		cam.size = ancho * 9.0 / 16.0
		cam.global_position = centro - adelante * 40.0
	else:
		cam.global_position = centro - adelante * (ancho * 0.5 / (tan(deg_to_rad(cj.fov) * 0.5) * 16.0 / 9.0))
	cam.current = true
	await avanzar(2)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	cam.queue_free()
	cj.current = true
	img.resize(ANCHO_FOTO, int(round(float(ANCHO_FOTO) * float(img.get_height()) / float(img.get_width()))), Image.INTERPOLATE_LANCZOS)
	img.save_jpg(ProjectSettings.globalize_path(ruta), 0.85)
