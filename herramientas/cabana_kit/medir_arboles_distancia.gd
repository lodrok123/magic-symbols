extends "res://herramientas/escenario_base.gd"
## Mide la cabaña con los árboles por distancia (laboratorios/CabanaArbolesDistancia.tscn), una variante por arranque:
##   set ARBOLES_DISTANCIA=0     → original        set ARBOLES_DISTANCIA=18 → por distancia con radio 18 u
##   set ETIQUETA_MEDIDA=nombre  → nombre de las capturas (por defecto, el radio)
## Sin --headless, con --fixed-fps 30. Capturas y medidas en output/arboles_distancia/.

const DIR := "res://output/arboles_distancia/"
const VISTAS := [["senda", Vector2i(13, 16)], ["patio", Vector2i(12, 12)], ["castano", Vector2i(18, 13)], ["conjunto", Vector2i(13, 14)]]

func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600, 900)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://laboratorios/CabanaArbolesDistancia.tscn", false)
	await avanzar(60)
	var nodo = maqueta.get_node("ArbolesPorDistancia")
	for i in 300:
		if nodo.listo:
			break
		await avanzar(1)
	_ok("árboles troceados", nodo.listo and nodo.cerca.size() > 0)
	var etiqueta := OS.get_environment("ETIQUETA_MEDIDA")
	if etiqueta == "":
		etiqueta = OS.get_environment("ARBOLES_DISTANCIA")
	print("MODO ", etiqueta, " activo ", nodo.activo, " radio ", nodo.radio)
	for cl in root.find_children("*", "CanvasLayer", true, false):
		if cl != maqueta._acabado_bosque.diorama:
			cl.visible = false
	var pintura = maqueta.get_node("Pintura")
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var fila := {"modo": etiqueta}
	for v in VISTAS:
		colocar_jugador(v[1])
		maqueta._camara_salto = true
		await avanzar(60)
		pintura.conjunto(v[0] == "conjunto")
		await avanzar(30)
		var gpu := PackedFloat64Array()
		for i in 90:
			await process_frame
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		gpu.sort()
		var pr := RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME
		var tri := RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, pr)
		var tri_s := RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, pr)
		fila[v[0]] = {"gpu": gpu[45], "p90": gpu[81], "tri": tri, "tri_sombra": tri_s}
		print("VISTA %-9s %-8s gpu %6.2f p90 %6.2f tri %d tri_sombra %d" % [v[0], etiqueta, gpu[45], gpu[81], tri, tri_s])
		_ok(v[0], root.get_texture().get_image().save_png(DIR + "%s_%s.png" % [v[0], etiqueta]) == OK)
		pintura.conjunto(false)
	FileAccess.open(DIR + "medida_%s.json" % etiqueta, FileAccess.WRITE).store_string(JSON.stringify(fila, "\t"))
