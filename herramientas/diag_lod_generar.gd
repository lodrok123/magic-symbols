extends SceneTree
## 16/12/2026 · ¿Se pueden generar LOD para los árboles de Meshy? Carga cada .glb, cuenta vértices y triángulos y prueba ImporterMesh.generate_lods
## con varios ángulos de fusión de normales. Sin ventana.
##   godot --headless --path . --script res://herramientas/diag_lod_generar.gd

const ARBOLES: Array = ["res://arte/meshy/piezas/pino.glb", "res://arte/meshy/piezas/arbol_viejo.glb", "res://arte/meshy/piezas/sauce.glb"]


func _malla(n: Node) -> Mesh:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		return (n as MeshInstance3D).mesh
	for h in n.get_children():
		var m := _malla(h)
		if m != null:
			return m
	return null


func _lods(m: Mesh) -> String:
	var partes := PackedStringArray()
	for s in m.get_surface_count():
		var d: Dictionary = RenderingServer.mesh_get_surface(m.get_rid(), s)
		var bytes: int = 2 if int(d.get("vertex_count", 0)) <= 65535 else 4
		for l in d.get("lods", []):
			partes.append("%d a %.3f" % [(l["index_data"] as PackedByteArray).size() / bytes / 3, float(l["edge_length"])])
	return ", ".join(partes) if not partes.is_empty() else "NINGUNO"


func _initialize() -> void:
	for ruta in ARBOLES:
		var escena := (load(ruta) as PackedScene).instantiate()
		var m := _malla(escena)
		var a := m.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var unicos: Dictionary = {}
		for p in v:
			unicos[p.snapped(Vector3.ONE * 0.0001)] = true
		print("ARBOL %s · %d vértices (%d posiciones distintas) · %d triángulos · LOD importados: %s" % [ruta.get_file(), v.size(), unicos.size(),
			(a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3, _lods(m)])
		for angulo in [25.0, 60.0, 120.0, 180.0]:
			var im := ImporterMesh.new()
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, m.surface_get_material(0), "s0")
			im.generate_lods(angulo, 0.0, [])
			print("   fusión %3.0f° → %s" % [angulo, _lods(im.get_mesh())])
		# ¿Por qué no salen? Si cada triángulo lleva sus propios vértices, el simplificador no puede colapsar aristas. Se sueldan los vértices que
		# comparten posición y UV (la normal pasa a ser la media) y se vuelve a probar.
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var nor: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var de: Dictionary = {}
		var nv := PackedVector3Array()
		var nuv := PackedVector2Array()
		var nn := PackedVector3Array()
		var remap := PackedInt32Array()
		remap.resize(v.size())
		for i in v.size():
			var k := "%s|%s" % [v[i].snapped(Vector3.ONE * 0.0001), uv[i].snapped(Vector2.ONE * 0.0005)]
			if not de.has(k):
				de[k] = nv.size()
				nv.append(v[i])
				nuv.append(uv[i])
				nn.append(Vector3.ZERO)
			remap[i] = de[k]
			nn[de[k]] += nor[i]
		for i in nn.size():
			nn[i] = nn[i].normalized()
		var nidx := PackedInt32Array()
		for i in idx:
			nidx.append(remap[i])
		var b: Array = []
		b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_VERTEX] = nv
		b[Mesh.ARRAY_NORMAL] = nn
		b[Mesh.ARRAY_TEX_UV] = nuv
		b[Mesh.ARRAY_INDEX] = nidx
		var im2 := ImporterMesh.new()
		im2.add_surface(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, m.surface_get_material(0), "s0")
		im2.generate_lods(60.0, 0.0, [])
		print("   soldando posición + UV: %d vértices → %s" % [nv.size(), _lods(im2.get_mesh())])
		escena.free()
	quit(0)
