class_name GatipedroArbitro
extends RefCounted
## Árbitro de acciones del Gatipedro: una acción en curso solo la corta otra de prioridad MAYOR (F.PRIORIDADES). Mientras está en el aire
## (salto del susto) la decisión se aplaza hasta aterrizar. Al salir de una acción se llama siempre a su limpieza.

const F := preload("res://enemigos/gatipedro/gatipedro_fichas.gd")

var actual: String = ""              ## "" = sin acción: manda la conducta de fondo
var en_salto: bool = false
var _limpieza: Callable = Callable()
var _pendiente: Array = []           ## [accion, iniciar, limpiar] aplazada hasta aterrizar


## Pide `accion`. true si entra YA (se cierra la anterior y se llama a `iniciar`). false si no tiene prioridad o queda aplazada.
func pedir(accion: String, iniciar: Callable = Callable(), limpiar: Callable = Callable()) -> bool:
	var p: int = F.prioridad(accion)
	if p <= F.prioridad(actual):
		return false
	if en_salto:
		if _pendiente.is_empty() or p > F.prioridad(String(_pendiente[0])):
			_pendiente = [accion, iniciar, limpiar]
		return false
	_cerrar()
	actual = accion
	_limpieza = limpiar
	if iniciar.is_valid():
		iniciar.call()
	return true


## La acción terminó por sí misma (o ya no procede). Con `accion`, solo si es la que está en curso.
func acabar(accion: String = "") -> void:
	if accion != "" and accion != actual:
		return
	en_salto = false
	_cerrar()
	_lanzar_pendiente()


## Entra o sale del aire. Al aterrizar entra lo que se hubiera aplazado.
func saltar(en_el_aire: bool) -> void:
	en_salto = en_el_aire
	if not en_el_aire:
		_lanzar_pendiente()


func aplazada() -> String:
	return "" if _pendiente.is_empty() else String(_pendiente[0])


func cancelar_todo() -> void:
	en_salto = false
	_pendiente = []
	_cerrar()


func _lanzar_pendiente() -> void:
	if _pendiente.is_empty():
		return
	var p: Array = _pendiente
	_pendiente = []
	pedir(String(p[0]), p[1], p[2])


func _cerrar() -> void:
	if actual == "":
		return
	var l: Callable = _limpieza
	actual = ""
	_limpieza = Callable()
	if l.is_valid():
		l.call()
