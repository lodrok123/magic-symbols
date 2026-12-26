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
		# 22/12/2026: la reja recuerda que se abrió y nadie pisa la placa (volver a un nivel con placa de peso): el pestillo DIBUJADO va con la puerta, no con la cuerda floja.
		var reja_p: Node = puzle.nodo("cats4_rj")
		ok(reja_p != null and c_placa._cuerda != null and not _pestillo_descorrido(c_placa), "placa: en reposo hay cuerda y su pestillo está echado")
		if reja_p != null:
			const FLAG_P: String = "prueba.conexiones.placa"
			reja_p.call("recordar", FLAG_P)
			Flags.i().poner(FLAG_P)
			await esperar(1.0)
			ok(bool(reja_p.get("abierta")) and not c_placa.cumplida, "placa: la reja se abre por su memoria sin pisar la placa")
			ok(_pestillo_descorrido(c_placa), "placa: con la reja recordada, el pestillo de la cuerda se ve descorrido")
			reja_p.call("cerrar")
			await esperar(0.5)
			ok(not c_placa.cerrojo_abierto and not _pestillo_descorrido(c_placa), "placa: si la reja se cierra, el pestillo vuelve a echarse")
			Flags.i().quitar(FLAG_P)
	await _sensor_y_memoria()
	print("TOTAL DE FALLOS: ", fallos)
	quit(0 if fallos == 0 else 1)


## ¿El pestillo que se VE está descorrido? (`cerrojo_abierto` es solo el dato.)
func _pestillo_descorrido(c: Node3D) -> bool:
	return c._pestillo != null and (c._pestillo.position as Vector3).distance_to(c._pestillo_abierto) < 0.25 * (c._pestillo_cerrado as Vector3).distance_to(c._pestillo_abierto)


## 22/12/2026 · Dos cosas que se veían mal al llegar el agua en Gondemunde (el lagar de GondCasas: `cat4_ma` es un sensor de nivel, `cat4_rj` una reja con `abierto=<flag>`):
##   · con un sensor de nivel como fuente (no hay pila), la columna con flotador se llena y su cerrojo se abre cuando el nivel se alcanza (antes solo se llenaba con `_pulsador`);
##   · una reja que recuerda que está abierta nace abierta, y su cerrojo tiene que verse abierto aunque la condición ya no se cumpla (al volver al nivel).
func _sensor_y_memoria() -> void:
	const FLAG_REJA: String = "gondcasas.gs_lagar.puerta"
	print("--- sensor de nivel y reja que recuerda (GondCasas, lagar)")
	Flags.i().quitar(FLAG_REJA)
	change_scene_to_file("res://escenas/PruebaGondCasas.tscn")
	await esperar(4.0)
	var pz: Puzle3D = _buscar(root, func(n: Node) -> bool: return n is Puzle3D) as Puzle3D
	var cx_raiz: ConexionesPuzle3D = _buscar(root, func(n: Node) -> bool: return n is ConexionesPuzle3D) as ConexionesPuzle3D
	ok(pz != null and cx_raiz != null, "GondCasas monta su Puzle3D y sus conexiones")
	if pz == null or cx_raiz == null:
		return
	var cx = null
	for c in cx_raiz.conexiones:
		if String(c.fuente_id) == "cat4_ma":
			cx = c
	ok(cx != null and String(cx.contenido) == "agua", "el sensor cat4_ma lleva su surco de agua hasta la reja")
	if cx == null:
		return
	var sensor: Node = pz.nodo("cat4_ma")
	var reja: Node = pz.nodo("cat4_rj")
	ok(sensor != null and reja != null and not bool(reja.get("abierta")), "en reposo la reja del lagar está cerrada")
	ok(not cx.cerrojo_abierto and cx.nivel < 0.05, "en reposo la columna del sensor está vacía y su cerrojo cerrado")
	# Se da por alcanzado de verdad por la vía del juego (la lectura del agua), pidiendo una marca a ras de suelo.
	sensor.set("objetivo", 0.0)
	var maximo: float = 0.0
	for k in range(100):
		await esperar(0.1)
		maximo = maxf(maximo, cx.nivel)
		if maximo > 0.95 and cx.cerrojo_abierto:
			break
	ok(bool(sensor.get("alcanzado")), "el sensor de nivel marca «alcanzado»")
	ok(bool(reja.get("abierta")), "al alcanzarse el nivel, la reja se abre")
	ok(maximo > 0.95, "sensor de nivel: el flotador de la columna llega arriba (máximo %.2f)" % maximo)
	ok(cx.cerrojo_abierto, "sensor de nivel: el cerrojo de la columna se abre con la reja")
	await esperar(0.4)
	ok(_pestillo_descorrido(cx), "sensor de nivel: el pestillo se ve descorrido")
	ok(Flags.i().tiene(FLAG_REJA), "la reja deja su flag «%s»" % FLAG_REJA)
	# Volver al nivel: la reja recuerda que se abrió (nace abierta) y el sensor aún no marca nada.
	Sfx.REGISTRAR = true
	Sfx.CONTEO.clear()
	change_scene_to_file("res://escenas/PruebaGondCasas.tscn")
	await esperar(4.0)
	pz = _buscar(root, func(n: Node) -> bool: return n is Puzle3D) as Puzle3D
	cx_raiz = _buscar(root, func(n: Node) -> bool: return n is ConexionesPuzle3D) as ConexionesPuzle3D
	ok(pz != null and cx_raiz != null, "al volver, GondCasas monta de nuevo")
	if pz == null or cx_raiz == null:
		return
	reja = pz.nodo("cat4_rj")
	sensor = pz.nodo("cat4_ma")
	ok(reja != null and bool(reja.get("abierta")), "al volver, la reja del lagar nace abierta (recuerda su flag)")
	ok(sensor != null and not bool(sensor.get("alcanzado")), "al volver, el sensor aún no marca nada")
	await esperar(1.0)
	for c in cx_raiz.conexiones:
		if String(c.fuente_id) == "cat4_ma":
			ok(c.cerrojo_abierto, "al volver, el cerrojo del lagar se ve abierto como su reja (sensor sin alcanzar)")
	var mirados: int = 0
	for c in cx_raiz.conexiones:
		var puerta: Object = c.get("puerta_objetivo")
		if puerta == null or not bool(puerta.get("abierta")) or String(puerta.get("flag_abierto")) == "":
			continue
		mirados += 1
		ok(c.cerrojo_abierto and _pestillo_descorrido(c), "al volver, el cerrojo de %s coincide con su reja abierta, también el que se ve" % c.fuente_id)
	ok(mirados > 0, "se miró al menos un cerrojo de una reja que recuerda (%d)" % mirados)
	# La pila alta del lavadoiro nace llena (`cat3_alta nivel=0.6`): su columna se llena y suena de verdad al montar. Lo que no puede sonar es el cerrojo de una reja ya abierta.
	var suenan: int = 0
	for c in cx_raiz.conexiones:
		if c.cerrojo_abierto and not c._reja_recordada():
			suenan += 1
			print("      suena al montar, y es suyo: ", c.fuente_id)
	ok(Sfx.veces("mecanismo_asienta") == suenan, "al volver, los cerrojos que ya estaban abiertos no suenan (%d «clac», %d esperados)" % [Sfx.veces("mecanismo_asienta"), suenan])
	Sfx.REGISTRAR = false
