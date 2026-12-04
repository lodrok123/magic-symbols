extends RefCounted
## Trayectorias idénticas para la representación por manchas y por superficie.
## El impacto entrega un evento una sola vez; la malla nunca decide el agua.
var posiciones: Array[Vector3] = []
var velocidades: Array[Vector3] = []
var edades: Array[float] = []
var impactos: Array[Vector3] = []
var emitiendo: bool = true
var emisor := Vector3(1.0, 3.2, 1.8)
var velocidad := Vector3(2.0, 0.7, 0)
var ritmo: float = 18.0
var radio: float = 0.18
var emitidas: int = 0
var _acumulado: float = 0.0
var _tiempo: float = 0.0
const MAXIMAS: int = 64


func paso(dt: float) -> void:
	if not is_finite(dt) or dt <= 0.0: return
	_tiempo += dt
	impactos.clear()
	for i in range(posiciones.size() - 1, -1, -1):
		edades[i] += dt
		velocidades[i].y -= 7.0 * dt
		posiciones[i] += velocidades[i] * dt
		if posiciones[i].y <= 0.15 or edades[i] > 3.0:
			if posiciones[i].y <= 0.15:
				impactos.append(posiciones[i])
			posiciones.remove_at(i)
			velocidades.remove_at(i)
			edades.remove_at(i)
	if not emitiendo: return
	_acumulado += ritmo * dt
	while _acumulado >= 1.0:
		_acumulado -= 1.0
		if posiciones.size() >= MAXIMAS: continue
		var fase: float = float(emitidas) * 2.39996
		posiciones.append(emisor + Vector3(0, sin(fase) * 0.035, cos(fase) * 0.045))
		velocidades.append(velocidad + Vector3(0.06 * sin(fase), 0.04 * cos(fase), 0.04 * sin(fase * 2)))
		edades.append(0.0)
		emitidas += 1
