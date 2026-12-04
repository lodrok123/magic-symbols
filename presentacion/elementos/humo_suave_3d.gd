extends "res://presentacion/vfx/toy/humo_regla.gd"
## Adaptador visual por herencia: modifica solo el material de este emisor,
## conservando la integración de partículas y la caché oficial intactas.
const MaterialVapor = preload("res://presentacion/elementos/material_vapor.gd")


func preparar_contacto(factor: float, usar: bool) -> void:
	_mi.material_override = MaterialVapor.preparar(HumoRegla.material_de(materia),factor,usar)
