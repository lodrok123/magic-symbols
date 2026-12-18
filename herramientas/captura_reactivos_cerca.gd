extends "res://herramientas/escenario_matriz_reactivos.gd"
## 13/12/2026 · FOTOS DE CERCA de sellos del muestrario de reactivos, para juzgar el ASPECTO de una pieza (modelo, material, agua, savia…) sin tocar las
## fotos de la tanda (docs/conceptos/reactivos). Con la cámara del juego apuntando a la pieza, encuadrando `ancho` casillas (la tanda encuadra 3,4).
##   godot --fixed-fps 30 --path . --script res://herramientas/captura_reactivos_cerca.gd -- [ancho=1.6] [estimulo=fuego|agua|tierra|E|pulso] [espera=2.0] [fotos=1] [cada=0.4] [aparta=dx,dy] <sello> [<sello>…]
## Escribe output/assets_c/cerca/<sello>.jpg (al llegar) y, con `estimulo=`, <sello>_<estimulo>_<n>.jpg: `fotos` fotos, la primera a los `espera` s del
## estímulo y las demás cada `cada` s (para ver una flecha en vuelo o un tintero llenándose). NECESITA VENTANA.

const DIR_FOTOS: String = "res://output/assets_c/cerca"
const ANCHO_FOTO: int = 1024


func _escenario() -> void:
	kit_de_pruebas = true
	var ancho: float = 1.6
	var estimulo: String = ""
	var espera: float = 2.0
	var fotos: int = 1
	var cada: float = 0.4
	var aparta := Vector2i.ZERO          # `aparta=dx,dy`: la jugadora se queda a ese desplazamiento de `desde` (p. ej. fuera del carril de una trampa)
	var solo: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ancho="):
			ancho = float(a.substr(6))
		elif a.begins_with("estimulo="):
			estimulo = a.substr(9)
		elif a.begins_with("espera="):
			espera = float(a.substr(7))
		elif a.begins_with("fotos="):
			fotos = int(a.substr(6))
		elif a.begins_with("aparta="):
			var xy: PackedStringArray = a.substr(7).replace(":", ",").split(",")      # `aparta=0:3` también vale (PowerShell parte la coma)
			aparta = Vector2i(int(xy[0]), int(xy[1]))
		elif a.begins_with("cada="):
			cada = float(a.substr(5))
		else:
			solo.append(a)
	var indice: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(INDICE))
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
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR_FOTOS))
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	var hechas: int = 0
	for s in indice["sellos"]:
		var nombre: String = String(s["nombre"])
		if not solo.has(nombre):
			continue
		var obj := Vector2i(int(s["obj"][0]), int(s["obj"][1]))
		var desde := Vector2i(int(s["desde"][0]), int(s["desde"][1]))
		jugador.set("vida", 9999.0)
		colocar_jugador(desde + aparta)
		await avanzar_s(1.4)
		await _foto_a("%s/%s.jpg" % [DIR_FOTOS, nombre], obj, ancho)
		if estimulo != "":
			if estimulo != "nada":           # `estimulo=nada`: solo la serie de fotos (lo que la pieza hace sola)
				await _estimular(estimulo, obj, desde)
			await avanzar_s(espera)
			for k in range(fotos):
				await _foto_a("%s/%s_%s_%d.jpg" % [DIR_FOTOS, nombre, estimulo, k], obj, ancho)
				await avanzar_s(cada)
		hechas += 1
		print("foto de cerca %s" % nombre)
	_ok("1 hay fotos", hechas > 0, str(hechas))


func _foto_a(ruta: String, obj: Vector2i, ancho_casillas: float) -> void:
	var cj: Camera3D = maqueta.get("_camara") as Camera3D
	var cam := Camera3D.new()
	cam.projection = cj.projection
	cam.near = cj.near
	cam.far = cj.far * 2.0
	cam.fov = cj.fov
	maqueta.add_child(cam)
	cam.global_transform = cj.global_transform
	var centro: Vector3 = Terreno3D.centro_de(obj, Terreno3D.y_pies(obj) + 0.5)
	var adelante: Vector3 = -cj.global_basis.z
	var ancho: float = Terreno3D.casilla * ancho_casillas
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
	img.save_jpg(ProjectSettings.globalize_path(ruta), 0.9)
