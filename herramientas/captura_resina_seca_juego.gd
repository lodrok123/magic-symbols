extends "res://herramientas/escenario_base.gd"
## 8/12/2026 · FOTOS de la resina sobre SUELO SECO (hierba) en el juego, con la cámara real: un pegote de prueba colgado de un travesaño, con la luz y el tono del juego
##   y el charco limitado a la casilla (`radio_charco_max`), en tres momentos del fundido escalonado del molino. NECESITA VENTANA.
##   godot --path . --resolution 1600x900 --script res://herramientas/captura_resina_seca_juego.gd -- [carpeta absoluta]

var DIR: String = "C:/Users/pablo/Documents/magic-symbols/revision_resina_2026-12-08/molino_v2"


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
	await cargar("res://escenas/PruebaPtFuegoBosque2.tscn", true)
	if maqueta == null:
		return
	for n in root.find_children("*", "PanelContainer", true, false):
		if String(n.get_path()).contains("Atajos"):
			(n as CanvasItem).visible = false
	var mo: Molino3D = null
	for m in maqueta.find_children("*", "Molino3D", true, false):
		if (m as Molino3D).atasco:
			mo = m
	if mo == null:
		return
	var cm: Vector2i = Terreno3D.celda_de(mo.global_position)
	colocar_jugador(cm + Vector2i(-2, 0))
	await avanzar_s(4.0)
	var suelo: Vector3 = jugador.global_position + Vector3(0.9, 0.0, 0.9)
	# travesaño de madera y, de él, el pegote (el mismo que lleva el molino: tamaño, luz y tono del juego)
	var barra := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.9, 0.1, 0.1)
	barra.mesh = bm
	var mad := StandardMaterial3D.new()
	mad.albedo_color = Color(0.5, 0.36, 0.2)
	barra.material_override = mad
	maqueta.add_child(barra)
	barra.global_position = suelo + Vector3(0.0, 0.87, 0.0)
	var colg := ResinaColgante.new()
	colg.montar(0.75, 0.12, 0.0, true, true, 1.0, 11)
	colg.configurar_aspecto(Molino3D.BRILLO_RESINA, Molino3D.TOSTADO_RESINA)
	colg.radio_charco_max = maxf(Terreno3D.casilla * 0.5 - 0.69 - 0.08, 0.1)
	maqueta.add_child(colg)
	colg.global_position = suelo + Vector3(0.0, 0.87, 0.0)
	await avanzar_s(1.0)
	await _foto("seca_1_reposo")
	for par in [["seca_2_ablanda", 0.25], ["seca_3_escurre", 0.6], ["seca_4_charco", 0.85]]:
		colg.poner_fundido(Molino3D.curva_fundido(float(par[1])))
		await avanzar_s(0.8)
		await _foto(String(par[0]))
	print("[charco] radio_max=", colg.radio_charco_max)
