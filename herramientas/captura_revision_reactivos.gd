extends "res://herramientas/escenario_base.gd"
## 13/12/2026 · FOTOS DE LA REVISIÓN JUGABLE DE REACTIVOS tal como la ve Pablo (escenas/revision_reactivos.gd): va a cada sello pedido con `ir_a`, deja
## que corra SU demostración automática (la propia del sello o la de la matriz) y guarda en output/matriz_reactivos/revision/:
##   <sello>_0.jpg        de cerca, al llegar            <sello>_1.jpg        de cerca, `s` segundos después (con la demostración hecha)
##   <sello>_panel.jpg    la pantalla entera del juego en ese momento, con el panel de la revisión (la línea «Qué probar»)
## y escribe en la consola qué variables sencillas de la pieza cambiaron (medida, no opinión). NECESITA VENTANA.
##   godot --fixed-fps 30 --path . --script res://herramientas/captura_revision_reactivos.gd -- <sello>[@<s>] … [docs]
## `@<s>` = segundos que se espera antes de la segunda foto (8 si no se dice). Con `docs` copia además las dos fotos de cerca a la tanda del laboratorio
## de conceptos (docs/conceptos/reactivos/<sello>.jpg, juego/<sello>.jpg y juego/<sello>_cerca.jpg), en vez de las de captura_tanda_reactivos.gd.

const DIR: String = "res://output/matriz_reactivos/revision"
const DIR_TANDA: String = "res://docs/conceptos/reactivos"
const RUTA: String = "user://captura_revision_reactivos.json"      ## archivo de revisión vacío: así están TODAS las piezas en la lista (también las aceptadas)
const ANCHO_FOTO: int = 1024
const ANCHO_CASILLAS: float = 5.2


func _escenario() -> void:
	kit_de_pruebas = false
	var pedidos: Array = []
	var a_docs: bool = false
	for a in OS.get_cmdline_user_args():
		if a == "docs":
			a_docs = true
		else:
			pedidos.append(a)
	if FileAccess.file_exists(RUTA):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA))
	root.get_window().size = Vector2i(1600, 900)
	var guion: GDScript = load("res://escenas/revision_reactivos.gd")
	guion.set("ruta_de_prueba", RUTA)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaMuestrarioReactivos.tscn", true, 3000)
	var rev: Node = maqueta.get_node_or_null("RevisionReactivos")
	_ok("0 la escena lleva la revisión", rev != null)
	if rev == null:
		return
	var n: int = 0
	while not rev._listo and n < 3000:
		await process_frame
		n += 1
	var pz: Node = maqueta.get_node_or_null("Puzles")
	for a in (pz.get("avisos") as Array) if pz != null else []:
		print("AVISO DEL MAPA ", a)
	await avanzar_s(2.0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for pedido in pedidos:
		var nombre: String = String(pedido).get_slice("@", 0)
		var espera: float = float(String(pedido).get_slice("@", 1)) if String(pedido).contains("@") else 8.0
		var idx: int = -1
		for i in rev.piezas.size():
			if String(rev.piezas[i]["id"]) == nombre:
				idx = i
		_ok("1 `%s` está en la lista de la revisión" % nombre, idx >= 0)
		if idx < 0:
			continue
		jugador.set("vida", 9999.0)
		var obj: Vector2i = rev.piezas[idx]["obj"]
		var nodo: Node = pz.call("nodo", nombre) if pz != null else null
		var antes: Dictionary = _vars(nodo)
		rev.demo_activa = false
		rev.ir_a(idx)
		await avanzar_s(0.8)
		await _foto_a("%s/%s_0.jpg" % [DIR, nombre], obj)
		rev.demo_activa = true
		rev.ir_a(idx)
		await avanzar_s(espera)
		await _foto_a("%s/%s_1.jpg" % [DIR, nombre], obj)
		await RenderingServer.frame_post_draw
		var img: Image = root.get_viewport().get_texture().get_image()
		img.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
		img.save_jpg(ProjectSettings.globalize_path("%s/%s_panel.jpg" % [DIR, nombre]), 0.85)
		var ahora: Dictionary = _vars(nodo)
		var cambios: Array = []
		for k in ahora:
			if str(antes.get(k)) != str(ahora[k]):
				cambios.append("%s: %s → %s" % [k, str(antes.get(k)), str(ahora[k])])
		print("DEMO %s · pasos %s · última «%s» · cambios de la pieza: %s" % [nombre, str(rev.demo_pasos_hechos), rev.demo_ultima, " | ".join(cambios) if not cambios.is_empty() else "(ninguno)"])
		if a_docs:
			for par in [["%s_0.jpg" % nombre, "%s.jpg" % nombre], ["%s_1.jpg" % nombre, "juego/%s.jpg" % nombre], ["%s_1.jpg" % nombre, "juego/%s_cerca.jpg" % nombre]]:
				DirAccess.copy_absolute(ProjectSettings.globalize_path("%s/%s" % [DIR, par[0]]), ProjectSettings.globalize_path("%s/%s" % [DIR_TANDA, par[1]]))
	guion.set("ruta_de_prueba", "")
	if FileAccess.file_exists(RUTA):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA))


## Las variables sencillas (bool, entero, real, texto) del script de un nodo.
func _vars(nodo: Node) -> Dictionary:
	var res: Dictionary = {}
	if nodo == null or not is_instance_valid(nodo):
		return res
	var sc: Script = nodo.get_script() as Script
	while sc != null:
		for p in sc.get_script_property_list():
			if int(p["type"]) in [TYPE_BOOL, TYPE_INT, TYPE_STRING, TYPE_VECTOR2I] and not String(p["name"]).begins_with("_"):
				res[String(p["name"])] = nodo.get(String(p["name"]))
			elif int(p["type"]) == TYPE_FLOAT and not String(p["name"]).begins_with("_"):
				res[String(p["name"])] = snappedf(float(nodo.get(String(p["name"]))), 0.05)
		sc = sc.get_base_script()
	return res


## Foto de cerca con una cámara propia: la dirección de la del juego, centrada en el sello (sin el HUD).
func _foto_a(ruta: String, obj: Vector2i) -> void:
	var capas: Array = []
	for cl in root.find_children("*", "CanvasLayer", true, false):
		if (cl as CanvasLayer).visible:
			capas.append(cl)
			(cl as CanvasLayer).visible = false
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
	for cl in capas:
		(cl as CanvasLayer).visible = true
	img.resize(ANCHO_FOTO, int(round(float(ANCHO_FOTO) * float(img.get_height()) / float(img.get_width()))), Image.INTERPOLATE_LANCZOS)
	img.save_jpg(ProjectSettings.globalize_path(ruta), 0.85)
	await avanzar(2)
