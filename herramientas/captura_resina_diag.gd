extends "res://herramientas/escenario_base.gd"
## 8/12/2026 · DIAGNÓSTICO del «platillo» de la resina del molino (puzle 9 de PtFuegoBosque2): congela el pegote en varios fundidos y saca el MISMO fotograma con cada pieza
## oculta (todo, solo pegote, solo gota que cae, solo charco) y con la cámara de lado. NECESITA VENTANA.
##   godot --path . --resolution 1600x900 --script res://herramientas/captura_resina_diag.gd -- [carpeta absoluta]

var DIR: String = "C:/Users/pablo/Documents/magic-symbols/revision_resina_2026-12-08/molino_v4/diag"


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
	colocar_jugador(cm + Vector2i(-1, 0))
	await avanzar_s(5.0)
	var tam1: float = float(maqueta.get("_tam_camara"))
	maqueta.set("_tam_camara", tam1 * 0.55)
	maqueta.set("_zoom_destino_sala", tam1 * 0.55)
	await avanzar_s(1.5)
	var resinas: Array = mo.get("_resina")
	var cam: Camera3D = maqueta.get("_camara")
	var rot0: Vector3 = cam.rotation_degrees
	for fv in [0.5, 0.7, 0.9, 0.97]:
		for rr in resinas:
			(rr as ResinaColgante).congelado = true
			(rr as ResinaColgante).poner_fundido(fv)
			(rr as ResinaColgante)._actualizar(0.0)
		var variantes: Dictionary = {"todo": [true, true, true], "solo_pegote": [true, false, false], "solo_gota": [false, true, false], "solo_charco": [false, false, true]}
		for v in variantes:
			for rr in resinas:
				var r: ResinaColgante = rr
				r._masa.visible = variantes[v][0]
				if r._gota != null:
					r._gota.visible = variantes[v][1] and r._gota.visible
				if r._charco != null:
					r._charco.visible = variantes[v][2] and r._charco.visible
			await avanzar(3)
			var img: Image = root.get_viewport().get_texture().get_image()
			img.save_png(DIR + "/diag_f%02d_%s.png" % [int(fv * 100), v])
			# la visibilidad la recalcula `_actualizar`: se vuelve a fijar
			for rr in resinas:
				(rr as ResinaColgante)._actualizar(0.0)
		# cámara de lado (horizontal)
		cam.rotation_degrees = Vector3(0.0, rot0.y, rot0.z)
		await avanzar(3)
		root.get_viewport().get_texture().get_image().save_png(DIR + "/diag_f%02d_lado.png" % int(fv * 100))
		cam.rotation_degrees = rot0
		await avanzar(2)
	print("[diag] hecho")
