@abstract
extends Node3D

## CAPA COMÚN de las cargas de hechizo (fuego, agua, hielo, rayo): el nodo que cuelga de la mano mientras se carga, se anima solo con su `_process` y se desvanece con `salir(t)`.
## Cada una dibuja lo suyo en `actualizar`. Lo de las que hacen converger gotitas (agua, hielo, rayo) está en carga_gotas_toy.gd.

var _r_final: float = 0.4
var _t: float = 0.0
var _salida: float = -1.0
var _salida_dur: float = 0.12
var _vida: float = 1.0
var _n: int = 28
var _radio_mult: float = 1.0
var _brillo: float = 1.0
var _esc: float = 0.12
var _prog: float = 0.0
var _mm: MultiMeshInstance3D = null


@abstract func actualizar(delta: float, escala: float, progreso: float) -> void


func poner_brillo(b: float) -> void:
	_brillo = b


func poner_radio(m: float) -> void:
	_radio_mult = m


## El efecto del elemento avisa del tamaño actual de la bola (`escala`, 0..1+) y del progreso 0..1; el nodo se anima solo con su propio _process (también mientras se desvanece).
func poner(escala: float, progreso: float) -> void:
	_esc = escala
	_prog = progreso


func _process(delta: float) -> void:
	actualizar(delta, _esc, _prog)


static func _hash(a: float) -> float:
	return fposmod(sin(a * 12.9898) * 43758.5453, 1.0)


## Avanza el desvanecido que pidió `salir`. Devuelve false si ha terminado (el nodo ya se está liberando).
func _avanzar_salida(delta: float) -> bool:
	if _salida >= 0.0:
		_salida += delta
		_vida = 1.0 - clampf(_salida / _salida_dur, 0.0, 1.0)
		if _vida <= 0.0:
			queue_free()
			return false
	return true


## Se desvanece en `dur` s y se libera.
func salir(dur: float = 0.12) -> void:
	if _salida < 0.0:
		_salida = 0.0
		_salida_dur = maxf(dur, 0.01)
