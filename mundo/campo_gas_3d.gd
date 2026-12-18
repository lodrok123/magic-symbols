extends RefCounted
## Campo de concentración real en celdas, con transferencia conservativa a
## seis vecinos. Las pérdidas son explícitas; no se confunden con textura.
var tam := Vector3i(18, 12, 16)
var lado: float = 0.35
var origen := Vector3.ZERO
var concentracion := PackedFloat32Array()
var bloqueada := PackedByteArray()
var viento := Vector3(0.4, 1.8, 0)
## Si existe, se consulta en el centro de cada celda activa en coordenadas del campo.
var flujo_local: Callable
var disipacion: float = 0.15
var perdida: float = 0.0
var inyectado: float = 0.0
var version: int = 0
var siguiente := PackedFloat32Array()
var _acumulado: float = 0.0
const DIRECCIONES: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]


func configurar(dim: Vector3i, paso: float, base: Vector3) -> void:
	tam = dim
	lado = paso
	origen = base
	concentracion.resize(tam.x * tam.y * tam.z)
	concentracion.fill(0)
	bloqueada.resize(concentracion.size())
	bloqueada.fill(0)
	siguiente.resize(concentracion.size())
	version += 1


func indice(c: Vector3i) -> int:
	return (c.z * tam.y + c.y) * tam.x + c.x


func dentro(c: Vector3i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.z >= 0 and c.x < tam.x and c.y < tam.y and c.z < tam.z


func celda(pos: Vector3) -> Vector3i:
	var q: Vector3 = (pos - origen) / lado
	return Vector3i(floori(q.x), floori(q.y), floori(q.z))


func anadir(pos: Vector3, cantidad: float) -> float:
	if not is_finite(cantidad) or cantidad <= 0.0: return 0.0
	var c: Vector3i = celda(pos)
	if not dentro(c) or bloqueada[indice(c)] != 0: return 0.0
	concentracion[indice(c)] += cantidad
	inyectado += cantidad
	version += 1
	return cantidad


func bloquear(c: Vector3i, si: bool) -> void:
	if not dentro(c): return
	var i: int = indice(c)
	if si:
		# En el banco los obstáculos se colocan antes de emitir. Cambiar uno
		# después cuenta la expulsión como pérdida explícita y verificable.
		perdida += concentracion[i]
		concentracion[i] = 0.0
	bloqueada[i] = 1 if si else 0
	version += 1


func paso(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0: return
	_acumulado = minf(_acumulado + delta, 0.3)
	while _acumulado >= 0.1:
		_acumulado -= 0.1
		_avanzar(0.1)


func _avanzar(dt: float) -> void:
	siguiente = concentracion.duplicate()
	var cambio: bool = false
	for z in range(tam.z):
		for y in range(tam.y):
			for x in range(tam.x):
				var c := Vector3i(x, y, z)
				var i: int = indice(c)
				var valor: float = concentracion[i]
				if valor <= 0.000001 or bloqueada[i] != 0: continue
				var restante: float = valor
				var aire: Vector3 = flujo_local.call(centro_celda(c)) if flujo_local.is_valid() else viento
				for d in DIRECCIONES:
					var vecino: Vector3i = c + d
					if not dentro(vecino) or bloqueada[indice(vecino)] != 0: continue
					var j: int = indice(vecino)
					var difusion: float = maxf(0.0, valor - concentracion[j]) * dt * 0.65
					var arrastre: float = maxf(0.0, aire.dot(Vector3(d))) * valor * dt / lado * 0.4
					var cantidad: float = minf(restante, difusion + arrastre)
					siguiente[i] -= cantidad
					siguiente[j] += cantidad
					restante -= cantidad
					cambio = cambio or cantidad > 0.000001
	for i in range(siguiente.size()):
		var disuelto: float = siguiente[i] * (1.0 - exp(-disipacion * dt))
		perdida += disuelto
		siguiente[i] = maxf(0.0, siguiente[i] - disuelto)
		cambio = cambio or disuelto > 0.000001
	concentracion = siguiente
	if cambio: version += 1


func total() -> float:
	var suma: float = 0.0
	for valor in concentracion: suma += valor
	return suma


func centro_celda(c: Vector3i) -> Vector3:
	return origen + (Vector3(c) + Vector3.ONE * 0.5) * lado


## Condensar solo la parte en contacto con el colector. Se conserva el resto.
func recoger(zona: AABB, capacidad: float) -> float:
	if capacidad <= 0 or not is_finite(capacidad):
		return 0.0
	var tomado := 0.0
	for z in range(tam.z):
		for y in range(tam.y):
			for x in range(tam.x):
				var c := Vector3i(x,y,z)
				var i := indice(c)
				if concentracion[i] <= 0 or not zona.has_point(centro_celda(c)):
					continue
				var antes := concentracion[i]
				concentracion[i] = maxf(0, antes - (capacidad - tomado))
				tomado += antes - concentracion[i]
				if tomado >= capacidad:
					version += 1
					return tomado
	if tomado > 0:
		version += 1
	return tomado
