extends RefCounted
## Superficie iso de un campo 3D alimentado por las partículas compartidas.
## Marching tetrahedra evita tablas externas. Las normales son gradientes del
## mismo campo; el límite de triángulos es visible, nunca se oculta en métricas.
var tam := Vector3i(26, 28, 16)
var caja := AABB(Vector3(-0.2, 0.0, 0.7), Vector3(4.5, 4.0, 2.2))
var densidad := PackedFloat32Array()
var gradientes := PackedVector3Array()
var triangulos: int = 0
var truncada: bool = false
var cpu_us: int = 0
var vertices_unicos: int = 0
var bytes_malla: int = 0
const MAX_TRIANGULOS: int = 18000
const ISO: float = 0.25
const ESQUINAS: Array[Vector3i] = [Vector3i(0,0,0),Vector3i(1,0,0),Vector3i(1,1,0),Vector3i(0,1,0),Vector3i(0,0,1),Vector3i(1,0,1),Vector3i(1,1,1),Vector3i(0,1,1)]
const TETRA: Array = [[0,5,1,6],[0,1,2,6],[0,2,3,6],[0,3,7,6],[0,7,4,6],[0,4,5,6]]


func indice(c: Vector3i) -> int:
	return (c.z * tam.y + c.y) * tam.x + c.x


func construir(particulas: Array[Vector3], radio: float) -> ArrayMesh:
	var inicio: int = Time.get_ticks_usec()
	densidad.resize(tam.x*tam.y*tam.z)
	densidad.fill(0)
	gradientes.resize(densidad.size())
	gradientes.fill(Vector3.ZERO)
	var paso: Vector3 = caja.size / Vector3(tam - Vector3i.ONE)
	var soporte: float = radio * 1.41421356
	var soporte2: float = soporte * soporte
	var activas: Dictionary = {}
	for p in particulas:
		var minimo := Vector3i(((p - Vector3.ONE * soporte - caja.position) / paso).floor())
		var maximo := Vector3i(((p + Vector3.ONE * soporte - caja.position) / paso).ceil())
		for z in range(maxi(0,minimo.z),mini(tam.z-1,maximo.z)+1):
			for y in range(maxi(0,minimo.y),mini(tam.y-1,maximo.y)+1):
				for x in range(maxi(0,minimo.x),mini(tam.x-1,maximo.x)+1):
					var c := Vector3i(x,y,z)
					var d: Vector3 = caja.position + Vector3(c)*paso-p
					var peso: float = maxf(0,1.0-d.length_squared()/soporte2)
					var i: int = indice(c)
					densidad[i] += peso*peso
					gradientes[i] += d * (4.0*peso/soporte2)
					if peso > 0.0:
						for esquina in ESQUINAS:
							var celda: Vector3i = c - esquina
							if celda.x >= 0 and celda.y >= 0 and celda.z >= 0 and celda.x < tam.x-1 and celda.y < tam.y-1 and celda.z < tam.z-1:
								activas[celda] = true
	var vertices := PackedVector3Array()
	var normales := PackedVector3Array()
	var indices := PackedInt32Array()
	var por_arista: Dictionary = {}
	truncada = false
	triangulos = 0
	for c: Vector3i in activas:
		var ids: Array[int] = []
		var minimo: float = INF
		var maximo: float = -INF
		for esquina in ESQUINAS:
			var i: int = indice(c+esquina)
			ids.append(i)
			minimo=minf(minimo,densidad[i]); maximo=maxf(maximo,densidad[i])
		if minimo >= ISO or maximo < ISO: continue
		for tetra in TETRA:
			var dentro: Array[int] = []
			var fuera: Array[int] = []
			for k in tetra:
				if densidad[ids[k]] >= ISO: dentro.append(k)
				else: fuera.append(k)
			if dentro.is_empty() or fuera.is_empty(): continue
			var cruces: Array = []
			if dentro.size() == 2:
				for par in [[dentro[0],fuera[0]],[dentro[0],fuera[1]],[dentro[1],fuera[1]],[dentro[1],fuera[0]]]:
					cruces.append(_cruce(c,par[0],par[1],ids,paso))
			else:
				var unico: int = dentro[0] if dentro.size()==1 else fuera[0]
				var otros: Array[int] = fuera if dentro.size()==1 else dentro
				for otro in otros: cruces.append(_cruce(c,unico,otro,ids,paso))
			for k in range(1,cruces.size()-1):
				if triangulos>=MAX_TRIANGULOS:
					truncada=true
					continue
				var a: Dictionary = cruces[0]
				var b: Dictionary = cruces[k]
				var d: Dictionary = cruces[k+1]
				var cara: Vector3 = (b.p-a.p).cross(d.p-a.p)
				if cara.length_squared()<0.00000000001: continue
				if cara.dot(a.n+b.n+d.n)<0.0:
					var temporal: Dictionary=b; b=d; d=temporal
				for q in [a,b,d]:
					# Cada cruce se comparte entre tetraedros y celdas. La clave
					# discreta evita soldar por una tolerancia que cambie la forma.
					if not por_arista.has(q.arista):
						por_arista[q.arista]=vertices.size()
						vertices.append(q.p)
						normales.append(q.n)
					indices.append(int(por_arista[q.arista]))
				triangulos+=1
	var m:=ArrayMesh.new()
	if not vertices.is_empty():
		var arrays:Array=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=vertices
		arrays[Mesh.ARRAY_NORMAL]=normales
		arrays[Mesh.ARRAY_INDEX]=indices
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	vertices_unicos=vertices.size()
	bytes_malla=vertices.size()*24+indices.size()*4
	cpu_us=Time.get_ticks_usec()-inicio
	return m


func _cruce(c:Vector3i,a:int,b:int,ids:Array[int],paso:Vector3)->Dictionary:
	var t:float=(ISO-densidad[ids[a]])/(densidad[ids[b]]-densidad[ids[a]])
	var p:Vector3=(Vector3(c)+Vector3(ESQUINAS[a]).lerp(Vector3(ESQUINAS[b]),t))*paso+caja.position
	var n:Vector3=gradientes[ids[a]].lerp(gradientes[ids[b]],t).normalized()
	return {"p":p,"n":n if n.length_squared()>0.0 else Vector3.UP,"arista":Vector2i(mini(ids[a],ids[b]),maxi(ids[a],ids[b]))}
