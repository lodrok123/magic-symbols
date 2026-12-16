extends "res://herramientas/escenario_base.gd"
## 16/12/2026 · PtLogica (sala de muestra de la pieza `logica`): monta sin avisos y cada sala lleva lo que enseña su modo.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_ptlogica.gd


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaPtLogica.tscn", false)
	await avanzar(30)
	var avisos: Array = []
	var pz: Puzle3D = null
	var pila: Array = [root]
	var cx: Array = []
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		if n is Puzle3D:
			pz = n
			avisos.append_array(n.avisos)
		if n is ConexionesPuzle3D:
			cx.append_array((n as ConexionesPuzle3D).conexiones)
		pila.append_array(n.get_children())
	_ok("PtLogica monta sin avisos", pz != null and avisos.is_empty(), str(avisos))
	var por_sala: Dictionary = {}
	for c in cx:
		var sala: String = String((c as ConexionesPuzle3D.Conexion).fuente_id).get_slice("_", 0)
		por_sala[sala] = por_sala.get(sala, []) + [c]
	var cerrojos := func(sala: String) -> int:
		return (por_sala.get(sala, []) as Array).filter(func(c: Object) -> bool: return not bool(c.get("_sin_cerrojo"))).size()
	_ok("1 O: dos surcos y un cerrojo común", (por_sala.get("cats1", []) as Array).size() == 2 and cerrojos.call("cats1") == 1, str((por_sala.get("cats1", []) as Array).size()))
	_ok("2 NO: un surco y su cerrojo", (por_sala.get("cats2", []) as Array).size() == 1)
	_ok("3 memoria: dos cerrojos con pasador", (por_sala.get("cats3", []) as Array).filter(func(c: Object) -> bool: return c.get("_pasador") != null).size() == 2)
	var c4: Array = por_sala.get("cats4", [])
	_ok("4 reloj: clepsidra del botón y columna de la pila", c4.size() == 2 and c4.any(func(c: Object) -> bool: return c.get("_clepsidra") != null) and c4.any(func(c: Object) -> bool: return c.get("_flotador") != null))
	var c5: Array = por_sala.get("cats5", [])
	_ok("5 orden: tres cerrojos en escalera", c5.size() == 3 and c5.all(func(c: Object) -> bool: return int(c.get("turno")) >= 0))
	# El reloj con la columna de agua, en la sala: la pila arma el reloj y la columna baja con lo que queda.
	var col: Object = null
	for c in c4:
		if c.get("_flotador") != null:
			col = c
	if col != null:
		(pz.nodo("cats4_pila") as Pulsador3D).call("_disparar", "agua")
		await avanzar_s(1.5)
		var n0: float = float(col.get("nivel"))
		_ok("4 reloj: la pila llena la columna y abre el cerrojo", n0 > 0.7 and bool(col.get("cerrojo_abierto")), "%.2f" % n0)
		await avanzar_s(4.0)
		_ok("4 reloj: la columna baja con el tiempo", float(col.get("nivel")) < n0 - 0.3, "%.2f" % float(col.get("nivel")))
		await avanzar_s(4.0)
		_ok("4 reloj: acabado, el cerrojo se cierra", not bool(col.get("cerrojo_abierto")))