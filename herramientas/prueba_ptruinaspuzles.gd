extends "res://herramientas/escenario_base.gd"
## 16/12/2026 · PtRuinasPuzles (mazmorra de ruinas con los puzles de hoy): monta sin avisos y cada sala cumple la regla de las conexiones
## (surco solo para el agua; el fuego sin línea; la cuerda solo con peso, por el suelo) y la lógica lleva lo que enseña su modo.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_ptruinaspuzles.gd


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaPtRuinasPuzles.tscn", false)
	await avanzar(30)
	var avisos: Array = []
	var pz: Puzle3D = null
	var pila: Array = [root]
	var raices: Array = []
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		if n is Puzle3D:
			pz = n
			avisos.append_array(n.avisos)
		if n is ConexionesPuzle3D:
			raices.append(n)
		pila.append_array(n.get_children())
	_ok("PtRuinasPuzles monta sin avisos", pz != null and avisos.is_empty(), str(avisos))
	var sala: Dictionary = {}
	var t: int = 0
	var cruces: int = 0
	for r in raices:
		t += int(r.piezas_t)
		cruces += int(r.cruces_sin_puente)
		for c in r.conexiones:
			var s: String = String(c.fuente_id).get_slice("_", 0)
			sala[s] = sala.get(s, []) + [c]
	var de := func(s: String) -> Array: return sala.get(s, [])
	var con_surco := func(c: Object) -> bool: return c.find_child("SurcoMeshy", false, false) != null
	# 1 · agua: una pila, dos rejas (surco con T)
	var c1: Array = de.call("cats1")
	_ok("1 agua: dos conexiones de agua con surco", c1.size() == 2 and c1.all(func(c: Object) -> bool: return String(c.contenido) == "agua") and c1.any(con_surco))
	_ok("1 agua: el surco se parte en una T", t >= 1, str(t))
	_ok("ningún cruce de surcos sin puente", cruces == 0, str(cruces))
	# 2 · brasero y pila: el fuego sin línea, el agua con surco
	var c2: Array = de.call("cats2")
	var fuego: Array = c2.filter(func(c: Object) -> bool: return String(c.contenido) == "fuego")
	var agua: Array = c2.filter(func(c: Object) -> bool: return String(c.contenido) == "agua")
	_ok("2 brasero: el fuego va sin línea (solo cerrojo)", fuego.size() == 1 and bool(fuego[0].get("sin_linea")) and not con_surco.call(fuego[0]) and fuego[0].get("_cuerda") == null)
	_ok("2 pila: el agua va por surco", agua.size() == 1 and con_surco.call(agua[0]))
	# 3 · peso: cuerda con poleas por el suelo, sin surco
	var c3: Array = de.call("cats3")
	_ok("3 peso: cuerda con poleas y sin surco", c3.size() == 1 and String(c3[0].contenido) == "cadena" and c3[0].get("_cuerda") != null and not con_surco.call(c3[0]))
	# 4 · el cubo al vacío: cuerda con poleas desde el bloque atado (16/12)
	var c4: Array = de.call("cats4")
	_ok("4 cubo: cuerda con poleas desde el bloque atado", c4.size() == 1 and String(c4[0].contenido) == "cadena" and c4[0].get("_cuerda") != null)
	# 5-9 · la pieza lógica (lo mismo que PtLogica, desplazado cuatro salas)
	var cerrojos := func(s: String) -> int:
		return (de.call(s) as Array).filter(func(c: Object) -> bool: return not bool(c.get("_sin_cerrojo"))).size()
	_ok("5 O: dos activadores y un cerrojo común", (de.call("cats5") as Array).size() == 2 and cerrojos.call("cats5") == 1)
	_ok("6 NO: una conexión y su cerrojo", (de.call("cats6") as Array).size() == 1)
	_ok("7 memoria: dos cerrojos con pasador", (de.call("cats7") as Array).filter(func(c: Object) -> bool: return c.get("_pasador") != null).size() == 2)
	var c7: Array = de.call("cats8")
	_ok("8 reloj: clepsidra del botón y columna de la pila", c7.size() == 2 and c7.any(func(c: Object) -> bool: return c.get("_clepsidra") != null) and c7.any(func(c: Object) -> bool: return c.get("_flotador") != null))
	var c8: Array = de.call("cats9")
	_ok("9 orden: tres cerrojos en escalera", c8.size() == 3 and c8.all(func(c: Object) -> bool: return int(c.get("turno")) >= 0))
	# los botones y campanas de la lógica, sin línea
	var sin: Array = []
	for s in ["cats6", "cats7", "cats9"]:
		for c in de.call(s):
			if String(c.contenido) != "agua" and (con_surco.call(c) or c.get("_cuerda") != null):
				sin.append(String(c.fuente_id))
	_ok("lógica: lo que no es agua va sin línea", sin.is_empty(), str(sin))
	# funciona: la pila de la sala 1 abre sus dos rejas; el brasero de la 2 abre su cerrojo
	(pz.nodo("cats1_pila") as Pulsador3D).call("_disparar", "agua")
	await avanzar_s(8.0)
	_ok("1 agua: la pila abre los dos cerrojos", c1.all(func(c: Object) -> bool: return bool(c.cerrojo_abierto)))
	var br: Node = pz.nodo("cats2_br")
	if br != null and br.has_method("encender_llama"):
		br.call("encender_llama")
		await avanzar_s(3.0)
		_ok("2 brasero: al arder, su cerrojo se abre", fuego.size() == 1 and bool(fuego[0].cerrojo_abierto))
	var bq: BloqueEmpujable3D = pz.nodo("cats4_bq") as BloqueEmpujable3D
	if bq != null:
		var pasos: int = 0
		while not bq.colgado and pasos < 4:
			var dir := Vector2i(0, -1)
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				for k in range(1, 4):
					if Terreno3D.es_vacio(bq.celda + d * k):
						dir = d
						break
			bq.empujar(dir)
			for i in range(120):
				bq.sostener(dir)
				await avanzar(1)
				if not bq.moviendo:
					break
			pasos += 1
		await avanzar_s(4.0)
		_ok("4 cubo: empujado al vacío, cuelga", bq.colgado, "pasos %d, celda %s" % [pasos, str(bq.celda)])
		_ok("4 cubo: su peso abre el cerrojo", c4.size() == 1 and bool(c4[0].cerrojo_abierto))
	var placa: Pulsador3D = pz.nodo("cats3_placa") as Pulsador3D
	if placa != null:
		placa.set("activo", true)
		placa.set_process(false)
		await avanzar_s(4.0)
		_ok("3 peso: la placa tira de la cuerda y abre el cerrojo", c3.size() == 1 and bool(c3[0].cerrojo_abierto))
