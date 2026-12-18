extends "res://herramientas/escenario_base.gd"
## 15/12/2026 (RF08): los dos sellos de rayo del muestrario FUNCIONAN en el mapa de verdad, no solo en la prueba sin mundo.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_muestrario_rayo.gd
## Sello «cable»: sin tocar nada, la fuente descarga y la corriente salta por el cable hasta el agua del otro lado.
## Sello «bloque_conductor»: con el bloque fuera del hueco el agua del otro lado NO se electrifica; empujado al hueco, sí.
## Y lo que esta prueba encontró el 15/12: estos sellos no pueden llevar tótem de rayo, porque la maqueta para todas las tinajas cuando se activa uno.

const ESCENA: String = "res://escenas/PruebaMuestrarioReactivos.tscn"


func _emisor_en(c: Vector2i) -> Node:
	for e in get_nodes_in_group("emisor_rayo"):
		if e.get("celda") == c:
			return e
	return null


## Lo más que ha llegado a electrificar la fuente `em` en `s` segundos (entre descargas la lista está vacía).
func _alcance(em: Node, s: float) -> Dictionary:
	var vistas: Dictionary = {}
	for i in range(int(s * 30.0)):
		await process_frame
		for c in (em.get("electrificada") as Array):
			vistas[c] = true
	return vistas


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(ESCENA, false, 3000)
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var n: int = 0
	while z != null and not z.listo and n < 3000:
		await process_frame
		n += 1
	_ok("el muestrario está montado", z != null and z.listo)
	if z == null:
		return
	var cable: CableRayo3D = (z._piezas["cable"] as Puzle3D.Pieza).nodo as CableRayo3D
	var bloque: Node3D = (z._piezas["bloque_conductor"] as Puzle3D.Pieza).nodo as Node3D
	_ok("el cable y el bloque conductor tienen nodo", cable != null and bloque != null)
	var oc: Vector2i = cable.get("celda")                       # el cable está en (3,3) de su sello; su fuente en (1,3); el agua lejana en (6,3)
	var ob: Vector2i = bloque.get("celda")                      # el bloque está en (3,4); su fuente en (1,3); el agua lejana en (4,3) y (5,3)
	var ec: Node = _emisor_en(oc + Vector2i(-2, 0))
	var eb: Node = _emisor_en(ob + Vector2i(-2, -1))
	_ok("cada sello tiene su fuente de rayo", ec != null and eb != null)
	if ec == null or eb == null:
		return
	var vc: Dictionary = await _alcance(ec, 11.0)
	_ok("cable: la corriente ha pasado por él sin tocar nada", cable.pulsos >= 1, "pulsos %d" % cable.pulsos)
	_ok("cable: el agua del otro lado se electrifica", vc.has(oc + Vector2i(3, 0)), str(vc.keys()))
	_ok("cable: el tramo seco de en medio no lleva corriente", not vc.has(oc + Vector2i(1, 0)))
	var vb: Dictionary = await _alcance(eb, 9.0)
	_ok("bloque fuera del hueco: el agua del otro lado no se electrifica", not vb.has(ob + Vector2i(1, -1)) and vb.has(ob + Vector2i(-1, -1)), str(vb.keys()))
	var movido: bool = bool(bloque.call("empujar", Vector2i(0, -1)))
	_ok("el bloque se deja empujar al hueco", movido)
	vb = await _alcance(eb, 11.0)
	_ok("bloque en el hueco: une las dos aguas", vb.has(ob + Vector2i(1, -1)) and vb.has(ob + Vector2i(2, -1)), str(vb.keys()))
	# La regla de la maqueta que estos sellos no deben disparar: ninguna tinaja del muestrario bloqueada.
	var bloqueadas: Array = []
	for r in get_nodes_in_group(Reactivo3D.GRUPO_REACTIVO):
		if is_instance_valid(r) and str(r.get("tipo")) == "surtidor" and bool(r.get("usado")):
			bloqueadas.append(r.get("celda"))
	_ok("ninguna tinaja ni surtidor del muestrario queda bloqueado por estos sellos", bloqueadas.is_empty(), str(bloqueadas))
