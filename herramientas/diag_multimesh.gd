extends "res://herramientas/escenario_base.gd"
## DIAGNÓSTICO DE MULTIMESH (17/12/2026, F0 del plan de capacidades). Sin ventana vale (no dibuja):
##   godot --headless --path . --script res://herramientas/diag_multimesh.gd -- <escena.tscn>
## Lista los MultiMeshInstance3D del nivel agrupados por nombre: cuántos hay, cuántas copias, triángulos por copia y en total, si proyectan sombra
## y si tienen rango de visibilidad. Sirve para saber qué parte del MultiMesh pesa (en la cueva quitarlo baja 2,5 ms de GPU; en el bosque 4,4 ms).

func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	var ruta: String = a[0] if a.size() > 0 else "res://escenas/PruebaCuevaTerrafinaPrototipo01.tscn"
	Flags.nuevo()
	Misiones.nuevo()
	await cargar(ruta, true)
	await avanzar_s(3.0)
	var grupos: Dictionary = {}
	for n in root.find_children("*", "MultiMeshInstance3D", true, false):
		var mmi: MultiMeshInstance3D = n as MultiMeshInstance3D
		if mmi.multimesh == null or mmi.multimesh.mesh == null or not mmi.is_visible_in_tree():
			continue
		var tri: int = 0
		var m: Mesh = mmi.multimesh.mesh
		for s in m.get_surface_count():
			var arr: Array = m.surface_get_arrays(s)
			var idx: Variant = arr[Mesh.ARRAY_INDEX]
			tri += (idx as PackedInt32Array).size() / 3 if idx != null else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		var copias: int = mmi.multimesh.visible_instance_count if mmi.multimesh.visible_instance_count >= 0 else mmi.multimesh.instance_count
		var clave: String = String(mmi.get_parent().name) + "/" + String(mmi.name).rstrip("0123456789_")
		if not grupos.has(clave):
			grupos[clave] = {"nodos": 0, "copias": 0, "tri": 0, "tri_copia": tri, "sombra": 0, "rango": 0}
		var g: Dictionary = grupos[clave]
		g["nodos"] += 1
		g["copias"] += copias
		g["tri"] += copias * tri
		if mmi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			g["sombra"] += 1
		if mmi.visibility_range_end > 0.0:
			g["rango"] += 1
	var claves: Array = grupos.keys()
	claves.sort_custom(func(x, y): return grupos[x]["tri"] > grupos[y]["tri"])
	var total: int = 0
	var total_sombra: int = 0
	print("GRUPO | nodos | copias | tri/copia | tri total | con sombra | con rango")
	for c in claves:
		var g: Dictionary = grupos[c]
		total += int(g["tri"])
		if int(g["sombra"]) > 0:
			total_sombra += int(g["tri"]) * int(g["sombra"]) / maxi(int(g["nodos"]), 1)
		print("%s | %d | %d | %d | %d | %d | %d" % [c, g["nodos"], g["copias"], g["tri_copia"], g["tri"], g["sombra"], g["rango"]])
	print("TOTAL triángulos en MultiMesh: %d · de ellos en nodos con sombra: %d" % [total, total_sombra])
	_ok("diag hecho", true)
