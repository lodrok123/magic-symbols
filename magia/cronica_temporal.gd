extends RefCounted

## Un reloj por objeto. El dueño llama a paso() a 60 Hz antes de integrar.
## Los estados deben contener valores, nunca nodos ni recursos compartidos.
const RUNA = preload("res://nucleo/time_rune.tres")
const HZ := 60
const CAPACIDAD := 8*HZ
const NORMAL := 0
const SUSPENDIDO := 1
const REBOBINANDO := 2
const ECO := 3
const MAX_IMPULSO := 48.0
const CAMPOS := ["humedad","helado","ardiendo","fundido","temperatura","electrificada"]
var estado: Dictionary
var origen: Dictionary
var previo := {}
var historial: Array[Dictionary] = []
var cabeza := 0
var muestras := 0
var modo := NORMAL
var restantes := 0
var impulso := 0.0
var masa := 1.0

func _init(inicial: Dictionary, kg: float = 1.0) -> void:
	estado = inicial.duplicate(true)
	origen = estado.duplicate(true)
	masa = maxf(0.001,kg) if is_finite(kg) else 1.0
	historial.resize(CAPACIDAD)

static func capturar_material(pieza: RefCounted) -> Dictionary:
	var datos := {}
	for campo in CAMPOS:
		datos[campo] = pieza.get(campo)
	return datos

func restaurar_material(pieza: RefCounted) -> void:
	for campo in CAMPOS:
		pieza.set(campo,estado.material[campo])

func duracion() -> int:
	return maxi(1,roundi(RUNA.persiste*HZ))

func guardar() -> void:
	historial[cabeza] = estado.duplicate(true)
	cabeza = (cabeza+1)%CAPACIDAD
	muestras = mini(muestras+1,CAPACIDAD)

func consultar(atras: int) -> Dictionary:
	if atras<1 or atras>muestras:
		return {}
	return historial[posmod(cabeza-atras,CAPACIDAD)].duplicate(true)

func rebobinar() -> bool:
	if modo==REBOBINANDO:
		modo = NORMAL
		return true
	if modo!=NORMAL or muestras==0:
		return false
	modo = REBOBINANDO
	return true

func detener() -> bool:
	if modo==ECO:
		return false
	if modo==SUSPENDIDO:
		_soltar()
	else:
		modo = SUSPENDIDO
		restantes = duracion()
	return true

func _soltar() -> void:
	if impulso!=0:
		estado.v = float(estado.v)+impulso/masa
	impulso = 0
	restantes = 0
	modo = NORMAL

func empujar(j: float) -> bool:
	if not estado.has("v") or not is_finite(j):
		return false
	if modo==SUSPENDIDO:
		impulso = clampf(impulso+j,-MAX_IMPULSO,MAX_IMPULSO)
	elif modo==NORMAL:
		estado.v = float(estado.v)+clampf(j,-MAX_IMPULSO,MAX_IMPULSO)/masa
	else:
		return false
	return true

func reconstruir() -> bool:
	if modo!=NORMAL:
		return false
	previo = estado.duplicate(true)
	estado = origen.duplicate(true)
	modo = ECO
	restantes = duracion()
	return true

func paso() -> bool:
	match modo:
		REBOBINANDO:
			# Consumir la rama descartada impide recuperar un futuro ya modificado.
			for i in range(mini(2,muestras)):
				cabeza = posmod(cabeza-1,CAPACIDAD)
				estado = historial[cabeza]
				historial[cabeza] = {}
				muestras -= 1
			if muestras==0:
				modo = NORMAL
			return false
		SUSPENDIDO,ECO:
			restantes -= 1
			if restantes<=0:
				if modo==ECO:
					estado = previo
					previo = {}
					modo = NORMAL
				else:
					_soltar()
			return false
	guardar()
	return true
