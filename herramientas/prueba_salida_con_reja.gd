extends "res://herramientas/escenario_base.gd"
## 22/12/2026 · UNA SALIDA DETRÁS DE UNA REJA (objetos/salida_nivel_3d.gd, `_puerta_cerrada`). La salida `a_ruinas01` de la cueva del Canouro ocupa la casilla del portón:
## 1) cerrado, arrimarse a los barrotes no viaja; 2) se abre al vencer al jefe y desde el mismo sitio sí se viaja; 3) al volver con la victoria guardada nace abierto y también.
## El destino se cambia por uno que no existe: se cuenta el disparo (`veces`) sin cargar Gondemunde.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_salida_con_reja.gd

const NIVEL: String = "res://escenas/PruebaPtCanouroJefe.tscn"
const F_VENCIDO: String = "ptcanourojefe.jefe.hecho"
const REJA: Vector2i = Vector2i(6, 1)
const PASO: float = 0.05
const SIN_NIVEL: String = "NivelQueNoExiste:inicio"


func _escenario() -> void:
	Flags.i().quitar(F_VENCIDO)
	await _montar()
	var sa: Node = _salida()
	var reja: Node = _reja()
	_ok("0 hay salida y reja en la misma casilla", sa != null and reja != null and (sa.get("celdas") as Array).has(REJA))
	if sa == null or reja == null:
		return
	_ok("1.1 sin vencer al jefe, la reja está cerrada", not bool(reja.get("abierta")))
	var tocada: Vector2i = await _arrimar()
	_ok("1.2 arrimada a los barrotes pisa la casilla de la salida (si no, 1.3 no mira nada)", tocada == REJA, str(tocada))
	_ok("1.3 y no se viaja", int(sa.get("veces")) == 0, "%d disparos" % int(sa.get("veces")))

	Flags.i().poner(F_VENCIDO)
	await avanzar(30)
	_ok("2.1 al vencer al jefe se abre", bool(reja.get("abierta")))
	_ok("2.2 y sin moverse del sitio se viaja", int(sa.get("veces")) > 0, "%d disparos" % int(sa.get("veces")))

	await _montar()
	sa = _salida()
	reja = _reja()
	_ok("3.1 al volver con la victoria guardada nace abierta", reja != null and bool(reja.get("abierta")))
	if sa != null:
		tocada = await _arrimar()
		_ok("3.2 y se viaja al pisarla", tocada.y <= REJA.y and int(sa.get("veces")) > 0, "%s, %d disparos" % [str(tocada), int(sa.get("veces"))])
	Flags.i().quitar(F_VENCIDO)


func _montar() -> void:
	await cargar(NIVEL, false)
	await avanzar(20)
	(jugador as Jugador3D).vida = 100000.0            # el jefe despierta: aquí no se mira la pelea
	var sa: Node = _salida()
	if sa != null:
		sa.set("destino", SIN_NIVEL)


## La salida del nivel montado ahora (la del anterior puede seguir un fotograma en el árbol).
func _salida() -> Node:
	for s in get_nodes_in_group("salida_nivel"):
		if is_instance_valid(s) and not s.is_queued_for_deletion() and maqueta.is_ancestor_of(s) and String(s.name) == "a_ruinas01":
			return s
	return null


func _reja() -> Node:
	for p in get_nodes_in_group("e_puerta"):
		if is_instance_valid(p) and not p.is_queued_for_deletion() and maqueta.is_ancestor_of(p) and p.get("celda") == REJA:
			return p
	return null


## Lleva a la jugadora hacia el norte desde la casilla de delante hasta donde el juego la deja estar, y espera a que la salida la mire.
func _arrimar() -> Vector2i:
	var j: Node3D = jugador as Node3D
	colocar_jugador(REJA + Vector2i(0, 1))
	await avanzar(12)
	for _k in range(80):
		var p: Vector3 = j.global_position + Vector3(0.0, 0.0, -PASO)
		if not bool(j.call("_puede_estar", p)) or Terreno3D.celda_de(p).y < REJA.y:
			break
		j.global_position = p
	var tocada: Vector2i = Terreno3D.celda_de(j.global_position)
	await avanzar(30)
	return tocada
