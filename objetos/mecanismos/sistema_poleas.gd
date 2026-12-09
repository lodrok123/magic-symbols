extends RefCounted
## Dos cargas unidas por UNA cuerda inextensible sobre dos poleas fijas.
## La reja es la carga B: nunca se abre por un temporizador ni por una señal.
## Unidades: metros, segundos y masas relativas. No resuelve cuerdas sueltas.

var recorrido: float = 1.5
var posicion: float = 0.0          # cuánto baja A; B sube exactamente lo mismo
var velocidad: float = 0.0
var masa_a: float = 0.8
var masa_b: float = 2.0
var retenido: bool = false
var rozamiento: float = 0.08       # fuerza seca expresada como masa equivalente
var amortiguacion: float = 0.65
var gravedad: float = 9.81
## 8/12 (integración en los puzles): una carga puede ir a un TORNO de dos radios. Por cada metro que baja A, B sube `relacion` metros y la
## carga C (la reja de un puzle) sube `relacion_c`. Con 1 y sin C es exactamente el sistema de siempre. Trabajo virtual:
## m_a·x = m_b·k_b·x + m_c·k_c·x; la inercia equivalente suma m_i·k_i². La cuerda de cada tramo se conserva (largo = k · recorrido de A).
var relacion: float = 1.0
var masa_c: float = 0.0
var relacion_c: float = 1.0


func avanzar(delta: float) -> void:
	# Subpasos acotados: el libro y el rendimiento no cambian la estabilidad.
	var restante: float = maxf(delta, 0.0)
	while restante > 0.000001:
		var dt: float = minf(restante, 1.0 / 120.0)
		_paso(dt)
		restante -= dt


func _paso(dt: float) -> void:
	if retenido:
		velocidad = 0.0
		return
	var diferencia: float = masa_a - masa_b * relacion - masa_c * relacion_c
	if absf(velocidad) < 0.0001 and absf(diferencia) <= rozamiento:
		velocidad = 0.0
		return
	var sentido: float = signf(velocidad) if absf(velocidad) > 0.0001 else signf(diferencia)
	var inercia: float = masa_a + masa_b * relacion * relacion + masa_c * relacion_c * relacion_c
	var aceleracion: float = gravedad * (diferencia - rozamiento * sentido) / maxf(inercia, 0.001)
	var nueva: float = (velocidad + aceleracion * dt) * exp(-amortiguacion * dt)
	if nueva * velocidad < 0.0 and absf(diferencia) <= rozamiento:
		nueva = 0.0
	velocidad = nueva
	posicion += velocidad * dt
	if posicion <= 0.0:
		posicion = 0.0
		velocidad = maxf(velocidad, 0.0)
	elif posicion >= recorrido:
		posicion = recorrido
		velocidad = minf(velocidad, 0.0)


func reiniciar() -> void:
	posicion = 0.0
	velocidad = 0.0


func altura_a(base: float = 0.12) -> float:
	return base + recorrido - posicion


func altura_b(base: float = 0.12) -> float:
	return base + posicion * relacion


## Lo que ha subido la carga C (la reja de un puzle) en metros.
func subida_c() -> float:
	return posicion * relacion_c
