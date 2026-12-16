extends "res://herramientas/escenario_base.gd"
## 16/12 (Pablo: «el viento no debería afectar a los troncos»). Lista, por malla que se mece con el viento,
## dónde empieza la copa (`viento_desde`) y falla si un árbol (VIENTO_DECORADO de árbol) se mece desde el pie.
##   set MS_MEDIR_NIVEL=BosqueProto01 & godot --path . --script res://herramientas/prueba_viento_troncos.gd

const NIVELES := {
	"Bosque_01": "res://escenas/PruebaBosque01.tscn",
	"BosqueProto01": "res://escenas/PruebaBosqueProto01.tscn",
	"Pantano": "res://escenas/PruebaPantano01.tscn",
}


func _escenario() -> void:
	var nombre := OS.get_environment("MS_MEDIR_NIVEL")
	if not NIVELES.has(nombre):
		nombre = "BosqueProto01"
	Flags.nuevo()
	Estado.nuevo()
	await cargar(NIVELES[nombre], true)
	await avanzar(5)
	var vistas := {}
	for n in maqueta.find_children("*", "GeometryInstance3D", true, false):
		var malla: Mesh = null
		if n is MeshInstance3D:
			malla = n.mesh
		elif n is MultiMeshInstance3D and n.multimesh != null:
			malla = n.multimesh.mesh
		if malla == null:
			continue
		var mats := []
		if n.material_override != null:
			mats.append(n.material_override)
		for s in malla.get_surface_count():
			mats.append(malla.surface_get_material(s))
		for m in mats:
			if m is ShaderMaterial and float(m.get_shader_parameter("viento") if m.get_shader_parameter("viento") != null else 0.0) > 0.0:
				var clave := str(malla.get_aabb())
				if vistas.has(clave):
					continue
				if m.shader == null or not m.shader.code.contains("viento_desde"):
					continue
				var d: float = Ocluso3D.inicio_copa(malla)
				vistas[clave] = d
				var caja := malla.get_aabb()
				var arbol: bool = caja.size.y > 2.0 * maxf(caja.size.x, caja.size.z) * 0.6 and caja.size.y > 1.5
				if OS.get_environment("MS_PERFIL") != "":
					print("  PERFIL ", _perfil(malla))
					for s in malla.get_surface_count():
						var vs: PackedVector3Array = (malla as ArrayMesh).surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
						var lo := INF
						var hi := -INF
						for v in vs:
							lo = minf(lo, v.y)
							hi = maxf(hi, v.y)
						var mt = malla.surface_get_material(s)
						var tex = mt.get_shader_parameter("tex_albedo") if mt is ShaderMaterial else null
						print("  SUP %d verts %d y %.2f..%.2f mat %s tex %s" % [s, vs.size(), (lo - caja.position.y) / caja.size.y, (hi - caja.position.y) / caja.size.y, mt.resource_name if mt else "-", tex.resource_path.get_file() if tex else "-"])
				print("MALLA %-40s alto %.2f ancho %.2f copa_desde %.2f %s" % [malla.resource_name, caja.size.y, maxf(caja.size.x, caja.size.z), d, "ARBOL" if arbol else ""])
				if arbol:
					_ok("tronco quieto en %s" % malla.resource_name, d > 0.05, "copa desde %.2f" % d)
	_ok("hay piezas con viento", not vistas.is_empty())


func _perfil(malla: Mesh) -> String:
	var caja := malla.get_aabb()
	var mn := []
	var mx := []
	for r in 24:
		mn.append(Vector2(INF, INF))
		mx.append(Vector2(-INF, -INF))
	for s in malla.get_surface_count():
		for v in (malla as ArrayMesh).surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			var r: int = clampi(int((v.y - caja.position.y) / caja.size.y * 24), 0, 23)
			mn[r] = mn[r].min(Vector2(v.x, v.z))
			mx[r] = mx[r].max(Vector2(v.x, v.z))
	var t := "%d sup: " % malla.get_surface_count()
	for r in 24:
		t += "%.2f " % (maxf(mx[r].x - mn[r].x, mx[r].y - mn[r].y) / maxf(caja.size.x, caja.size.z) if mn[r].x < INF else -1.0)
	return t