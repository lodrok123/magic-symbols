extends "res://herramientas/escenario_base.gd"
## Diagnóstico (7/12/2026): qué materiales pintan la Cueva de Terra Fina y cuánta superficie de malla lleva cada uno.
##   godot --path . --headless -s res://herramientas/diag_materiales_cueva.gd -- [escena=res://...tscn]

func _escenario() -> void:
	var ruta := "res://escenas/PruebaCueva_Terrafina.tscn"
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("escena="):
			ruta = String(a).substr(7)
	await cargar(ruta, false, 2400)
	if maqueta == null:
		return
	await avanzar(300)
	var cuenta: Dictionary = {}
	for g in maqueta.find_children("*", "GeometryInstance3D", true, false):
		var mats: Array = []
		var gi := g as GeometryInstance3D
		if gi.material_override != null:
			mats.append(gi.material_override)
		var malla: Mesh = null
		if gi is MeshInstance3D:
			malla = (gi as MeshInstance3D).mesh
			if malla != null and gi.material_override == null:
				for i in malla.get_surface_count():
					var m: Material = (gi as MeshInstance3D).get_surface_override_material(i)
					mats.append(m if m != null else malla.surface_get_material(i))
		elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:
			malla = (gi as MultiMeshInstance3D).multimesh.mesh
			if malla != null and gi.material_override == null:
				for i in malla.get_surface_count():
					mats.append(malla.surface_get_material(i))
		for m in mats:
			var clave := _clave(m)
			cuenta[clave] = int(cuenta.get(clave, 0)) + 1
	var claves := cuenta.keys()
	claves.sort_custom(func(x, y): return cuenta[x] > cuenta[y])
	for k in claves:
		print("MAT ", cuenta[k], "  ", k)


func _clave(m: Material) -> String:
	if m == null:
		return "(nulo)"
	if m is StandardMaterial3D:
		var t: Texture2D = (m as StandardMaterial3D).albedo_texture
		return "STD %s | %s | %s" % [m.resource_path.get_file(), t.resource_path if t else "-", (m as StandardMaterial3D).albedo_color.to_html(false)]
	if m is ShaderMaterial:
		var sh: Shader = (m as ShaderMaterial).shader
		var tex := ""
		if sh != null:
			for u in sh.get_shader_uniform_list():
				var v = (m as ShaderMaterial).get_shader_parameter(u.name)
				if v is Texture2D:
					tex += " %s=%s" % [u.name, (v as Texture2D).resource_path.get_file()]
				elif v is Color:
					tex += " %s=%s" % [u.name, (v as Color).to_html(false)]
			tex += " | " + sh.code.substr(0, 90).replace("\n", " ")
		return "SHD %s | %s | %s" % [m.resource_path.get_file(), sh.resource_path if sh else "-", tex]
	return m.get_class()
