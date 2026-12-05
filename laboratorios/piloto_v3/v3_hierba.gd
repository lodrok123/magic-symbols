extends "res://presentacion/hierba_3d.gd"
## Hierba del piloto V3: briznas finas y curvadas en abanico, apoyadas sobre el relieve. Conserva viento, pisado, quemado y crecimiento
## del juego (es Hierba3D); cambia la forma del matojo y su altura sobre los montículos. Mismo número de triángulos por brizna.

func _malla_matojo(semilla_forma: int = 99, briznas: int = 5, alto_base: float = 0.7, alto_extra: float = 0.5) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla_forma
	for i in briznas:
		# Abanico: las briznas salen de un mismo pie y se abren hacia fuera.
		var ang := TAU * (float(i) + rng.randf_range(-0.35, 0.35)) / float(briznas)
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var lado := Vector3(-dir.z, 0.0, dir.x)
		var alto := alto_base + rng.randf() * alto_extra
		var ancho := rng.randf_range(0.06, 0.10)
		var base := dir * rng.randf_range(0.02, 0.16) + Vector3(rng.randf_range(-0.25, 0.25), 0.0, rng.randf_range(-0.25, 0.25))
		var abre := rng.randf_range(0.10, 0.34)
		var medio := base + Vector3.UP * alto * 0.60 + dir * abre * 0.35
		var punta := base + Vector3.UP * alto + dir * abre
		var a := base - lado * ancho
		var b := base + lado * ancho
		var c := medio - lado * ancho * 0.55
		var d := medio + lado * ancho * 0.55
		for v in [[a, 0.0], [b, 0.0], [d, 0.6], [a, 0.0], [d, 0.6], [c, 0.6], [c, 0.6], [d, 0.6], [punta, 1.0]]:
			st.set_uv(Vector2(0.5, v[1]))
			st.set_normal(Vector3.UP)
			st.add_vertex(v[0])
	return st.commit()


func _multimalla(malla: Mesh, trs: Array[Transform3D], tintes: PackedColorArray, padre: Node3D, nombre: String) -> void:
	for i in trs.size():
		var t := trs[i]
		t.origin.y += Terreno3D.realce_en(t.origin)
		trs[i] = t
	super._multimalla(malla, trs, tintes, padre, nombre)
