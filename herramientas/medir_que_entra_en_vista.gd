extends "res://herramientas/escenario_base.gd"
## 20/12/2026 · QUÉ MALLAS ENTRAN EN LA VISTA DE LA CÁMARA AL DAR UN PASO (para el tirón de ~100 ms de la cueva la primera vez que se echa a andar). CON VENTANA:
##   godot --path . --resolution 1600x900 -s res://herramientas/medir_que_entra_en_vista.gd -- [escena=res://escenas/TerrafinaC.tscn] [desde=64,8] [hasta=66,8]
## Con la jugadora en `desde`, lista las mallas visibles cuyo cuadro cae DENTRO del frustum; la mueve a `hasta` y lista las que entran de nuevo, agrupadas
## por el nodo padre de arriba (nombre y escena/script) con su número de materiales y shaders.

func _en_vista(cam: Camera3D, mi: GeometryInstance3D) -> bool:
	var caja: AABB = mi.global_transform * mi.get_aabb()
	for i in 8:
		if cam.is_position_in_frustum(caja.get_endpoint(i)):
			return true
	return cam.is_position_in_frustum(caja.get_center())


func _vistas(cam: Camera3D) -> Dictionary:
	var d: Dictionary = {}
	for n in maqueta.find_children("*", "GeometryInstance3D", true, false):
		var mi := n as GeometryInstance3D
		if mi.is_visible_in_tree() and _en_vista(cam, mi):
			d[mi.get_instance_id()] = true
	return d


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	var escena: String = "res://escenas/TerrafinaC.tscn"
	var desde := Vector2i(64, 8)
	var hasta := Vector2i(66, 8)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("escena="):
			escena = a.substr(7)
		elif a.begins_with("desde="):
			var p: PackedStringArray = a.substr(6).split(",")
			desde = Vector2i(int(p[0]), int(p[1]))
		elif a.begins_with("hasta="):
			var p2: PackedStringArray = a.substr(6).split(",")
			hasta = Vector2i(int(p2[0]), int(p2[1]))
	await cargar(escena, false, 4800)
	if maqueta == null:
		return
	colocar_jugador(desde)
	await avanzar_s(2.0)
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	var antes: Dictionary = _vistas(cam)
	colocar_jugador(hasta)
	await avanzar_s(0.0)
	await process_frame
	await process_frame
	var despues: Dictionary = _vistas(cam)
	var nuevos: Dictionary = {}
	for id in despues:
		if not antes.has(id):
			var gi: GeometryInstance3D = instance_from_id(id) as GeometryInstance3D
			var mi: MeshInstance3D = gi as MeshInstance3D
			if mi == null:
				var vacio := {"mallas": 0, "materiales": 0, "shaders": {}}
				var raiz2: Node = gi
				while raiz2.get_parent() != null and raiz2.get_parent() != maqueta and raiz2.get_parent() != root:
					raiz2 = raiz2.get_parent()
				var k2: String = "%s <%s>" % [raiz2.name, gi.get_class()]
				var d2: Dictionary = nuevos.get(k2, vacio)
				d2["mallas"] += 1
				nuevos[k2] = d2
				continue
			var raiz: Node = mi
			while raiz.get_parent() != null and raiz.get_parent() != maqueta and raiz.get_parent() != root:
				raiz = raiz.get_parent()
			var clave: String = "%s [%s]" % [raiz.name, raiz.get_class() if raiz.get_script() == null else (raiz.get_script() as Script).resource_path.get_file()]
			var d: Dictionary = nuevos.get(clave, {"mallas": 0, "materiales": 0, "shaders": {}})
			d["mallas"] += 1
			for s in mi.mesh.get_surface_count():
				var m: Material = mi.get_active_material(s)
				if m != null:
					d["materiales"] += 1
					var k: String = (m as ShaderMaterial).shader.resource_path if m is ShaderMaterial and (m as ShaderMaterial).shader != null else m.get_class()
					d["shaders"][k.get_file()] = true
			nuevos[clave] = d
	print("@@VISTA en vista antes %d · después %d · entran %d" % [antes.size(), despues.size(), despues.size() - antes.size()])
	var claves: Array = nuevos.keys()
	claves.sort_custom(func(a, b): return nuevos[a]["mallas"] > nuevos[b]["mallas"])
	for k in claves.slice(0, 25):
		print("@@VISTA   %-40s %4d mallas · %4d materiales · shaders %s" % [k, nuevos[k]["mallas"], nuevos[k]["materiales"], str(nuevos[k]["shaders"].keys()).left(150)])
	for n in maqueta.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		var d_l: float = l.global_position.distance_to(jugador.global_position)
		if d_l < 40.0 and l.is_visible_in_tree():
			var rango: float = (l as OmniLight3D).omni_range if l is OmniLight3D else ((l as SpotLight3D).spot_range if l is SpotLight3D else 0.0)
			print("@@VISTA luz %s %s a %.1f u · sombra %s · rango %.1f · energía %.2f · mode %s · padre %s" % [l.get_class(), l.name, d_l, str(l.shadow_enabled), rango, l.light_energy, str(l.light_bake_mode), l.get_parent().name])
	print("@@VISTA fin")
