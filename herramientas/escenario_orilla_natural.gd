extends "res://herramientas/escenario_base.gd"

## 29/11/2026 · ORILLA NATURAL del río y las charcas del bosque (presentacion/orilla_natural_3d.gd). Carga BosqueProto01 (letras, `usar_escena = false`) DOS veces, con la
## orilla de antes (`OrillaNatural3D.activa = false`) y con la nueva, y comprueba:
##   1 · la nueva se monta (una malla de dos superficies + cantos), la vieja (BordePiedras3D) queda oculta y con ella la ribera curva; con el interruptor apagado no hay nada nuevo
##   2 · NO CAMBIA LA JUGABILIDAD: mismas letras, mismas casillas bloqueadas, mismo pisable por casilla (Terreno3D.pisable) y mismas alturas de pies en todo el mapa
##   3 · se cruza ANDANDO (teclas) por un vado de piedras del río y por el puente de losas (el `cat…_puente` del mapa, tendido: se busca por el nombre, que cambia al reordenar el catálogo) con la orilla nueva
##   4 · cueva y ruinas no la usan (OrillaNatural3D.aplica_a)
##   5 · coste: llamadas de dibujo, objetos, triángulos, nodos y fotogramas por segundo (cámara abierta, mismo sitio) antes y después
##   godot --path . --script res://herramientas/escenario_orilla_natural.gd        (NECESITA VENTANA para medir dibujo; headless vale para lo demás)

const OrillaNatural = preload("res://presentacion/orilla_natural_3d.gd")
const NIVEL: String = "res://escenas/PruebaBosqueProto01.tscn"
const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
## 3/12: el nivel de ruinas del §7 era PruebaRuinasGen.tscn, que se borró (desfasado, el juego no lo usaba). Se genera en memoria con sus mismos parámetros
## (salas, semilla 3, 40 × 34, ruinas: pequeño, con charcas) y se exporta con este nombre temporal, que se borra al acabar el §7.
const RUINAS_TMP: Dictionary = {"nombre": "ZzOrillaRuinasGen", "algoritmo": "salas", "semilla": 3, "ancho": 40, "alto": 34, "estilo": "ruinas", "luz": "ruinas"}


func _escenario() -> void:
	_ok("4 sistema general: rige en cualquier nivel salvo las EXCEPCIONES explícitas (LagoCoca)", OrillaNatural.aplica_a("Bosque_01") and OrillaNatural.aplica_a("PtAgua2") and OrillaNatural.aplica_a("RuinasGlifos") and not OrillaNatural.aplica_a("LagoCoca"))
	_ok("4 el perfil sale del material: hierba de bosque = natural, roca de cueva = roca, barro de pantano = blando, losas = construido (recto)",
		OrillaNatural.perfil_de("bosque", 0) == "natural" and OrillaNatural.perfil_de("cueva", 0) == "roca" and OrillaNatural.perfil_de("pantano", 1) == "blando"
		and OrillaNatural.perfil_de("bosque", 3) == "construido" and OrillaNatural.perfil_de("cueva", 3) == "construido" and OrillaNatural.perfil_de("ruinas", 3) == "construido")
	# --- antes
	OrillaNatural.activa = false
	var antes: Dictionary = await _cargar_y_medir()
	_ok("1 con el interruptor apagado no hay orilla natural", not bool(antes["montada"]) and (antes["nodo_malla"] == false))
	# --- después
	OrillaNatural.activa = true
	var desp: Dictionary = await _cargar_y_medir()
	_ok("1 con el interruptor encendido se monta la orilla natural", bool(desp["montada"]) and bool(desp["nodo_malla"]) and int(desp["tris"]) > 0, "%d bordes, %d triángulos, %d cantos" % [desp["bordes"], desp["tris"], desp["cantos"]])
	_ok("1 la orilla vieja (BordePiedras3D) y la ribera curva quedan ocultas", bool(desp["vieja_oculta"]))
	_ok("1 la malla es de dos superficies (playa y talud)", int(desp["superficies"]) == 2)
	# --- jugabilidad
	_ok("2 mismas letras en todo el mapa", antes["letras"] == desp["letras"])
	_ok("2 mismas casillas bloqueadas", antes["bloqueadas"] == desp["bloqueadas"], "%d y %d" % [antes["n_bloq"], desp["n_bloq"]])
	# 01/01/2027: una comprobación por cosa, para que un fallo diga cuál de las dos cambia.
	_ok("2 mismo pisable por casilla (Terreno3D.pisable)", antes["pisable"] == desp["pisable"], _primera_distinta(String(antes["pisable"]), String(desp["pisable"])))
	_ok("2 mismas alturas de pies", antes["pies"] == desp["pies"], _primera_distinta(String(antes["pies"]), String(desp["pies"])))
	# --- andando
	await _andar_por_vado()
	await _andar_por_puente()
	await _bosque_01()
	# --- coste
	print("COSTE antes:   ", _resumen(antes))
	print("COSTE después: ", _resumen(desp))
	print("SUPERFICIES DE MALLA VISIBLES antes %d · después %d" % [antes["visibles"], desp["visibles"]])
	_ok("5 la orilla nueva añade como mucho 4 superficies visibles (playa, talud y cantos = 3; el borde viejo solo queda en las aristas de obra y se quita la ribera curva)", int(desp["visibles"]) <= int(antes["visibles"]) + 4, "%d → %d" % [antes["visibles"], desp["visibles"]])


