extends RefCounted
## Proyectar suelo/nav y comprobar cápsula son consultas del mapa, inyectadas
## por el llamador. Sin un destino válido el jefe conserva su posición.
var descartados: Array[Vector3] = []

func buscar(centro: Vector3, radio: float, proyectar: Callable, libre: Callable, intentos: int = 16) -> Dictionary:
	descartados.clear()
	if not proyectar.is_valid() or not libre.is_valid() or radio<=0: return {}
	for i in range(clampi(intentos,1,64)):
		var angulo: float = float(i)*2.39996323
		var candidato: Vector3 = centro+Vector3(cos(angulo),0,sin(angulo))*radio
		var suelo: Variant = proyectar.call(candidato)
		if not (suelo is Vector3) or candidato.distance_to(suelo)>1.0 or not libre.call(suelo):
			descartados.append(candidato)
			continue
		return {"posicion":suelo,"intentos":i+1}
	return {}
