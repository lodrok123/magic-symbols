extends "res://herramientas/escenario_base.gd"

## CAPTURA de las variantes por FORMA (docs/PLAN_INTERACCIONES_POR_FORMA_2026-12-21.md) en el muestrario jugable. NECESITA VENTANA:
##   godot --path . --resolution 1600x900 --fixed-fps 30 --script res://herramientas/captura_formas.gd -- formas
## Deja en docs/capturas/formas_2026-12-21/ una foto «antes» y otra «después» de cada caso, y la pantalla entera del muestrario.

const DIR: String = "res://docs/capturas/formas_2026-12-21"
var rev: Node = null


func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	await cargar("res://escenas/PruebaMuestrarioReactivos.tscn", false)
	rev = root.find_child("RevisionReactivos", true, false)
	_ok("0 el modo formas carga sus nueve piezas", rev != null and (rev.get("piezas") as Array).size() == 9, str((rev.get("piezas") as Array).size()) if rev != null else "")
	await avanzar_s(2.5)
	await _caso("f_jarron", "jarron", "fuego", [], 1.0)
	await _caso("f_barril", "barril", "fuego", [], 1.4)
	await _caso("f_colmena", "colmena", "fuego", [], 0.8)
	await _caso("f_brasero", "brasero", "fuego", ["flecha"], 1.6)
	# el brasero ya encendido, avivado por el haz
	var b: Node3D = _pieza_en(rev.get("piezas")[int(rev.get("actual"))]["obj"])
	if b != null and b.has_method("calentar"):
		for i in 12:
			b.call("calentar", 0.1, "fuego")
		await avanzar_s(1.0)
		await _foto("brasero_avivado", b.global_position)
	else:
		_ok("brasero que avivar", false)


func _caso(id: String, nombre: String, elemento: String, glifos: Array, espera: float) -> void:
	var piezas: Array = rev.get("piezas")
	for i in piezas.size():
		if String(piezas[i]["id"]) == id:
			rev.call("ir_a", i)
	await avanzar_s(1.6)
	var c: Vector2i = piezas[int(rev.get("actual"))]["obj"]
	var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	await _foto(nombre + "_antes", p)
	if nombre == "jarron":
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(DIR + "/pantalla.png"))
	lanzador.tinta.actual = lanzador.tinta.maxima
	_ok("%s · sale el hechizo" % nombre, lanzar(elemento, glifos, p - jugador.global_position))
	await avanzar_s(espera)
	await _foto(nombre + "_despues", p)


func _pieza_en(c: Vector2i) -> Node3D:
	for n in get_nodes_in_group("reactivo3d"):
		if n is Node3D and Terreno3D.celda_de((n as Node3D).global_position) == c:
			return n as Node3D
	return null


func _foto(nombre: String, centro: Vector3) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	var k: float = float(img.get_width()) / maxf(root.get_viewport().get_visible_rect().size.x, 1.0)
	var p: Vector2 = root.get_viewport().get_camera_3d().unproject_position(centro + Vector3(0.0, 0.6, 0.0)) * k
	var t := Vector2i(mini(520, img.get_width()), mini(420, img.get_height()))
	var o := Vector2i(clampi(int(p.x) - t.x / 2, 0, img.get_width() - t.x), clampi(int(p.y) - t.y / 2, 0, img.get_height() - t.y))
	img.get_region(Rect2i(o, t)).save_png(ProjectSettings.globalize_path("%s/%s.png" % [DIR, nombre]))
	print("foto ", nombre)
