extends "res://herramientas/escenario_base.gd"
## Muestrario de los helechos disponibles con la luz y el material reales de V4.
func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	root.size = Vector2i(1600, 900)
	await cargar("res://laboratorios/piloto_v4/PilotoArteV4.tscn", false)
	if maqueta == null:
		return
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	(maqueta.get("_v4") as Node3D).visible = false
	(maqueta.get("_hierba_v4") as Node3D).visible = false
	(maqueta.get("_atm") as Node3D).visible = false
	jugador.visible = false
	var centro := Vector3(15.0 * Terreno3D.casilla, Terreno3D.alto_suelo, 25.0 * Terreno3D.casilla)
	var plantas := ["res://arte/pure_nature/juego/pn_fantasyforest_largefern2.tscn", "res://arte/pure_nature/juego/pn_fantasyforest_largefern3.tscn",
		"res://arte/pure_nature/juego/pn_mountains_fern1.tscn", "res://arte/pure_nature/juego/pn_mountains_fern2.tscn",
		"res://arte/stylescape_hd/piezas/shd_fern_01.tscn", "res://arte/stylescape_hd/piezas/shd_fern_02.tscn"]
	for i in plantas.size():
		var p := centro + Vector3((i % 3 - 1) * 3.2, 0.0, (i / 3) * 3.5 - 1.75)
		var n: Node3D = maqueta.call("_v4_pieza", plantas[i], p, 0.9, "helecho")
		if n != null:
			n.reparent(maqueta, true)
		var label := Label3D.new()
		label.text = String(plantas[i]).get_file().get_basename().replace("pn_", "").replace("shd_", "")
		label.position = p + Vector3(0, 1.3, 0)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 30
		label.pixel_size = 0.008
		maqueta.add_child(label)
	var cam := Camera3D.new()
	maqueta.add_child(cam)
	cam.position = centro + Vector3(0, 8.5, 11.5)
	cam.look_at(centro + Vector3(0, 0.3, 0))
	cam.fov = 52.0
	cam.make_current()
	await avanzar(180)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://output/piloto_arte_v4_2026-12-05"))
	var img := root.get_texture().get_image()
	_ok("muestrario guardado", img.save_png("res://output/piloto_arte_v4_2026-12-05/muestrario_helechos.png") == OK)
