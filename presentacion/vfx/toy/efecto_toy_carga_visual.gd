@abstract
extends "res://presentacion/vfx/toy/efecto_toy_figuras.gd"

## CAPA COMÚN de los efectos cuya carga es un nodo aparte que se desvanece con `salir(t)` (fuego, agua, hielo, rayo): cancelar la carga.

var _c_visual: Node3D = null            ## el nodo de la carga (CargaToy, CargaAguaToy, CargaHieloToy, CargaRayoToy)


func cancelar_carga() -> void:
	if _est == EstadoCarga.CANCELANDO:
		return
	_quitar_visual_carga(0.15)
	_c_desde = _c_escala
	_c_t = 0.0
	_est = EstadoCarga.CANCELANDO


## Lo que rodea a la mano se desvanece en `dur` s y se libera solo.
func _quitar_visual_carga(dur: float) -> void:
	if _c_visual != null and is_instance_valid(_c_visual):
		_c_visual.call("salir", dur)
