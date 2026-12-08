extends "res://herramientas/escenario_base.gd"
## 8/12/2026 · FOTO de un molino de agua NORMAL (sin resina) en el juego, con la cámara real: el del laboratorio de puzles de agua. Comprueba que la rueda del
##   pack Provencal no ha roto nada fuera del puzle 9. NECESITA VENTANA.
##   godot --path . --resolution 1600x900 --script res://herramientas/captura_molino_agua_juego.gd -- [carpeta absoluta]

var DIR: String = "C:/Users/pablo/Documents/magic-symbols/revision_resina_2026-12-08/molino"


func _foto(nombre: String) -> void:
	await avanzar(3)
	root.get_viewport().get_texture().get_image().save_png(DIR + "/" + nombre + ".png")
	print("[foto] ", nombre)


func _escenario() -> void:
	kit_de_pruebas = true
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		DIR = args[0]
	DirAccess.make_dir_recursive_absolute(DIR)
	root.get_window().size = Vector2i(1600, 900)
	await cargar("res://laboratorios/LabPuzlesAgua3D.tscn", true)
	if maqueta == null:
		return
	for n in root.find_children("*", "PanelContainer", true, false):
		if String(n.get_path()).contains("Atajos"):
			(n as CanvasItem).visible = false
	var mo: Molino3D = null
	for m in maqueta.find_children("*", "Molino3D", true, false):
		if not (m as Molino3D).vapor and not (m as Molino3D).atasco:
			mo = m
			break
	_ok("hay un molino de agua normal", mo != null)
	if mo == null:
		return
	var cm: Vector2i = Terreno3D.celda_de(mo.global_position)
	colocar_jugador(cm + Vector2i(-2, 0))
	await avanzar_s(4.0)
	print("[molino] vertical=", mo.vertical, " velocidad=", mo.velocidad, " activo=", mo.activo, " hijos_rueda=", mo.rueda().get_child_count())
	await _foto("normal_1")
	var g1: Image = root.get_viewport().get_texture().get_image()
	await avanzar_s(0.2)
	var g2: Image = root.get_viewport().get_texture().get_image()
	g1.save_png(DIR + "/normal_2_a.png")
	g2.save_png(DIR + "/normal_2_b.png")
	_ok("la rueda lleva el modelo del pack", mo.rueda().get_node_or_null("ModeloRueda") != null)
