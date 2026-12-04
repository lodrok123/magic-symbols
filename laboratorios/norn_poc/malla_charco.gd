extends RefCounted
## Un parche redondeado con faldón de laboratorio. No reconstruye la rejilla
## de AguaSim3D: permite comparar geometría y normales sin cambiar la física.
const SECTORES: int = 64
const ANILLOS: int = 12


static func crear() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normales := PackedVector3Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	for anillo in range(ANILLOS + 1):
		var r: float = float(anillo) / ANILLOS
		for i in range(SECTORES):
			var angulo: float = TAU * float(i) / SECTORES
			var contorno: float = 1.0 + 0.045 * sin(angulo * 3.0) + 0.025 * cos(angulo * 5.0)
			vertices.append(Vector3(cos(angulo) * r * 2.0 * contorno, 0.38 + 0.09 * (1.0 - pow(r, 4.0)), sin(angulo) * r * 1.5 * contorno))
			normales.append(Vector3.UP)
			uv.append(Vector2(r, float(i) / SECTORES))
	for anillo in range(ANILLOS):
		for i in range(SECTORES):
			var a: int = anillo * SECTORES + i
			var b: int = anillo * SECTORES + (i + 1) % SECTORES
			var c: int = a + SECTORES
			var d: int = b + SECTORES
			# El anillo cero repite el centro: solo emitir el triángulo con área.
			if anillo > 0:
				indices.append_array(PackedInt32Array([a, b, c]))
			indices.append_array(PackedInt32Array([b, d, c]))
	# Faldón: evita ver un plano de espesor cero al bajar la cámara.
	var borde: int = vertices.size()
	for i in range(SECTORES):
		var p: Vector3 = vertices[ANILLOS * SECTORES + i]
		var n := Vector3(p.x, 0.0, p.z).normalized()
		vertices.append(p)
		vertices.append(Vector3(p.x, 0.04, p.z))
		normales.append_array(PackedVector3Array([n, n]))
		uv.append_array(PackedVector2Array([Vector2(1.0, 0.0), Vector2(1.0, 1.0)]))
	for i in range(SECTORES):
		var a: int = borde + i * 2
		var b: int = borde + ((i + 1) % SECTORES) * 2
		indices.append_array(PackedInt32Array([a, a + 1, b, b, a + 1, b + 1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normales
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m
