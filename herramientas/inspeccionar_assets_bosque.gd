extends SceneTree
func _initialize() -> void:
	for id in ["pn_fantasyforest_mossyrock_1", "pn_fantasyforest_bigtree1", "pn_fantasyforest_largefern2"]:
		var m := load("res://arte/pure_nature/mallas_res/" + id + "_0.res") as ArrayMesh
		print(id, " caja ", m.get_aabb(), " superficies ", m.get_surface_count())
		for i in m.get_surface_count():
			var a := m.surface_get_arrays(i)
			var colores: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
			var minimo := Color(1,1,1,1)
			var maximo := Color(0,0,0,0)
			for c in colores:
				minimo = Color(minf(minimo.r,c.r),minf(minimo.g,c.g),minf(minimo.b,c.b),minf(minimo.a,c.a))
				maximo = Color(maxf(maximo.r,c.r),maxf(maximo.g,c.g),maxf(maximo.b,c.b),maxf(maximo.a,c.a))
			print(" superficie ",i," colores ",colores.size()," min ",minimo," max ",maximo)
	quit()
