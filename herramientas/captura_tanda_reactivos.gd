extends "res://herramientas/escenario_matriz_reactivos.gd"
## 12/12/2026 · FOTOS DE LA TANDA «reactivos» del laboratorio de conceptos (docs/PLAN_REACTIVOS_2026-12-12.md, fase 3). Recorre los sellos del
## muestrario y guarda en docs/conceptos/reactivos/:
##   <sello>.jpg              la pieza como está al llegar (nivel 1 del lab);
##   juego/<sello>.jpg        la pieza dos segundos después de recibir el primer estímulo de la demo al que reacciona según la matriz medida
##   juego/<sello>_cerca.jpg  (fuego, agua, tierra, E o pulso, por ese orden); la misma foto con los dos nombres que pide el lab (nivel 2, tecla J).
## Las piezas que no reaccionan a nada no tienen foto de «después». NECESITA VENTANA y la matriz ya medida (output/matriz_reactivos/matriz.json).
##   godot --path . --script res://herramientas/captura_tanda_reactivos.gd [-- <sello> ...]

const DIR_TANDA: String = "res://docs/conceptos/reactivos"
const MATRIZ: String = "res://output/matriz_reactivos/matriz.json"
const ORDEN: Array = ["fuego", "agua", "tierra", "E", "pulso"]
const ANCHO_FOTO: int = 1024
const ANCHO_CASILLAS: float = 3.4


func _escenario() -> void:
	kit_de_pruebas = true
	var solo: PackedStringArray = OS.get_cmdline_user_args()
	var indice: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(INDICE))
	_ok("0 la matriz está medida", FileAccess.file_exists(MATRIZ))
	if not FileAccess.file_exists(MATRIZ):
		return
	var con: Dictionary = {}
	for f in (JSON.parse_string(FileAccess.get_file_as_string(MATRIZ)) as Dictionary)["filas"]:
		for e in ORDEN:
			var r: String = String((f["resumen"] as Dictionary).get(e, "—"))
			if not r.begins_with("—") and not r.begins_with("NO MEDIDO") and not r.begins_with("sin medir"):
				con[String(f["nombre"])] = e
				break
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
	for c in root.find_children("*", "", true, false):
		if c.has_method("ocupa_manos") and c.has_method("soltar"):
			_cargador = c
			break
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR_TANDA + "/juego"))
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	var hechas: int = 0
	for s in indice["sellos"]:
		var nombre: String = String(s["nombre"])
		if not solo.is_empty() and not solo.has(nombre):
			continue
		var obj := Vector2i(int(s["obj"][0]), int(s["obj"][1]))
		var desde := Vector2i(int(s["desde"][0]), int(s["desde"][1]))
		jugador.set("vida", 9999.0)
		colocar_jugador(desde)
		await avanzar_s(1.4)
		await _foto_a("%s/%s.jpg" % [DIR_TANDA, nombre], obj)
		if con.has(nombre):
			await _estimular(String(con[nombre]), obj, desde)
			await avanzar_s(2.0)
			await _foto_a("%s/juego/%s.jpg" % [DIR_TANDA, nombre], obj)
			DirAccess.copy_absolute(ProjectSettings.globalize_path("%s/juego/%s.jpg" % [DIR_TANDA, nombre]),
				ProjectSettings.globalize_path("%s/juego/%s_cerca.jpg" % [DIR_TANDA, nombre]))
			if _cargador != null and bool(_cargador.call("ocupa_manos")):
				_cargador.call("soltar")
				await avanzar_s(0.5)
		hechas += 1
		print("foto %s %s" % [nombre, con.get(nombre, "-")])
	_ok("1 hay fotos", hechas > 0, str(hechas))


## Foto con una cámara propia: la dirección de la del juego, pero apuntando a la pieza y más cerca (encuadra `ANCHO_CASILLAS` de ancho), para que
## la pieza salga centrada y grande; con la cámara normal queda en el borde, detrás de la jugadora.
func _foto_a(ruta: String, obj: Vector2i) -> void:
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
	var ancho: float = Terreno3D.casilla * ANCHO_CASILLAS
	if cj.projection == Camera3D.PROJECTION_ORTHOGONAL:
		cam.size = ancho * 9.0 / 16.0
		cam.global_position = centro - adelante * 40.0
	else:
		cam.global_position = centro - adelante * (ancho * 0.5 / (tan(deg_to_rad(cj.fov) * 0.5) * 16.0 / 9.0))
	cam.current = true
	await avanzar(3)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	cam.queue_free()
	cj.current = true
	img.resize(ANCHO_FOTO, int(round(float(ANCHO_FOTO) * float(img.get_height()) / float(img.get_width()))), Image.INTERPOLATE_LANCZOS)
	img.save_jpg(ProjectSettings.globalize_path(ruta), 0.85)
