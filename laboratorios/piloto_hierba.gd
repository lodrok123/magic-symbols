extends "res://presentacion/hierba_3d.gd"
## Briznas estrechas para el piloto. Conserva viento, pisado, quemado y crecimiento del juego.
## Mismo número de triángulos por variante que Hierba3D; cambia solo la forma del matojo.

func _malla_matojo(semilla_forma: int = 99, briznas: int = 5, alto_base: float = 0.7, alto_extra: float = 0.5) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla_forma
	for i in briznas:
		var ang := rng.randf() * TAU
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var lado := Vector3(-dir.z, 0.0, dir.x)
		var alto := alto_base + rng.randf() * alto_extra
		var ancho := rng.randf_range(0.055, 0.09)
		var base := Vector3(rng.randf_range(-0.45, 0.45), 0, rng.randf_range(-0.45, 0.45))
		var medio := base + Vector3.UP * alto * 0.58 + dir * 0.08
		var punta := base + Vector3.UP * alto + dir * rng.randf_range(0.15, 0.30)
		var a := base - lado * ancho
		var b := base + lado * ancho
		var c := medio - lado * ancho * 0.52
		var d := medio + lado * ancho * 0.52
		for v in [[a, 0.0], [b, 0.0], [d, 0.58], [a, 0.0], [d, 0.58], [c, 0.58], [c, 0.58], [d, 0.58], [punta, 1.0]]:
			st.set_uv(Vector2(0.5, v[1]))
			st.set_normal(Vector3.UP)
			st.add_vertex(v[0])
	return st.commit()
