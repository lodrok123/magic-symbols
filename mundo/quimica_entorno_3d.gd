extends RefCounted
## QUÍMICA DEL ENTORNO (21/12/2026, docs/QUIMICA_ENTORNO_2026-12-21.md): las reglas que cruzan dos sistemas que ya existían y no se hablaban. Aquí no hay
## elementos ni estados nuevos: solo «esto que arde toca esto que prende». Sin nodos; se usa con `preload` (sin class_name, para no obligar a reimportar).
##
## REGLAS (cada una se puede apagar suelta con `apagadas`; `activa` = false las apaga todas y el juego queda como antes del 21/12):
##   tabla_manda       seto, tronco y barril responden lo que dice la tabla de su material (`Materia.reaccion`): decisión de Pablo del 17/12 (R2). La aplican
##                     `Reactivo3D._tabla_manda` y `Barril3D.reaccion_a`.
##   llama_prende_gas  una llama del mapa (seto ardiendo, brasero o fogata encendidos) o un enemigo que arde prenden la nube de veneno que los cubre.
##   gas_prende        la nube que arde prende lo inflamable, los barriles, las mechas y los enemigos que cubre (a la jugadora no: ya la envenena).
##   explosion_prende  la explosión del barril prende lo inflamable, el gas y la hierba de su radio (antes solo rompía y hería).
##   choque_muros      el muro agrietado normal también sufre el choque térmico (fuego y después agua o frío): vale por CHOQUE_GOLPES golpes de tierra.
##
## LÍMITES (suelo legible y propagación controlada, Pablo 6/11): nada de esto crea fuego de la nada ni pinta el suelo; lo mojado no prende (`can_burn`); la
## nube PERMANENTE (el aura del mouro, el gas fijo de un mapa) no la prende una llama vecina, solo un hechizo o una explosión, para que no se gaste sola.
##
## Para comparar: variable de entorno MS_QUIMICA=0 (las pruebas y los comprobadores de puzles se pasan con ella para tener la referencia).

const CHOQUE_GOLPES: int = 2           ## golpes de tierra que vale un choque térmico: rompe el muro de serie (2); el de 3 o más aguanta, solo se agrieta
const TIC: float = 0.25                ## s entre mirada y mirada a las nubes (sin nubes vivas no se recorre nada)

static var activa: bool = OS.get_environment("MS_QUIMICA") != "0"
static var apagadas: Dictionary = {}   ## regla -> true
static var _t: float = 0.0


static func vale(regla: String) -> bool:
	return activa and not apagadas.has(regla)


## El reloj: lo lleva `Mundo3D._process` (en pausa no corre).
static func avanzar(delta: float, arbol: SceneTree) -> void:
	if NubeVeneno3D.vivas.is_empty() or arbol == null:
		_t = 0.0
		return
	_t += delta
	if _t < TIC:
		return
	_t = 0.0
	mirar_gas(arbol)


## Una mirada a todas las nubes. Pública para las pruebas.
static func mirar_gas(arbol: SceneTree) -> void:
	for v in NubeVeneno3D.vivas.duplicate():
		if not is_instance_valid(v):
			continue
		var nube: NubeVeneno3D = v
		if not nube.ardiendo and not nube.permanente and vale("llama_prende_gas") and _hay_llama(arbol, nube):
			nube.quemar(float(BD.estado_mundo("veneno").get("consume_s", 4)))
		if nube.ardiendo and vale("gas_prende"):
			_prender_lo_cubierto(arbol, nube)


## ¿Hay una llama dentro de la nube? Otra nube que arde y la toca también cuenta (el gas es una mecha).
static func _hay_llama(arbol: SceneTree, nube: NubeVeneno3D) -> bool:
	for n in arbol.get_nodes_in_group(Reactivo3D.GRUPO_REACTIVO):
		if is_instance_valid(n) and n is Reactivo3D and (n as Reactivo3D).emite_fuego_por_contacto() and nube.dentro((n as Node3D).global_position):
			return true
	for n in arbol.get_nodes_in_group("combate3d"):
		if is_instance_valid(n) and n is Combate3D and (n as Combate3D).esta_ardiendo() and nube.dentro((n as Node3D).global_position):
			return true
	for v in NubeVeneno3D.vivas:
		if not is_instance_valid(v) or v == nube or not (v as NubeVeneno3D).ardiendo:
			continue
		var d: Vector3 = (v as NubeVeneno3D)._pos() - nube._pos()
		if Vector2(d.x, d.z).length() <= ((v as NubeVeneno3D).radio_actual() + nube.radio_actual()) * Terreno3D.casilla:
			return true
	return false


static func _prender_lo_cubierto(arbol: SceneTree, nube: NubeVeneno3D) -> void:
	_prender(arbol, func(p: Vector3) -> bool: return nube.dentro(p), nube._pos())
	for n in arbol.get_nodes_in_group(Barril3D.GRUPO_BARRILES):
		if is_instance_valid(n) and n is Barril3D and nube.dentro((n as Node3D).global_position):
			(n as Barril3D).calentar_mecha()
	for n in arbol.get_nodes_in_group("combate3d"):
		if is_instance_valid(n) and n is Combate3D and nube.dentro((n as Node3D).global_position):
			(n as Combate3D).prender_por_contacto()


## La explosión de un barril en `punto` (radio en u). Lo que rompe y a quién hiere lo sigue decidiendo `Barril3D`; esto es solo el fuego.
static func explosion(arbol: SceneTree, punto: Vector3, radio: float) -> void:
	if arbol == null or not vale("explosion_prende"):
		return
	_prender(arbol, func(p: Vector3) -> bool: return Vector2(p.x - punto.x, p.z - punto.z).length() <= radio and absf(p.y - punto.y) <= Barril3D.ALTO_AFECTA, punto)
	NubeVeneno3D.quemar_en(punto, radio / Terreno3D.casilla, float(BD.estado_mundo("veneno").get("consume_s", 4)))
	# La hierba es del autómata de la maqueta, por la misma puerta que usa un seto que arde (`Reactivo3D.hierba_cerca`): respeta lo mojado y su tope de casillas.
	var m: Object = Lanzador3D.mundo_s
	if m != null and is_instance_valid(m) and m.has_method("_hierba_cerca"):
		m.call("_hierba_cerca", punto, radio, Vector3.ZERO)


## Prende lo inflamable que `cubre` (Callable: Vector3 → bool): lo mismo que hace el contagio de un seto (`Reactivo3D._contagiar`), mechas incluidas.
static func _prender(arbol: SceneTree, cubre: Callable, desde: Vector3) -> void:
	for n in arbol.get_nodes_in_group(Reactivo3D.GRUPO_ARDE):
		if not is_instance_valid(n) or not (n is Node3D) or not n.has_method("can_burn") or not bool(cubre.call((n as Node3D).global_position)):
			continue
		if n is Reactivo3D and (n as Reactivo3D).enciende_por_hierba:
			(n as Reactivo3D).encender_llama()
		elif bool(n.call("can_burn")):
			n.call("ignite", desde)
