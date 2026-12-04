extends RefCounted
## Selección pura y determinista. Las recargas son restricciones, nunca se
## saltan para rellenar un turno vacío; el jefe espera si no hay ataque legal.

const ATAQUES: Array = [
	{"id": "barrido", "nombre": "Barrido", "min": 0.0, "max": 3.2, "base": 1.0, "distancia": 4.0, "mojado": 0.0, "recarga": 3.0},
	{"id": "proyectil", "nombre": "Proyectil", "min": 5.0, "max": 10.0, "base": 1.0, "distancia": 4.0, "mojado": 0.0, "recarga": 2.5},
	{"id": "descarga", "nombre": "Descarga", "min": 3.0, "max": 8.0, "base": 0.5, "distancia": 2.0, "mojado": 7.5, "recarga": 4.0},
]
const PENALIZACION: float = 2.0
var recargas: Dictionary = {}
var recientes: Array[String] = []


func avanzar(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0:
		return
	for id in recargas:
		recargas[id] = maxf(0.0, float(recargas[id]) - delta)


func evaluar(distancia: float, mojada: bool) -> Array[Dictionary]:
	var filas: Array[Dictionary] = []
	if not is_finite(distancia) or distancia < 0.0:
		return filas
	for ataque in ATAQUES:
		var fuera: float = maxf(float(ataque["min"]) - distancia, maxf(0.0, distancia - float(ataque["max"])))
		var ajuste: float = maxf(0.0, 1.0 - fuera / 3.0)
		var parte_distancia: float = float(ataque["distancia"]) * ajuste
		var parte_mojada: float = float(ataque["mojado"]) if mojada else 0.0
		var penalizacion: float = PENALIZACION * recientes.count(String(ataque["id"]))
		filas.append({"id": ataque["id"], "nombre": ataque["nombre"],
			"base": ataque["base"], "distancia": parte_distancia, "mojado": parte_mojada,
			"penalizacion": penalizacion,
			"puntos": float(ataque["base"]) + parte_distancia + parte_mojada - penalizacion,
			"recarga": float(recargas.get(ataque["id"], 0.0))})
	return filas


func elegir(distancia: float, mojada: bool) -> String:
	var mejor: String = ""
	var puntos: float = -INF
	for fila in evaluar(distancia, mojada):
		if float(fila["recarga"]) <= 0.0 and float(fila["puntos"]) > puntos:
			mejor = String(fila["id"])
			puntos = float(fila["puntos"])
	return mejor


func registrar(id: String) -> bool:
	for ataque in ATAQUES:
		if String(ataque["id"]) != id:
			continue
		if float(recargas.get(id, 0.0)) > 0.0:
			return false
		recargas[id] = float(ataque["recarga"])
		recientes.append(id)
		if recientes.size() > 3:
			recientes.pop_front()
		return true
	return false
