extends SceneTree
## 11/12/2026 · EL ESQUELETO DEL NIVEL (docs/INVESTIGACION_GENERACION_COHERENTE_2026-12-11.md §6). Sin ventana y sin escribir nada:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_esqueleto.gd
## A · El lector: el esqueleto de Terra Fina se lee entero; los errores salen con su número de línea.
## B · Lo que se lleva en cada punto (`trae` + `da` de los hitos anteriores, también el heredado de la plantilla).
## C · La comprobación previa: papeles sin plantillas, hitos que piden lo que aún no se lleva, ruta frente a la suma de tramos.
## D · La receta: pasa `analizar_receta`, un nodo por papel pedido en el orden pedido tras su hito, hitos y camino principal, ramales.
## E · Generar: otra semilla cambia el relleno pero no los hitos ni los papeles; ningún nodo coge una plantilla que pida algo que no se lleva en ese punto.
## F · El diagrama se dibuja (sin renderizar: solo que `preparar` da un tamaño y no revienta).
## Acaba con «FALLOS: n».

const Esqueleto = preload("res://herramientas/generador_mapas/esqueleto.gd")
const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const Dibujo = preload("res://herramientas/generador_mapas/esqueleto_dibujo.gd")
const LOTE: String = "res://herramientas/generador_mapas/lotes/cueva_terrafina_recorrido.json"

var _fallos: int = 0
var _hechas: int = 0


func _initialize() -> void:
	var t0: int = Time.get_ticks_msec()
	_lector()
	_lleva()
	_comprobacion()
	_receta()
	_generar()
	_diagrama()
	print("%d comprobaciones en %d ms" % [_hechas, Time.get_ticks_msec() - t0])
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _ok(cond: bool, que: String, extra: String = "") -> void:
	_hechas += 1
	if cond:
		print("OK " + que)
	else:
		_fallos += 1
		print("FALLO " + que + ("  [" + extra + "]" if extra != "" else ""))


func _hay(lista: Variant, trozos: Array) -> bool:
	for a in lista:
		var todo: bool = true
		for t in trozos:
			todo = todo and String(a).contains(String(t))
		if todo:
			return true
	return false


const BUENO: String = '''; esqueleto Prueba
; estilo cueva
; trae fuego+flecha
inicio  "Boca" a=Mundo:entrada
tramo   20
lugar   lugar_sala_cara  da=guardia
tramo   25  guardia: ensena practica examen
lugar   lugar_sala_haz
tramo   30  haz: ensena practica combina examen
jefe    jefe_elemental
salida  "Fuera" a=Bosque_01:inicio llegada=llegada_m1
ramales 4
'''


# ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
func _lector() -> void:
	var e: Dictionary = Esqueleto.leer("CuevaTerrafina")
	_ok((e["errores"] as PackedStringArray).is_empty(), "A: esqueletos/CuevaTerrafina.txt se lee sin errores", str(e["errores"]))
	var bl: Array = e["bloques"]
	_ok(bl.size() == 8 and String(bl[0]["tipo"]) == "inicio" and String(bl[7]["tipo"]) == "salida" and String(bl[6]["tipo"]) == "jefe", "A: 8 bloques: inicio, tramo, lugar, tramo, lugar, tramo, jefe, salida (%d)" % bl.size())
	_ok(e["trae"] == ["fuego", "flecha"] and is_equal_approx(float(e["ruta"]), 75.0) and int(e["ramales"]) == 4 and String(e["estilo"]) == "cueva", "A: trae, ruta, ramales y estilo")
	_ok(is_equal_approx(float(bl[1]["segundos"]) + float(bl[3]["segundos"]) + float(bl[5]["segundos"]), 75.0), "A: los tramos suman 75 s")
	_ok(String(bl[3]["glifo"]) == "guardia" and bl[3]["papeles"] == ["ensena", "practica", "examen"] and bl[5]["papeles"] == ["ensena", "practica", "combina", "examen"], "A: glifo y papeles de los tramos, en orden")
	_ok(bl[2]["da"] == ["guardia"] and bl[4]["da"] == ["haz"], "A: `da=` del esqueleto y `da` heredado de la plantilla (lugar_sala_haz)")
	_ok(String(bl[0]["a"]) == "MonteSumicio:desde_fraga" and String(bl[7]["llegada"]) == "llegada_m1" and String(bl[7]["a"]) == "Bosque_01:inicio", "A: `a=` y `llegada=` de inicio y salida")
	var casos: Array = [
		["sin inicio", '; estilo cueva\ntramo 20\nlugar lugar_sala_cara\nsalida "x"\n', "falta el `inicio`"],
		["tramo sin segundos", 'inicio "x"\ntramo veinte\nsalida "y"\n', "línea 2"],
		["papel que no existe", 'inicio "x"\ntramo 20 haz: ensena chachi\nsalida "y"\n', "línea 2"],
		["glifo que no existe", 'inicio "x"\ntramo 20 brujeria: ensena\nsalida "y"\n', "línea 2"],
		["glifo sin papeles", 'inicio "x"\ntramo 20 haz:\nsalida "y"\n', "línea 2"],
		["papeles sin glifo", 'inicio "x"\ntramo 20 ensena\nsalida "y"\n', "línea 2"],
		["lugar que no existe", 'inicio "x"\nlugar lugar_que_no_existe\nsalida "y"\n', "línea 2"],
		["lugar que no es lugar", 'inicio "x"\nlugar dos_riegos\nsalida "y"\n', "línea 2"],
		["jefe que no existe", 'inicio "x"\njefe jefe_que_no_existe\nsalida "y"\n', "línea 2"],
		["trae con una runa que no existe", '; trae fuego+brujeria\ninicio "x"\nsalida "y"\n', "línea 1"],
		["ruta que no es número", '; ruta mucho\ninicio "x"\nsalida "y"\n', "línea 1"],
		["estilo que no existe", '; estilo luna\ninicio "x"\nsalida "y"\n', "línea 1"],
		["línea que no es de esqueleto", 'inicio "x"\nbaila 3\nsalida "y"\n', "línea 2"],
		["tramo al final", 'inicio "x"\nsalida "y"\ntramo 20\n', "línea 3"],
		["dos tramos seguidos", 'inicio "x"\ntramo 10\ntramo 20\nsalida "y"\n', "línea 3"],
		["salida que no es lo último", 'inicio "x"\nsalida "y"\njefe jefe_golem\n', "línea 2"],
		["ramales que no es entero", 'inicio "x"\nsalida "y"\nramales muchos\n', "línea 3"],
		["inicio sin título", 'inicio\nsalida "y"\n', "línea 1"],
	]
	for c in casos:
		var r: Dictionary = Esqueleto.parsear(String(c[1]), "t")
		_ok(_hay(r["errores"], [String(c[2])]), "A: error con línea: %s" % String(c[0]), str(r["errores"]))
	var com: Dictionary = Esqueleto.parsear('; esto es un comentario cualquiera\ninicio "Boca" ; y esto otro\n  \n; ruta 60 ; con comentario\nsalida "Fin"\n', "t")
	_ok((com["errores"] as PackedStringArray).is_empty() and is_equal_approx(float(com["ruta"]), 60.0) and String(com["bloques"][0]["titulo"]) == "Boca", "A: los comentarios y las líneas en blanco no molestan")


# ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
func _lleva() -> void:
	var e: Dictionary = Esqueleto.parsear(BUENO, "t")
	var ll: Dictionary = Esqueleto.que_se_lleva(e)
	var antes: Array = ll["antes"]
	var despues: Array = ll["despues"]
	_ok(antes[0] == ["fuego", "flecha"] and antes[3] == ["fuego", "flecha", "guardia"], "B: al empezar, lo que trae Mid; el tramo tras el rostro ya lleva la guardia")
	_ok(despues[2] == ["fuego", "flecha", "guardia"] and antes[4] == ["fuego", "flecha", "guardia"] and despues[4] == ["fuego", "flecha", "guardia", "haz"], "B: el lugar da su glifo después de él, no al llegar")
	_ok(antes[5] == ["fuego", "flecha", "guardia", "haz"] and despues[7] == ["fuego", "flecha", "guardia", "haz"], "B: lo que se gana se queda hasta el final (haz heredado de la plantilla)")


# ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
func _comprobacion() -> void:
	var e: Dictionary = Esqueleto.parsear(BUENO, "t")
	var c: Dictionary = Esqueleto.comprobar(e)
	var tx: PackedStringArray = c["textos"]
	_ok(_hay(tx, ["haz: 0 plantillas con papel", "ensena", "practica", "combina"]), "C: con fuego y flecha no hay plantillas de haz que enseñen, practiquen ni combinen en la cueva", str(tx))
	_ok(not _hay(tx, ["guardia: 0 plantillas"]), "C: de guardia sí hay de todos los papeles pedidos", str(tx))
	_ok(int(c["tramos"][1]["cuentas"]["ensena"]) >= 1 and int(c["tramos"][1]["cuentas"]["examen"]) >= 1, "C: las cuentas por papel se guardan (guardia: %s)" % str(c["tramos"][1]["cuentas"]))
	_ok(not _hay(tx, ["los tramos suman"]), "C: 20 + 25 + 30 = 75 s: la ruta no avisa", str(tx))
	_ok(_hay(tx, ["los 3 papeles pedidos", "25 s"]), "C: tres salas en 25 s no caben (aviso de tiempo)", str(tx))
	# más runas: ya hay plantillas
	var e2: Dictionary = Esqueleto.parsear(BUENO.replace("trae fuego+flecha", "trae fuego+flecha+agua+perforar"), "t")
	var c2: Dictionary = Esqueleto.comprobar(e2)
	_ok(not _hay(c2["textos"], ["0 plantillas"]), "C: con agua y perforar hay de cada papel", str(c2["textos"]))
	# sin ninguna runa de más: los avisos son del bloque del tramo
	var bloque_ok: bool = false
	for a in c["avisos"]:
		if String(a["texto"]).contains("haz: 0 plantillas"):
			bloque_ok = int(a["bloque"]) == 5
	_ok(bloque_ok, "C: el aviso apunta al bloque del tramo que lo causa")
	# la ruta
	var e3: Dictionary = Esqueleto.parsear(BUENO.replace("trae fuego+flecha", "trae fuego+flecha\n; ruta 120"), "t")
	_ok(_hay(Esqueleto.comprobar(e3)["textos"], ["los tramos suman 75 s", "120 s"]), "C: tramos que suman 75 s frente a una ruta de 120 s, aviso")
	var e4: Dictionary = Esqueleto.parsear(BUENO.replace("trae fuego+flecha", "trae fuego+flecha\n; ruta 80"), "t")
	_ok(not _hay(Esqueleto.comprobar(e4)["textos"], ["los tramos suman"]), "C: 75 s frente a 80 s está dentro del 15 %")
	# un hito que pide lo que no se lleva: la vena recta pide fuego + haz
	var e5: Dictionary = Esqueleto.parsear(BUENO.replace("trae fuego+flecha", "trae flecha"), "t")
	_ok(_hay(Esqueleto.comprobar(e5)["textos"], ["lugar_sala_haz", "pide fuego", "aún no se lleva"]), "C: un lugar que pide fuego sin llevarlo, aviso", str(Esqueleto.comprobar(e5)["textos"]))
	_ok(not _hay(c["textos"], ["aún no se lleva"]), "C: con fuego y haz (el suyo propio) la vena recta no avisa")


# ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
func _par_lote(nombre: String) -> Dictionary:
	var lote: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LOTE))
	for nv in lote["niveles"]:
		if String(nv["nombre"]) == nombre:
			var par: Dictionary = Generador.parametros_defecto()
			for k in nv["parametros"]:
				par[k] = nv["parametros"][k]
			return par
	return {}


