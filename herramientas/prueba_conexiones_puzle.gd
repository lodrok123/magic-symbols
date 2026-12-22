extends SceneTree
## 7/12/2026 · Prueba de las conexiones activador -> objetivo (objetos/conexiones_puzle_3d.gd) en PruebaPtActivadorAgua: cada condición de
## cada reja tiene su surco con el contenido que toca, el surco se llena al cumplirse, el cerrojo se abre, la columna sube con la pila y
## baja durante su `rearme`, y al dejar de cumplirse todo se vacía. Solo dibujo: la reja la siguen abriendo las reglas.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_conexiones_puzle.gd

var fallos: int = 0


func ok(cond: bool, texto: String) -> void:
	print(("OK    " if cond else "FALLO ") + texto)
	if not cond:
		fallos += 1


func esperar(s: float) -> void:
	await create_timer(s).timeout


func _initialize() -> void:
	_correr.call_deferred()


func _buscar(n: Node, f: Callable) -> Node:
	if f.call(n):
		return n
	for h in n.get_children():
		var r: Node = _buscar(h, f)
		if r != null:
			return r
	return null


func _correr() -> void:
	change_scene_to_file("res://escenas/PruebaPtActivadorAgua.tscn")
	await esperar(3.0)
	var puzle: Puzle3D = _buscar(root, func(n: Node) -> bool: return n is Puzle3D) as Puzle3D
	ok(puzle != null and puzle.listo, "el nivel monta su Puzle3D")
	if puzle == null:
		quit(1)
		return
	var raiz: ConexionesPuzle3D = _buscar(root, func(n: Node) -> bool: return n is ConexionesPuzle3D) as ConexionesPuzle3D
	ok(raiz != null, "hay nodo de conexiones")
	if raiz == null:
		quit(1)
		return
	var por_id: Dictionary = {}
	for c in raiz.conexiones:
		por_id[String(c.fuente_id)] = c
		print("      ", c.fuente_id, " -> ", c.cond, " · ", c.contenido, " · ", c.camino.size(), " casillas · ", snappedf(c.total, 0.01), " m")
	# Lo esperado por sala (prefijo cats<N>_ del exportador).
	var esperado: Dictionary = {
		"cats1_br": "fuego", "cats1_pila": "agua",           # Brasero y pila
		"cats2_rec": "pulso", "cats2_brasa": "agua",         # Todo con agua (el brasero hay que APAGARLO: corre agua)
		"cats3_pila": "agua",                                # La reja que se seca
		"cats4_pila": "agua", "cats4_placa": "cadena",       # Pila y placa
	}
	for id in esperado.keys():
		ok(por_id.has(id) and String(por_id[id].contenido) == String(esperado[id]), "%s lleva %s" % [id, esperado[id]])
	for c in raiz.conexiones:
		if String(c.contenido) == "fuego":          # 16/12 (decisión de Pablo): el surco es solo para el agua; el fuego va sin señal, solo cerrojo
			ok(c.total <= 0.01, "%s: el fuego no lleva surco (%.1f m)" % [c.fuente_id, c.total])
		else:
			ok(c.total > 0.5 and c.total < 30.0, "%s: surco de %.1f m" % [c.fuente_id, c.total])
		ok(not c.cumplida or c.fuente_id == "cats2_brasa", "%s: en reposo no está cumplida" % c.fuente_id)
	# 1) Brasero y pila: la pila llena la columna; el cerrojo de agua se abre aunque la reja siga cerrada sin el brasero.
	var pila: Pulsador3D = puzle.nodo("cats1_pila") as Pulsador3D
	var c_pila = por_id.get("cats1_pila")
	var c_br = por_id.get("cats1_br")
	if pila != null and c_pila != null and c_br != null:
		pila.pulsar()
		var maximo: float = 0.0
		for k in range(45):              # 7/12: el agua recorre el surco y la columna sube poco a poco (≈ 3-4 s)
			await esperar(0.1)
			maximo = maxf(maximo, c_pila.nivel)
			if maximo > 0.95 and c_pila.cerrojo_abierto:
				break
		ok(c_pila.cabeza >= c_pila.total - 0.01, "pila: el agua llega por el surco hasta la columna")
		ok(maximo > 0.95, "pila: el flotador llega arriba (máximo %.2f)" % maximo)
		ok(c_pila.cerrojo_abierto, "pila: el cerrojo de agua se abre")
		ok(not bool(puzle.call("_cumple", "cats1_rj", "abierta")), "pila sola: la reja sigue cerrada")
		var n1: float = c_pila.nivel
		await esperar(1.0)
		ok(c_pila.nivel < n1, "pila con rearme: el flotador baja mientras gotea (%.2f -> %.2f)" % [n1, c_pila.nivel])
		ok(c_pila.cerrojo_abierto, "pila con rearme: el cerrojo sigue abierto mientras la pila está activa")
		await esperar(5.5)               # el resto del rearme (6 s) y que el surco se vacíe a VEL_AGUA
		ok(c_pila.nivel < 0.05 and c_pila.cabeza == 0.0, "pila: pasado el rearme, columna y surco vacíos")
		var br: Node = puzle.nodo("cats1_br")
		br.call("encender_llama")
		await esperar(1.5)
		ok(c_br.cumplida and c_br.cerrojo_abierto, "brasero encendido: el fuego llega y abre su cerrojo")
	# 2) Todo con agua: la conexión del brasero encendido (que hay que apagar) está vacía hasta apagarlo.
	var c_brasa = por_id.get("cats2_brasa")
	if c_brasa != null:
		ok(not c_brasa.cumplida and c_brasa.cabeza == 0.0, "todo con agua: con el brasero encendido el surco está seco")
		puzle.nodo("cats2_brasa").call("apagar_llama")
		await esperar(1.5)
		ok(c_brasa.cumplida and c_brasa.cerrojo_abierto, "todo con agua: al apagarlo corre agua y abre su cerrojo")
	# 4) Pila y placa: la cadena se tensa al pisar.
	var c_placa = por_id.get("cats4_placa")
	if c_placa != null:
		var placa: Pulsador3D = puzle.nodo("cats4_placa") as Pulsador3D
		placa.activo = true
		placa.set_process(false)
		await esperar(1.5)
		ok(c_placa.cerrojo_abierto, "placa: la cadena se tensa y abre su cerrojo")
		placa.activo = false
		await esperar(1.5)
		ok(not c_placa.cerrojo_abierto and c_placa.cabeza == 0.0, "placa: al soltarla la cadena se afloja")
	print("TOTAL DE FALLOS: ", fallos)
	quit(0 if fallos == 0 else 1)
