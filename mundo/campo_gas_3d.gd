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


## 20/12 (rendimiento): mismo cálculo, en el mismo orden y con las mismas operaciones que la versión celda a celda
## (resultado idéntico al bit), pero sin crear Vector3i ni llamar a indice()/dentro() por vecino: los vecinos van por
## desplazamiento de índice, el borde por comparación y los seis vecinos desenrollados. Unas 6 veces más rápido
## (lo comprobó `prueba_campo_gas_identico`, retirada el 27/12/2026 porque comparaba con el guion viejo, que ya no está).
func _avanzar(dt: float) -> void:
	var con: PackedFloat32Array = concentracion
	var sig: PackedFloat32Array = con.duplicate()
	var blq: PackedByteArray = bloqueada
	var tx: int = tam.x
	var ty: int = tam.y
	var tz: int = tam.z
	var paso_y: int = tx
	var paso_z: int = tx * ty
	var con_flujo: bool = flujo_local.is_valid()
	# Arrastre por dirección (orden de DIRECCIONES: +x, −x, +y, −y, +z, −z), como maxf(0, aire·d) del original.
	var a0: float = maxf(0.0, viento.x)
	var a1: float = maxf(0.0, -viento.x)
	var a2: float = maxf(0.0, viento.y)
	var a3: float = maxf(0.0, -viento.y)
	var a4: float = maxf(0.0, viento.z)
	var a5: float = maxf(0.0, -viento.z)
	var cambio: bool = false
	var i: int = -1
	for z in range(tz):
		for y in range(ty):
			for x in range(tx):
				i += 1
				var valor: float = con[i]
				if valor <= 0.000001 or blq[i] != 0: continue
				var restante: float = valor
				if con_flujo:
					var aire: Vector3 = flujo_local.call(centro_celda(Vector3i(x, y, z)))
					a0 = maxf(0.0, aire.dot(Vector3(1, 0, 0)))
					a1 = maxf(0.0, aire.dot(Vector3(-1, 0, 0)))
					a2 = maxf(0.0, aire.dot(Vector3(0, 1, 0)))
					a3 = maxf(0.0, aire.dot(Vector3(0, -1, 0)))
					a4 = maxf(0.0, aire.dot(Vector3(0, 0, 1)))
					a5 = maxf(0.0, aire.dot(Vector3(0, 0, -1)))
				# Los seis vecinos en el orden de DIRECCIONES (+x, −x, +y, −y, +z, −z), desenrollados.
				if x + 1 < tx:
					var j: int = i + 1
					if blq[j] == 0:
						var cantidad: float = minf(restante, maxf(0.0, valor - con[j]) * dt * 0.65 + a0 * valor * dt / lado * 0.4)
						sig[i] -= cantidad
						sig[j] += cantidad
						restante -= cantidad
						if cantidad > 0.000001: cambio = true
				if x > 0:
					var j: int = i - 1
					if blq[j] == 0:
						var cantidad: float = minf(restante, maxf(0.0, valor - con[j]) * dt * 0.65 + a1 * valor * dt / lado * 0.4)
						sig[i] -= cantidad
						sig[j] += cantidad
						restante -= cantidad
						if cantidad > 0.000001: cambio = true
				if y + 1 < ty:
					var j: int = i + paso_y
					if blq[j] == 0:
						var cantidad: float = minf(restante, maxf(0.0, valor - con[j]) * dt * 0.65 + a2 * valor * dt / lado * 0.4)
						sig[i] -= cantidad
						sig[j] += cantidad
						restante -= cantidad
						if cantidad > 0.000001: cambio = true
				if y > 0:
					var j: int = i - paso_y
					if blq[j] == 0:
						var cantidad: float = minf(restante, maxf(0.0, valor - con[j]) * dt * 0.65 + a3 * valor * dt / lado * 0.4)
						sig[i] -= cantidad
						sig[j] += cantidad
						restante -= cantidad
						if cantidad > 0.000001: cambio = true
				if z + 1 < tz:
					var j: int = i + paso_z
					if blq[j] == 0:
						var cantidad: float = minf(restante, maxf(0.0, valor - con[j]) * dt * 0.65 + a4 * valor * dt / lado * 0.4)
						sig[i] -= cantidad
						sig[j] += cantidad
						restante -= cantidad
						if cantidad > 0.000001: cambio = true
				if z > 0:
					var j: int = i - paso_z
					if blq[j] == 0:
						var cantidad: float = minf(restante, maxf(0.0, valor - con[j]) * dt * 0.65 + a5 * valor * dt / lado * 0.4)
						sig[i] -= cantidad
						sig[j] += cantidad
						restante -= cantidad
						if cantidad > 0.000001: cambio = true
	var k_dis: float = 1.0 - exp(-disipacion * dt)
	for n in range(sig.size()):
		var s: float = sig[n]
		if s == 0.0: continue                      # 0 · k = 0 y max(0, 0) = 0: nada que disolver ni que contar
		var disuelto: float = s * k_dis
		perdida += disuelto
		sig[n] = maxf(0.0, s - disuelto)
		cambio = cambio or disuelto > 0.000001
	siguiente = sig
	concentracion = sig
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
