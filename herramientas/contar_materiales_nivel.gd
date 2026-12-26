extends "res://herramientas/escenario_base.gd"
## 18/12/2026 · Cuántos materiales distintos y cuántas mallas con `visibility_range` hay en un nivel ya montado (lo que dibuja el juego, no el .tscn).
##   godot --headless --path . -s res://herramientas/contar_materiales_nivel.gd -- [escena=res://escenas/...tscn]
## Agrupa por el nodo padre de primer nivel de la maqueta (muros, vestido, árboles…) para ver de dónde salen.

func _material_de(mi: MeshInstance3D, s: int) -> Material:
	var m: Material = mi.get_surface_override_material(s)
	if m == null and mi.mesh != null and s < mi.mesh.get_surface_count():
		m = mi.mesh.surface_get_material(s)
	return m


func _escenario() -> void:
	var escena: String = "res://escenas/PruebaCuevaTerrafinaPrototipo01.tscn"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("escena="):
			escena = a.substr(7)
	await cargar(escena, false, 4800)
	if maqueta == null:
		return
	await avanzar_s(2.0)
	var todos: Dictionary = {}
	var shaders: Dictionary = {}
	var por_grupo: Dictionary = {}
	var mallas: int = 0
	var con_rango: int = 0
	var sin_rango_peq: int = 0
	for n in maqueta.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		mallas += 1
		var rel: String = String(maqueta.get_path_to(mi))
		var partes: PackedStringArray = rel.split("/")
		var grupo: String = partes[0] if partes.size() > 1 else "(raíz)"
		if grupo.length() > 1 and grupo.right(1).is_valid_int():
			grupo = grupo.rstrip("0123456789_@")
		if not por_grupo.has(grupo):
			por_grupo[grupo] = {"mallas": 0, "mats": {}, "rango": 0, "peq_sin_rango": 0}
		var g: Dictionary = por_grupo[grupo]
		g["mallas"] += 1
		if mi.visibility_range_end > 0.0:
			con_rango += 1
			g["rango"] += 1
		else:
			var tam: float = mi.get_aabb().size.length() * mi.global_basis.get_scale().length() / sqrt(3.0)
			if tam < 2.0:
				sin_rango_peq += 1
				g["peq_sin_rango"] += 1
		for s in mi.mesh.get_surface_count():
			var m: Material = _material_de(mi, s)
			if m == null:
				continue
			todos[m.get_rid()] = true
			g["mats"][m.get_rid()] = true
			if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
				shaders[(m as ShaderMaterial).shader.get_rid()] = true
	print("@@MATERIALES %s: %d mallas visibles · %d materiales distintos · %d shaders propios distintos · %d con visibility_range · %d pequeñas (<2 m) sin él"
		% [escena.get_file(), mallas, todos.size(), shaders.size(), con_rango, sin_rango_peq])
	var claves: Array = por_grupo.keys()
	claves.sort_custom(func(a, b): return (por_grupo[a]["mats"] as Dictionary).size() > (por_grupo[b]["mats"] as Dictionary).size())
	for k in claves.slice(0, 12):
		var g2: Dictionary = por_grupo[k]
		print("@@MATERIALES   %-34s %5d mallas · %5d materiales · %5d con rango · %5d pequeñas sin rango" % [k, g2["mallas"], (g2["mats"] as Dictionary).size(), g2["rango"], g2["peq_sin_rango"]])
