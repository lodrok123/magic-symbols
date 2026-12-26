extends RefCounted

## 22/12/2026 · UN SOLO PESO PARA TODO (docs/PROPUESTA_FISICA_2026-12-21.md, regla 4; Pablo, 22/12: «prepara el sistema de físicas para ser usado en el juego»).
## Lo que hay en una casilla pesa igual en una placa de peso (`Pulsador3D`), en el plato de un contrapeso (`PlataformaContrapeso3D`) y en una cuerda (`PesoColgante3D`):
##   grupo «peso» ....... su `peso_valor` (roca pequeña 1, mediana 2, bloque de piedra y vagoneta 3); sin él, 1
##   tierra de un hechizo 1 (6/12: «toda tierra que esté en esa casilla hará de peso»)
##   barril ............. 1 (nuevo)
##   enemigo ............ 1 (nuevo); 2 si su masa pasa de MASA_PESADO y 3 si pasa de MASA_MUY_PESADO. El gato, el espectro y las ánimas, 0
##   jabalí ............. 3 (nuevo)
## La jugadora no cuenta (5/11: la placa pide carga, no presencia).
## Se usa con `preload` (sin class_name).

## 22/12/2026 · regla `peso_cajas` (física y química, regla 9; Pablo: «Sí, móntalas»): «si puedo empujarlo o llevarlo, sirve de peso». Una caja pesa 1 y un jarrón LLENO (con
##   contenido: resina, agua, brasas…) pesa 1; el jarrón vacío, nada. Lo que se lleva en brazos no pesa hasta que se deja, y lo roto, nada. Apagada, la cuenta es la de antes.
const Choques = preload("res://nucleo/choques_3d.gd")
const Quimica = preload("res://mundo/quimica_entorno_3d.gd")
const REGLA_PESO_CAJAS: String = "peso_cajas"
const CAJA: int = 1
const JARRON_LLENO: int = 1
const BARRIL: int = 1
const JABALI: int = 3
const MASA_PESADO: float = 2.0
const MASA_MUY_PESADO: float = 5.0


static func en_casilla(arbol: SceneTree, celda: Vector2i) -> int:
	if arbol == null:
		return 0
	var total: int = 0
	var tierra: bool = false
	for n in arbol.get_nodes_in_group("peso"):
		if n is Node3D and is_instance_valid(n) and not (n as Node).is_queued_for_deletion() and Terreno3D.celda_de((n as Node3D).global_position) == celda:
			total += int(n.get("peso_valor")) if n.get("peso_valor") != null else 1
			tierra = tierra or String(n.name).begins_with("PlataformaTierra") or String(n.name).begins_with("BloqueTierra")
	if not tierra and _tierra_de_hechizo(arbol, celda):
		total += 1
	if Choques.PESO_COMUN:
		total += barriles_en(arbol, celda) * BARRIL + _gente_en(arbol, celda)
	if Quimica.vale(REGLA_PESO_CAJAS):
		total += rompibles_en(arbol, celda)
	return total


## Cajas y jarrones llenos apoyados en la casilla (en brazos, por el aire o rotos, no).
static func rompibles_en(arbol: SceneTree, celda: Vector2i) -> int:
	var r: int = 0
	for n in arbol.get_nodes_in_group("rompible"):
		var ro := n as Rompible3D
		if ro == null or not is_instance_valid(ro) or ro.is_queued_for_deletion() or ro.roto_ya or ro.en_brazos:
			continue
		if ro.tipo == "jarron" and (ro.contenido == "" or not JarronCargado.ACTIVO):
			continue
		if Terreno3D.celda_de(ro.global_position) == celda:
			r += CAJA if ro.tipo == "caja" else JARRON_LLENO
	return r


## La tierra que no es un nodo «peso» en esta casilla: la capa a los pies, el muro (línea) y las casillas de en medio de un tramo de suelo. Lo sabe el lanzador.
static func _tierra_de_hechizo(arbol: SceneTree, celda: Vector2i) -> bool:
	for grupo in ["spellcaster", "player"]:
		var lanz: Node = arbol.get_first_node_in_group(grupo)
		if lanz != null and lanz.has_method("hay_tierra_en"):
			return bool(lanz.call("hay_tierra_en", celda))
	return false


## Barriles enteros apoyados en la casilla (en brazos o por el aire, no).
static func barriles_en(arbol: SceneTree, celda: Vector2i) -> int:
	var r: int = 0
	for n in arbol.get_nodes_in_group("barriles_polvora"):
		if n is Barril3D and is_instance_valid(n) and not (n as Barril3D).explotado and not (n as Barril3D).en_brazos and Terreno3D.celda_de((n as Barril3D).global_position) == celda:
			r += 1
	return r


static func _gente_en(arbol: SceneTree, celda: Vector2i) -> int:
	var r: int = 0
	for n in arbol.get_nodes_in_group("combate3d"):
		var c := n as Combate3D
		if c == null or not is_instance_valid(c) or c.muerto or c is Gatopedro3D or c is MouroEspectro3D or c is AnimaCompana3D or Terreno3D.celda_de(c.global_position) != celda:
			continue
		r += 3 if c.masa >= MASA_MUY_PESADO else (2 if c.masa >= MASA_PESADO else 1)
	for n in arbol.get_nodes_in_group("verraco"):
		if n is Verraco3D and is_instance_valid(n) and (n as Verraco3D).fase != Verraco3D.Fase.MUERTO and Terreno3D.celda_de((n as Verraco3D).global_position) == celda:
			r += JABALI
	return r
