extends "res://herramientas/escenario_base.gd"
## 16/12/2026 · ¿Conservan sus LOD las mallas de los árboles del decorado? Para cada lote de árbol del nivel enseña, por superficie, los triángulos
## a detalle completo y los de cada LOD que trae la malla (con la distancia de borde a la que entra). Sin ventana.
##   godot --headless --path . --script res://herramientas/diag_lod_arboles.gd -- res://escenas/PruebaDemoNovedades.tscn


func _escenario() -> void:
	kit_de_pruebas = false
	var args: PackedStringArray = OS.get_cmdline_user_args()
	await cargar(args[0] if args.size() > 0 else "res://escenas/PruebaDemoNovedades.tscn", false, 4800)
	if maqueta == null:
		return
	await avanzar(30)
	var lotes: Dictionary = maqueta.get("_lotes")
	for id in lotes.keys():
		var partes: Array = maqueta.call("_plantilla", id)
		var total := 0
		var lineas := PackedStringArray()
		for parte in partes:
			var m := parte[0] as Mesh
			for s in m.get_surface_count():
				var d: Dictionary = RenderingServer.mesh_get_surface(m.get_rid(), s)
				var n: int = int(d.get("index_count", 0)) / 3
				total += n
				var lods := PackedStringArray()
				for l in d.get("lods", []):
					lods.append("%d a %.3f" % [(l["index_data"] as PackedByteArray).size() / (2 if int(d.get("vertex_count", 0)) <= 65535 else 4) / 3, float(l["edge_length"])])
				lineas.append("      %s sup %d: %d triángulos · LOD: %s" % [m.get_class(), s, n, ", ".join(lods) if not lods.is_empty() else "NINGUNO"])
		if total >= 1000:
			print("LOD %s · copias %d · %d triángulos" % [id, (lotes[id] as Array).size(), total])
			for l in lineas:
				print(l)
