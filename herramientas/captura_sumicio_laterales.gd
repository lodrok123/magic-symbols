extends "res://herramientas/escenario_base.gd"
# Los laterales de los bloques de Monte Sumicio con las texturas del terreno: el hueco de la Bajada y tres sitios con escalones.
const SAL: String = "E:/magic-symbols/docs/capturas/suelos_estados_2026-12-02/"

func _escenario() -> void:
	root.get_window().size = Vector2i(1600, 900)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaMonteSumicio.tscn", true)
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	var suelo: GridMap = maqueta.get_node("Maqueta").suelo
	var lib: MeshLibrary = suelo.mesh_library
	var con: int = 0
	for id in lib.get_item_list():
		var m: BoxMesh = lib.get_item_mesh(id) as BoxMesh
		var tx: Texture2D = (m.material as StandardMaterial3D).albedo_texture if m != null else null
		print("loseta ", lib.get_item_name(id), " -> ", tx.resource_path if tx != null else "?")
		if tx != null and tx.resource_path.contains("pure_nature/suelo"):
			con += 1
	_ok("1 las losetas de hierba y tierra llevan la textura del terreno en los lados", con == 4, "%d de 4" % con)
	var orig: MeshLibrary = load("res://mundo/datos_nivel/suelo_monte_sumicio.tres") as MeshLibrary
	var tx0: Texture2D = ((orig.get_item_mesh(0) as BoxMesh).material as StandardMaterial3D).albedo_texture
	_ok("2 la biblioteca del disco no se ha tocado", tx0.resource_path.ends_with("hierba_arriba.png"), tx0.resource_path)
	# altura (planta más alta ocupada) de cada columna
	var alto: Dictionary = {}
	for u in suelo.get_used_cells():
		var c := Vector2i(u.x, u.z)
		if not alto.has(c) or int(alto[c]) < u.y:
			alto[c] = u.y
	var cand: Array = []
	for c in alto:
		if int(maqueta._tipo_joint(c)) < 0 and false:
			continue
		var saltos: int = 0
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var q: Vector2i = c + Vector2i(dx, dy)
				if alto.has(q) and int(alto[q]) != int(alto[c]):
					saltos += 1
		cand.append([saltos, c])
	cand.sort_custom(func(a, b): return a[0] > b[0])
	var sitios: Array = [Vector2i(33, 56)]
	for q in cand:
		if sitios.size() >= 4:
			break
		var lejos: bool = true
		for r in sitios:
			if (r as Vector2i).distance_to(q[1]) < 12.0:
				lejos = false
		if lejos:
			sitios.append(q[1])
	print("sitios ", sitios)
	for i in range(sitios.size()):
		colocar_jugador(sitios[i])
		await avanzar(70)
		root.get_viewport().get_texture().get_image().save_png(SAL + "sumicio_laterales_%d.png" % (i + 1))
