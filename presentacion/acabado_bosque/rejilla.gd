extends RefCounted
## «¿Hay ya un punto a menos de `dist`?» sin recorrer la lista entera: los puntos se
## guardan por celdas de `dist` de lado y solo se miran las 9 celdas vecinas.
## Da lo mismo que `lista.any(distancia < dist)`, que en mapas grandes tardaba segundos.

static func _celda(p: Vector3, dist: float) -> Vector2i:
	return Vector2i(floori(p.x/dist),floori(p.z/dist))

static func cerca(rejilla: Dictionary, p: Vector3, dist: float) -> bool:
	var c := _celda(p,dist)
	for dy in range(-1,2):
		for dx in range(-1,2):
			for q: Vector3 in rejilla.get(c+Vector2i(dx,dy),[]):
				if p.distance_to(q) < dist:
					return true
	return false

static func poner(rejilla: Dictionary, p: Vector3, dist: float) -> void:
	var c := _celda(p,dist)
	if not rejilla.has(c):
		rejilla[c] = []
	rejilla[c].append(p)