func _resumen(d: Dictionary) -> String:
	return "%d llamadas · %d objetos · %.0f mil primitivas · %d nodos · %.1f fps · carga %d ms · orilla: %d bordes, %d tris, %d cantos" % [d["llamadas"], d["objetos"], float(d["prim"]) / 1000.0, d["nodos"], d["fps"], d["carga_ms"], d["bordes"], d["tris"], d["cantos"]]


func _cargar_y_medir() -> Dictionary:
	if maqueta != null and is_instance_valid(maqueta):
		maqueta.queue_free()
		await avanzar(5)
	Flags.nuevo()
	Estado.nuevo()
	var t0: int = Time.get_ticks_msec()
	await cargar(NIVEL, false)
	var carga_ms: int = Time.get_ticks_msec() - t0
	await avanzar(40)
	var mq: Node = maqueta
	var lado: int = int(mq._lado)
	var letras: String = ""
	var pisable: String = ""
	var pies: String = ""
	for y in range(lado):
		letras += String(mq._mapa[y]) + "|"
		for x in range(String(mq._mapa[y]).length()):
			var c := Vector2i(x, y)
			pisable += "1" if Terreno3D.pisable(c, 0, false, 1, false) else "0"
			pies += "%.2f," % Terreno3D.y_pies(c)
	var llam: Array = []
	var obj: Array = []
	var prim: Array = []
	var t_ini: int = Time.get_ticks_usec()
	for i in range(90):
		await process_frame
		llam.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		obj.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME))
		prim.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	var seg: float = float(Time.get_ticks_usec() - t_ini) / 1.0e6
	var nodos: int = 0
	var pila: Array = [mq]
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		nodos += 1
		pila.append_array(n.get_children())
	# Superficies de malla VISIBLES en el árbol (lo que de verdad pide una llamada de dibujo cada una): estable, a diferencia de las llamadas medidas, que bailan ±7 por fotograma (sombras, partículas).
	var visibles: int = 0
	var pila_v: Array = [mq]
	while not pila_v.is_empty():
		var nv: Node = pila_v.pop_back()
		pila_v.append_array(nv.get_children())
		if nv is MeshInstance3D and (nv as MeshInstance3D).is_visible_in_tree() and (nv as MeshInstance3D).mesh != null:
			visibles += (nv as MeshInstance3D).mesh.get_surface_count()
		elif nv is MultiMeshInstance3D and (nv as MultiMeshInstance3D).is_visible_in_tree() and (nv as MultiMeshInstance3D).multimesh != null and (nv as MultiMeshInstance3D).multimesh.mesh != null:
			visibles += (nv as MultiMeshInstance3D).multimesh.mesh.get_surface_count()
	var malla: MeshInstance3D = mq.get_node_or_null("OrillaNatural") as MeshInstance3D
	var medida: Dictionary = mq.orilla_natural_medida
	var bordes: Node3D = mq.get("_bordes") as Node3D
	var curva: Node3D = mq.get("_ribera_curva") as Node3D
	return {
		"montada": bool(mq._orilla_natural_montada), "nodo_malla": malla != null, "superficies": malla.mesh.get_surface_count() if malla != null else 0,
		"bordes": int(medida.get("bordes", 0)), "tris": int(medida.get("tris", 0)), "cantos": int(medida.get("cantos", 0)),
		"vieja_oculta": bordes != null and (not bordes.visible or (bordes as BordePiedras3D).n_bordes() < int(medida.get("bordes", 0))) and (curva == null or not curva.visible),      # 29/11: con perfiles, las aristas de obra (vados, losas) conservan el borde viejo recto
		"visibles": visibles, "letras": letras, "bloqueadas": str((mq._bloqueadas as Dictionary).keys().map(func(k): return "%d,%d" % [k.x, k.y])), "n_bloq": (mq._bloqueadas as Dictionary).size(),
		"pisable": pisable, "pies": pies,
		"llamadas": _media(llam), "objetos": _media(obj), "prim": _media(prim), "nodos": nodos, "fps": 90.0 / maxf(seg, 0.001), "carga_ms": carga_ms,
	}


