extends "res://herramientas/escenario_base.gd"
## Prueba sin ventana (5/12/2026): los puentes «b» cruzan el río y no van a lo largo de él. Antes, en un puente de DOS filas, la casilla `b` vecina contaba
## como agua y el modelo salía girado. Terra Fina: el río corre de este a oeste (filas 20-21) y el puente (9,20)-(9,21) se cruza de norte a sur: sin girar.
##   Godot_v4.7.2-stable_win64.exe --headless --path . --script res://herramientas/prueba_puentes_orientacion.gd


func _escenario() -> void:
	# 27/12/2026: desde el 14/12 (0218b7953, pueblo_modular.gd `_puente`) Terra Fina cambia las dos piezas `puente_x_y` por un solo módulo «Puente».
	await cargar("res://escenas/PruebaTerraFina.tscn", false)
	var props: Node = maqueta.get("_props")
	var puente := props.get_node_or_null("Puente") as Node3D
	var viejos: Array = props.get_children().filter(func(n): return String(n.name).begins_with("puente_"))
	_ok("1 Terra Fina tiene su puente de una pieza y no quedan las dos sueltas", puente != null and viejos.is_empty(), str(viejos.map(func(n): return String(n.name))))
	var giro: Vector3 = puente.rotation_degrees if puente != null else Vector3.ZERO
	_ok("2 el módulo cruza el río de norte a sur (giro 0, 90, −3,4)", puente != null and giro.distance_to(Vector3(0, 90, -3.4)) < 0.1, str(giro))
	maqueta.queue_free()
	await avanzar(3)
	# La regla general (`_poner_puente_fijo`: la `b` vecina no cuenta como agua) se vigila donde aún hay varias `b` seguidas: el Tránsito, filas 1-3 de la columna 9.
	await cargar("res://escenas/PruebaTransitoPantano.tscn", false)
	props = maqueta.get("_props")
	var puentes: Array = []
	for n in ["puente_9_1", "puente_9_2", "puente_9_3"]:
		var p: Node = props.get_node_or_null(n)
		if p != null:
			puentes.append(p)
	_ok("3 el Tránsito tiene sus tres tramos seguidos (%d)" % puentes.size(), puentes.size() == 3)
	_ok("4 sin girar: el paso va de norte a sur, cruzando el agua", puentes.size() == 3 and puentes.all(func(n): return absf((n as Node3D).rotation.y) < 0.01),
		str(puentes.map(func(n): return rad_to_deg((n as Node3D).rotation.y))))
