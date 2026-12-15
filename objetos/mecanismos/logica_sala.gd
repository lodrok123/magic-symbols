extends RefCounted
## Combina entradas por nombre. Un umbral de 1 equivale a OR y el total a AND.
signal cambio(activo: bool)

var activo := false
var _entradas := {}
var _minimo: int
var _memoria: bool
var _retardo: float
var _restante := 0.0


func _init(nombres: Array, minimo: int, memoria := false, retardo_cierre := 0.0) -> void:
	for nombre in nombres:
		_entradas[nombre] = false
	assert(minimo > 0 and minimo <= _entradas.size())
	_minimo = minimo
	_memoria = memoria
	_retardo = maxf(0.0, retardo_cierre)


func conectar(nombre: String, placa: Pulsador3D) -> void:
	placa.pulsado.connect(func(_modo: String): poner(nombre, true))
	placa.soltado.connect(poner.bind(nombre, false))
	poner(nombre, placa.activo)


func poner(nombre: String, valor: bool) -> void:
	if not _entradas.has(nombre) or _entradas[nombre] == valor:
		return
	_entradas[nombre] = valor
	if _entradas.values().count(true) >= _minimo:
		_restante = 0.0
		_emitir(true)
	elif activo and not _memoria and _restante <= 0.0:
		_restante = _retardo
		if _restante == 0.0:
			_emitir(false)


func avanzar(delta: float) -> void:
	if _restante > 0.0:
		_restante = maxf(0.0, _restante - delta)
		if _restante == 0.0:
			_emitir(false)


func reiniciar() -> void:
	_restante = 0.0
	_emitir(_entradas.values().count(true) >= _minimo)


func _emitir(valor: bool) -> void:
	if activo != valor:
		activo = valor
		cambio.emit(valor)