## Dónde empiezan a ser distintos dos textos (vacío si son iguales): para que un fallo de «mismo pisable» diga por dónde mirar.
func _primera_distinta(a: String, b: String) -> String:
	if a == b:
		return ""
	var n: int = mini(a.length(), b.length())
	for i in range(n):
		if a[i] != b[i]:
			return "distintos desde el carácter %d: «%s» y «%s»" % [i, a.substr(i, 24), b.substr(i, 24)]
	return "uno es más largo: %d y %d caracteres" % [a.length(), b.length()]


## De las cuatro cosas que compara el §7, cuáles cambian (vacío si ninguna).
func _que_cambia(antes: Dictionary, despues: Dictionary) -> String:
	var cambia: PackedStringArray = []
	for par in [["letras", "letras"], ["bloq", "bloqueadas"], ["pisable", "pisable"], ["pies", "alturas de pies"]]:
		if antes[par[0]] != despues[par[0]]:
			cambia.append(String(par[1]))
	return "" if cambia.is_empty() else " · CAMBIA: " + ", ".join(cambia)


func _media(a: Array) -> int:
	var s: float = 0.0
	for v in a:
		s += float(v)
	return roundi(s / maxf(float(a.size()), 1.0))


func _caminable(l: String) -> bool:
	return ".,gv".contains(l) and l != ""


## Un vado de piedras `R` con agua al norte o al sur: se cruza de lado a lado por la fila del vado.
func _andar_por_vado() -> void:
	var mq: Node = maqueta
	var lado: int = int(mq._lado)
	var candidatos: Array = []
	for y in range(2, lado - 2):
		for x in range(2, String(mq._mapa[y]).length() - 2):
			if mq._letra(Vector2i(x, y)) != "R" or mq._letra(Vector2i(x - 1, y)) == "R":
				continue
			var xr: int = x
			while mq._letra(Vector2i(xr + 1, y)) == "R":
				xr += 1
			var agua: bool = false
			for q in range(x, xr + 1):
				if mq._letra(Vector2i(q, y - 1)) == "~" or mq._letra(Vector2i(q, y + 1)) == "~":
					agua = true
			if agua and _caminable(mq._letra(Vector2i(x - 1, y))) and _caminable(mq._letra(Vector2i(xr + 1, y))):
				candidatos.append([Vector2i(x - 1, y), Vector2i(xr + 1, y)])
	_ok("3 hay un vado de piedras con agua al lado en el mapa", not candidatos.is_empty(), "%d candidatos" % candidatos.size())
	var llego: bool = false
	var probados: int = 0
	for cd in candidatos:
		probados += 1
		colocar_jugador(cd[0])
		await avanzar(20)
		llego = await mover_hacia(cd[1], 12.0, 0.4)
		if llego:
			print("      vado cruzado de ", cd[0], " a ", cd[1], " (jugador en ", celda_jugador(), ")")
			break
		if probados >= 4:
			break
	_ok("3 se cruza andando por un vado con la orilla natural", llego, "probados %d" % probados)


