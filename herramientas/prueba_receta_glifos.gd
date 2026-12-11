extends SceneTree
## 11/12/2026 · EL GLIFO VIAJA POR LA RECETA Y EL PAPEL DE CADA SALA (docs/INVESTIGACION_GENERACION_COHERENTE_2026-12-11.md, pasos 1 y 2). Sin ventana y sin escribir nada:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_receta_glifos.gd
## A · Cabeceras `; da` y `; papel` de las plantillas (lectura, errores de `analizar_texto`, catálogo etiquetado).
## B · Receta sintética inicio → p1 → lugar (da haz) → p2 → p3 → jefe, más una rama antes del lugar: `runas_en` antes y después de quien lo da; la rama no tiene el haz; los dominadores
##     tienen en cuenta los cierres (una llave: lo que queda tras ella cuenta con lo que da el nodo que la abre).
## C · El reparto: un nodo de filtro DESPUÉS del lugar coge plantillas de haz aunque el mapa no lo tenga; los de antes solo plantillas que se resuelven sin él.
## D · Una plantilla fija que pide haz ANTES de quien lo da produce el aviso (en el análisis y al generar); después, no.
## E · La regla de Zelda y el papel: avisos si falta quien enseña, desaparecen al ponerlo; un nodo con `papel` solo coge plantillas de ese papel y glifo.
## F · `camino: principal` da tema obra en la cueva (salvo `tema` explícito, la boca, el jefe y la salida); `ramal`, el de siempre.
## G · Una receta sin ningún campo nuevo: `runas_en` = las del mapa en todos los nodos, y los campos nuevos vacíos no cambian el plano.
## Acaba con «FALLOS: n».

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")

const BASE: Dictionary = {"algoritmo": "recorrido", "ancho": 0, "alto": 0, "estilo": "cueva", "luz": "cueva", "kit": "demo", "nombre": "PruebaGlifos",
	"puzles": 0, "enemigos": 0.0, "solo_aceptados": false, "runas": "fuego,agua,flecha", "aspecto_piloto": true}

var _fallos: int = 0
var _hechas: int = 0


func _initialize() -> void:
	var t0: int = Time.get_ticks_msec()
	_cabeceras()
	_runas_en()
	_reparto()
	_aviso_fija()
	_zelda_y_papel()
	_camino_obra()
	_sin_campos_nuevos()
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


func _par(receta: Dictionary, semilla: int = 3) -> Dictionary:
	var par: Dictionary = BASE.duplicate(true)
	par["receta"] = receta.duplicate(true)
	par["semilla"] = semilla
	return par


func _gen(par: Dictionary) -> Array:
	var g: RefCounted = Generador.new()
	var m: Dictionary = g.generar(par.duplicate(true), {}, {}, {}, {}, [], [], {})
	return [g, m]


func _hay(avisos: Array, trozos: Array) -> bool:
	for a in avisos:
		var todo: bool = true
		for t in trozos:
			todo = todo and String(a).contains(String(t))
		if todo:
			return true
	return false


## inicio → p1 → haz (lugar, da haz) → p2 → p3 → jefe, y una rama `ram` que cuelga de p1 (antes del lugar).
func _receta(extra: Dictionary = {}) -> Dictionary:
	var r: Dictionary = {"nodos": [
		{"id": "inicio", "tipo": "inicio"},
		{"id": "p1", "tipo": "puzle", "filtro": {"tipo": "premio"}},
		{"id": "ram", "tipo": "puzle", "filtro": {"tipo": "premio"}},
		{"id": "haz", "tipo": "lugar", "plantilla": "lugar_sala_haz", "da": "haz"},
		{"id": "p2", "tipo": "puzle", "filtro": {"necesita": "haz"}},
		{"id": "p3", "tipo": "puzle", "filtro": {"necesita": "haz"}},
		{"id": "jefe", "tipo": "jefe", "plantilla": "jefe_golem"}],
		"uniones": [{"de": "inicio", "a": "p1"}, {"de": "p1", "a": "ram"}, {"de": "p1", "a": "haz"}, {"de": "haz", "a": "p2"}, {"de": "p2", "a": "p3"}, {"de": "p3", "a": "jefe"}]}
	for k in extra:
		r[k] = extra[k]
	return r


func _pide(id: String, glifo: String) -> bool:
	var e: Dictionary = Catalogo.todos().get(id, {})
	for alt in e.get("necesita", []):
		if (alt as Array).has(glifo):
			return true
	return false


# ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
func _cabeceras() -> void:
	var e: Dictionary = Catalogo.leer_texto("; catalogo x\n; tipo premio\n; necesita agua+haz\n; da haz+muro\n; papel examen haz\n...\n", "x")
	_ok((e["da"] as Array) == ["haz", "muro"], "A: `; da haz+muro` se lee", str(e["da"]))
	_ok(String(e["papel"]) == "examen" and String(e["papel_glifo"]) == "haz", "A: `; papel examen haz` se lee", "%s %s" % [e["papel"], e["papel_glifo"]])
	var e2: Dictionary = Catalogo.leer_texto("; catalogo y\n; tipo premio\n; necesita fuego+flecha+haz\n; papel combina\n...\n", "y")
	_ok(String(e2["papel"]) == "combina" and Catalogo.glifo_de_papel(e2) == "flecha", "A: sin glifo, el de `; papel` es la primera runa que no es un elemento (%s)" % Catalogo.glifo_de_papel(e2))
	var e3: Dictionary = Catalogo.leer_texto("; catalogo z\n; tipo premio\n; papel respiro haz\n...\n", "z")
	_ok(Catalogo.glifo_de_papel(e3) == "", "A: el respiro no lleva glifo")
	var e4: Dictionary = Catalogo.leer_texto("; catalogo w\n; tipo premio\n; papel chachi\n...\n", "w")
	_ok(String(e4["papel"]) == "", "A: un papel que no existe se queda sin papel")
	var an: Dictionary = Catalogo.analizar_texto("; catalogo w\n; tipo premio\n; papel chachi\n; da brujeria\n...\n")
	var errs: String = "\n".join(an["errores"])
	_ok(errs.contains("papel") and errs.contains("brujeria"), "A: `analizar_texto` dice los papeles y glifos que no existen", errs)
	var an_ok: Dictionary = Catalogo.analizar_texto("; catalogo w\n; tipo premio\n; necesita agua+haz\n; papel practica haz\n; da haz\n...\n")
	var errs_ok: String = "\n".join(an_ok["errores"]) + "\n".join(an_ok["avisos"])
	_ok(not errs_ok.contains("papel") and not errs_ok.contains("; da") and not errs_ok.contains("desconocida"), "A: `; da` y `; papel` bien escritos no dan error ni aviso de directiva desconocida", errs_ok)
	var cat: Dictionary = Catalogo.todos()
	_ok(cat.has("lugar_sala_haz") and (cat["lugar_sala_haz"]["da"] as Array) == ["haz"], "A: `lugar_sala_haz` da el haz")
	var con_haz: int = 0
	var sin_papel: PackedStringArray = PackedStringArray()
	for id in cat:
		if _pide(String(id), "haz"):
			con_haz += 1
			if String(cat[id]["papel"]) == "":
				sin_papel.append(String(id))
	_ok(con_haz >= 12 and sin_papel.is_empty(), "A: toda plantilla que necesita haz lleva `; papel` (%d)" % con_haz, ", ".join(sin_papel))


# ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
func _runas_en() -> void:
	var par: Dictionary = _par(_receta())
	var an: Dictionary = Generador.analizar_receta(par["receta"], par)
	_ok(bool(an["valida"]), "B: la receta sintética es válida", str(an["errores"]))
	var re: Dictionary = an["runas_en"]
	_ok(bool(an["usa_da"]), "B: la receta usa `da`")
	for id in ["inicio", "p1", "ram", "haz"]:
		_ok(not (re[id] as PackedStringArray).has("haz"), "B: «%s» aún no tiene el haz al llegar" % id, str(re[id]))
	for id in ["p2", "p3", "jefe"]:
		_ok((re[id] as PackedStringArray).has("haz") and (re[id] as PackedStringArray).has("fuego"), "B: «%s» tiene el haz y las runas del mapa al llegar" % id, str(re[id]))
	_ok((an["dominadores"]["p2"] as Array).has("haz") and not (an["dominadores"]["ram"] as Array).has("haz"), "B: el lugar domina a p2 y no a la rama")
	var sin_par: Dictionary = Generador.analizar_receta(par["receta"])
	_ok(not (sin_par["runas_en"]["p1"] as PackedStringArray).has("fuego") and (sin_par["runas_en"]["p2"] as PackedStringArray).has("haz"), "B: sin parámetros, `runas_en` solo lleva lo que dan los nodos")
	# Cierres: la llave de B la abre `k` (que da el muro): B y C, que solo se alcanzan después, cuentan con él; `a` no.
	var rl: Dictionary = {"nodos": [{"id": "inicio", "tipo": "inicio"}, {"id": "a", "tipo": "libre"}, {"id": "k", "tipo": "tesoro", "da": "muro"}, {"id": "b", "tipo": "libre"}, {"id": "c", "tipo": "libre"}],
		"uniones": [{"de": "inicio", "a": "a"}, {"de": "a", "a": "k"}, {"de": "a", "a": "b", "cierre": "llave", "abre": "k"}, {"de": "b", "a": "c"}]}
	var al: Dictionary = Generador.analizar_receta(rl, par)
	_ok(bool(al["valida"]), "B: la receta con llave es válida", str(al["errores"]))
	_ok((al["runas_en"]["b"] as PackedStringArray).has("muro") and (al["runas_en"]["c"] as PackedStringArray).has("muro") and not (al["runas_en"]["a"] as PackedStringArray).has("muro"),
		"B: lo que queda tras una llave cuenta con lo que da el nodo que la abre", str(al["runas_en"]))
	# `da` mal escrito y papel/camino inexistentes
	var mala: Dictionary = _receta()
	mala["nodos"][1]["da"] = "brujeria"
	mala["nodos"][2]["papel"] = "chachi"
	mala["nodos"][4]["camino"] = "atajo"
	var am: Dictionary = Generador.analizar_receta(mala, par)
	var em: String = "\n".join(am["errores"])
	_ok(not bool(am["valida"]) and em.contains("brujeria") and em.contains("chachi") and em.contains("atajo"), "B: un `da`, un papel o un camino que no existen son errores de la receta", em)


# ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
func _reparto() -> void:
	var sin_haz: Array = ["fuego", "agua", "flecha"]
	var bien_antes: int = 0
	var bien_despues: int = 0
	var usadas: int = 0
	for semilla in [1, 2, 3, 5]:
		var r: Array = _gen(_par(_receta(), semilla))
		var g: RefCounted = r[0]
		var m: Dictionary = r[1]
		_ok((m["errores"] as PackedStringArray).is_empty(), "C s%d: sin errores" % semilla, str(m["errores"]))
		var an: Dictionary = Generador.analizar_receta(_receta(), _par(_receta(), semilla))
		var puz: Dictionary = m["puzles"]
		for id in ["p1", "ram"]:
			var pl: String = String(puz.get(int(an["indice"][id]), ""))
			bien_antes += 1 if pl != "" and Catalogo.se_puede(Catalogo.todos()[pl], sin_haz) else 0
			usadas += 1
		for id in ["p2", "p3"]:
			var pl2: String = String(puz.get(int(an["indice"][id]), ""))
			bien_despues += 1 if pl2 != "" and _pide(pl2, "haz") else 0
		_ok(g != null, "C s%d: generado" % semilla)
	_ok(bien_antes == usadas, "C: los nodos de filtro ANTES del lugar solo cogen plantillas que se resuelven sin el haz (%d/%d)" % [bien_antes, usadas])
	_ok(bien_despues == 8, "C: los nodos de filtro DESPUÉS del lugar cogen plantillas que piden el haz, aunque el mapa no lo tenga (%d/8)" % bien_despues)


# ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
func _aviso_fija() -> void:
	var antes: Dictionary = _receta()
	antes["nodos"][2]["plantilla"] = "dos_riegos"          # la rama, antes del lugar, con una plantilla fija que pide agua + haz
	antes["nodos"][2].erase("filtro")
	var par: Dictionary = _par(antes)
	var an: Dictionary = Generador.analizar_receta(antes, par)
	_ok(bool(an["valida"]), "D: la receta con una plantilla fija es válida (el aviso no bloquea)", str(an["errores"]))
	_ok(_hay(an["avisos"], ["«ram»", "dos_riegos", "pide haz", "aún no se tiene", "«haz»"]), "D: plantilla fija que pide haz antes de quien lo da: aviso con quién lo da", str(an["avisos"]))
	var r: Array = _gen(par)
	_ok(_hay(r[1]["avisos"], ["«ram»", "dos_riegos", "pide haz"]) and (r[1]["errores"] as PackedStringArray).is_empty(), "D: el aviso sale al generar y no bloquea", str(r[1]["errores"]))
	# después de quien lo da: sin aviso (agua la trae el mapa)
	var despues: Dictionary = _receta()
	despues["nodos"][4] = {"id": "p2", "tipo": "puzle", "plantilla": "dos_riegos"}
	var an2: Dictionary = Generador.analizar_receta(despues, _par(despues))
	_ok(not _hay(an2["avisos"], ["dos_riegos", "pide"]), "D: la misma plantilla DESPUÉS del lugar no da aviso", str(an2["avisos"]))
	# la runa que no consigue nadie: «no se consigue»
	var par_sin_agua: Dictionary = _par(despues)
	par_sin_agua["runas"] = "fuego,flecha"
	var an3: Dictionary = Generador.analizar_receta(despues, par_sin_agua)
	_ok(_hay(an3["avisos"], ["«p2»", "dos_riegos", "pide agua", "no se consigue"]), "D: una runa que nadie da: «no se consigue»", str(an3["avisos"]))
	# la fija que pide lo que da su propio nodo (el lugar con fuego + haz) no avisa
	_ok(not _hay(an["avisos"], ["«haz»: la plantilla"]), "D: el lugar que da el haz y lo usa no avisa de sí mismo", str(an["avisos"]))


# ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
func _zelda_y_papel() -> void:
	var r0: Dictionary = _receta()
	for nd in r0["nodos"]:
		nd["camino"] = "ramal" if String(nd["id"]) == "ram" else "principal"
	var par: Dictionary = _par(r0)
	var an0: Dictionary = Generador.analizar_receta(r0, par)
	_ok(_hay(an0["avisos"], ["«haz»", "ENSEÑE"]), "E: sin sala que enseñe el haz, aviso", str(an0["avisos"]))
	_ok(_hay(an0["avisos"], ["«haz»", "solo hay 2 salas"]), "E: con solo 2 salas principales que lo piden, aviso", str(an0["avisos"]))
	# enseña, practica y examen en p2, p3 y un p4 nuevo
	var r1: Dictionary = r0.duplicate(true)
	(r1["nodos"] as Array).insert(6, {"id": "p4", "tipo": "puzle", "filtro": {}, "camino": "principal"})
	r1["nodos"][4]["papel"] = "ensena"
	r1["nodos"][5]["papel"] = "practica"
	r1["nodos"][6]["papel"] = "examen"
	r1["uniones"] = [{"de": "inicio", "a": "p1"}, {"de": "p1", "a": "ram"}, {"de": "p1", "a": "haz"}, {"de": "haz", "a": "p2"}, {"de": "p2", "a": "p3"}, {"de": "p3", "a": "p4"}, {"de": "p4", "a": "jefe"}]
	var par1: Dictionary = _par(r1)
	var an1: Dictionary = Generador.analizar_receta(r1, par1)
	_ok(bool(an1["valida"]), "E: la receta con papeles es válida", str(an1["errores"]))
	_ok(not _hay(an1["avisos"], ["«haz»"]), "E: con quien enseña, practica y examina el haz, sin avisos", str(an1["avisos"]))
	_ok(String(an1["nodos"][4]["glifo_papel"]) == "haz", "E: el papel sin glifo toma el último `da` que domina al nodo")
	# el examen antes de la enseñanza
	var r2: Dictionary = r1.duplicate(true)
	r2["nodos"][4]["papel"] = "examen"
	r2["nodos"][6]["papel"] = "ensena"
	var an2: Dictionary = Generador.analizar_receta(r2, _par(r2))
	_ok(_hay(an2["avisos"], ["«haz»", "primer examen", "antes de que se enseñe"]), "E: un examen antes de la enseñanza, aviso", str(an2["avisos"]))
	# el reparto: cada nodo coge una plantilla de su papel y de su glifo
	var r: Array = _gen(par1)
	var m: Dictionary = r[1]
	_ok((m["errores"] as PackedStringArray).is_empty(), "E: la receta con papeles se genera sin errores", str(m["errores"]))
	var cat: Dictionary = Catalogo.todos()
	for par_papel in [["p2", "ensena"], ["p3", "practica"], ["p4", "examen"]]:
		var pl: String = String((m["puzles"] as Dictionary).get(int(an1["indice"][par_papel[0]]), ""))
		_ok(pl != "" and String(cat[pl]["papel"]) == String(par_papel[1]) and Catalogo.glifo_de_papel(cat[pl]) == "haz", "E: «%s» coge una plantilla de haz con papel %s (%s)" % [par_papel[0], par_papel[1], pl])


# ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
func _camino_obra() -> void:
	var rec: Dictionary = {"nodos": [
		{"id": "inicio", "tipo": "inicio", "camino": "principal", "tam": [6, 6]},
		{"id": "a", "tipo": "libre", "camino": "principal", "tam": [7, 7]},
		{"id": "rama", "tipo": "libre", "camino": "ramal", "tam": [7, 7]},
		{"id": "b", "tipo": "libre", "camino": "principal", "tema": "mina", "tam": [7, 7]},
		{"id": "c", "tipo": "libre", "tam": [7, 7]},
		{"id": "jefe", "tipo": "jefe", "plantilla": "jefe_golem", "camino": "principal"}],
		"uniones": [{"de": "inicio", "a": "a"}, {"de": "a", "a": "rama"}, {"de": "a", "a": "b"}, {"de": "b", "a": "c"}, {"de": "c", "a": "jefe"}]}
	var par: Dictionary = _par(rec)
	par["runas"] = "fuego,agua,flecha"
	var r: Array = _gen(par)
	var g: RefCounted = r[0]
	var an: Dictionary = Generador.analizar_receta(rec, par)
	var tema: Dictionary = {}
	for l in g.lineas:
		if String(l).begins_with("; zona ") and String(l).contains(" tema="):
			var t: PackedStringArray = String(l).split(" ", false)
			var nom: String = ""
			for x in t:
				if x.begins_with("nombre="):
					nom = x.substr(7)
			tema[nom] = String(l).substr(String(l).find(" tema=") + 6).get_slice(" ", 0)
	var ids: Dictionary = {}
	for id in ["a", "rama", "b", "c", "inicio", "jefe"]:
		ids[id] = "sala_%d" % int(an["indice"][id])
	_ok(String(tema.get(ids["a"], "")) == "obra", "F: un nodo principal sin `tema` es de obra en la cueva (%s)" % str(tema.get(ids["a"], "")))
	_ok(String(tema.get(ids["rama"], "")) != "obra" and String(tema.get(ids["rama"], "")) != "", "F: un ramal sin `tema` mantiene el automático (%s)" % str(tema.get(ids["rama"], "")))
	_ok(String(tema.get(ids["b"], "")) == "mina", "F: un nodo principal con `tema` explícito lo conserva (%s)" % str(tema.get(ids["b"], "")))
	_ok(String(tema.get(ids["c"], "")) != "obra" and String(tema.get(ids["c"], "")) != "", "F: sin `camino`, el tema de siempre (%s)" % str(tema.get(ids["c"], "")))
	_ok(String(tema.get(ids["inicio"], "")) == "boca" and String(tema.get(ids["jefe"], "")) != "obra", "F: la boca y el jefe no se vuelven obra (%s, %s)" % [str(tema.get(ids["inicio"], "")), str(tema.get(ids["jefe"], ""))])


# ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
func _sin_campos_nuevos() -> void:
	var rec: Dictionary = {"nodos": [{"id": "inicio", "tipo": "inicio"}, {"id": "a", "tipo": "libre"}, {"id": "pz", "tipo": "puzle", "filtro": {"necesita": "fuego"}},
		{"id": "pelea", "tipo": "combate"}, {"id": "tesoro", "tipo": "tesoro"}],
		"uniones": [{"de": "inicio", "a": "a"}, {"de": "a", "a": "pz"}, {"de": "pz", "a": "pelea", "cierre": "cerrojo"}, {"de": "pelea", "a": "tesoro"}]}
	var par: Dictionary = _par(rec)
	var an: Dictionary = Generador.analizar_receta(rec, par)
	var global: Array = Generador.runas_de(par)
	var igual: bool = true
	for id in an["runas_en"]:
		var tiene: Array = Array(an["runas_en"][id])
		igual = igual and tiene.size() == global.size() and global.all(func(x: Variant) -> bool: return tiene.has(x))
	_ok(not bool(an["usa_da"]) and igual, "G: sin `da`, `runas_en` son las del mapa en todos los nodos", str(an["runas_en"]))
	_ok((an["avisos"] as Array).is_empty(), "G: sin `da` no hay avisos nuevos", str(an["avisos"]))
	var rec2: Dictionary = rec.duplicate(true)
	for nd in rec2["nodos"]:
		nd["da"] = ""
		nd["papel"] = ""
		nd["camino"] = ""
	var r1: Array = _gen(_par(rec))
	var r2: Array = _gen(_par(rec2))
	_ok("\n".join((r1[0].lineas as PackedStringArray)) == "\n".join((r2[0].lineas as PackedStringArray)) and str(r1[1]["puzles"]) == str(r2[1]["puzles"]) and str(r1[1]["avisos"]) == str(r2[1]["avisos"]),
		"G: los campos nuevos vacíos no cambian el plano, los puzles ni los avisos")
