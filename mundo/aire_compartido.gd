extends RefCounted

## Coordenadas del banco. La simulación no depende del interruptor de VFX.
const Campo = preload("res://presentacion/vfx/toy/campo_viento.gd")
var campo := Campo.new(314)
var pantallas: Array[AABB] = []

func _init() -> void:
	campo.parte_turbulencia = false
	campo.parte_solidos = false

func definir(v: Vector3) -> void:
	campo.dir = v.normalized()
	campo.fuerza = v.length()

func velocidad(p: Vector3) -> Vector3:
	var v := campo.velocidad(p)
	if v.is_zero_approx():
		return Vector3.ZERO
	var sentido := v.normalized()
	for caja in pantallas:
		var distancia := p.distance_to(caja.get_center()) + caja.size.length()
		if caja.has_point(p) or caja.intersects_segment(p,p-sentido*distancia) != null:
			return Vector3.ZERO
	return v

## Presión normal sobre una superficie de dos caras. Coeficiente reducido
## para el banco. Un movimiento paralelo a la tela no aporta empuje normal.
func fuerza_vela(p: Vector3, normal: Vector3, velocidad_punto: Vector3, area: float) -> Vector3:
	var n := normal.normalized()
	var relativa := (velocidad(p)-velocidad_punto).dot(n)
	return 0.32 * maxf(area,0) * relativa * absf(relativa) * n
