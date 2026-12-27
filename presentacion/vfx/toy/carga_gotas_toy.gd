@abstract
extends "res://presentacion/vfx/toy/carga_toy_base.gd"

## CAPA COMÚN de las cargas con partículas que CONVERGEN hacia la bola que se forma (agua: gotitas; hielo: esquirlas; rayo: chispas). Son deterministas (hash), así que las
## pruebas las miden con `estado_gotas()`.

const MAX_GOTAS: int = 36

var _pies: Vector3 = Vector3(0, -0.7, 0.5)


func poner_gotas(n: int) -> void:
	_n = clampi(n, 0, MAX_GOTAS)


func n_gotas() -> int:
	return _n


## Cuántas hay a la vez (de las `n_gotas`) con el progreso actual: pocas al empezar, todas al final.
func n_visibles() -> int:
	return clampi(int(round(float(_n) * lerpf(0.25, 1.0, pow(clampf(_prog, 0.0, 1.0), 0.8)))), 0, MAX_GOTAS)


## Estado de la partícula `i` en el instante `t` con el progreso `p`: {pos, dir (hacia donde va), mov, u (edad 0..1), r0 (radio de nacimiento), rad (radio actual), vel}.
func _gotita(i: int, t: float, p: float) -> Dictionary:
	var periodo: float = lerpf(0.85, 0.5, p)
	var fase: float = float(i) / float(MAX_GOTAS) + _hash(float(i) * 7.3) * 0.5
	var x: float = t / periodo + fase
	var c: float = floorf(x)
	var u: float = x - c
	var sd: float = float(i) * 17.17 + c * 3.31
	var th: float = acos(2.0 * _hash(sd + 1.0) - 1.0)
	var fi: float = TAU * _hash(sd + 2.0)
	var d0: Vector3 = Vector3(sin(th) * cos(fi), cos(th), sin(th) * sin(fi))
	var r0: float = _r_final * lerpf(3.0, 2.1, p) * _radio_mult * (0.75 + 0.5 * _hash(sd + 3.0))
	var r_bola: float = _r_final * clampf(_esc, 0.05, 1.3) * 0.9           # hacia donde van: el borde de la bola que se está formando
	var k: float = u * u * (3.0 - 2.0 * u) * 0.55 + u * 0.45                    # acelera casi toda la caída
	var rad: float = lerpf(r0, r_bola, k)
	var giro: float = 1.7 * u * (0.6 + _hash(sd + 4.0))
	var d: Vector3 = d0.rotated(Vector3.UP, giro)
	var d1: Vector3 = d0.rotated(Vector3.UP, giro + 0.05)
	var pos: Vector3 = d * rad
	var v: Vector3 = (d1 * lerpf(r0, r_bola, k + 0.03) - pos) / 0.03 * 0.6
	return {"pos": pos, "dir": -d, "mov": v.normalized() if v.length() > 0.001 else -d, "u": u, "r0": r0, "rad": rad, "vel": v.length() / periodo}


## Medición para las pruebas: una entrada por partícula VISIBLE con su estado actual.
func estado_gotas() -> Array:
	var res: Array = []
	for i in n_visibles():
		res.append(_gotita(i, _t, _prog))
	return res
