extends RefCounted
## Reconstruye solo el borde compartido entre playa y talud de la copia.
## La misma tabla de posiciones para ambas caras evita abrir grietas.
var vecinos := {}
var linea: float
var descenso: float

func construir(origen: Mesh, nivel: float, bajada: float) -> ArrayMesh:
	linea = nivel - 0.012
	descenso = maxf(0.0,bajada - 0.012 + 0.018)
	var playa := origen.surface_get_arrays(0)
	var pos: PackedVector3Array = playa[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = playa[Mesh.ARRAY_INDEX]
	for i in range(0,indices.size(),3):
		for j in 3:
			var a := pos[indices[i+j]]
			var b := pos[indices[i+(j+1)%3]]
			if _borde(a) and _borde(b):
				_unir(a,b)
				_unir(b,a)
	var resultado := ArrayMesh.new()
	for superficie in 2:
		_cara(origen.surface_get_arrays(superficie),superficie,resultado)
		resultado.surface_set_material(superficie,origen.surface_get_material(superficie))
	print("V6 borde compartido ",vecinos.size()," puntos, descenso ",descenso)
	return resultado

func _borde(p: Vector3) -> bool:
	return absf(p.y-linea)<0.0001

func _unir(a: Vector3,b: Vector3) -> void:
	if not vecinos.has(a):
		vecinos[a] = []
	if not vecinos[a].has(b):
		vecinos[a].append(b)

func _ajuste(p: Vector3) -> Vector3:
	var par: Array = vecinos.get(p,[])
	if par.size()!=2:
		return Vector3.ZERO
	var media: Vector3 = (par[0]+par[1])*0.5
	return ((media-p)*0.25).limit_length(0.042)

func _vertice(st: SurfaceTool,datos: Array,cara: int,i: int,j: int=-1) -> void:
	var a: Vector3 = datos[Mesh.ARRAY_VERTEX][i]
	var p := a
	var color: Color = datos[Mesh.ARRAY_COLOR][i]
	var uv := Vector2.ZERO
	if cara == 0:
		uv = datos[Mesh.ARRAY_TEX_UV2][i]
	if j >= 0:
		var b: Vector3 = datos[Mesh.ARRAY_VERTEX][j]
		p = (a+b)*0.5
		if cara == 0:
			uv = uv.lerp(datos[Mesh.ARRAY_TEX_UV2][j],0.5)
	else:
		p += _ajuste(a)
	# Dejar fijos el suelo y el fondo. La arena cruza el agua antes del cambio de material.
	var peso := 1.0-smoothstep(0.0,0.054,p.y-linea) if cara == 0 else 1.0-smoothstep(0.0,0.42,linea-p.y)
	p.y -= descenso*peso
	st.set_color(color)
	st.set_uv(Vector2(p.x,p.z))
	if cara == 0:
		st.set_uv2(uv)
	st.add_vertex(p)

func _cara(datos: Array,cara: int,destino: ArrayMesh) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ids: PackedInt32Array = datos[Mesh.ARRAY_INDEX]
	var puntos: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
	for i in range(0,ids.size(),3):
		var partido := false
		for j in 3:
			var a := ids[i+j]
			var b := ids[i+(j+1)%3]
			if _borde(puntos[a]) and _borde(puntos[b]):
				var c := ids[i+(j+2)%3]
				_vertice(st,datos,cara,a)
				_vertice(st,datos,cara,a,b)
				_vertice(st,datos,cara,c)
				_vertice(st,datos,cara,a,b)
				_vertice(st,datos,cara,b)
				_vertice(st,datos,cara,c)
				partido = true
				break
		if not partido:
			for j in 3:
				_vertice(st,datos,cara,ids[i+j])
	st.index()
	st.generate_normals()
	st.commit(destino)