## El puente de losas de la sala del puente plegado: `tender_ya` y de orilla a orilla andando.
func _andar_por_puente() -> void:
	var mq: Node = maqueta
	var puente: Node = null
	var pila: Array = [mq]
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		# 01/01/2027: el número de `cat<n>_` cambia cada vez que se regenera el mapa (era cat9_puente y el 14/12 pasó a cat12_puente): se busca por lo que es.
		if String(n.name).begins_with("cat") and String(n.name).ends_with("_puente") and n.has_method("tender_ya"):
			puente = n
			break
		pila.append_array(n.get_children())
	_ok("3 está el puente de losas de la sala del puente plegado (cat<n>_puente)", puente != null, String(puente.name) if puente != null else "")
	if puente == null:
		return
	puente.call("tender_ya")
	await avanzar(40)
	var a := Vector2i(15, 52)
	var b := Vector2i(15, 55)
	_ok("3 tras tender, las casillas del puente son `b`", mq._letra(Vector2i(15, 53)) == "b" and mq._letra(Vector2i(15, 54)) == "b", "%s %s" % [mq._letra(Vector2i(15, 53)), mq._letra(Vector2i(15, 54))])
	colocar_jugador(a)
	await avanzar(20)
	var llego: bool = await mover_hacia(b, 14.0, 0.35)
	_ok("3 se cruza andando por el puente tendido con la orilla natural", llego, "jugador en %s" % str(celda_jugador()))

## 29/11 · BOSQUE_01 (nivel horneado, el estanque de cauce hondo con el tronco): con el labio irregular y la pared de roca, las letras, bloqueadas, pisable y alturas de pies son las mismas (vacío y lleno), el labio
## se rehace al llenar y se cruza ANDANDO por el tronco con el estanque lleno.
func _bosque_01() -> void:
	OrillaNatural.activa = false
	var a: Dictionary = await _b01_medir()
	OrillaNatural.activa = true
	var d: Dictionary = await _b01_medir()
	_ok("6 Bosque_01 con la orilla apagada no hay labio de cauce", int(a["labio_bordes"]) == 0)
	_ok("6 Bosque_01 con la orilla encendida hay labio irregular en el cauce hondo (vacío y lleno)", int(d["labio_bordes"]) > 0 and int(d["labio_bordes_lleno"]) > 0, "%d aristas, %d tris, %d cantos; lleno %d aristas" % [d["labio_bordes"], d["labio_tris"], d["labio_cantos"], d["labio_bordes_lleno"]])
	_ok("6 Bosque_01: mismas letras", a["letras"] == d["letras"])
	_ok("6 Bosque_01: mismas casillas bloqueadas, vacío y lleno", a["bloq"] == d["bloq"] and a["bloq_lleno"] == d["bloq_lleno"], "%d / %d" % [d["n_bloq"], d["n_bloq_lleno"]])
	# 01/01/2027: eran una sola comprobación con las cuatro cosas juntas y al fallar no decía cuál cambiaba.
	_ok("6 Bosque_01: mismo pisable con el estanque vacío", a["pisable"] == d["pisable"], _primera_distinta(String(a["pisable"]), String(d["pisable"])))
	_ok("6 Bosque_01: mismas alturas de pies con el estanque vacío", a["pies"] == d["pies"], _primera_distinta(String(a["pies"]), String(d["pies"])))
	_ok("6 Bosque_01: mismo pisable con el estanque lleno", a["pisable_lleno"] == d["pisable_lleno"], _primera_distinta(String(a["pisable_lleno"]), String(d["pisable_lleno"])))
	_ok("6 Bosque_01: mismas alturas de pies con el estanque lleno", a["pies_lleno"] == d["pies_lleno"], _primera_distinta(String(a["pies_lleno"]), String(d["pies_lleno"])))
	_ok("6 Bosque_01: con la orilla nueva se cruza andando por el tronco del estanque lleno", bool(d["cruza"]), "jugador en %s" % str(d["fin"]))
	_ok("6 Bosque_01: y también sin ella (referencia)", bool(a["cruza"]), "jugador en %s" % str(a["fin"]))
	# 7 · UN NIVEL POR BIOMA: mismas letras, bloqueadas, pisable y alturas de pies con el sistema general apagado y encendido
	var par_r: Dictionary = Generador.parametros_defecto()
	par_r.merge(RUINAS_TMP, true)
	_ok("7 se exporta el nivel temporal de ruinas generadas (%s)" % RUINAS_TMP["nombre"], bool(Exportador.exportar(Generador.new().generar(par_r), true)["ok"]))
	for caso in NIVELES_BIOMA:
		OrillaNatural.activa = false
		var antes: Dictionary = await _estado_nivel(String(caso[1]), bool(caso[2]))
		OrillaNatural.activa = true
		var despues: Dictionary = await _estado_nivel(String(caso[1]), bool(caso[2]))
		_ok("7 %s (%s): mismas letras, bloqueadas, pisable y alturas con el sistema general" % [caso[0], caso[1].get_file()], antes["letras"] == despues["letras"] and antes["bloq"] == despues["bloq"] and antes["pisable"] == despues["pisable"] and antes["pies"] == despues["pies"],
			"bordes de orilla %d, labio de cauce %d, bloqueadas %d%s" % [despues["orilla"], despues["labio"], despues["n_bloq"], _que_cambia(antes, despues)])
	if maqueta != null and is_instance_valid(maqueta):
		maqueta.queue_free()
		maqueta = null
		await avanzar(5)
	for r in [Exportador.ruta_mapa(String(RUINAS_TMP["nombre"])), Exportador.ruta_escena(String(RUINAS_TMP["nombre"]))]:
		if FileAccess.file_exists(r):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(r))


