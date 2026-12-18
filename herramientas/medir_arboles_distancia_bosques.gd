extends "res://herramientas/escenario_base.gd"
## Árboles por distancia en los bosques con piloto: GPU y captura en la vista de salida, original frente a Rápido (17/12/2026).
## Una variante por arranque. Sin --headless, con --fixed-fps 30:
##   set ESCENA_MEDIDA=res://escenas/PruebaBosquePiloto01.tscn
##   set ARBOLES_DISTANCIA=0  → original (sin la variable: Rápido, lo de serie)
## Salida: output/arboles_distancia_bosques/<escena>_<orig|rapido>.png y .json

const DIR := "res://output/arboles_distancia_bosques/"

func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600, 900)
	Flags.nuevo()
	Estado.nuevo()
	var ruta := OS.get_environment("ESCENA_MEDIDA")
	var etiqueta := "orig" if OS.get_environment("ARBOLES_DISTANCIA") == "0" else "rapido"
	var nombre := ruta.get_file().get_basename()
	await cargar(ruta, true)
	await avanzar(60)
	var nodo = maqueta.get_node_or_null("ArbolesPorDistancia")
	_ok("hay árboles por distancia", nodo != null)
	if nodo == null:
		return
	for i in 300:
		if nodo.listo:
			break
		await avanzar(1)
	_ok("modo " + etiqueta, nodo.modo == (0 if etiqueta == "orig" else 2))
	_ok("sin rótulo ni tecla en el juego", nodo.cartel == null and not nodo.comparar)
	_ok("hay trozos", nodo.cerca.size() > 0, "%d trozos" % nodo.cerca.size())
	for cl in root.find_children("*", "CanvasLayer", true, false):
		if maqueta.get("_acabado_bosque") == null or cl != maqueta._acabado_bosque.diorama:
			cl.visible = false
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	await avanzar(90)
	var gpu := PackedFloat64Array()
	for i in 120:
		await process_frame
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	gpu.sort()
	var pr := RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME
	var fila := {"escena": nombre, "modo": etiqueta, "gpu": gpu[60], "p90": gpu[108],
		"tri": RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, pr),
		"tri_sombra": RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, pr)}
	print("MEDIDA %-28s %-7s gpu %6.2f p90 %6.2f tri %d tri_sombra %d" % [nombre, etiqueta, fila["gpu"], fila["p90"], fila["tri"], fila["tri_sombra"]])
	_ok("captura", root.get_texture().get_image().save_png(DIR + "%s_%s.png" % [nombre, etiqueta]) == OK)
	FileAccess.open(DIR + "%s_%s.json" % [nombre, etiqueta], FileAccess.WRITE).store_string(JSON.stringify(fila, "\t"))
	# Comparación de imagen en el MISMO arranque (la cámara no siempre sale igual entre arranques): original, Rápido y original otra vez
	# (la segunda original da el ruido de viento y partículas). Con la escena en pausa.
	if etiqueta == "orig":
		Engine.time_scale = 0.
		for paso in [[0, "par_orig"], [2, "par_rapido"], [0, "par_orig2"]]:
			nodo.poner(paso[0])
			await avanzar(20)
			_ok(paso[1], root.get_texture().get_image().save_png(DIR + "%s_%s.png" % [nombre, paso[1]]) == OK)
		Engine.time_scale = 1.
