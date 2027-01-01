@abstract
extends Node3D

## CAPA COMÚN de las reservas de partículas movidas por la CPU sobre un MultiMesh (gotas, esquirlas, humo, hojas, manchas): los huecos, quién está vivo, el vaciado y el `_process`.
## Cada una guarda en `_s[i]` un diccionario con al menos "vivo" y sabe emitir, moverse (`avanzar`) y ocultar un hueco de su malla.

var _mi: MultiMeshInstance3D = null
var _s: Array = []
var _cursor: int = 0


## Mueve todas `delta` s. Las pruebas pueden llamarla a mano.
@abstract func avanzar(delta: float) -> void
## Deja invisible la instancia `i` de la malla.
@abstract func _ocultar_hueco(mm: MultiMesh, i: int) -> void


func capacidad() -> int:
	return _s.size()


func vivas() -> int:
	var k: int = 0
	for d in _s:
		if bool(d["vivo"]):
			k += 1
	return k


## Borra todas (p. ej. tras un rebote, que deja la cola vieja apuntando a la pared).
func vaciar() -> void:
	for i in _s.size():
		_s[i] = {"vivo": false}
	if _mi != null:
		var mm: MultiMesh = _mi.multimesh
		for i in _s.size():
			_ocultar_hueco(mm, i)


func _process(delta: float) -> void:
	avanzar(delta)


## `n` huecos libres (lo llama `montar`).
func _reiniciar_reserva(n: int) -> void:
	_s.clear()
	for i in n:
		_s.append({"vivo": false})
	_cursor = 0


## El primer hueco libre desde el cursor, que pasa al siguiente. -1 si la reserva está llena (o sin montar): se pierde la partícula nueva, mejor que robar una a medias.
func _tomar_hueco() -> int:
	for k in _s.size():
		var j: int = (_cursor + k) % _s.size()
		if not bool((_s[j] as Dictionary)["vivo"]):
			_cursor = (j + 1) % _s.size()
			return j
	return -1
