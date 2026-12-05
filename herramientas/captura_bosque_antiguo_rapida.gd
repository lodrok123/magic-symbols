extends "res://herramientas/escenario_base.gd"
const DIR := "res://docs/capturas/piloto_bosque_antiguo_2026-12-05"
func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	root.size = Vector2i(1600, 900)
	await cargar("res://laboratorios/PilotoArteEntorno.tscn", false)
	if maqueta == null:
		return
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	await avanzar(150)
	print("FUENTE SOLIDEZ ", Terreno3D.fuente.get_script(), " cuerpos nuevos ", (maqueta.get("_colisiones_bosque") as Node).get_child_count())
	for v in [["claro", Vector2i(8, 17), 0.0], ["talud", Vector2i(18, 7), 65.0], ["escalera", Vector2i(12, 9), 0.0], ["puente", Vector2i(12, 12), 0.0], ["bosque", Vector2i(24, 4), 0.0], ["hito", Vector2i(12, 5), 0.0]]:
		colocar_jugador(v[1])
		maqueta.call("fijar_modo", 1, 3)
		maqueta.set("_giro_cam", v[2])
		maqueta.set("_camara_salto", true)
		await avanzar(70)
		await RenderingServer.frame_post_draw
		_ok(v[0], root.get_viewport().get_texture().get_image().save_png(DIR + "/" + v[0] + "_piloto.png") == OK)
