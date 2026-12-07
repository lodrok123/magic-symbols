extends "res://laboratorios/piloto_v5/v5_hierba.gd"
## Solo geometría decorativa. Conserva los shaders de estados, contacto, pisado y viento de Hierba3D.

func _malla_matojo(semilla_forma: int = 99, briznas: int = 5, alto_base: float = 0.7, alto_extra: float = 0.5) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla_forma
	for i in briznas:
		var ang := TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / float(briznas)
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var lado := Vector3(-dir.z, 0.0, dir.x)
		var alto := (alto_base + rng.randf() * alto_extra) * 0.88
		var ancho := rng.randf_range(0.055, 0.085)
		var base := dir * rng.randf_range(0.02, 0.12)
		var abre := rng.randf_range(0.30, 0.55)
		var bordes: Array[Vector3] = []
		for k in 5:
			var t := float(k) / 4.0
			var centro := base + Vector3.UP * alto * (t - t * t * 0.16) + dir * abre * t * t
			# Punta corta y redondeada: varios tramos, en lugar de un triángulo largo en forma de daga.
			var perfil: float = [0.65, 1.0, 0.88, 0.50, 0.06][k]
			bordes.append(centro - lado * ancho * float(perfil))
			bordes.append(centro + lado * ancho * float(perfil))
		for k in 4:
			for idx in [k * 2, k * 2 + 1, k * 2 + 3, k * 2, k * 2 + 3, k * 2 + 2]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(0.5, float(int(idx) / 2) / 4.0))
				st.add_vertex(bordes[idx])
	return st.commit()


func _preparar() -> void:
	super._preparar()
	for i in _mallas.size():
		_tris_variante[i] = _mallas[i].surface_get_array_len(0) / 3
