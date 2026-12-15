extends "res://herramientas/escenario_base.gd"
## 16/12/2026 · CENSO DE TRIÁNGULOS de una escena: suma los triángulos de cada malla (sueltas y en lotes MultiMesh), agrupados por recurso de malla,
## y enseña los 25 grupos que más pesan, con cuántos proyectan sombra. Sin ventana.
##   godot --headless --path . --script res://herramientas/censo_triangulos.gd -- res://escenas/PruebaDemoNovedades.tscn


func _tris(m: Mesh) -> int:
	if m == null:
		return 0
	var n := 0
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var idx: Variant = a[Mesh.ARRAY_INDEX]
		if idx != null and (idx as PackedInt32Array).size() > 0:
			n += (idx as PackedInt32Array).size() / 3
		elif a[Mesh.ARRAY_VERTEX] != null:
			n += (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return n


func _clave(n: Node, m: Mesh) -> String:
	var ruta := m.resource_path if m != null else ""
	if ruta == "":
		var p: Node = n
		var nombres := PackedStringArray()
		while p != null and p != maqueta and nombres.size() < 3:
			nombres.append(String(p.name).rstrip("0123456789_@"))
			p = p.get_parent()
		nombres.reverse()
		ruta = "(sin archivo) " + "/".join(nombres)
	return ruta


func _escenario() -> void:
	kit_de_pruebas = false
	var args: PackedStringArray = OS.get_cmdline_user_args()
	await cargar(args[0] if args.size() > 0 else "res://escenas/PruebaDemoNovedades.tscn", false, 4800)
	if maqueta == null:
		return
	await avanzar(60)
	var grupos: Dictionary = {}      # clave -> [triángulos, copias, con sombra, por copia]
	var cache: Dictionary = {}
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var m: Mesh = null
		var copias := 1
		if n is MeshInstance3D:
			m = (n as MeshInstance3D).mesh
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			m = (n as MultiMeshInstance3D).multimesh.mesh
			copias = (n as MultiMeshInstance3D).multimesh.instance_count
		if m == null or not (n as Node3D).is_visible_in_tree():
			continue
		if not cache.has(m):
			cache[m] = _tris(m)
		var k := _clave(n, m)
		var g: Array = grupos.get(k, [0, 0, 0, int(cache[m])])
		g[0] += int(cache[m]) * copias
		g[1] += copias
		if (n as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			g[2] += int(cache[m]) * copias
		grupos[k] = g
	var claves: Array = grupos.keys()
	claves.sort_custom(func(a, b): return int(grupos[a][0]) > int(grupos[b][0]))
	var total := 0
	var sombra := 0
	for k in claves:
		total += int(grupos[k][0])
		sombra += int(grupos[k][2])
	print("CENSO total %d triángulos en escena, %d proyectan sombra, %d grupos" % [total, sombra, claves.size()])
	for k in claves.slice(0, 25):
		var g: Array = grupos[k]
		print("CENSO %10d  copias %6d  por copia %7d  sombra %10d  %s" % [g[0], g[1], g[3], g[2], k])
