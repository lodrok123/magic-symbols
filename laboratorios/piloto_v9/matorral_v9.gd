extends RefCounted
## Mallas nuevas, no deformaciones de assets. Seis portes de arbusto de hoja ancha, de 1 u de alto.

static func crear(variante: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 912050 + variante * 79
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Masas bajas que se solapan: seis portes asimétricos, con hojas pequeñas sobre el contorno.
	_lobulo(st, Vector3(0, 0.34, 0), Vector3(0.52, 0.34, 0.46), variante * 0.37, 0.45)
	for i in 5:
		var a := float(i) * 2.39996 + variante * 0.7
		var centro := Vector3(cos(a) * rng.randf_range(0.20, 0.42), rng.randf_range(0.34, 0.66), sin(a) * rng.randf_range(0.18, 0.38))
		_lobulo(st, centro, Vector3(rng.randf_range(0.24, 0.42), rng.randf_range(0.22, 0.33), rng.randf_range(0.26, 0.39)), a, rng.randf_range(0.35, 0.65))
	var ramas := 16 + variante % 4
	for i in ramas:
		var ang := float(i) * 2.39996 + rng.randf_range(-0.22, 0.22)
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var h := rng.randf_range(0.36, 0.82)
		var radio := rng.randf_range(0.28, 0.68)
		for j in 2:
			var t := 0.70 + float(j) * 0.23
			var centro := dir * radio * t + Vector3.UP * h * (0.25 + 0.75 * t)
			var lateral := dir.rotated(Vector3.UP, -1.0 if j % 2 == 0 else 1.0)
			var largo := rng.randf_range(0.17, 0.27)
			_hoja(st, centro, (lateral + Vector3.UP * rng.randf_range(0.1, 0.55)).normalized(), largo, rng.randf_range(0.065, 0.095), rng.randf_range(0.35, 0.75))
			_hoja(st, centro, (dir * 0.55 + Vector3.UP * 0.7).normalized(), largo * 0.85, 0.07, rng.randf_range(0.45, 0.85))
	return st.commit()


static func _hoja(st: SurfaceTool, base: Vector3, dir: Vector3, largo: float, ancho: float, tono: float) -> void:
	var lado := dir.cross(Vector3.UP).normalized()
	var centro := base + dir * largo * 0.5 + Vector3.UP * largo * 0.10
	for i in 8:
		var puntos: Array[Vector3] = [centro]
		for k in [i, (i + 1) % 8]:
			var a := TAU * float(k) / 8.0
			puntos.append(base + dir * largo * (0.5 + cos(a) * 0.5) + lado * sin(a) * ancho)
		for p in puntos:
			st.set_normal((Vector3.UP + dir * 0.15).normalized())
			st.set_color(Color(tono, clampf(p.y, 0.0, 1.0), 0.0))
			st.add_vertex(p)


static func _lobulo(st: SurfaceTool, centro: Vector3, radio: Vector3, fase: float, tono: float) -> void:
	var vueltas := 12
	var anillos := 7
	for j in anillos:
		for i in vueltas:
			for d in [Vector2i(i, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i + 1, j)]:
				var a := TAU * float(d.x) / float(vueltas)
				var b := PI * float(d.y) / float(anillos)
				var n := Vector3(sin(b) * cos(a), cos(b), sin(b) * sin(a))
				var abulta := 1.0 + sin(a * 3.0 + fase) * sin(b) * 0.08 + sin(b * 4.0 + fase) * 0.035
				var p := centro + n * radio * abulta
				st.set_normal(n)
				st.set_color(Color(tono, clampf(p.y, 0.0, 1.0), 0.0))
				st.add_vertex(p)
