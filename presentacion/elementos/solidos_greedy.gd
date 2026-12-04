extends RefCounted
## Fusiona rectángulos coplanares del mismo material. Solo emite caras
## expuestas; las fronteras entre materiales no desaparecen del inventario.
var caras_sin_fusionar: int = 0
var rectangulos: int = 0

func construir(celdas: Dictionary, lado: float = 1.0) -> ArrayMesh:
	caras_sin_fusionar = 0
	rectangulos = 0
	var planos: Dictionary = {}
	for c: Vector3i in celdas:
		for eje in range(3):
			for signo in [-1,1]:
				var vecino: Vector3i = c
				vecino[eje] += signo
				if celdas.has(vecino): continue
				var u: int = (eje+1)%3
				var v: int = (eje+2)%3
				var clave := Vector3i(eje,signo,c[eje]+(1 if signo>0 else 0))
				if not planos.has(clave): planos[clave] = {}
				planos[clave][Vector2i(c[u],c[v])] = celdas[c]
				caras_sin_fusionar += 1
	var vertices := PackedVector3Array()
	var normales := PackedVector3Array()
	var colores := PackedColorArray()
	for clave: Vector3i in planos:
		var mapa: Dictionary = planos[clave]
		while not mapa.is_empty():
			var orden: Array = mapa.keys()
			orden.sort_custom(func(a: Vector2i,b: Vector2i) -> bool: return a.y<b.y or (a.y==b.y and a.x<b.x))
			var inicio: Vector2i = orden[0]
			var material: int = int(mapa[inicio])
			var ancho: int = 1
			while mapa.get(inicio+Vector2i(ancho,0),-1)==material: ancho+=1
			var alto: int = 1
			var seguir: bool = true
			while seguir:
				for x in range(ancho):
					if mapa.get(inicio+Vector2i(x,alto),-1)!=material: seguir=false; break
				if seguir: alto+=1
			for y in range(alto):
				for x in range(ancho): mapa.erase(inicio+Vector2i(x,y))
			var eje: int = clave.x
			var u: int = (eje+1)%3
			var v: int = (eje+2)%3
			var puntos: Array[Vector3] = []
			for uv in [inicio,inicio+Vector2i(ancho,0),inicio+Vector2i(ancho,alto),inicio+Vector2i(0,alto)]:
				var p := Vector3.ZERO
				p[eje]=float(clave.z)*lado
				p[u]=float(uv.x)*lado
				p[v]=float(uv.y)*lado
				puntos.append(p)
			var normal := Vector3.ZERO
			normal[eje]=clave.y
			var indices: Array = [0,2,1,0,3,2] if clave.y>0 else [0,1,2,0,2,3]
			for i in indices:
				vertices.append(puntos[i])
				normales.append(normal)
				colores.append(Color(0.53,0.36,0.18) if material==1 else Color(0.32,0.62,0.41))
			rectangulos+=1
	var m := ArrayMesh.new()
	if not vertices.is_empty():
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=vertices
		arrays[Mesh.ARRAY_NORMAL]=normales
		arrays[Mesh.ARRAY_COLOR]=colores
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return m

func crear_cuerpo(celdas: Dictionary, lado: float = 1.0) -> StaticBody3D:
	var cuerpo := StaticBody3D.new()
	# Colisión cóncava estática de las mismas caras: ningún agujero invisible.
	var m: ArrayMesh = construir(celdas,lado)
	if m.get_surface_count()>0:
		var col := CollisionShape3D.new()
		col.shape=m.create_trimesh_shape()
		cuerpo.add_child(col)
	return cuerpo
