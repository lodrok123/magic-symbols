@abstract
extends "res://presentacion/vfx/toy/impacto_toy_base.gd"

## CAPA COMÚN de los impactos con variantes (agua, hielo, magma, rayo, tierra, viento). El del fuego no está aquí: solo tiene tres variantes (su lab y
## vfx_toy_juego.gd las recorren con `Variante.values()`) y su `configurar` es otro.

enum Variante { GOLPE, FIN, REBOTE, AREA }

## Una superficie cuenta como SUELO si su normal apunta hacia arriba (cos ≥ 0,7 ≈ 45°); si no, es PARED (o techo).
const COS_SUELO: float = 0.7
const GRAVEDAD: float = 9.8

@export var variante: Variante = Variante.GOLPE


## Se llama ANTES de añadirlo al árbol. La FIN y el AREA siempre suben (normal arriba).
func configurar(var_: Variante, normal_: Vector3, radio_: float) -> void:
	variante = var_
	normal = Vector3.UP if var_ == Variante.FIN or var_ == Variante.AREA or normal_.length() < 0.001 else normal_.normalized()
	radio = maxf(radio_, 0.05)


func es_suelo() -> bool:
	var n: Vector3 = normal.normalized() if normal.length() > 0.001 else Vector3.UP
	return variante != Variante.FIN and n.dot(Vector3.UP) >= COS_SUELO


## ¿Es pared o techo (superficie no horizontal hacia arriba)?
func es_pared() -> bool:
	return variante != Variante.FIN and not es_suelo()


## La gravedad en el espacio local del `Plano`.
func _gravedad_local() -> Vector3:
	var b: Basis = _plano.basis if _plano != null else _base_normal()
	if is_inside_tree():
		b = global_transform.basis * b
	return b.inverse() * Vector3(0, -GRAVEDAD, 0)
