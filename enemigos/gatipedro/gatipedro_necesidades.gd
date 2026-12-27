class_name GatipedroNecesidades
extends RefCounted
## Los cinco valores (0-100) del Gatipedro y el registro de estímulos: cada suma de miedo entra UNA vez por estímulo (por su clave).

const F := preload("res://enemigos/gatipedro/gatipedro_fichas.gd")

var hambre: float = F.HAMBRE_INICIAL:
	set(v):
		hambre = clampf(v, 0.0, 100.0)
var somnolencia: float = F.SOMNOLENCIA_INICIAL:
	set(v):
		somnolencia = clampf(v, 0.0, 100.0)
var miedo: float = F.MIEDO_INICIAL:
	set(v):
		miedo = clampf(v, 0.0, 100.0)
var agua: float = F.AGUA_INICIAL:
	set(v):
		agua = clampf(v, 0.0, 100.0)
var onirica: float = F.ONIRICA_INICIAL:
	set(v):
		onirica = clampf(v, 0.0, 100.0)

var _sumados: Dictionary = {}        ## clave del estímulo -> true


## Suma el miedo de `tipo` (F.SUMAS_MIEDO) si el estímulo `clave` no había sumado ya. Devuelve true si ha sumado.
func sumar_miedo(tipo: String, clave: String) -> bool:
	if _sumados.has(clave) or not F.SUMAS_MIEDO.has(tipo):
		return false
	_sumados[clave] = true
	miedo += float(F.SUMAS_MIEDO[tipo])
	return true


func ya_sumado(clave: String) -> bool:
	return _sumados.has(clave)


## Da el estímulo por contado sin sumar nada (las otras casillas del mismo fuego).
func marcar(clave: String) -> void:
	_sumados[clave] = true


## El estímulo terminó (se apagó ese fuego, se acabó el encuentro): la próxima vez vuelve a sumar.
func olvidar(clave: String) -> void:
	_sumados.erase(clave)


func olvidar_prefijo(prefijo: String, menos: Dictionary = {}) -> void:
	for k in _sumados.keys():
		if String(k).begins_with(prefijo) and not menos.has(k):
			_sumados.erase(k)


func banda() -> int:
	return F.banda_de(miedo)


## `escondido` baja 12/s; `a_salvo`, 5/s (no se suman).
func tick(delta: float, a_salvo: bool, escondido: bool, dormido: bool = false, ronronea: bool = false) -> void:
	if escondido:
		miedo -= F.BAJADA_ESCONDIDO * delta
	elif a_salvo:
		miedo -= F.BAJADA_A_SALVO * delta
	hambre += F.HAMBRE_POR_S * delta
	if dormido:
		somnolencia += F.SOMNOLENCIA_DORMIDO_POR_S * delta
	elif ronronea:
		somnolencia += F.SOMNOLENCIA_RONRONEO_POR_S * delta
	else:
		somnolencia += F.SOMNOLENCIA_POR_S * delta


func reiniciar() -> void:
	hambre = F.HAMBRE_INICIAL
	somnolencia = F.SOMNOLENCIA_INICIAL
	miedo = F.MIEDO_INICIAL
	agua = F.AGUA_INICIAL
	onirica = F.ONIRICA_INICIAL
	_sumados.clear()
