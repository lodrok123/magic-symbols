extends RefCounted
## RAYO CONTRA LOS TRIÁNGULOS de una maqueta montada (mallas y MultiMesh), sin física: para las pruebas del valle de Terra Fina.
## Las posiciones son del mundo del juego.
##   var rayo := preload("res://herramientas/rayo_maqueta.gd").new(raiz)
##   var golpe := rayo.primero(desde, hasta)      # {} si no toca nada; {"distancia": d, "punto": p, "nodo": n}

var _piezas: Array[Dictionary] = []    ## {nodo, t (al mundo), malla, caja (mundo)}
var _triangulos: Dictionary = {}       ## Mesh -> [vértices, índices] por superficie


func _init(raiz: Node) -> void:
	for mi: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.find_parent("Vecino_*") != null:
			continue
		_pieza(mi, mi.global_transform, mi.mesh)
	for mm: MultiMeshInstance3D in raiz.find_children("*", "MultiMeshInstance3D", true, false):
		if not mm.is_visible_in_tree() or String(mm.name).begins_with("Motas"):
			continue
		var multi := mm.multimesh
		for i in multi.instance_count:
			_pieza(mm, mm.global_transform * multi.get_instance_transform(i), multi.mesh)


func _pieza(nodo: Node, t: Transform3D, malla: Mesh) -> void:
	_piezas.append({"nodo": nodo, "t": t, "malla": malla, "caja": t * malla.get_aabb()})


func superficies(malla: Mesh) -> Array:
	if not _triangulos.has(malla):
		var lista: Array = []
		for s in malla.get_surface_count():
			var a := malla.surface_get_arrays(s)
			var idx := PackedInt32Array()
			if a[Mesh.ARRAY_INDEX] != null:
				idx = a[Mesh.ARRAY_INDEX]
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if idx.is_empty():
				idx.resize(v.size())
				for i in v.size():
					idx[i] = i
			lista.append([v, idx])
		_triangulos[malla] = lista
	return _triangulos[malla]


## Las piezas cuya caja cumple `filtro(caja) -> bool`.
func piezas_donde(filtro: Callable) -> Array[Dictionary]:
	var res: Array[Dictionary] = []
	for p in _piezas:
		if filtro.call(p["caja"]):
			res.append(p)
	return res


func primero(desde: Vector3, hasta: Vector3) -> Dictionary:
	var mejor: Dictionary = {}
	var cerca := desde.distance_to(hasta)
	for p in _piezas:
		var caja: AABB = p["caja"]
		if caja.intersects_segment(desde, hasta) == null and not caja.has_point(desde):
			continue
		var t: Transform3D = p["t"]
		var inversa := t.affine_inverse()
		var a := inversa * desde
		var b := inversa * hasta
		for s: Array in superficies(p["malla"]):
			var v: PackedVector3Array = s[0]
			var idx: PackedInt32Array = s[1]
			for i in range(0, idx.size(), 3):
				var g: Variant = Geometry3D.segment_intersects_triangle(a, b, v[idx[i]], v[idx[i + 1]], v[idx[i + 2]])
				if g == null:
					continue
				var w: Vector3 = t * (g as Vector3)
				var d := desde.distance_to(w)
				if d < cerca:
					cerca = d
					mejor = {"distancia": d, "punto": w, "nodo": p["nodo"]}
	return mejor