## [bioma, escena, usar_escena]
const NIVELES_BIOMA: Array = [
	["bosque generado", "res://escenas/PruebaBosqueProto02.tscn", false],
	["cueva (puzle con cuenca)", "res://escenas/PruebaPtAgua2.tscn", false],
	["ruinas generadas (temporal)", "res://escenas/PruebaZzOrillaRuinasGen.tscn", false],
	["pantano", "res://escenas/PruebaPantano.tscn", false],
	["lago de la Coca (excepción)", "res://escenas/PruebaLagoCoca.tscn", false],
]


func _estado_nivel(ruta: String, usar: bool) -> Dictionary:
	if maqueta != null and is_instance_valid(maqueta):
		maqueta.queue_free()
		await avanzar(5)
	Flags.nuevo()
	Estado.nuevo()
	await cargar(ruta, usar)
	await avanzar(40)
	var e: Dictionary = _b01_foto_estado(maqueta)
	e["orilla"] = int(maqueta.orilla_natural_medida.get("bordes", 0))
	e["labio"] = int(maqueta.cauce_labio_medida.get("bordes", 0))
	return e


func _b01_medir() -> Dictionary:
	if maqueta != null and is_instance_valid(maqueta):
		maqueta.queue_free()
		await avanzar(5)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaBosque01.tscn", true)
	await avanzar(60)
	var mq: Node = maqueta
	var r: Dictionary = {}
	var vacio: Dictionary = _b01_foto_estado(mq)
	r["labio_bordes"] = int(mq.cauce_labio_medida.get("bordes", 0))
	r["labio_tris"] = int(mq.cauce_labio_medida.get("tris", 0))
	r["labio_cantos"] = int(mq.cauce_labio_medida.get("cantos", 0))
	r["letras"] = vacio["letras"]
	r["bloq"] = vacio["bloq"]
	r["n_bloq"] = vacio["n_bloq"]
	r["pisable"] = vacio["pisable"]
	r["pies"] = vacio["pies"]
	colocar_jugador(Vector2i(16, 9))            # la losa del estanque (como en escenario_bosque_01 §9): el manantial llena el cauce y el tronco sube a ras
	await avanzar_s(60.0)
	var lleno: Dictionary = _b01_foto_estado(mq)
	r["labio_bordes_lleno"] = int(mq.cauce_labio_medida.get("bordes", 0))
	r["bloq_lleno"] = lleno["bloq"]
	r["n_bloq_lleno"] = lleno["n_bloq"]
	r["pisable_lleno"] = lleno["pisable"]
	r["pies_lleno"] = lleno["pies"]
	colocar_jugador(Vector2i(15, 14))
	await avanzar(20)
	r["cruza"] = await mover_hacia(Vector2i(17, 14), 15.0, 0.4)
	r["fin"] = celda_jugador()
	return r


func _b01_foto_estado(mq: Node) -> Dictionary:
	var letras: String = ""
	var pisable: String = ""
	var pies: String = ""
	for y in range(int(mq._lado)):
		letras += String(mq._mapa[y]) + "|"
		for x in range(String(mq._mapa[y]).length()):
			var c := Vector2i(x, y)
			pisable += "1" if Terreno3D.pisable(c, 0, false, 1, false) else "0"
			pies += "%.2f," % Terreno3D.y_pies(c)
	var bq: Array = (mq._bloqueadas as Dictionary).keys().map(func(k): return "%d,%d" % [k.x, k.y])
	bq.sort()
	return {"letras": letras, "bloq": str(bq), "n_bloq": bq.size(), "pisable": pisable, "pies": pies}
