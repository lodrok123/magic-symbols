extends RefCounted
## 13/12/2026 (Pablo, revisión de reactivos, `l_cuenco`: «revisar el shader del agua y su forma, no se adapta al cuenco»).
## LÁMINA A LA MEDIDA DE UN HUECO: los cuencos y pilas de Meshy no tienen el hueco redondo ni centrado, así que un disco o se queda corto (rendija entre el
## agua y la piedra) o asoma por fuera de la pared. Esto mide el hueco de la malla a una altura dada (un rayo horizontal por dirección desde el eje hasta la
## primera cara) y devuelve una lámina con ESA forma, metida `margen` dentro de la pared para que sea la piedra la que la recorte.
## Sin `class_name` (se precarga): `const LaminaHueco = preload("res://presentacion/lamina_hueco.gd")`.
##   LaminaHueco.malla(malla_del_cuenco, altura, escala, margen)  ->  ArrayMesh (o null si la malla no tiene hueco a esa altura)
## La lámina sale en las unidades de la malla multiplicadas por `escala`, con su origen en el eje de la malla (x = z = 0) y a la altura y = 0.

const RAYOS: int = 56
static var _hechas: Dictionary = {}


static func malla(origen: Mesh, altura: float, escala: float = 1.0, margen: float = 0.012) -> ArrayMesh:
	if origen == null:
		return null
	var clave: String = "%d|%.4f|%.4f|%.4f" % [origen.get_rid().get_id(), altura, escala, margen]
	if _hechas.has(clave):
		return _hechas[clave]
	var radios: PackedFloat32Array = radios_del_hueco(origen, altura)
	var lamina: ArrayMesh = null
	if radios.size() == RAYOS:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var r_max: float = 0.0
		for r in radios:
			r_max = maxf(r_max, r + margen)
		for k in range(RAYOS):
			var a0: float = TAU * float(k) / float(RAYOS)
			var a1: float = TAU * float((k + 1) % RAYOS) / float(RAYOS)
			var p0 := Vector3(cos(a0), 0.0, sin(a0)) * (radios[k] + margen) * escala
			var p1 := Vector3(cos(a1), 0.0, sin(a1)) * (radios[(k + 1) % RAYOS] + margen) * escala
			for p in [Vector3.ZERO, p1, p0]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(0.5 + p.x / (2.0 * r_max * escala), 0.5 + p.z / (2.0 * r_max * escala)))
				st.add_vertex(p)
		lamina = st.commit()
	_hechas[clave] = lamina
	return lamina


## Radio del hueco en cada una de las RAYOS direcciones (unidades de la malla), o vacío si desde el eje no se encuentra pared en la mayoría.
static func radios_del_hueco(origen: Mesh, altura: float) -> PackedFloat32Array:
	var caras: PackedVector3Array = origen.get_faces()
	# Solo las caras que cruzan el plano de la lámina.
	var cruzan: Array = []
	for i in range(0, caras.size(), 3):
		var y0: float = minf(caras[i].y, minf(caras[i + 1].y, caras[i + 2].y))
		var y1: float = maxf(caras[i].y, maxf(caras[i + 1].y, caras[i + 2].y))
		if y0 <= altura and y1 >= altura:
			cruzan.append(i)
	var desde := Vector3(0.0, altura, 0.0)
	var radios := PackedFloat32Array()
	var validos: Array = []
	for k in range(RAYOS):
		var a: float = TAU * float(k) / float(RAYOS)
		var dir := Vector3(cos(a), 0.0, sin(a))
		var cerca: float = -1.0
		for i in cruzan:
			var toca: Variant = Geometry3D.ray_intersects_triangle(desde, dir, caras[i], caras[i + 1], caras[i + 2])
			if toca != null:
				var d: float = (toca as Vector3).distance_to(desde)
				if d > 0.02 and (cerca < 0.0 or d < cerca):
					cerca = d
		radios.append(cerca)
		if cerca > 0.0:
			validos.append(cerca)
	if validos.size() < RAYOS * 3 / 4:
		return PackedFloat32Array()
	validos.sort()
	var mediana: float = validos[validos.size() / 2]
	for k in range(RAYOS):
		if radios[k] <= 0.0 or radios[k] > mediana * 1.25:      # un rayo que se cuela por una rendija de la malla
			radios[k] = mediana
	return radios
