extends RefCounted
## Campo continuo de cobertura desde la simulación. El recorte se hace en
## triángulos pequeños: conserva huecos y nunca dibuja dentro de obstáculos.
const UMBRAL: float = 0.45
const RADIO2: float = 1.21
const SUBDIVISION: int = 3


static func campo(sim: AguaSim3D, p: Vector2, minimo: float = 0.05) -> float:
	return muestra(sim,p,minimo).x

static func muestra(sim: AguaSim3D, p: Vector2, minimo: float = 0.05) -> Vector3:
	var q: Vector2 = p / sim.l - Vector2(0.5, 0.5)
	var centro := Vector2i(floori(q.x), floori(q.y))
	var suma: float = 0.0
	var grad := Vector2.ZERO
	for dy in range(-1, 3):
		for dx in range(-1, 3):
			var c: Vector2i = centro + Vector2i(dx, dy)
			if c.x < 0 or c.y < 0 or c.x >= sim.w or c.y >= sim.h:
				continue
			var i: int = c.y * sim.w + c.x
			if sim.cerrado[i] != 0 or sim.prof[i] < minimo:
				continue
			var d: Vector2 = q - Vector2(c)
			var peso: float = maxf(0.0, 1.0 - d.length_squared() / RADIO2)
			suma += peso * peso * peso
			grad += d * (-6.0*peso*peso/(RADIO2*sim.l))
	var valor: float = suma - UMBRAL
	# Recortar contra las cajas reales, no solo anular sus centros de muestreo.
	var celda := Vector2i(floori(p.x / sim.l), floori(p.y / sim.l))
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var c: Vector2i = celda + Vector2i(dx, dy)
			if c.x < 0 or c.y < 0 or c.x >= sim.w or c.y >= sim.h:
				continue
			if sim.cerrado[c.y * sim.w + c.x] == 0:
				continue
			var distancia: Vector2 = (p / sim.l - Vector2(c) - Vector2(0.5, 0.5)).abs() - Vector2(0.5, 0.5)
			var recorte: float = maxf(distancia.x,distancia.y)*3.0
			if recorte < valor:
				valor=recorte
				var diferencia: Vector2 = p/sim.l-Vector2(c)-Vector2(0.5,0.5)
				grad=Vector2(signf(diferencia.x),0)*3.0/sim.l if distancia.x>distancia.y else Vector2(0,signf(diferencia.y))*3.0/sim.l
	var limites: Array[float] = [p.x/sim.l,p.y/sim.l,sim.w-p.x/sim.l,sim.h-p.y/sim.l]
	var derivadas: Array[Vector2] = [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]
	for i in range(4):
		if limites[i]<valor:
			valor=limites[i]
			grad=derivadas[i]/sim.l
	return Vector3(valor,grad.x,grad.y)


static func perfil(sim: AguaSim3D, p: Vector2, valor: float) -> float:
	return datos_perfil(sim,p,valor).x


static func datos_perfil(sim: AguaSim3D, p: Vector2, valor: float) -> Vector3:
	# Derivada analítica del mismo campo: evita cuatro consultas por vértice.
	var dato: Vector3 = muestra(sim,p)
	var grad := Vector2(dato.y,dato.z)
	var distancia: float = maxf(0.0, valor) / maxf(grad.length(), 0.0001)
	var t: float = clampf(distancia / (sim.l * 0.42), 0.0, 1.0)
	var altura: float = sqrt(maxf(0.0, t * (2.0 - t)))
	var derivada: float = minf(8.0, (1.0-t)/maxf(0.05,altura)/(sim.l*0.42)) if t<1.0 else 0.0
	var pendiente: Vector2 = grad.normalized()*derivada
	return Vector3(altura,pendiente.x,pendiente.y)


static func crear(sim: AguaSim3D, rect: Rect2i, subdivision: int = SUBDIVISION, destino: ArrayMesh = null) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var perfiles := PackedVector2Array()
	var normales := PackedVector3Array()
	var paso: float = sim.l / subdivision
	var muestras: Dictionary = {}
	var cache_perfiles: Dictionary = {}
	for y in range(rect.position.y * subdivision, rect.end.y * subdivision):
		for x in range(rect.position.x * subdivision, rect.end.x * subdivision):
			var puntos: Array[Vector2] = [Vector2(x, y) * paso, Vector2(x, y + 1) * paso, Vector2(x + 1, y + 1) * paso, Vector2(x + 1, y) * paso]
			var valores: Array[float] = []
			for p in puntos:
				if not muestras.has(p):
					muestras[p] = campo(sim, p)
				valores.append(float(muestras[p]))
			for tri in [[0, 1, 2], [0, 2, 3]]:
				var pol: Array[Vector2] = []
				for j in range(3):
					var a: int = tri[j]
					var b: int = tri[(j + 1) % 3]
					if valores[a] >= 0.0:
						pol.append(puntos[a])
					if (valores[a] >= 0.0) != (valores[b] >= 0.0):
						var t: float = valores[a] / (valores[a] - valores[b])
						pol.append(puntos[a].lerp(puntos[b], t))
				for j in range(1, pol.size() - 1):
					var area: float = (pol[j] - pol[0]).cross(pol[j + 1] - pol[0])
					if absf(area) < 0.0000001:
						continue
					for p in [pol[0], pol[j], pol[j + 1]]:
						vertices.append(Vector3(p.x, 0, p.y))
						uvs.append(p / Vector2(sim.w * sim.l, sim.h * sim.l))
						# Los extremos interpolados están en el contorno aun si el campo
						# curvo difiere levemente: el perfil no puede crear un escalón.
						if not cache_perfiles.has(p):
							cache_perfiles[p] = datos_perfil(sim, p, maxf(0.0, campo(sim, p)))
						var dato: Vector3 = cache_perfiles[p]
						perfiles.append(Vector2(dato.x, 0))
						normales.append(Vector3(-dato.y,1.0,-dato.z).normalized())
	var m: ArrayMesh = destino if destino != null else ArrayMesh.new()
	m.clear_surfaces()
	if vertices.is_empty():
		return m
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normales
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = perfiles
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.custom_aabb = AABB(Vector3(rect.position.x * sim.l, -5, rect.position.y * sim.l), Vector3(rect.size.x * sim.l, 20, rect.size.y * sim.l))
	return m