func _receta() -> void:
	var e: Dictionary = Esqueleto.leer("CuevaTerrafina")
	var r: Dictionary = Esqueleto.a_receta(e)
	var rec: Dictionary = r["receta"]
	var par: Dictionary = _par_lote("CuevaTerrafinaRecorrido03")
	var an: Dictionary = Generador.analizar_receta(rec, par)
	_ok(bool(an["valida"]), "D: la receta del esqueleto pasa `analizar_receta` sin errores", str(an["errores"]))
	var nodos: Array = rec["nodos"]
	var ids_hito: Array = []
	for i in range(nodos.size()):
		if ["inicio", "lugar", "jefe", "salida"].has(String(nodos[i]["tipo"])):
			ids_hito.append(i)
	_ok(ids_hito.size() == 5, "D: cinco hitos como nodos (inicio, rostro, vena, jefe, salida)")
	var todos_principales: bool = true
	for i in ids_hito:
		todos_principales = todos_principales and String(nodos[i]["camino"]) == "principal"
	_ok(todos_principales, "D: los hitos son `camino: principal`")
	_ok(String(nodos[ids_hito[1]]["da"]) == "guardia" and String(nodos[ids_hito[2]]["da"]) == "haz", "D: los lugares llevan su `da` (el de la plantilla si no se pone)")
	# un nodo por papel pedido, en orden, entre su hito y el siguiente
	var guardia: Array = _papeles_entre(nodos, ids_hito[1], ids_hito[2])
	var haz: Array = _papeles_entre(nodos, ids_hito[2], ids_hito[3])
	_ok(guardia == ["ensena:guardia", "practica:guardia", "examen:guardia"], "D: tras el rostro, un nodo por papel de guardia en el orden pedido", str(guardia))
	_ok(haz == ["ensena:haz", "practica:haz", "combina:haz", "examen:haz"], "D: tras la vena, un nodo por papel de haz en el orden pedido", str(haz))
	_ok(int(nodos[ids_hito[1] + 1].get("papel", "") == "ensena"), "D: el primer papel va pegado a su hito")
	var ramales: int = 0
	var sin_camino: int = 0
	for nd in nodos:
		ramales += 1 if String(nd["camino"]) == "ramal" else 0
		sin_camino += 1 if String(nd.get("camino", "")) == "" else 0
	_ok(ramales == 4 and sin_camino == 0, "D: 4 ramales y todos los nodos con `camino`")
	var cuelgan: bool = true
	for u in rec["uniones"]:
		for nd in nodos:
			if String(nd["id"]) == String(u["a"]) and String(nd["camino"]) == "ramal":
				for nd2 in nodos:
					if String(nd2["id"]) == String(u["de"]):
						cuelgan = cuelgan and String(nd2["camino"]) == "principal" and String(u.get("cierre", "")) == ""
	_ok(cuelgan, "D: los ramales cuelgan de nodos del camino principal, sin cierre")
	var barreras_bien: bool = true
	for u in rec["uniones"]:
		if String(u.get("cierre", "")) == "barrera":
			for nd in nodos:
				if String(nd["id"]) == String(u["abre"]):
					barreras_bien = barreras_bien and String(nd["filtro"].get("tipo", "")) == "salida" and String(u["de"]) == String(u["abre"])
	_ok(barreras_bien, "D: una barrera solo la abre un puzle de relleno que pide `tipo salida`")
	# el tiempo de cada tramo, estimado
	for t in r["tramos"]:
		var cerca: bool = absf(float(t["estimados"]) - float(t["pedidos"])) <= float(t["pedidos"]) * 0.6
		_ok(cerca, "D: el tramo de %.0f s sale de %.0f s (estimación)" % [float(t["pedidos"]), float(t["estimados"])])
	var malo: Dictionary = Esqueleto.a_receta(Esqueleto.parsear('inicio "x"\ntramo veinte\nsalida "y"\n', "t"))
	_ok((malo["receta"] as Dictionary).is_empty(), "D: un esqueleto con errores no da receta")
	var igual: Dictionary = Esqueleto.a_receta(e)
	_ok(JSON.stringify(igual["receta"]) == JSON.stringify(rec), "D: convertir dos veces da la misma receta (no hay azar)")


## Los nodos de papel entre dos hitos, como «papel:glifo».
func _papeles_entre(nodos: Array, desde: int, hasta: int) -> Array:
	var res: Array = []
	for i in range(desde + 1, hasta):
		if String(nodos[i].get("papel", "")) != "":
			res.append("%s:%s" % [String(nodos[i]["papel"]), String(nodos[i].get("glifo", ""))])
	return res


# ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
func _generar() -> void:
	var e: Dictionary = Esqueleto.leer("CuevaTerrafina")
	var rec: Dictionary = Esqueleto.a_receta(e)["receta"]
	var cat: Dictionary = Catalogo.todos()
	var cierres: Array = []
	var por_semilla: Dictionary = {}
	for semilla in [104, 105, 106, 107]:
		var par: Dictionary = _par_lote("CuevaTerrafinaRecorrido03")
		par["semilla"] = semilla
		par["receta"] = rec.duplicate(true)
		var g: RefCounted = Generador.new()
		var m: Dictionary = g.generar(par.duplicate(true), {}, {}, {}, {}, [], [], {})
		var errores: PackedStringArray = m["errores"]
		# (no todas las semillas caben: la colocación se rinde tras REC_INTENTOS; la 104, la del 01, tiene que caber)
		if semilla == 104:
			_ok(errores.is_empty(), "E s%d: la receta del esqueleto se genera sin errores" % semilla, str(errores))
		if not errores.is_empty():
			print("   (la semilla %d no cabe: %s)" % [semilla, str(errores[0]).left(70)])
			continue
		var an: Dictionary = Generador.analizar_receta(rec, par)
		var puz: Dictionary = m["puzles"]
		var mal_runas: PackedStringArray = PackedStringArray()
		var mal_papel: PackedStringArray = PackedStringArray()
		var hitos: PackedStringArray = PackedStringArray()
		var relleno: PackedStringArray = PackedStringArray()
		for nd in an["nodos"]:
			var pl: String = String((puz as Dictionary).get(int(nd["i"]), ""))
			if pl == "":
				continue
			var plantilla: Dictionary = cat.get(pl, {})
			if String(nd["tipo"]) == "puzle" and plantilla.has("necesita") and not Catalogo.se_puede(plantilla, an["runas_en"][String(nd["id"])]):
				mal_runas.append("%s:%s" % [nd["id"], pl])
			if String(nd["tipo"]) == "puzle" and String(nd["papel"]) != "":
				if String(plantilla.get("papel", "")) != String(nd["papel"]) or (String(nd["glifo_papel"]) != "" and Catalogo.glifo_de_papel(plantilla) != String(nd["glifo_papel"])):
					mal_papel.append("%s:%s" % [nd["id"], pl])
			if String(nd["tipo"]) == "lugar":
				hitos.append("%s=%s" % [nd["id"], pl])
			elif String(nd["tipo"]) == "puzle" and String(nd["papel"]) == "":
				relleno.append("%s=%s" % [nd["id"], pl])
		_ok(mal_runas.is_empty(), "E s%d: ningún nodo coge una plantilla que pida algo que no se lleva en ese punto" % semilla, ", ".join(mal_runas))
		_ok(mal_papel.is_empty(), "E s%d: cada nodo de papel coge una plantilla de su papel y su glifo" % semilla, ", ".join(mal_papel))
		por_semilla[semilla] = {"hitos": ",".join(hitos), "relleno": ",".join(relleno)}
	_ok(por_semilla.size() >= 2, "E: al menos dos semillas generan")
	var algun_cambio: bool = false
	var hitos_iguales: bool = true
	var primera: Dictionary = {}
	for s in por_semilla:
		if primera.is_empty():
			primera = por_semilla[s]
			continue
		hitos_iguales = hitos_iguales and String(por_semilla[s]["hitos"]) == String(primera["hitos"])
		algun_cambio = algun_cambio or String(por_semilla[s]["relleno"]) != String(primera["relleno"])
	_ok(hitos_iguales, "E: otra semilla no cambia los hitos (los lugares)")
	_ok(algun_cambio, "E: otra semilla cambia el relleno y los ramales", str(por_semilla))


# ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
func _diagrama() -> void:
	var e: Dictionary = Esqueleto.leer("CuevaTerrafina")
	var d: Control = Dibujo.new()
	d.call("preparar", e, Esqueleto.comprobar(e))
	_ok(d.size.x > 1500.0 and d.size.y > 400.0, "F: el diagrama tiene tamaño (%d × %d)" % [d.size.x, d.size.y])
	d.free()
