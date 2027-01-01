@abstract
extends Node3D

## CAPA COMÚN de los impactos «toy» (los siete elementos y el impacto por capas): la superficie golpeada (`normal`, `radio`, el nodo `Plano`), el reloj de la animación y el
## contrato de EfectoVfx3D (`lanzar` / `morir`). Lo que depende de las variantes GOLPE / FIN / REBOTE / AREA está en impacto_toy_variantes.gd.

@export var normal: Vector3 = Vector3.UP
@export_range(0.05, 4.0, 0.01, "or_greater") var radio: float = 0.4

var _t: float = -1.0
var _plano: Node3D = null


func lanzar(_v: float = -1.0) -> void:
	pass


func morir() -> void:
	queue_free()


## Instante actual de la animación (s desde que empezó).
func tiempo() -> float:
	return maxf(_t, 0.0)


func _base_normal() -> Basis:
	var n: Vector3 = normal.normalized() if normal.length() > 0.001 else Vector3.UP
	if n.dot(Vector3.UP) < -0.999:
		return Basis(Quaternion(Vector3.RIGHT, PI))
	return Basis(Quaternion(Vector3.UP, n))
